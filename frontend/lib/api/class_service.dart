import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class ClassService {
  final String baseUrl = 'http://10.0.2.2:3000';
  final AuthService _auth = AuthService();

  int totalPages = 1;
  int totalClasses = 0;

  Future<List<dynamic>> getClasses(
      int numPage, {
        int pageSize = 8,
        String filter = 'none',
        String? filterTerm,
        String order = 'default',
      }) async {
    final String? cookie = _auth.cookie;

    if (cookie == null) {
      print('Error: No hay sesión activa en AuthService');
      return [];
    }

    try {
      final Map<String, String> queryParams = {
        'page': numPage.toString(),
        'pageSize': pageSize.toString(),
        'filter': filter,
        'order': order,
      };

      if (filterTerm != null && filterTerm.trim().isNotEmpty) {
        queryParams['filterTerm'] = filterTerm.trim();
      }

      final uri = Uri.parse('$baseUrl/api/admin/classes').replace(
        queryParameters: queryParams,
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
        totalPages = data['totalPages'] ?? 1;
        totalClasses = data['totalClasses'] ?? 0;
        return data['classes'] ?? [];
      } else {
        print('Error al obtener clases: ${response.statusCode} - ${response.body}');
        return [];
      }
    } catch (e) {
      print('Excepción al conectar con la API: $e');
      return [];
    }
  }

  Future<int?> createClass(Map<String, dynamic> data) async {
    final String? cookie = _auth.cookie;
    if (cookie == null) {
      print('Error: No hay sesión activa');
      return null;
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
      if (response.statusCode == 200 || response.statusCode == 201) {
        // Asegúrate de que tu backend devuelve { "classId": ID } o { "id": ID }
        final responseData = jsonDecode(response.body);
        return responseData['classId'] ?? responseData['id'];
      } else {
        print('Error al crear clase: ${response.body}');
        return null;
      }
    } catch (e) {
      print('Excepción en createClass: $e');
      return null;
    }
  }

  Future<bool> anadirMiembroClase(int classId, int userId) async {
    final String? cookie = _auth.cookie;
    if (cookie == null) return false;

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/admin/classes/$classId/members'),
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
  Future<bool> updateClass(int classId, Map<String, dynamic> data) async {
    final String? cookie = _auth.cookie;
    if (cookie == null) return false;

    try {
      final response = await http.put(
        Uri.parse('$baseUrl/api/admin/classes/$classId'),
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
  Future<List<int>> getMiembrosClase(int classId) async {
    final String? cookie = _auth.cookie;
    if (cookie == null) return [];

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/admin/classes/$classId/members'),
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
  Future<bool> eliminarMiembroClase(int classId, int memberId) async {
    final String? cookie = _auth.cookie;
    if (cookie == null) return false;

    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/api/admin/classes/$classId/members/$memberId'),
        headers: {'Cookie': cookie},
      );
      return response.statusCode == 200;
    } catch (e) {
      print('Error al eliminar miembro: $e');
      return false;
    }
  }

  Future<bool> deleteClass(int classId) async {
    final String? cookie = _auth.cookie;
    if (cookie == null) return false;
    try{
      final response = await http.delete(
        Uri.parse('$baseUrl/api/admin/classes/$classId'),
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
