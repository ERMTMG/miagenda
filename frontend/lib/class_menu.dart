import 'package:flutter/material.dart';

import 'alta_clase.dart';
import 'api/class_storage_service.dart';
import 'modificar_clase.dart';

// Colores Sikkens
const ICON_COLORS = Color.fromRGBO(168, 101, 140, 1.0);
const BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);

class ClassesMenu extends StatefulWidget {
  const ClassesMenu({super.key});

  @override
  State<ClassesMenu> createState() => _ClassesMenuState();
}

class _ClassesMenuState extends State<ClassesMenu> {
  final ClassStorageService _storage = ClassStorageService();

  List<Map<String, dynamic>> _classes = <Map<String, dynamic>>[];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  Future<void> _loadClasses() async {
    try {
      final List<Map<String, dynamic>> classes = await _storage.loadClasses();
      if (!mounted) return;

      setState(() {
        _classes = classes;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() => _isLoading = false);
      _showMessage('No se pudieron cargar las clases: $error', isError: true);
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
    final Map<String, dynamic>? newClass =
        await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute<Map<String, dynamic>>(
        builder: (context) => const AddClassPage(),
      ),
    );

    if (newClass == null || !mounted) return;

    final List<Map<String, dynamic>> updatedClasses =
        List<Map<String, dynamic>>.from(_classes)..add(newClass);

    try {
      await _storage.saveClasses(updatedClasses);
      if (!mounted) return;

      setState(() => _classes = updatedClasses);
      _showMessage('Clase "${newClass['name']}" creada correctamente');
    } catch (error) {
      await _storage.deleteStoredImage(newClass['imagePath']?.toString());
      _showMessage('No se pudo guardar la clase: $error', isError: true);
    }
  }

  Future<void> _editClass(Map<String, dynamic> classData) async {
    final Map<String, dynamic>? updatedClass =
        await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute<Map<String, dynamic>>(
        builder: (context) => EditClassPage(classData: classData),
      ),
    );

    if (updatedClass == null || !mounted) return;

    final int index = _classes.indexWhere(
      (item) => item['id']?.toString() == updatedClass['id']?.toString(),
    );

    if (index == -1) {
      _showMessage('No se encontró la clase que se quería modificar.', isError: true);
      return;
    }

    final String? oldImagePath = _classes[index]['imagePath']?.toString();
    final String? newImagePath = updatedClass['imagePath']?.toString();

    final List<Map<String, dynamic>> updatedClasses =
        List<Map<String, dynamic>>.from(_classes);
    updatedClasses[index] = updatedClass;

    try {
      await _storage.saveClasses(updatedClasses);
      if (!mounted) return;

      setState(() => _classes = updatedClasses);

      if (oldImagePath != newImagePath) {
        try {
          await _storage.deleteStoredImage(oldImagePath);
        } catch (_) {
          // Un fallo al limpiar una imagen antigua no invalida la edición.
        }
      }

      _showMessage('Clase "${updatedClass['name']}" modificada correctamente');
    } catch (error) {
      if (oldImagePath != newImagePath) {
        try {
          await _storage.deleteStoredImage(newImagePath);
        } catch (_) {
          // Un fallo de limpieza no debe ocultar el error principal.
        }
      }
      _showMessage('No se pudieron guardar los cambios: $error', isError: true);
    }
  }

  Future<void> _deleteClass(Map<String, dynamic> classData) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Eliminar clase'),
          content: Text(
            '¿Seguro que quieres eliminar "${classData['name'] ?? 'esta clase'}"?',
          ),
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
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final int index = _classes.indexWhere(
      (item) => item['id']?.toString() == classData['id']?.toString(),
    );
    if (index == -1) return;

    final List<Map<String, dynamic>> updatedClasses =
        List<Map<String, dynamic>>.from(_classes)..removeAt(index);

    try {
      await _storage.saveClasses(updatedClasses);
      if (!mounted) return;

      setState(() => _classes = updatedClasses);

      try {
        await _storage.deleteStoredImage(classData['imagePath']?.toString());
      } catch (_) {
        // La clase ya está borrada; un fallo al limpiar la imagen no la recupera.
      }

      _showMessage('Clase eliminada correctamente');
    } catch (error) {
      _showMessage('No se pudo eliminar la clase: $error', isError: true);
    }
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
            errorBuilder: (context, error, stackTrace) => const CircleAvatar(
              backgroundColor: Colors.white,
              child: Icon(Icons.school, color: ICON_COLORS),
            ),
          ),
        ),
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
                  onPressed: _isLoading ? null : _addClass,
                  icon: const Icon(Icons.add_location_alt_outlined),
                  label: const Text('Añadir clase'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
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
                        : _classes.isEmpty
                            ? const Center(
                                child: Text(
                                  'Todavía no hay clases. Pulsa «Añadir clase» para crear la primera.',
                                  textAlign: TextAlign.center,
                                ),
                              )
                            : ListView.separated(
                                itemCount: _classes.length,
                                separatorBuilder: (context, index) =>
                                    const Divider(),
                                itemBuilder: (context, index) {
                                  final Map<String, dynamic> singleClass =
                                      _classes[index];

                                  return ListTile(
                                    leading: const CircleAvatar(
                                      backgroundColor: ICON_COLORS,
                                      child: Icon(
                                        Icons.class_,
                                        color: Color.fromRGBO(5, 24, 33, 1.0),
                                      ),
                                    ),
                                    title: Text(
                                      singleClass['name']?.toString() ??
                                          'Sin nombre',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    subtitle: Text(
                                      'Aula: ${singleClass['classroom'] ?? 'No asignada'}',
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          tooltip: 'Modificar clase',
                                          icon: const Icon(
                                            Icons.edit,
                                            color: Colors.blue,
                                          ),
                                          onPressed: () =>
                                              _editClass(singleClass),
                                        ),
                                        IconButton(
                                          tooltip: 'Eliminar clase',
                                          icon: const Icon(
                                            Icons.delete,
                                            color: Colors.red,
                                          ),
                                          onPressed: () =>
                                              _deleteClass(singleClass),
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
