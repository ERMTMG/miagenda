import 'package:flutter/material.dart';
import 'AltaUsuario.dart';
import 'package:frontend/api/admin_service.dart';
import 'dart:convert';

//En el documento de accesibilidad los colores no estan en rgb sino en paleta sikkens (o como se llame lo de la pintura)
const ICON_COLORS = Color.fromRGBO(168, 101, 140,1.0); //lila (y7.27.43)
const BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);

class UsersMenu extends StatefulWidget {
  const UsersMenu({super.key});

  @override
  State<UsersMenu> createState() => _UsersMenuState();
}

class _UsersMenuState extends State<UsersMenu> {
  //LISTA DE USUARIOS MOSTRADOS (VALORES HARDCODEADOS PROVISIONALES HASTA QUE ESTE LA API)
  List<dynamic> _users = [];

  bool _isLoading = true;

  final Map<String, String> _nombresRoles = {
    'student': 'Estudiante',
    'professional': 'Profesional',
    'family-tutor': 'Tutor Familiar',
    'administrator': 'Administrador',
  };

  @override
  void initState() {
    super.initState();
    _cargarUsuarios(); // Se llama automáticamente al abrir el menú
  }

  Future<void> _cargarUsuarios() async {
    // Ahora llamamos al especialista en administración
    final usuariosApi = await AdminService().obtenerUsuarios();

    setState(() {
      _users = usuariosApi;
      _isLoading = false;
    });
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Usuarios'),
        backgroundColor: ICON_COLORS,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        //Añadir imagen logo
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Image.asset(
            'imgs/seluvis.png',
            fit: BoxFit.fill,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [

              //BOTON ALTA USUARIO (EL ALIGN ES PARA QUE ESTE A LA IZQ)
              Align(
                  alignment: Alignment.centerLeft,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      // Esperamos a que la pantalla de alta termine
                      final resultado = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AddUserPage(),
                        ),
                      );

                      // Si recibimos 'true', significa que se guardó bien en la API
                      if (resultado == true) {
                        // 1. Mostramos el spinner de carga
                        setState(() {
                          _isLoading = true;
                        });

                        // 2. Volvemos a pedirle a la API la lista actualizada
                        await _cargarUsuarios();
                      }
                    },
                icon: const Icon(Icons.person_add),
                label: const Text('Dar alta usuario'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              )),

              const SizedBox(height: 16),

              //TARJETA CON LA LISTA DE USUARIOS
              Expanded(
                child: Card(
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    // Mostramos un spinner si _isLoading es true, si no, la lista
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : ListView.separated(
                      itemCount: _users.length,
                      separatorBuilder: (context, index) => const Divider(),
                      itemBuilder: (context, index) {
                        final user = _users[index];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.deepPurple.shade100,
                            // Si la API devuelve un base64 válido, cargamos la imagen en memoria
                            backgroundImage: (user['imageBinary'] != null && user['imageBinary'].toString().isNotEmpty)
                                ? MemoryImage(base64Decode(user['imageBinary']))
                                : null,
                            // El child (el icono) solo se muestra si NO hay imagen
                            child: (user['imageBinary'] == null || user['imageBinary'].toString().isEmpty)
                                ? Icon(
                              Icons.person,
                              color: Colors.deepPurple.shade700,
                            )
                                : null,
                          ),
                          // Cambiamos 'name' y 'email' por los campos de tu API
                          title: Text(
                            user['name'] ?? 'Sin nombre',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            'Rol: ${_nombresRoles[user['role']] ?? user['role'] ?? 'Desconocido'}',
                          ),
                          //MODIFICAR Y DAR DE BAJA
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit, color: Colors.blue),
                                onPressed: () {
                                  // EDITAR
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () {
                                  // BORRAR
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),

      // 3. Botón de Volver abajo a la derecha
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.pop(context); // Vuelve al admin_menu.dart
        },
        backgroundColor: ICON_COLORS,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.arrow_back),
        label: const Text('Volver'),
      ),
    );
  }
}