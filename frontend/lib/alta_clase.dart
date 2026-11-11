import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'api/class_service.dart';

// Colores Sikkens
const Color ICON_COLORS = Color.fromRGBO(168, 101, 140, 1.0);
const Color BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);
const int _maxImageBytes = 8 * 1024 * 1024;

class ScheduleItem {
  String day;
  TimeOfDay? startTime;
  TimeOfDay? endTime;

  ScheduleItem({this.day = 'Lunes', this.startTime, this.endTime});
}

String? _toApiTime(TimeOfDay? time) {
  if (time == null) return null;
  final hour = time.hour.toString().padLeft(2, '0');
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

class AddClassPage extends StatefulWidget {
  const AddClassPage({super.key});

  @override
  State<AddClassPage> createState() => _AddClassPageState();
}

class _AddClassPageState extends State<AddClassPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  // Se mantienen los campos de nombre y apellidos que añadió el compañero.
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _pictogramIdController = TextEditingController();

  // La API actual guarda un único campo teacher (varchar(128)).
  // Los distintos nombres se enviarán concatenados en ese campo.
  final List<TextEditingController> _teachersControllers = [
    TextEditingController(),
  ];

  // Se conserva el formulario de alumnos del código de tu compañero.
  // IMPORTANTE: la API/tabla actual no ofrece un campo para guardar estos
  // nombres libres. Por eso se avisa antes de guardar y no se envían al endpoint.
  final List<TextEditingController> _studentsControllers = [
    TextEditingController(),
  ];

  final TextEditingController _classroomController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  final ClassService _classService = ClassService();

  static const List<String> _daysOfWeek = <String>[
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];

  final List<ScheduleItem> _schedules = [ScheduleItem()];
  File? _selectedImage;
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _lastNameController.dispose();
    _pictogramIdController.dispose();
    _classroomController.dispose();

    for (final controller in _teachersControllers) {
      controller.dispose();
    }
    for (final controller in _studentsControllers) {
      controller.dispose();
    }

    _classService.close();
    super.dispose();
  }

  void _addTeacherField() {
    setState(() => _teachersControllers.add(TextEditingController()));
  }

  void _removeTeacherField(int index) {
    if (_teachersControllers.length <= 1) return;
    setState(() {
      _teachersControllers[index].dispose();
      _teachersControllers.removeAt(index);
    });
  }

  void _addStudentField() {
    setState(() => _studentsControllers.add(TextEditingController()));
  }

  void _removeStudentField(int index) {
    if (_studentsControllers.length <= 1) return;
    setState(() {
      _studentsControllers[index].dispose();
      _studentsControllers.removeAt(index);
    });
  }

  void _addScheduleField() {
    setState(() => _schedules.add(ScheduleItem()));
  }

  void _removeScheduleField(int index) {
    if (_schedules.length <= 1) return;
    setState(() => _schedules.removeAt(index));
  }

  Future<void> _selectTime(int index, bool isStartTime) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: isStartTime
          ? (_schedules[index].startTime ?? TimeOfDay.now())
          : (_schedules[index].endTime ?? TimeOfDay.now()),
      builder: (context, child) => Theme(
        data: Theme.of(
          context,
        ).copyWith(colorScheme: const ColorScheme.light(primary: ICON_COLORS)),
        child: child!,
      ),
    );

    if (picked != null && mounted) {
      setState(() {
        if (isStartTime) {
          _schedules[index].startTime = picked;
        } else {
          _schedules[index].endTime = picked;
        }
      });
    }
  }

  Future<void> _pickImage() async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;

      final File file = File(picked.path);
      final int length = await file.length();
      if (length > _maxImageBytes) {
        _showError('La imagen no puede superar los 8 MB.');
        return;
      }

      setState(() => _selectedImage = file);
    } catch (error) {
      _showError('No se pudo seleccionar la imagen: $error');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  String get _className =>
      '${_nameController.text.trim()} ${_lastNameController.text.trim()}'
          .trim();

  String get _teacherNames => _teachersControllers
      .map((controller) => controller.text.trim())
      .where((name) => name.isNotEmpty)
      .join(', ');

  List<String> get _studentNames => _studentsControllers
      .map((controller) => controller.text.trim())
      .where((name) => name.isNotEmpty)
      .toList();

  Future<bool> _confirmStudentLimitation() async {
    if (_studentNames.isEmpty) return true;

    final bool? proceed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Alumnos no persistidos'),
        content: const Text(
          'La API y la tabla de clases actuales no tienen un campo para guardar '
          'estos nombres de alumnos. La clase, el aula, los profesores, los '
          'horarios y la imagen sí se guardarán en MariaDB, pero los alumnos '
          'introducidos aquí no se guardarán. ¿Quieres continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Volver'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Continuar sin alumnos'),
          ),
        ],
      ),
    );
    return proceed == true;
  }

  Future<void> _saveClass() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;

    final String className = _className;
    final String teacherNames = _teacherNames;

    if (className.length > 64) {
      _showError(
        'El nombre completo de la clase no puede superar 64 caracteres.',
      );
      return;
    }
    if (teacherNames.length > 128) {
      _showError('El conjunto de profesores no puede superar 128 caracteres.');
      return;
    }

    final bool confirmed = await _confirmStudentLimitation();
    if (!confirmed || !mounted) return;

    setState(() => _isSaving = true);
    try {
      final Map<String, dynamic> payload = <String, dynamic>{
        'className': className,
        'classroom': _classroomController.text.trim(),
        // El esquema del servidor tiene un único campo teacher.
        // Si se introducen varios, se guardan juntos separados por comas.
        'teacher': teacherNames,
        'pictogramId': _pictogramIdController.text.trim().isEmpty
            ? 'class'
            : _pictogramIdController.text.trim(),
        'schedules': _schedules
            .map(
              (schedule) => <String, dynamic>{
                'day': schedule.day,
                'startTime': _toApiTime(schedule.startTime),
                'endTime': _toApiTime(schedule.endTime),
              },
            )
            .toList(),
      };

      if (_selectedImage != null) {
        final List<int> bytes = await _selectedImage!.readAsBytes();
        if (bytes.length > _maxImageBytes) {
          throw Exception('La imagen no puede superar los 8 MB.');
        }
        payload['imageBlob'] = base64Encode(bytes);
      }

      // POST HTTP: la pantalla solo se cierra cuando la API confirma el alta.
      await _classService.createClass(payload);
      if (!mounted) return;

      final String successMessage = _studentNames.isEmpty
          ? 'Clase "$className" guardada en MariaDB.'
          : 'Clase "$className" guardada en MariaDB. Los alumnos no se han guardado.';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(successMessage), backgroundColor: Colors.green),
      );

      // El menú anterior debe volver a consultar la API.
      Navigator.pop(context, true);
    } catch (error) {
      _showError('No se pudo guardar la clase: $error');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _buildDynamicListSection({
    required String title,
    required String fieldLabel,
    required List<TextEditingController> controllers,
    required VoidCallback onAdd,
    required ValueChanged<int> onRemove,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w500,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              ...List<Widget>.generate(controllers.length, (index) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TextFormField(
                    controller: controllers[index],
                    enabled: !_isSaving,
                    decoration: InputDecoration(
                      labelText: '$fieldLabel ${index + 1}',
                      filled: true,
                      fillColor: Colors.grey[100],
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      suffixIcon: IconButton(
                        tooltip: 'Eliminar',
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.black54,
                          size: 20,
                        ),
                        onPressed: _isSaving || controllers.length <= 1
                            ? null
                            : () => onRemove(index),
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _isSaving ? null : onAdd,
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('Añadir más'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: ICON_COLORS,
                  minimumSize: const Size.fromHeight(42),
                  side: const BorderSide(color: ICON_COLORS),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSchedule(int index) {
    final ScheduleItem item = _schedules[index];
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: item.day,
                  decoration: InputDecoration(
                    labelText: 'Día',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: _daysOfWeek
                      .map(
                        (day) => DropdownMenuItem<String>(
                          value: day,
                          child: Text(day),
                        ),
                      )
                      .toList(),
                  onChanged: _isSaving
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() => item.day = value);
                          }
                        },
                ),
              ),
              IconButton(
                tooltip: 'Eliminar horario',
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                onPressed: _isSaving || _schedules.length <= 1
                    ? null
                    : () => _removeScheduleField(index),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isSaving ? null : () => _selectTime(index, true),
                  icon: const Icon(
                    Icons.access_time,
                    size: 18,
                    color: ICON_COLORS,
                  ),
                  label: Text(
                    item.startTime?.format(context) ?? 'Inicio',
                    style: const TextStyle(color: Colors.black),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isSaving ? null : () => _selectTime(index, false),
                  icon: const Icon(
                    Icons.access_time_filled,
                    size: 18,
                    color: ICON_COLORS,
                  ),
                  label: Text(
                    item.endTime?.format(context) ?? 'Fin',
                    style: const TextStyle(color: Colors.black),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leadingWidth: 90,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12, top: 6, bottom: 6),
          child: Image.asset(
            'imgs/seluvis.png',
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => const CircleAvatar(
              backgroundColor: ICON_COLORS,
              child: Text(
                'Logo',
                style: TextStyle(color: Colors.white, fontSize: 10),
              ),
            ),
          ),
        ),
        title: const Text('Dar de alta clase'),
        backgroundColor: ICON_COLORS,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 10),
                const Text(
                  'Dar de alta clase',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _nameController,
                  enabled: !_isSaving,
                  decoration: InputDecoration(
                    labelText: 'Nombre',
                    filled: true,
                    fillColor: Colors.grey[200],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Introduce el nombre de la clase'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _lastNameController,
                  enabled: !_isSaving,
                  decoration: InputDecoration(
                    labelText: 'Apellidos (opcional)',
                    filled: true,
                    fillColor: Colors.grey[200],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  validator: (value) {
                    final String completeName =
                        '${_nameController.text.trim()} ${value?.trim() ?? ''}'
                            .trim();
                    if (completeName.length > 64) {
                      return 'El nombre completo supera los 64 caracteres';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _classroomController,
                  enabled: !_isSaving,
                  maxLength: 128,
                  decoration: InputDecoration(
                    labelText: 'Aula / Taller',
                    filled: true,
                    fillColor: Colors.grey[200],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _pictogramIdController,
                  enabled: !_isSaving,
                  maxLength: 255,
                  decoration: InputDecoration(
                    labelText: 'Pictograma ID',
                    hintText: 'class',
                    filled: true,
                    fillColor: Colors.grey[200],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                _buildDynamicListSection(
                  title: 'Profesores',
                  fieldLabel: 'Profesor',
                  controllers: _teachersControllers,
                  onAdd: _addTeacherField,
                  onRemove: _removeTeacherField,
                ),
                const SizedBox(height: 20),
                _buildDynamicListSection(
                  title: 'Alumnos',
                  fieldLabel: 'Alumno',
                  controllers: _studentsControllers,
                  onAdd: _addStudentField,
                  onRemove: _removeStudentField,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Aviso: el backend actual todavía no guarda alumnos asociados '
                  'a una clase. Si introduces alumnos, se te pedirá confirmación '
                  'antes de guardar el resto de datos.',
                  style: TextStyle(fontSize: 12, color: Colors.deepOrange),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 130,
                      height: 110,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey[400]!),
                      ),
                      child: _selectedImage == null
                          ? const Icon(
                              Icons.add_photo_alternate_outlined,
                              size: 50,
                              color: Colors.grey,
                            )
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(
                                _selectedImage!,
                                fit: BoxFit.cover,
                              ),
                            ),
                    ),
                    const SizedBox(width: 16),
                    Flexible(
                      child: Column(
                        children: [
                          IconButton(
                            tooltip: 'Seleccionar imagen',
                            icon: const Icon(
                              Icons.drive_folder_upload_outlined,
                              size: 36,
                            ),
                            onPressed: _isSaving ? null : _pickImage,
                          ),
                          ElevatedButton(
                            onPressed: _isSaving ? null : _pickImage,
                            child: const Text('Subir imagen (máx. 8 MB)'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Horarios asignados',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...List<Widget>.generate(
                        _schedules.length,
                        _buildSchedule,
                      ),
                      ElevatedButton.icon(
                        onPressed: _isSaving ? null : _addScheduleField,
                        icon: const Icon(
                          Icons.add_circle,
                          color: Colors.white,
                          size: 24,
                        ),
                        label: const Text(
                          'Añadir horario',
                          style: TextStyle(color: Colors.white, fontSize: 16),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ICON_COLORS.withOpacity(0.75),
                          minimumSize: const Size.fromHeight(45),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveClass,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save),
                    label: Text(_isSaving ? 'Guardando...' : 'Guardar clase'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ICON_COLORS,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isSaving ? null : () => Navigator.pop(context),
        backgroundColor: ICON_COLORS,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.arrow_back),
        label: const Text('Volver'),
      ),
      bottomNavigationBar: Container(
        color: Colors.grey[300],
        padding: const EdgeInsets.all(10),
        child: const Text(
          '© Copyright Seluvis, 2026',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black87, fontSize: 11),
        ),
      ),
    );
  }
}
