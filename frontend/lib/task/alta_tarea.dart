import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../api/arasaac_service.dart';
import '../api/professional_manager.dart';
import '../api/student_task_manager.dart';
import 'select_pictogram.dart';
import 'fav_pictograms.dart';
import 'recent_pictograms.dart';
import '../components/app_colors.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../components/pictogram_selector_block.dart';

class TaskStepItem {
  TextEditingController textController;
  TextEditingController linkController;
  ArasaacPictogram? pictogram;
  Uint8List? customImageBytes;

  TaskStepItem({
    required this.textController,
    TextEditingController? linkController,
    this.pictogram,
    this.customImageBytes,
  }) : linkController = linkController ?? TextEditingController();

  void dispose() {
    textController.dispose();
    linkController.dispose();
  }
}

class AlternativePlanItem {
  TextEditingController titleController;
  ArasaacPictogram? pictogram;
  Uint8List? customImageBytes;
  List steps;

  AlternativePlanItem({
    required this.titleController,
    this.pictogram,
    this.customImageBytes,
    List? steps,
  }) : steps = steps ?? [TaskStepItem(textController: TextEditingController())];

  void dispose() {
    titleController.dispose();
    for (var s in steps) {
      (s as TaskStepItem).dispose();
    }
  }
}

class AddTaskPage extends StatefulWidget {
  final String userRole;
  final int? targetStudentId;
  final String? targetStudentName;
  final int? targetClassId;
  final String? targetClassName;
  final bool isVirtualTask;

  const AddTaskPage({
    super.key,
    this.userRole = 'student',
    this.targetStudentId,
    this.targetStudentName,
    this.targetClassId,
    this.targetClassName,
    this.isVirtualTask = false,
  });

  @override
  State<AddTaskPage> createState() => _AddTaskPageState();
}

class _AddTaskPageState extends State<AddTaskPage> {
  final _formKey = GlobalKey<FormState>();

  bool get _isStudent => widget.userRole == 'student';
  bool get _isVirtualStudentTask =>
      !_isStudent && widget.targetStudentId != null;

  bool get _isVirtualClassTask =>
      !_isStudent &&
          widget.targetStudentId == null &&
          (widget.isVirtualTask || widget.targetClassId != null);

  bool get _isAnyVirtualTask => _isVirtualStudentTask || _isVirtualClassTask;
  bool _isSaving = false;

  final TextEditingController _nameController = TextEditingController();

  DateTime? _startDateTime;
  TimeOfDay? _durationTime;

  // Días de la semana seleccionados para tarea recurrente (0 = Lunes .. 6 = Domingo)
  static const List<String> _weekDayLabels = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
  final Set<int> _selectedRecurringDays = {};

  ArasaacPictogram? _mainPictogram;
  Uint8List? _mainCustomImageBytes;

  final List _steps = [
    TaskStepItem(textController: TextEditingController()),
  ];

  final List _alternativePlans = [
    AlternativePlanItem(titleController: TextEditingController()),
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
    for (var step in _steps) {
      (step as TaskStepItem).dispose();
    }
    for (var plan in _alternativePlans) {
      (plan as AlternativePlanItem).dispose();
    }
    super.dispose();
  }

  static final RegExp _youtubeUrlRegex = RegExp(
    r'''^(?:https?:\/\/)?(?:(?:www\.|m\.)?youtube\.com|youtu\.be|(?:www\.)?youtube-nocookie\.com)(?=[\/?#]|$)[^\s<>"']*$''',
    caseSensitive: false,
  );

  String? _normalizeVideoLink(String rawLink) {
    final String trimmed = rawLink.trim();
    if (trimmed.isEmpty) return null;
    final RegExp prefixRegex = RegExp(
      r'^(https?:\/\/)?([^\/?#]+)',
      caseSensitive: false,
    );
    return trimmed.replaceFirstMapped(
      prefixRegex,
          (m) =>
      '${(m.group(1) ?? '').toLowerCase()}${(m.group(2) ?? '').toLowerCase()}',
    );
  }

  bool _isValidStepLink(String rawLink) {
    final String? normalized = _normalizeVideoLink(rawLink);
    if (normalized == null) return true;
    if (_isAnyVirtualTask) {
      return _youtubeUrlRegex.hasMatch(normalized);
    }
    final Uri? uri = Uri.tryParse(normalized);
    if (uri == null) return false;
    final String scheme = uri.scheme.toLowerCase();
    return (scheme == 'http' || scheme == 'https') && uri.host.isNotEmpty;
  }

  String? _validateStepItemsLinks(
      List<TaskStepItem> stepItems, {
        String? planTitle,
      }) {
    final String prefix = planTitle != null ? 'En "$planTitle", ' : '';
    for (int i = 0; i < stepItems.length; i++) {
      final String stepText = stepItems[i].textController.text.trim();
      final String link = stepItems[i].linkController.text.trim();
      if (link.isEmpty) continue;

      if (stepText.isEmpty) {
        return '${prefix}añade un nombre al paso ${i + 1} antes de guardar su vídeo';
      }
      if (!_isValidStepLink(link)) {
        return _isAnyVirtualTask
            ? '${prefix}el vídeo del paso ${i + 1} debe ser un enlace válido de YouTube'
            : '${prefix}el enlace del paso ${i + 1} no es válido (usa http:// o https://)';
      }
    }
    return null;
  }

  void _aplicarPictogramaSeleccionado(
      dynamic resultado, {
        TaskStepItem? targetStep,
        AlternativePlanItem? targetPlan,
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

  Future<void> _saveVirtualTask() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final int? studentId = widget.targetStudentId;
    final int? classId = widget.targetClassId;

    if (studentId == null && classId == null) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('No se ha indicado el alumno ni la clase destinataria'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_startDateTime == null) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Por favor, selecciona la hora de inicio'),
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
          content: Text('Por favor, selecciona una duración mayor a 0 minutos'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // 1. Validar pasos de la tarea principal
    final List<TaskStepItem> allStepItems =
    _steps.map((s) => s as TaskStepItem).toList();
    final String? mainLinkError = _validateStepItemsLinks(allStepItems);
    if (mainLinkError != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(mainLinkError),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final List<TaskStepItem> nonEmptyStepItems = _steps
        .map((s) => s as TaskStepItem)
        .where((item) => item.textController.text.trim().isNotEmpty)
        .toList();

    final List<String> validSteps = nonEmptyStepItems
        .map((item) => item.textController.text.trim())
        .toList();

    for (final text in validSteps) {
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

    final Set<String> uniqueSteps =
    validSteps.map((s) => s.toLowerCase()).toSet();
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
            'La duración debe ser de al menos ${validSteps.length} minutos para ${validSteps.length} pasos',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // 2. Filtrar y validar planes alternativos no vacíos
    final List<AlternativePlanItem> activePlans = [];
    for (int i = 0; i < _alternativePlans.length; i++) {
      final plan = _alternativePlans[i] as AlternativePlanItem;
      final String planTitle = plan.titleController.text.trim();
      final bool hasPlanMedia =
          plan.pictogram != null || plan.customImageBytes != null;
      final List<TaskStepItem> rawPlanSteps =
      plan.steps.map((s) => s as TaskStepItem).toList();
      final List<TaskStepItem> planSteps = rawPlanSteps
          .where((s) => s.textController.text.trim().isNotEmpty)
          .toList();
      final bool hasAnyPlanLink =
      rawPlanSteps.any((s) => s.linkController.text.trim().isNotEmpty);

      // Si el bloque del plan está completamente vacío, se ignora
      if (planTitle.isEmpty &&
          !hasPlanMedia &&
          planSteps.isEmpty &&
          !hasAnyPlanLink) {
        continue;
      }

      if (planTitle.isEmpty) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Por favor, introduce un nombre para el Plan ${i + 1}'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final String? planLinkError = _validateStepItemsLinks(
        rawPlanSteps,
        planTitle: planTitle,
      );
      if (planLinkError != null) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(planLinkError),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final List<String> validPlanStepNames =
      planSteps.map((s) => s.textController.text.trim()).toList();

      for (final stepText in validPlanStepNames) {
        if (stepText.length < 4 || stepText.length > 64) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                'En "$planTitle", el paso "$stepText" debe tener entre 4 y 64 caracteres',
              ),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
      }

      final Set<String> uniquePlanSteps =
      validPlanStepNames.map((s) => s.toLowerCase()).toSet();
      if (uniquePlanSteps.length != validPlanStepNames.length) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'En "$planTitle", no puede haber dos pasos con el mismo nombre',
            ),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      if (validPlanStepNames.isNotEmpty &&
          totalMinutes < validPlanStepNames.length) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'La duración debe ser de al menos ${validPlanStepNames.length} minutos para los pasos de "$planTitle"',
            ),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      activePlans.add(plan);
    }

    setState(() => _isSaving = true);

    try {
      final String? thumbnailBase64 =
      await _encodeMediaToBase64(_mainCustomImageBytes, _mainPictogram);

      final String resolvedWeekdays = _selectedRecurringDays.isEmpty
          ? 'L,M,X,J,V'
          : ((_selectedRecurringDays.toList()..sort())
          .map((idx) => _weekDayLabels[idx])
          .join(','));

      final String durationSql = _formatDurationSql(_durationTime!);

      final manager = ProfessionalManager();
      final int? createdId = studentId != null
          ? await manager.createStudentVirtualTask(
        studentId: studentId,
        title: _nameController.text.trim(),
        thumbnailBase64: thumbnailBase64,
        beginTime: _startDateTime!,
        durationSql: durationSql,
        weekdays: resolvedWeekdays,
      )
          : await manager.createClassVirtualTask(
        classId: classId!,
        title: _nameController.text.trim(),
        thumbnailBase64: thumbnailBase64,
        beginTime: _startDateTime!,
        durationSql: durationSql,
        weekdays: resolvedWeekdays,
      );

      if (!mounted) return;

      if (createdId == null) {
        setState(() => _isSaving = false);
        messenger.showSnackBar(
          SnackBar(
            content:
            Text(manager.lastError ?? 'Error al crear la tarea virtual'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // 3. Añadir pasos de la tarea principal
      int failedSteps = 0;
      for (int i = 0; i < validSteps.length; i++) {
        final TaskStepItem stepItem = nonEmptyStepItems[i];
        final String picId = (stepItem.pictogram?.id.toString() ??
            _mainPictogram?.id.toString() ??
            '1')
            .trim();
        final int startMin = (totalMinutes * i) ~/ validSteps.length;
        final int endMin = (totalMinutes * (i + 1)) ~/ validSteps.length;
        final String? videoLink =
        _normalizeVideoLink(stepItem.linkController.text);

        final bool ok = await manager.addVirtualTaskStep(
          virtualTaskId: createdId,
          stepName: validSteps[i],
          pictogramId: picId.isEmpty ? '1' : picId,
          beginTime: _minutesToSqlTime(startMin),
          endTime: _minutesToSqlTime(endMin),
          videoLink: videoLink,
        );

        if (!ok) failedSteps++;
      }

      // 4. Crear cada plan alternativo, añadir sus pasos y vincularlo
      int failedPlans = 0;
      int previousTaskId = createdId;

      for (final plan in activePlans) {
        final String planTitle = plan.titleController.text.trim();
        final String? planThumbBase64 =
        await _encodeMediaToBase64(plan.customImageBytes, plan.pictogram);

        final int? altTaskId = studentId != null
            ? await manager.createStudentVirtualTask(
          studentId: studentId,
          title: planTitle,
          thumbnailBase64: planThumbBase64,
          beginTime: _startDateTime!,
          durationSql: durationSql,
          weekdays: resolvedWeekdays,
        )
            : await manager.createClassVirtualTask(
          classId: classId!,
          title: planTitle,
          thumbnailBase64: planThumbBase64,
          beginTime: _startDateTime!,
          durationSql: durationSql,
          weekdays: resolvedWeekdays,
        );

        if (altTaskId == null) {
          failedPlans++;
          continue;
        }

        final List<TaskStepItem> planStepItems = plan.steps
            .map((s) => s as TaskStepItem)
            .where((s) => s.textController.text.trim().isNotEmpty)
            .toList();

        for (int sIdx = 0; sIdx < planStepItems.length; sIdx++) {
          final TaskStepItem stepItem = planStepItems[sIdx];
          final String stepText = stepItem.textController.text.trim();
          final String picId = (stepItem.pictogram?.id.toString() ??
              plan.pictogram?.id.toString() ??
              _mainPictogram?.id.toString() ??
              '1')
              .trim();
          final int startMin = (totalMinutes * sIdx) ~/ planStepItems.length;
          final int endMin =
              (totalMinutes * (sIdx + 1)) ~/ planStepItems.length;
          final String? videoLink =
          _normalizeVideoLink(stepItem.linkController.text);

          final bool stepOk = await manager.addVirtualTaskStep(
            virtualTaskId: altTaskId,
            stepName: stepText,
            pictogramId: picId.isEmpty ? '1' : picId,
            beginTime: _minutesToSqlTime(startMin),
            endTime: _minutesToSqlTime(endMin),
            videoLink: videoLink,
          );

          if (!stepOk) failedSteps++;
        }

        final bool linked = await manager.setVirtualTaskAlternative(
          virtualTaskId: previousTaskId,
          alternativeTaskId: altTaskId,
        );

        if (linked) {
          previousTaskId = altTaskId;
        } else {
          failedPlans++;
        }
      }

      if (!mounted) return;
      setState(() => _isSaving = false);

      if (failedSteps == 0 && failedPlans == 0) {
        final String plansSummary = activePlans.isNotEmpty
            ? ' con ${activePlans.length} plan(es) alternativo(s)'
            : '';
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Tarea virtual "${_nameController.text.trim()}" guardada$plansSummary',
            ),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Tarea creada (ID: $createdId), pero hubo errores en $failedPlans plan(es) y $failedSteps paso(s)',
            ),
            backgroundColor: Colors.orange,
          ),
        );
      }

      navigator.pop(createdId);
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

  Future<void> _navegarAPictogramas(
      Widget destino, {
        TaskStepItem? targetStep,
        AlternativePlanItem? targetPlan,
      }) async {
    HapticFeedback.selectionClick();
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

  Future<void> _selectStartTime(BuildContext context) async {
    HapticFeedback.selectionClick();
    final DateTime baseDate = _startDateTime ?? DateTime.now();
    final TimeOfDay initialTime = _startDateTime != null
        ? TimeOfDay(hour: _startDateTime!.hour, minute: _startDateTime!.minute)
        : TimeOfDay.now();

    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );

    if (pickedTime != null && mounted) {
      HapticFeedback.lightImpact();
      setState(() {
        _startDateTime = DateTime(
          baseDate.year,
          baseDate.month,
          baseDate.day,
          pickedTime.hour,
          pickedTime.minute,
        );
      });
    }
  }

  Future<void> _selectDuration(BuildContext context) async {
    HapticFeedback.selectionClick();
    final TimeOfDay initialDuration =
        _durationTime ?? const TimeOfDay(hour: 0, minute: 30);

    final TimeOfDay? pickedDuration = await showTimePicker(
      context: context,
      initialTime: initialDuration,
      helpText: 'Seleccionar duración (horas : minutos)',
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        );
      },
    );

    if (pickedDuration != null && mounted) {
      HapticFeedback.lightImpact();
      setState(() {
        _durationTime = pickedDuration;
      });
    }
  }

  String _formatStartTime(DateTime dt) {
    final String hour = dt.hour.toString().padLeft(2, '0');
    final String minute = dt.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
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

  Future<void> _saveTask() async {
    HapticFeedback.mediumImpact();
    if (_isSaving || !_formKey.currentState!.validate()) return;

    if (_isAnyVirtualTask) {
      await _saveVirtualTask();
    } else if (_isStudent) {
      await _saveStudentTask();
    } else {
      _saveOtherRoleTask();
    }
  }

  Future<void> _saveStudentTask() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    if (_startDateTime == null) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Por favor, selecciona la hora de inicio'),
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
          content: Text('Por favor, selecciona una duración mayor a 0 minutos'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final List<TaskStepItem> allStepItems =
    _steps.map((s) => s as TaskStepItem).toList();
    final String? linkError = _validateStepItemsLinks(allStepItems);
    if (linkError != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(linkError),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final List validSteps = _steps
        .map((s) => (s as TaskStepItem).textController.text.trim())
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

    final Set uniqueSteps =
    validSteps.map((s) => s.toString().toLowerCase()).toSet();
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
        'name': _nameController.text.trim(),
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
            content: Text('Tarea "${payload['name']}" guardada correctamente'),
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

  void _saveOtherRoleTask() {
    final List<TaskStepItem> allStepItems =
    _steps.map((s) => s as TaskStepItem).toList();
    final String? mainLinkError = _validateStepItemsLinks(allStepItems);
    if (mainLinkError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(mainLinkError),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    for (int i = 0; i < _alternativePlans.length; i++) {
      final plan = _alternativePlans[i] as AlternativePlanItem;
      final List<TaskStepItem> planSteps =
      plan.steps.map((s) => s as TaskStepItem).toList();
      final String? planLinkError = _validateStepItemsLinks(
        planSteps,
        planTitle: plan.titleController.text.trim().isNotEmpty
            ? plan.titleController.text.trim()
            : 'Plan ${i + 1}',
      );
      if (planLinkError != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(planLinkError),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    final String? formattedDuration =
    _durationTime != null ? _formatDurationSql(_durationTime!) : null;

    final newTask = {
      'name': _nameController.text.trim(),
      'startDateTime': _startDateTime?.toIso8601String(),
      'duration': formattedDuration,
      'mainPictogramId': _mainPictogram?.id,
      'steps': _steps.map((s) {
        final item = s as TaskStepItem;
        final String link = item.linkController.text.trim();
        return {
          'text': item.textController.text.trim(),
          'link': link.isEmpty ? null : link,
          'pictogramId': item.pictogram?.id,
        };
      }).toList(),
      'alternativePlans': _alternativePlans.map((p) {
        final plan = p as AlternativePlanItem;
        return {
          'title': plan.titleController.text.trim(),
          'pictogramId': plan.pictogram?.id,
          'steps': plan.steps.map((s) {
            final item = s as TaskStepItem;
            final String link = item.linkController.text.trim();
            return {
              'text': item.textController.text.trim(),
              'link': link.isEmpty ? null : link,
              'pictogramId': item.pictogram?.id,
            };
          }).toList(),
        };
      }).toList(),
    };

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Tarea "${newTask['name']}" guardada correctamente'),
        backgroundColor: Colors.green,
      ),
    );

    Navigator.pop(context, newTask);
  }

  Widget _buildRecurringDaysBar() {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(_weekDayLabels.length, (index) {
              final bool isSelected = _selectedRecurringDays.contains(index);
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2.0),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _isSaving
                      ? null
                      : () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      if (isSelected) {
                        _selectedRecurringDays.remove(index);
                      } else {
                        _selectedRecurringDays.add(index);
                      }
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected
                          ? AppColors.primaryLilac
                          : const Color(0xFFD4C5CE),
                      border: isSelected
                          ? Border.all(
                        color: AppColors.primaryLilac,
                        width: 1.5,
                      )
                          : null,
                    ),
                    child: Text(
                      _weekDayLabels[index],
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.w500,
                        color: isSelected ? Colors.white : Colors.black87,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Text(
            'días de tarea recurrente',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: Colors.black87,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool hasStartTime = _startDateTime != null;
    final bool hasDuration = _durationTime != null;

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
                if (_isAnyVirtualTask) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLilac.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      widget.targetClassName != null && widget.targetClassName!.trim().isNotEmpty
                          ? 'Tarea virtual · Clase ${widget.targetClassName!.trim()}'
                          : (widget.targetStudentName != null &&
                          widget.targetStudentName!.trim().isNotEmpty
                          ? 'Tarea virtual · ${widget.targetStudentName!.trim()}'
                          : 'Tarea virtual'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),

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
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide(
                        color: AppColors.primaryLilac,
                        width: 2.0,
                      ),
                    ),
                  ),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Por favor, introduce el nombre'
                      : null,
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(30),
                        splashColor: AppColors.primaryLilac.withOpacity(0.25),
                        highlightColor: AppColors.primaryLilac.withOpacity(0.15),
                        onTap:
                        _isSaving ? null : () => _selectStartTime(context),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 11),
                          decoration: BoxDecoration(
                            color: hasStartTime
                                ? AppColors.primaryLilac.withOpacity(0.16)
                                : Colors.grey[300],
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: hasStartTime
                                  ? AppColors.primaryLilac
                                  : Colors.black26,
                              width: hasStartTime ? 2.0 : 1.0,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.08),
                                blurRadius: 3,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  hasStartTime
                                      ? _formatStartTime(_startDateTime!)
                                      : 'Hora de inicio',
                                  style: TextStyle(
                                    color: hasStartTime
                                        ? Colors.black
                                        : Colors.black54,
                                    fontWeight: hasStartTime
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    fontSize: 13,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                hasStartTime
                                    ? Icons.check_circle
                                    : Icons.access_time,
                                size: 20,
                                color: hasStartTime
                                    ? AppColors.primaryLilac
                                    : Colors.black87,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(30),
                        splashColor: AppColors.primaryLilac.withOpacity(0.25),
                        highlightColor: AppColors.primaryLilac.withOpacity(0.15),
                        onTap:
                        _isSaving ? null : () => _selectDuration(context),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 11),
                          decoration: BoxDecoration(
                            color: hasDuration
                                ? AppColors.primaryLilac.withOpacity(0.16)
                                : Colors.grey[300],
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: hasDuration
                                  ? AppColors.primaryLilac
                                  : Colors.black26,
                              width: hasDuration ? 2.0 : 1.0,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.08),
                                blurRadius: 3,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  hasDuration
                                      ? _formatDurationLabel(_durationTime!)
                                      : 'Duración',
                                  style: TextStyle(
                                    color: hasDuration
                                        ? Colors.black
                                        : Colors.black54,
                                    fontWeight: hasDuration
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    fontSize: 13,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                hasDuration
                                    ? Icons.check_circle
                                    : Icons.timer_outlined,
                                size: 20,
                                color: hasDuration
                                    ? AppColors.primaryLilac
                                    : Colors.black87,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                _buildRecurringDaysBar(),
                const SizedBox(height: 18),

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

                _buildStepSection(
                  title: 'Pasos a seguir',
                  items: _steps,
                  showPictogramSelector: !_isStudent,
                  showVideoLink: !_isStudent,
                  onAdd: () {
                    HapticFeedback.lightImpact();
                    setState(() {
                      _steps.add(
                        TaskStepItem(textController: TextEditingController()),
                      );
                    });
                  },
                  onRemove: (index) {
                    if (_steps.length > 1) {
                      HapticFeedback.lightImpact();
                      setState(() {
                        (_steps[index] as TaskStepItem).dispose();
                        _steps.removeAt(index);
                      });
                    }
                  },
                ),

                if (!_isStudent) ...[
                  const SizedBox(height: 20),
                  _buildAlternativePlansSection(),
                ],
                const SizedBox(height: 26),

                Center(
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveTask,
                    icon: _isSaving
                        ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                        : Icon(
                      Icons.check_circle_outline,
                      size: 20,
                      color:
                      _isReadyToSave ? Colors.white : Colors.black54,
                    ),
                    label: Text(
                      _isSaving ? 'Guardando...' : 'Terminado',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: _isReadyToSave ? Colors.white : Colors.black87,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isReadyToSave
                          ? AppColors.primaryLilac
                          : Colors.grey[300],
                      foregroundColor:
                      _isReadyToSave ? Colors.white : Colors.black87,
                      disabledBackgroundColor:
                      AppColors.primaryLilac.withOpacity(0.6),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 34, vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                      elevation: _isReadyToSave ? 3 : 0,
                    ),
                  ),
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
    Color? rowColor,
    bool showPictogramSelector = true,
    bool showVideoLink = true,
  }) {
    final bool hasMedia =
        item.pictogram != null || item.customImageBytes != null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Container(
        padding: EdgeInsets.fromLTRB(14, 6, 8, showPictogramSelector ? 12 : 10),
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
                if (showPictogramSelector && hasMedia)
                  IconButton(
                    tooltip: 'Quitar pictograma',
                    icon: const Icon(Icons.close,
                        color: Colors.black54, size: 18),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        item.pictogram = null;
                        item.customImageBytes = null;
                      });
                    },
                  ),
                IconButton(
                  tooltip: 'Eliminar paso',
                  icon: const Icon(Icons.delete_outline,
                      color: Colors.black87, size: 20),
                  onPressed: _isSaving ? null : onRemove,
                ),
              ],
            ),
            if (showVideoLink)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.85),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.ondemand_video_rounded,
                      size: 18,
                      color: Colors.black54,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: item.linkController,
                        enabled: !_isSaving,
                        keyboardType: TextInputType.url,
                        textCapitalization: TextCapitalization.none,
                        autocorrect: false,
                        enableSuggestions: false,
                        maxLength: 500,
                        decoration: const InputDecoration(
                          hintText:
                          'Vídeo de YouTube (opcional, https://youtu.be/...)',
                          counterText: '',
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(vertical: 8),
                        ),
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: item.linkController,
                      builder: (_, value, __) {
                        if (value.text.isEmpty || _isSaving) {
                          return const SizedBox.shrink();
                        }
                        return IconButton(
                          tooltip: 'Quitar vídeo',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 28,
                            minHeight: 28,
                          ),
                          icon: const Icon(
                            Icons.close,
                            size: 16,
                            color: Colors.black54,
                          ),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            item.linkController.clear();
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            if (showPictogramSelector) ...[
              const SizedBox(height: 8),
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
          ],
        ),
      ),
    );
  }

  Widget _buildStepSection({
    required String title,
    required List items,
    required VoidCallback onAdd,
    required Function(int) onRemove,
    bool showPictogramSelector = true,
    bool showVideoLink = true,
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
                  item: items[index] as TaskStepItem,
                  index: index,
                  showPictogramSelector: showPictogramSelector,
                  showVideoLink: showVideoLink,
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
                      fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryLilac.withOpacity(0.75),
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22)),
                  elevation: 1.5,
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
                final plan =
                _alternativePlans[planIndex] as AlternativePlanItem;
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
                                enabled: !_isSaving,
                                maxLength: 255,
                                decoration: const InputDecoration(
                                  hintText: 'Nombre del plan alternativo...',
                                  counterText: '',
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
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    plan.pictogram = null;
                                    plan.customImageBytes = null;
                                  });
                                },
                              ),
                            if (_alternativePlans.length > 1)
                              IconButton(
                                tooltip: 'Eliminar plan',
                                icon: const Icon(Icons.delete_outline,
                                    color: Colors.black87, size: 20),
                                onPressed: () {
                                  HapticFeedback.lightImpact();
                                  setState(() {
                                    (_alternativePlans[planIndex]
                                    as AlternativePlanItem)
                                        .dispose();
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
                            item: plan.steps[stepIndex] as TaskStepItem,
                            index: stepIndex,
                            rowColor: Colors.grey[200],
                            onRemove: () {
                              if (plan.steps.length > 1) {
                                HapticFeedback.lightImpact();
                                setState(() {
                                  (plan.steps[stepIndex] as TaskStepItem)
                                      .dispose();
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
                              HapticFeedback.lightImpact();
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
                                  horizontal: 10, vertical: 6),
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
                  HapticFeedback.lightImpact();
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
                      fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryLilac.withOpacity(0.75),
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22)),
                  elevation: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}