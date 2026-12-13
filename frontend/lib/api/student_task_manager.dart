import 'base_task_service.dart';

class StudentTaskManager extends BaseTaskService {
  Map<String, dynamic> tareaActual = {};
  Map<String, dynamic> configActual = {};

  Future<List> getTasks({DateTime? until}) {
    return fetchTasksList(
      '/api/student/tasks',
      until: until,
      fallbackError: 'Error al obtener tareas del alumno',
    );
  }

  Future<List> getTodayTasks() {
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

  Future<bool> toggleTaskCompletion(int taskId) async {
    final response = await sendRequest(
      'POST',
      '/api/student/tasks/$taskId/completed',
      fallbackError: 'Error al actualizar el estado',
    );
    return response != null;
  }

  Future<bool> deleteTask(int taskId) async {
    final response = await sendRequest(
      'DELETE',
      '/api/student/tasks/$taskId',
      fallbackError: 'Error al eliminar la tarea',
    );
    final data = decodeJson(response);
    if (data is Map && data['removed'] == true) {
      return true;
    }
    if (response != null) {
      lastError = 'No se pudo eliminar la tarea.';
    }
    return false;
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
}