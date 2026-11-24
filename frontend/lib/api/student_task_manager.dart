import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class StudentTaskManager {
  final String baseUrl = 'http://10.0.2.2:3000';
  final AuthService _auth = AuthService();

  /// Si [until] es null, el backend aplica su defecto (hoy + 7 días).
  Future<List<dynamic>> getTasks({DateTime? until}) async {
    final String? cookie = _auth.cookie;

    if (cookie == null) {
      print('Error: No hay sesión activa en AuthService');
      return [];
    }

    try {
      final Map<String, String> queryParams = {};
      if (until != null) {
        // Fastify exige format: 'date-time' (ISO-8601 con zona horaria, ej. Z)
        queryParams['until'] = until.toUtc().toIso8601String();
      }

      final uri = Uri.parse('$baseUrl/api/student/tasks').replace(
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );

      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Cookie': cookie,
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['tasks'] ?? [];
      } else {
        print('Error al obtener tareas del alumno: ${response.statusCode} -${response.body}');
        return [];
      }
    } catch (e) {
      print('Excepción al conectar con la API de tareas: $e');
      return [];
    }
  }

  /// Obtiene las tareas programadas para el día actual (hasta las 23:59:59 de hoy).
  Future<List<dynamic>> getTodayTasks() async {
    final now = DateTime.now();
    final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59);
    return getTasks(until: endOfToday);
  }

  String? lastError;

  /// Crea una tarea personal para el alumno logueado (POST /api/student/tasks).
  /// Devuelve el taskId creado o null si ha fallado (el motivo queda en [lastError]).
  Future<int?> createTask(Map<String, dynamic> taskData) async {
    final String? cookie = _auth.cookie;
    lastError = null;

    if (cookie == null) {
      lastError = 'No hay sesión activa.';
      return null;
    }

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/student/tasks'),
        headers: {
          'Content-Type': 'application/json',
          'Cookie': cookie,
        },
        body: jsonEncode(taskData),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return data['taskId'];
      } else {
        try {
          final errData = jsonDecode(response.body);
          final String errMsg = (errData['error'] ?? '').toString();
          if (errMsg == 'Task must be outside school time') {
            lastError = 'La tarea debe estar fuera del horario escolar.';
          } else if (errMsg == 'Task must not intersect others') {
            lastError = 'Esa hora se solapa con otra tarea que ya tienes.';
          } else {
            lastError = errMsg.isNotEmpty
                ? errMsg
                : 'Error al crear la tarea (${response.statusCode})';
          }
        } catch (_) {
          lastError = 'Error al crear la tarea (${response.statusCode})';
        }
        print('Error en createTask: ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      lastError = 'No se pudo conectar con el servidor.';
      print('Excepción en createTask: $e');
      return null;
    }
  }
}

