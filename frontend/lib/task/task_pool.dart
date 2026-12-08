import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../api/arasaac_service.dart';
import '../api/student_task_manager.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../components/user_accesibility_info.dart';
import '../api/professional_manager.dart';
import 'task_view.dart';

class TaskPoolPage extends StatefulWidget {
  final List? tasks;
  final String userRole;
  final int? studentId;
  final String? studentName;
  final int? classId;
  final String? className;
  final DateTime? forDay;
  final ValueChanged? onSelectTask;
  final VoidCallback? onCreateTaskTap;

  const TaskPoolPage({
    super.key,
    this.tasks,
    this.userRole = 'student',
    this.studentId,
    this.studentName,
    this.classId,
    this.className,
    this.forDay,
    this.onSelectTask,
    this.onCreateTaskTap,
  });

  @override
  State<TaskPoolPage> createState() => _TaskPoolPageState();
}

class _TaskPoolPageState extends State<TaskPoolPage> {
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();
  final ArasaacService _arasaacService = ArasaacService();
  final StudentTaskManager _taskManager = StudentTaskManager();
  final ProfessionalManager _professionalManager = ProfessionalManager();

  static const String _handDownAssetPath = 'imgs/mano_abajo.png';

  static final List _sampleTasks = [
    {
      'id': 99901,
      'title': 'Lavarse las manos',
      'timeRange': '09:00-09:15',
      'completedSteps': 2,
      'totalSteps': 4,
      'steps': [
        {'stepName': 'Abrir el grifo'},
        {'stepName': 'Echar jabón'},
        {'stepName': 'Frotar bien'},
        {'stepName': 'Secarse con la toalla'},
      ],
    },
  ];

  ArasaacPictogram? _defaultDrawPictogram;
  List _allTasks = [];
  bool _isLoading = false;
  late DateTime _selectedDay;
  int _currentPage = 1;
  static const int _itemsPerPage = 4;

  bool get _isTeacherOrTutor {
    final String role = widget.userRole.trim().toLowerCase();
    return role == 'teacher' ||
        role == 'professor' ||
        role == 'tutor' ||
        role == 'tutors' ||
        role == 'guardian' ||
        role == 'parent' ||
        role == 'family' ||
        role == 'familiar' ||
        role == 'professional' ||
        role == 'profesor' ||
        role == 'profesor/tutor' ||
        role == 'mentor';
  }

  @override
  void initState() {
    super.initState();
    _selectedDay = widget.forDay ?? DateTime.now();
    _loadDefaultPictogram();
    _loadVirtualTasks();
  }

  Future<void> _loadVirtualTasks() async {
    if (widget.tasks != null && widget.tasks!.isNotEmpty) {
      setState(() {
        _allTasks = widget.tasks!
            .whereType()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _currentPage = 1;
      });
      return;
    }

    setState(() => _isLoading = true);

    final List tasks;
    if (widget.studentId != null) {
      tasks = await _professionalManager.getStudentVirtualTasks(
        studentId: widget.studentId!,
      );
    } else if (widget.classId != null) {
      tasks = await _professionalManager.getClassVirtualTasks(
        classId: widget.classId!,
      );
    } else if (!_isTeacherOrTutor) {
      tasks = await _taskManager.getStudentVirtualTasksPool(
        forDay: _selectedDay,
      );
    } else {
      tasks = [];
    }

    if (!mounted) return;
    final bool isManagementView =
        _isTeacherOrTutor || widget.studentId != null || widget.classId != null;

    setState(() {
      _allTasks = tasks.isNotEmpty
          ? tasks
          : (isManagementView ? [] : List.from(_sampleTasks));
      _currentPage = 1;
      _isLoading = false;
    });
  }

  Future<void> _loadDefaultPictogram() async {
    try {
      final results = await _arasaacService.searchPictograms('dibujar');
      if (!mounted) return;
      if (results.isNotEmpty) {
        setState(() {
          _defaultDrawPictogram = results.first;
        });
      }
    } catch (_) {}
  }

  int get _totalPages {
    if (_allTasks.isEmpty) return 1;
    return (_allTasks.length / _itemsPerPage).ceil();
  }

  List get _currentPageTasks {
    if (_allTasks.isEmpty) return [];
    final int startIndex = (_currentPage - 1) * _itemsPerPage;
    if (startIndex >= _allTasks.length) return [];
    final int endIndex = (startIndex + _itemsPerPage).clamp(0, _allTasks.length);
    return _allTasks.sublist(startIndex, endIndex);
  }

  Future<void> _openTaskInformation(Map<String, dynamic> task) async {
    HapticFeedback.selectionClick();

    final int? vtId = int.tryParse(
      (task['id'] ?? task['vt_id'] ?? '').toString(),
    );
    final bool isStudentPool = !_isTeacherOrTutor &&
        widget.studentId == null &&
        widget.classId == null;

    Map<String, dynamic> mergedTask = Map<String, dynamic>.from(task);
    if (vtId != null && vtId != 99901) {
      final details = isStudentPool
          ? await _taskManager.getStudentVirtualTaskPoolDetails(vtId)
          : await _professionalManager.getVirtualTaskDetails(vtId);
      if (details != null) {
        mergedTask = {
          ...mergedTask,
          ...details,
        };
      }
    }

    if (!mounted) return;

    final String title = _resolveTaskTitle(mergedTask);
    final Uint8List? thumbBytes = _decodeThumbnail(mergedTask);
    final String timeRange = _resolveTimeRange(mergedTask);
    final String? durationStr = mergedTask['duration']?.toString();
    final String? weekdaysStr =
    (mergedTask['weekdays'] ?? mergedTask['routine_weekdays'])?.toString();

    final List<TaskStepViewItem> parsedSteps = [];
    if (mergedTask['steps'] is List) {
      for (final rawStep in (mergedTask['steps'] as List)) {
        if (rawStep is Map) {
          final stepMap = Map<String, dynamic>.from(rawStep);
          final String stepName = (stepMap['stepName'] ??
              stepMap['step'] ??
              stepMap['text'] ??
              stepMap['title'] ??
              'Paso')
              .toString();
          final String? picId =
          (stepMap['pictogramId'] ?? stepMap['pictogram_id'])?.toString();
          parsedSteps.add(
            TaskStepViewItem(
              text: stepName,
              keyword: stepName.toLowerCase(),
              directImageUrl: (picId != null && picId.isNotEmpty)
                  ? 'https://static.arasaac.org/pictograms/$picId/${picId}_500.png'
                  : null,
            ),
          );
        }
      }
    }

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TaskViewPage(
          taskId: vtId,
          taskTitle: title,
          taskKeyword: title.toLowerCase(),
          timeRange: timeRange.isNotEmpty ? timeRange : null,
          mainThumbnailBytes: thumbBytes,
          initialSteps: parsedSteps.isNotEmpty ? parsedSteps : null,
          totalStepsCount: parsedSteps.length,
          weekdaysLabel: weekdaysStr,
          durationLabel: durationStr,
          isVirtualTaskManagement: !isStudentPool,
          hideBottomActionButton: isStudentPool,
        ),
      ),
    );

    if (!mounted || result is! Map) return;

    if (result['deleted'] == true) {
      setState(() {
        _allTasks.removeWhere((t) {
          final id = int.tryParse((t['id'] ?? t['vt_id'] ?? '').toString());
          return id != null && id == vtId;
        });
        if (_currentPage > _totalPages) {
          _currentPage = _totalPages;
        }
      });
      await _loadVirtualTasks();
    } else if (result['modified'] == true) {
      await _loadVirtualTasks();
    }
  }

  Uint8List? _decodeThumbnail(Map<String, dynamic> task) {
    final dynamic raw = task['thumbnail'] ?? task['imageBytes'];
    if (raw == null) return null;
    if (raw is Uint8List) return raw;
    if (raw is String && raw.isNotEmpty) {
      try {
        final String clean = (raw.contains(',') ? raw.split(',').last : raw)
            .replaceAll(RegExp(r'\s+'), '');
        return base64Decode(base64.normalize(clean));
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  String _resolveTaskTitle(Map<String, dynamic> task) {
    final raw = task['title'] ?? task['name'];
    if (raw != null && raw.toString().trim().isNotEmpty) {
      return raw.toString().trim();
    }
    return 'Tarea';
  }

  String _resolveTimeRange(Map<String, dynamic> task) {
    if (task['timeRange'] != null && task['timeRange'].toString().isNotEmpty) {
      return task['timeRange'].toString();
    }
    final String? beginRaw =
    (task['beginTime'] ?? task['beginDateTime'])?.toString();
    final String? durationRaw = task['duration']?.toString();
    if (beginRaw != null && beginRaw.isNotEmpty) {
      try {
        final DateTime start = DateTime.parse(beginRaw).toLocal();
        final String startStr =
            '${start.hour}:${start.minute.toString().padLeft(2, '0')}';

        if (durationRaw != null && durationRaw.contains(':')) {
          final parts = durationRaw.split(':');
          final int addH = int.tryParse(parts[0]) ?? 0;
          final int addM = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
          final DateTime end = start.add(Duration(hours: addH, minutes: addM));
          final String endStr =
              '${end.hour}:${end.minute.toString().padLeft(2, '0')}';
          return '$startStr-$endStr';
        }
        return startStr;
      } catch (_) {}
    }
    return '';
  }

  String _resolveStepsText(Map<String, dynamic> task) {
    if (task['totalSteps'] == null && task['steps'] is! List) {
      return '';
    }
    final int total = (task['totalSteps'] as num?)?.toInt() ??
        (task['steps'] is List ? (task['steps'] as List).length : 0);
    if (total <= 0) return '';
    final int done = (task['completedSteps'] as num?)?.toInt() ?? total;
    return '$done/$total\npasos';
  }

  Future<void> _handleSelectTask(Map<String, dynamic> task) async {
    HapticFeedback.lightImpact();
    if (widget.onSelectTask != null) {
      widget.onSelectTask!(task);
      return;
    }

    final bool isStudentPool = !_isTeacherOrTutor &&
        widget.studentId == null &&
        widget.classId == null;

    if (!isStudentPool) {
      Navigator.pop(context, task);
      return;
    }

    final int? vtId = int.tryParse(
      (task['id'] ?? task['vt_id'] ?? '').toString(),
    );

    if (vtId == null || vtId == 99901) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Esta tarea de ejemplo no se puede añadir al horario'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final int? createdTaskId = await _taskManager.realizeVirtualTask(
      vtId,
      forDay: _selectedDay,
    );

    if (!mounted) return;

    if (createdTaskId == null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _taskManager.lastError ?? 'No se pudo añadir la tarea al horario',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Tarea "${_resolveTaskTitle(task)}" añadida a tu horario',
        ),
        backgroundColor: Colors.green,
      ),
    );

    navigator.pop(createdTaskId);
  }

  @override
  Widget build(BuildContext context) {
    final bool canGoPrev = _currentPage > 1;
    final bool canGoNext = _currentPage < _totalPages;
    final List visibleTasks = _currentPageTasks;

    return ListenableBuilder(
      listenable: _accessibilityInfo,
      builder: (context, _) {
        final Color bgColor = _accessibilityInfo.backgroundColor;
        final Color softPill = _accessibilityInfo.softPillColor;
        final Color cardBg = _accessibilityInfo.cardColor;
        final Color textCol = _accessibilityInfo.textColor;
        final Color taskTileBg = _accessibilityInfo.isDarkMode
            ? const Color(0xFF3A353D)
            : const Color(0xFFEAE5E3);
        final double btnScale = _accessibilityInfo.buttonScale.clamp(0.85, 1.2);

        return Scaffold(
          backgroundColor: bgColor,
          appBar: const SeluvisAppBar(
            title: 'Elegir tarea',
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14.0, 14.0, 14.0, 14.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                      decoration: BoxDecoration(
                        color: softPill,
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: Column(
                        children: [
                          Expanded(
                            child: _isLoading
                                ? const Center(
                              child: CircularProgressIndicator(),
                            )
                                : visibleTasks.isEmpty
                                ? Center(
                              child: Text(
                                _taskManager.lastError ??
                                    'No hay tareas disponibles',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 16,
                                  color: textCol,
                                ),
                              ),
                            )
                                : ListView.separated(
                              itemCount: visibleTasks.length,
                              separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                return _buildTaskCard(
                                  task: visibleTasks[index],
                                  tileColor: taskTileBg,
                                  textColor: textCol,
                                  btnScale: btnScale,
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 12),
                          Padding(
                            padding:
                            const EdgeInsets.symmetric(horizontal: 20.0),
                            child: Container(
                              constraints:
                              BoxConstraints(minHeight: 38 * btnScale),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: taskTileBg,
                                borderRadius: BorderRadius.circular(22),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                                children: [
                                  InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: canGoPrev
                                        ? () {
                                      HapticFeedback.selectionClick();
                                      setState(() => _currentPage--);
                                    }
                                        : null,
                                    child: Container(
                                      width: 44,
                                      height: 26,
                                      decoration: BoxDecoration(
                                        color: softPill,
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      alignment: Alignment.center,
                                      child: Icon(
                                        Icons.keyboard_double_arrow_left,
                                        size: 20,
                                        color: canGoPrev
                                            ? Colors.black
                                            : Colors.black38,
                                      ),
                                    ),
                                  ),
                                  Flexible(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8.0),
                                      child: Text(
                                        'Pág $_currentPage de $_totalPages',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w400,
                                          color: textCol,
                                        ),
                                      ),
                                    ),
                                  ),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: canGoNext
                                        ? () {
                                      HapticFeedback.selectionClick();
                                      setState(() => _currentPage++);
                                    }
                                        : null,
                                    child: Container(
                                      width: 44,
                                      height: 26,
                                      decoration: BoxDecoration(
                                        color: softPill,
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      alignment: Alignment.center,
                                      child: Icon(
                                        Icons.keyboard_double_arrow_right,
                                        size: 20,
                                        color: canGoNext
                                            ? Colors.black
                                            : Colors.black38,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: StandardBackButton(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: Container(
            color: cardBg,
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

  Widget _buildTaskActionTrailing({
    required Map<String, dynamic> task,
    required Color textColor,
    required double btnScale,
  }) {
    final double size = 50 * btnScale;

    if (_isTeacherOrTutor) {
      return InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _handleSelectTask(task),
        child: SizedBox(
          width: size,
          height: size,
          child: Padding(
            padding: const EdgeInsets.all(4.0),
            child: Image.asset(
              _handDownAssetPath,
              fit: BoxFit.contain,
              color: _accessibilityInfo.isDarkMode ? Colors.white : null,
              errorBuilder: (_, __, ___) => Icon(
                Icons.arrow_downward_rounded,
                size: 34,
                color: textColor,
              ),
            ),
          ),
        ),
      );
    }

    return InkWell(
      customBorder: const CircleBorder(),
      onTap: () => _handleSelectTask(task),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: textColor,
            width: 3.0,
          ),
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.add_rounded,
          size: 34,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildTaskCard({
    required Map<String, dynamic> task,
    required Color tileColor,
    required Color textColor,
    required double btnScale,
  }) {
    final String taskName = _resolveTaskTitle(task);
    final String timeRange = _resolveTimeRange(task);
    final String stepsText = _resolveStepsText(task);
    final Uint8List? thumbBytes = _decodeThumbnail(task);
    final String? imageUrl =
        task['imageUrl']?.toString() ?? _defaultDrawPictogram?.imageUrl;

    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () => _openTaskInformation(task),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: tileColor,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (timeRange.isNotEmpty) ...[
              SizedBox(
                width: 56,
                child: Text(
                  timeRange,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.15,
                    fontWeight: FontWeight.w400,
                    color: textColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Container(
              width: 78,
              height: 78,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: thumbBytes != null
                  ? ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.memory(
                  thumbBytes,
                  fit: BoxFit.contain,
                ),
              )
                  : imageUrl != null
                  ? ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.edit_outlined,
                    size: 42,
                    color: Colors.black87,
                  ),
                ),
              )
                  : const Icon(
                Icons.edit_outlined,
                size: 42,
                color: Colors.black87,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    taskName,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w400,
                      color: textColor,
                    ),
                  ),
                  if (stepsText.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      stepsText,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.15,
                        fontWeight: FontWeight.w400,
                        color: textColor,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            _buildTaskActionTrailing(
              task: task,
              textColor: textColor,
              btnScale: btnScale,
            ),
          ],
        ),
      ),
    );
  }
}