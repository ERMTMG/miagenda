import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class AdminService {
  final String baseUrl = 'http://10.0.2.2:3000';

  // Instanciamos el Singleton para poder acceder a la cookie
  final AuthService _auth = AuthService();

  Map<String, dynamic> usuarioActual = {};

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

  Future<bool> cargarUsuarioPorId(int userId) async {
    final String? cookie = _auth.cookie;
    if (cookie == null) return false;

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/admin/users/$userId'),
        headers: {'Cookie': cookie},
      );
      if (response.statusCode == 200) {
        // Guardamos los datos en la variable de la clase
        usuarioActual = jsonDecode(response.body);
        return true; // Devolvemos el booleano de éxito
      }
    } catch (e) {
      print('Error al obtener usuario: $e');
    }
    return false;
  }

  Future<bool> modificarUsuario(int userId, Map<String, dynamic> nuevosDatos, Map<String, dynamic> datosAntiguos) async {
    final String? cookie = _auth.cookie;
    if (cookie == null) return false;

    try {
      // 1. ACTUALIZAR DATOS GENÉRICOS (Llama al PUT /users/:userId)
      final Map<String, dynamic> putBody = {
        'username': nuevosDatos['username']
      };
      if (nuevosDatos.containsKey('userImgBlob')) {
        putBody['userImgBlob'] = nuevosDatos['userImgBlob'];
      }

      final putResponse = await http.put(
        Uri.parse('$baseUrl/api/admin/users/$userId'),
        headers: {'Content-Type': 'application/json', 'Cookie': cookie},
        body: jsonEncode(putBody),
      );

      if (putResponse.statusCode != 200) {
        print('Error en PUT genérico: ${putResponse.body}');
        return false;
      }

      // 2. ACTUALIZAR ALÉRGENOS (Si es alumno)
      if (nuevosDatos['userRole'] == 'student') {
        List<String> oldDiet = List<String>.from(datosAntiguos['dietaryRestrictions'] ?? []);
        List<String> newDiet = List<String>.from(nuevosDatos['dietaryRestrictions'] ?? []);

        // Calcular diferencias
        List<String> toAddDiet = newDiet.where((d) => !oldDiet.contains(d)).toList();
        List<String> toRemoveDiet = oldDiet.where((d) => !newDiet.contains(d)).toList();

        // Llamar a los POST y DELETE específicos
        for (String restriction in toAddDiet) {
          await http.post(
            Uri.parse('$baseUrl/api/admin/users/$userId/dietRestrictions'),
            headers: {'Content-Type': 'application/json', 'Cookie': cookie},
            body: jsonEncode({'restriction': restriction}),
          );
        }
        for (String restriction in toRemoveDiet) {
          await http.delete(
            Uri.parse('$baseUrl/api/admin/users/$userId/dietRestrictions/$restriction'),
            headers: {'Cookie': cookie},
          );
        }
      }

      // 3. ACTUALIZAR ALUMNOS ASIGNADOS (Si es tutor o profesional)
      if (nuevosDatos['userRole'] == 'family-tutor' || nuevosDatos['userRole'] == 'professional') {
        List<int> oldStudents = List<int>.from(datosAntiguos['monitoredStudentIds'] ?? []);
        List<int> newStudents = List<int>.from(nuevosDatos['monitoredStudentIds'] ?? []);

        // Calcular diferencias
        List<int> toAddStudents = newStudents.where((s) => !oldStudents.contains(s)).toList();
        List<int> toRemoveStudents = oldStudents.where((s) => !newStudents.contains(s)).toList();

        // Llamar a los POST y DELETE específicos
        for (int studentId in toAddStudents) {
          await http.post(
            Uri.parse('$baseUrl/api/admin/users/$userId/managedStudents'),
            headers: {'Content-Type': 'application/json', 'Cookie': cookie},
            body: jsonEncode({'managedStudentId': studentId}),
          );
        }
        for (int studentId in toRemoveStudents) {
          await http.delete(
            Uri.parse('$baseUrl/api/admin/users/$userId/managedStudents/$studentId'),
            headers: {'Cookie': cookie},
          );
        }
      }

      return true;
    } catch (e) {
      print('Error al modificar listas del usuario: $e');
      return false;
    }
  }
}