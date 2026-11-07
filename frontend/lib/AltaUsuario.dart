import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:frontend/api/admin_service.dart';
import 'dart:convert';

// En el documento de accesibilidad los colores no estan en rgb sino en paleta sikkens
const ICON_COLORS = Color.fromRGBO(168, 101, 140, 1.0); // lila (y7.27.43)
const BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);

class AddUserPage extends StatefulWidget {
  const AddUserPage({super.key});

  @override
  State<AddUserPage> createState() => _AddUserPageState();
}

class _AddUserPageState extends State<AddUserPage> {
  final _formKey = GlobalKey<FormState>();
  String? _selectedRole;

  // Controladores para el Nombre y Apellidos
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();

  // Variable para guardar la imagen seleccionada
  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();

  @override
  void dispose() {
    _nameController.dispose();
    _lastNameController.dispose();
    super.dispose();
  }

  // Función para seleccionar la imagen de la galería
  Future<void> _pickImage() async {
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
    }
  }

  void _saveUser() async {
    if (_formKey.currentState!.validate()) {
      // Validación extra: el backend exige una imagen[cite: 6]
      if (_selectedImage == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Debes seleccionar una imagen'), backgroundColor: Colors.red),
        );
        return;
      }

      // Convierte el File a base64
      final bytes = await _selectedImage!.readAsBytes();
      final String base64Image = base64Encode(bytes);

      // Une Nombre y Apellidos[cite: 8]
      final String username = '${_nameController.text.trim()} ${_lastNameController.text.trim()}';

      // Llama a la API a través del servicio
      final exito = await AdminService().crearUsuario({
        'username': username,
        'userRole': _selectedRole, // 'student', 'professional' o 'family-tutor'
        'userImgBlob': base64Image,
      });

      if (exito && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Usuario "$username" guardado con éxito'),
            backgroundColor: Colors.green,
          ),
        );
        // Devuelve true para que la lista anterior sepa que debe recargarse
        Navigator.pop(context, true);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al guardar en el servidor'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: CircleAvatar(
            backgroundColor: ICON_COLORS,
            child: const Text('Logo', style: TextStyle(color: Colors.white, fontSize: 12)),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline, color: Colors.black, size: 30),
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
                  'Dar de alta usuario',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 24),
                // --- BOTÓN PARA LA IMAGEN ---
                GestureDetector(
                  onTap: _pickImage, // Llama a tu función de image_picker[cite: 8]
                  child: CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.grey[300],
                    backgroundImage: _selectedImage != null ? FileImage(_selectedImage!) : null, // Muestra la imagen si existe[cite: 8]
                    child: _selectedImage == null
                        ? const Icon(Icons.add_a_photo, size: 40, color: Colors.black54)
                        : null,
                  ),
                ),
                const SizedBox(height: 20),

                // --- SELECTOR DE ROL ---
                DropdownButtonFormField<String>(
                  value: _selectedRole,
                  decoration: InputDecoration(
                    labelText: 'Rol del usuario',
                    filled: true,
                    fillColor: Colors.grey[100], // Mismo estilo que los campos de texto[cite: 8]
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'student', child: Text('Estudiante')),
                    DropdownMenuItem(value: 'professional', child: Text('Profesional')),
                    DropdownMenuItem(value: 'family-tutor', child: Text('Tutor Familiar')),
                  ], // Roles exactos de tu backend[cite: 6]
                  onChanged: (String? newValue) {
                    setState(() {
                      _selectedRole = newValue;
                    });
                  },
                  validator: (value) => value == null ? 'Por favor, selecciona un rol' : null,
                ),
                const SizedBox(height: 12),

                // Campo Nombre (Corregido a grey[100])
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: 'Nombre',
                    filled: true,
                    fillColor: Colors.grey[100],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Por favor, mete el nombre';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),

                // Campo Apellidos (Corregido a grey[100])
                TextFormField(
                  controller: _lastNameController,
                  decoration: InputDecoration(
                    labelText: 'Apellidos',
                    filled: true,
                    fillColor: Colors.grey[100],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Por favor, mete los apellidos';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),

                // Botón Terminado
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                    onPressed: _saveUser,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[300],
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      elevation: 0,
                    ),
                    child: const Text('Terminado'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),

      // El FloatingActionButton va AQUÍ (pertenece al Scaffold, no a la Column)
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
        color: ICON_COLORS,
        padding: const EdgeInsets.all(12.0),
        child: const Text(
          '© Copyright Seluvis, 2026',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black, fontSize: 12),
        ),
      ),
    );
  }
}