import 'dart:convert';

import 'package:flutter/material.dart';

import 'alta_clase.dart' show AddClassPage;
import 'api/class_service.dart';
import 'api/legacy_class_cache_importer.dart';
import 'modificar_clase.dart';
import 'api/arasaac_service.dart';

const ICON_COLORS = Color.fromRGBO(168, 101, 140, 1.0);
const BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);

class ClassesMenu extends StatefulWidget {
  const ClassesMenu({super.key});

  @override
  State<ClassesMenu> createState() => _ClassesMenuState();
}

class _ClassesMenuState extends State<ClassesMenu> {
  final ClassService _classService = ClassService();
  List <dynamic> _classes = [];
  bool _isLoading = true;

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
    });

  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Clases'),
        backgroundColor: ICON_COLORS,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Image.asset(
            'imgs/seluvis.png',
            fit: BoxFit.fill,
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
                    // Esperamos a que la pantalla de alta termine
                    final resultado = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AddClassPage(),
                      ),
                    );

                    // Si recibimos 'true', significa que se guardó bien en la API
                    if (resultado == true) {
                      // 1. Mostramos el spinner de carga
                      setState(() {
                        _isLoading = true;
                      });

                      // 2. Volvemos a pedirle a la API la lista actualizada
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
                        : _classes.isEmpty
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
                                      itemCount: _classes.length,
                                      separatorBuilder: (_, __) => const Divider(),
                                      itemBuilder: (context, index) {
                                        final singleClass = _classes[index];

// 1. Extraemos de forma segura los nuevos campos del JSON
                                        final String className = singleClass['className']?.toString() ?? 'Sin nombre';
                                        final String? pictogramId = singleClass['pictogramId']?.toString();
                                        final String members = singleClass['membercount']?.toString() ?? '0';
                                        final String grade = singleClass['classGrade']?.toString() ?? 'No asignado';

                                        return ListTile(
                                          // 2. Cargamos el pictograma de ARASAAC usando el ID
                                          leading: (pictogramId != null && pictogramId.isNotEmpty)
                                              ? ClipRRect(
                                            borderRadius: BorderRadius.circular(8),
                                            child: Image.network(
                                              'https://static.arasaac.org/pictograms/$pictogramId/${pictogramId}_300.png',
                                              width: 50,
                                              height: 50,
                                              fit: BoxFit.cover,
                                              errorBuilder: (context, error, stackTrace) => const Icon(Icons.broken_image, size: 40, color: Colors.grey),
                                            ),
                                          )
                                              : const Icon(Icons.school, size: 40, color: Colors.grey),

                                          // 3. Mostramos el nombre de la clase
                                          title: Text(
                                            className,
                                            style: const TextStyle(fontWeight: FontWeight.bold),
                                          ),

                                          // 4. Actualizamos el subtítulo con el curso y miembros
                                          subtitle: Text('Curso: $grade • Miembros: $members'),

                                          // 5. Botones de acción
                                          trailing: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              IconButton(
                                                tooltip: 'Modificar clase',
                                                icon: const Icon(Icons.edit, color: Colors.blue),
                                                onPressed: () {
                                                  // Acción de editar (e.g., Navigator.push a modificar_clase)
                                                },
                                              ),
                                              IconButton(
                                                tooltip: 'Eliminar clase',
                                                icon: const Icon(Icons.delete, color: Colors.red),
                                                onPressed: () {
                                                  // Acción de eliminar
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
              ),
            ],
          ),
        ),
      ),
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
