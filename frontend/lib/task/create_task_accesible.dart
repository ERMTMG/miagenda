import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../api/arasaac_service.dart';
import '../api/student_task_manager.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../components/user_accesibility_info.dart';
import 'select_pictogram.dart';
import 'fav_pictograms.dart';
import 'recent_pictograms.dart';
import 'set_start_date.dart';
import 'set_duration.dart';

class AccessibleTaskStepItem {
  TextEditingController textController;
  ArasaacPictogram? pictogram;
  Uint8List? customImageBytes;

  AccessibleTaskStepItem({
    required this.textController,
    this.pictogram,
    this.customImageBytes,
  });
}

class CreateTaskAccessiblePage extends StatefulWidget {
  final ValueChanged? onTaskSaved;

  const CreateTaskAccessiblePage({
    super.key,
    this.onTaskSaved,
  });

  @override
  State<CreateTaskAccessiblePage> createState() =>
      _CreateTaskAccessiblePageState();
}

class _CreateTaskAccessiblePageState extends State<CreateTaskAccessiblePage> {
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();
  final TextEditingController _nameController = TextEditingController();

  DateTime? _startDateTime;
  TimeOfDay? _durationTime;

  ArasaacPictogram? _mainPictogram;
  Uint8List? _mainCustomImageBytes;

  bool _isSaving = false;

  final List _steps = [
    AccessibleTaskStepItem(textController: TextEditingController()),
  ];

  bool get _isReadyToSave =>
      _nameController.text.trim().isNotEmpty &&
          _startDateTime != null &&
          _durationTime != null;

  @override
  void initState() {
    super.initState();
    _nameController.addListener(_onFormChanged);
  }

  void _onFormChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _nameController.removeListener(_onFormChanged);
    _nameController.dispose();
    for (final s in _steps) {
      (s as AccessibleTaskStepItem).textController.dispose();
    }
    super.dispose();
  }

  void _aplicarPictograma(
      dynamic resultado, {
        AccessibleTaskStepItem? targetStep,
      }) {
    if (resultado == null || !mounted) return;
    HapticFeedback.lightImpact();

    setState(() {
      if (targetStep != null) {
        if (resultado is ArasaacPictogram) {
          targetStep.pictogram = resultado;
          targetStep.customImageBytes = null;
        } else if (resultado is Uint8List) {
          targetStep.customImageBytes = resultado;
          targetStep.pictogram = null;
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
        AccessibleTaskStepItem? targetStep,
      }) async {
    if (_isSaving) return;
    HapticFeedback.selectionClick();
    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => destino),
    );
    _aplicarPictograma(resultado, targetStep: targetStep);
  }

  Future<void> _selectStartDateTime() async {
    if (_isSaving) return;
    HapticFeedback.selectionClick();
    final dynamic result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SetStartDatePage(
          initialDateTime: _startDateTime ?? DateTime.now(),
        ),
      ),
    );

    if (result is DateTime && mounted) {
      HapticFeedback.lightImpact();
      setState(() {
        _startDateTime = result;
      });
    }
  }

  Future<void> _selectDuration() async {
    if (_isSaving) return;
    HapticFeedback.selectionClick();
    final Duration initialDuration = _durationTime != null
        ? Duration(hours: _durationTime!.hour, minutes: _durationTime!.minute)
        : const Duration(hours: 1, minutes: 0);

    final dynamic result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SetDurationPage(
          initialDuration: initialDuration,
        ),
      ),
    );

    if (result is Duration && mounted) {
      HapticFeedback.lightImpact();
      setState(() {
        _durationTime = TimeOfDay(
          hour: result.inHours.clamp(0, 23),
          minute: (result.inMinutes % 60).clamp(0, 59),
        );
      });
    }
  }

  String _formatDateTime(DateTime dt) {
    final String day = dt.day.toString().padLeft(2, '0');
    final String month = dt.month.toString().padLeft(2, '0');
    final String hour = dt.hour.toString().padLeft(2, '0');
    final String minute = dt.minute.toString().padLeft(2, '0');
    return '$day/$month/${dt.year}  $hour:$minute';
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

  String _minutesToSqlTime(int totalMinutes) {
    final int hh = totalMinutes ~/ 60;
    final int mm = totalMinutes % 60;
    return '${hh.toString().padLeft(2, '0')}:${mm.toString().padLeft(2, '0')}:00';
  }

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

  void _addStep() {
    if (_isSaving) return;
    HapticFeedback.lightImpact();
    setState(() {
      _steps.add(
        AccessibleTaskStepItem(textController: TextEditingController()),
      );
    });
  }

  void _removeStep(int index) {
    if (_isSaving || _steps.length <= 1) return;
    HapticFeedback.lightImpact();
    setState(() {
      (_steps[index] as AccessibleTaskStepItem).textController.dispose();
      _steps.removeAt(index);
    });
  }

  Future<void> _saveAccessibleTask() async {
    if (_isSaving) return;
    HapticFeedback.mediumImpact();

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final String taskName = _nameController.text.trim();

    if (taskName.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Escribe el nombre de la tarea antes de guardar'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_startDateTime == null) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Selecciona la fecha y hora de inicio'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final int totalMinutes = _durationTime != null
        ? (_durationTime!.hour * 60 + _durationTime!.minute)
        : 0;

    if (totalMinutes <= 0) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Selecciona una duración mayor a 0 minutos'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final List validSteps = _steps
        .map((s) => (s as AccessibleTaskStepItem).textController.text.trim())
        .where((text) => text.isNotEmpty)
        .toList();

    for (final stepText in validSteps) {
      final String text = stepText.toString();
      if (text.length < 4 || text.length > 64) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('El paso "$text" debe tener entre 4 y 64 caracteres'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    final Set uniqueNames =
    validSteps.map((s) => s.toString().toLowerCase()).toSet();
    if (uniqueNames.length != validSteps.length) {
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
            'La duración debe ser de al menos ${validSteps.length} minutos para ${validSteps.length} pasos',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final String? thumbnailBase64 =
      await _encodeMediaToBase64(_mainCustomImageBytes, _mainPictogram);

      final Map<String, dynamic> payload = {
        'name': taskName,
        'thumbnail': thumbnailBase64,
        'beginTime': _startDateTime!.toUtc().toIso8601String(),
        'duration': _formatDurationSql(_durationTime!),
      };

      final manager = StudentTaskManager();
      final int? createdTaskId = await manager.createTask(payload);

      if (!mounted) return;

      if (createdTaskId == null) {
        setState(() => _isSaving = false);
        messenger.showSnackBar(
          SnackBar(
            content: Text(manager.lastError ?? 'Error al crear la tarea'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      int failedSteps = 0;
      for (int i = 0; i < validSteps.length; i++) {
        final int startMin = (totalMinutes * i) ~/ validSteps.length;
        final int endMin = (totalMinutes * (i + 1)) ~/ validSteps.length;

        final bool ok = await manager.addTaskStep(
          createdTaskId,
          step: validSteps[i].toString(),
          beginTime: _minutesToSqlTime(startMin),
          endTime: _minutesToSqlTime(endMin),
        );

        if (!ok) failedSteps++;
      }

      if (!mounted) return;
      setState(() => _isSaving = false);

      if (failedSteps == 0) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Tarea "$taskName" guardada correctamente'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Tarea creada, pero $failedSteps paso(s) no se pudieron guardar',
            ),
            backgroundColor: Colors.orange,
          ),
        );
      }

      if (widget.onTaskSaved != null) {
        widget.onTaskSaved!(createdTaskId);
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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _accessibilityInfo,
      builder: (context, _) {
        final Color bgColor = _accessibilityInfo.backgroundColor;
        final Color textCol = _accessibilityInfo.textColor;
        final Color softPill = _accessibilityInfo.softPillColor;
        final Color activeAccent = _accessibilityInfo.isDarkMode
            ? const Color(0xFFB39DDB)
            : const Color(0xFF7B5EA7);
        final Color boxColor = _accessibilityInfo.isDarkMode
            ? _accessibilityInfo.cardColor
            : const Color(0xFFDADADA);
        final Color innerBoxColor = _accessibilityInfo.isDarkMode
            ? const Color(0xFF38333B)
            : const Color(0xFFECECEC);
        final double btnScale = _accessibilityInfo.buttonScale.clamp(0.85, 1.25);

        final bool hasStartDate = _startDateTime != null;
        final bool hasDuration = _durationTime != null;

        return Scaffold(
          backgroundColor: bgColor,
          appBar: const SeluvisAppBar(
            title: 'Crear nueva tarea',
          ),
          body: SafeArea(
            child: Column(
              children: [
                // ZONA DESPLAZABLE
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 18, 24, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. NOMBRE DE LA TAREA
                        Padding(
                          padding: const EdgeInsets.only(left: 6.0, bottom: 8.0),
                          child: Text(
                            'Nombre',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w400,
                              color: textCol,
                            ),
                          ),
                        ),
                        Container(
                          height: 54 * btnScale.clamp(0.9, 1.15),
                          decoration: BoxDecoration(
                            color: boxColor,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          alignment: Alignment.center,
                          child: TextField(
                            controller: _nameController,
                            enabled: !_isSaving,
                            maxLength: 255,
                            style: TextStyle(
                              fontSize: 18,
                              color: textCol,
                            ),
                            decoration: const InputDecoration(
                              counterText: '',
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 14,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // 2. FECHA Y HORA DE INICIO
                        Padding(
                          padding: const EdgeInsets.only(left: 6.0, bottom: 8.0),
                          child: Text(
                            'Fecha y hora de inicio',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w400,
                              color: textCol,
                            ),
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: _isSaving ? null : _selectStartDateTime,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            constraints: BoxConstraints(
                              minHeight: 58 * btnScale.clamp(0.9, 1.15),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: hasStartDate
                                  ? activeAccent.withOpacity(0.18)
                                  : boxColor,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: hasStartDate
                                    ? activeAccent
                                    : Colors.transparent,
                                width: 2.2,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.calendar_month_rounded,
                                  size: 30,
                                  color: hasStartDate ? activeAccent : textCol,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(
                                    hasStartDate
                                        ? _formatDateTime(_startDateTime!)
                                        : 'Pulsar para elegir fecha y hora',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: hasStartDate
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                      color: textCol,
                                    ),
                                  ),
                                ),
                                Icon(
                                  hasStartDate
                                      ? Icons.check_circle_rounded
                                      : Icons.arrow_forward_ios_rounded,
                                  size: 22,
                                  color: hasStartDate ? activeAccent : textCol,
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 22),

                        // 3. DURACIÓN
                        Padding(
                          padding: const EdgeInsets.only(left: 6.0, bottom: 8.0),
                          child: Text(
                            'Duración',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w400,
                              color: textCol,
                            ),
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: _isSaving ? null : _selectDuration,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            constraints: BoxConstraints(
                              minHeight: 58 * btnScale.clamp(0.9, 1.15),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: hasDuration
                                  ? activeAccent.withOpacity(0.18)
                                  : boxColor,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: hasDuration
                                    ? activeAccent
                                    : Colors.transparent,
                                width: 2.2,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.timer_outlined,
                                  size: 30,
                                  color: hasDuration ? activeAccent : textCol,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(
                                    hasDuration
                                        ? _formatDurationLabel(_durationTime!)
                                        : 'Pulsar para elegir duración',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: hasDuration
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                      color: textCol,
                                    ),
                                  ),
                                ),
                                Icon(
                                  hasDuration
                                      ? Icons.check_circle_rounded
                                      : Icons.arrow_forward_ios_rounded,
                                  size: 22,
                                  color: hasDuration ? activeAccent : textCol,
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 26),

                        // 4. AÑADIR PICTOGRAMA PRINCIPAL
                        Padding(
                          padding:
                          const EdgeInsets.only(left: 6.0, bottom: 12.0),
                          child: Text(
                            'Añadir pictograma',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w400,
                              color: textCol,
                            ),
                          ),
                        ),
                        _buildAccessiblePictogramPicker(
                          pictogram: _mainPictogram,
                          customImageBytes: _mainCustomImageBytes,
                          boxColor: boxColor,
                          textCol: textCol,
                          btnScale: btnScale,
                          size: 132,
                          onSelectTap: () =>
                              _navegarAPictogramas(const SelectPictogramPage()),
                          onFavTap: () =>
                              _navegarAPictogramas(const FavPictogramsPage()),
                          onRecentTap: () => _navegarAPictogramas(
                              const RecentPictogramsPage()),
                          onClearTap: (!_isSaving &&
                              (_mainPictogram != null ||
                                  _mainCustomImageBytes != null))
                              ? () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _mainPictogram = null;
                              _mainCustomImageBytes = null;
                            });
                          }
                              : null,
                        ),

                        const SizedBox(height: 28),

                        // 5. BLOQUE DE PASOS A SEGUIR
                        Padding(
                          padding:
                          const EdgeInsets.only(left: 6.0, bottom: 10.0),
                          child: Text(
                            'Pasos a seguir',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w400,
                              color: textCol,
                            ),
                          ),
                        ),

                        ...List.generate(_steps.length, (index) {
                          final stepItem =
                          _steps[index] as AccessibleTaskStepItem;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 14.0),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: boxColor,
                                borderRadius: BorderRadius.circular(22),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          color: softPill,
                                          shape: BoxShape.circle,
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          '${index + 1}',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                            color: _accessibilityInfo.isDarkMode
                                                ? Colors.black87
                                                : Colors.white,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: innerBoxColor,
                                            borderRadius:
                                            BorderRadius.circular(14),
                                          ),
                                          child: TextField(
                                            controller: stepItem.textController,
                                            enabled: !_isSaving,
                                            maxLength: 64,
                                            style: TextStyle(
                                              fontSize: 16,
                                              color: textCol,
                                            ),
                                            decoration: InputDecoration(
                                              hintText:
                                              'Escribe el paso (mín. 4 letras)...',
                                              hintStyle: TextStyle(
                                                fontSize: 14,
                                                color:
                                                textCol.withOpacity(0.65),
                                              ),
                                              counterText: '',
                                              border: InputBorder.none,
                                              contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 10,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (_steps.length > 1) ...[
                                        const SizedBox(width: 6),
                                        IconButton(
                                          tooltip: 'Quitar paso',
                                          onPressed: _isSaving
                                              ? null
                                              : () => _removeStep(index),
                                          icon: Icon(
                                            Icons.delete_outline_rounded,
                                            size: 26,
                                            color: textCol,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),

                                  const SizedBox(height: 12),

                                  _buildAccessiblePictogramPicker(
                                    pictogram: stepItem.pictogram,
                                    customImageBytes:
                                    stepItem.customImageBytes,
                                    boxColor: innerBoxColor,
                                    textCol: textCol,
                                    btnScale: btnScale,
                                    size: 94,
                                    onSelectTap: () => _navegarAPictogramas(
                                      const SelectPictogramPage(),
                                      targetStep: stepItem,
                                    ),
                                    onFavTap: () => _navegarAPictogramas(
                                      const FavPictogramsPage(),
                                      targetStep: stepItem,
                                    ),
                                    onRecentTap: () => _navegarAPictogramas(
                                      const RecentPictogramsPage(),
                                      targetStep: stepItem,
                                    ),
                                    onClearTap: (!_isSaving &&
                                        (stepItem.pictogram != null ||
                                            stepItem.customImageBytes !=
                                                null))
                                        ? () {
                                      HapticFeedback.selectionClick();
                                      setState(() {
                                        stepItem.pictogram = null;
                                        stepItem.customImageBytes = null;
                                      });
                                    }
                                        : null,
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),

                        // Botón grande "Añadir otro paso"
                        InkWell(
                          borderRadius: BorderRadius.circular(22),
                          onTap: _isSaving ? null : _addStep,
                          child: Container(
                            constraints:
                            BoxConstraints(minHeight: 50 * btnScale),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: softPill,
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_circle_outline_rounded,
                                  size: 26,
                                  color: _accessibilityInfo.isDarkMode
                                      ? Colors.black87
                                      : Colors.white,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'Añadir otro paso',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w500,
                                    color: _accessibilityInfo.isDarkMode
                                        ? Colors.black87
                                        : Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),

                // 6. BARRA INFERIOR FIJA: Volver a la izquierda + Guardar (tick) a la derecha
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 6, 24, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const StandardBackButton(),
                      InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _isSaving ? null : _saveAccessibleTask,
                        child: Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _isReadyToSave
                                ? const Color(0xFF4CAF50)
                                : bgColor,
                            border: Border.all(
                              color: _isReadyToSave
                                  ? const Color(0xFF2E7D32)
                                  : textCol,
                              width: 3.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: _isSaving
                              ? const SizedBox(
                            width: 26,
                            height: 26,
                            child: CircularProgressIndicator(
                              strokeWidth: 3.0,
                              color: Colors.white,
                            ),
                          )
                              : Icon(
                            Icons.check_rounded,
                            size: 36,
                            color:
                            _isReadyToSave ? Colors.white : textCol,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 7. PIE DE PÁGINA COPYRIGHT
          bottomNavigationBar: Container(
            color: _accessibilityInfo.cardColor,
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              children: [
                Icon(Icons.copyright, size: 14, color: textCol),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Copyright Seluvis, 2026',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: textCol, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAccessiblePictogramPicker({
    required ArasaacPictogram? pictogram,
    required Uint8List? customImageBytes,
    required Color boxColor,
    required Color textCol,
    required double btnScale,
    required double size,
    required VoidCallback onSelectTap,
    required VoidCallback onFavTap,
    required VoidCallback onRecentTap,
    VoidCallback? onClearTap,
  }) {
    final double boxDim = size * btnScale.clamp(0.9, 1.12);
    final double sideBtnDim = (size * 0.44) * btnScale.clamp(0.9, 1.12);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: onSelectTap,
              child: Container(
                width: boxDim,
                height: boxDim,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: boxColor,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: customImageBytes != null
                    ? ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(
                    customImageBytes,
                    fit: BoxFit.contain,
                  ),
                )
                    : pictogram != null
                    ? ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    pictogram.imageUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) =>
                        _buildAddImagePlaceholder(boxDim * 0.65),
                  ),
                )
                    : _buildAddImagePlaceholder(boxDim * 0.65),
              ),
            ),
            if (onClearTap != null)
              Positioned(
                top: -6,
                right: -6,
                child: InkWell(
                  onTap: onClearTap,
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: const BoxDecoration(
                      color: Colors.redAccent,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),

        const SizedBox(width: 18),

        Column(
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onFavTap,
              child: Container(
                width: sideBtnDim,
                height: sideBtnDim,
                decoration: BoxDecoration(
                  color: boxColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.star_border_rounded,
                  size: sideBtnDim * 0.72,
                  color: textCol,
                ),
              ),
            ),
            SizedBox(height: sideBtnDim * 0.24),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onRecentTap,
              child: Container(
                width: sideBtnDim,
                height: sideBtnDim,
                decoration: BoxDecoration(
                  color: boxColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.history_rounded,
                  size: sideBtnDim * 0.66,
                  color: textCol,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAddImagePlaceholder(double iconSize) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: iconSize,
          height: iconSize * 0.9,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF29B6F6),
                Color(0xFF0288D1),
              ],
            ),
          ),
          child: Icon(
            Icons.landscape_rounded,
            size: iconSize * 0.68,
            color: const Color(0xFF01579B),
          ),
        ),
        Positioned(
          right: 2,
          bottom: 2,
          child: Container(
            width: iconSize * 0.42,
            height: iconSize * 0.42,
            decoration: const BoxDecoration(
              color: Color(0xFF2E7D32),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.add_rounded,
              size: iconSize * 0.32,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}