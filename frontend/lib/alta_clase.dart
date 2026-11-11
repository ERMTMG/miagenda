import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'api/class_storage_service.dart';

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

class AddClassPage extends StatefulWidget {
  const AddClassPage({super.key});

  @override
  State<AddClassPage> createState() => _AddClassPageState();
}

class _AddClassPageState extends State<AddClassPage> {
  final _formKey = GlobalKey<FormState>();

  // Controladores para datos principales de la clase
  final TextEditingController _classNameController = TextEditingController();
  final TextEditingController _classroomController = TextEditingController();
  final TextEditingController _teacherController = TextEditingController();

  // Gestión de Imagen / Icono representativo
  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();
  final ClassStorageService _storage = ClassStorageService();
  bool _isSaving = false;

  // Días de la semana para el desplegable
  final List<String> _daysOfWeek = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo'
  ];

  // Lista dinámica de horarios con reloj
  final List<ScheduleItem> _schedules = [ScheduleItem()];

  @override
  void dispose() {
    _classNameController.dispose();
    _classroomController.dispose();
    _teacherController.dispose();
    super.dispose();
  }

  // Funciones para añadir y eliminar bloques de horario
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

  // Abre el reloj nativo para seleccionar hora
  Future<void> _selectTime(BuildContext context, int index, bool isStartTime) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: ICON_COLORS, // Color de la aguja y cabecera del reloj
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

  // Selección de imagen para la clase
  Future<void> _pickImage() async {
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
    }
  }

  String? _timeToStorage(TimeOfDay? time) {
    if (time == null) return null;

    final String hour = time.hour.toString().padLeft(2, '0');
    final String minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  Future<void> _saveClass() async {
    if (_isSaving || !_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isSaving = true);

    try {
      // Guardamos la imagen en documentos de la app, no en la caché temporal.
      final String? imagePath = _selectedImage == null
          ? null
          : await _storage.saveImage(_selectedImage!);

      // Los horarios se guardan como mapas y horas HH:mm.
      // Así la pantalla de edición puede volver a cargarlos correctamente.
      final List<Map<String, dynamic>> savedSchedules = _schedules.map((item) {
        return <String, dynamic>{
          'day': item.day,
          'startTime': _timeToStorage(item.startTime),
          'endTime': _timeToStorage(item.endTime),
        };
      }).toList();

      final Map<String, dynamic> newClass = <String, dynamic>{
        'id': DateTime.now().microsecondsSinceEpoch.toString(),
        'name': _classNameController.text.trim(),
        'classroom': _classroomController.text.trim(),
        'teacher': _teacherController.text.trim(),
        'imagePath': imagePath,
        'schedules': savedSchedules,
      };

      if (!mounted) return;
      Navigator.pop(context, newClass);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo guardar la clase: $error'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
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
                  'Dar de alta clase',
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

                // Recuadro Subir Imagen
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
                          child: const Text('Subir'),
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
                                      value: item.day,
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

                // Botón Terminado
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveClass,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[300],
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      elevation: 0,
                    ),
                    child: Text(_isSaving ? 'Guardando...' : 'Terminado'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),

      // Ubicación del botón flotante a la izquierda
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,

      // Botón para volver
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