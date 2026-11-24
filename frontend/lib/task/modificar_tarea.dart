import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../api/arasaac_service.dart';
import '../api/student_task_manager.dart';
import 'alta_tarea.dart' show TaskStepItem;
import 'select_pictogram.dart';
import 'fav_pictograms.dart';
import 'recent_pictograms.dart';
import '../components/app_colors.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../components/pictogram_selector_block.dart';
import 'dart:async';

class EditTaskPage extends StatefulWidget {
  final String userRole;
  final int taskId;
  final int? currentUserId;

  const EditTaskPage({
    super.key,
    required this.taskId,
    this.userRole = 'student',
    this.currentUserId,
  });

  @override
  State<EditTaskPage> createState() => _EditTaskPageState();
}

class _EditTaskPageState extends State<EditTaskPage> {
  final _formKey = GlobalKey<FormState>();
  final StudentTaskManager _taskManager = StudentTaskManager();

  bool _isLoading = true;
  bool _isSaving = false;
  String? _blockMessage;

  final TextEditingController _nameController = TextEditingController();

  DateTime? _startDateTime;
  TimeOfDay? _durationTime;

  ArasaacPictogram? _mainPictogram;
  Uint8List? _mainCustomImageBytes;
  bool _thumbnailChanged = false;

  List<TaskStepItem> _steps = [];
  List<String> _originalSteps = [];

  bool _confirmingDelete = false;
  Timer? _deleteConfirmTimer;

  @override
  void initState() {
    super.initState();
    _loadTask();
  }

  @override
  void dispose() {
    _deleteConfirmTimer?.cancel();
    _nameController.dispose();
    for (var step in _steps) {
      step.textController.dispose();
    }
    super.dispose();
  }

  bool _canEditTask(Map<String, dynamic> taskDetails) {
    final DateTime? beginDt =
    DateTime.tryParse((taskDetails['beginTime'] ?? '').toString())?.toLocal();
    if (beginDt == null || !beginDt.isAfter(DateTime.now())) {
      return false;
    }

    final dynamic authorId = taskDetails['by'] ?? taskDetails['authorId'];
    final dynamic expectedUserId =
        widget.currentUserId ?? taskDetails['forStudent'];

    if (authorId == null || expectedUserId == null) return false;
    return authorId.toString() == expectedUserId.toString();
  }

  Future<void> _loadTask() async {
    setState(() {
      _isLoading = true;
      _blockMessage = null;
    });

    try {
      final bool ok = await _taskManager.getTaskDetails(widget.taskId);
      if (!mounted) return;

      if (!ok) {
        setState(() {
          _blockMessage = 'No se pudo cargar la tarea seleccionada.';
          _isLoading = false;
        });
        return;
      }

      final details = Map<String, dynamic>.from(_taskManager.tareaActual);

      if (!_canEditTask(details)) {
        setState(() {
          _blockMessage =
          'Solo puedes modificar tareas creadas por ti que aún no hayan empezado.';
          _isLoading = false;
        });
        return;
      }

      _populateFormFromTask(details);
      setState(() => _isLoading = false);
    } catch (e) {
      print('Error cargando tarea ${widget.taskId}: $e');
      if (!mounted) return;
      setState(() {
        _blockMessage = 'Error al cargar la tarea.';
        _isLoading = false;
      });
    }
  }

  void _populateFormFromTask(Map<String, dynamic> task) {
    for (var s in _steps) {
      s.textController.dispose();
    }

    _nameController.text = (task['name'] ?? '').toString();
    _startDateTime =
        DateTime.tryParse((task['beginTime'] ?? '').toString())?.toLocal();
    _durationTime = _parseDurationTime(task['duration']);

    _mainPictogram = null;
    _mainCustomImageBytes = null;
    _thumbnailChanged = false;
    final dynamic rawThumb = task['thumbnail'];
    if (rawThumb is String && rawThumb.isNotEmpty) {
      try {
        _mainCustomImageBytes = base64Decode(rawThumb);
      } catch (_) {}
    }

    final List rawSteps = (task['steps'] is List) ? task['steps'] : [];
    final List<String> stepNames = rawSteps
        .map((s) => s is Map ? (s['step'] ?? '').toString().trim() : s.toString().trim())
        .where((s) => s.isNotEmpty)
        .toList();

    _originalSteps = List<String>.from(stepNames);
    if (stepNames.isNotEmpty) {
      _steps = stepNames
          .map((text) => TaskStepItem(textController: TextEditingController(text: text)))
          .toList();
    } else {
      _steps = [TaskStepItem(textController: TextEditingController())];
    }
  }

  TimeOfDay? _parseDurationTime(dynamic rawDuration) {
    if (rawDuration == null) return null;
    final parts = rawDuration.toString().split(':');
    if (parts.length < 2) return null;
    final int h = int.tryParse(parts[0]) ?? 0;
    final int m = int.tryParse(parts[1]) ?? 0;
    return TimeOfDay(hour: h, minute: m);
  }

  void _aplicarPictogramaSeleccionado(dynamic resultado) {
    if (resultado == null || !mounted) return;

    setState(() {
      if (resultado is ArasaacPictogram) {
        _mainPictogram = resultado;
        _mainCustomImageBytes = null;
        _thumbnailChanged = true;
      } else if (resultado is Uint8List) {
        _mainCustomImageBytes = resultado;
        _mainPictogram = null;
        _thumbnailChanged = true;
      }
    });
  }

  Future<void> _navegarAPictogramas(Widget destino) async {
    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => destino),
    );
    _aplicarPictogramaSeleccionado(resultado);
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

  String _minutesToSqlTime(int totalMinutes) {
    final int hh = totalMinutes ~/ 60;
    final int mm = totalMinutes % 60;
    return '${hh.toString().padLeft(2, '0')}:${mm.toString().padLeft(2, '0')}:00';
  }

  Future<String> _encodeMediaToBase64(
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
    return '';
  }

  bool _stepsHaveChanged(List<String> newSteps) {
    if (newSteps.length != _originalSteps.length) return true;
    for (int i = 0; i < newSteps.length; i++) {
      if (newSteps[i] != _originalSteps[i]) return true;
    }
    return false;
  }

  Future<void> _saveChanges() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    if (_startDateTime != null && !_startDateTime!.isAfter(DateTime.now())) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Esta tarea ya ha empezado y no se puede modificar'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final int totalMinutes =
    _durationTime != null ? (_durationTime!.hour * 60 + _durationTime!.minute) : 0;

    final List<String> validSteps = _steps
        .map((s) => s.textController.text.trim())
        .where((text) => text.isNotEmpty)
        .toList();

    for (final stepText in validSteps) {
      if (stepText.length < 4 || stepText.length > 64) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('El paso "$stepText" debe tener entre 4 y 64 caracteres'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    final Set<String> uniqueSteps = validSteps.map((s) => s.toLowerCase()).toSet();
    if (uniqueSteps.length != validSteps.length) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('No puede haber dos pasos con el mismo nombre'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (validSteps.isNotEmpty && totalMinutes < validSteps.length) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'La duración de la tarea no permite guardar ${validSteps.length} pasos',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final Map<String, dynamic> putPayload = {
        'name': _nameController.text.trim(),
      };

      if (_thumbnailChanged) {
        final String encodedThumb = await _encodeMediaToBase64(
          _mainCustomImageBytes,
          _mainPictogram,
        );
        putPayload['thumbnail'] = encodedThumb.isNotEmpty ? encodedThumb : null;
      }

      final bool updated = await _taskManager.updateTask(widget.taskId, putPayload);

      if (!mounted) return;
      if (!updated) {
        setState(() => _isSaving = false);
        messenger.showSnackBar(
          SnackBar(
            content: Text(_taskManager.lastError ?? 'Error al modificar la tarea'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      int failedSteps = 0;
      if (_stepsHaveChanged(validSteps)) {
        for (final oldStep in _originalSteps) {
          await _taskManager.deleteTaskStep(widget.taskId, oldStep);
        }

        for (int i = 0; i < validSteps.length; i++) {
          final int startMin = (totalMinutes * i) ~/ validSteps.length;
          final int endMin = (totalMinutes * (i + 1)) ~/ validSteps.length;

          final bool ok = await _taskManager.addTaskStep(
            widget.taskId,
            step: validSteps[i],
            beginTime: _minutesToSqlTime(startMin),
            endTime: _minutesToSqlTime(endMin),
          );
          if (!ok) failedSteps++;
        }
      }

      if (!mounted) return;
      setState(() => _isSaving = false);

      if (failedSteps == 0) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Tarea "${putPayload['name']}" modificada correctamente'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Tarea modificada, pero $failedSteps paso(s) no se pudieron guardar',
            ),
            backgroundColor: Colors.orange,
          ),
        );
      }

      navigator.pop(true);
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

  Future<void> _onDeleteTap() async {
    if (_isSaving) return;

    if (_startDateTime != null && !_startDateTime!.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Esta tarea ya ha empezado y no se puede eliminar'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Primer toque: activamos el modo confirmación durante 5 segundos
    if (!_confirmingDelete) {
      setState(() => _confirmingDelete = true);
      _deleteConfirmTimer?.cancel();
      _deleteConfirmTimer = Timer(const Duration(seconds: 5), () {
        if (mounted) {
          setState(() => _confirmingDelete = false);
        }
      });
      return;
    }

    // Segundo toque: cancelamos el temporizador y eliminamos
    _deleteConfirmTimer?.cancel();
    setState(() => _confirmingDelete = false);
    await _deleteTask();
  }

  Future<void> _deleteTask() async {
    if (_isSaving) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    setState(() => _isSaving = true);

    try {
      final bool removed = await _taskManager.deleteTask(widget.taskId);

      if (!mounted) return;
      setState(() => _isSaving = false);

      if (removed) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Tarea eliminada correctamente'),
            backgroundColor: Colors.green,
          ),
        );
        navigator.pop(true);
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              _taskManager.lastError ?? 'No se pudo eliminar la tarea',
            ),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const SeluvisAppBar(
        title: 'Modificar tarea',
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
          child: CircularProgressIndicator(color: AppColors.primaryLilac),
        )
            : _blockMessage != null
            ? Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Text(
              _blockMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, color: Colors.black54),
            ),
          ),
        )
            : SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
              horizontal: 24.0, vertical: 16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 8),
                const Text(
                  'Modificar tarea',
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
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  validator: (value) =>
                  (value == null || value.trim().isEmpty)
                      ? 'Por favor, introduce el nombre'
                      : null,
                ),
                const SizedBox(height: 16),

                // Horario solo lectura (PUT /api/tasks/:id solo modifica nombre e imagen)
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: EdgeInsets.only(left: 4.0, bottom: 6.0),
                    child: Text(
                      'Horario (No modificable)',
                      style: TextStyle(
                          fontSize: 13, color: Colors.black54),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          _startDateTime != null
                              ? _formatDateTime(_startDateTime!)
                              : 'Sin fecha',
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 13,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          _durationTime != null
                              ? _formatDurationLabel(_durationTime!)
                              : 'Sin duración',
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 13,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                // Bloque de Pictograma Principal (thumbnail)
                PictogramSelectorBlock(
                  pictogram: _mainPictogram,
                  customImageBytes: _mainCustomImageBytes,
                  onSelectTap: () => _navegarAPictogramas(
                      const SelectPictogramPage()),
                  onFavoritesTap: () => _navegarAPictogramas(
                      const FavPictogramsPage()),
                  onRecentTap: () => _navegarAPictogramas(
                      const RecentPictogramsPage()),
                ),
                if (_mainPictogram != null ||
                    _mainCustomImageBytes != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _isSaving
                          ? null
                          : () {
                        setState(() {
                          _mainPictogram = null;
                          _mainCustomImageBytes = null;
                          _thumbnailChanged = true;
                        });
                      },
                      icon: const Icon(Icons.delete_outline,
                          size: 18, color: Colors.black54),
                      label: const Text(
                        'Quitar imagen',
                        style: TextStyle(
                            fontSize: 12, color: Colors.black54),
                      ),
                    ),
                  ),
                const SizedBox(height: 18),

                // Pasos a seguir
                _buildStepSection(
                  title: 'Pasos a seguir',
                  items: _steps,
                  onAdd: () {
                    setState(() {
                      _steps.add(
                        TaskStepItem(
                            textController: TextEditingController()),
                      );
                    });
                  },
                  onRemove: (index) {
                    setState(() {
                      if (_steps.length > 1) {
                        _steps[index].textController.dispose();
                        _steps.removeAt(index);
                      } else {
                        _steps[index].textController.clear();
                      }
                    });
                  },
                ),
                const SizedBox(height: 26),

                // Botones Guardar cambios y Eliminar tarea
                // Botones Guardar cambios y Eliminar tarea
                Column(
                  children: [
                    SizedBox(
                      width: 240,
                      height: 46,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _saveChanges,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey[300],
                          foregroundColor: Colors.black87,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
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
                            : const Text(
                          'Guardar cambios',
                          style: TextStyle(fontSize: 13.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildDeleteButton(),
                  ],
                ),

                const SizedBox(height: 56),
              ],
            ),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: const FloatingBackButton(),
    );
  }

  Widget _buildStepRow({
    required TaskStepItem item,
    required int index,
    required VoidCallback onRemove,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
        decoration: BoxDecoration(
          color: Colors.grey[400],
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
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
                enabled: !_isSaving,
                maxLength: 64,
                decoration: const InputDecoration(
                  hintText: 'Escribir paso (mín. 4 caracteres)...',
                  counterText: '',
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 10),
                ),
                style: const TextStyle(fontSize: 14, color: Colors.black87),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline,
                  color: Colors.black87, size: 20),
              onPressed: _isSaving ? null : onRemove,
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
                onPressed: _isSaving ? null : onAdd,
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
  Widget _buildDeleteButton() {
    return SizedBox(
      width: 240,
      height: 46,
      child: ElevatedButton.icon(
        onPressed: _isSaving ? null : _onDeleteTap,
        icon: Icon(
          _confirmingDelete ? Icons.delete_forever : Icons.delete_outline,
          size: 20,
        ),
        label: Text(
          _confirmingDelete ? 'Pulsa otra vez para borrar' : 'Eliminar tarea',
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: _confirmingDelete ? Colors.red[700] : Colors.red[50],
          foregroundColor: _confirmingDelete ? Colors.white : Colors.red[800],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
            side: BorderSide(
              color: _confirmingDelete
                  ? Colors.red[900]!
                  : Colors.red.withOpacity(0.5),
              width: 1.5,
            ),
          ),
          elevation: 0,
        ),
      ),
    );
  }
}