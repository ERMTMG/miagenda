import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../api/arasaac_service.dart';
import '../api/student_task_manager.dart';
import 'select_pictogram.dart';
import 'fav_pictograms.dart';
import 'recent_pictograms.dart';
import '../components/app_colors.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../components/pictogram_selector_block.dart';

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
  /// Rol que abre la pantalla ('student', 'professional', 'family-tutor', 'administrator').
  /// Por defecto 'student' para mantener compatibilidad con llamadas existentes.
  final String userRole;

  const AddTaskPage({
    super.key,
    this.userRole = 'student',
  });

  @override
  State<AddTaskPage> createState() => _AddTaskPageState();
}

class _AddTaskPageState extends State<AddTaskPage> {
  final _formKey = GlobalKey<FormState>();

  bool get _isStudent => widget.userRole == 'student';
  bool _isSaving = false;

  final TextEditingController _nameController = TextEditingController();

  // Campos específicos de alumno (POST /api/student/tasks)
  String _descriptionMode = 'txt'; // 'txt' | 'pictogram'
  final TextEditingController _descriptionController = TextEditingController();
  ArasaacPictogram? _descriptionPictogram;
  Uint8List? _descriptionCustomImageBytes;

  // Campos reservados para otros roles (profesional / tutor / admin)
  String _selectedType = 'Tarea común';
  final List<String> _taskTypes = [
    'Tarea común',
    'Tarea de reprografía',
    'Tarea de comedor',
  ];

  DateTime? _startDateTime;
  TimeOfDay? _durationTime;

  ArasaacPictogram? _mainPictogram;
  Uint8List? _mainCustomImageBytes;

  final List<TaskStepItem> _steps = [
    TaskStepItem(textController: TextEditingController()),
  ];

  final List<AlternativePlanItem> _alternativePlans = [
    AlternativePlanItem(titleController: TextEditingController()),
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    for (var step in _steps) {
      step.textController.dispose();
    }
    for (var plan in _alternativePlans) {
      plan.dispose();
    }
    super.dispose();
  }

  void _aplicarPictogramaSeleccionado(
      dynamic resultado, {
        TaskStepItem? targetStep,
        AlternativePlanItem? targetPlan,
        bool isDescription = false,
      }) {
    if (resultado == null || !mounted) return;

    setState(() {
      if (isDescription) {
        if (resultado is ArasaacPictogram) {
          _descriptionPictogram = resultado;
          _descriptionCustomImageBytes = null;
        } else if (resultado is Uint8List) {
          _descriptionCustomImageBytes = resultado;
          _descriptionPictogram = null;
        }
      } else if (targetStep != null) {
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

  Future<void> _navegarAPictogramas(
      Widget destino, {
        TaskStepItem? targetStep,
        AlternativePlanItem? targetPlan,
        bool isDescription = false,
      }) async {
    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => destino),
    );
    _aplicarPictogramaSeleccionado(
      resultado,
      targetStep: targetStep,
      targetPlan: targetPlan,
      isDescription: isDescription,
    );
  }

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
              primary: AppColors.primaryLilac,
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
              primary: AppColors.primaryLilac,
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
                primary: AppColors.primaryLilac,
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

  String _formatDurationLabel(TimeOfDay duration) {
    final String hh = duration.hour.toString().padLeft(2, '0');
    final String mm = duration.minute.toString().padLeft(2, '0');
    return '${hh}h ${mm}m';
  }

  String _formatDurationSql(TimeOfDay duration) {
    final String hh = duration.hour.toString().padLeft(2, '0');
    final String mm = duration.minute.toString().padLeft(2, '0');
    return '$hh:$mm:00';
  }

  /// Convierte imagen personalizada o pictograma ARASAAC a Base64 para el backend.
  Future<String?> _encodeMediaToBase64(
      Uint8List? customBytes,
      ArasaacPictogram? pictogram,
      ) async {
    if (customBytes != null) {
      return base64Encode(customBytes);
    }
    if (pictogram != null) {
      try {
        final response = await http.get(Uri.parse(pictogram.imageUrl));
        if (response.statusCode == 200) {
          return base64Encode(response.bodyBytes);
        }
      } catch (e) {
        print('Error descargando pictograma para Base64: $e');
      }
    }
    return null;
  }

  Future<void> _saveTask() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;

    if (_isStudent) {
      await _saveStudentTask();
    } else {
      _saveOtherRoleTask();
    }
  }

  Future<void> _saveStudentTask() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    // Validaciones obligatorias del esquema POST /api/student/tasks
    if (_startDateTime == null) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Por favor, selecciona la fecha y hora de inicio'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_durationTime == null ||
        (_durationTime!.hour == 0 && _durationTime!.minute == 0)) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Por favor, selecciona una duración mayor a 0 minutos'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final String? thumbnailBase64 =
      await _encodeMediaToBase64(_mainCustomImageBytes, _mainPictogram);

      String? descriptionBase64;
      if (_descriptionMode == 'txt') {
        final String descText = _descriptionController.text.trim();
        if (descText.isNotEmpty) {
          descriptionBase64 = base64Encode(utf8.encode(descText));
        }
      } else if (_descriptionMode == 'pictogram') {
        descriptionBase64 = await _encodeMediaToBase64(
          _descriptionCustomImageBytes,
          _descriptionPictogram,
        );
      }

      final Map<String, dynamic> payload = {
        'name': _nameController.text.trim(),
        'thumbnail': thumbnailBase64,
        'descriptionMode': _descriptionMode,
        'description': descriptionBase64,
        'beginTime': _startDateTime!.toUtc().toIso8601String(),
        'duration': _formatDurationSql(_durationTime!),
      };

      final manager = StudentTaskManager();
      final int? createdTaskId = await manager.createTask(payload);

      if (!mounted) return;
      setState(() => _isSaving = false);

      if (createdTaskId != null) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Tarea "${payload['name']}" guardada correctamente'),
            backgroundColor: Colors.green,
          ),
        );
        navigator.pop(true);
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text(manager.lastError ?? 'Error al crear la tarea'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Error inesperado: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// Flujo temporal para cuando se implementen el resto de roles
  void _saveOtherRoleTask() {
    final String? formattedDuration =
    _durationTime != null ? _formatDurationSql(_durationTime!) : null;

    final newTask = {
      'name': _nameController.text.trim(),
      'type': _selectedType,
      'startDateTime': _startDateTime?.toIso8601String(),
      'duration': formattedDuration,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const SeluvisAppBar(
        title: 'Crear nueva tarea',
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
                  enabled: !_isSaving,
                  maxLength: 255,
                  decoration: InputDecoration(
                    hintText: 'Nombre',
                    counterText: '',
                    filled: true,
                    fillColor: Colors.grey[300],
                    contentPadding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Por favor, introduce el nombre'
                      : null,
                ),
                const SizedBox(height: 16),

                // Selector de Tipo (solo para roles distintos a alumno)
                if (!_isStudent) ...[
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
                                padding: const EdgeInsets.symmetric(
                                    vertical: 10, horizontal: 6),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.primaryLilac.withOpacity(0.55)
                                      : AppColors.primaryLilac.withOpacity(0.28),
                                  borderRadius: BorderRadius.circular(25),
                                  border: isSelected
                                      ? Border.all(
                                      color: AppColors.primaryLilac,
                                      width: 1.5)
                                      : null,
                                ),
                                child: Text(
                                  type,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.w500,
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
                ],

                // Selectores de Fecha y Hora de Inicio + Duración
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(30),
                        onTap: _isSaving ? null : () => _selectStartDateTime(context),
                        child: Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  color: Colors.grey[300],
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                child: Text(
                                  _startDateTime != null
                                      ? _formatDateTime(_startDateTime!)
                                      : 'Fecha y hora inicio',
                                  style: TextStyle(
                                    color: _startDateTime != null
                                        ? Colors.black87
                                        : Colors.black54,
                                    fontSize: 13,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(Icons.calendar_today_outlined,
                                size: 22, color: Colors.black87),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(30),
                        onTap: _isSaving ? null : () => _selectDuration(context),
                        child: Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  color: Colors.grey[300],
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                child: Text(
                                  _durationTime != null
                                      ? _formatDurationLabel(_durationTime!)
                                      : 'Duración',
                                  style: TextStyle(
                                    color: _durationTime != null
                                        ? Colors.black87
                                        : Colors.black54,
                                    fontSize: 13,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(Icons.timer_outlined,
                                size: 22, color: Colors.black87),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                // Bloque de Pictograma Principal reutilizable (thumbnail)
                PictogramSelectorBlock(
                  pictogram: _mainPictogram,
                  customImageBytes: _mainCustomImageBytes,
                  onSelectTap: () =>
                      _navegarAPictogramas(const SelectPictogramPage()),
                  onFavoritesTap: () =>
                      _navegarAPictogramas(const FavPictogramsPage()),
                  onRecentTap: () =>
                      _navegarAPictogramas(const RecentPictogramsPage()),
                ),
                const SizedBox(height: 24),

                // BLOQUE ESPECÍFICO DE ALUMNO: Descripción (Texto o Pictograma)
                if (_isStudent) ...[
                  _buildStudentDescriptionSection(),
                ] else ...[
                  // BLOQUES DE OTROS ROLES: Pasos y Planes alternativos
                  _buildStepSection(
                    title: 'Pasos a seguir',
                    items: _steps,
                    onAdd: () {
                      setState(() {
                        _steps.add(
                            TaskStepItem(textController: TextEditingController()));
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
                  _buildAlternativePlansSection(),
                ],
                const SizedBox(height: 26),

                // Botón Terminado centrado
                Center(
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveTask,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[300],
                      foregroundColor: Colors.black87,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 32, vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15)),
                      elevation: 0,
                    ),
                    child: _isSaving
                        ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primaryLilac,
                      ),
                    )
                        : const Text('Terminado',
                        style: TextStyle(fontSize: 13)),
                  ),
                ),

                const SizedBox(height: 56),
              ],
            ),
          ),
        ),
      ),

      // Botón flotante Volver
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: const FloatingBackButton(),
    );
  }

  /// Bloque de descripción del alumno (compatible con descriptionMode: 'txt' | 'pictogram')
  Widget _buildStudentDescriptionSection() {
    final bool hasDescMedia =
        _descriptionPictogram != null || _descriptionCustomImageBytes != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 4.0, bottom: 6.0),
          child: Text(
            'Descripción (Opcional)',
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: Colors.black87),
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
              // Selector Texto / Pictograma
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: _isSaving
                          ? null
                          : () => setState(() => _descriptionMode = 'txt'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _descriptionMode == 'txt'
                              ? AppColors.primaryLilac.withOpacity(0.55)
                              : AppColors.primaryLilac.withOpacity(0.25),
                          borderRadius: BorderRadius.circular(20),
                          border: _descriptionMode == 'txt'
                              ? Border.all(
                              color: AppColors.primaryLilac, width: 1.5)
                              : null,
                        ),
                        child: const Text(
                          'Texto',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GestureDetector(
                      onTap: _isSaving
                          ? null
                          : () =>
                          setState(() => _descriptionMode = 'pictogram'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _descriptionMode == 'pictogram'
                              ? AppColors.primaryLilac.withOpacity(0.55)
                              : AppColors.primaryLilac.withOpacity(0.25),
                          borderRadius: BorderRadius.circular(20),
                          border: _descriptionMode == 'pictogram'
                              ? Border.all(
                              color: AppColors.primaryLilac, width: 1.5)
                              : null,
                        ),
                        child: const Text(
                          'Pictograma',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_descriptionMode == 'txt')
                TextFormField(
                  controller: _descriptionController,
                  enabled: !_isSaving,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'Escribe detalles de la tarea...',
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.all(14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide.none,
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    children: [
                      if (hasDescMedia)
                        Align(
                          alignment: Alignment.centerRight,
                          child: IconButton(
                            tooltip: 'Quitar pictograma',
                            icon: const Icon(Icons.close,
                                color: Colors.black54, size: 18),
                            onPressed: () {
                              setState(() {
                                _descriptionPictogram = null;
                                _descriptionCustomImageBytes = null;
                              });
                            },
                          ),
                        ),
                      PictogramSelectorBlock(
                        pictogram: _descriptionPictogram,
                        customImageBytes: _descriptionCustomImageBytes,
                        onSelectTap: () => _navegarAPictogramas(
                          const SelectPictogramPage(),
                          isDescription: true,
                        ),
                        onFavoritesTap: () => _navegarAPictogramas(
                          const FavPictogramsPage(),
                          isDescription: true,
                        ),
                        onRecentTap: () => _navegarAPictogramas(
                          const RecentPictogramsPage(),
                          isDescription: true,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStepRow({
    required TaskStepItem item,
    required int index,
    required VoidCallback onRemove,
    Color? rowColor,
  }) {
    final bool hasMedia = item.pictogram != null || item.customImageBytes != null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 6, 8, 12),
        decoration: BoxDecoration(
          color: rowColor ?? Colors.grey[400],
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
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
                if (hasMedia)
                  IconButton(
                    tooltip: 'Quitar pictograma',
                    icon: const Icon(Icons.close, color: Colors.black54, size: 18),
                    onPressed: () {
                      setState(() {
                        item.pictogram = null;
                        item.customImageBytes = null;
                      });
                    },
                  ),
                IconButton(
                  icon: const Icon(Icons.delete_outline,
                      color: Colors.black87, size: 20),
                  onPressed: onRemove,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: PictogramSelectorBlock(
                pictogram: item.pictogram,
                customImageBytes: item.customImageBytes,
                onSelectTap: () => _navegarAPictogramas(
                  const SelectPictogramPage(),
                  targetStep: item,
                ),
                onFavoritesTap: () => _navegarAPictogramas(
                  const FavPictogramsPage(),
                  targetStep: item,
                ),
                onRecentTap: () => _navegarAPictogramas(
                  const RecentPictogramsPage(),
                  targetStep: item,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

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
            style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: Colors.black87),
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
                icon:
                const Icon(Icons.add_circle, color: Colors.white, size: 22),
                label: const Text(
                  'Añadir más',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w500),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryLilac.withOpacity(0.45),
                  minimumSize: const Size.fromHeight(40),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
                  elevation: 0,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAlternativePlansSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 4.0, bottom: 6.0),
          child: Text(
            'Planes alternativos',
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: Colors.black87),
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
                final bool planHasMedia =
                    plan.pictogram != null || plan.customImageBytes != null;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey[400],
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const SizedBox(width: 4),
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
                                  contentPadding:
                                  EdgeInsets.symmetric(vertical: 8),
                                ),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                            if (planHasMedia)
                              IconButton(
                                tooltip: 'Quitar pictograma del plan',
                                icon: const Icon(Icons.close,
                                    color: Colors.black54, size: 18),
                                onPressed: () {
                                  setState(() {
                                    plan.pictogram = null;
                                    plan.customImageBytes = null;
                                  });
                                },
                              ),
                            if (_alternativePlans.length > 1)
                              IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    color: Colors.black87, size: 20),
                                onPressed: () {
                                  setState(() {
                                    _alternativePlans[planIndex].dispose();
                                    _alternativePlans.removeAt(planIndex);
                                  });
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: PictogramSelectorBlock(
                            pictogram: plan.pictogram,
                            customImageBytes: plan.customImageBytes,
                            onSelectTap: () => _navegarAPictogramas(
                              const SelectPictogramPage(),
                              targetPlan: plan,
                            ),
                            onFavoritesTap: () => _navegarAPictogramas(
                              const FavPictogramsPage(),
                              targetPlan: plan,
                            ),
                            onRecentTap: () => _navegarAPictogramas(
                              const RecentPictogramsPage(),
                              targetPlan: plan,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Divider(
                            height: 8, thickness: 1, color: Colors.black12),
                        const Padding(
                          padding:
                          EdgeInsets.only(left: 8.0, bottom: 6.0, top: 4.0),
                          child: Text(
                            'Secuencia de pasos del plan:',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Colors.black87,
                            ),
                          ),
                        ),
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
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () {
                              setState(() {
                                plan.steps.add(
                                  TaskStepItem(
                                      textController: TextEditingController()),
                                );
                              });
                            },
                            icon: const Icon(Icons.add_circle_outline,
                                size: 18, color: Colors.black87),
                            label: const Text(
                              'Añadir paso al plan',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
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
                      AlternativePlanItem(
                          titleController: TextEditingController()),
                    );
                  });
                },
                icon:
                const Icon(Icons.add_circle, color: Colors.white, size: 22),
                label: const Text(
                  'Añadir plan alternativo',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w500),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryLilac.withOpacity(0.45),
                  minimumSize: const Size.fromHeight(40),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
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