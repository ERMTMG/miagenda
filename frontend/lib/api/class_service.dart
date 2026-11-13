import 'dart:convert';

import 'package:http/http.dart' as http;

import 'auth_service.dart';

/// Cliente HTTP de gestión de clases.
/// La fuente de verdad es la API y MariaDB; esta clase no guarda datos localmente.
class ClassService {
  final String baseUrl = 'http://10.0.2.2:3000';
  final AuthService _auth = AuthService();

  Future<List<dynamic>> getClasses() async {
    final String? cookie = _auth.cookie;

    if (cookie == null) {
      print('Error: No hay sesión activa en AuthService');
      return [];
    }

    try{
      final response = await http.get(
        Uri.parse('$baseUrl/api/admin/classes?page=1&pageSize=128'),
        headers: {
          'Content-Type': 'application/json',
          'Cookie': cookie,
        },
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['classes'] ?? [];
      } else {
        print('Error al obtener clases: ${response.statusCode}');
        return [];
      }

    }catch (e){
      print('Excepción al conectar con la API: $e');
      return [];
    }
  }

  /*Future<Map<String, dynamic>> getClassByName(String className) async {
    final String? cookie = _auth.cookie;

    if (cookie == null) {
      print('Error: No hay sesión activa en AuthService');
      return [];
    }
    final uri = Uri.parse(
      '$baseUrl/api/admin/classes/${Uri.encodeComponent(className)}',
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
  }*/

  Future<bool> createClass(Map<String, dynamic> data) async {
    final String? cookie = _auth.cookie;
    if (cookie == null) {
      print('Error: No hay sesión activa');
      return false;
    }
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/admin/classes'),
        headers: {
          'Content-Type': 'application/json',
          'Cookie': cookie,
        },
        body: jsonEncode(data),
      );
      if (response.statusCode == 200) {
        return true;
      } else {
        print('Error al crear usuario: ${response.body}');
        return false;
      }
    }catch (e) {
        print('Excepción en createClass: $e');
        return false;
    }
  }

  Future<bool> anadirMiembroClase(String className, int userId) async {
    final String? cookie = _auth.cookie;
    if (cookie == null) return false;

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/admin/classes/$className/members'),
        headers: {
          'Content-Type': 'application/json',
          'Cookie': cookie,
        },
        body: jsonEncode({'userId': userId}), // Mandamos userId en el body como exige el esquema
      );

      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      print('Error al añadir miembro a la clase: $e');
      return false;
    }
  }

// 1. Actualizar datos básicos (pictograma y curso)
  Future<bool> updateClass(String className, Map<String, dynamic> data) async {
    final String? cookie = _auth.cookie;
    if (cookie == null) return false;

    try {
      final response = await http.put(
        Uri.parse('$baseUrl/api/admin/classes/$className'),
        headers: {'Content-Type': 'application/json', 'Cookie': cookie},
        body: jsonEncode(data),
      );
      return response.statusCode == 200;
    } catch (e) {
      print('Error al actualizar clase: $e');
      return false;
    }
  }

  // 2. Obtener los IDs de los miembros actuales
  Future<List<int>> getMiembrosClase(String className) async {
    final String? cookie = _auth.cookie;
    if (cookie == null) return [];

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/admin/classes/$className/members'),
        headers: {'Cookie': cookie},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<int>.from(data['userIds'] ?? []);
      }
      return [];
    } catch (e) {
      print('Error al obtener miembros: $e');
      return [];
    }
  }

  // 3. Eliminar a un miembro
  Future<bool> eliminarMiembroClase(String className, int memberId) async {
    final String? cookie = _auth.cookie;
    if (cookie == null) return false;

    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/api/admin/classes/$className/members/$memberId'),
        headers: {'Cookie': cookie},
      );
      return response.statusCode == 200;
    } catch (e) {
      print('Error al eliminar miembro: $e');
      return false;
    }
  }

  Future<bool> deleteClass(String className) async {
    final String? cookie = _auth.cookie;
    if (cookie == null) return false;
    try{
      final response = await http.delete(
        Uri.parse('$baseUrl/api/admin/classes/$className'),
        headers: {
          'Cookie': cookie,
        },
      );
      return response.statusCode == 200;
    }catch(e){
      print('Excepción al alternar estado: $e');
      return false;
    }
  }
}
