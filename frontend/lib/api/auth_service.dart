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

  void logout() {
    _sessionCookie = null;
    debugPrint('Sesión cerrada y cookie eliminada');
  }

  Future<bool> obtenerUsuariosPublicos({int page = 1, int pageSize = 20}) async {
    final response = await sendRequest(
      'GET',
      '/api/users',
      requireAuth: false,
      queryParameters: {
        'page': page.toString(),
        'pageSize': pageSize.toString(),
      },
      fallbackError: 'Error al obtener usuarios públicos',
    );

    final data = decodeJson(response);
    if (data is Map) {
      usuariosPublicos =
      (data['users'] is List) ? List<dynamic>.from(data['users']) : [];
      paginaActualPublica = (data['page'] is int) ? data['page'] : page;
      totalUsuariosPublicos = (data['totalUsers'] is int)
          ? data['totalUsers']
          : usuariosPublicos.length;
      final int parsedTotalPages =
      (data['totalPages'] is int) ? data['totalPages'] : 1;
      totalPaginasPublicas = parsedTotalPages > 0 ? parsedTotalPages : 1;
      return true;
    }

    usuariosPublicos = [];
    return false;
  }
}