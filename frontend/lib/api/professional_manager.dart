import 'base_task_service.dart';

class ProfessionalManager extends BaseTaskService {
  int totalPages = 0;
  bool hasProfile = false;
  Map<String, dynamic> profileData = {};
  List allClasses = [];
  List<int> monitoredStudentIds = [];

  Future getProfile() async {
    hasProfile = false;
    final response = await sendRequest(
      'GET',
      '/api/user/profile',
      fallbackError: 'Error al obtener el perfil',
    );

    final decoded = decodeJson(response);
    if (decoded is Map) {
      profileData = Map<String, dynamic>.from(decoded);
      hasProfile = true;
      allClasses = parseMapList(profileData['classes']);

      final rawStudents = profileData['monitoredStudentIds'];
      monitoredStudentIds = rawStudents is List
          ? rawStudents.map(parseIntId).whereType<int>().toList()
          : [];
      return profileData;
    }

    if (response != null) {
      lastError = 'Formato de perfil no válido.';
    }
    return {};
  }

  Future<List> getMyClasses({
    int page = 1,
    int pageSize = 3,
    bool forceRefresh = false,
  }) async {
    if (forceRefresh || !hasProfile) {
      await getProfile();
      if (!hasProfile) {
        totalPages = 0;
        return [];
      }
    }

    if (allClasses.isEmpty) {
      totalPages = 0;
      return [];
    }

    final int safePageSize = pageSize <= 0 ? 3 : pageSize;
    totalPages = (allClasses.length / safePageSize).ceil();
    final int safePage = page.clamp(1, totalPages);

    final int startIndex = (safePage - 1) * safePageSize;
    final int endIndex = (startIndex + safePageSize).clamp(0, allClasses.length);

    return allClasses
        .sublist(startIndex, endIndex)
        .map((c) => Map<String, dynamic>.from(c))
        .toList();
  }

  Future<List> getStudentsFromUsersEndpoint({
    Set<int> allowedIds = const {},
    int pageSize = 64,
  }) async {
    final int safePageSize = pageSize.clamp(8, 64);
    final List collected = [];

    int currentPage = 1;
    int serverTotalPages = 1;

    do {
    final response = await sendRequest(
    'GET',
    '/api/users',
    queryParameters: {
    'page': currentPage.toString(),
    'pageSize': safePageSize.toString(),
    },
    fallbackError: 'Error al obtener alumnos',
    );

    final decoded = decodeJson(response);
    if (decoded is! Map) return [];

    for (final map in parseMapList(decoded['users'])) {
    final int? userId = parseIntId(map['id']);
    if (allowedIds.isNotEmpty &&
    (userId == null || !allowedIds.contains(userId))) {
    continue;
    }
    if (map['imageBinary'] == null && map['imgBlob'] != null) {
    map['imageBinary'] = map['imgBlob'];
    }
    collected.add(map);
    }

    final rawPages = decoded['totalPages'];
    serverTotalPages =
    rawPages is num && rawPages.toInt() > 0 ? rawPages.toInt() : 1;
    currentPage++;
    } while (currentPage <= serverTotalPages);

    return collected;
  }

  Map<String, dynamic> _normalizeStudentMap(dynamic raw) {
    final map = Map<String, dynamic>.from(raw as Map);
    if (map['imageBinary'] == null && map['imgBlob'] != null) {
      map['imageBinary'] = map['imgBlob'];
    }
    if (map['name'] == null && map['username'] != null) {
      map['name'] = map['username'];
    }
    map['role'] ??= map['userRole'] ?? 'student';
    return map;
  }

  bool _isCurrentProfessor(Map<String, dynamic> member) {
    final int? currentUserId = parseIntId(
      profileData['id'] ?? profileData['userId'] ?? profileData['user_id'],
    );
    final int? memberId = parseIntId(
      member['id'] ?? member['userId'] ?? member['user_id'],
    );
    if (currentUserId != null && memberId != null && currentUserId == memberId) {
      return true;
    }

    final String myName = (profileData['username'] ?? profileData['name'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    final String memberName = (member['username'] ?? member['name'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    if (myName.isNotEmpty && myName == memberName) {
      return true;
    }

    return false;
  }

  /// Obtiene todos los alumnos de una clase concreta, excluyendo al profesor.
  Future<List> getClassMembers(int classId) async {
    if (!hasProfile) {
      await getProfile();
    }

    // 1. Ruta autenticada de profesional (devuelve solo alumnos de la clase)
    final response = await sendRequest(
      'GET',
      '/api/professional/classes/$classId/members',
      fallbackError: 'Error al obtener los alumnos de la clase',
    );

    final decoded = decodeJson(response);
    if (decoded is Map && decoded['users'] is List) {
      return parseMapList(decoded['users'])
          .map(_normalizeStudentMap)
          .where((m) => m['role'] != 'professional' && m['role'] == 'student')
          .toList();
    }

    // 2. Respaldo con la ruta pública de clase filtrando al profesor
    final fallbackResponse = await sendRequest(
      'GET',
      '/api/classes/$classId/users',
      requireAuth: false,
      fallbackError: 'Error al obtener los alumnos de la clase',
    );

    final fallbackDecoded = decodeJson(fallbackResponse);
    if (fallbackDecoded is Map && fallbackDecoded['users'] is List) {
      lastError = null;
      return parseMapList(fallbackDecoded['users'])
          .map(_normalizeStudentMap)
          .where((m) => m['role'] != 'professional')
          .toList();
    }

    return [];
  }

  /// Obtiene todos los alumnos asignados al profesor/tutor.
  Future<List> getManagedStudents({
    bool forceRefresh = false,
  }) async {
    if (forceRefresh || !hasProfile) {
      await getProfile();
    }

    // 1. Endpoint directo de alumnos tutorizados
    final response = await sendRequest(
      'GET',
      '/api/tutor/managedStudents',
      fallbackError: 'Error al obtener alumnos asignados',
    );

    final decoded = decodeJson(response);
    if (decoded is Map && decoded['users'] is List) {
      return parseMapList(decoded['users'])
          .map(_normalizeStudentMap)
          .toList();
    }

    // 2. Respaldo: buscar por ID en las clases del profesor si la ruta aún no está desplegada
    final Set<int> managedIds = monitoredStudentIds.toSet();
    if (managedIds.isEmpty) {
      lastError = null;
      return [];
    }

    final Map<int, Map<String, dynamic>> foundById = {};
    for (final c in allClasses) {
      final int? cId = parseIntId(c['id'] ?? c['classId']);
      if (cId == null) continue;

      final students = await getClassMembers(cId);
      for (final student in students) {
        final int? sId = parseIntId(student['id']);
        if (sId != null && managedIds.contains(sId)) {
          foundById[sId] = student;
        }
      }
    }

    lastError = null;
    return monitoredStudentIds
        .where(foundById.containsKey)
        .map((id) => foundById[id]!)
        .toList();
  }

  String _weekdayLetterFromDate(DateTime date) {
    const letters = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
    return letters[(date.weekday - 1).clamp(0, 6)];
  }

  Future<int?> _createVirtualTask(
      String path, {
        required String title,
        String? thumbnailBase64,
        required DateTime beginTime,
        required String durationSql,
        required String weekdays,
        required String fallbackError,
      }) async {
    final response = await sendRequest(
      'POST',
      path,
      body: {
        'title': title.trim(),
        'thumbnail': thumbnailBase64,
        'beginTime': formatTimeSql(beginTime),
        'duration': durationSql,
        'weekdays': weekdays,
      },
      fallbackError: fallbackError,
    );
    return extractIdFromResponse(decodeJson(response));
  }

  Future<int?> createStudentVirtualTask({
    required int studentId,
    required String title,
    String? thumbnailBase64,
    required DateTime beginTime,
    required String durationSql,
    String? weekdays,
  }) {
    final String resolvedWeekdays =
    (weekdays != null && weekdays.trim().isNotEmpty)
        ? weekdays.trim()
        : _weekdayLetterFromDate(beginTime);

    return _createVirtualTask(
      '/api/tutor/managedStudents/$studentId/virtualTasks',
      title: title,
      thumbnailBase64: thumbnailBase64,
      beginTime: beginTime,
      durationSql: durationSql,
      weekdays: resolvedWeekdays,
      fallbackError: 'Error al crear la tarea virtual',
    );
  }

  Future<int?> createClassVirtualTask({
    required int classId,
    required String title,
    String? thumbnailBase64,
    required DateTime beginTime,
    required String durationSql,
    String weekdays = 'L,M,X,J,V',
  }) {
    return _createVirtualTask(
      '/api/tutor/classes/$classId/virtualTasks',
      title: title,
      thumbnailBase64: thumbnailBase64,
      beginTime: beginTime,
      durationSql: durationSql,
      weekdays: weekdays,
      fallbackError: 'Error al crear la tarea virtual de clase',
    );
  }

  Future<List> getManagedStudentTasks({
    required int studentId,
    DateTime? until,
  }) {
    return fetchTasksList(
      '/api/tutor/managedStudents/$studentId/tasks',
      until: until,
      fallbackError: 'Error al obtener tareas del alumno',
    );
  }

  Future<bool> addVirtualTaskStep({
    required int virtualTaskId,
    required String stepName,
    required String pictogramId,
    String? beginTime,
    String? endTime,
  }) async {
    final response = await sendRequest(
      'POST',
      '/api/tutor/virtualTasks/$virtualTaskId/steps',
      body: {
        'stepName': stepName.trim(),
        'pictogramId': pictogramId.trim(),
        if (beginTime != null && endTime != null) ...{
          'beginTime': beginTime,
          'endTime': endTime,
        },
      },
      fallbackError: 'Error al añadir el paso',
    );
    return response != null;
  }

  Future<List> getStudentVirtualTasks({
    required int studentId,
  }) {
    return fetchTasksList(
      '/api/tutor/managedStudents/$studentId/virtualTasks',
      fallbackError: 'Error al obtener tareas virtuales',
    );
  }

  Future<List> getClassVirtualTasks({
    required int classId,
  }) {
    return fetchTasksList(
      '/api/tutor/classes/$classId/virtualTasks',
      fallbackError: 'Error al obtener tareas virtuales de clase',
    );
  }

  Future? getVirtualTaskDetails(int virtualTaskId) {
    return fetchDetailsMap(
      '/api/tutor/virtualTasks/$virtualTaskId',
      fallbackError: 'Error al obtener detalles de la tarea',
    );
  }
}