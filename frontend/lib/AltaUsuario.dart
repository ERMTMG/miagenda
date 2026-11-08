import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'package:frontend/api/admin_service.dart';

// Colores Sikkens
const ICON_COLORS = Color.fromRGBO(168, 101, 140, 1.0); // lila (y7.27.43)
const BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);

class AddUserPage extends StatefulWidget {
  const AddUserPage({super.key});

  @override
  State<AddUserPage> createState() => _AddUserPageState();
}

class _AddUserPageState extends State<AddUserPage> {

  // Añade esto dentro de tu clase _AddUserPageState
  List<dynamic> _estudiantesDisponibles = [];

  @override
  void initState() {
    super.initState();
    _cargarEstudiantes();
  }

  Future<void> _cargarEstudiantes() async {
    // Usamos el servicio que ya tienes creado
    final todosLosUsuarios = await AdminService().obtenerUsuarios();

    setState(() {
      // Nos quedamos solo con los que son alumnos según tu API
      _estudiantesDisponibles = todosLosUsuarios
          .where((u) => u['role'] == 'student')
          .toList();
    });
  }

  final _formKey = GlobalKey<FormState>();

  // Controladores para Nombre y Apellidos
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();

  // Selección de Imagen
  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();

  // Selección de Rol ('Alumno', 'Profesional', 'Tutor')
  String _selectedRole = 'Alumno';

  // Controladores dinámicos para Alérgenos y Alumnos a cargo
  final List<TextEditingController> _allergensControllers = [TextEditingController()];
  final List<TextEditingController> _studentsControllers = [TextEditingController()];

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

  // Métodos para alérgenos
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

  // Métodos para alumnos a cargo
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

  void _saveUser() async {
    if (_formKey.currentState!.validate()) {

      // 1. Validar que haya imagen (el backend la exige)
      if (_selectedImage == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Debes subir una foto para el usuario'), backgroundColor: Colors.red),
        );
        return;
      }

      // 2. Mapear el rol visual al formato de la API
      String apiRole = 'student';
      if (_selectedRole == 'Profesional') apiRole = 'professional';
      if (_selectedRole == 'Tutor') apiRole = 'family-tutor';

      // 3. Extraer alérgenos si es alumno
      List<String> allergens = [];
      if (apiRole == 'student') {
        allergens = _allergensControllers
            .map((c) => c.text.trim())
            .where((t) => t.isNotEmpty)
            .toList();
      }

      // 4. Extraer y convertir IDs de alumnos si es tutor
      // Busca esta parte dentro de _saveUser() y sustitúyela:

      List<int> studentIds = [];
      if (apiRole == 'family-tutor' || apiRole== 'professional') {
        for (var controller in _studentsControllers) {
          final nombreIntroducido = controller.text.trim().toLowerCase();

          if (nombreIntroducido.isNotEmpty) {
            // 1. Declaramos la variable explicitly como nula por defecto
            Map<String, dynamic>? estudianteEncontrado;

            // 2. Recorremos la lista a mano sin pelear con el compilador
            for (var estudiante in _estudiantesDisponibles) {
              // Forzamos la conversión a String de forma segura
              final String nombreApi = (estudiante['name'] ?? '').toString().toLowerCase();

              if (nombreApi == nombreIntroducido) {
                estudianteEncontrado = estudiante as Map<String, dynamic>;
                break; // ¡Lo encontramos! Detenemos la búsqueda
              }
            }

            // ... (código anterior igual)

            // 3. Comprobamos si el bucle encontró algo
            if (estudianteEncontrado != null) {
              // CAMBIO 1: Leemos 'id' en lugar de 'user_id'
              print('El id del estudiante es: "${estudianteEncontrado['id']}"');
              studentIds.add(estudianteEncontrado['id']);
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                    content: Text('No se encontró ningún alumno llamado "${controller.text}"'),
                    backgroundColor: Colors.red
                ),
              );
              return;
            }
          }
        }
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Guardando usuario...'), duration: Duration(seconds: 1)),
      );

      final bytes = await _selectedImage!.readAsBytes();
      final String base64Image = base64Encode(bytes);
      final String username = '${_nameController.text.trim()} ${_lastNameController.text.trim()}';

      final Map<String, dynamic> userData = {
        'username': username,
        'userRole': apiRole,
        'userImgBlob': base64Image,
      };

      if (allergens.isNotEmpty) userData['dietaryRestrictions'] = allergens;

      // CAMBIO 2: Lo enviamos en singular (monitoredStudentId) tal y como espera tu backend
      if (studentIds.isNotEmpty) userData['monitoredStudentIds'] = studentIds;

// ... (código posterior igual)

      // 9. Llamar a la API
      final bool exito = await AdminService().crearUsuario(userData);

      if (exito && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Usuario "$username" guardado correctamente'),
            backgroundColor: Colors.green,
          ),
        );
        // Mandamos 'true' hacia atrás para que el menú de usuarios sepa que debe recargar la lista
        Navigator.pop(context, true);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al guardar el usuario en el servidor'),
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
                  'Dar de alta usuario',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 20),

                // Campo Nombre estilo píldora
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

                // Campo Apellidos estilo píldora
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

                // Recuadro de Subir Imagen (Idéntico a la imagen)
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
                          child: const Text('Subir', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Selector ¿De quién se trata?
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
                if (_selectedRole == 'Tutor' || _selectedRole=='Profesional')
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
                            child: Autocomplete<String>(
                              // 1. Lógica de búsqueda: filtra los alumnos conforme escribes
                              optionsBuilder: (TextEditingValue textEditingValue) {
                                if (textEditingValue.text.isEmpty) {
                                  return const Iterable<String>.empty();
                                }
                                final busqueda = textEditingValue.text.toLowerCase();

                                return _estudiantesDisponibles
                                    .map((e) => (e['name'] ?? '').toString())
                                    .where((nombre) => nombre.toLowerCase().contains(busqueda));
                              },

                              // 2. Construcción visual del campo (mantenemos tu diseño original)
                              fieldViewBuilder: (context, autoController, focusNode, onFieldSubmitted) {

                                // Truco: sincronizamos el controlador del Autocomplete con tu lista de controladores
                                // para no tener que tocar ni una sola línea de tu función _saveUser()
                                autoController.addListener(() {
                                  _studentsControllers[index].text = autoController.text;
                                });

                                return TextFormField(
                                  controller: autoController,
                                  focusNode: focusNode, // Necesario para que el desplegable sepa cuándo abrirse
                                  decoration: InputDecoration(
                                    hintText: 'Escribe el nombre del alumno...',
                                    filled: true,
                                    fillColor: Colors.grey[400], // Mismo gris que usaste[cite: 9]
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), // Mismo padding[cite: 9]
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(20), // Mismos bordes redondeados[cite: 9]
                                      borderSide: BorderSide.none,
                                    ),
                                    suffixIcon: IconButton(
                                      icon: const Icon(Icons.delete_outline, color: Colors.black54, size: 20),
                                      onPressed: () => _removeStudentField(index), // Tu botón de borrar original[cite: 9]
                                    ),
                                  ),
                                );
                              },

                              // 3. Acción al hacer clic en un nombre sugerido
                              onSelected: (String selection) {
                                _studentsControllers[index].text = selection;
                              },
                            )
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

                // Botón Terminado
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                    onPressed: _saveUser,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[300],
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      elevation: 0,
                    ),
                    child: const Text('Terminado', style: TextStyle(fontSize: 12)),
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