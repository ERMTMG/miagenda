import 'dart:convert';

import 'package:http/http.dart' as http;

import 'auth_service.dart';

/// Cliente HTTP de gestión de clases.
/// La fuente de verdad es la API y MariaDB; esta clase no guarda datos localmente.
class ClassService {
  ClassService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  final AuthService _auth = AuthService();

  String get _baseUrl => _auth.baseUrl;

  Map<String, String> _headers({bool json = false}) {
    final String? cookie = _auth.cookie;
    if (cookie == null || cookie.isEmpty) {
      throw Exception('No hay una sesión iniciada. Vuelve a iniciar sesión.');
    }

    return <String, String>{
      if (json) 'Content-Type': 'application/json; charset=utf-8',
      'Cookie': cookie,
    };
  }

  String _responseError(http.Response response) {
    try {
      final dynamic decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['error'] != null) {
        return decoded['error'].toString();
      }
    } catch (_) {
      // La API puede responder con texto o HTML en caso de error interno.
    }
    return 'Error HTTP ${response.statusCode}: ${response.body}';
  }

  Future<List<Map<String, dynamic>>> getClasses() async {
    final response = await _client
        .get(
          Uri.parse('$_baseUrl/api/admin/classes?page=1&pageSize=128'),
          headers: _headers(),
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception(_responseError(response));
    }

    final dynamic decoded = jsonDecode(response.body);
    if (decoded is! Map || decoded['classes'] is! List) {
      throw const FormatException('La API devolvió una lista de clases no válida.');
    }

    return (decoded['classes'] as List)
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<Map<String, dynamic>> getClassByName(String className) async {
    final uri = Uri.parse(
      '$_baseUrl/api/admin/classes/${Uri.encodeComponent(className)}',
    );
    final response = await _client
        .get(uri, headers: _headers())
        .timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception(_responseError(response));
    }
    final dynamic decoded = jsonDecode(response.body);
    if (decoded is! Map) {
      throw const FormatException('La API devolvió los datos de clase en un formato no válido.');
    }
    return Map<String, dynamic>.from(decoded);
  }

  Future<void> createClass(Map<String, dynamic> data) async {
    final response = await _client
        .post(
          Uri.parse('$_baseUrl/api/admin/classes'),
          headers: _headers(json: true),
          body: jsonEncode(data),
        )
        .timeout(const Duration(seconds: 60));

    if (response.statusCode != 201 && response.statusCode != 200) {
      throw Exception(_responseError(response));
    }
  }

  Future<void> updateClass(
    String oldClassName,
    Map<String, dynamic> data,
  ) async {
    final uri = Uri.parse(
      '$_baseUrl/api/admin/classes/${Uri.encodeComponent(oldClassName)}',
    );
    final response = await _client
        .put(
          uri,
          headers: _headers(json: true),
          body: jsonEncode(data),
        )
        .timeout(const Duration(seconds: 60));

    if (response.statusCode != 200) {
      throw Exception(_responseError(response));
    }
  }

  Future<void> deleteClass(String className) async {
    final uri = Uri.parse(
      '$_baseUrl/api/admin/classes/${Uri.encodeComponent(className)}',
    );
    final response = await _client
        .delete(uri, headers: _headers())
        .timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception(_responseError(response));
    }
  }

  void close() => _client.close();
}
