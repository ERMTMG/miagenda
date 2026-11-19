import 'dart:convert';
import 'package:http/http.dart' as http;

class AuthService {
  //Singleton para gestionar la cookie
  static final AuthService _instancia = AuthService._interno();
  factory AuthService() => _instancia;
  AuthService._interno();

  final String baseUrl = 'http://127.0.0.1:3000';
  String? _sessionCookie;

  bool get estaLogueado => _sessionCookie != null;
  String? get cookie => _sessionCookie;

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
        String? rawCookie = response.headers['set-cookie'];
        if (rawCookie != null) {
          _sessionCookie = rawCookie.split(';')[0];
          print('Cookie guardada exitosamente: $_sessionCookie');
        }

        final data = jsonDecode(response.body);
        return data['success'] ?? false;
      }
      return false;
    } catch (e) {
      print('Error al conectar con la API: $e');
      return false;
    }
  }

  Future<String?> obtenerRolUsuario() async {
    final String? cookie = _sessionCookie;
    if (cookie == null) return null;

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/user/profile'),
        headers: {
          'Content-Type': 'application/json',
          'Cookie': cookie,
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['role']?.toString();
      }

      print('Error al obtener el perfil del usuario: ${response.statusCode}');
    } catch (e) {
      print('Error al consultar el rol del usuario: $e');
    }

    return null;
  }

  void logout() {
    _sessionCookie = null;
    print('Sesión cerrada y cookie eliminada');
  }
}