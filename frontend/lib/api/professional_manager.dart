import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class ProfessionalManager {
  final String baseUrl = 'http://10.0.2.2:3000';
  final AuthService _auth = AuthService();

  String? lastError;
  int totalPages = 0;
  bool hasProfile = false;
  Map<String, dynamic> profileData = {};
  List allClasses = [];
  List<int> monitoredStudentIds = [];

  /// Obtiene el perfil del usuario autenticado (GET /api/user/profile)
  /// y extrae las clases asignadas y los alumnos gestionados.
  Future getProfile() async {
    final String? cookie = _auth.cookie;
    lastError = null;
    hasProfile = false;

    if (cookie == null) {
      lastError = 'No hay sesión activa.';
      return {};
    }

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/user/profile'),
        headers: {
          'Content-Type': 'application/json',
          'Cookie': cookie,
        },
      );

      if (response.statusCode == 200) {
        print('Perfil recibido (/api/user/profile): ${response.body}');
        final decoded = jsonDecode(response.body);
        if (decoded is Map) {
          profileData = Map<String, dynamic>.from(decoded);
          hasProfile = true;

          final rawClasses = profileData['classes'];
          print("Clases: $rawClasses");
          if (rawClasses is List) {
            allClasses = rawClasses
                .whereType()
                .map((c) => Map<String, dynamic>.from(c))
                .toList();
          } else {
            allClasses = [];
          }

          final rawStudents = profileData['monitoredStudentIds'];
          if (rawStudents is List) {
            monitoredStudentIds = rawStudents
                .map((id) => int.tryParse(id.toString()))
                .whereType<int>()
                .toList();
          } else {
            monitoredStudentIds = [];
          }

          return profileData;
        }
        lastError = 'Formato de perfil no válido.';
        return {};
      } else {
        try {
          final errData = jsonDecode(response.body);
          lastError = (errData['error'] ??
              errData['message'] ??
              'Error al obtener el perfil (${response.statusCode})')
              .toString();
        } catch (_) {
          lastError = 'Error al obtener el perfil (${response.statusCode})';
        }
        print('Error en getProfile: ${response.statusCode} - ${response.body}');
        return {};
      }
    } catch (e) {
      lastError = 'No se pudo conectar con el servidor.';
      print('Excepción en getProfile: $e');
      return {};
    }
  }

  /// Devuelve la página de clases del profesor a partir de /api/user/profile.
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
    final int endIndex = (startIndex + safePageSize > allClasses.length)
        ? allClasses.length
        : startIndex + safePageSize;

    return allClasses
        .sublist(startIndex, endIndex)
        .map((c) => Map<String, dynamic>.from(c))
        .toList();
  }

  /// Obtiene alumnos desde GET /users y los filtra por [allowedIds] si se indica.
  Future<List> getStudentsFromUsersEndpoint({
    Set<int> allowedIds = const {},
    int pageSize = 64,
  }) async {
    final String? cookie = _auth.cookie;
    lastError = null;

    if (cookie == null) {
      lastError = 'No hay sesión activa.';
      return [];
    }

    final int safePageSize = pageSize.clamp(8, 64);
    final List collected = [];

    try {
    int currentPage = 1;
    int serverTotalPages = 1;

    do {
    final uri = Uri.parse('$baseUrl/api/users').replace(
    queryParameters: {
    'page': currentPage.toString(),
    'pageSize': safePageSize.toString(),
    },
    );

    final headers = <String, String>{
    'Content-Type': 'application/json',
    'Cookie': cookie,
    };

    final response = await http.get(uri, headers: headers);

    if (response.statusCode != 200) {
    lastError = 'Error al obtener alumnos (${response.statusCode})';
    print(
    'Error en getStudentsFromUsersEndpoint: ${response.statusCode} - ${response.body}');
    return [];
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map) break;

    final rawUsers = decoded['users'];
    if (rawUsers is List) {
    for (final item in rawUsers) {
    if (item is! Map) continue;
    final map = Map<String, dynamic>.from(item);
    final int? userId = int.tryParse(map['id']?.toString() ?? '');

    if (allowedIds.isNotEmpty &&
    (userId == null || !allowedIds.contains(userId))) {
    continue;
    }

    if (map['imageBinary'] == null && map['imgBlob'] != null) {
    map['imageBinary'] = map['imgBlob'];
    }
    collected.add(map);
    }
    }

    final rawPages = decoded['totalPages'];
    serverTotalPages =
    rawPages is num && rawPages.toInt() > 0 ? rawPages.toInt() : 1;
    currentPage++;
    } while (currentPage <= serverTotalPages);

    return collected;
    } catch (e) {
    lastError = 'No se pudo conectar con el servidor.';
    print('Excepción en getStudentsFromUsersEndpoint: $e');
    return [];
    }
  }

  String _weekdayLetterFromDate(DateTime date) {
    switch (date.weekday) {
      case DateTime.monday:
        return 'L';
      case DateTime.tuesday:
        return 'M';
      case DateTime.wednesday:
        return 'X';
      case DateTime.thursday:
        return 'J';
      case DateTime.friday:
        return 'V';
      case DateTime.saturday:
        return 'S';
      case DateTime.sunday:
      default:
        return 'D';
    }
  }

  /// Crea una tarea virtual individual para un alumno mediante
  /// POST /api/tutor/managedStudents/:studentId/virtualTasks.
  Future<int?> createStudentVirtualTask({
    required int studentId,
    required String title,
    String? thumbnailBase64,
    required DateTime beginTime,
    required String durationSql,
    String? weekdays,
  }) async {
    final String? cookie = _auth.cookie;
    lastError = null;

    if (cookie == null) {
      lastError = 'No hay sesión activa.';
      return null;
    }

    final String resolvedWeekdays =
    (weekdays != null && weekdays.trim().isNotEmpty)
        ? weekdays.trim()
        : _weekdayLetterFromDate(beginTime);

    try {
      final uri = Uri.parse(
        '$baseUrl/api/tutor/managedStudents/$studentId/virtualTasks',
      );

      final DateTime localBegin = beginTime.toLocal();
      final String hh = localBegin.hour.toString().padLeft(2, '0');
      final String mm = localBegin.minute.toString().padLeft(2, '0');
      final String ss = localBegin.second.toString().padLeft(2, '0');
      final String beginTimeSql = '$hh:$mm:$ss';

      final Map<String, dynamic> body = {
        'title': title.trim(),
        'thumbnail': thumbnailBase64,
        'beginTime': beginTimeSql,
        'duration': durationSql,
        'weekdays': resolvedWeekdays,
      };

      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Cookie': cookie,
        },
        body: jsonEncode(body),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) {
          final rawId = decoded['virtualTaskId'] ?? decoded['id'];
          if (rawId is int) return rawId;
          if (rawId is num) return rawId.toInt();
          return int.tryParse(rawId?.toString() ?? '');
        }
        return null;
      } else {
        try {
          final errData = jsonDecode(response.body);
          lastError = (errData['error'] ??
              errData['message'] ??
              'Error al crear la tarea virtual (${response.statusCode})')
              .toString();
        } catch (_) {
          lastError =
          'Error al crear la tarea virtual (${response.statusCode})';
        }
        print(
            'Error en createStudentVirtualTask($studentId): ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      lastError = 'No se pudo conectar con el servidor.';
      print('Excepción en createStudentVirtualTask($studentId): $e');
      return null;
    }
  }

  /// Obtiene las tareas de un alumno gestionado por el tutor/profesional
  /// mediante GET /api/tutor/managedStudents/:studentId/tasks.
  Future<List> getManagedStudentTasks({ required int studentId,  DateTime? until,}) async {
    final String? cookie = _auth.cookie;
    lastError = null;

    if (cookie == null) {
      lastError = 'No hay sesión activa.';
      return [];
    }

    try {
      final Uri baseUri = Uri.parse(
        '$baseUrl/api/tutor/managedStudents/$studentId/tasks',
      );
      final Uri uri = until != null
          ? baseUri.replace(queryParameters: {
        'until': until.toUtc().toIso8601String(),
      })
          : baseUri;

      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Cookie': cookie,
        },
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded['tasks'] is List) {
          return (decoded['tasks'] as List)
              .whereType()
              .map((t) => Map<String, dynamic>.from(t))
              .toList();
        }
        if (decoded is List) {
          return decoded
              .whereType()
              .map((t) => Map<String, dynamic>.from(t))
              .toList();
        }
        return [];
      } else {
        try {
          final errData = jsonDecode(response.body);
          lastError = (errData['error'] ??
              errData['message'] ??
              'Error al obtener tareas del alumno (${response.statusCode})')
              .toString();
        } catch (_) {
          lastError =
          'Error al obtener tareas del alumno (${response.statusCode})';
        }
        return [];
      }
    } catch (e) {
      lastError = 'No se pudo conectar con el servidor.';
      return [];
    }
  }

  Future<bool> addVirtualTaskStep({
    required int virtualTaskId,
    required String stepName,
    required String pictogramId,
    String? beginTime,
    String? endTime,
  }) async {
    final String? cookie = _auth.cookie;
    lastError = null;

    if (cookie == null) {
      lastError = 'No hay sesión activa.';
      return false;
    }

    try {
      final uri = Uri.parse('$baseUrl/api/tutor/virtualTasks/$virtualTaskId/steps');
      final Map<String, dynamic> body = {
        'stepName': stepName.trim(),
        'pictogramId': pictogramId.trim(),
      };
      if (beginTime != null && endTime != null) {
        body['beginTime'] = beginTime;
        body['endTime'] = endTime;
      }

      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Cookie': cookie,
        },
        body: jsonEncode(body),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return true;
      }

      try {
        final errData = jsonDecode(response.body);
        lastError = (errData['error'] ??
            errData['message'] ??
            'Error al añadir el paso (${response.statusCode})')
            .toString();
      } catch (_) {
        lastError = 'Error al añadir el paso (${response.statusCode})';
      }
      return false;
    } catch (e) {
      lastError = 'No se pudo conectar con el servidor.';
      return false;
    }
  }

  Future<List> getStudentVirtualTasks({
    required int studentId,
  }) async {
    final String? cookie = _auth.cookie;
    lastError = null;

    if (cookie == null) {
      lastError = 'No hay sesión activa.';
      return [];
    }

    try {
      final uri = Uri.parse(
        '$baseUrl/api/tutor/managedStudents/$studentId/virtualTasks',
      );
      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Cookie': cookie,
        },
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded['tasks'] is List) {
          return (decoded['tasks'] as List)
              .whereType()
              .map((t) => Map<String, dynamic>.from(t))
              .toList();
        }
        if (decoded is List) {
          return decoded
              .whereType()
              .map((t) => Map<String, dynamic>.from(t))
              .toList();
        }
        return [];
      } else {
        try {
          final errData = jsonDecode(response.body);
          lastError = (errData['error'] ??
              errData['message'] ??
              'Error al obtener tareas virtuales (${response.statusCode})')
              .toString();
        } catch (_) {
          lastError =
          'Error al obtener tareas virtuales (${response.statusCode})';
        }
        return [];
      }
    } catch (e) {
      lastError = 'No se pudo conectar con el servidor.';
      return [];
    }
  }

  Future? getVirtualTaskDetails(int virtualTaskId) async {
    final String? cookie = _auth.cookie;
    lastError = null;

    if (cookie == null) {
      lastError = 'No hay sesión activa.';
      return null;
    }

    try {
      final uri = Uri.parse('$baseUrl/api/tutor/virtualTasks/$virtualTaskId');
      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Cookie': cookie,
        },
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) {
          return Map<String, dynamic>.from(decoded);
        }
        return null;
      } else {
        try {
          final errData = jsonDecode(response.body);
          lastError = (errData['error'] ??
              errData['message'] ??
              'Error al obtener detalles de la tarea (${response.statusCode})')
              .toString();
        } catch (_) {
          lastError =
          'Error al obtener detalles de la tarea (${response.statusCode})';
        }
        return null;
      }
    } catch (e) {
      lastError = 'No se pudo conectar con el servidor.';
      return null;
    }
  }

  Future<int?> createClassVirtualTask({
    required int classId,
    required String title,
    String? thumbnailBase64,
    required DateTime beginTime,
    required String durationSql,
    String weekdays = 'L,M,X,J,V',
  }) async {
    final String? cookie = _auth.cookie;
    lastError = null;

    if (cookie == null) {
      lastError = 'No hay sesión activa.';
      return null;
    }

    try {
      final DateTime localBegin = beginTime.toLocal();
      final String hh = localBegin.hour.toString().padLeft(2, '0');
      final String mm = localBegin.minute.toString().padLeft(2, '0');
      final String ss = localBegin.second.toString().padLeft(2, '0');
      final String beginTimeSql = '$hh:$mm:$ss';

      final uri = Uri.parse('$baseUrl/api/tutor/classes/$classId/virtualTasks');
      final Map<String, dynamic> body = {
        'title': title.trim(),
        'thumbnail': thumbnailBase64,
        'beginTime': beginTimeSql,
        'duration': durationSql,
        'weekdays': weekdays,
      };

      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Cookie': cookie,
        },
        body: jsonEncode(body),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) {
          final rawId = decoded['virtualTaskId'] ?? decoded['id'];
          if (rawId is int) return rawId;
          if (rawId != null) return int.tryParse(rawId.toString());
        }
        return null;
      } else {
        try {
          final errData = jsonDecode(response.body);
          lastError = (errData['error'] ??
              errData['message'] ??
              'Error al crear la tarea virtual de clase (${response.statusCode})')
              .toString();
        } catch (_) {
          lastError =
          'Error al crear la tarea virtual de clase (${response.statusCode})';
        }
        return null;
      }
    } catch (e) {
      lastError = 'No se pudo conectar con el servidor.';
      return null;
    }
  }

  Future<List> getClassVirtualTasks({
    required int classId,
  }) async {
    final String? cookie = _auth.cookie;
    lastError = null;

    if (cookie == null) {
      lastError = 'No hay sesión activa.';
      return [];
    }

    try {
      final uri = Uri.parse('$baseUrl/api/tutor/classes/$classId/virtualTasks');
      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Cookie': cookie,
        },
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded['tasks'] is List) {
          return (decoded['tasks'] as List)
              .whereType()
              .map((t) => Map<String, dynamic>.from(t))
              .toList();
        }
        if (decoded is List) {
          return decoded
              .whereType()
              .map((t) => Map<String, dynamic>.from(t))
              .toList();
        }
        return [];
      } else {
        try {
          final errData = jsonDecode(response.body);
          lastError = (errData['error'] ??
              errData['message'] ??
              'Error al obtener tareas virtuales de clase (${response.statusCode})')
              .toString();
        } catch (_) {
          lastError =
          'Error al obtener tareas virtuales de clase (${response.statusCode})';
        }
        return [];
      }
    } catch (e) {
      lastError = 'No se pudo conectar con el servidor.';
      return [];
    }
  }
}