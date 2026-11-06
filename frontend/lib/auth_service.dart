import 'dart:convert';
import 'package:http/http.dart' as http;

class AuthService {
  // Cambia la URL por la IP de tu servidor (usa 'http://10.0.2.2:PUERTO' si pruebas desde el emulador de Android local)
  final String baseUrl = 'http://10.0.2.2:3000';

  Future<bool> login(String username, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': username,
          'password': password,
        }),
      );

      print('Enviando: user="${username}", pass="${password}"');
      print('Código HTTP: ${response.statusCode}');
      print('Cuerpo: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        // Validamos la respuesta { success: true } de tu API
        return data['success'] ?? false;
      }
      return false;
    } catch (e) {
      print('Error al conectar con la API: $e');
      return false;
    }
  }
}