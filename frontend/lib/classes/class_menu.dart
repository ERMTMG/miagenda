import 'dart:convert';

import 'package:flutter/material.dart';

import 'alta_clase.dart' show AddClassPage;
import '../api/class_service.dart';
import '../api/legacy_class_cache_importer.dart';
import 'modificar_clase.dart';
import '../api/arasaac_service.dart';

const ICON_COLORS = Color.fromRGBO(168, 101, 140, 1.0);
const BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);

class ClassesMenu extends StatefulWidget {
  const ClassesMenu({super.key});

  @override
  State<ClassesMenu> createState() => _ClassesMenuState();
}

class _ClassesMenuState extends State<ClassesMenu> {
  final ClassService _classService = ClassService();
  List<dynamic> _classes = [];
  bool _isLoading = true;

  // Variables de estado para la interfaz de paginación
  int _currentPage = 1;
  final int _itemsPerPage = 5;

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  Future<void> _loadClasses() async {
    final classesList = await ClassService().getClasses();

    setState(() {
      _classes = classesList;
      _isLoading = false;
      // Si al recargar la página actual se pasa del total, volvemos a la última válida
      final int maxPages = _classes.isEmpty ? 1 : (_classes.length / _itemsPerPage).ceil();
      if (_currentPage > maxPages) {
        _currentPage = maxPages;
      }
    });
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

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Clases'),
        backgroundColor: ICON_COLORS,
        foregroundColor: Colors.white,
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
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: ElevatedButton.icon(
                  onPressed: () async {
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
                  icon: const Icon(Icons.add_location_alt_outlined),
                  label: const Text('Añadir clase'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: Card(
                  elevation: 3,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : Column(
                      children: [
                        Expanded(
                          child: _classes.isEmpty
                              ? const Center(
                            child: Text(
                              'Todavía no hay clases. Pulsa «Añadir clase» para crear la primera.',
                              textAlign: TextAlign.center,
                            ),
                          )
                              : RefreshIndicator(
                            onRefresh: _loadClasses,
                            child: ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(),
                              itemCount: paginatedClasses.length,
                              separatorBuilder: (_, __) => const Divider(),
                              itemBuilder: (context, index) {
                                final singleClass = paginatedClasses[index];

                                final int classId = singleClass['id'];
                                final String className = singleClass['className']?.toString() ?? 'Sin nombre';
                                final String? pictogramId = singleClass['pictogramId']?.toString();
                                final String members = singleClass['memberCount']?.toString() ?? '0';
                                final String grade = singleClass['classGrade']?.toString() ?? 'No asignado';

                                return ListTile(
                                  leading: (pictogramId != null && pictogramId.isNotEmpty)
                                      ? ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.network(
                                      'https://static.arasaac.org/pictograms/$pictogramId/${pictogramId}_300.png',
                                      width: 50,
                                      height: 50,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) =>
                                      const Icon(Icons.broken_image, size: 40, color: Colors.grey),
                                    ),
                                  )
                                      : const Icon(Icons.school, size: 40, color: Colors.grey),
                                  title: Text(
                                    className,
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Text('Curso: $grade • Miembros: $members'),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'Modificar clase',
                                        icon: const Icon(Icons.edit, color: Colors.blue),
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
                                      IconButton(
                                        tooltip: 'Eliminar clase',
                                        icon: const Icon(Icons.delete, color: Colors.red),
                                        onPressed: () => _confirmarEliminacion(classId),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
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
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                decoration: BoxDecoration(
                                  color: ICON_COLORS.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  'Página $safeCurrentPage de $totalPages (${_classes.length} clases)',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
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

              // Espacio inferior para que el botón flotante "Volver" no tape la barra
              const SizedBox(height: 60),
            ],
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pop(context),
        backgroundColor: ICON_COLORS,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.arrow_back),
        label: const Text('Volver'),
      ),
    );
  }
}