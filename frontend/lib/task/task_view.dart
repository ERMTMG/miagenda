import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../api/student_task_manager.dart';
import '../components/app_colors.dart';
import '../components/custom_app_bar.dart';
import '../components/pill_pagination.dart';
import '../components/arasaac_pictogram_box.dart';
import 'dart:convert';
import '../api/professional_manager.dart';
import 'editar_tarea_virtual.dart';
import '../components/sounds.dart';

class TaskStepViewItem {
  final String text;
  final String keyword;
  bool isCompleted;
  ArasaacPictogram? pictogram;
  String? directImageUrl;

  TaskStepViewItem({
    required this.text,
    required this.keyword,
    this.isCompleted = false,
    this.pictogram,
    this.directImageUrl,
  });

  String? get resolvedImageUrl => directImageUrl ?? pictogram?.imageUrl;
}

class AlternativePlanViewItem {
  final String title;
  final String? keyword;
  final String? directImageUrl;
  final List<TaskStepViewItem> steps;

  AlternativePlanViewItem({
    required this.title,
    this.keyword,
    this.directImageUrl,
    required this.steps,
  });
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
  });

  @override
  State<TaskViewPage> createState() => _TaskViewPageState();
}

class _TaskViewPageState extends State<TaskViewPage> {
  final ArasaacService _arasaacService = ArasaacService();
  final StudentTaskManager _taskManager = StudentTaskManager();

  ArasaacPictogram? _mainPictogram;
  ArasaacPictogram? _pictoReloj;
  ArasaacPictogram? _pictoVideo;

  late List<TaskStepViewItem> _steps;
  late List<AlternativePlanViewItem> _plans;
  late bool _isCompletedInApi;

  int _activePlanIndex = -1;
  bool _isLoading = true;
  bool _isUpdatingApi = false;
  int _currentPage = 0;
  static const int _itemsPerPage = 3;

  bool _confirmingDelete = false;
  Timer? _deleteConfirmTimer;

  /// Solo editable si la hora actual está dentro de la franja [beginDateTime, endDateTime].
  bool get _isInProgress {
    if (widget.beginDateTime == null || widget.endDateTime == null) {
      return false;
    }
    final now = DateTime.now();
    return !now.isBefore(widget.beginDateTime!) &&
        !now.isAfter(widget.endDateTime!);
  }

  String? get _readOnlyNotice {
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

  final ProfessionalManager _professionalManager = ProfessionalManager();
  late String _currentTitle;
  String? _currentWeekdaysLabel;
  Uint8List? _currentThumbnailBytes;
  bool _wasModified = false;

  @override
  void initState() {
    super.initState();
    _isCompletedInApi = widget.initialIsCompletedInApi;
    _currentTitle = widget.taskTitle;
    _currentWeekdaysLabel = widget.weekdaysLabel;
    _currentThumbnailBytes = widget.mainThumbnailBytes;
    _steps = [];
    _plans = widget.alternativePlans ?? [];
    _initializeData();
  }

  Future<void> _reloadVirtualTaskFromApi() async {
    if (widget.taskId == null) return;
    final details = await _professionalManager.getVirtualTaskDetails(
      widget.taskId!,
    );
    if (!mounted || details is! Map) return;

    final String newTitle =
    (details['title'] ?? _currentTitle).toString().trim();
    final String? newWeekdays = details['weekdays']?.toString();

    Uint8List? newThumbBytes = _currentThumbnailBytes;
    if (details.containsKey('thumbnail')) {
      final rawThumb = details['thumbnail'];
      if (rawThumb == null || rawThumb.toString().isEmpty) {
        newThumbBytes = null;
      } else if (rawThumb is String) {
        try {
          newThumbBytes = base64Decode(rawThumb);
        } catch (_) {}
      }
    }

    final List<TaskStepViewItem> loadedSteps = [];
    if (details['steps'] is List) {
      for (final s in details['steps']) {
        if (s is Map) {
          final String text =
          (s['stepName'] ?? s['step'] ?? s['name'] ?? 'Paso').toString();
          final String? pictoId =
          (s['pictogramId'] ?? s['pictogram'])?.toString();
          loadedSteps.add(
            TaskStepViewItem(
              text: text,
              keyword: text.toLowerCase(),
              directImageUrl: (pictoId != null && pictoId.isNotEmpty)
                  ? 'https://static.arasaac.org/pictograms/$pictoId/${pictoId}_300.png'
                  : null,
            ),
          );
        }
      }
    }

    setState(() {
      _currentTitle = newTitle.isNotEmpty ? newTitle : _currentTitle;
      _currentWeekdaysLabel = newWeekdays ?? _currentWeekdaysLabel;
      _currentThumbnailBytes = newThumbBytes;
      _steps = loadedSteps;
      _currentPage = 0;
      _wasModified = true;
    });
  }

  @override
  void dispose() {
    _deleteConfirmTimer?.cancel();
    super.dispose();
  }

  Future<void> _initializeData() async {
    if (widget.initialSteps != null && widget.initialSteps!.isNotEmpty) {
      _steps = widget.initialSteps!;
      if (_isCompletedInApi) {
        for (final step in _steps) {
          step.isCompleted = true;
        }
      }
    } else if (widget.taskId != null) {
      final bool ok = await _taskManager.getTaskDetails(widget.taskId!);
      if (ok && _taskManager.tareaActual['steps'] is List) {
        final List rawSteps = _taskManager.tareaActual['steps'];
        _steps = rawSteps.map((s) {
          final String text =
          s is Map ? (s['step'] ?? 'Paso').toString() : s.toString();
          return TaskStepViewItem(
            text: text,
            keyword: text.toLowerCase(),
            isCompleted: _isCompletedInApi,
          );
        }).toList();
      }
    }

    await _loadArasaacPictograms();
  }

  Future<void> _loadArasaacPictograms() async {
    try {
      final fixedFutures = [
        _arasaacService.searchPictograms('reloj'),
        _arasaacService.searchPictograms('vídeo'),
      ];

      final bool needMainPicto =
          widget.mainThumbnailBytes == null && widget.mainImageUrl == null;
      final mainFuture = needMainPicto
          ? _arasaacService.searchPictograms(widget.taskKeyword)
          : Future.value(<ArasaacPictogram>[]);

      final allSteps = [
        ..._steps,
        ..._plans.expand((plan) => plan.steps),
      ];

      final stepFutures = allSteps
          .map((s) => s.resolvedImageUrl == null
          ? _arasaacService.searchPictograms(s.keyword)
          : Future.value(<ArasaacPictogram>[]))
          .toList();

      final results =
      await Future.wait([...fixedFutures, mainFuture, ...stepFutures]);

      if (!mounted) return;
      setState(() {
        if (results[0].isNotEmpty) _pictoReloj = results[0].first;
        if (results[1].isNotEmpty) _pictoVideo = results[1].first;
        if (needMainPicto && results[2].isNotEmpty) {
          _mainPictogram = results[2].first;
        }

        for (int i = 0; i < allSteps.length; i++) {
          final list = results[3 + i];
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
    final bool ok = await _taskManager.toggleTaskCompletion(widget.taskId!);
    if (!mounted) return false;

    setState(() {
      _isUpdatingApi = false;
      if (ok) {
        _isCompletedInApi = targetCompleted;
      }
    });

    return ok;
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
    });

    if (nextValue) {
      await Sounds.playTaskCompleted();
      if (!mounted) return;
    }

    final bool allStepsCompleted =
        _steps.isNotEmpty && _steps.every((s) => s.isCompleted);

    if (allStepsCompleted != _isCompletedInApi) {
      final bool synced = await _syncCompletionWithApi(allStepsCompleted);
      if (!mounted) return;

      if (!synced) {
        setState(() {
          step.isCompleted = previousValue;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _taskManager.lastError ??
                  'No se pudo guardar el estado en el servidor',
            ),
            backgroundColor: Colors.red,
          ),
        );
      } else if (allStepsCompleted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('¡Tarea completada!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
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
    }

    final bool synced = await _syncCompletionWithApi(target);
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
    } else if (target) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('¡Tarea completada!'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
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

  void _onCannotDoTask() {
    final int nextPlanIndex = _activePlanIndex + 1;

    if (nextPlanIndex < _plans.length) {
      final nextPlan = _plans[nextPlanIndex];
      setState(() {
        _activePlanIndex = nextPlanIndex;
        _steps = nextPlan.steps.isNotEmpty
            ? nextPlan.steps
            : [
          TaskStepViewItem(
            text: nextPlan.title,
            keyword: nextPlan.keyword ?? nextPlan.title.toLowerCase(),
            directImageUrl: nextPlan.directImageUrl,
          ),
        ];
        _currentPage = 0;
      });

      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Plan alternativo ${nextPlanIndex + 1}: ${nextPlan.title}',
          ),
          backgroundColor: AppColors.primaryLilac,
          duration: const Duration(seconds: 2),
        ),
      );
    } else {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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
    }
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

    final String? resolvedMainImage = _activePlanIndex >= 0 &&
        _plans[_activePlanIndex].directImageUrl != null
        ? _plans[_activePlanIndex].directImageUrl
        : (widget.mainImageUrl ?? _mainPictogram?.imageUrl);

    final String sectionHeaderTitle = _activePlanIndex >= 0
        ? 'Plan alt. ${_activePlanIndex + 1}: ${_plans[_activePlanIndex].title}'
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
                        _activePlanIndex >= 0
                            ? _plans[_activePlanIndex].title
                            : widget.taskTitle,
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
                if (_activePlanIndex < 0 && widget.mainThumbnailBytes != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.memory(
                      widget.mainThumbnailBytes!,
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
                    (widget.weekdaysLabel != null &&
                        widget.weekdaysLabel!.isNotEmpty)) ...[
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (widget.durationLabel != null &&
                          widget.durationLabel!.isNotEmpty)
                        'Duración: ${widget.durationLabel!}',
                      if (widget.weekdaysLabel != null &&
                          widget.weekdaysLabel!.isNotEmpty)
                        'Días: ${widget.weekdaysLabel!}',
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
                      color: Colors.orange.withOpacity(0.16),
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
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                          'Reproduciendo vídeo explicativo...'),
                                      duration: Duration(seconds: 1),
                                    ),
                                  );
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
                                          : Icons.check_circle_outline,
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

                // 5. BOTONES INFERIORES (ocultos cuando hideBottomActionButton es true)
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
                              onPressed: _onCannotDoTask,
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
                        onPressed: _onCannotDoTask,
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