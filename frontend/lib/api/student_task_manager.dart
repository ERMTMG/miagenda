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
}