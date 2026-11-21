import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import 'select_pictogram.dart';
import 'fav_pictograms.dart';
import 'recent_pictograms.dart';

// Colores Sikkens
const ICON_COLORS = Color.fromRGBO(168, 101, 140, 1.0); // lila (y7.27.43)
const BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);

// Auxiliar para representar cada paso (soporta pictograma ARASAAC o imagen subida)
class TaskStepItem {
  TextEditingController textController;
  ArasaacPictogram? pictogram;
  Uint8List? customImageBytes;

  TaskStepItem({
    required this.textController,
    this.pictogram,
    this.customImageBytes,
  });
}

// Auxiliar para representar un Plan Alternativo con su propia secuencia de pasos
class AlternativePlanItem {
  TextEditingController titleController;
  ArasaacPictogram? pictogram;
  Uint8List? customImageBytes;
  List<TaskStepItem> steps;

  AlternativePlanItem({
    required this.titleController,
    this.pictogram,
    this.customImageBytes,
    List<TaskStepItem>? steps,
  }) : steps = steps ?? [TaskStepItem(textController: TextEditingController())];

  void dispose() {
    titleController.dispose();
    for (var s in steps) {
      s.textController.dispose();
    }
  }
}

class AddTaskPage extends StatefulWidget {
  const AddTaskPage({super.key});

  @override
  State<AddTaskPage> createState() => _AddTaskPageState();
}

class _AddTaskPageState extends State<AddTaskPage> {
  final _formKey = GlobalKey<FormState>();

  // Controlador principal
  final TextEditingController _nameController = TextEditingController();

  // Selector de tipo de tarea
  String _selectedType = 'Tarea común';
  final List<String> _taskTypes = [
    'Tarea común',
    'Tarea de reprografía',
    'Tarea de comedor',
  ];

  // Fecha y hora de inicio
  DateTime? _startDateTime;

  // Duración en horas y minutos
  TimeOfDay? _durationTime;

  // Pictograma principal (ARASAAC o imagen local)
  ArasaacPictogram? _mainPictogram;
  Uint8List? _mainCustomImageBytes;

  // Lista dinámica: "Pasos a seguir"
  final List<TaskStepItem> _steps = [
    TaskStepItem(textController: TextEditingController()),
  ];

  // Lista dinámica: "Planes alternativos" (cada uno con su secuencia de pasos)
  final List<AlternativePlanItem> _alternativePlans = [
    AlternativePlanItem(titleController: TextEditingController()),
  ];

  @override
  void dispose() {
    _nameController.dispose();
    for (var step in _steps) {
      step.textController.dispose();
    }
    for (var plan in _alternativePlans) {
      plan.dispose();
    }
    super.dispose();
  }

  // Aplica el pictograma o imagen devuelto por cualquiera de las 3 pantallas
  void _aplicarPictogramaSeleccionado(
      dynamic resultado, {
        TaskStepItem? targetStep,
        AlternativePlanItem? targetPlan,
      }) {
    if (resultado == null || !mounted) return;

    setState(() {
      if (targetStep != null) {
        if (resultado is ArasaacPictogram) {
          targetStep.pictogram = resultado;
          targetStep.customImageBytes = null;
        } else if (resultado is Uint8List) {
          targetStep.customImageBytes = resultado;
          targetStep.pictogram = null;
        }
      } else if (targetPlan != null) {
        if (resultado is ArasaacPictogram) {
          targetPlan.pictogram = resultado;
          targetPlan.customImageBytes = null;
        } else if (resultado is Uint8List) {
          targetPlan.customImageBytes = resultado;
          targetPlan.pictogram = null;
        }
      } else {
        if (resultado is ArasaacPictogram) {
          _mainPictogram = resultado;
          _mainCustomImageBytes = null;
        } else if (resultado is Uint8List) {
          _mainCustomImageBytes = resultado;
          _mainPictogram = null;
        }
      }
    });
  }

  // Navega a la pantalla correspondiente (Selección, Favoritos o Recientes)
  Future<void> _navegarAPictogramas(
      Widget destino, {
        TaskStepItem? targetStep,
        AlternativePlanItem? targetPlan,
      }) async {
    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => destino),
    );
    _aplicarPictogramaSeleccionado(
      resultado,
      targetStep: targetStep,
      targetPlan: targetPlan,
    );
  }

  // Selección encadenada de Fecha y Hora de inicio
  Future<void> _selectStartDateTime(BuildContext context) async {
    final DateTime initial = _startDateTime ?? DateTime.now();

    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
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

    if (pickedDate == null || !mounted) return;

    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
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

    if (!mounted) return;

    final TimeOfDay finalTime = pickedTime ?? TimeOfDay.fromDateTime(initial);

    setState(() {
      _startDateTime = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        finalTime.hour,
        finalTime.minute,
      );
    });
  }

  // Selección de Duración en horas y minutos
  Future<void> _selectDuration(BuildContext context) async {
    final TimeOfDay initial = _durationTime ?? const TimeOfDay(hour: 0, minute: 30);

    final TimeOfDay? pickedDuration = await showTimePicker(
      context: context,
      initialTime: initial,
      helpText: 'Seleccionar duración (Horas : Minutos)',
      hourLabelText: 'Horas',
      minuteLabelText: 'Minutos',
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: Theme(
            data: Theme.of(context).copyWith(
              colorScheme: const ColorScheme.light(
                primary: ICON_COLORS,
              ),
            ),
            child: child!,
          ),
        );
      },
    );

    if (pickedDuration != null && mounted) {
      setState(() {
        _durationTime = pickedDuration;
      });
    }
  }

  String _formatDateTime(DateTime dt) {
    final String day = dt.day.toString().padLeft(2, '0');
    final String month = dt.month.toString().padLeft(2, '0');
    final String hour = dt.hour.toString().padLeft(2, '0');
    final String minute = dt.minute.toString().padLeft(2, '0');
    return '$day/$month/${dt.year} $hour:$minute';
  }

  // Formato visual legible en la cápsula: "01h 30m"
  String _formatDurationLabel(TimeOfDay duration) {
    final String hh = duration.hour.toString().padLeft(2, '0');
    final String mm = duration.minute.toString().padLeft(2, '0');
    return '${hh}h ${mm}m';
  }

  // Formato exacto para guardar en BD/API: "HH:MM:00"
  String _formatDurationSql(TimeOfDay duration) {
    final String hh = duration.hour.toString().padLeft(2, '0');
    final String mm = duration.minute.toString().padLeft(2, '0');
    return '$hh:$mm:00';
  }

  void _saveTask() {
    if (_formKey.currentState!.validate()) {
      final String? formattedDuration =
      _durationTime != null ? _formatDurationSql(_durationTime!) : null;

      final newTask = {
        'name': _nameController.text.trim(),
        'type': _selectedType,
        'startDateTime': _startDateTime?.toIso8601String(),
        'duration': formattedDuration, // Se guarda como "hora:minuto:00" (ej. "01:30:00")
        'mainPictogramId': _mainPictogram?.id,
        'steps': _steps
            .map((s) => {
          'text': s.textController.text.trim(),
          'pictogramId': s.pictogram?.id,
        })
            .toList(),
        'alternativePlans': _alternativePlans
            .map((plan) => {
          'title': plan.titleController.text.trim(),
          'pictogramId': plan.pictogram?.id,
          'steps': plan.steps
              .map((s) => {
            'text': s.textController.text.trim(),
            'pictogramId': s.pictogram?.id,
          })
              .toList(),
        })
            .toList(),
      };

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tarea "${newTask['name']}" guardada correctamente'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, newTask);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leadingWidth: 90,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12.0, top: 6.0, bottom: 6.0),
          child: Image.asset(
            'imgs/seluvis.png',
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => const CircleAvatar(
              backgroundColor: ICON_COLORS,
              child: Text('Logo', style: TextStyle(color: Colors.white, fontSize: 10)),
            ),
          ),
        ),
        title: const Text(
          'Estamos viendo el menú de crear nueva tarea',
          style: TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w400,
          ),
          maxLines: 2,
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
                const SizedBox(height: 8),
                const Text(
                  'Crear nueva tarea',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w500,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 18),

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
                  (value == null || value.trim().isEmpty) ? 'Por favor, introduce el nombre' : null,
                ),
                const SizedBox(height: 16),

                // Selector de Tipo (3 píldoras dentro del contenedor gris)
                Container(
                  padding: const EdgeInsets.all(8.0),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(35),
                  ),
                  child: Row(
                    children: _taskTypes.map((type) {
                      final bool isSelected = _selectedType == type;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3.0),
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedType = type;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? ICON_COLORS.withOpacity(0.55)
                                    : ICON_COLORS.withOpacity(0.28),
                                borderRadius: BorderRadius.circular(25),
                                border: isSelected
                                    ? Border.all(color: ICON_COLORS, width: 1.5)
                                    : null,
                              ),
                              child: Text(
                                type,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 16),

                // Selectores de Fecha y Hora de Inicio + Duración (Horas y Minutos)
                Row(
                  children: [
                    // Fecha y hora de inicio
                    Expanded(
                      flex: 3,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(30),
                        onTap: () => _selectStartDateTime(context),
                        child: Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  color: Colors.grey[300],
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                child: Text(
                                  _startDateTime != null
                                      ? _formatDateTime(_startDateTime!)
                                      : 'Fecha y hora inicio',
                                  style: TextStyle(
                                    color: _startDateTime != null ? Colors.black87 : Colors.black54,
                                    fontSize: 13,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(Icons.calendar_today_outlined, size: 22, color: Colors.black87),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Duración (Horas y Minutos -> se guarda como HH:MM:00)
                    Expanded(
                      flex: 2,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(30),
                        onTap: () => _selectDuration(context),
                        child: Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  color: Colors.grey[300],
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                child: Text(
                                  _durationTime != null
                                      ? _formatDurationLabel(_durationTime!)
                                      : 'Duración',
                                  style: TextStyle(
                                    color: _durationTime != null ? Colors.black87 : Colors.black54,
                                    fontSize: 13,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(Icons.timer_outlined, size: 22, color: Colors.black87),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                // Recuadro Pictograma + 3 botones conectados con Navigator
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Cuadrado gris para vista previa del pictograma
                    GestureDetector(
                      onTap: () => _navegarAPictogramas(const SelectPictogramPage()),
                      child: Container(
                        width: 115,
                        height: 115,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: _mainPictogram != null
                            ? Image.network(_mainPictogram!.imageUrl, fit: BoxFit.contain)
                            : _mainCustomImageBytes != null
                            ? ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.memory(_mainCustomImageBytes!, fit: BoxFit.cover),
                        )
                            : const SizedBox.shrink(),
                      ),
                    ),
                    const SizedBox(width: 14),

                    // 3 píldoras apiladas conectadas cada una a su pantalla
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildPictogramOptionButton(
                            'Seleccionar pictograma',
                            onTap: () => _navegarAPictogramas(const SelectPictogramPage()),
                          ),
                          const SizedBox(height: 8),
                          _buildPictogramOptionButton(
                            'Pictogramas favoritos',
                            onTap: () => _navegarAPictogramas(const FavPictogramsPage()),
                          ),
                          const SizedBox(height: 8),
                          _buildPictogramOptionButton(
                            'Pictogramas recientes',
                            onTap: () => _navegarAPictogramas(const RecentPictogramsPage()),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // BLOQUE 1: Pasos a seguir
                _buildStepSection(
                  title: 'Pasos a seguir',
                  items: _steps,
                  onAdd: () {
                    setState(() {
                      _steps.add(TaskStepItem(textController: TextEditingController()));
                    });
                  },
                  onRemove: (index) {
                    if (_steps.length > 1) {
                      setState(() {
                        _steps[index].textController.dispose();
                        _steps.removeAt(index);
                      });
                    }
                  },
                ),
                const SizedBox(height: 20),

                // BLOQUE 2: Planes alternativos (cada plan con su propia secuencia de pasos)
                _buildAlternativePlansSection(),
                const SizedBox(height: 26),

                // Botón Terminado centrado
                Center(
                  child: ElevatedButton(
                    onPressed: _saveTask,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[300],
                      foregroundColor: Colors.black87,
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      elevation: 0,
                    ),
                    child: const Text('Terminado', style: TextStyle(fontSize: 13)),
                  ),
                ),

                // Espacio extra inferior para el botón flotante Volver
                const SizedBox(height: 56),
              ],
            ),
          ),
        ),
      ),

      // Botón flotante Volver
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
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: const Row(
          children: [
            Icon(Icons.copyright, size: 14, color: Colors.black87),
            SizedBox(width: 8),
            Text(
              'Copyright Seluvis, 2026',
              style: TextStyle(color: Colors.black87, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  // Botón en forma de píldora para las opciones de pictograma
  Widget _buildPictogramOptionButton(String label, {required VoidCallback onTap}) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.grey[300],
        foregroundColor: Colors.black87,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        minimumSize: const Size(0, 32),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }

  // Render de una fila individual de paso (reutilizable en Pasos a seguir y en Planes alternativos)
  Widget _buildStepRow({
    required TaskStepItem item,
    required int index,
    required VoidCallback onRemove,
    Color? rowColor,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Container(
        decoration: BoxDecoration(
          color: rowColor ?? Colors.grey[400],
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            IconButton(
              icon: item.pictogram != null
                  ? ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Image.network(
                  item.pictogram!.imageUrl,
                  width: 24,
                  height: 24,
                  fit: BoxFit.contain,
                ),
              )
                  : item.customImageBytes != null
                  ? ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Image.memory(
                  item.customImageBytes!,
                  width: 24,
                  height: 24,
                  fit: BoxFit.cover,
                ),
              )
                  : const Icon(
                Icons.add_photo_alternate_outlined,
                color: Colors.black87,
                size: 22,
              ),
              onPressed: () => _navegarAPictogramas(
                const SelectPictogramPage(),
                targetStep: item,
              ),
            ),
            Text(
              '${index + 1}. ',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.black87,
              ),
            ),
            Expanded(
              child: TextFormField(
                controller: item.textController,
                decoration: const InputDecoration(
                  hintText: 'Escribir paso...',
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 10),
                ),
                style: const TextStyle(fontSize: 14, color: Colors.black87),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.black87, size: 20),
              onPressed: onRemove,
            ),
          ],
        ),
      ),
    );
  }

  // Render de la sección "Pasos a seguir"
  Widget _buildStepSection({
    required String title,
    required List<TaskStepItem> items,
    required VoidCallback onAdd,
    required Function(int) onRemove,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4.0, bottom: 6.0),
          child: Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: Colors.black87),
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            children: [
              ...List.generate(items.length, (index) {
                return _buildStepRow(
                  item: items[index],
                  index: index,
                  onRemove: () => onRemove(index),
                );
              }),
              const SizedBox(height: 4),
              ElevatedButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add_circle, color: Colors.white, size: 22),
                label: const Text(
                  'Añadir más',
                  style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ICON_COLORS.withOpacity(0.45),
                  minimumSize: const Size.fromHeight(40),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  elevation: 0,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Render de la sección "Planes alternativos", cada uno con su propia secuencia de pasos
  Widget _buildAlternativePlansSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 4.0, bottom: 6.0),
          child: Text(
            'Planes alternativos',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: Colors.black87),
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            children: [
              ...List.generate(_alternativePlans.length, (planIndex) {
                final plan = _alternativePlans[planIndex];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.grey[400],
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Cabecera del Plan Alternativo (pictograma + nombre del plan + eliminar plan)
                        Row(
                          children: [
                            IconButton(
                              icon: plan.pictogram != null
                                  ? ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: Image.network(
                                  plan.pictogram!.imageUrl,
                                  width: 24,
                                  height: 24,
                                  fit: BoxFit.contain,
                                ),
                              )
                                  : plan.customImageBytes != null
                                  ? ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: Image.memory(
                                  plan.customImageBytes!,
                                  width: 24,
                                  height: 24,
                                  fit: BoxFit.cover,
                                ),
                              )
                                  : const Icon(
                                Icons.add_photo_alternate_outlined,
                                color: Colors.black87,
                                size: 22,
                              ),
                              onPressed: () => _navegarAPictogramas(
                                const SelectPictogramPage(),
                                targetPlan: plan,
                              ),
                            ),
                            Text(
                              'Plan ${planIndex + 1}: ',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            Expanded(
                              child: TextFormField(
                                controller: plan.titleController,
                                decoration: const InputDecoration(
                                  hintText: 'Nombre del plan alternativo...',
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(vertical: 8),
                                ),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                            if (_alternativePlans.length > 1)
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.black87, size: 20),
                                onPressed: () {
                                  setState(() {
                                    _alternativePlans[planIndex].dispose();
                                    _alternativePlans.removeAt(planIndex);
                                  });
                                },
                              ),
                          ],
                        ),
                        const Divider(height: 8, thickness: 1, color: Colors.black12),
                        const Padding(
                          padding: EdgeInsets.only(left: 8.0, bottom: 6.0, top: 2.0),
                          child: Text(
                            'Secuencia de pasos del plan:',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Colors.black87,
                            ),
                          ),
                        ),

                        // Lista de pasos dentro de este Plan Alternativo
                        ...List.generate(plan.steps.length, (stepIndex) {
                          return _buildStepRow(
                            item: plan.steps[stepIndex],
                            index: stepIndex,
                            rowColor: Colors.grey[200],
                            onRemove: () {
                              if (plan.steps.length > 1) {
                                setState(() {
                                  plan.steps[stepIndex].textController.dispose();
                                  plan.steps.removeAt(stepIndex);
                                });
                              }
                            },
                          );
                        }),

                        // Botón para añadir un paso más dentro de este Plan Alternativo
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () {
                              setState(() {
                                plan.steps.add(
                                  TaskStepItem(textController: TextEditingController()),
                                );
                              });
                            },
                            icon: const Icon(Icons.add_circle_outline, size: 18, color: Colors.black87),
                            label: const Text(
                              'Añadir paso al plan',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 4),
              ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _alternativePlans.add(
                      AlternativePlanItem(titleController: TextEditingController()),
                    );
                  });
                },
                icon: const Icon(Icons.add_circle, color: Colors.white, size: 22),
                label: const Text(
                  'Añadir plan alternativo',
                  style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ICON_COLORS.withOpacity(0.45),
                  minimumSize: const Size.fromHeight(40),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  elevation: 0,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}