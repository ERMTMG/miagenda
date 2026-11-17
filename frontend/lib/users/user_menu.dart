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
  final TextEditingController _searchController = TextEditingController();

  // LISTA DE USUARIOS MOSTRADOS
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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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

    final Color pillLilacColor = ICON_COLORS.withOpacity(0.35);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Lista de usuarios',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.w500),
        ),
        centerTitle: true,
        backgroundColor: ICON_COLORS,
        automaticallyImplyLeading: false,
        leadingWidth: 90,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12.0, top: 6.0, bottom: 6.0),
          child: Image.asset(
            'imgs/seluvis.png',
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(Icons.person, color: Colors.white),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Actualizar desde el servidor',
            onPressed: _isLoading ? null : () {
              setState(() => _isLoading = true);
              _cargarUsuarios();
            },
            icon: const Icon(Icons.refresh, color: Colors.black),
          ),
          const Padding(
            padding: EdgeInsets.only(right: 12.0),
            child: Icon(Icons.account_circle_outlined, color: Colors.black, size: 36),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // FILA SUPERIOR: Botón Dar alta (+), Barra de Búsqueda y Botón de Filtro
              Row(
                children: [
                  // Botón Dar alta usuario (+)
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () async {
                      final resultado = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AddUserPage(),
                        ),
                      );

                      if (resultado == true) {
                        setState(() {
                          _isLoading = true;
                        });
                        await _cargarUsuarios();
                      }
                    },
                    child: Container(
                      width: 58,
                      height: 44,
                      decoration: BoxDecoration(
                        color: pillLilacColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Center(
                        child: Icon(Icons.add_circle, color: Colors.white, size: 26),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Barra de búsqueda
                  Expanded(
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: pillLilacColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: TextField(
                        controller: _searchController,
                        decoration: const InputDecoration(
                          hintText: 'Buscar...',
                          hintStyle: TextStyle(color: Colors.black54, fontSize: 14),
                          prefixIcon: Icon(Icons.search, color: Colors.black87, size: 22),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Botón de filtro
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      // Espacio reservado para el filtrado en API
                    },
                    child: Container(
                      width: 58,
                      height: 44,
                      decoration: BoxDecoration(
                        color: pillLilacColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Center(
                        child: Icon(Icons.filter_alt_outlined, color: Colors.black87, size: 24),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // LISTA DE USUARIOS CON DISEÑO DE CÁPSULAS Y BOTONES EXTERNOS
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator(color: ICON_COLORS))
                    : paginatedUsers.isEmpty
                    ? const Center(
                  child: Text(
                    'No hay usuarios para mostrar',
                    style: TextStyle(color: Colors.black54),
                  ),
                )
                    : ListView.separated(
                  itemCount: paginatedUsers.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final user = paginatedUsers[index];
                    final int realIndex = startIndex + index;

                    // 1. Determinamos si está dado de alta
                    final bool isUsable = user['usable'] == true || user['usable'] == 1;

                    // 2. Definimos colores y opacidades según su estado
                    final Color textColor = isUsable ? Colors.black87 : Colors.grey;
                    final double imageOpacity = isUsable ? 1.0 : 0.4;

                    return Row(
                      children: [
                        // Cápsula gris principal del usuario
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            decoration: BoxDecoration(
                              color: Colors.grey[300],
                              borderRadius: BorderRadius.circular(25),
                            ),
                            child: Row(
                              children: [
                                Opacity(
                                  opacity: imageOpacity,
                                  child: CircleAvatar(
                                    radius: 18,
                                    backgroundColor: ICON_COLORS.withOpacity(0.25),
                                    backgroundImage: (user['imageBinary'] != null &&
                                        user['imageBinary'].toString().isNotEmpty)
                                        ? MemoryImage(base64Decode(user['imageBinary']))
                                        : null,
                                    child: (user['imageBinary'] == null ||
                                        user['imageBinary'].toString().isEmpty)
                                        ? const Icon(
                                      Icons.person,
                                      color: Colors.black87,
                                      size: 20,
                                    )
                                        : null,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        user['name'] ?? 'Sin nombre',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w500,
                                          color: textColor,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        'Rol: ${_nombresRoles[user['role']] ?? user['role'] ?? 'Desconocido'}',
                                        style: TextStyle(fontSize: 12, color: textColor),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(width: 8),

                        // Botón circular Editar
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: Colors.grey[300],
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            tooltip: 'Modificar usuario',
                            icon: Icon(
                              Icons.edit_outlined,
                              color: isUsable ? Colors.black87 : Colors.grey,
                              size: 22,
                            ),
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
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            }
                                : null,
                          ),
                        ),

                        const SizedBox(width: 8),

                        // Botón circular Dar de baja / Restaurar
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: Colors.grey[300],
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            tooltip: isUsable ? 'Dar de baja' : 'Restaurar usuario',
                            icon: Icon(
                              isUsable ? Icons.delete_outline : Icons.add_circle_outline,
                              color: isUsable ? Colors.black87 : Colors.green[700],
                              size: 22,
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
                                    content: Text('Error al cambiar el estado del usuario'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            },
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),

              const SizedBox(height: 12),

              // CONTROLES DE PAGINACIÓN EN PÍLDORAS LILA SUAVE
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Flecha izquierda
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: safeCurrentPage > 1
                        ? () {
                      setState(() {
                        _currentPage = safeCurrentPage - 1;
                      });
                    }
                        : null,
                    child: Container(
                      width: 60,
                      height: 38,
                      decoration: BoxDecoration(
                        color: pillLilacColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        Icons.play_arrow_outlined,
                        textDirection: TextDirection.rtl,
                        color: safeCurrentPage > 1 ? Colors.black87 : Colors.black26,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Texto central de páginas y elementos
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
                    decoration: BoxDecoration(
                      color: pillLilacColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Página $safeCurrentPage-$totalPages (${_users.length} usuarios)',
                      style: const TextStyle(
                        color: Colors.black87,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Flecha derecha
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: safeCurrentPage < totalPages
                        ? () {
                      setState(() {
                        _currentPage = safeCurrentPage + 1;
                      });
                    }
                        : null,
                    child: Container(
                      width: 60,
                      height: 38,
                      decoration: BoxDecoration(
                        color: pillLilacColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        Icons.play_arrow_outlined,
                        color: safeCurrentPage < totalPages ? Colors.black87 : Colors.black26,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // BOTÓN VOLVER ABAJO A LA IZQUIERDA
              Align(
                alignment: Alignment.centerLeft,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ICON_COLORS,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                    elevation: 0,
                  ),
                  child: const Text('Volver', style: TextStyle(fontSize: 14)),
                ),
              ),
            ],
          ),
        ),
      ),

      // PIE DE PÁGINA COPYRIGHT
      bottomNavigationBar: Container(
        color: Colors.grey[300],
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: const Row(
          children: [
            Icon(Icons.copyright, size: 14, color: Colors.black87),
            SizedBox(width: 8),
            Text(
              'Copyright Seluvis, 2026',
              style: TextStyle(color: Colors.black87, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}