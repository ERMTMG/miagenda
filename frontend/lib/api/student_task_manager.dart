import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'base_task_service.dart';

class ActiveAlternativeTaskOverride {
  final int? vtId;
  final String title;
  final String? imageUrl;
  final Uint8List? thumbnailBytes;
  final List steps;

  const ActiveAlternativeTaskOverride({
    this.vtId,
    required this.title,
    this.imageUrl,
    this.thumbnailBytes,
    this.steps = const [],
  });

  ActiveAlternativeTaskOverride copyWith({
    List? steps,
  }) {
    return ActiveAlternativeTaskOverride(
      vtId: vtId,
      title: title,
      imageUrl: imageUrl,
      thumbnailBytes: thumbnailBytes,
      steps: steps ?? this.steps,
    );
  }
}

class StudentTaskManager extends BaseTaskService {
  Map<String, dynamic> tareaActual = {};
  Map<String, dynamic> configActual = {};

  static final Map<int, ActiveAlternativeTaskOverride>
  _activeAlternativeByTaskId = {};
  static final Map<int, Set<int>> _attemptedVtIdsByTaskId = {};
  static final Map<int, Set<String>> _attemptedTitlesByTaskId = {};

  ActiveAlternativeTaskOverride? getActiveAlternativeOverride(int taskId) =>
      _activeAlternativeByTaskId[taskId];

  Set<int> getAttemptedAlternativeVtIds(int taskId) =>
      Set<int>.unmodifiable(_attemptedVtIdsByTaskId[taskId] ?? const <int>{});

  Set<String> getAttemptedAlternativeTitles(int taskId) =>
      Set<String>.unmodifiable(
        _attemptedTitlesByTaskId[taskId] ?? const <String>{},
      );

  void updateActiveAlternativeSteps(
  int taskId,
  List updatedSteps,
  ) {
  final current = _activeAlternativeByTaskId[taskId];
  if (current == null) return;
  _activeAlternativeByTaskId[taskId] = current.copyWith(
  steps: List.from(updatedSteps),
  );
  }

  Future<List<dynamic>> getTasks({DateTime? until}) {
  return fetchTasksList(
  '/api/student/tasks',
  until: until,
  fallbackError: 'Error al obtener tareas del alumno',
  );
  }

  Future<List<dynamic>> getTodayTasks() {
  final now = DateTime.now();
  final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59);
  return getTasks(until: endOfToday.toUtc());
  }

  Future<int?> createTask(Map<String, dynamic> payload) async {
  final normalizedPayload = Map<String, dynamic>.from(payload);
  final rawBegin = normalizedPayload['beginTime'];
  if (rawBegin is DateTime) {
  normalizedPayload['beginTime'] = rawBegin.toUtc().toIso8601String();
  } else if (rawBegin is String && rawBegin.trim().isNotEmpty) {
  final parsed = DateTime.tryParse(rawBegin.trim());
  if (parsed != null) {
  normalizedPayload['beginTime'] = parsed.toUtc().toIso8601String();
  }
  }

  final response = await sendRequest(
  'POST',
  '/api/student/tasks',
  body: normalizedPayload,
  fallbackError: 'Error al crear la tarea',
  errorMapper: (rawErr) {
  if (rawErr == 'Task must not intersect others') {
  return 'Ya tienes otra tarea a esa hora. Elige otro horario.';
  }
  if (rawErr == 'Invalid date') {
  return 'La fecha u hora seleccionada no es válida.';
  }
  return rawErr;
  },
  );
  return extractIdFromResponse(decodeJson(response));
  }

  Future<bool> addTaskStep(
  int taskId, {
  required String step,
  required String beginTime,
  required String endTime,
  }) async {
  final response = await sendRequest(
  'POST',
  '/api/tasks/$taskId/steps',
  body: {
  'step': step,
  'beginTime': beginTime,
  'endTime': endTime,
  },
  fallbackError: 'Error al guardar el paso',
  );
  final data = decodeJson(response);
  return data is Map && data['added'] == true;
  }

  Future<bool> getTaskDetails(int taskId) async {
  final details = await fetchDetailsMap(
  '/api/tasks/$taskId',
  fallbackError: 'Error al obtener detalles de la tarea',
  );
  if (details != null) {
  tareaActual = details;
  return true;
  }
  return false;
  }

  Future<bool> updateTask(int taskId, Map<String, dynamic> taskChanges) async {
  final response = await sendRequest(
  'PUT',
  '/api/student/tasks/$taskId',
  body: taskChanges,
  fallbackError: 'Error al modificar la tarea',
  );
  return response != null;
  }

  Future<bool> deleteTaskStep(int taskId, String stepName) async {
  final encodedStep = Uri.encodeComponent(stepName);
  final response = await sendRequest(
  'DELETE',
  '/api/tasks/$taskId/steps/$encodedStep',
  fallbackError: 'Error al eliminar el paso',
  );
  return response != null;
  }

  Future<bool> toggleTaskCompletion(
  int taskId, {
  bool? completed,
  String? emotion,
  }) async {
  final bool targetCompleted = completed ?? true;
  final String primaryPath = targetCompleted
  ? '/api/student/tasks/$taskId/complete'
      : '/api/student/tasks/$taskId/uncomplete';

  final Map<String, dynamic> requestBody = <String, dynamic>{};
  if (targetCompleted && emotion != null && emotion.trim().isNotEmpty) {
  requestBody['emotion'] = emotion.trim();
  }

  final response = await sendRequest(
  'POST',
  primaryPath,
  body: requestBody,
  fallbackError: 'Error al actualizar el estado',
  );
  if (response != null) {
  final data = decodeJson(response);
  debugPrint('[StudentTaskManager] $primaryPath ($requestBody) ->$data');
  if (data is Map && data['error'] != null) {
  return false;
  }
  return true;
  }

  // Respaldo por compatibilidad si el servidor usa la ruta /completed
  final legacyResponse = await sendRequest(
  'POST',
  '/api/student/tasks/$taskId/completed',
  body: requestBody,
  fallbackError: 'Error al actualizar el estado',
  );
  return legacyResponse != null;
  }

  Future<List> getStudentVirtualTasksPool({
  required DateTime forDay,
  String basePath = '/api/student',
  }) async {
  final response = await sendRequest(
  'GET',
  '$basePath/virtualTasksPool',
  queryParameters: {'forDay': formatDateSql(forDay)},
  fallbackError: 'Error al obtener tareas',
  );

  final decoded = decodeJson(response);
  if (decoded is Map) {
  return parseMapList(decoded['virtualTasks'] ?? decoded['tasks']);
  }
  return [];
  }

  Future? getStudentVirtualTaskPoolDetails(int taskId) {
  return fetchDetailsMap(
  '/api/student/virtualTasksPool/$taskId',
  fallbackError: 'Error al obtener detalles de la tarea',
  );
  }

  Future<int?> realizeVirtualTask(
  int taskId, {
  required DateTime forDay,
  }) async {
  final response = await sendRequest(
  'POST',
  '/api/student/virtualTasksPool/$taskId/realize',
  body: {'forDay': formatDateSql(forDay)},
  fallbackError: 'No se pudo añadir la tarea al horario',
  errorMapper: (rawErr) {
  if (rawErr == 'Task intersects existing tasks') {
  return 'Ya tienes otra tarea programada en ese horario.';
  }
  if (rawErr == 'Invalid date for task') {
  return 'La tarea no está disponible en esa fecha.';
  }
  return rawErr;
  },
  );
  return extractIdFromResponse(decodeJson(response));
  }

  Future<bool> deleteTask(int taskId) async {
  final response = await sendRequest(
  'DELETE',
  '/api/student/tasks/$taskId',
  fallbackError: 'Error al eliminar la tarea',
  );
  final data = decodeJson(response);
  if (data is Map && data['removed'] == true) {
  _activeAlternativeByTaskId.remove(taskId);
  _attemptedVtIdsByTaskId.remove(taskId);
  _attemptedTitlesByTaskId.remove(taskId);
  return true;
  }
  if (response != null) {
  lastError = 'No se pudo eliminar la tarea.';
  }
  return false;
  }

  /// Recorre la cadena de planes alternativos vinculados mediante `alternativeVtId`
  /// a partir de la tarea virtual original (`originId`).
  Future<List> getStudentVirtualTaskAlternativeChain(
  int rootVirtualTaskId, {
  Map<String, dynamic>? rootDetails,
  }) async {
  final List chain = [];
  final Set<int> visited = {rootVirtualTaskId};

  Map<String, dynamic>? currentMap = rootDetails != null
  ? Map<String, dynamic>.from(rootDetails)
      : null;

  if (currentMap == null) {
  final fetched = await getStudentVirtualTaskPoolDetails(rootVirtualTaskId);
  if (fetched != null) {
  currentMap = Map<String, dynamic>.from(fetched);
  }
  }

  while (currentMap != null && chain.length < 10) {
  final int? altId = parseIntId(
  currentMap['alternativeVtId'] ?? currentMap['alternativeTaskId'],
  );
  if (altId == null || !visited.add(altId)) break;

  final altRaw = await getStudentVirtualTaskPoolDetails(altId);
  if (altRaw == null) break;

  final altDetails = Map<String, dynamic>.from(altRaw);
  altDetails['id'] = altId;
  chain.add(altDetails);
  currentMap = altDetails;
  }

  return chain;
  }

  /// Registra el plan alternativo elegido para esta tarea y actualiza título/miniatura en el backend.
  Future<bool> replaceTaskWithAlternativePlan(
  int taskId, {
  int? alternativeVtId,
  required String newTitle,
  String? imageUrl,
  Uint8List? thumbnailBytes,
  String? thumbnailBase64,
  List<dynamic> newSteps = const [],
  }) async {
  if (alternativeVtId != null) {
  _attemptedVtIdsByTaskId
      .putIfAbsent(taskId, () => <int>{})
      .add(alternativeVtId);
  }
  _attemptedTitlesByTaskId
      .putIfAbsent(taskId, () => <String>{})
      .add(newTitle.trim().toLowerCase());

  _activeAlternativeByTaskId[taskId] = ActiveAlternativeTaskOverride(
  vtId: alternativeVtId,
  title: newTitle,
  imageUrl: imageUrl,
  thumbnailBytes: thumbnailBytes,
  steps: newSteps
      .whereType()
      .map((e) => Map<String, dynamic>.from(e))
      .toList(),
  );

  final bool updated = await updateTask(taskId, {
  'title': newTitle,
  'thumbnail': thumbnailBase64,
  });

  // Reinicia el estado de completado en el servidor al cambiar de plan
  await toggleTaskCompletion(taskId, completed: false);

  return updated;
  }
}