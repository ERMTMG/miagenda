import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

// Colores Sikkens
const ICON_COLORS = Color.fromRGBO(168, 101, 140, 1.0); // lila (y7.27.43)
const BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);

// Clase auxiliar para gestionar los datos de cada horario dinámico
class ScheduleItem {
  String day;
  TimeOfDay? startTime;
  TimeOfDay? endTime;

  ScheduleItem({this.day = 'Lunes', this.startTime, this.endTime});
}

class EditClassPage extends StatefulWidget {
  final Map<String, dynamic> classData;

  const EditClassPage({super.key, required this.classData});

  @override
  State<EditClassPage> createState() => _EditClassPageState();
}

class _EditClassPageState extends State<EditClassPage> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _classNameController;
  late TextEditingController _classroomController;
  late TextEditingController _teacherController;

  File? _selectedImage;
  String? _currentImagePath;
  final ImagePicker _picker = ImagePicker();

  final List<String> _daysOfWeek = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo'
  ];

  List<ScheduleItem> _schedules = [];

  @override
  void initState() {
    super.initState();

    // Cargar datos previos de la clase de forma segura
    _classNameController = TextEditingController(
      text: widget.classData['name'] ?? widget.classData['class_name'] ?? '',
    );
    _classroomController = TextEditingController(
      text: widget.classData['classroom'] ?? widget.classData['room'] ?? '',
    );
    _teacherController = TextEditingController(
      text: widget.classData['teacher'] ?? widget.classData['teacher_name'] ?? '',
    );
    _currentImagePath = widget.classData['imagePath'];

    // Cargar horarios recibidos o inicializar uno vacío
    List dynamicSchedules = widget.classData['schedules'] ?? [];
    if (dynamicSchedules.isNotEmpty) {
      _schedules = dynamicSchedules.map((s) {
        if (s is Map<String, dynamic>) {
          return ScheduleItem(
            day: s['day'] ?? 'Lunes',
            startTime: s['startTime'] != null ? _parseTimeOfDay(s['startTime'].toString()) : null,
            endTime: s['endTime'] != null ? _parseTimeOfDay(s['endTime'].toString()) : null,
          );
        }
        return ScheduleItem();
      }).toList();
    } else {
      _schedules = [ScheduleItem()];
    }
  }

  // Auxiliar para convertir string "HH:mm" a TimeOfDay
  TimeOfDay? _parseTimeOfDay(String timeStr) {
    try {
      final parts = timeStr.split(':');
      if (parts.length == 2) {
        return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
      }
    } catch (_) {}
    return null;
  }

  @override
  void dispose() {
    _classNameController.dispose();
    _classroomController.dispose();
    _teacherController.dispose();
    super.dispose();
  }

  void _addScheduleField() {
    setState(() {
      _schedules.add(ScheduleItem());
    });
  }

  void _removeScheduleField(int index) {
    if (_schedules.length > 1) {
      setState(() {
        _schedules.removeAt(index);
      });
    }
  }

  Future<void> _selectTime(BuildContext context, int index, bool isStartTime) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: (isStartTime ? _schedules[index].startTime : _schedules[index].endTime) ?? TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: ICON_COLORS,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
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
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
    }
  }

  void _updateClass() {
    if (_formKey.currentState!.validate()) {
      final formattedSchedules = _schedules.map((s) {
        final start = s.startTime != null ? s.startTime!.format(context) : 'Sin inicio';
        final end = s.endTime != null ? s.endTime!.format(context) : 'Sin fin';
        return '${s.day}: $start - $end';
      }).toList();

      final updatedClass = {
        'id': widget.classData['id'],
        'name': _classNameController.text.trim(),
        'classroom': _classroomController.text.trim(),
        'teacher': _teacherController.text.trim(),
        'imagePath': _selectedImage?.path ?? _currentImagePath,
        'schedules': formattedSchedules,
      };

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Clase "${updatedClass['name']}" modificada correctamente'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, updatedClass);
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
            icon: const Icon(Icons.class_outlined, color: Colors.black, size: 30),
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
                  'Modificar clase',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.black),
                ),
                const SizedBox(height: 24),

                // Campo Nombre de la Clase
                TextFormField(
                  controller: _classNameController,
                  decoration: InputDecoration(
                    labelText: 'Nombre de la clase / asignatura',
                    filled: true,
                    fillColor: Colors.grey[200],
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(4), borderSide: BorderSide.none),
                  ),
                  validator: (value) => (value == null || value.trim().isEmpty) ? 'Por favor, mete el nombre' : null,
                ),
                const SizedBox(height: 12),

                // Campo Aula
                TextFormField(
                  controller: _classroomController,
                  decoration: InputDecoration(
                    labelText: 'Aula / Taller',
                    filled: true,
                    fillColor: Colors.grey[200],
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(4), borderSide: BorderSide.none),
                  ),
                  validator: (value) => (value == null || value.trim().isEmpty) ? 'Por favor, indica el aula' : null,
                ),
                const SizedBox(height: 12),

                // Campo Profesor Responsable
                TextFormField(
                  controller: _teacherController,
                  decoration: InputDecoration(
                    labelText: 'Profesor responsable',
                    filled: true,
                    fillColor: Colors.grey[200],
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(4), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 20),

                // Recuadro Subir/Cambiar Imagen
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
                      child: _selectedImage != null
                          ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(_selectedImage!, fit: BoxFit.cover),
                      )
                          : (_currentImagePath != null && _currentImagePath!.isNotEmpty)
                          ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(File(_currentImagePath!), fit: BoxFit.cover),
                      )
                          : const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [Icon(Icons.add_photo_alternate_outlined, size: 50, color: Colors.grey)],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.drive_folder_upload_outlined, size: 36),
                          onPressed: _pickImage,
                        ),
                        ElevatedButton(
                          onPressed: _pickImage,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey[300],
                            foregroundColor: Colors.black,
                            elevation: 0,
                          ),
                          child: const Text('Cambiar'),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 28),

                // BLOQUE DE HORARIOS CON RELOJ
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
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      ...List.generate(_schedules.length, (index) {
                        final item = _schedules[index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12.0),
                          padding: const EdgeInsets.all(10.0),
                          decoration: BoxDecoration(
                            color: Colors.grey[200],
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  // Selector de Día
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      value: _daysOfWeek.contains(item.day) ? item.day : 'Lunes',
                                      decoration: InputDecoration(
                                        labelText: 'Día',
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                      ),
                                      items: _daysOfWeek.map((day) {
                                        return DropdownMenuItem(value: day, child: Text(day));
                                      }).toList(),
                                      onChanged: (val) {
                                        if (val != null) setState(() => item.day = val);
                                      },
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                                    onPressed: () => _removeScheduleField(index),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  // Botón Hora de Inicio
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () => _selectTime(context, index, true),
                                      icon: const Icon(Icons.access_time, size: 18, color: ICON_COLORS),
                                      label: Text(
                                        item.startTime != null
                                            ? item.startTime!.format(context)
                                            : 'Inicio',
                                        style: const TextStyle(color: Colors.black),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  // Botón Hora de Fin
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () => _selectTime(context, index, false),
                                      icon: const Icon(Icons.access_time_filled, size: 18, color: ICON_COLORS),
                                      label: Text(
                                        item.endTime != null
                                            ? item.endTime!.format(context)
                                            : 'Fin',
                                        style: const TextStyle(color: Colors.black),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 4),
                      ElevatedButton.icon(
                        onPressed: _addScheduleField,
                        icon: const Icon(Icons.add_circle, color: Colors.white, size: 28),
                        label: const Text('Añadir horario', style: TextStyle(color: Colors.white, fontSize: 16)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ICON_COLORS.withOpacity(0.5),
                          minimumSize: const Size.fromHeight(45),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          elevation: 0,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),

                // Botón Guardar Cambios
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                    onPressed: _updateClass,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[300],
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      elevation: 0,
                    ),
                    child: const Text('Guardar cambios'),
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
        onPressed: () => Navigator.pop(context),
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