import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../api/arasaac_service.dart';
import '../api/professional_manager.dart';
import 'select_pictogram.dart';
import 'fav_pictograms.dart';
import 'recent_pictograms.dart';
import '../components/app_colors.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../components/pictogram_selector_block.dart';

class _EditableStepItem {
  TextEditingController textController;
  TextEditingController linkController;
  ArasaacPictogram? pictogram;
  Uint8List? customImageBytes;
  String? preservedPictogramId;

  _EditableStepItem({
    required this.textController,
    TextEditingController? linkController,
    this.pictogram,
    this.customImageBytes,
    this.preservedPictogramId,
  }) : linkController = linkController ?? TextEditingController();

  void dispose() {
    textController.dispose();
    linkController.dispose();
  }
}

class _EditableAlternativePlanItem {
  int? existingVirtualTaskId;
  TextEditingController titleController;
  ArasaacPictogram? pictogram;
  Uint8List? customImageBytes;
  bool clearThumbnail;
  List<_EditableStepItem> steps;
  List<String> originalStepNames;

  _EditableAlternativePlanItem({
    this.existingVirtualTaskId,
    required this.titleController,
    this.pictogram,
    this.customImageBytes,
    this.clearThumbnail = false,
    List<_EditableStepItem>? steps,
    List<String>? originalStepNames,
  })  : steps =
      steps ?? [_EditableStepItem(textController: TextEditingController())],
        originalStepNames = originalStepNames ?? [];

  void dispose() {
    titleController.dispose();
    for (final s in steps) {
      s.dispose();
    }
  }
}

class EditVirtualTaskPage extends StatefulWidget {
  final int virtualTaskId;
  final Map<String, dynamic>? initialTaskData;
  final String? targetStudentName;
  final String? targetClassName;


  const EditVirtualTaskPage({
    super.key,
    required this.virtualTaskId,
    this.initialTaskData,
    this.targetStudentName,
    this.targetClassName,
  });

  @override
  State<EditVirtualTaskPage> createState() => _EditVirtualTaskPageState();
}

class _EditVirtualTaskPageState extends State<EditVirtualTaskPage> {
  final _formKey = GlobalKey<FormState>();
  final ProfessionalManager _professionalManager = ProfessionalManager();

  bool _isLoading = true;
  bool _isSaving = false;

  final TextEditingController _nameController = TextEditingController();

  // Días de la semana seleccionados para tarea recurrente (0 = Lunes .. 6 = Domingo)
  static const List<String> _weekDayLabels = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
  final Set<int> _selectedRecurringDays = {};

  String? _beginTimeLabel;
  String? _durationLabel;
  int _totalDurationMinutes = 0;

  ArasaacPictogram? _mainPictogram;
  Uint8List? _mainCustomImageBytes;
  bool _clearThumbnail = false;

  final List<_EditableStepItem> _steps = [];
  final List<String> _originalStepNames = [];

  final List<_EditableAlternativePlanItem> _alternativePlans = [];
  final List<int> _removedAlternativePlanIds = [];
  String? _rawBeginTimeSql;
  String? _rawDurationSql;
  int? _ownerStudentId;
  int? _ownerClassId;

  bool get _isReadyToSave =>
      _nameController.text.trim().isNotEmpty &&
          _selectedRecurringDays.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _nameController.addListener(_onFormChanged);
    if (widget.initialTaskData != null) {
      _applyTaskMap(widget.initialTaskData!);
    }
    _loadTaskDetails();
  }

  void _onFormChanged() {
    if (mounted) setState(() {});
  }

  final List<TextEditingController> _controllersToDispose = [];

  @override
  void dispose() {
    _nameController.removeListener(_onFormChanged);
    _nameController.dispose();
    for (final step in _steps) {
      step.dispose();
    }
    for (final plan in _alternativePlans) {
      plan.dispose();
    }
    for (final ctrl in _controllersToDispose) {
      ctrl.dispose();
    }
    super.dispose();
  }

  static final RegExp _youtubeUrlRegex = RegExp(
    r'''^(?:https?:\/\/)?(?:(?:www\.|m\.)?youtube\.com|youtu\.be|(?:www\.)?youtube-nocookie\.com)(?=[\/?#]|$)[^\s<>"']*$''',
    caseSensitive: false,
  );

  String _extractStepVideoLink(Map rawStep) {
    final dynamic raw = rawStep['videoLink'] ??
        rawStep['video_link'] ??
        rawStep['link'] ??
        rawStep['url'] ??
        rawStep['videoUrl'] ??
        rawStep['stepLink'] ??
        rawStep['linkUrl'];
    return (raw ?? '').toString().trim();
  }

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
    return _youtubeUrlRegex.hasMatch(normalized);
  }

  String? _validateStepItemsLinks(
      List<_EditableStepItem> stepItems, {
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
        return '${prefix}el vídeo del paso ${i + 1} debe ser un enlace válido de YouTube';
      }
    }
    return null;
  }

  DateTime _parseSqlBeginTime(String? rawTime) {
    final now = DateTime.now();
    if (rawTime != null && rawTime.isNotEmpty) {
      final parts = rawTime.split(':');
      if (parts.length >= 2) {
        final h = int.tryParse(parts[0]) ?? now.hour;
        final m = int.tryParse(parts[1]) ?? now.minute;
        final s = parts.length >= 3 ? (int.tryParse(parts[2]) ?? 0) : 0;
        return DateTime(now.year, now.month, now.day, h, m, s);
      }
    }
    return now;
  }

  Future<void> _ensureTaskOwnerResolved() async {
    if (_ownerStudentId != null || _ownerClassId != null) return;

    final classes = await _professionalManager.getMyClasses(pageSize: 50);
    for (final c in classes) {
      final int? cId =
      int.tryParse((c['id'] ?? c['classId'] ?? '').toString());
      if (cId == null) continue;
      final tasks =
      await _professionalManager.getClassVirtualTasks(classId: cId);
      final found = tasks.any((t) {
        final tId = int.tryParse((t['id'] ?? t['vt_id'] ?? '').toString());
        return tId == widget.virtualTaskId;
      });
      if (found) {
        _ownerClassId = cId;
        return;
      }
    }

    final students = await _professionalManager.getManagedStudents();
    for (final s in students) {
      final int? sId = int.tryParse((s['id'] ?? '').toString());
      if (sId == null) continue;
      final tasks =
      await _professionalManager.getStudentVirtualTasks(studentId: sId);
      final found = tasks.any((t) {
        final tId = int.tryParse((t['id'] ?? t['vt_id'] ?? '').toString());
        return tId == widget.virtualTaskId;
      });
      if (found) {
        _ownerStudentId = sId;
        return;
      }
    }
  }

  Uint8List? _decodeBase64Safe(dynamic raw) {
    if (raw is! String || raw.trim().isEmpty) return null;
    try {
      final String clean =
      (raw.contains(',') ? raw.split(',').last : raw)
          .replaceAll(RegExp(r'\s+'), '');
      return base64Decode(base64.normalize(clean));
    } catch (_) {
      return null;
    }
  }

  String? _formatSqlTimeShort(dynamic raw) {
    if (raw == null) return null;
    final str = raw.toString().trim();
    if (str.isEmpty) return null;
    final parts = str.split(':');
    if (parts.length >= 2) {
      return '${parts[0].padLeft(2, '0')}:${parts[1].padLeft(2, '0')}';
    }
    return str;
  }

  int _parseDurationMinutes(dynamic raw) {
    if (raw == null) return 0;
    final parts = raw.toString().trim().split(':');
    if (parts.length >= 2) {
      final h = int.tryParse(parts[0]) ?? 0;
      final m = int.tryParse(parts[1]) ?? 0;
      return h * 60 + m;
    }
    return 0;
  }

  String? _formatDurationFromSql(dynamic raw) {
    if (raw == null) return null;
    final parts = raw.toString().trim().split(':');
    if (parts.length >= 2) {
      final hh = parts[0].padLeft(2, '0');
      final mm = parts[1].padLeft(2, '0');
      return '${hh}h ${mm}m';
    }
    return raw.toString();
  }

  void _applyTaskMap(Map<String, dynamic> data) {
    final String title =
    (data['title'] ?? data['taskTitle'] ?? '').toString().trim();
    if (title.isNotEmpty) {
      _nameController.text = title;
    }

    final String rawWeekdays = (data['weekdays'] ?? '').toString().trim();
    if (rawWeekdays.isNotEmpty) {
      _selectedRecurringDays.clear();
      for (final token in rawWeekdays.split(',')) {
        final idx = _weekDayLabels.indexOf(token.trim().toUpperCase());
        if (idx >= 0) {
          _selectedRecurringDays.add(idx);
        }
      }
    }

    _beginTimeLabel = _formatSqlTimeShort(data['beginTime']);
    _durationLabel = _formatDurationFromSql(data['duration']);
    _totalDurationMinutes = _parseDurationMinutes(data['duration']);

    final Uint8List? thumbBytes =
    _decodeBase64Safe(data['thumbnail'] ?? data['imageBinary']);
    if (thumbBytes != null) {
      _mainCustomImageBytes = thumbBytes;
      _mainPictogram = null;
      _clearThumbnail = false;
    }

    final dynamic rawSteps = data['steps'];
    if (rawSteps is List) {
      for (final old in _steps) {
        _controllersToDispose.add(old.textController);
        _controllersToDispose.add(old.linkController);
      }
      _steps.clear();
      _originalStepNames.clear();

      for (final item in rawSteps) {
        if (item is Map) {
          final String name =
          (item['stepName'] ?? item['step'] ?? item['name'] ?? '')
              .toString()
              .trim();
          final String pictoId =
          (item['pictogramId'] ?? item['pictogram'] ?? '')
              .toString()
              .trim();
          final String videoLink = _extractStepVideoLink(item);

          if (name.isNotEmpty) {
            _originalStepNames.add(name);
            final stepItem = _EditableStepItem(
              textController: TextEditingController(text: name),
              linkController: TextEditingController(text: videoLink),
              preservedPictogramId: pictoId.isNotEmpty ? pictoId : null,
            );
            _steps.add(stepItem);

            if (pictoId.isNotEmpty) {
              _hydrateStepPictogramPreview(stepItem, pictoId);
            }
          }
        }
      }
    }
    if (data['beginTime'] != null) {
      _rawBeginTimeSql = data['beginTime'].toString().trim();
    }
    if (data['duration'] != null) {
      _rawDurationSql = data['duration'].toString().trim();
    }
    _ownerStudentId ??=
        int.tryParse((data['studentId'] ?? data['student_id'] ?? '').toString());
    _ownerClassId ??=
        int.tryParse((data['classId'] ?? data['class_id'] ?? '').toString());
  }

  Future<void> _loadTaskDetails() async {
    setState(() => _isLoading = true);

    final details = await _professionalManager.getVirtualTaskDetails(
      widget.virtualTaskId,
    );
    final altChain = await _professionalManager.getVirtualTaskAlternativeChain(
      widget.virtualTaskId,
      rootDetails: details,
    );

    if (!mounted) return;
    setState(() {
      if (details != null) {
        _applyTaskMap(details);
      }

      for (final oldPlan in _alternativePlans) {
        _controllersToDispose.add(oldPlan.titleController);
        for (final s in oldPlan.steps) {
          _controllersToDispose.add(s.textController);
          _controllersToDispose.add(s.linkController);
        }
      }
      _alternativePlans.clear();
      _removedAlternativePlanIds.clear();

      for (final altMap in altChain) {
        final int? altId = int.tryParse((altMap['id'] ?? '').toString());
        final String altTitle = (altMap['title'] ?? '').toString().trim();
        final Uint8List? altThumb = _decodeBase64Safe(altMap['thumbnail']);

        final List<_EditableStepItem> altSteps = [];
        final List<String> altOrigNames = [];

        if (altMap['steps'] is List) {
          for (final rawStep in (altMap['steps'] as List)) {
            if (rawStep is Map) {
              final String sName = (rawStep['stepName'] ??
                  rawStep['step'] ??
                  rawStep['name'] ??
                  '')
                  .toString()
                  .trim();
              final String picId =
              (rawStep['pictogramId'] ?? rawStep['pictogram'] ?? '')
                  .toString()
                  .trim();
              final String videoLink = _extractStepVideoLink(rawStep);
              if (sName.isNotEmpty) {
                altOrigNames.add(sName);
                final stepItem = _EditableStepItem(
                  textController: TextEditingController(text: sName),
                  linkController: TextEditingController(text: videoLink),
                  preservedPictogramId: picId.isNotEmpty ? picId : null,
                );
                altSteps.add(stepItem);
                if (picId.isNotEmpty) {
                  _hydrateStepPictogramPreview(stepItem, picId);
                }
              }
            }
          }
        }

        if (altSteps.isEmpty) {
          altSteps.add(
            _EditableStepItem(textController: TextEditingController()),
          );
        }

        _alternativePlans.add(
          _EditableAlternativePlanItem(
            existingVirtualTaskId: altId,
            titleController: TextEditingController(text: altTitle),
            customImageBytes: altThumb,
            steps: altSteps,
            originalStepNames: altOrigNames,
          ),
        );
      }

      if (_selectedRecurringDays.isEmpty) {
        _selectedRecurringDays.addAll([0, 1, 2, 3, 4]);
      }
      if (_steps.isEmpty) {
        _steps.add(
          _EditableStepItem(textController: TextEditingController()),
        );
      }
      _isLoading = false;
    });
  }

  Future<void> _hydrateStepPictogramPreview(
      _EditableStepItem item,
      String pictoId,
      ) async {
    try {
      final url = Uri.parse(
        'https://static.arasaac.org/pictograms/$pictoId/${pictoId}_300.png',
      );
      final response = await http.get(url);
      if (response.statusCode == 200 &&
          mounted &&
          item.pictogram == null &&
          item.customImageBytes == null &&
          item.preservedPictogramId == pictoId) {
        setState(() {
          item.customImageBytes = response.bodyBytes;
        });
      }
    } catch (_) {}
  }

  void _aplicarPictogramaSeleccionado(
      dynamic resultado, {
        _EditableStepItem? targetStep,
        _EditableAlternativePlanItem? targetPlan,
      }) {
    if (resultado == null || !mounted) return;

    HapticFeedback.lightImpact();
    setState(() {
      if (targetStep != null) {
        targetStep.preservedPictogramId = null;
        if (resultado is ArasaacPictogram) {
          targetStep.pictogram = resultado;
          targetStep.customImageBytes = null;
        } else if (resultado is Uint8List) {
          targetStep.customImageBytes = resultado;
          targetStep.pictogram = null;
        }
      } else if (targetPlan != null) {
        targetPlan.clearThumbnail = false;
        if (resultado is ArasaacPictogram) {
          targetPlan.pictogram = resultado;
          targetPlan.customImageBytes = null;
        } else if (resultado is Uint8List) {
          targetPlan.customImageBytes = resultado;
          targetPlan.pictogram = null;
        }
      } else {
        _clearThumbnail = false;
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
        _EditableStepItem? targetStep,
        _EditableAlternativePlanItem? targetPlan,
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
      } catch (_) {}
    }
    return null;
  }

  String _minutesToSqlTime(int totalMinutes) {
    final int hh = totalMinutes ~/ 60;
    final int mm = totalMinutes % 60;
    return '${hh.toString().padLeft(2, '0')}:${mm.toString().padLeft(2, '0')}:00';
  }

  Future<void> _saveVirtualTaskChanges() async {
    HapticFeedback.mediumImpact();
    if (_isSaving || !_formKey.currentState!.validate()) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    if (_selectedRecurringDays.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Selecciona al menos un día de la semana'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final String? mainLinkError = _validateStepItemsLinks(_steps);
    if (mainLinkError != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(mainLinkError),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final List<_EditableStepItem> nonEmptyStepItems = _steps
        .where((item) => item.textController.text.trim().isNotEmpty)
        .toList();

    final List<String> validSteps =
    nonEmptyStepItems.map((item) => item.textController.text.trim()).toList();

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

    // Validar planes alternativos antes de guardar
    for (int i = 0; i < _alternativePlans.length; i++) {
      final plan = _alternativePlans[i];
      final String planTitle = plan.titleController.text.trim();
      final List<_EditableStepItem> planSteps = plan.steps
          .where((s) => s.textController.text.trim().isNotEmpty)
          .toList();
      final bool hasAnyPlanLink =
      plan.steps.any((s) => s.linkController.text.trim().isNotEmpty);

      if (planTitle.isEmpty &&
          plan.pictogram == null &&
          plan.customImageBytes == null &&
          planSteps.isEmpty &&
          !hasAnyPlanLink) {
        continue;
      }

      if (planTitle.isEmpty) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Introduce un nombre para el Plan ${i + 1}'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final String? planLinkError = _validateStepItemsLinks(
        plan.steps,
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

      final List<String> planStepNames =
      planSteps.map((s) => s.textController.text.trim()).toList();

      for (final sText in planStepNames) {
        if (sText.length < 4 || sText.length > 64) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                'En "$planTitle", el paso "$sText" debe tener entre 4 y 64 caracteres',
              ),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
      }

      if (planStepNames.map((s) => s.toLowerCase()).toSet().length !=
          planStepNames.length) {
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
    }

    setState(() => _isSaving = true);

    try {
      final String? thumbnailBase64 = _clearThumbnail
          ? null
          : await _encodeMediaToBase64(_mainCustomImageBytes, _mainPictogram);

      final String resolvedWeekdays = (_selectedRecurringDays.toList()..sort())
          .map((idx) => _weekDayLabels[idx])
          .join(',');

      // 1. Actualizar título, portada y días recurrentes de la tarea principal
      final bool updated = await _professionalManager.updateVirtualTask(
        virtualTaskId: widget.virtualTaskId,
        title: _nameController.text.trim(),
        thumbnailBase64: thumbnailBase64,
        clearThumbnail: _clearThumbnail,
        weekdays: resolvedWeekdays,
      );

      if (!mounted) return;

      if (!updated) {
        setState(() => _isSaving = false);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              _professionalManager.lastError ??
                  'Error al modificar la tarea virtual',
            ),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // 2. Eliminar pasos anteriores de la tarea principal
      for (final oldStepName in _originalStepNames) {
        final bool removed = await _professionalManager.deleteVirtualTaskStep(
          virtualTaskId: widget.virtualTaskId,
          stepName: oldStepName,
        );
        if (!removed) {
          if (!mounted) return;
          setState(() => _isSaving = false);
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                _professionalManager.lastError ??
                    'Error al actualizar el paso "$oldStepName"',
              ),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
      }

      // 3. Añadir los pasos actuales de la tarea principal en orden
      int failedSteps = 0;
      final bool canAssignTimeSlices =
          validSteps.isNotEmpty && _totalDurationMinutes >= validSteps.length;

      for (int i = 0; i < validSteps.length; i++) {
        final _EditableStepItem stepItem = nonEmptyStepItems[i];
        final String picId = (stepItem.pictogram?.id.toString() ??
            stepItem.preservedPictogramId ??
            _mainPictogram?.id.toString() ??
            '1')
            .trim();

        String? stepBeginTime;
        String? stepEndTime;
        if (canAssignTimeSlices) {
          final int startMin = (_totalDurationMinutes * i) ~/ validSteps.length;
          final int endMin =
              (_totalDurationMinutes * (i + 1)) ~/ validSteps.length;
          stepBeginTime = _minutesToSqlTime(startMin);
          stepEndTime = _minutesToSqlTime(endMin);
        }

        final bool ok = await _professionalManager.addVirtualTaskStep(
          virtualTaskId: widget.virtualTaskId,
          stepName: validSteps[i],
          pictogramId: picId.isEmpty ? '1' : picId,
          beginTime: stepBeginTime,
          endTime: stepEndTime,
          videoLink: _normalizeVideoLink(stepItem.linkController.text),
        );

        if (!ok) failedSteps++;
      }

      // 4. Actualizar o crear los planes alternativos activos
      final List<int> activeLinkedPlanIds = [];
      final List<int> idsToDelete = List<int>.from(_removedAlternativePlanIds);
      int failedPlans = 0;

      for (final plan in _alternativePlans) {
        final String planTitle = plan.titleController.text.trim();
        final List<_EditableStepItem> planSteps = plan.steps
            .where((s) => s.textController.text.trim().isNotEmpty)
            .toList();
        final bool hasAnyPlanLink =
        plan.steps.any((s) => s.linkController.text.trim().isNotEmpty);

        if (planTitle.isEmpty &&
            plan.pictogram == null &&
            plan.customImageBytes == null &&
            planSteps.isEmpty &&
            !hasAnyPlanLink) {
          if (plan.existingVirtualTaskId != null) {
            idsToDelete.add(plan.existingVirtualTaskId!);
          }
          continue;
        }

        final String? planThumbBase64 = plan.clearThumbnail
            ? null
            : await _encodeMediaToBase64(plan.customImageBytes, plan.pictogram);

        int? planTaskId = plan.existingVirtualTaskId;
        if (planTaskId != null) {
          await _professionalManager.updateVirtualTask(
            virtualTaskId: planTaskId,
            title: planTitle,
            thumbnailBase64: planThumbBase64,
            clearThumbnail: plan.clearThumbnail,
            weekdays: resolvedWeekdays,
          );
          for (final oldName in plan.originalStepNames) {
            await _professionalManager.deleteVirtualTaskStep(
              virtualTaskId: planTaskId,
              stepName: oldName,
            );
          }
        } else {
          await _ensureTaskOwnerResolved();
          final DateTime syncedBegin = _parseSqlBeginTime(_rawBeginTimeSql);
          final String durationSql = _rawDurationSql ?? '00:30:00';
          if (_ownerStudentId != null) {
            planTaskId = await _professionalManager.createStudentVirtualTask(
              studentId: _ownerStudentId!,
              title: planTitle,
              thumbnailBase64: planThumbBase64,
              beginTime: syncedBegin,
              durationSql: durationSql,
              weekdays: resolvedWeekdays,
            );
          } else if (_ownerClassId != null) {
            planTaskId = await _professionalManager.createClassVirtualTask(
              classId: _ownerClassId!,
              title: planTitle,
              thumbnailBase64: planThumbBase64,
              beginTime: syncedBegin,
              durationSql: durationSql,
              weekdays: resolvedWeekdays,
            );
          }
        }

        if (planTaskId == null) {
          failedPlans++;
          continue;
        }

        final bool canSlicePlan =
            planSteps.isNotEmpty && _totalDurationMinutes >= planSteps.length;
        for (int sIdx = 0; sIdx < planSteps.length; sIdx++) {
          final sItem = planSteps[sIdx];
          final String sName = sItem.textController.text.trim();
          final String picId = (sItem.pictogram?.id.toString() ??
              sItem.preservedPictogramId ??
              plan.pictogram?.id.toString() ??
              _mainPictogram?.id.toString() ??
              '1')
              .trim();
          String? sBegin;
          String? sEnd;
          if (canSlicePlan) {
            sBegin = _minutesToSqlTime(
              (_totalDurationMinutes * sIdx) ~/ planSteps.length,
            );
            sEnd = _minutesToSqlTime(
              (_totalDurationMinutes * (sIdx + 1)) ~/ planSteps.length,
            );
          }
          final bool stepOk = await _professionalManager.addVirtualTaskStep(
            virtualTaskId: planTaskId,
            stepName: sName,
            pictogramId: picId.isEmpty ? '1' : picId,
            beginTime: sBegin,
            endTime: sEnd,
            videoLink: _normalizeVideoLink(sItem.linkController.text),
          );
          if (!stepOk) failedSteps++;
        }

        activeLinkedPlanIds.add(planTaskId);
      }

      // 5. Romper enlaces previos de la cadena
      await _professionalManager
          .clearVirtualTaskAlternative(widget.virtualTaskId);
      for (final plan in _alternativePlans) {
        if (plan.existingVirtualTaskId != null) {
          await _professionalManager
              .clearVirtualTaskAlternative(plan.existingVirtualTaskId!);
        }
      }
      for (final removedId in idsToDelete) {
        await _professionalManager.clearVirtualTaskAlternative(removedId);
      }

      // 6. Re-enlazar la cadena (Principal -> Plan 1 -> Plan 2...)
      if (activeLinkedPlanIds.isNotEmpty) {
        int prevId = widget.virtualTaskId;
        for (int idx = 0; idx < activeLinkedPlanIds.length; idx++) {
          int nextId = activeLinkedPlanIds[idx];
          bool linked = await _professionalManager.setVirtualTaskAlternative(
            virtualTaskId: prevId,
            alternativeTaskId: nextId,
          );

          // Si falla compatibilidad con un plan antiguo, recrearlo con horario sincronizado
          if (!linked && idx < _alternativePlans.length) {
            final plan = _alternativePlans[idx];
            await _ensureTaskOwnerResolved();
            final String? planThumbBase64 = plan.clearThumbnail
                ? null
                : await _encodeMediaToBase64(
              plan.customImageBytes,
              plan.pictogram,
            );
            final DateTime syncedBegin = _parseSqlBeginTime(_rawBeginTimeSql);
            final String durationSql = _rawDurationSql ?? '00:30:00';
            int? recreatedId;

            if (_ownerStudentId != null) {
              recreatedId = await _professionalManager.createStudentVirtualTask(
                studentId: _ownerStudentId!,
                title: plan.titleController.text.trim(),
                thumbnailBase64: planThumbBase64,
                beginTime: syncedBegin,
                durationSql: durationSql,
                weekdays: resolvedWeekdays,
              );
            } else if (_ownerClassId != null) {
              recreatedId = await _professionalManager.createClassVirtualTask(
                classId: _ownerClassId!,
                title: plan.titleController.text.trim(),
                thumbnailBase64: planThumbBase64,
                beginTime: syncedBegin,
                durationSql: durationSql,
                weekdays: resolvedWeekdays,
              );
            }

            if (recreatedId != null) {
              final planSteps = plan.steps
                  .where((s) => s.textController.text.trim().isNotEmpty)
                  .toList();
              final bool canSlicePlan = planSteps.isNotEmpty &&
                  _totalDurationMinutes >= planSteps.length;
              for (int sIdx = 0; sIdx < planSteps.length; sIdx++) {
                final sItem = planSteps[sIdx];
                final String picId = (sItem.pictogram?.id.toString() ??
                    sItem.preservedPictogramId ??
                    plan.pictogram?.id.toString() ??
                    _mainPictogram?.id.toString() ??
                    '1')
                    .trim();
                final bool stepOk =
                await _professionalManager.addVirtualTaskStep(
                  virtualTaskId: recreatedId,
                  stepName: sItem.textController.text.trim(),
                  pictogramId: picId.isEmpty ? '1' : picId,
                  beginTime: canSlicePlan
                      ? _minutesToSqlTime(
                    (_totalDurationMinutes * sIdx) ~/ planSteps.length,
                  )
                      : null,
                  endTime: canSlicePlan
                      ? _minutesToSqlTime(
                    (_totalDurationMinutes * (sIdx + 1)) ~/
                        planSteps.length,
                  )
                      : null,
                  videoLink: _normalizeVideoLink(sItem.linkController.text),
                );
                if (!stepOk) failedSteps++;
              }
              idsToDelete.add(nextId);
              nextId = recreatedId;
              linked = await _professionalManager.setVirtualTaskAlternative(
                virtualTaskId: prevId,
                alternativeTaskId: nextId,
              );
            }
          }

          if (!linked) failedPlans++;
          prevId = nextId;
        }
      }

      // 7. Eliminar definitivamente los planes descartados o reemplazados
      for (final removedId in idsToDelete.toSet()) {
        final bool deleted =
        await _professionalManager.deleteVirtualTask(removedId);
        if (!deleted) failedPlans++;
      }

      if (!mounted) return;
      if (failedSteps > 0 || failedPlans > 0) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Cambios guardados, pero hubo errores en $failedPlans plan(es) y $failedSteps paso(s)',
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
    final bool hasMainMedia =
        _mainPictogram != null || _mainCustomImageBytes != null;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const SeluvisAppBar(
        title: 'Modificar tarea',
      ),
      body: SafeArea(
        child: _isLoading
            ? Center(
          child: CircularProgressIndicator(
            color: AppColors.primaryLilac,
          ),
        )
            : SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: 24.0,
            vertical: 16.0,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 8),
                const Text(
                  'Modificar tarea virtual',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w500,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLilac.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    widget.targetClassName != null &&
                        widget.targetClassName!.trim().isNotEmpty
                        ? 'Tarea virtual · Clase ${widget.targetClassName!.trim()}'
                        : (widget.targetStudentName != null &&
                        widget.targetStudentName!
                            .trim()
                            .isNotEmpty
                        ? 'Tarea virtual · ${widget.targetStudentName!.trim()}'
                        : 'Tarea virtual'),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // NOMBRE DE LA TAREA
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
                      horizontal: 20,
                      vertical: 14,
                    ),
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
                  validator: (value) =>
                  (value == null || value.trim().isEmpty)
                      ? 'Por favor, introduce el nombre'
                      : null,
                ),
                const SizedBox(height: 16),

                // PÍLDORAS INFORMATIVAS DE HORA INICIO Y DURACIÓN (si existen)
                if (_beginTimeLabel != null || _durationLabel != null) ...[
                  Row(
                    children: [
                      if (_beginTimeLabel != null)
                        Expanded(
                          flex: 3,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey[300],
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(
                                color: Colors.black26,
                                width: 1.0,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Inicio: $_beginTimeLabel',
                                    style: const TextStyle(
                                      color: Colors.black87,
                                      fontWeight: FontWeight.w500,
                                      fontSize: 13,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.access_time,
                                  size: 20,
                                  color: Colors.black54,
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (_beginTimeLabel != null &&
                          _durationLabel != null)
                        const SizedBox(width: 10),
                      if (_durationLabel != null)
                        Expanded(
                          flex: 2,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey[300],
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(
                                color: Colors.black26,
                                width: 1.0,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _durationLabel!,
                                    style: const TextStyle(
                                      color: Colors.black87,
                                      fontWeight: FontWeight.w500,
                                      fontSize: 13,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.timer_outlined,
                                  size: 20,
                                  color: Colors.black54,
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],

                // BARRA DE DÍAS RECURRENTES
                _buildRecurringDaysBar(),
                const SizedBox(height: 18),

                // SELECTOR DE PICTOGRAMA / IMAGEN PRINCIPAL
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
                if (hasMainMedia) ...[
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: _isSaving
                        ? null
                        : () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _mainPictogram = null;
                        _mainCustomImageBytes = null;
                        _clearThumbnail = true;
                      });
                    },
                    icon: const Icon(
                      Icons.close,
                      size: 18,
                      color: Colors.black54,
                    ),
                    label: const Text(
                      'Quitar imagen principal',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 24),

                // SECCIÓN PASOS A SEGUIR
                _buildStepSection(
                  title: 'Pasos a seguir',
                  items: _steps,
                  onAdd: () {
                    HapticFeedback.lightImpact();
                    setState(() {
                      _steps.add(
                        _EditableStepItem(
                          textController: TextEditingController(),
                        ),
                      );
                    });
                  },
                  onRemove: (index) {
                    HapticFeedback.lightImpact();
                    setState(() {
                      final removed = _steps.removeAt(index);
                      _controllersToDispose.add(removed.textController);
                      _controllersToDispose.add(removed.linkController);
                      if (_steps.isEmpty) {
                        _steps.add(
                          _EditableStepItem(
                            textController: TextEditingController(),
                          ),
                        );
                      }
                    });
                  },
                ),

                const SizedBox(height: 26),

                _buildAlternativePlansSection(),
                const SizedBox(height: 26),

                // BOTÓN INFERIOR "Terminado"
                Center(
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveVirtualTaskChanges,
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
                      color: _isReadyToSave
                          ? Colors.white
                          : Colors.black54,
                    ),
                    label: Text(
                      _isSaving ? 'Guardando...' : 'Terminado',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: _isReadyToSave
                            ? Colors.white
                            : Colors.black87,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isReadyToSave
                          ? AppColors.primaryLilac
                          : Colors.grey[300],
                      foregroundColor: _isReadyToSave
                          ? Colors.white
                          : Colors.black87,
                      disabledBackgroundColor:
                      AppColors.primaryLilac.withOpacity(0.6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 34,
                        vertical: 14,
                      ),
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
    required _EditableStepItem item,
    required int index,
    required VoidCallback onRemove,
  }) {
    final bool hasMedia =
        item.pictogram != null || item.customImageBytes != null;

    return Padding(
      key: ObjectKey(item),
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 6, 8, 12),
        decoration: BoxDecoration(
          color: Colors.grey[400],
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
                if (hasMedia)
                  IconButton(
                    tooltip: 'Quitar pictograma',
                    icon: const Icon(
                      Icons.close,
                      color: Colors.black54,
                      size: 18,
                    ),
                    onPressed: _isSaving
                        ? null
                        : () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        item.pictogram = null;
                        item.customImageBytes = null;
                        item.preservedPictogramId = null;
                      });
                    },
                  ),
                IconButton(
                  tooltip: 'Eliminar paso',
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.black87,
                    size: 20,
                  ),
                  onPressed: _isSaving ? null : onRemove,
                ),
              ],
            ),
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
        ),
      ),
    );
  }

  Widget _buildStepSection({
    required String title,
    required List<_EditableStepItem> items,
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
              color: Colors.black87,
            ),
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
                icon: const Icon(
                  Icons.add_circle,
                  color: Colors.white,
                  size: 22,
                ),
                label: const Text(
                  'Añadir más',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryLilac.withOpacity(0.75),
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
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
              color: Colors.black87,
            ),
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
              if (_alternativePlans.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.0),
                  child: Text(
                    'No hay planes alternativos configurados',
                    style: TextStyle(fontSize: 13, color: Colors.black54),
                  ),
                ),
              ...List.generate(_alternativePlans.length, (planIndex) {
                final plan = _alternativePlans[planIndex];
                final bool planHasMedia =
                    plan.pictogram != null || plan.customImageBytes != null;

                return Padding(
                  key: ObjectKey(plan),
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
                                icon: const Icon(
                                  Icons.close,
                                  color: Colors.black54,
                                  size: 18,
                                ),
                                onPressed: _isSaving
                                    ? null
                                    : () {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    plan.pictogram = null;
                                    plan.customImageBytes = null;
                                    plan.clearThumbnail = true;
                                  });
                                },
                              ),
                            IconButton(
                              tooltip: 'Eliminar plan',
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.black87,
                                size: 20,
                              ),
                              onPressed: _isSaving
                                  ? null
                                  : () {
                                HapticFeedback.lightImpact();
                                setState(() {
                                  final removed = _alternativePlans
                                      .removeAt(planIndex);
                                  if (removed.existingVirtualTaskId != null) {
                                    _removedAlternativePlanIds.add(
                                      removed.existingVirtualTaskId!,
                                    );
                                  }
                                  _controllersToDispose
                                      .add(removed.titleController);
                                  for (final s in removed.steps) {
                                    _controllersToDispose.add(s.textController);
                                    _controllersToDispose.add(s.linkController);
                                  }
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
                          height: 8,
                          thickness: 1,
                          color: Colors.black12,
                        ),
                        const Padding(
                          padding: EdgeInsets.only(
                            left: 8.0,
                            bottom: 6.0,
                            top: 4.0,
                          ),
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
                            onRemove: () {
                              if (plan.steps.length > 1) {
                                HapticFeedback.lightImpact();
                                setState(() {
                                  final removed =
                                  plan.steps.removeAt(stepIndex);
                                  _controllersToDispose
                                      .add(removed.textController);
                                  _controllersToDispose
                                      .add(removed.linkController);
                                });
                              }
                            },
                          );
                        }),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: _isSaving
                                ? null
                                : () {
                              HapticFeedback.lightImpact();
                              setState(() {
                                plan.steps.add(
                                  _EditableStepItem(
                                    textController:
                                    TextEditingController(),
                                  ),
                                );
                              });
                            },
                            icon: const Icon(
                              Icons.add_circle_outline,
                              size: 18,
                              color: Colors.black87,
                            ),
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
                                horizontal: 10,
                                vertical: 6,
                              ),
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
                onPressed: _isSaving
                    ? null
                    : () {
                  HapticFeedback.lightImpact();
                  setState(() {
                    _alternativePlans.add(
                      _EditableAlternativePlanItem(
                        titleController: TextEditingController(),
                      ),
                    );
                  });
                },
                icon: const Icon(
                  Icons.add_circle,
                  color: Colors.white,
                  size: 22,
                ),
                label: const Text(
                  'Añadir plan alternativo',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryLilac.withOpacity(0.75),
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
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