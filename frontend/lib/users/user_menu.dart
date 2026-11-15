import 'package:flutter/material.dart';
import 'AltaUsuario.dart';
import 'package:frontend/api/admin_service.dart';
import 'dart:convert';
import 'modificar_usuario.dart';

//En el documento de accesibilidad los colores no estan en rgb sino en paleta sikkens (o como se llame lo de la pintura)
const ICON_COLORS = Color.fromRGBO(168, 101, 140, 1.0); //lila (y7.27.43)
const BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);

class UsersMenu extends StatefulWidget {
  const UsersMenu({super.key});

  @override
  State<UsersMenu> createState() => _UsersMenuState();
}

class _UsersMenuState extends State<UsersMenu> {
  //LISTA DE USUARIOS MOSTRADOS
  List<dynamic> _users = [];

  bool _isLoading = true;

  // Variables de estado para la interfaz de paginación
  int _currentPage = 1;
  final int _itemsPerPage = 5;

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
      final int maxPages = _users.isEmpty ? 1 : (_users.length / _itemsPerPage).ceil();
      if (_currentPage > maxPages) {
        _currentPage = maxPages;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Cálculo visual de páginas sobre la lista actual
    final int totalPages = (_users.isEmpty) ? 1 : (_users.length / _itemsPerPage).ceil();
    final int safeCurrentPage = _currentPage.clamp(1, totalPages);
    final int startIndex = (safeCurrentPage - 1) * _itemsPerPage;
    final int endIndex = (startIndex + _itemsPerPage > _users.length)
        ? _users.length
        : startIndex + _itemsPerPage;
    final List<dynamic> paginatedUsers = _users.isEmpty
        ? []
        : _users.sublist(startIndex, endIndex);

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Usuarios'),
        backgroundColor: ICON_COLORS,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        leadingWidth: 90,
        //Añadir imagen logo
        leading: Padding(
          padding: const EdgeInsets.only(left: 12.0, top: 6.0, bottom: 6.0),
          child: Image.asset(
            'imgs/seluvis.png',
            fit: BoxFit.contain,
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
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              //TARJETA CON LA LISTA DE USUARIOS PAGINADA
              Expanded(
                child: Card(
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : Column(
                      children: [
                        Expanded(
                          child: paginatedUsers.isEmpty
                              ? const Center(
                            child: Text(
                              'No hay usuarios para mostrar',
                              style: TextStyle(color: Colors.grey),
                            ),
                          )
                              : ListView.separated(
                            itemCount: paginatedUsers.length,
                            separatorBuilder: (context, index) => const Divider(),
                            itemBuilder: (context, index) {
                              final user = paginatedUsers[index];
                              // Índice real en la lista general _users para actualizar estado
                              final int realIndex = startIndex + index;

                              // 1. Determinamos si está dado de alta
                              final bool isUsable = user['usable'] == true || user['usable'] == 1;

                              // 2. Definimos colores y opacidades según su estado
                              final Color textColor = isUsable ? Colors.black : Colors.grey;
                              final double imageOpacity = isUsable ? 1.0 : 0.4;

                              return ListTile(
                                leading: Opacity(
                                  opacity: imageOpacity,
                                  child: CircleAvatar(
                                    backgroundColor: Colors.deepPurple.shade100,
                                    backgroundImage: (user['imageBinary'] != null &&
                                        user['imageBinary'].toString().isNotEmpty)
                                        ? MemoryImage(base64Decode(user['imageBinary']))
                                        : null,
                                    child: (user['imageBinary'] == null ||
                                        user['imageBinary'].toString().isNotEmpty == false)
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
                                // MODIFICAR Y DAR DE BAJA/ALTA
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: Icon(Icons.edit, color: isUsable ? Colors.blue : Colors.grey),
                                      onPressed: isUsable
                                          ? () async {
                                        final navigator = Navigator.of(context);
                                        final messenger = ScaffoldMessenger.of(context);

                                        setState(() => _isLoading = true);

                                        final servicio = AdminService();
                                        final exito = await servicio.cargarUsuarioPorId(user['id']);

                                        if (!mounted) return;

                                        setState(() => _isLoading = false);

                                        if (exito) {
                                          final fullUserData = servicio.usuarioActual;

                                          final resultado = await navigator.push(
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  EditUserPage(userData: fullUserData),
                                            ),
                                          );

                                          if (resultado == true && mounted) {
                                            setState(() => _isLoading = true);
                                            await _cargarUsuarios();
                                          }
                                        } else {
                                          messenger.showSnackBar(
                                            const SnackBar(
                                                content: Text('Error al obtener los datos'),
                                                backgroundColor: Colors.red),
                                          );
                                        }
                                      }
                                          : null,
                                    ),
                                    IconButton(
                                      icon: Icon(
                                        isUsable ? Icons.delete : Icons.add_circle,
                                        color: isUsable ? Colors.red : Colors.green,
                                      ),
                                      onPressed: () async {
                                        final exito =
                                        await AdminService().alternarEstadoUsuario(user['id']);

                                        if (exito && mounted) {
                                          setState(() {
                                            _users[realIndex]['usable'] = isUsable ? 0 : 1;
                                          });

                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text(isUsable
                                                  ? 'Usuario dado de baja'
                                                  : 'Usuario restaurado'),
                                              backgroundColor: isUsable ? Colors.orange : Colors.green,
                                              duration: const Duration(seconds: 1),
                                            ),
                                          );
                                        } else if (mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(
                                              content:
                                              Text('Error al cambiar el estado del usuario'),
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

                        // CONTROLES VISUALES DE PAGINACIÓN (siempre visibles al pie de la tarjeta)
                        const Divider(height: 1),
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 12.0),
                          decoration: BoxDecoration(
                            color: Colors.grey[50],
                            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // Botón página anterior
                              IconButton(
                                icon: const Icon(Icons.chevron_left),
                                color: safeCurrentPage > 1 ? ICON_COLORS : Colors.grey,
                                onPressed: safeCurrentPage > 1
                                    ? () {
                                  setState(() {
                                    _currentPage = safeCurrentPage - 1;
                                  });
                                }
                                    : null,
                              ),

                              // Indicador de página actual, total y número de usuarios
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                decoration: BoxDecoration(
                                  color: ICON_COLORS.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  'Página $safeCurrentPage de $totalPages (${_users.length} usuarios)',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                    fontSize: 13,
                                  ),
                                ),
                              ),

                              // Botón página siguiente
                              IconButton(
                                icon: const Icon(Icons.chevron_right),
                                color: safeCurrentPage < totalPages ? ICON_COLORS : Colors.grey,
                                onPressed: safeCurrentPage < totalPages
                                    ? () {
                                  setState(() {
                                    _currentPage = safeCurrentPage + 1;
                                  });
                                }
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Espacio inferior para que el botón flotante "Volver" no tape los controles de paginación
              const SizedBox(height: 60),
            ],
          ),
        ),
      ),

      // Botón de Volver abajo a la izquierda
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