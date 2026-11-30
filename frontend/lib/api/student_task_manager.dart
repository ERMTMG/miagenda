import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class StudentTaskManager {
  final String baseUrl = 'http://10.0.2.2:3000';
  final AuthService _auth = AuthService();

  String? lastError;
  Map<String, dynamic> tareaActual = {};
  Map<String, dynamic> configActual = {};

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
        print('Error al obtener tareas del alumno: ${response.statusCode} - ${response.body}');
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

  /// Crea una nueva tarea del alumno (POST /api/student/tasks).
  Future<int?> createTask(Map<String, dynamic> payload) async {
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
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return int.tryParse((data['taskId'] ?? '').toString());
      } else {
        try {
          final errData = jsonDecode(response.body);
          final String rawErr =
          (errData['error'] ?? errData['message'] ?? '').toString();
          if (rawErr == 'Task must not intersect others') {
            lastError = 'Ya tienes otra tarea a esa hora. Elige otro horario.';
          } else if (rawErr == 'Invalid date') {
            lastError = 'La fecha u hora seleccionada no es válida.';
          } else {
            lastError = rawErr.isNotEmpty
                ? rawErr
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

  /// Añade un paso a una tarea propia (POST /api/tasks/{taskId}/steps).
  Future<bool> addTaskStep(
      int taskId, {
        required String step,
        required String beginTime,
        required String endTime,
      }) async {
    final String? cookie = _auth.cookie;
    lastError = null;

    if (cookie == null) {
      lastError = 'No hay sesión activa.';
      return false;
    }

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/tasks/$taskId/steps'),
        headers: {
          'Content-Type': 'application/json',
          'Cookie': cookie,
        },
        body: jsonEncode({
          'step': step,
          'beginTime': beginTime,
          'endTime': endTime,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return data['added'] == true;
      } else {
        try {
          final errData = jsonDecode(response.body);
          lastError = (errData['error'] ?? 'Error al guardar el paso').toString();
        } catch (_) {
          lastError = 'Error al guardar el paso (${response.statusCode})';
        }
        print('Error en addTaskStep: ${response.statusCode} - ${response.body}');
        return false;
      }
    } catch (e) {
      lastError = 'No se pudo conectar con el servidor.';
      print('Excepción en addTaskStep: $e');
      return false;
    }
  }

  Future<bool> getTaskDetails(int taskId) async {
    final String? cookie = _auth.cookie;
    if (cookie == null) return false;

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/tasks/$taskId'),
        headers: {
          'Content-Type': 'application/json',
          'Cookie': cookie,
        },
      );

      if (response.statusCode == 200) {
        tareaActual = Map<String, dynamic>.from(jsonDecode(response.body));
        return true;
      } else {
        return false;
      }
    } catch (e) {
      print('Excepción en getTaskDetails($taskId): $e');
      return false;
    }
  }

  /// Modifica título y/o miniatura de una tarea propia (PUT /api/tasks/{taskId}).
  Future<bool> updateTask(int taskId, Map<String, dynamic> taskChanges) async {
    final String? cookie = _auth.cookie;
    lastError = null;

    if (cookie == null) {
      lastError = 'No hay sesión activa.';
      return false;
    }

    try {
      final response = await http.put(
        Uri.parse('$baseUrl/api/tasks/$taskId'),
        headers: {
          'Content-Type': 'application/json',
          'Cookie': cookie,
        },
        body: jsonEncode(taskChanges),
      );

      if (response.statusCode == 200) {
        return true;
      } else {
        try {
          final errData = jsonDecode(response.body);
          lastError = (errData['error'] ?? 'Error al modificar la tarea').toString();
        } catch (_) {
          lastError = 'Error al modificar la tarea (${response.statusCode})';
        }
        print('Error en updateTask: ${response.statusCode} - ${response.body}');
        return false;
      }
    } catch (e) {
      lastError = 'No se pudo conectar con el servidor.';
      print('Excepción en updateTask: $e');
      return false;
    }
  }

  /// Elimina un paso de una tarea propia (DELETE /api/tasks/{taskId}/steps/{stepName}).
  Future<bool> deleteTaskStep(int taskId, String stepName) async {
    final String? cookie = _auth.cookie;
    lastError = null;

    if (cookie == null) {
      lastError = 'No hay sesión activa.';
      return false;
    }

    try {
      final encodedStep = Uri.encodeComponent(stepName);
      final response = await http.delete(
        Uri.parse('$baseUrl/api/tasks/$taskId/steps/$encodedStep'),
        headers: {
          'Cookie': cookie,
        },
      );

      if (response.statusCode == 200) {
        return true;
      } else {
        print('Error en deleteTaskStep: ${response.statusCode} - ${response.body}');
        return false;
      }
    } catch (e) {
      print('Excepción en deleteTaskStep: $e');
      return false;
    }
  }

  /// Cambia el estado completado/no completado de la tarea (POST /api/student/tasks/{taskId}/completed).
  Future<bool> toggleTaskCompletion(int taskId) async {
    final String? cookie = _auth.cookie;
    lastError = null;

    if (cookie == null) {
      lastError = 'No hay sesión activa.';
      return false;
    }

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/student/tasks/$taskId/completed'),
        headers: {
          'Cookie': cookie,
        },
      );

      if (response.statusCode == 200) {
        return true;
      } else {
        try {
          final errData = jsonDecode(response.body);
          lastError = (errData['error'] ?? 'Error al actualizar el estado').toString();
        } catch (_) {
          lastError = 'Error al actualizar el estado (${response.statusCode})';
        }
        print('Error en toggleTaskCompletion: ${response.statusCode} - ${response.body}');
        return false;
      }
    } catch (e) {
      lastError = 'No se pudo conectar con el servidor.';
      print('Excepción en toggleTaskCompletion: $e');
      return false;
    }
  }

  /// Elimina una tarea propia junto con sus pasos (DELETE /api/tasks/{taskId}).
  Future<bool> deleteTask(int taskId) async {
    final String? cookie = _auth.cookie;
    lastError = null;

    if (cookie == null) {
      lastError = 'No hay sesión activa.';
      return false;
    }

    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/api/tasks/$taskId'),
        headers: {
          'Cookie': cookie,
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['removed'] == true) {
          return true;
        }
        lastError = 'No se pudo eliminar la tarea.';
        return false;
      } else {
        try {
          final errData = jsonDecode(response.body);
          lastError = (errData['error'] ?? 'Error al eliminar la tarea').toString();
        } catch (_) {
          lastError = 'Error al eliminar la tarea (${response.statusCode})';
        }
        print('Error en deleteTask: ${response.statusCode} - ${response.body}');
        return false;
      }
    } catch (e) {
      lastError = 'No se pudo conectar con el servidor.';
      print('Excepción en deleteTask: $e');
      return false;
    }
  }

  /// Obtiene la configuración de accesibilidad del alumno (GET /api/student/config).
  Future<bool> getConfig() async {
    final String? cookie = _auth.cookie;
    lastError = null;

    if (cookie == null) {
      lastError = 'No hay sesión activa.';
      return false;
    }

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/student/config'),
        headers: {
          'Content-Type': 'application/json',
          'Cookie': cookie,
        },
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) {
          configActual = Map<String, dynamic>.from(decoded);
          return true;
        }
        lastError = 'Formato de configuración no válido.';
        return false;
      } else {
        try {
          final errData = jsonDecode(response.body);
          lastError = (errData['error'] ??
              errData['message'] ??
              'Error al cargar la configuración')
              .toString();
        } catch (_) {
          lastError =
          'Error al cargar la configuración (${response.statusCode})';
        }
        print('Error en getConfig: ${response.statusCode} - ${response.body}');
        return false;
      }
    } catch (e) {
      lastError = 'No se pudo conectar con el servidor.';
      print('Excepción en getConfig: $e');
      return false;
    }
  }

  /// Actualiza la configuración de accesibilidad del alumno (PUT /api/student/config).
  Future<bool> updateConfig(Map<String, dynamic> changes) async {
    final String? cookie = _auth.cookie;
    lastError = null;

    if (cookie == null) {
      lastError = 'No hay sesión activa.';
      return false;
    }

    try {
      final response = await http.put(
        Uri.parse('$baseUrl/api/student/config'),
        headers: {
          'Content-Type': 'application/json',
          'Cookie': cookie,
        },
        body: jsonEncode(changes),
      );

      if (response.statusCode == 200) {
        configActual.addAll(changes);
        return true;
      } else {
        try {
          final errData = jsonDecode(response.body);
          final String rawErr =
          (errData['error'] ?? errData['message'] ?? '').toString();
          if (rawErr == 'No autonomy permission') {
            lastError =
            'No tienes permiso para cambiar tu configuración. Pide ayuda a tu tutor.';
          } else {
            lastError = rawErr.isNotEmpty
                ? rawErr
                : 'Error al guardar la configuración (${response.statusCode})';
          }
        } catch (_) {
          lastError =
          'Error al guardar la configuración (${response.statusCode})';
        }
        print(
            'Error en updateConfig: ${response.statusCode} - ${response.body}');
        return false;
      }
    } catch (e) {
      lastError = 'No se pudo conectar con el servidor.';
      print('Excepción en updateConfig: $e');
      return false;
    }
  }
}