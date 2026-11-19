import 'package:flutter/material.dart';
import 'AltaUsuario.dart';
import 'package:frontend/api/admin_service.dart';
import 'dart:convert';
import 'modificar_usuario.dart';
import 'dart:async';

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
  int _totalPages = 1;
  int _totalUsers = 0;
  final int _itemsPerPage = 8;
  Timer? _debounce;

  final Map<String, String> _nombresRoles = {
    'student': 'Estudiante',
    'professional': 'Profesional',
    'family-tutor': 'Tutor Familiar',
    'administrator': 'Administrador',
  };

  // Estado de filtro y ordenación
  String _selectedFilter = 'none';
  String _selectedOrder = 'default';

  final Map<String, String> _opcionesFiltro = {
    'none': 'Todos',
    'usable': 'Activos',
    'notusable': 'Dados de baja',
    'student': 'Estudiantes',
    'professional': 'Profesionales',
    'family-tutor': 'Tutores Familiares',
    'administrator': 'Administradores',
  };

  final Map<String, String> _opcionesOrden = {
    'default': 'Por defecto',
    'username': 'Nombre (A-Z)',
    'role': 'Rol',
  };

  @override
  void initState() {
    super.initState();
    _cargarUsuarios(); // Se llama automáticamente al abrir el menú
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    setState(() {
      // Si escribe un nombre, desactivamos el filtro de categoría
      if (query.trim().isNotEmpty && _selectedFilter != 'none') {
        _selectedFilter = 'none';
      }
    });

    if (_debounce?.isActive ?? false) _debounce!.cancel();

    _debounce = Timer(const Duration(milliseconds: 400), () {
      _cargarUsuarios(page: 1);
    });
  }

  Future<void> _cargarUsuarios({int? page}) async {
    final int targetPage = page ?? _currentPage;
    final String searchTerm = _searchController.text.trim();

    if (!_isLoading) {
      setState(() => _isLoading = true);
    }

    // Prioridad: si hay texto buscamos por 'name', si no usamos _selectedFilter
    final String activeFilter = searchTerm.isNotEmpty ? 'name' : _selectedFilter;

    final servicio = AdminService();
    final usuariosApi = await servicio.obtenerUsuariosPaginados(
      targetPage,
      pageSize: _itemsPerPage,
      filter: activeFilter,
      filterTerm: searchTerm.isNotEmpty ? searchTerm : null,
      order: _selectedOrder,
    );

    if (!mounted) return;

    final int safeTotalPages = servicio.totalPages < 1 ? 1 : servicio.totalPages;

    setState(() {
      _users = usuariosApi;
      _totalPages = safeTotalPages;
      _totalUsers = servicio.totalUsers;
      _currentPage = targetPage.clamp(1, _totalPages);
      _isLoading = false;
    });
  }

  void _mostrarMenuFiltros() {
    String tempFilter = _selectedFilter;
    String tempOrder = _selectedOrder;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey[400],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Filtrar usuarios',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _opcionesFiltro.entries.map((entry) {
                        final isSelected = tempFilter == entry.key;
                        return ChoiceChip(
                          label: Text(entry.value),
                          selected: isSelected,
                          selectedColor: ICON_COLORS,
                          backgroundColor: Colors.grey[200],
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : Colors.black87,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                          ),
                          onSelected: (_) {
                            setModalState(() => tempFilter = entry.key);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Ordenar por',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _opcionesOrden.entries.map((entry) {
                        final isSelected = tempOrder == entry.key;
                        return ChoiceChip(
                          label: Text(entry.value),
                          selected: isSelected,
                          selectedColor: ICON_COLORS,
                          backgroundColor: Colors.grey[200],
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : Colors.black87,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                          ),
                          onSelected: (_) {
                            setModalState(() => tempOrder = entry.key);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () {
                            Navigator.pop(context);
                            setState(() {
                              _selectedFilter = 'none';
                              _selectedOrder = 'default';
                            });
                            _cargarUsuarios(page: 1);
                          },
                          child: const Text('Limpiar', style: TextStyle(color: Colors.black54)),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.pop(context);
                            // Si se aplica un filtro distinto de 'none', vaciamos la búsqueda de texto
                            if (tempFilter != 'none') {
                              _debounce?.cancel();
                              _searchController.clear();
                            }
                            setState(() {
                              _selectedFilter = tempFilter;
                              _selectedOrder = tempOrder;
                            });
                            _cargarUsuarios(page: 1);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: ICON_COLORS,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          child: const Text('Aplicar'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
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
                        textInputAction: TextInputAction.search,
                        onChanged: _onSearchChanged,
                        onSubmitted: (_) {
                          _debounce?.cancel();
                          _cargarUsuarios(page: 1);
                        },
                        decoration: InputDecoration(
                          hintText: 'Buscar...',
                          hintStyle: const TextStyle(color: Colors.black54, fontSize: 14),
                          prefixIcon: const Icon(Icons.search, color: Colors.black87, size: 22),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                            icon: const Icon(Icons.clear, color: Colors.black54, size: 20),
                            onPressed: () {
                              _searchController.clear();
                              _debounce?.cancel();
                              _cargarUsuarios(page: 1);
                            },
                          )
                              : null,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Botón de filtro
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: _mostrarMenuFiltros,
                    child: Container(
                      width: 58,
                      height: 44,
                      decoration: BoxDecoration(
                        color: (_selectedFilter != 'none' || _selectedOrder != 'default')
                            ? ICON_COLORS
                            : pillLilacColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Center(
                        child: Icon(
                          (_selectedFilter != 'none' || _selectedOrder != 'default')
                              ? Icons.filter_alt
                              : Icons.filter_alt_outlined,
                          color: (_selectedFilter != 'none' || _selectedOrder != 'default')
                              ? Colors.white
                              : Colors.black87,
                          size: 24,
                        ),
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
                    : _users.isEmpty
              ? const Center(
                child: Text(
                  'No hay usuarios para mostrar',
                  style: TextStyle(color: Colors.black54),
                ),
              )
              : ListView.separated(
                itemCount: _users.length,
                separatorBuilder: (context, index) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final user = _users[index];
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
                                  _users[index]['usable'] = isUsable ? 0 : 1;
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
    onTap: (_currentPage > 1 && !_isLoading)
    ? () => _cargarUsuarios(page: _currentPage - 1)
        : null,
    child: Container(
    width: 60,
    height: 38,
    decoration: BoxDecoration(
    color: pillLilacColor,
    borderRadius: BorderRadius.circular(20),
    ),
    child: Transform.flip(
      flipX: true,
      child: Icon(
        Icons.play_arrow_outlined,
        textDirection: TextDirection.rtl,
        color: (_currentPage > 1 && !_isLoading) ? Colors.black87 : Colors.black26,
      ),
    )

    ),
    ),
    const SizedBox(width: 10),

    // Texto central de páginas y total real del servidor
    Container(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
    decoration: BoxDecoration(
    color: pillLilacColor,
    borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
    'Página $_currentPage-$_totalPages ($_totalUsers usuarios)',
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
    onTap: (_currentPage < _totalPages && !_isLoading)
    ? () => _cargarUsuarios(page: _currentPage + 1)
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
    color: (_currentPage < _totalPages && !_isLoading) ? Colors.black87 : Colors.black26,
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