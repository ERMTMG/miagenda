import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class AdminService {
  final String baseUrl = 'http://10.0.2.2:3000';

  // Instanciamos el Singleton para poder acceder a la cookie
  final AuthService _auth = AuthService();

  Future<List<dynamic>> obtenerUsuarios() async {
    // Le pedimos la cookie al AuthService
    final String? cookie = _auth.cookie;

    if (cookie == null) {
      print('Error: No hay sesión activa en AuthService');
      return [];
    }

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/admin/users?page=1&pageSize=32'),
        headers: {
          'Content-Type': 'application/json',
          'Cookie': cookie, // Usamos la cookie prestada
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('Datos crudos del primer usuario: ${data['users'][0]}');
        return data['users'] ?? [];
      } else {
        print('Error al obtener usuarios: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('Excepción al conectar con la API: $e');
      return [];
    }
  }

// En el futuro, aquí añadirás:
  Future<bool> crearUsuario(Map<String, dynamic> userData) async {
    final String? cookie = _auth.cookie;
    if (cookie == null) {
      print('Error: No hay sesión activa');
      return false;
    }

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/admin/users'), // Ruta de tu API[cite: 6]
        headers: {
          'Content-Type': 'application/json',
          'Cookie': cookie,
        },
        body: jsonEncode(userData),
      );

      if (response.statusCode == 200) {
        return true;
      } else {
        print('Error al crear usuario: ${response.body}');
        return false;
      }
    } catch (e) {
      print('Excepción en crearUsuario: $e');
      return false;
    }
  }

  Future<bool> alternarEstadoUsuario(int userId) async {
    final String? cookie = _auth.cookie;
    if (cookie == null) return false;

    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/api/admin/users/$userId'),
        headers: {
          'Cookie': cookie,
        },
      );

      // Si el backend devuelve un 200 OK, la operación fue un éxito
      return response.statusCode == 200;
    } catch (e) {
      print('Excepción al alternar estado: $e');
      return false;
    }
  }
}