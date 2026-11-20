import 'dart:convert';

import 'package:flutter/material.dart';

import 'alta_clase.dart' show AddClassPage;
import '../api/class_service.dart';
import '../api/legacy_class_cache_importer.dart';
import 'modificar_clase.dart';
import '../api/arasaac_service.dart';
import 'dart:async';

const ICON_COLORS = Color.fromRGBO(168, 101, 140, 1.0);
const BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);

class ClassesMenu extends StatefulWidget {
  const ClassesMenu({super.key});

  @override
  State<ClassesMenu> createState() => _ClassesMenuState();
}

class _ClassesMenuState extends State<ClassesMenu> {
  final ClassService _classService = ClassService();
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  List<dynamic> _classes = [];
  bool _isLoading = true;

  // Variables de estado para la paginación en servidor (8 en 8)
  int _currentPage = 1;
  int _totalPages = 1;
  int _totalClasses = 0;
  final int _itemsPerPage = 8;

  // Campo sobre el que busca el buscador ('name' o 'grade') y ordenación
  String _searchField = 'name';
  String _selectedOrder = 'default';

  final Map<String, String> _opcionesCampoBusqueda = {
    'name': 'Nombre de clase',
    'grade': 'Curso / Grado',
  };

  final Map<String, String> _opcionesOrden = {
    'default': 'Por defecto',
    'name': 'Nombre (A-Z)',
    'grade': 'Curso / Grado',
  };

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    setState(() {}); // Para mostrar/ocultar el botón X de limpiar
    if (_debounce?.isActive ?? false) _debounce!.cancel();

    _debounce = Timer(const Duration(milliseconds: 400), () {
      _loadClasses(page: 1);
    });
  }

  Future<void> _loadClasses({int? page}) async {
    final int targetPage = page ?? _currentPage;
    final String searchTerm = _searchController.text.trim();

    if (!_isLoading) {
      setState(() => _isLoading = true);
    }

    final classesList = await _classService.getClasses(
      targetPage,
      pageSize: _itemsPerPage,
      filter: searchTerm.isNotEmpty ? _searchField : 'none',
      filterTerm: searchTerm.isNotEmpty ? searchTerm : null,
      order: _selectedOrder,
    );

    if (!mounted) return;

    final int safeTotalPages = _classService.totalPages < 1 ? 1 : _classService.totalPages;

    setState(() {
      _classes = classesList;
      _totalPages = safeTotalPages;
      _totalClasses = _classService.totalClasses;
      _currentPage = targetPage.clamp(1, _totalPages);
      _isLoading = false;
    });
  }

  void _mostrarMenuFiltros() {
    String tempSearchField = _searchField;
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
                      'Buscar por',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _opcionesCampoBusqueda.entries.map((entry) {
                        final isSelected = tempSearchField == entry.key;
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
                            setModalState(() => tempSearchField = entry.key);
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
                              _searchField = 'name';
                              _selectedOrder = 'default';
                            });
                            _loadClasses(page: 1);
                          },
                          child: const Text('Limpiar', style: TextStyle(color: Colors.black54)),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.pop(context);
                            setState(() {
                              _searchField = tempSearchField;
                              _selectedOrder = tempOrder;
                            });
                            _loadClasses(page: 1);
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

  Future<void> _confirmarEliminacion(int classId) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Eliminar clase'),
          content: Text('¿Estás seguro de que deseas eliminar la clase "$classId"? Esta acción no se puede deshacer.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar', style: TextStyle(color: Colors.black)),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );

    if (confirmar == true) {
      setState(() => _isLoading = true);

      final exito = await _classService.deleteClass(classId);

      if (!mounted) return;

      if (exito) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Clase eliminada'), backgroundColor: Colors.green),
        );
        await _loadClasses(); // Recargamos la lista
      } else {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al eliminar la clase'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Cálculo visual de páginas sobre la lista actual
    final int totalPages = (_classes.isEmpty) ? 1 : (_classes.length / _itemsPerPage).ceil();
    final int safeCurrentPage = _currentPage.clamp(1, totalPages);
    final int startIndex = (safeCurrentPage - 1) * _itemsPerPage;
    final int endIndex = (startIndex + _itemsPerPage > _classes.length)
        ? _classes.length
        : startIndex + _itemsPerPage;
    final List<dynamic> paginatedClasses = _classes.isEmpty
        ? []
        : _classes.sublist(startIndex, endIndex);

    final Color pillLilacColor = ICON_COLORS.withOpacity(0.35);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Lista de clases',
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
            errorBuilder: (_, __, ___) => const Icon(Icons.school, color: Colors.white),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Actualizar desde el servidor',
            onPressed: _isLoading ? null : _loadClasses,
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
              // FILA SUPERIOR: Botón Añadir (+), Barra de Búsqueda y Botón de Filtro
              Row(
                children: [
                  // Botón Añadir clase (+)
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () async {
                      final resultado = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AddClassPage(),
                        ),
                      );

                      if (resultado == true) {
                        setState(() {
                          _isLoading = true;
                        });
                        await _loadClasses();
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
                          _loadClasses(page: 1);
                        },
                        decoration: InputDecoration(
                          hintText: _searchField == 'grade'
                              ? 'Buscar por curso...'
                              : 'Buscar por nombre...',
                          hintStyle: const TextStyle(color: Colors.black54, fontSize: 14),
                          prefixIcon: const Icon(Icons.search, color: Colors.black87, size: 22),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                            icon: const Icon(Icons.clear, color: Colors.black54, size: 20),
                            onPressed: () {
                              _searchController.clear();
                              _debounce?.cancel();
                              _loadClasses(page: 1);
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
                        color: (_searchField != 'name' || _selectedOrder != 'default')
                            ? ICON_COLORS
                            : pillLilacColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Center(
                        child: Icon(
                          (_searchField != 'name' || _selectedOrder != 'default')
                              ? Icons.filter_alt
                              : Icons.filter_alt_outlined,
                          color: (_searchField != 'name' || _selectedOrder != 'default')
                              ? Colors.white
                              : Colors.black87,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
              ),

              const SizedBox(height: 20),

              // LISTA DE CLASES CON DISEÑO DE CÁPSULAS Y BOTONES EXTERNOS
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator(color: ICON_COLORS))
                    : _classes.isEmpty
                    ? const Center(
                  child: Text(
                    'Todavía no hay clases. Pulsa «+» para crear la primera.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.black54),
                  ),
                )
                    : RefreshIndicator(
                  onRefresh: _loadClasses,
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: paginatedClasses.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final singleClass = paginatedClasses[index];

                      final int classId = singleClass['id'];
                      final String className = singleClass['className']?.toString() ?? 'Sin nombre';
                      final String? pictogramId = singleClass['pictogramId']?.toString();
                      final String members = singleClass['memberCount']?.toString() ?? '0';
                      final String grade = singleClass['classGrade']?.toString() ?? 'No asignado';

                      return Row(
                        children: [
                          // Cápsula gris principal de la clase
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              decoration: BoxDecoration(
                                color: Colors.grey[300],
                                borderRadius: BorderRadius.circular(25),
                              ),
                              child: Row(
                                children: [
                                  if (pictogramId != null && pictogramId.isNotEmpty) ...[
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.network(
                                        'https://static.arasaac.org/pictograms/$pictogramId/${pictogramId}_300.png',
                                        width: 36,
                                        height: 36,
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) =>
                                        const Icon(Icons.broken_image, size: 30, color: Colors.grey),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                  ],
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          className,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w500,
                                            color: Colors.black87,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          'Curso: $grade • Miembros: $members',
                                          style: const TextStyle(fontSize: 12, color: Colors.black54),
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
                              tooltip: 'Modificar clase',
                              icon: const Icon(Icons.edit_outlined, color: Colors.black87, size: 22),
                              onPressed: () async {
                                final resultado = await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => EditClassPage(classData: singleClass),
                                  ),
                                );

                                if (resultado == true) {
                                  setState(() => _isLoading = true);
                                  await _loadClasses();
                                }
                              },
                            ),
                          ),

                          const SizedBox(width: 8),

                          // Botón circular Eliminar
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: Colors.grey[300],
                              shape: BoxShape.circle,
                            ),
                            child: IconButton(
                              tooltip: 'Eliminar clase',
                              icon: const Icon(Icons.delete_outline, color: Colors.black87, size: 22),
                              onPressed: () => _confirmarEliminacion(classId),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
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
                        ? () => _loadClasses(page: _currentPage - 1)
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
                          color: (_currentPage > 1 && !_isLoading)
                              ? Colors.black87
                              : Colors.black26,
                        ),
                      ),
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
                      'Página $_currentPage-$_totalPages ($_totalClasses clases)',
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
                        ? () => _loadClasses(page: _currentPage + 1)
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
                        color: (_currentPage < _totalPages && !_isLoading)
                            ? Colors.black87
                            : Colors.black26,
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