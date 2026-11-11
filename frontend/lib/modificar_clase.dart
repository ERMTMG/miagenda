import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'alta_clase.dart' show ICON_COLORS;
import 'api/class_service.dart';

const int _maxImageBytes = 8 * 1024 * 1024;

class _EditableSchedule {
  String day;
  TimeOfDay? startTime;
  TimeOfDay? endTime;

  _EditableSchedule({this.day = 'Lunes', this.startTime, this.endTime});
}

class EditClassPage extends StatefulWidget {
  final Map<String, dynamic> classData;

  const EditClassPage({super.key, required this.classData});

  @override
  State<EditClassPage> createState() => _EditClassPageState();
}

class _EditClassPageState extends State<EditClassPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _classNameController;
  late final TextEditingController _classroomController;
  late final TextEditingController _teacherController;
  final _picker = ImagePicker();
  final _classService = ClassService();

  final List<String> _daysOfWeek = const [
    'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo',
  ];

  final List<_EditableSchedule> _schedules = [];
  File? _selectedImage;
  String? _currentImageBinary;
  bool _isSaving = false;

  String get _originalClassName =>
      (widget.classData['className'] ?? widget.classData['name'] ?? '').toString();

  @override
  void initState() {
    super.initState();
    _classNameController = TextEditingController(
      text: (widget.classData['className'] ?? widget.classData['name'] ?? '').toString(),
    );
    _classroomController = TextEditingController(
      text: (widget.classData['classroom'] ?? '').toString(),
    );
    _teacherController = TextEditingController(
      text: (widget.classData['teacher'] ?? '').toString(),
    );
    _currentImageBinary = widget.classData['imageBinary']?.toString();

    final dynamic receivedSchedules = widget.classData['schedules'];
    if (receivedSchedules is List) {
      for (final dynamic schedule in receivedSchedules) {
        if (schedule is Map) {
          final day = schedule['day']?.toString() ?? 'Lunes';
          _schedules.add(_EditableSchedule(
            day: _daysOfWeek.contains(day) ? day : 'Lunes',
            startTime: _parseTime(schedule['startTime']),
            endTime: _parseTime(schedule['endTime']),
          ));
        }
      }
    }
    if (_schedules.isEmpty) _schedules.add(_EditableSchedule());
  }

  TimeOfDay? _parseTime(dynamic value) {
    if (value == null) return null;
    final text = value.toString();
    final parts = text.split(':');
    if (parts.length < 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null || hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      return null;
    }
    return TimeOfDay(hour: hour, minute: minute);
  }

  String? _toApiTime(TimeOfDay? time) {
    if (time == null) return null;
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _classNameController.dispose();
    _classroomController.dispose();
    _teacherController.dispose();
    _classService.close();
    super.dispose();
  }

  void _addScheduleField() => setState(() => _schedules.add(_EditableSchedule()));

  void _removeScheduleField(int index) {
    if (_schedules.length > 1) setState(() => _schedules.removeAt(index));
  }

  Future<void> _selectTime(int index, bool isStartTime) async {
    final item = _schedules[index];
    final picked = await showTimePicker(
      context: context,
      initialTime: (isStartTime ? item.startTime : item.endTime) ?? TimeOfDay.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: ICON_COLORS),
        ),
        child: child!,
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        if (isStartTime) {
          item.startTime = picked;
        } else {
          item.endTime = picked;
        }
      });
    }
  }

  Future<void> _pickImage() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      final file = File(picked.path);
      final length = await file.length();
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

  Future<void> _updateClass() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;
    if (_originalClassName.isEmpty) {
      _showError('No se ha recibido el identificador original de la clase.');
      return;
    }

    setState(() => _isSaving = true);
    try {
      final payload = <String, dynamic>{
        'className': _classNameController.text.trim(),
        'classroom': _classroomController.text.trim(),
        'teacher': _teacherController.text.trim(),
        'pictogramId': widget.classData['pictogramId'] ?? 'class',
        'schedules': _schedules.map((schedule) => {
          'day': schedule.day,
          'startTime': _toApiTime(schedule.startTime),
          'endTime': _toApiTime(schedule.endTime),
        }).toList(),
        // Si no se selecciona una imagen nueva, no se envía imageBlob:
        // el backend conserva la imagen que ya está en MariaDB.
      };

      if (_selectedImage != null) {
        final bytes = await _selectedImage!.readAsBytes();
        if (bytes.length > _maxImageBytes) {
          throw Exception('La imagen no puede superar los 8 MB.');
        }
        payload['imageBlob'] = base64Encode(bytes);
      }

      await _classService.updateClass(_originalClassName, payload);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Clase modificada y guardada en la base de datos.'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true);
    } catch (error) {
      _showError('No se pudieron guardar los cambios: $error');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _currentImage() {
    if (_selectedImage != null) {
      return Image.file(_selectedImage!, fit: BoxFit.cover);
    }
    final encoded = _currentImageBinary;
    if (encoded != null && encoded.isNotEmpty) {
      try {
        return Image.memory(base64Decode(encoded), fit: BoxFit.cover);
      } catch (_) {
        // Si la imagen guardada no se puede decodificar, se muestra el placeholder.
      }
    }
    return const Icon(Icons.add_photo_alternate_outlined, size: 50, color: Colors.grey);
  }

  Widget _buildSchedule(int index) {
    final item = _schedules[index];
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _daysOfWeek.contains(item.day) ? item.day : 'Lunes',
                  decoration: InputDecoration(
                    labelText: 'Día',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: _daysOfWeek.map((day) => DropdownMenuItem(value: day, child: Text(day))).toList(),
                  onChanged: _isSaving ? null : (value) {
                    if (value != null) setState(() => item.day = value);
                  },
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                onPressed: _isSaving ? null : () => _removeScheduleField(index),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isSaving ? null : () => _selectTime(index, true),
                  icon: const Icon(Icons.access_time, size: 18, color: ICON_COLORS),
                  label: Text(item.startTime?.format(context) ?? 'Inicio', style: const TextStyle(color: Colors.black)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isSaving ? null : () => _selectTime(index, false),
                  icon: const Icon(Icons.access_time_filled, size: 18, color: ICON_COLORS),
                  label: Text(item.endTime?.format(context) ?? 'Fin', style: const TextStyle(color: Colors.black)),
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
        title: const Text('Modificar clase'),
        backgroundColor: ICON_COLORS,
        foregroundColor: Colors.white,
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
                  'Modificar clase',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.black),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _classNameController,
                  enabled: !_isSaving,
                  maxLength: 64,
                  decoration: InputDecoration(
                    labelText: 'Nombre de la clase / asignatura',
                    filled: true,
                    fillColor: Colors.grey[200],
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty ? 'Introduce el nombre de la clase' : null,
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
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty ? 'Indica el aula' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _teacherController,
                  enabled: !_isSaving,
                  maxLength: 128,
                  decoration: InputDecoration(
                    labelText: 'Profesor responsable',
                    filled: true,
                    fillColor: Colors.grey[200],
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                  ),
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
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: _currentImage(),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.drive_folder_upload_outlined, size: 36),
                          onPressed: _isSaving ? null : _pickImage,
                        ),
                        ElevatedButton(
                          onPressed: _isSaving ? null : _pickImage,
                          child: const Text('Cambiar imagen (máx. 8 MB)'),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(20)),
                  child: Column(
                    children: [
                      const Text('Horarios asignados', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      ...List.generate(_schedules.length, _buildSchedule),
                      ElevatedButton.icon(
                        onPressed: _isSaving ? null : _addScheduleField,
                        icon: const Icon(Icons.add_circle, color: Colors.white, size: 24),
                        label: const Text('Añadir horario', style: TextStyle(color: Colors.white, fontSize: 16)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ICON_COLORS.withOpacity(0.75),
                          minimumSize: const Size.fromHeight(45),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _updateClass,
                    icon: _isSaving
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.save),
                    label: Text(_isSaving ? 'Guardando...' : 'Guardar cambios'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ICON_COLORS,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
