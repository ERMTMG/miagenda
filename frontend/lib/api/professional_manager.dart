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
}