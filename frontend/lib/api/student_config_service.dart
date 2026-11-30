import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class StudentConfigService {
  final AuthService _auth = AuthService();
  // Ajusta esto para usar exactamente la misma baseUrl que tu StudentTaskManager
  final String baseUrl = 'http://10.0.2.2:3000';

  String? lastError;

  /// Obtiene la configuración del alumno (GET /api/student/config)
  Map<String, dynamic> configActual = {};

  /// Obtiene la configuración de accesibilidad del alumno (GET /api/student/config).
  /// Guarda los datos en [configActual] y devuelve true si la petición fue correcta.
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
        print('Error en getConfig: ${response.statusCode} -${response.body}');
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
            'Error en updateConfig: ${response.statusCode} -${response.body}');
        return false;
      }
    } catch (e) {
      lastError = 'No se pudo conectar con el servidor.';
      print('Excepción en updateConfig: $e');
      return false;
    }
  }
}