import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'package:frontend/api/admin_service.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';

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
  bool _accessibilityEditPermission = false;

  List<TextEditingController> _allergensControllers = [];
  List<TextEditingController> _studentsControllers = [];

  List<dynamic> _estudiantesDisponibles = [];
  bool _isLoadingExtra = true;

  static const Color _resetPasswordColor = Color(0xFFA26D89);
  bool _isResettingPassword = false;

  @override
  void initState() {
    super.initState();

    final String fullName = widget.userData['username'] ?? '';
    List<String> nameParts = fullName.trim().split(' ');

    _nameController = TextEditingController(text: nameParts.isNotEmpty ? nameParts.first : '');
    _lastNameController = TextEditingController(text: nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '');

    final String apiRole = widget.userData['role'] ?? 'student';
    if (apiRole == 'professional') {
      _selectedRole = 'Profesional';
    } else if (apiRole == 'family-tutor') {
      _selectedRole = 'Tutor';
    } else {
      _selectedRole = 'Alumno';
    }

    final dynamic rawAutonomy = widget.userData['autonomyPermission'];
    _accessibilityEditPermission = rawAutonomy == true ||
        rawAutonomy == 1 ||
        (rawAutonomy is Map &&
            rawAutonomy['data'] is List &&
            (rawAutonomy['data'] as List).isNotEmpty &&
            rawAutonomy['data'][0] == 1);

    _currentImagePath = widget.userData['imageBinary'];

    List dynamicAllergens = widget.userData['dietaryRestrictions'] ?? [];
    if (dynamicAllergens.isNotEmpty) {
      _allergensControllers = dynamicAllergens.map((a) => TextEditingController(text: a.toString())).toList();
    } else {
      _allergensControllers = [TextEditingController()];
    }

    _studentsControllers = [];
    _cargarDatosExtra();
  }

  Future<void> _cargarDatosExtra() async {
    final todosLosUsuarios = await AdminService().getUsers();
    _estudiantesDisponibles = todosLosUsuarios
        .where((u) => (u['userRole'] ?? u['role']) == 'student')
        .toList();

    List dynamicStudents = widget.userData['monitoredStudentIds'] ?? [];
    List<TextEditingController> controllers = [];

    for (var id in dynamicStudents) {
      final int studentId = id is int ? id : int.tryParse(id.toString()) ?? 0;
      final match = _estudiantesDisponibles.firstWhere(
            (e) => (e['id'] ?? e['userId']) == studentId,
        orElse: () => null,
      );
      if (match != null) {
        final String displayName = (match['username'] ?? match['name'] ?? '').toString();
        controllers.add(TextEditingController(text: displayName));
      }
    }

    if (controllers.isEmpty) controllers.add(TextEditingController());

    if (!mounted) return;
    setState(() {
      _studentsControllers = controllers;
      _isLoadingExtra = false;
    });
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

  Future<void> _onResetPasswordTap() async {
    if (_isResettingPassword) return;

    final dynamic rawId = widget.userData['id'] ?? widget.userData['userId'];
    final int? userId =
    rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
    if (userId == null) return;

    final String fullName =
    '${_nameController.text.trim()} ${_lastNameController.text.trim()}'
        .trim();
    final String targetLabel =
    fullName.isNotEmpty ? fullName : 'este usuario';

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Restablecer contraseña'),
        content: Text(
          '¿Seguro que quieres restablecer la contraseña de $targetLabel?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _resetPasswordColor,
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            child: const Text('Restablecer'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isResettingPassword = true;
    });

    final adminService = AdminService();
    final bool ok = await adminService.resetUserPassword(userId);

    if (!mounted) return;
    setState(() {
      _isResettingPassword = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Contraseña restablecida correctamente'
              : (adminService.lastError ?? 'Error al restablecer la contraseña'),
        ),
        backgroundColor: ok ? Colors.green : Colors.red,
      ),
    );
  }

  void _updateUser() async {
    if (_formKey.currentState!.validate()) {
      String apiRole = 'student';
      if (_selectedRole == 'Profesional') apiRole = 'professional';
      if (_selectedRole == 'Tutor') apiRole = 'family-tutor';

      final String username = '${_nameController.text.trim()} ${_lastNameController.text.trim()}'.trim();

      final Map<String, dynamic> nuevosDatos = {
        'username': username,
        'userRole': apiRole,
      };

      if (apiRole == 'student') {
        nuevosDatos['autonomyPermission'] = _accessibilityEditPermission;
        nuevosDatos['dietaryRestrictions'] = _allergensControllers
            .map((c) => c.text.trim())
            .where((t) => t.isNotEmpty)
            .toList();
      }

      if (apiRole == 'family-tutor' || apiRole == 'professional') {
        List<int> studentIds = [];
        for (var controller in _studentsControllers) {
          final nombreIntroducido = controller.text.trim().toLowerCase();
          if (nombreIntroducido.isNotEmpty) {
            final match = _estudiantesDisponibles.firstWhere(
                  (e) => (e['username'] ?? e['name'] ?? '').toString().toLowerCase() == nombreIntroducido,
              orElse: () => null,
            );
            if (match != null) {
              studentIds.add(match['id'] ?? match['userId']);
            }
          }
        }
        nuevosDatos['monitoredStudentIds'] = studentIds;
      }

      if (_selectedImage != null) {
        final bytes = await _selectedImage!.readAsBytes();
        nuevosDatos['userImgBlob'] = base64Encode(bytes);
      }

      final navigator = Navigator.of(context);
      final messenger = ScaffoldMessenger.of(context);

      messenger.showSnackBar(
        const SnackBar(content: Text('Guardando cambios...')),
      );

      final int userId = widget.userData['id'];

      final bool exito = await AdminService().modifyUser(userId, nuevosDatos, widget.userData);

      if (!mounted) return;

      if (exito) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Usuario modificado correctamente'), backgroundColor: Colors.green),
        );
        navigator.pop(true);
      } else {
        messenger.showSnackBar(
          const SnackBar(content: Text('Error al modificar el usuario (Revisa la consola)'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Widget _buildAccessibilityPermissionRow() {
    return Padding(
      padding: const EdgeInsets.only(top: 14.0),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(25),
              ),
              child: const Text(
                'Permiso de edición de accesibilidad',
                style: TextStyle(fontSize: 13, color: Colors.black),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(25),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _accessibilityEditPermission = true;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: _accessibilityEditPermission ? Colors.grey[400] : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'ON',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: _accessibilityEditPermission ? FontWeight.bold : FontWeight.normal,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _accessibilityEditPermission = false;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: !_accessibilityEditPermission ? Colors.grey[400] : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'OFF',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: !_accessibilityEditPermission ? FontWeight.bold : FontWeight.normal,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color accentColor = _resetPasswordColor.withValues(alpha: 0.65);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const SeluvisAppBar(
        title: 'Modificar usuario',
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
                        child: Image.memory(base64Decode(_currentImagePath!), fit: BoxFit.cover),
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

                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Rol (No modificable)',
                    style: TextStyle(fontSize: 14, color: Colors.black),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    _selectedRole,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.black54,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Bloque Condicional Alumno (Alérgenos + Permiso de accesibilidad)
                if (_selectedRole == 'Alumno') ...[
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
                          'Necesidades dietéticas',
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
                            backgroundColor: accentColor,
                            minimumSize: const Size.fromHeight(42),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            elevation: 0,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _buildAccessibilityPermissionRow(),
                ],

                // Bloque Condicional Tutor / Profesional (Alumnos a cargo)
                if (_selectedRole == 'Tutor' || _selectedRole == 'Profesional')
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: _isLoadingExtra
                        ? Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Center(
                        child: CircularProgressIndicator(color: accentColor),
                      ),
                    )
                        : Column(
                      children: [
                        const Text(
                          'Alumnos a cargo',
                          style: TextStyle(fontSize: 14, color: Colors.black),
                        ),
                        const SizedBox(height: 12),
                        ...List.generate(_studentsControllers.length, (index) {
                          final currentController = _studentsControllers[index];
                          return Padding(
                            key: ObjectKey(currentController),
                            padding: const EdgeInsets.only(bottom: 8.0),
                            child: Autocomplete<String>(
                              initialValue: TextEditingValue(text: currentController.text),
                              optionsBuilder: (TextEditingValue textEditingValue) {
                                if (textEditingValue.text.isEmpty) {
                                  return const Iterable<String>.empty();
                                }
                                final busqueda = textEditingValue.text.toLowerCase();
                                return _estudiantesDisponibles
                                    .map((e) => (e['username'] ?? e['name'] ?? '').toString())
                                    .where((nombre) => nombre.toLowerCase().contains(busqueda));
                              },
                              onSelected: (String selection) {
                                currentController.text = selection;
                              },
                              fieldViewBuilder: (context, autoController, focusNode, onFieldSubmitted) {
                                return TextFormField(
                                  controller: autoController,
                                  focusNode: focusNode,
                                  onChanged: (texto) {
                                    currentController.text = texto;
                                  },
                                  decoration: InputDecoration(
                                    hintText: 'Escribe el nombre del alumno...',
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
                                );
                              },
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
                            backgroundColor: accentColor,
                            minimumSize: const Size.fromHeight(42),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            elevation: 0,
                          ),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 20),

                // Botón Restablecer contraseña
                if ((widget.userData['role'] ?? '').toString() != 'administrator')
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      onPressed:
                      _isResettingPassword ? null : _onResetPasswordTap,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _resetPasswordColor,
                        disabledBackgroundColor:
                        _resetPasswordColor.withValues(alpha: 0.55),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 10,
                        ),
                      ),
                      child: _isResettingPassword
                          ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                          : const Text(
                        'Restablecer contraseña',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),

                const SizedBox(height: 16),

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
                const SizedBox(height: 56),
              ],
            ),
          ),
        ),
      ),

      // Botón flotante Volver a la izquierda
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: const FloatingBackButton(),
    );
  }
}