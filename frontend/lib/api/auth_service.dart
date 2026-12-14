import 'dart:convert';
import 'dart:typed_data';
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

  final ValueNotifier<Uint8List?> profileImageNotifier =
  ValueNotifier<Uint8List?>(null);
  String? _cachedAvatarCookie;
  Future<void>? _inFlightAvatarFetch;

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
    final bool success = data is Map ? (data['success'] ?? false) : false;

    if (success) {
      _cachedAvatarCookie = null;
      profileImageNotifier.value = null;
      cargarImagenPerfil(force: true);
    }

    return success;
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

  /// Obtiene y cachea la imagen de perfil del usuario autenticado
  /// (GET /api/user/profilePicture con respaldo a GET /api/user/profile).
  Future<void> cargarImagenPerfil({bool force = false}) async {
    final String? currentCookie = _sessionCookie;
    if (currentCookie == null || currentCookie.isEmpty) {
      _cachedAvatarCookie = null;
      if (profileImageNotifier.value != null) {
        Future.microtask(() {
          if (_sessionCookie == null || _sessionCookie!.isEmpty) {
            profileImageNotifier.value = null;
          }
        });
      }
      return;
    }

    if (!force && _cachedAvatarCookie == currentCookie) {
      return;
    }

    if (_inFlightAvatarFetch != null) {
      return _inFlightAvatarFetch;
    }

    _cachedAvatarCookie = currentCookie;
    _inFlightAvatarFetch = _fetchProfileImage(currentCookie).whenComplete(() {
      _inFlightAvatarFetch = null;
    });
    return _inFlightAvatarFetch;
  }

  Future<void> _fetchProfileImage(String expectedCookie) async {
    dynamic rawImage;

    final picResponse = await sendRequest(
      'GET',
      '/api/user/profilePicture',
      fallbackError: 'Error al obtener foto de perfil',
    );
    final picData = decodeJson(picResponse);
    if (picData is Map) {
      rawImage = picData['imgBlob'] ?? picData['imageBinary'];
    }

    if (rawImage == null && picResponse == null) {
      final profileResponse = await sendRequest(
        'GET',
        '/api/user/profile',
        fallbackError: 'Error al obtener perfil',
      );
      final profileData = decodeJson(profileResponse);
      if (profileData is Map) {
        rawImage = profileData['imageBinary'] ?? profileData['imgBlob'];
      }
    }

    if (_sessionCookie != expectedCookie) return;

    profileImageNotifier.value = _decodeImageBytes(rawImage);
  }

  Uint8List? _decodeImageBytes(dynamic rawImage) {
    if (rawImage == null || (rawImage is String && rawImage.trim().isEmpty)) {
      return null;
    }

    Uint8List? bytes;
    if (rawImage is String) {
      try {
        final String clean = (rawImage.contains(',')
            ? rawImage.split(',').last
            : rawImage)
            .replaceAll(RegExp(r'\s+'), '');
        bytes = base64Decode(base64.normalize(clean));
      } catch (_) {
        return null;
      }
    } else if (rawImage is Map && rawImage['data'] is List) {
      bytes = Uint8List.fromList(List.from(rawImage['data']).cast<int>());
    }

    if (bytes == null || bytes.isEmpty) return null;

    final bool isPng = bytes.length >= 4 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47;
    final bool isJpg =
        bytes.length >= 2 && bytes[0] == 0xFF && bytes[1] == 0xD8;
    final bool isGif = bytes.length >= 3 &&
        bytes[0] == 0x47 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46;
    final bool isWebp = bytes.length >= 4 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46;

    if (!isPng && !isJpg && !isGif && !isWebp) {
      try {
        final String asText = utf8.decode(bytes).trim();
        final String cleanNested =
        (asText.contains(',') ? asText.split(',').last : asText)
            .replaceAll(RegExp(r'\s+'), '');
        return base64Decode(base64.normalize(cleanNested));
      } catch (_) {}
    }

    return bytes;
  }

  /// Cambia la contraseña del usuario autenticado (POST /api/user/password).
  Future<bool> changePassword(String oldPassword, String newPassword) async {
    final response = await sendRequest(
      'POST',
      '/api/user/password',
      body: {
        'oldPassword': oldPassword,
        'newPassword': newPassword,
      },
      fallbackError: 'Error al cambiar la contraseña',
    );

    if (response == null) return false;

    final data = decodeJson(response);
    if (data is Map && data['success'] == true) {
      return true;
    }

    lastError = 'La contraseña actual no es correcta. Inténtalo de nuevo.';
    return false;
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
      _cachedAvatarCookie = null;
      profileImageNotifier.value = null;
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