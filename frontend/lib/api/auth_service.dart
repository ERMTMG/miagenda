import 'package:flutter/foundation.dart';
import 'base_api_service.dart';

class AuthService extends BaseApiService {
  static final AuthService _instancia = AuthService._interno();
  factory AuthService() => _instancia;
  AuthService._interno();

  @override
  String get baseUrl => BaseApiService.defaultBaseUrl;

  String? _sessionCookie;

  bool get estaLogueado => _sessionCookie != null;
  String? get cookie => _sessionCookie;

  List<dynamic> clasesPublicas = [];
  List<dynamic> usuariosPublicos = [];
  int paginaActualPublica = 1;
  int totalPaginasPublicas = 1;
  int totalUsuariosPublicos = 0;

  Future<bool> login(String username, String password) async {
    final response = await sendRequest(
      'POST',
      '/api/login',
      requireAuth: false,
      body: {
        'username': username,
        'password': password,
      },
      fallbackError: 'Error al iniciar sesión',
    );

    if (response == null) return false;

    final String? rawCookie = response.headers['set-cookie'];
    if (rawCookie != null) {
      _sessionCookie = rawCookie.split(';').first;
      debugPrint('Cookie guardada exitosamente: $_sessionCookie');
    }

    final data = decodeJson(response);
    return data is Map ? (data['success'] ?? false) : false;
  }

  Future<String?> obtenerRolUsuario() async {
    final response = await sendRequest(
      'GET',
      '/api/user/profile',
      fallbackError: 'Error al obtener el perfil del usuario',
    );
    final data = decodeJson(response);
    return data is Map ? data['role']?.toString() : null;
  }

  /// Cierra sesión en el backend (POST /api/user/logout) y limpia la cookie local.
  Future<bool> logout() async {
    bool serverClosed = false;
    try {
      if (_sessionCookie != null) {
        final response = await sendRequest(
          'POST',
          '/api/user/logout',
          fallbackError: 'Error al cerrar sesión',
        );
        final data = decodeJson(response);
        serverClosed = data is Map && (data['success'] == true);
      }
    } finally {
      _sessionCookie = null;
      debugPrint('Sesión cerrada y cookie eliminada (servidor: $serverClosed)');
    }
    return serverClosed;
  }

  /// Obtiene las clases públicas para el login accesible (GET /api/classes).
  /// Nota: el esquema del servidor exige pageSize entre 8 y 64.
  Future<bool> obtenerClasesPublicas({int page = 1, int pageSize = 64}) async {
    final int safePageSize = pageSize.clamp(8, 64);
    final response = await sendRequest(
      'GET',
      '/api/classes',
      requireAuth: false,
      queryParameters: {
        'page': page.toString(),
        'pageSize': safePageSize.toString(),
      },
      fallbackError: 'Error al obtener las clases',
    );

    final data = decodeJson(response);
    if (data is Map && data['classes'] is List) {
      clasesPublicas = parseMapList(data['classes']);
      return true;
    }

    clasesPublicas = [];
    return false;
  }

  /// Obtiene los alumnos de una clase concreta (GET /api/classes/:classId/users).
  Future<bool> obtenerUsuariosPublicosDeClase(int classId) async {
    final response = await sendRequest(
      'GET',
      '/api/classes/$classId/users',
      requireAuth: false,
      fallbackError: 'Error al obtener los alumnos de la clase',
    );

    debugPrint('[LOGIN ACCESIBLE] classId=$classId -> ${response?.body}');

    final data = decodeJson(response);
    if (data is Map && data['users'] is List) {
      usuariosPublicos = parseMapList(data['users']).where((u) {
        final String role =
        (u['role'] ?? u['userRole'] ?? '').toString().trim().toLowerCase();
        return role.isEmpty || role == 'student';
      }).toList();
      paginaActualPublica = 1;
      totalUsuariosPublicos = usuariosPublicos.length;
      totalPaginasPublicas = 1;
      return true;
    }

    usuariosPublicos = [];
    return false;
  }
}