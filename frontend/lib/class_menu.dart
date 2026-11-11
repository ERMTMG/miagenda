import 'dart:convert';

import 'package:flutter/material.dart';

import 'alta_clase.dart' show AddClassPage;
import 'api/class_service.dart';
import 'api/legacy_class_cache_importer.dart';
import 'modificar_clase.dart';

const ICON_COLORS = Color.fromRGBO(168, 101, 140, 1.0);
const BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);

class ClassesMenu extends StatefulWidget {
  const ClassesMenu({super.key});

  @override
  State<ClassesMenu> createState() => _ClassesMenuState();
}

class _ClassesMenuState extends State<ClassesMenu> {
  final ClassService _classService = ClassService();
  late final LegacyClassCacheImporter _legacyImporter =
      LegacyClassCacheImporter(api: _classService);
  List<Map<String, dynamic>> _classes = <Map<String, dynamic>>[];
  bool _isLoading = true;
  bool _isWorking = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  @override
  void dispose() {
    _classService.close();
    super.dispose();
  }

  Future<void> _loadClasses() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    }

    try {
      // La lista siempre se obtiene por HTTP desde el backend (MariaDB).
      var classes = await _classService.getClasses();
      int migratedCount = 0;
      String? migrationWarning;

      // Importa una sola vez los datos del almacenamiento local de la versión
      // anterior. La caché solo se vacía después de confirmar todos los POST.
      try {
        migratedCount = await _legacyImporter.importIfPresent(classes);
        if (migratedCount > 0) {
          classes = await _classService.getClasses();
        }
      } catch (migrationError) {
        migrationWarning = migrationError.toString();
      }

      if (!mounted) return;
      setState(() {
        _classes = classes;
        _isLoading = false;
        _loadError = null;
      });
      if (migratedCount > 0) {
        _showMessage('$migratedCount clase(s) antigua(s) importada(s) en la base de datos.');
      }
      if (migrationWarning != null) {
        _showMessage('La lista del servidor está disponible, pero no se pudo terminar la importación local: $migrationWarning', isError: true);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = error.toString();
      });
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Colors.red : Colors.green,
        ),
      );
  }

  Future<void> _addClass() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(builder: (_) => const AddClassPage()),
    );
    if (result == true && mounted) {
      await _loadClasses();
      _showMessage('Clase creada y guardada en la base de datos.');
    }
  }

  Future<void> _editClass(Map<String, dynamic> classData) async {
    final className = (classData['className'] ?? classData['name'] ?? '').toString();
    try {
      // La imagen completa solo se descarga al abrir la edición, no en cada listado.
      final details = await _classService.getClassByName(className);
      if (!mounted) return;
      final result = await Navigator.push<bool>(
        context,
        MaterialPageRoute<bool>(
          builder: (_) => EditClassPage(classData: details),
        ),
      );
      if (result == true && mounted) {
        await _loadClasses();
        _showMessage('Cambios guardados en la base de datos.');
      }
    } catch (error) {
      _showMessage('No se pudo abrir la clase: $error', isError: true);
    }
  }

  Future<void> _deleteClass(Map<String, dynamic> classData) async {
    final className = (classData['className'] ?? classData['name'] ?? '').toString();
    if (className.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar clase'),
        content: Text('¿Seguro que quieres eliminar "$className"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isWorking = true);
    try {
      // El borrado se realiza en el servidor; no se elimina solo de la lista visual.
      await _classService.deleteClass(className);
      await _loadClasses();
      _showMessage('Clase eliminada de la base de datos.');
    } catch (error) {
      _showMessage('No se pudo eliminar la clase: $error', isError: true);
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  Widget _classLeading(Map<String, dynamic> classData) {
    final encoded = classData['imageBinary']?.toString();
    if (encoded != null && encoded.isNotEmpty) {
      try {
        return CircleAvatar(
          backgroundColor: ICON_COLORS,
          backgroundImage: MemoryImage(base64Decode(encoded)),
        );
      } catch (_) {
        // Si una imagen antigua está dañada, se muestra el icono estándar.
      }
    }
    return const CircleAvatar(
      backgroundColor: ICON_COLORS,
      child: Icon(Icons.class_, color: Color.fromRGBO(5, 24, 33, 1.0)),
    );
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
                  onPressed: (_isLoading || _isWorking) ? null : _addClass,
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
                        : _loadError != null
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.cloud_off, size: 42, color: Colors.redAccent),
                                      const SizedBox(height: 12),
                                      const Text('No se pudieron cargar las clases del servidor.'),
                                      const SizedBox(height: 8),
                                      Text(_loadError!, textAlign: TextAlign.center),
                                      const SizedBox(height: 12),
                                      ElevatedButton.icon(
                                        onPressed: _loadClasses,
                                        icon: const Icon(Icons.refresh),
                                        label: const Text('Reintentar'),
                                      ),
                                    ],
                                  ),
                                ),
                              )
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
                                        return ListTile(
                                          leading: _classLeading(singleClass),
                                          title: Text(
                                            singleClass['className']?.toString() ??
                                                singleClass['name']?.toString() ?? 'Sin nombre',
                                            style: const TextStyle(fontWeight: FontWeight.bold),
                                          ),
                                          subtitle: Text(
                                            'Aula: ${singleClass['classroom'] ?? 'No asignada'}',
                                          ),
                                          trailing: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              IconButton(
                                                tooltip: 'Modificar clase',
                                                icon: const Icon(Icons.edit, color: Colors.blue),
                                                onPressed: _isWorking ? null : () => _editClass(singleClass),
                                              ),
                                              IconButton(
                                                tooltip: 'Eliminar clase',
                                                icon: const Icon(Icons.delete, color: Colors.red),
                                                onPressed: _isWorking ? null : () => _deleteClass(singleClass),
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
