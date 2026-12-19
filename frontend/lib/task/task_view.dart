import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../api/arasaac_service.dart';
import '../api/professional_manager.dart';
import '../api/student_task_manager.dart';
import '../components/app_colors.dart';
import '../components/arasaac_pictogram_box.dart';
import '../components/custom_app_bar.dart';
import '../components/pill_pagination.dart';
import '../components/sounds.dart';
import 'alternative_task_menu.dart';
import 'editar_tarea_virtual.dart';
import 'task_emotion.dart';
import 'package:url_launcher/url_launcher.dart';

class TaskStepViewItem {
  final String text;
  final String keyword;
  final String? link;
  bool isCompleted;
  ArasaacPictogram? pictogram;
  String? directImageUrl;

  TaskStepViewItem({
    required this.text,
    required this.keyword,
    this.link,
    this.isCompleted = false,
    this.pictogram,
    this.directImageUrl,
  });

  bool get hasLink => link != null && link!.trim().isNotEmpty;

  String? get resolvedImageUrl => directImageUrl ?? pictogram?.imageUrl;
}

class AlternativePlanViewItem {
  final String? id;
  final String title;
  final String? keyword;
  final String? directImageUrl;
  final Uint8List? thumbnailBytes;
  final String? durationLabel;
  ArasaacPictogram? resolvedPictogram;
  final List<TaskStepViewItem> steps;

  AlternativePlanViewItem({
    this.id,
    required this.title,
    this.keyword,
    this.directImageUrl,
    this.thumbnailBytes,
    this.durationLabel,
    this.resolvedPictogram,
    required this.steps,
  });

  String? get effectiveImageUrl =>
      directImageUrl ?? resolvedPictogram?.imageUrl;
}

class TaskViewPage extends StatefulWidget {
  final int? taskId;
  final String taskTitle;
  final String taskKeyword;
  final String? timeRange;
  final DateTime? beginDateTime;
  final DateTime? endDateTime;
  final String? mainImageUrl;
  final Uint8List? mainThumbnailBytes;
  final List<TaskStepViewItem>? initialSteps;
  final List<AlternativePlanViewItem>? alternativePlans;
  final int initialCompletedSteps;
  final int totalStepsCount;
  final bool initialIsCompletedInApi;
  final bool isVirtualTaskManagement;
  final String? weekdaysLabel;
  final Future<void> Function()? onEditTask;
  final Future<void> Function()? onDeleteTask;
  final String? durationLabel;
  final bool hideBottomActionButton;
  final bool showStudentAssignedActions;
  final bool isTeacherStudentView;
  final int? originVirtualTaskId;

  const TaskViewPage({
    super.key,
    this.taskId,
    required this.taskTitle,
    required this.taskKeyword,
    this.timeRange,
    this.beginDateTime,
    this.endDateTime,
    this.mainImageUrl,
    this.mainThumbnailBytes,
    this.initialSteps,
    this.alternativePlans,
    this.initialCompletedSteps = 0,
    this.totalStepsCount = 0,
    this.initialIsCompletedInApi = false,
    this.isVirtualTaskManagement = false,
    this.weekdaysLabel,
    this.onEditTask,
    this.onDeleteTask,
    this.durationLabel,
    this.hideBottomActionButton = false,
    this.showStudentAssignedActions = false,
    this.isTeacherStudentView = false,
    this.originVirtualTaskId,
  });

  @override
  State<TaskViewPage> createState() => _TaskViewPageState();
}

class _TaskViewPageState extends State<TaskViewPage> {
  final ArasaacService _arasaacService = ArasaacService();
  final StudentTaskManager _taskManager = StudentTaskManager();
  final ProfessionalManager _professionalManager = ProfessionalManager();

  ArasaacPictogram? _mainPictogram;
  ArasaacPictogram? _pictoReloj;
  ArasaacPictogram? _pictoVideo;

  late List<TaskStepViewItem> _steps;

  /// Lista inmutable de los planes alternativos de la TAREA ORIGINAL.
  late List<AlternativePlanViewItem> _originalPlans;

  /// Índices de `_originalPlans` que el alumno ya ha seleccionado/intentado.
  final Set<int> _attemptedPlanIndices = <int>{};

  /// `-1` = tarea original; `>= 0` = índice del plan alternativo activo dentro de `_originalPlans`.
  int _activePlanIndex = -1;

  late bool _isCompletedInApi;
  bool _isLoading = true;
  bool _isUpdatingApi = false;
  int _currentPage = 0;
  static const int _itemsPerPage = 3;

  bool _confirmingDelete = false;
  Timer? _deleteConfirmTimer;

  late String _currentTitle;
  String? _currentWeekdaysLabel;
  Uint8List? _currentThumbnailBytes;
  bool _wasModified = false;

  /// Solo editable si la hora actual está dentro de la franja [beginDateTime, endDateTime].
  bool get _isInProgress {
    if (widget.isTeacherStudentView) return false;
    if (widget.beginDateTime == null || widget.endDateTime == null) {
      return false;
    }
    final now = DateTime.now();
    return !now.isBefore(widget.beginDateTime!) &&
        !now.isAfter(widget.endDateTime!);
  }

  String? get _readOnlyNotice {
    if (widget.isTeacherStudentView) {
      return 'Vista del profesor (solo lectura)';
    }
    if (widget.weekdaysLabel != null || widget.durationLabel != null) {
      return null;
    }
    if (widget.beginDateTime == null || widget.endDateTime == null) {
      return 'Sin franja horaria activa (solo lectura)';
    }
    final now = DateTime.now();
    if (now.isBefore(widget.beginDateTime!)) {
      return 'Esta tarea aún no ha empezado';
    }
    if (now.isAfter(widget.endDateTime!)) {
      return 'Esta tarea ya ha finalizado';
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _isCompletedInApi = widget.initialIsCompletedInApi;
    _currentTitle = widget.taskTitle;
    _currentWeekdaysLabel = widget.weekdaysLabel;
    _currentThumbnailBytes = widget.mainThumbnailBytes;
    _steps = [];
    _originalPlans = List<AlternativePlanViewItem>.from(
      widget.alternativePlans ?? const [],
    );
    _initializeData();
  }

  @override
  void dispose() {
    _deleteConfirmTimer?.cancel();
    super.dispose();
  }

  Uint8List? _decodeBase64Bytes(dynamic raw) {
    if (raw == null) return null;
    if (raw is Uint8List) return raw;
    if (raw is String && raw.trim().isNotEmpty) {
      try {
        final clean = (raw.contains(',') ? raw.split(',').last : raw)
            .replaceAll(RegExp(r'\s+'), '');
        return base64Decode(base64.normalize(clean));
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  String? _extractStepVideoLink(Map s) {
    final dynamic raw = s['videoLink'] ??
        s['video_link'] ??
        s['link'] ??
        s['url'] ??
        s['videoUrl'] ??
        s['stepLink'] ??
        s['linkUrl'];
    final String trimmed = (raw ?? '').toString().trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  void _mergeStepLinks(
      List<TaskStepViewItem> targetSteps,
      dynamic rawSourceSteps,
      ) {
    if (targetSteps.isEmpty || rawSourceSteps is! List) return;
    final List<TaskStepViewItem> parsedSource = _parseStepsList(rawSourceSteps);
    if (parsedSource.isEmpty) return;

    final Map<String, TaskStepViewItem> byName = {
      for (final s in parsedSource)
        if (s.text.trim().isNotEmpty) s.text.trim().toLowerCase(): s,
    };

    for (int i = 0; i < targetSteps.length; i++) {
      final TaskStepViewItem current = targetSteps[i];
      if (current.hasLink) continue;

      TaskStepViewItem? match = byName[current.text.trim().toLowerCase()];
      if (match == null &&
          parsedSource.length == targetSteps.length &&
          i < parsedSource.length) {
        match = parsedSource[i];
      }

      if (match != null && match.hasLink) {
        targetSteps[i] = TaskStepViewItem(
          text: current.text,
          keyword: current.keyword,
          link: match.link,
          isCompleted: current.isCompleted,
          pictogram: current.pictogram,
          directImageUrl: current.directImageUrl ?? match.directImageUrl,
        );
      }
    }
  }

  List<TaskStepViewItem> _parseStepsList(dynamic rawSteps,
      {bool markCompleted = false}) {
    if (rawSteps is! List) return [];
    return rawSteps.map((s) {
      if (s is Map) {
        final String text =
        (s['stepName'] ?? s['step'] ?? s['name'] ?? s['title'] ?? 'Paso')
            .toString();
        final String? pictoId =
        (s['pictogramId'] ?? s['pictogram_id'] ?? s['pictogram'])
            ?.toString();
        final String? rawLink = _extractStepVideoLink(s);
        return TaskStepViewItem(
          text: text,
          keyword: text.toLowerCase(),
          link: rawLink,
          isCompleted: markCompleted || (s['isCompleted'] == true),
          directImageUrl: (pictoId != null && pictoId.isNotEmpty)
              ? 'https://static.arasaac.org/pictograms/$pictoId/${pictoId}_300.png'
              : (s['imageUrl'] ?? s['directImageUrl'])?.toString(),
        );
      }
      final String text = s.toString();
      return TaskStepViewItem(
        text: text,
        keyword: text.toLowerCase(),
        isCompleted: markCompleted,
      );
    }).toList();
  }

  List<AlternativePlanViewItem> _parseAlternativePlansFromMap(
      Map<String, dynamic> source) {
    final dynamic rawList = source['alternativePlans'] ??
        source['alternatives'] ??
        source['alternativeTasks'] ??
        source['plans'] ??
        source['planesAlternativos'];

    if (rawList is! List) return [];

    final List<AlternativePlanViewItem> parsed = [];
    for (final item in rawList) {
      if (item is Map) {
        final map = Map<String, dynamic>.from(item);
        final String title =
        (map['title'] ?? map['name'] ?? 'Plan alternativo')
            .toString()
            .trim();
        final String? picId =
        (map['pictogramId'] ?? map['pictogram_id'])?.toString();
        final String? directUrl =
            (map['imageUrl'] ?? map['directImageUrl'])?.toString() ??
                ((picId != null && picId.isNotEmpty)
                    ? 'https://static.arasaac.org/pictograms/$picId/${picId}_300.png'
                    : null);

        parsed.add(
          AlternativePlanViewItem(
            id: (map['id'] ?? map['vtId'] ?? map['taskId'])?.toString(),
            title: title.isNotEmpty ? title : 'Plan alternativo',
            keyword: (map['keyword'] ?? title).toString().toLowerCase(),
            directImageUrl: directUrl,
            thumbnailBytes:
            _decodeBase64Bytes(map['thumbnail'] ?? map['imgBlob']),
            durationLabel: map['duration']?.toString(),
            steps: _parseStepsList(map['steps']),
          ),
        );
      }
    }
    return parsed;
  }

  Future<void> _initializeData() async {
    final bool hasInitialSteps =
        widget.initialSteps != null && widget.initialSteps!.isNotEmpty;

    if (hasInitialSteps) {
      _steps = List<TaskStepViewItem>.from(widget.initialSteps!);
      if (_isCompletedInApi) {
        for (final step in _steps) {
          step.isCompleted = true;
        }
      }
    }

    if (widget.taskId != null) {
      // 1. PROFESOR gestionando una tarea virtual
      if (widget.isVirtualTaskManagement) {
        final rawDetails =
        await _professionalManager.getVirtualTaskDetails(widget.taskId!);
        final Map<String, dynamic> details = rawDetails is Map
            ? Map<String, dynamic>.from(rawDetails)
            : const <String, dynamic>{};

        if (details['steps'] is List) {
          if (hasInitialSteps) {
            _mergeStepLinks(_steps, details['steps']);
          } else {
            _steps = _parseStepsList(details['steps']);
          }
        }

        if (_originalPlans.isEmpty && details.isNotEmpty) {
          final chain =
          await _professionalManager.getVirtualTaskAlternativeChain(
            widget.taskId!,
            rootDetails: details,
          );
          if (chain.isNotEmpty) {
            _originalPlans = _parseAlternativePlansFromMap({
              'alternativePlans': chain,
            });
          }
        }

        await _loadArasaacPictograms();
        return;
      }

      // 2. PROFESOR viendo una tarea del horario de un alumno (solo lectura)
      if (widget.isTeacherStudentView) {
        Map<String, dynamic> details = const <String, dynamic>{};
        int? originVtId = widget.originVirtualTaskId;

        if (!hasInitialSteps || _steps.any((s) => !s.hasLink) || originVtId == null) {
          final bool ok = await _taskManager.getTaskDetails(widget.taskId!);
          if (ok) {
            details = Map<String, dynamic>.from(_taskManager.tareaActual);
            originVtId ??= int.tryParse(
              (details['originId'] ??
                  details['originVtId'] ??
                  details['origin_vt_id'] ??
                  details['virtualTaskId'] ??
                  details['virtual_task_id'] ??
                  '')
                  .toString(),
            );
          } else {
            debugPrint(
              '[TaskViewPage] Profesor: getTaskDetails(${widget.taskId}) falló: ${_taskManager.lastError}',
            );
          }
        }

        if (details['steps'] is List && (details['steps'] as List).isNotEmpty) {
          if (hasInitialSteps) {
            _mergeStepLinks(_steps, details['steps']);
          } else {
            _steps = _parseStepsList(
              details['steps'],
              markCompleted: _isCompletedInApi,
            );
          }
        }

        Map<String, dynamic>? originVtDetails;
        if (originVtId != null) {
          final rawVt =
          await _professionalManager.getVirtualTaskDetails(originVtId);
          if (rawVt is Map) {
            originVtDetails = Map<String, dynamic>.from(rawVt);
          } else {
            debugPrint(
              '[TaskViewPage] Profesor: getVirtualTaskDetails($originVtId) no devolvió datos',
            );
          }
        }

        if (originVtDetails != null && originVtDetails['steps'] is List) {
          if (_steps.isEmpty) {
            _steps = _parseStepsList(
              originVtDetails['steps'],
              markCompleted: _isCompletedInApi,
            );
          } else if (_steps.any((s) => !s.hasLink)) {
            _mergeStepLinks(_steps, originVtDetails['steps']);
          }
        }

        if (_originalPlans.isEmpty && originVtId != null) {
          final chain =
          await _professionalManager.getVirtualTaskAlternativeChain(
            originVtId,
            rootDetails: originVtDetails,
          );
          if (chain.isNotEmpty) {
            _originalPlans = _parseAlternativePlansFromMap({
              'alternativePlans': chain,
            });
          }
        }

        debugPrint(
          '[TaskViewPage] Profesor taskId=${widget.taskId} originVtId=$originVtId pasos=${_steps.length}',
        );
        await _loadArasaacPictograms();
        return;
      }

      // 2. ALUMNO (previsualización de tarea virtual o tarea real asignada)
      final bool isStudentVirtualPreview = widget.beginDateTime == null &&
          widget.endDateTime == null &&
          (widget.weekdaysLabel != null || widget.durationLabel != null);

      Map<String, dynamic> details = const <String, dynamic>{};
      Map<String, dynamic>? cachedOriginVt;

      if (isStudentVirtualPreview) {
        final rawPool =
        await _taskManager.getStudentVirtualTaskPoolDetails(widget.taskId!);
        if (rawPool is Map) {
          details = Map<String, dynamic>.from(rawPool);
          cachedOriginVt = details;
        } else {
          final bool ok = await _taskManager.getTaskDetails(widget.taskId!);
          if (ok) details = _taskManager.tareaActual;
        }
      } else {
        final bool ok = await _taskManager.getTaskDetails(widget.taskId!);
        if (ok) details = _taskManager.tareaActual;
      }

      final int? originVtId = int.tryParse(
        (details['originId'] ??
            details['originVtId'] ??
            details['origin_vt_id'] ??
            details['virtualTaskId'] ??
            '')
            .toString(),
      ) ??
          (isStudentVirtualPreview ? widget.taskId : null);

      Future? fetchOriginVtDetails() async {
    if (originVtId == null) return null;
    if (cachedOriginVt != null) return cachedOriginVt;
    final raw =
    await _taskManager.getStudentVirtualTaskPoolDetails(originVtId);
    if (raw is Map) {
    cachedOriginVt = Map<String, dynamic>.from(raw);
    }
    return cachedOriginVt;
    }

    if (_originalPlans.isEmpty) {
    var apiPlans = _parseAlternativePlansFromMap(details);
    if (apiPlans.isEmpty && originVtId != null) {
    final rootVt = await fetchOriginVtDetails();
    final chain =
    await _taskManager.getStudentVirtualTaskAlternativeChain(
    originVtId,
    rootDetails: rootVt,
    );
    if (chain.isNotEmpty) {
    apiPlans = _parseAlternativePlansFromMap({
    'alternativePlans': chain,
    });
    }
    }
    if (apiPlans.isNotEmpty) {
    _originalPlans = apiPlans;
    }
    }

    // Restaura los planes ya intentados y el plan activo desde StudentTaskManager
    final attemptedIds =
    _taskManager.getAttemptedAlternativeVtIds(widget.taskId!);
    final attemptedTitles =
    _taskManager.getAttemptedAlternativeTitles(widget.taskId!);
    final activeOverride =
    _taskManager.getActiveAlternativeOverride(widget.taskId!);

    for (int i = 0; i < _originalPlans.length; i++) {
    final plan = _originalPlans[i];
    final int? planVtId = int.tryParse(plan.id ?? '');
    final String normTitle = plan.title.trim().toLowerCase();

    if ((planVtId != null && attemptedIds.contains(planVtId)) ||
    attemptedTitles.contains(normTitle)) {
    _attemptedPlanIndices.add(i);
    }

    if (activeOverride != null &&
    ((activeOverride.vtId != null &&
    planVtId == activeOverride.vtId) ||
    activeOverride.title.trim().toLowerCase() == normTitle)) {
    _activePlanIndex = i;
    }
    }

    if (hasInitialSteps) {
    if (details['steps'] is List) {
    _mergeStepLinks(_steps, details['steps']);
    }
    } else {
    if (activeOverride != null && activeOverride.steps.isNotEmpty) {
    _steps = _parseStepsList(
    activeOverride.steps,
    markCompleted: _isCompletedInApi,
    );
    } else if (details['steps'] is List &&
    (details['steps'] as List).isNotEmpty) {
    _steps = _parseStepsList(
    details['steps'],
    markCompleted: _isCompletedInApi,
    );
    } else if (originVtId != null) {
    final vtDetails = await fetchOriginVtDetails();
    if (vtDetails != null && vtDetails['steps'] is List) {
    _steps = _parseStepsList(
    vtDetails['steps'],
    markCompleted: _isCompletedInApi,
    );
    }
    }
    }

    // Si algún paso sigue sin enlace, lo completamos desde la tarea virtual origen o el plan activo
    final bool missingAnyLink =
    _steps.isEmpty || _steps.any((s) => !s.hasLink);
    if (missingAnyLink) {
    if (activeOverride != null && activeOverride.vtId != null) {
    final rawAltVt = await _taskManager
        .getStudentVirtualTaskPoolDetails(activeOverride.vtId!);
    if (rawAltVt is Map && rawAltVt['steps'] is List) {
    _mergeStepLinks(_steps, rawAltVt['steps']);
    _persistActivePlanStepsIfNeeded();
    }
    } else if (originVtId != null) {
    final vtDetails = await fetchOriginVtDetails();
    if (vtDetails != null && vtDetails['steps'] is List) {
    if (_steps.isEmpty) {
    _steps = _parseStepsList(
    vtDetails['steps'],
    markCompleted: _isCompletedInApi,
    );
    } else {
    _mergeStepLinks(_steps, vtDetails['steps']);
    }
    }
    }
    }
  }

    await _loadArasaacPictograms();
  }

  Future<void> _reloadVirtualTaskFromApi() async {
    if (widget.taskId == null) return;
    final rawDetails = await _professionalManager.getVirtualTaskDetails(
      widget.taskId!,
    );
    if (!mounted || rawDetails is! Map) return;
    final details = Map<String, dynamic>.from(rawDetails);

    final String newTitle =
    (details['title'] ?? _currentTitle).toString().trim();
    final String? newWeekdays = details['weekdays']?.toString();

    Uint8List? newThumbBytes = _currentThumbnailBytes;
    if (details.containsKey('thumbnail')) {
      final rawThumb = details['thumbnail'];
      if (rawThumb == null || rawThumb.toString().isEmpty) {
        newThumbBytes = null;
      } else {
        newThumbBytes = _decodeBase64Bytes(rawThumb) ?? newThumbBytes;
      }
    }

    final List<TaskStepViewItem> loadedSteps =
    _parseStepsList(details['steps']);

    final chain = await _professionalManager.getVirtualTaskAlternativeChain(
      widget.taskId!,
      rootDetails: details,
    );
    if (!mounted) return;

    final List<AlternativePlanViewItem> loadedPlans = chain.isNotEmpty
        ? _parseAlternativePlansFromMap({'alternativePlans': chain})
        : <AlternativePlanViewItem>[];

    setState(() {
      _currentTitle = newTitle.isNotEmpty ? newTitle : _currentTitle;
      _currentWeekdaysLabel = newWeekdays ?? _currentWeekdaysLabel;
      _currentThumbnailBytes = newThumbBytes;
      _steps = loadedSteps;
      _originalPlans = loadedPlans;
      _currentPage = 0;
      _wasModified = true;
    });

    await _loadArasaacPictograms();
  }

  Future<void> _loadArasaacPictograms() async {
    try {
      final fixedFutures = [
        _arasaacService.searchPictograms('reloj'),
        _arasaacService.searchPictograms('vídeo'),
      ];

      final bool needMainPicto =
          _currentThumbnailBytes == null && widget.mainImageUrl == null;
      final mainFuture = needMainPicto
          ? _arasaacService.searchPictograms(widget.taskKeyword)
          : Future.value(<ArasaacPictogram>[]);

      final planFutures = _originalPlans
          .map((plan) => (plan.thumbnailBytes == null &&
          plan.effectiveImageUrl == null)
          ? _arasaacService
          .searchPictograms(plan.keyword ?? plan.title.toLowerCase())
          : Future.value(<ArasaacPictogram>[]))
          .toList();

      final allSteps = [
        ..._steps,
        ..._originalPlans.expand((plan) => plan.steps),
      ];

      final stepFutures = allSteps
          .map((s) => s.resolvedImageUrl == null
          ? _arasaacService.searchPictograms(s.keyword)
          : Future.value(<ArasaacPictogram>[]))
          .toList();

      final results = await Future.wait([
        ...fixedFutures,
        mainFuture,
        ...planFutures,
        ...stepFutures,
      ]);

      if (!mounted) return;
      setState(() {
        if (results[0].isNotEmpty) _pictoReloj = results[0].first;
        if (results[1].isNotEmpty) _pictoVideo = results[1].first;
        if (needMainPicto && results[2].isNotEmpty) {
          _mainPictogram = results[2].first;
        }

        const int planOffset = 3;
        for (int i = 0; i < _originalPlans.length; i++) {
          final list = results[planOffset + i];
          if (list.isNotEmpty) {
            _originalPlans[i].resolvedPictogram = list.first;
          }
        }

        final int stepOffset = planOffset + _originalPlans.length;
        for (int i = 0; i < allSteps.length; i++) {
          final list = results[stepOffset + i];
          if (list.isNotEmpty) {
            allSteps[i].pictogram = list.first;
          }
        }
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    }
  }

  int get _completedCount => _steps.isEmpty
      ? (_isCompletedInApi ? 1 : 0)
      : _steps.where((s) => s.isCompleted).length;

  Future<bool> _syncCompletionWithApi(bool targetCompleted) async {
    if (widget.taskId == null || targetCompleted == _isCompletedInApi) {
      return true;
    }

    setState(() => _isUpdatingApi = true);
    final bool ok = await _taskManager.toggleTaskCompletion(
      widget.taskId!,
      completed: targetCompleted,
    );
    if (!mounted) return false;

    setState(() {
      _isUpdatingApi = false;
      if (ok) {
        _isCompletedInApi = targetCompleted;
      }
    });

    return ok;
  }

  void _persistActivePlanStepsIfNeeded() {
    if (widget.taskId == null || _activePlanIndex < 0) return;
    _taskManager.updateActiveAlternativeSteps(
      widget.taskId!,
      _steps
          .map(
            (s) => <String, dynamic>{
          'stepName': s.text,
          'isCompleted': s.isCompleted,
          if (s.link != null) 'link': s.link,
          if (s.resolvedImageUrl != null)
            'directImageUrl': s.resolvedImageUrl,
        },
      )
          .toList(),
    );
  }

  Future<void> _onToggleStep(TaskStepViewItem step) async {
    if (_isUpdatingApi) return;

    if (!_isInProgress) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Solo puedes cambiar el estado de los pasos mientras la tarea está en curso',
          ),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final bool previousValue = step.isCompleted;
    final bool nextValue = !previousValue;
    setState(() {
      step.isCompleted = nextValue;
      _wasModified = true;
    });
    _persistActivePlanStepsIfNeeded();

    if (nextValue) {
      await Sounds.playTaskCompleted();
      if (!mounted) return;
    }

    final bool allStepsCompleted =
        _steps.isNotEmpty && _steps.every((s) => s.isCompleted);

    if (allStepsCompleted && !_isCompletedInApi) {
      final emotionResult = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TaskFinishedEmotionPage(
            taskId: widget.taskId,
            taskTitle: _currentTitle,
          ),
        ),
      );
      if (!mounted) return;

      if (emotionResult != null && emotionResult['completed'] == true) {
        setState(() {
          _isCompletedInApi = true;
          _wasModified = true;
        });
        _volverAtras();
      } else {
        setState(() {
          step.isCompleted = previousValue;
        });
        _persistActivePlanStepsIfNeeded();
      }
      return;
    }

    if (!allStepsCompleted && _isCompletedInApi) {
      final bool synced = await _syncCompletionWithApi(false);
      if (!mounted) return;

      if (!synced) {
        setState(() {
          step.isCompleted = previousValue;
        });
        _persistActivePlanStepsIfNeeded();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _taskManager.lastError ??
                  'No se pudo guardar el estado en el servidor',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _onToggleWholeTaskWithoutSteps() async {
    if (_isUpdatingApi) return;

    if (!_isInProgress) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Solo puedes cambiar el estado mientras la tarea está en curso',
          ),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final bool target = !_isCompletedInApi;
    if (target) {
      await Sounds.playTaskCompleted();
      if (!mounted) return;

      final emotionResult = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TaskFinishedEmotionPage(
            taskId: widget.taskId,
            taskTitle: _currentTitle,
          ),
        ),
      );
      if (!mounted) return;

      if (emotionResult != null && emotionResult['completed'] == true) {
        setState(() {
          _isCompletedInApi = true;
          _wasModified = true;
        });
        _volverAtras();
      }
      return;
    }

    final bool synced = await _syncCompletionWithApi(false);
    if (!mounted) return;

    if (!synced) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _taskManager.lastError ?? 'No se pudo actualizar la tarea',
          ),
          backgroundColor: Colors.red,
        ),
      );
    } else {
      setState(() {
        _wasModified = true;
      });
    }
  }

  Future<void> _handleDeleteTap({
    bool allowFallbackApiDelete = false,
    bool allowFallbackVirtualDelete = false,
  }) async {
    if (_isUpdatingApi) return;

    if (!_confirmingDelete) {
      _deleteConfirmTimer?.cancel();
      setState(() => _confirmingDelete = true);
      _deleteConfirmTimer = Timer(const Duration(seconds: 4), () {
        if (mounted && _confirmingDelete) {
          setState(() => _confirmingDelete = false);
        }
      });
      return;
    }

    _deleteConfirmTimer?.cancel();
    setState(() {
      _confirmingDelete = false;
      _isUpdatingApi = true;
    });

    if (widget.onDeleteTask != null) {
      try {
        await widget.onDeleteTask!();
      } catch (_) {
        if (mounted) {
          setState(() => _isUpdatingApi = false);
        }
        return;
      }
      if (!mounted) return;
      Navigator.of(context).pop({'deleted': true});
      return;
    }

    if (allowFallbackVirtualDelete && widget.taskId != null) {
      final messenger = ScaffoldMessenger.of(context);
      final navigator = Navigator.of(context);
      final bool ok =
      await _professionalManager.deleteVirtualTask(widget.taskId!);
      if (!mounted) return;
      if (ok) {
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Tarea virtual eliminada correctamente'),
            backgroundColor: Colors.green,
          ),
        );
        navigator.pop({'deleted': true});
      } else {
        setState(() => _isUpdatingApi = false);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              _professionalManager.lastError ??
                  'No se pudo eliminar la tarea virtual',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    if (allowFallbackApiDelete && widget.taskId != null) {
      final messenger = ScaffoldMessenger.of(context);
      final navigator = Navigator.of(context);
      final bool ok = await _taskManager.deleteTask(widget.taskId!);
      if (!mounted) return;
      if (ok) {
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Tarea eliminada correctamente'),
            backgroundColor: Colors.green,
          ),
        );
        navigator.pop({'deleted': true});
      } else {
        setState(() => _isUpdatingApi = false);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              _taskManager.lastError ?? 'No se pudo eliminar la tarea',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    if (mounted) {
      setState(() => _isUpdatingApi = false);
    }
  }

  void _volverAtras() {
    _deleteConfirmTimer?.cancel();
    if (_confirmingDelete) {
      setState(() => _confirmingDelete = false);
    }
    Navigator.pop(context, {
      'completedSteps': _completedCount,
      'isCompletedInApi': _isCompletedInApi,
      'modified': _wasModified,
      'taskTitle': _currentTitle,
    });
  }

  void _reproducirAudioPaso(TaskStepViewItem step, int numeroPaso) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.volume_up, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(child: Text('$numeroPaso. ${step.text}')),
          ],
        ),
        backgroundColor: AppColors.primaryLilac,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _abrirEnlacePaso(TaskStepViewItem step, int numeroPaso) async {
    final String rawLink = (step.link ?? '').trim();
    if (rawLink.isEmpty) return;

    final String candidate =
    rawLink.contains('://') ? rawLink : 'https://$rawLink';
    final Uri? uri = Uri.tryParse(candidate);

    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      debugPrint('[TaskViewPage] Enlace inválido en paso $numeroPaso: "$rawLink"');
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('El enlace de este paso no es válido'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    String? lastError;
    for (final mode in const [
      LaunchMode.externalApplication,
      LaunchMode.inAppBrowserView,
      LaunchMode.platformDefault,
    ]) {
      try {
        final bool opened = await launchUrl(uri, mode: mode);
        if (opened) return;
        debugPrint('[TaskViewPage] launchUrl devolvió false ($mode) para $uri');
      } catch (e) {
        lastError = e.toString();
        debugPrint('[TaskViewPage] Error en launchUrl ($mode) para $uri: $e');
      }
    }

    await Clipboard.setData(ClipboardData(text: uri.toString()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.videocam_rounded, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                lastError != null
                    ? 'Error al abrir vídeo ($numeroPaso). Enlace copiado.'
                    : 'No se pudo abrir el vídeo del paso $numeroPaso. Enlace copiado.',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.orange,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _onCannotDoTask() async {
    if (_isUpdatingApi) return;

    final Set<int> persistedAttemptedIds = widget.taskId != null
        ? _taskManager.getAttemptedAlternativeVtIds(widget.taskId!)
        : const <int>{};
    final Set<String> persistedAttemptedTitles = widget.taskId != null
        ? _taskManager.getAttemptedAlternativeTitles(widget.taskId!)
        : const <String>{};

    // Filtramos siempre sobre `_originalPlans` (los planes de la tarea original)
    // excluyendo todos los que ya se hayan intentado (en esta sesión o antes).
    final List<int> remainingPlanIndices = [
      for (int i = 0; i < _originalPlans.length; i++)
        if (!_attemptedPlanIndices.contains(i) &&
            i != _activePlanIndex &&
            !(int.tryParse(_originalPlans[i].id ?? '') != null &&
                persistedAttemptedIds
                    .contains(int.parse(_originalPlans[i].id!))) &&
            !persistedAttemptedTitles
                .contains(_originalPlans[i].title.trim().toLowerCase()))
          i,
    ];

    if (remainingPlanIndices.isEmpty) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('No hay más planes alternativos'),
          content: Text(
            'Avisa a tu profesor para completar la tarea "${widget.taskTitle}".',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                'Entendido',
                style: TextStyle(
                  color: AppColors.primaryLilac,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      );
      return;
    }

    final List<AlternativeTaskItem> availableItems =
    remainingPlanIndices.map((planIdx) {
      final plan = _originalPlans[planIdx];
      final String? subtitle =
      (plan.durationLabel != null && plan.durationLabel!.trim().isNotEmpty)
          ? plan.durationLabel
          : (plan.steps.isNotEmpty ? '${plan.steps.length} pasos' : null);

      return AlternativeTaskItem(
        id: plan.id ?? 'plan_$planIdx',
        title: plan.title,
        subtitle: subtitle,
        imageUrl: plan.effectiveImageUrl,
        thumbnailBytes: plan.thumbnailBytes,
        rawData: {'planIndex': planIdx},
      );
    }).toList();

    final AlternativeTaskItem? selectedItem =
    await Navigator.push<AlternativeTaskItem>(
      context,
      MaterialPageRoute(
        builder: (_) => AlternativeTaskSelectionPage(
          tasks: availableItems,
        ),
      ),
    );

    if (!mounted || selectedItem == null) return;

    final int? chosenPlanIndex = selectedItem.rawData['planIndex'] is int
        ? selectedItem.rawData['planIndex'] as int
        : int.tryParse(selectedItem.rawData['planIndex']?.toString() ?? '');

    if (chosenPlanIndex == null ||
        chosenPlanIndex < 0 ||
        chosenPlanIndex >= _originalPlans.length) {
      return;
    }

    final AlternativePlanViewItem chosenPlan = _originalPlans[chosenPlanIndex];

    final List<TaskStepViewItem> replacementSteps = chosenPlan.steps.isNotEmpty
        ? chosenPlan.steps
        .map(
          (s) => TaskStepViewItem(
        text: s.text,
        keyword: s.keyword,
        link: s.link,
        isCompleted: false,
        pictogram: s.pictogram,
        directImageUrl: s.directImageUrl,
      ),
    )
        .toList()
        : <TaskStepViewItem>[];

    setState(() {
      _attemptedPlanIndices.add(chosenPlanIndex);
      _activePlanIndex = chosenPlanIndex;
      _currentTitle = chosenPlan.title;
      _currentThumbnailBytes = chosenPlan.thumbnailBytes;
      _steps = replacementSteps;
      _isCompletedInApi = false;
      _currentPage = 0;
      _wasModified = true;
    });

    if ((chosenPlan.thumbnailBytes == null &&
        chosenPlan.effectiveImageUrl == null) ||
        replacementSteps.any((s) => s.resolvedImageUrl == null)) {
      await _loadArasaacPictograms();
    }

    if (widget.taskId != null) {
      setState(() => _isUpdatingApi = true);
      final String? thumbBase64 = chosenPlan.thumbnailBytes != null
          ? base64Encode(chosenPlan.thumbnailBytes!)
          : null;
      final List serializedSteps = replacementSteps
          .map(
            (s) => <String, dynamic>{
          'stepName': s.text,
          'isCompleted': false,
          if (s.link != null) 'link': s.link,
          if (s.resolvedImageUrl != null)
            'directImageUrl': s.resolvedImageUrl,
        },
      )
          .toList();

      await _taskManager.replaceTaskWithAlternativePlan(
        widget.taskId!,
        alternativeVtId: int.tryParse(chosenPlan.id ?? ''),
        newTitle: chosenPlan.title,
        imageUrl: chosenPlan.effectiveImageUrl,
        thumbnailBytes: chosenPlan.thumbnailBytes,
        thumbnailBase64: thumbBase64,
        newSteps: serializedSteps,
      );
      if (mounted) {
        setState(() => _isUpdatingApi = false);
      }
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Tarea cambiada a: ${chosenPlan.title}'),
        backgroundColor: AppColors.primaryLilac,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int totalPages =
    _steps.isEmpty ? 1 : (_steps.length / _itemsPerPage).ceil();
    final int safePage = _currentPage.clamp(0, totalPages - 1);
    final int startIndex = safePage * _itemsPerPage;
    final int endIndex = (startIndex + _itemsPerPage > _steps.length)
        ? _steps.length
        : startIndex + _itemsPerPage;
    final List<TaskStepViewItem> pageSteps =
    _steps.isEmpty ? [] : _steps.sublist(startIndex, endIndex);

    final AlternativePlanViewItem? activePlan =
    (_activePlanIndex >= 0 && _activePlanIndex < _originalPlans.length)
        ? _originalPlans[_activePlanIndex]
        : null;

    final Uint8List? effectiveThumbnailBytes = activePlan != null
        ? (activePlan.thumbnailBytes ?? _currentThumbnailBytes)
        : _currentThumbnailBytes;

    final String? resolvedMainImage = activePlan != null
        ? (activePlan.effectiveImageUrl ??
        widget.mainImageUrl ??
        _mainPictogram?.imageUrl)
        : (widget.mainImageUrl ?? _mainPictogram?.imageUrl);

    final String sectionHeaderTitle = activePlan != null
        ? 'Plan alt. ${_activePlanIndex + 1}: ${activePlan.title}'
        : 'Pasos de tarea';

    final String? notice = _readOnlyNotice;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _volverAtras();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: const SeluvisAppBar(title: 'Vista de tarea'),
        body: SafeArea(
          child: Padding(
            padding:
            const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
            child: Column(
              children: [
                // 1. CABECERA SUPERIOR
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _volverAtras,
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.black, width: 2.8),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.arrow_back_rounded,
                            size: 30,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        _currentTitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w400,
                          color: Colors.black,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),

                const SizedBox(height: 4),

                // 2. MINIATURA O PICTOGRAMA PRINCIPAL
                if (effectiveThumbnailBytes != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.memory(
                      effectiveThumbnailBytes,
                      width: 96,
                      height: 96,
                      fit: BoxFit.cover,
                    ),
                  )
                else
                  ArasaacPictogramBox(
                    imageUrl: resolvedMainImage,
                    size: 96,
                    borderRadius: 16,
                    padding: 0,
                    backgroundColor: Colors.transparent,
                  ),

                const SizedBox(height: 6),

                // 3. RELOJ + FRANJA HORARIA + DURACIÓN / DÍAS
                if (widget.timeRange != null && widget.timeRange!.isNotEmpty)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_pictoReloj != null)
                        Image.network(
                          _pictoReloj!.imageUrl,
                          width: 34,
                          height: 34,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.access_time,
                            size: 30,
                            color: Colors.black87,
                          ),
                        )
                      else
                        const Icon(
                          Icons.access_time,
                          size: 30,
                          color: Colors.black87,
                        ),
                      const SizedBox(width: 8),
                      Text(
                        widget.timeRange!.replaceAll('\n', ''),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w400,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),

                if ((widget.durationLabel != null &&
                    widget.durationLabel!.isNotEmpty) ||
                    (_currentWeekdaysLabel != null &&
                        _currentWeekdaysLabel!.isNotEmpty)) ...[
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (widget.durationLabel != null &&
                          widget.durationLabel!.isNotEmpty)
                        'Duración: ${widget.durationLabel!}',
                      if (_currentWeekdaysLabel != null &&
                          _currentWeekdaysLabel!.isNotEmpty)
                        'Días: ${_currentWeekdaysLabel!}',
                    ].join(' · '),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                  ),
                ],

                if (notice != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.lock_clock,
                            size: 16, color: Colors.deepOrange),
                        const SizedBox(width: 6),
                        Text(
                          notice,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: Colors.deepOrange,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 10),

                // 4. CONTENEDOR GRIS DE "PASOS DE TAREA"
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.taskCardBg,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.softLilacPill,
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(14),
                              topRight: Radius.circular(14),
                            ),
                          ),
                          child: Row(
                            children: [
                              const SizedBox(width: 44),
                              Expanded(
                                child: Text(
                                  sectionHeaderTitle,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w400,
                                    color: Colors.black,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              InkWell(
                                onTap: () {
                                  final int firstVideoIndex =
                                  _steps.indexWhere((s) => s.hasLink);
                                  if (firstVideoIndex >= 0) {
                                    _abrirEnlacePaso(
                                      _steps[firstVideoIndex],
                                      firstVideoIndex + 1,
                                    );
                                  } else {
                                    ScaffoldMessenger.of(context)
                                        .hideCurrentSnackBar();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Esta tarea no tiene vídeos asociados',
                                        ),
                                        duration: Duration(seconds: 2),
                                      ),
                                    );
                                  }
                                },
                                child: SizedBox(
                                  width: 44,
                                  height: 32,
                                  child: _pictoVideo != null
                                      ? Image.network(
                                    _pictoVideo!.imageUrl,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, __, ___) =>
                                        Container(
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF3F51B5),
                                            borderRadius:
                                            BorderRadius.circular(4),
                                          ),
                                          child: const Icon(
                                            Icons.play_arrow,
                                            color: Colors.white,
                                          ),
                                        ),
                                  )
                                      : Container(
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF3F51B5),
                                      borderRadius:
                                      BorderRadius.circular(4),
                                    ),
                                    child: const Icon(
                                      Icons.play_arrow,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: _isLoading
                              ? Center(
                            child: CircularProgressIndicator(
                                color: AppColors.primaryLilac),
                          )
                              : _steps.isEmpty
                              ? Center(
                            child: Column(
                              mainAxisAlignment:
                              MainAxisAlignment.center,
                              children: [
                                const Text(
                                  'Esta tarea no tiene pasos definidos',
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: Colors.black54,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                if (!widget.hideBottomActionButton) ...[
                                  ElevatedButton.icon(
                                    onPressed: _isUpdatingApi
                                        ? null
                                        : _onToggleWholeTaskWithoutSteps,
                                    icon: Icon(
                                      _isCompletedInApi
                                          ? Icons.check_circle
                                          : Icons
                                          .check_circle_outline,
                                    ),
                                    label: Text(
                                      _isCompletedInApi
                                          ? 'Tarea completada'
                                          : 'Marcar como completada',
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _isCompletedInApi
                                          ? AppColors.completedGreen
                                          : (_isInProgress
                                          ? AppColors.primaryLilac
                                          : Colors.grey),
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                        BorderRadius.circular(16),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          )
                              : Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14.0, vertical: 6.0),
                            child: Column(
                              mainAxisAlignment:
                              MainAxisAlignment.spaceEvenly,
                              children: List.generate(
                                pageSteps.length,
                                    (index) {
                                  final globalIndex =
                                      startIndex + index;
                                  return _buildStepRow(
                                    step: pageSteps[index],
                                    stepNumber: globalIndex + 1,
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                        if (_steps.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(
                                bottom: 10.0, top: 4.0),
                            child: PillPagination(
                              currentPage: safePage,
                              totalPages: totalPages,
                              onPrevious: () =>
                                  setState(() => _currentPage = safePage - 1),
                              onNext: () =>
                                  setState(() => _currentPage = safePage + 1),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                // 5. BOTONES INFERIORES
                if (!widget.hideBottomActionButton) ...[
                  const SizedBox(height: 12),
                  if (widget.isVirtualTaskManagement)
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: ElevatedButton.icon(
                              onPressed: _isUpdatingApi ||
                                  (widget.onEditTask == null &&
                                      widget.taskId == null)
                                  ? null
                                  : () async {
                                _deleteConfirmTimer?.cancel();
                                if (_confirmingDelete) {
                                  setState(
                                          () => _confirmingDelete = false);
                                }
                                setState(() => _isUpdatingApi = true);
                                if (widget.onEditTask != null) {
                                  await widget.onEditTask!();
                                } else {
                                  final edited =
                                  await Navigator.push<bool>(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          EditVirtualTaskPage(
                                            virtualTaskId: widget.taskId!,
                                            initialTaskData: {
                                              'title': _currentTitle,
                                              'weekdays':
                                              _currentWeekdaysLabel,
                                            },
                                          ),
                                    ),
                                  );
                                  if (edited == true) {
                                    await _reloadVirtualTaskFromApi();
                                  }
                                }
                                if (mounted) {
                                  setState(
                                          () => _isUpdatingApi = false);
                                }
                              },
                              icon: const Icon(Icons.edit_outlined, size: 20),
                              label: const Text(
                                'Modificar',
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w500),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryLilac,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: ElevatedButton.icon(
                              onPressed: _isUpdatingApi ||
                                  (widget.onDeleteTask == null &&
                                      widget.taskId == null)
                                  ? null
                                  : () => _handleDeleteTap(
                                  allowFallbackVirtualDelete: true),
                              icon: Icon(
                                _confirmingDelete
                                    ? Icons.delete_forever_rounded
                                    : Icons.delete_outline,
                                size: 20,
                              ),
                              label: Text(
                                _confirmingDelete
                                    ? 'Pulsa otra vez'
                                    : 'Eliminar',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.w500),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _confirmingDelete
                                    ? const Color(0xFFD32F2F)
                                    : Colors.red.shade600,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  else if (widget.showStudentAssignedActions)
                    Column(
                      children: [
                        if (_isInProgress) ...[
                          SizedBox(
                            width: 310,
                            height: 48,
                            child: ElevatedButton(
                              onPressed:
                              _isUpdatingApi ? null : _onCannotDoTask,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryLilac,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: const Text(
                                'No puedo hacer esta tarea',
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        SizedBox(
                          width: 310,
                          height: 48,
                          child: ElevatedButton.icon(
                            onPressed: _isUpdatingApi
                                ? null
                                : () => _handleDeleteTap(
                                allowFallbackApiDelete: true),
                            icon: Icon(
                              _confirmingDelete
                                  ? Icons.delete_forever_rounded
                                  : Icons.delete_outline,
                              size: 22,
                            ),
                            label: Text(
                              _confirmingDelete
                                  ? 'Pulsa otra vez para eliminar'
                                  : 'Eliminar tarea',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w500),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _confirmingDelete
                                  ? const Color(0xFFD32F2F)
                                  : Colors.red.shade600,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    SizedBox(
                      width: 310,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _isUpdatingApi ? null : _onCannotDoTask,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryLilac,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text(
                          'No puedo hacer esta tarea',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w400,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepRow({
    required TaskStepViewItem step,
    required int stepNumber,
  }) {
    final bool editable = _isInProgress;

    return Row(
      children: [
        GestureDetector(
          onTap: () => _onToggleStep(step),
          child: Opacity(
            opacity: editable ? 1.0 : 0.45,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: editable ? Colors.black : Colors.black54,
                        width: 2.2,
                      ),
                    ),
                  ),
                  if (step.isCompleted)
                    const Positioned(
                      top: -4,
                      child: Icon(
                        Icons.check_rounded,
                        size: 46,
                        color: AppColors.completedGreen,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        ArasaacPictogramBox(
          imageUrl: step.resolvedImageUrl,
          size: 62,
          borderRadius: 12,
          padding: 0,
          backgroundColor: Colors.transparent,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '$stepNumber. ${step.text}',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: Colors.black87,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (step.hasLink) ...[
          const SizedBox(width: 6),
          Semantics(
            button: true,
            label: 'Abrir vídeo o enlace del paso $stepNumber',
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => _abrirEnlacePaso(step, stepNumber),
              child: Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: Color(0xFF3F51B5),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    Icons.videocam_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(width: 6),
        InkWell(
          customBorder: const CircleBorder(),
          onTap: () => _reproducirAudioPaso(step, stepNumber),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primaryLilac,
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(
                Icons.volume_up_outlined,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        ),
      ],
    );
  }
}