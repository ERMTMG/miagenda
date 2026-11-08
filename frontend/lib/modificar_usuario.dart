import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

// Colores Sikkens
const ICON_COLORS = Color.fromRGBO(168, 101, 140, 1.0); // lila (y7.27.43)
const BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);

class EditUserPage extends StatefulWidget {
  final Map<String, dynamic> userData;

  const EditUserPage({super.key, required this.userData});

  @override
  State<EditUserPage> createState() => _EditUserPageState();
}

class _EditUserPageState extends State<EditUserPage> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _lastNameController;

  File? _selectedImage;
  String? _currentImagePath;
  final ImagePicker _picker = ImagePicker();

  String _selectedRole = 'Alumno';

  List<TextEditingController> _allergensControllers = [];
  List<TextEditingController> _studentsControllers = [];

  @override
  void initState() {
    super.initState();

    // Cargar datos previos del usuario
    _nameController = TextEditingController(text: widget.userData['name'] ?? widget.userData['user_name'] ?? '');
    _lastNameController = TextEditingController(text: widget.userData['lastName'] ?? widget.userData['user_lastname'] ?? '');
    _selectedRole = widget.userData['role'] ?? widget.userData['user_type'] ?? 'Alumno';
    _currentImagePath = widget.userData['imagePath'];

    // Cargar lista de alérgenos si existen
    List dynamicAllergens = widget.userData['allergens'] ?? [];
    if (dynamicAllergens.isNotEmpty) {
      _allergensControllers = dynamicAllergens
          .map((a) => TextEditingController(text: a.toString()))
          .toList();
    } else {
      _allergensControllers = [TextEditingController()];
    }

    // Cargar lista de alumnos a cargo si existen
    List dynamicStudents = widget.userData['assignedStudents'] ?? [];
    if (dynamicStudents.isNotEmpty) {
      _studentsControllers = dynamicStudents
          .map((s) => TextEditingController(text: s.toString()))
          .toList();
    } else {
      _studentsControllers = [TextEditingController()];
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _lastNameController.dispose();
    for (var controller in _allergensControllers) {
      controller.dispose();
    }
    for (var controller in _studentsControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _addAllergenField() {
    setState(() {
      _allergensControllers.add(TextEditingController());
    });
  }

  void _removeAllergenField(int index) {
    if (_allergensControllers.length > 1) {
      setState(() {
        _allergensControllers[index].dispose();
        _allergensControllers.removeAt(index);
      });
    }
  }

  void _addStudentField() {
    setState(() {
      _studentsControllers.add(TextEditingController());
    });
  }

  void _removeStudentField(int index) {
    if (_studentsControllers.length > 1) {
      setState(() {
        _studentsControllers[index].dispose();
        _studentsControllers.removeAt(index);
      });
    }
  }

  Future<void> _pickImage() async {
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
    }
  }

  void _updateUser() {
    if (_formKey.currentState!.validate()) {
      final updatedUser = {
        'id': widget.userData['id'],
        'name': _nameController.text.trim(),
        'lastName': _lastNameController.text.trim(),
        'role': _selectedRole,
        'imagePath': _selectedImage?.path ?? _currentImagePath,
        'allergens': _selectedRole == 'Alumno'
            ? _allergensControllers.map((c) => c.text.trim()).where((t) => t.isNotEmpty).toList()
            : [],
        'assignedStudents': _selectedRole == 'Tutor'
            ? _studentsControllers.map((c) => c.text.trim()).where((t) => t.isNotEmpty).toList()
            : [],
      };

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Usuario "${updatedUser['name']}" modificado correctamente'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, updatedUser);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Image.asset(
            'imgs/seluvis.png',
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => const CircleAvatar(
              backgroundColor: ICON_COLORS,
              child: Text('Logo', style: TextStyle(color: Colors.white, fontSize: 10)),
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle_outlined, color: Colors.black, size: 36),
            onPressed: () {},
          ),
        ],
        backgroundColor: ICON_COLORS,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 10),
                const Text(
                  'Modificar usuario',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 20),

                // Campo Nombre
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    hintText: 'Nombre',
                    filled: true,
                    fillColor: Colors.grey[300],
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  validator: (value) =>
                  (value == null || value.trim().isEmpty) ? 'Por favor, mete el nombre' : null,
                ),
                const SizedBox(height: 12),

                // Campo Apellidos
                TextFormField(
                  controller: _lastNameController,
                  decoration: InputDecoration(
                    hintText: 'Apellidos',
                    filled: true,
                    fillColor: Colors.grey[300],
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  validator: (value) =>
                  (value == null || value.trim().isEmpty) ? 'Por favor, mete los apellidos' : null,
                ),
                const SizedBox(height: 20),

                // Vista previa de la imagen
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 110,
                      height: 95,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: Colors.grey[400]!),
                      ),
                      child: _selectedImage != null
                          ? ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: Image.file(_selectedImage!, fit: BoxFit.cover),
                      )
                          : (_currentImagePath != null && _currentImagePath!.isNotEmpty)
                          ? ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: Image.file(File(_currentImagePath!), fit: BoxFit.cover),
                      )
                          : const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_photo_alternate_outlined, size: 48, color: Colors.grey),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.drive_folder_upload_outlined, size: 34, color: Colors.black),
                          onPressed: _pickImage,
                        ),
                        ElevatedButton(
                          onPressed: _pickImage,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey[300],
                            foregroundColor: Colors.black,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                          ),
                          child: const Text('Cambiar', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Selector de Rol
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '¿De quién se trata?',
                    style: TextStyle(fontSize: 14, color: Colors.black),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Row(
                    children: ['Alumno', 'Profesional', 'Tutor'].map((role) {
                      final isSelected = _selectedRole == role;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedRole = role;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: isSelected ? Colors.grey[400] : Colors.transparent,
                              borderRadius: BorderRadius.circular(25),
                            ),
                            child: Text(
                              role,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                color: Colors.black,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 20),

                // Bloque Condicional Alumno (Alérgenos)
                if (_selectedRole == 'Alumno')
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'Alérgenos/Necesidades dietéticas',
                          style: TextStyle(fontSize: 14, color: Colors.black),
                        ),
                        const SizedBox(height: 12),
                        ...List.generate(_allergensControllers.length, (index) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8.0),
                            child: TextFormField(
                              controller: _allergensControllers[index],
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: Colors.grey[400],
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(20),
                                  borderSide: BorderSide.none,
                                ),
                                suffixIcon: IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.black54, size: 20),
                                  onPressed: () => _removeAllergenField(index),
                                ),
                              ),
                            ),
                          );
                        }),
                        const SizedBox(height: 8),
                        ElevatedButton.icon(
                          onPressed: _addAllergenField,
                          icon: const Icon(Icons.add_circle, color: Colors.white, size: 22),
                          label: const Text(
                            'Añadir más',
                            style: TextStyle(color: Colors.white, fontSize: 14),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: ICON_COLORS.withOpacity(0.5),
                            minimumSize: const Size.fromHeight(42),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            elevation: 0,
                          ),
                        ),
                      ],
                    ),
                  ),

                // Bloque Condicional Tutor (Alumnos a cargo)
                if (_selectedRole == 'Tutor')
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'Alumnos a cargo',
                          style: TextStyle(fontSize: 14, color: Colors.black),
                        ),
                        const SizedBox(height: 12),
                        ...List.generate(_studentsControllers.length, (index) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8.0),
                            child: TextFormField(
                              controller: _studentsControllers[index],
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: Colors.grey[400],
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(20),
                                  borderSide: BorderSide.none,
                                ),
                                suffixIcon: IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.black54, size: 20),
                                  onPressed: () => _removeStudentField(index),
                                ),
                              ),
                            ),
                          );
                        }),
                        const SizedBox(height: 8),
                        ElevatedButton.icon(
                          onPressed: _addStudentField,
                          icon: const Icon(Icons.add_circle, color: Colors.white, size: 22),
                          label: const Text(
                            'Añadir más',
                            style: TextStyle(color: Colors.white, fontSize: 14),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: ICON_COLORS.withOpacity(0.5),
                            minimumSize: const Size.fromHeight(42),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            elevation: 0,
                          ),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 24),

                // Botón Guardar Cambios
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                    onPressed: _updateUser,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[300],
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      elevation: 0,
                    ),
                    child: const Text('Guardar cambios', style: TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),

      // Botón flotante Volver a la izquierda
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.pop(context);
        },
        backgroundColor: ICON_COLORS,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.arrow_back),
        label: const Text('Volver'),
      ),

      // Pie de página Copyright
      bottomNavigationBar: Container(
        color: Colors.grey[300],
        padding: const EdgeInsets.all(10.0),
        child: const Text(
          '© Copyright Seluvis, 2026',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black87, fontSize: 11),
        ),
      ),
    );
  }
}