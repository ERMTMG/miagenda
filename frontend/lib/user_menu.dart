import 'package:flutter/material.dart';
import 'AltaUsuario.dart';
import 'package:frontend/api/admin_service.dart';
import 'dart:convert';
import 'modificar_usuario.dart';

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

                        // 1. Determinamos si está dado de alta (tu API puede devolver un bool o un 1/0)
                        final bool isUsable = user['usable'] == true || user['usable'] == 1;

                        // 2. Definimos colores y opacidades según su estado
                        final Color textColor = isUsable ? Colors.black : Colors.grey;
                        final double imageOpacity = isUsable ? 1.0 : 0.4; // 40% de opacidad si es baja

                        return ListTile(
                          // Envolvemos el CircleAvatar en un Opacity
                          leading: Opacity(
                            opacity: imageOpacity,
                            child: CircleAvatar(
                              backgroundColor: Colors.deepPurple.shade100,
                              // Si la API devuelve un base64 válido, cargamos la imagen en memoria[cite: 13]
                              backgroundImage: (user['imageBinary'] != null && user['imageBinary'].toString().isNotEmpty)
                                  ? MemoryImage(base64Decode(user['imageBinary']))
                                  : null,
                              // El child (el icono) solo se muestra si NO hay imagen[cite: 13]
                              child: (user['imageBinary'] == null || user['imageBinary'].toString().isEmpty)
                                  ? Icon(
                                Icons.person,
                                color: Colors.deepPurple.shade700,
                              )
                                  : null,
                            ),
                          ),
                          title: Text(
                            user['name'] ?? 'Sin nombre',
                            style: TextStyle(fontWeight: FontWeight.bold, color: textColor),
                          ),
                          subtitle: Text(
                            'Rol: ${_nombresRoles[user['role']] ?? user['role'] ?? 'Desconocido'}',
                            style: TextStyle(color: textColor),
                          ),
                          // MODIFICAR Y DAR DE BAJA/ALTA[cite: 13]
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(Icons.edit, color: isUsable ? Colors.blue : Colors.grey),
                                onPressed: isUsable ? () async {
                                  // 1. SALVAVIDAS: Guardamos las herramientas ANTES de destruir la lista
                                  final navigator = Navigator.of(context);
                                  final messenger = ScaffoldMessenger.of(context);

                                  // 2. Ahora sí, cambiamos la pantalla al spinner
                                  setState(() => _isLoading = true);

                                  final servicio = AdminService();
                                  final exito = await servicio.cargarUsuarioPorId(user['id']);

                                  if (!mounted) return;

                                  // 3. Quitamos el spinner y volvemos a pintar la lista
                                  setState(() => _isLoading = false);

                                  if (exito) {
                                    final fullUserData = servicio.usuarioActual;

                                    // 4. Usamos nuestro 'navigator' guardado en lugar del 'context' muerto
                                    final resultado = await navigator.push(
                                      MaterialPageRoute(
                                        builder: (context) => EditUserPage(userData: fullUserData),
                                      ),
                                    );

                                    if (resultado == true && mounted) {
                                      setState(() => _isLoading = true);
                                      await _cargarUsuarios();
                                    }
                                  } else {
                                    // 5. Usamos el 'messenger' guardado
                                    messenger.showSnackBar(
                                      const SnackBar(content: Text('Error al obtener los datos'), backgroundColor: Colors.red),
                                    );
                                  }
                                } : null,
                              ),
                              IconButton(
                                icon: Icon(
                                    isUsable ? Icons.delete : Icons.add_circle,
                                    color: isUsable ? Colors.red : Colors.green
                                ),
                                onPressed: () async {
                                  // Llamamos a la API que ahora devuelve un bool
                                  final exito = await AdminService().alternarEstadoUsuario(user['id']);

                                  if (exito && mounted) {
                                    setState(() {
                                      // Invertimos el estado manualmente en la lista: si era 1 pasa a 0, y viceversa
                                      _users[index]['usable'] = isUsable ? 0 : 1;
                                    });

                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(isUsable ? 'Usuario dado de baja' : 'Usuario restaurado'),
                                        backgroundColor: isUsable ? Colors.orange : Colors.green,
                                        duration: const Duration(seconds: 1),
                                      ),
                                    );
                                  } else if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Error al cambiar el estado del usuario'),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                  }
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
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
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