import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../api/student_task_manager.dart';
import '../components/app_colors.dart';
import '../components/arasaac_pictogram_box.dart';
import '../components/custom_app_bar.dart';
import '../components/pill_pagination.dart';
import '../components/schedule_switch_pill.dart';
import '../components/user_accesibility_info.dart';
import '../task/create_task_accesible.dart';
import '../task/task_pool.dart';
import '../task/task_view.dart';
import '../task/view_created_student_task.dart';
import 'daily_student_schedule.dart';

class WeeklyTaskItem {
  final int? id;
  final String title;
  final String keyword;
  final String startTime;
  final String endTime;
  final DateTime? beginDateTime;
  final DateTime? endDateTime;
  final bool isCreatedByCurrentUser;
  int completedSteps;
  final int totalSteps;
  bool isCompletedInApi;
  ArasaacPictogram? pictogram;
  String? directImageUrl;
  final Uint8List? thumbnailBytes;
  final List<TaskStepViewItem>? customSteps;
  final List<AlternativePlanViewItem>? alternativePlans;

  WeeklyTaskItem({
    this.id,
    required this.title,
    required this.keyword,
    required this.startTime,
    required this.endTime,
    this.beginDateTime,
    this.endDateTime,
    this.isCreatedByCurrentUser = false,
    this.completedSteps = 0,
    this.totalSteps = 1,
    this.isCompletedInApi = false,
    this.pictogram,
    this.directImageUrl,
    this.thumbnailBytes,
    this.customSteps,
    this.alternativePlans,
  });

  bool get isCompleted =>
      isCompletedInApi || (totalSteps > 0 && completedSteps >= totalSteps);

  bool get isInProgress {
    if (beginDateTime == null || endDateTime == null) return false;
    final now = DateTime.now();
    return !now.isBefore(beginDateTime!) && !now.isAfter(endDateTime!);
  }

  /// Solo editable si la creó el propio alumno y su hora de inicio aún no ha llegado
  bool get canEdit =>
      id != null &&
          isCreatedByCurrentUser &&
          beginDateTime != null &&
          beginDateTime!.isAfter(DateTime.now());

  String? get resolvedImageUrl => directImageUrl ?? pictogram?.imageUrl;
}

class WeeklyStudentSchedulePage extends StatefulWidget {
  const WeeklyStudentSchedulePage({super.key});

  @override
  State<WeeklyStudentSchedulePage> createState() =>
      _WeeklyStudentSchedulePageState();
}

class _WeeklyStudentSchedulePageState extends State<WeeklyStudentSchedulePage> {
  final ArasaacService _arasaacService = ArasaacService();
  final StudentTaskManager _taskManager = StudentTaskManager();
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();

  ArasaacPictogram? _pictoCalendario;
  ArasaacPictogram? _pictoSeleccionar;

  bool _isLoading = true;
  bool _hasChanges = false;
  Timer? _activeRefreshTimer;

  late final DateTime _today;
  late final List<DateTime> _weekDays;
  late DateTime _selectedDate;

  int _currentPage = 0;
  static const int _itemsPerPage = 3;

  final Map<String, List<WeeklyTaskItem>> _tasksByDay = {};

  final List<String> _dayInitials = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
  final List<String> _dayFullNames = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];
  final List<String> _monthNames = [
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre',
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _today = DateTime(now.year, now.month, now.day);
    _selectedDate = _today;

    final DateTime monday = _today.subtract(Duration(days: _today.weekday - 1));
    _weekDays = List.generate(7, (index) => monday.add(Duration(days: index)));

    _loadWeeklyTasks();
    _activeRefreshTimer = Timer.periodic(
      const Duration(seconds: 30),
          (_) {
        if (mounted) setState(() {});
      },
    );
  }

  @override
  void dispose() {
    _activeRefreshTimer?.cancel();
    super.dispose();
  }

  String _dateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _formatFullSpanishDate(DateTime date) {
    final String dayName = _dayFullNames[date.weekday - 1];
    final String monthName = _monthNames[date.month - 1];
    return '$dayName, ${date.day} de $monthName';
  }

  DateTime? _parseBeginDateTime(Map<String, dynamic> map) {
    final dynamic rawBegin = map['beginDateTime'] ??
        map['beginTime'] ??
        map['begin_datetime'] ??
        map['begin_time'] ??
        map['startDateTime'] ??
        map['start_time'];

    if (rawBegin == null) return null;
    if (rawBegin is int) {
      return DateTime.fromMillisecondsSinceEpoch(rawBegin).toLocal();
    }

    final String text = rawBegin.toString().trim();
    if (text.isEmpty) return null;
    return DateTime.tryParse(text)?.toLocal();
  }

  Future<void> _loadWeeklyTasks() async {
    setState(() => _isLoading = true);

    try {
      // 1. Pedimos todas las tareas hasta el domingo a las 23:59:59
      final DateTime sunday = _weekDays.last;
      final DateTime endOfWeek =
      DateTime(sunday.year, sunday.month, sunday.day, 23, 59, 59);
      final List<dynamic> apiTasks =
      await _taskManager.getTasks(until: endOfWeek.toUtc());

      // 2. Pictogramas fijos aislados
      try {
        final pictoResults = await Future.wait([
          _arasaacService.searchPictograms('calendario'),
          _arasaacService.searchPictograms('elegir'),
        ]);
        if (pictoResults[0].isNotEmpty) _pictoCalendario = pictoResults[0].first;
        if (pictoResults[1].isNotEmpty) {
          _pictoSeleccionar = pictoResults[1].first;
        }
      } catch (e) {
        debugPrint('[WEEKLY] Error cargando pictogramas fijos: $e');
      }

      final Set<String> validWeekKeys = _weekDays.map(_dateKey).toSet();
      final List weekMaps = [];

    for (final raw in apiTasks) {
    if (raw is! Map) continue;
    final map = Map<String, dynamic>.from(raw);

    final DateTime? beginDt = _parseBeginDateTime(map);
    if (beginDt == null) continue;

    if (!validWeekKeys.contains(_dateKey(beginDt))) {
    continue;
    }

    weekMaps.add(map);
    }

    // 3. Cargamos detalles, cadena de planes alternativos y overrides activos
    final List<WeeklyTaskItem> loadedWeeklyItems = await Future.wait(
    weekMaps.map((rawMap) async {
    final map = Map<String, dynamic>.from(rawMap);
    final int? taskId = int.tryParse(
    (map['id'] ?? map['taskId'] ?? map['task_id'] ?? '').toString(),
    );
    if (taskId != null) {
    final bool ok = await _taskManager.getTaskDetails(taskId);
    if (ok) {
    if (_taskManager.tareaActual['steps'] is List &&
    (_taskManager.tareaActual['steps'] as List).isNotEmpty) {
    map['steps'] = _taskManager.tareaActual['steps'];
    }
    if (_taskManager.tareaActual['alternativePlans'] is List &&
    (_taskManager.tareaActual['alternativePlans'] as List)
        .isNotEmpty) {
    map['alternativePlans'] =
    _taskManager.tareaActual['alternativePlans'];
    }
    map['originId'] ??= _taskManager.tareaActual['originId'];
    map['beginDateTime'] ??=
    _taskManager.tareaActual['beginDateTime'] ??
    _taskManager.tareaActual['beginTime'];
    map['duration'] ??= _taskManager.tareaActual['duration'];
    }
    }

    final int? originId =
    int.tryParse((map['originId'] ?? '').toString());
    if (originId != null) {
    final vtDetailsRaw =
    await _taskManager.getStudentVirtualTaskPoolDetails(originId);
    final Map<String, dynamic>? vtDetails = vtDetailsRaw is Map
    ? Map<String, dynamic>.from(vtDetailsRaw)
        : null;

    if (vtDetails != null &&
    (map['steps'] is! List || (map['steps'] as List).isEmpty) &&
    vtDetails['steps'] is List) {
    map['steps'] = vtDetails['steps'];
    }

    final altChain =
    await _taskManager.getStudentVirtualTaskAlternativeChain(
    originId,
    rootDetails: vtDetails,
    );
    if (altChain.isNotEmpty) {
    map['alternativePlans'] = altChain;
    }
    }

    if (taskId != null) {
    final activeOverride =
    _taskManager.getActiveAlternativeOverride(taskId);
    if (activeOverride != null) {
    map['title'] = activeOverride.title;
    map['steps'] = activeOverride.steps;
    if (activeOverride.thumbnailBytes != null) {
    map['thumbnail'] =
    base64Encode(activeOverride.thumbnailBytes!);
    } else if (activeOverride.imageUrl != null) {
    map['directImageUrl'] = activeOverride.imageUrl;
    }
    }
    }

    return _mapApiTaskToWeeklyItem(map);
    }),
    );

    // 4. Buscamos pictogramas ARASAAC para las tareas sin miniatura ni URL directa
    await Future.wait(
    loadedWeeklyItems.map((task) async {
    if (task.thumbnailBytes == null && task.directImageUrl == null) {
    try {
    final pictos =
    await _arasaacService.searchPictograms(task.keyword);
    if (pictos.isNotEmpty) {
    task.pictogram = pictos.first;
    }
    } catch (_) {}
    }
    }),
    );

    final Map<String, List<WeeklyTaskItem>> grouped = {
    for (final key in validWeekKeys) key: [],
    };

    for (final item in loadedWeeklyItems) {
    if (item.beginDateTime != null) {
    final String key = _dateKey(item.beginDateTime!);
    grouped.putIfAbsent(key, () => []).add(item);
    }
    }

    // Ordenamos las tareas de cada día cronológicamente
    for (final list in grouped.values) {
    list.sort((a, b) {
    final dtA = a.beginDateTime ?? DateTime(2100);
    final dtB = b.beginDateTime ?? DateTime(2100);
    return dtA.compareTo(dtB);
    });
    }

    if (!mounted) return;
    setState(() {
    _tasksByDay
    ..clear()
    ..addAll(grouped);
    _currentPage = 0;
    _isLoading = false;
    });
    } catch (e) {
    debugPrint('Error cargando horario semanal: $e');
    if (!mounted) return;
    setState(() => _isLoading = false);
    }
  }

  WeeklyTaskItem _mapApiTaskToWeeklyItem(Map<String, dynamic> map) {
    final int? id = int.tryParse(
      (map['id'] ?? map['taskId'] ?? map['task_id'] ?? '').toString(),
    );
    final String title =
    (map['title'] ?? map['name'] ?? 'Sin título').toString();

    final DateTime? beginDateTime = _parseBeginDateTime(map);

    DateTime? endDateTime;
    if (beginDateTime != null && map['duration'] != null) {
      final parts = map['duration'].toString().split(':');
      if (parts.length >= 2) {
        final int h = int.tryParse(parts[0]) ?? 0;
        final int m = int.tryParse(parts[1]) ?? 0;
        final int s = parts.length >= 3 ? (int.tryParse(parts[2]) ?? 0) : 0;
        endDateTime =
            beginDateTime.add(Duration(hours: h, minutes: m, seconds: s));
      }
    } else if (beginDateTime != null && map['durationMinutes'] != null) {
      final int? mins = int.tryParse(map['durationMinutes'].toString());
      if (mins != null && mins > 0) {
        endDateTime = beginDateTime.add(Duration(minutes: mins));
      }
    }

    final String startStr = beginDateTime != null
        ? '${beginDateTime.hour.toString().padLeft(2, '0')}:${beginDateTime.minute.toString().padLeft(2, '0')}'
        : '--:--';
    final String endStr = endDateTime != null
        ? '${endDateTime.hour.toString().padLeft(2, '0')}:${endDateTime.minute.toString().padLeft(2, '0')}'
        : startStr;

    final bool isCreatedByCurrentUser = map['originId'] == null;

    final List rawSteps = (map['steps'] is List) ? map['steps'] : [];
    final List<TaskStepViewItem> parsedSteps = rawSteps.isNotEmpty
        ? _parseStepsFromResult(rawSteps, title.toLowerCase())
        : [];

    final List rawAltPlans =
    (map['alternativePlans'] is List) ? map['alternativePlans'] : [];
    final List<AlternativePlanViewItem> parsedAltPlans = rawAltPlans.isNotEmpty
        ? _parseAlternativePlansFromResult(rawAltPlans, title.toLowerCase())
        : [];

    final bool isCompletedApi =
        map['completed'] == true || map['completed'] == 1;
    if (isCompletedApi) {
      for (final step in parsedSteps) {
        step.isCompleted = true;
      }
    }

    final int totalSteps = parsedSteps.isNotEmpty ? parsedSteps.length : 1;
    final int completedFromSteps =
        parsedSteps.where((s) => s.isCompleted).length;
    final int completedSteps = map['completedSteps'] is int
        ? map['completedSteps']
        : (isCompletedApi ? totalSteps : completedFromSteps);

    Uint8List? thumbBytes;
    final dynamic rawThumb = map['thumbnail'];
    if (rawThumb is String && rawThumb.isNotEmpty) {
      try {
        thumbBytes = base64Decode(rawThumb);
      } catch (_) {}
    } else if (rawThumb is Map && rawThumb['data'] is List) {
      thumbBytes = Uint8List.fromList(List<int>.from(rawThumb['data']));
    }

    return WeeklyTaskItem(
      id: id,
      title: title,
      keyword: title.toLowerCase(),
      startTime: startStr,
      endTime: endStr,
      beginDateTime: beginDateTime,
      endDateTime: endDateTime,
      isCreatedByCurrentUser: isCreatedByCurrentUser,
      completedSteps: completedSteps,
      totalSteps: totalSteps,
      isCompletedInApi: isCompletedApi,
      directImageUrl: map['directImageUrl']?.toString(),
      thumbnailBytes: thumbBytes,
      customSteps: parsedSteps.isNotEmpty ? parsedSteps : null,
      alternativePlans: parsedAltPlans.isNotEmpty ? parsedAltPlans : null,
    );
  }

  String? _formatDuration(Map<String, dynamic> taskMap) {
    if (taskMap['duration'] != null) {
      final String raw = taskMap['duration'].toString();
      final parts = raw.split(':');
      if (parts.length >= 2) {
        final int hours = int.tryParse(parts[0]) ?? 0;
        final int mins = int.tryParse(parts[1]) ?? 0;
        if (hours > 0 && mins > 0) return '${hours}h ${mins}m';
        if (hours > 0) return '${hours}h';
        if (mins > 0) return '${mins} min';
      }
      return raw;
    }

    if (taskMap['durationMinutes'] != null) {
      final int? mins = int.tryParse(taskMap['durationMinutes'].toString());
      if (mins != null && mins > 0) {
        final int h = mins ~/ 60;
        final int m = mins % 60;
        if (h > 0 && m > 0) return '${h}h ${m}m';
        if (h > 0) return '${h}h';
        return '$m min';
      }
    }
    return null;
  }

  List<TaskStepViewItem> _parseStepsFromResult(
      List rawSteps, String fallbackKeyword) {
    return rawSteps.map((step) {
      if (step is Map) {
        final String desc = (step['stepName'] ??
            step['step'] ??
            step['description'] ??
            step['text'] ??
            step['title'] ??
            step['name'] ??
            'Paso')
            .toString();
        final dynamic picId = step['pictogramId'] ?? step['pictogram_id'];
        final String? explicitUrl =
        (step['directImageUrl'] ?? step['imageUrl'])?.toString();

        return TaskStepViewItem(
          text: desc,
          keyword: desc.toLowerCase(),
          isCompleted: step['isCompleted'] == true,
          directImageUrl: (explicitUrl != null && explicitUrl.isNotEmpty)
              ? explicitUrl
              : ((picId != null && picId.toString().isNotEmpty)
              ? 'https://static.arasaac.org/pictograms/$picId/${picId}_500.png'
              : null),
        );
      }
      final String text = step.toString();
      return TaskStepViewItem(
        text: text,
        keyword: text.isNotEmpty ? text.toLowerCase() : fallbackKeyword,
      );
    }).toList();
  }

  List<AlternativePlanViewItem> _parseAlternativePlansFromResult(
      List rawPlans, String fallbackKeyword) {
    return rawPlans.map((plan) {
      if (plan is Map) {
        final String planName =
        (plan['name'] ?? plan['title'] ?? 'Plan alternativo').toString();
        final dynamic planPicId = plan['pictogramId'] ?? plan['pictogram_id'];
        final List rawPlanSteps = (plan['steps'] is List) ? plan['steps'] : [];
        final parsedPlanSteps =
        _parseStepsFromResult(rawPlanSteps, planName.toLowerCase());

        Uint8List? planThumbBytes;
        final dynamic rawThumb = plan['thumbnail'];
        if (rawThumb is String && rawThumb.isNotEmpty) {
          try {
            planThumbBytes = base64Decode(rawThumb);
          } catch (_) {}
        } else if (rawThumb is Map && rawThumb['data'] is List) {
          planThumbBytes = Uint8List.fromList(List<int>.from(rawThumb['data']));
        }

        return AlternativePlanViewItem(
          id: (plan['id'] ?? plan['vt_id'])?.toString(),
          title: planName,
          keyword: planName.toLowerCase(),
          directImageUrl: (planPicId != null && planPicId.toString().isNotEmpty)
              ? 'https://static.arasaac.org/pictograms/$planPicId/${planPicId}_500.png'
              : null,
          thumbnailBytes: planThumbBytes,
          durationLabel: _formatDuration(Map<String, dynamic>.from(plan)),
          steps: parsedPlanSteps,
        );
      }
      final String name = plan.toString();
      return AlternativePlanViewItem(
        title: name,
        keyword: name.toLowerCase(),
        steps: [
          TaskStepViewItem(
            text: name,
            keyword: fallbackKeyword,
          ),
        ],
      );
    }).toList();
  }

  void _volverAHorarioDiarioHoy() {
    final String todayLabel = _formatFullSpanishDate(_today);
    if (Navigator.canPop(context)) {
      Navigator.pop(context, _hasChanges);
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => StudentSchedulePage(dateLabel: todayLabel),
        ),
      );
    }
  }

  Future<void> _handleTaskTap(WeeklyTaskItem task) async {
    await _openWeeklyTaskDetail(task);
  }

  Future<void> _openWeeklyTaskDetail(WeeklyTaskItem task) async {
    final String formattedTimeRange = '${task.startTime}-${task.endTime}';

    // 1. Tarea creada por el propio alumno -> ViewCreatedStudentTaskPage
    if (task.isCreatedByCurrentUser) {
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ViewCreatedStudentTaskPage(
            taskData: {
              'id': task.id,
              'title': task.title,
              'timeRange': formattedTimeRange,
              'imageUrl': task.resolvedImageUrl,
              'imageBinary': task.thumbnailBytes,
              'beginDateTime': task.beginDateTime,
              'endDateTime': task.endDateTime,
              'isCompleted': task.isCompleted,
              'isInProgress': task.isInProgress,
              'isCreatedByCurrentUser': task.isCreatedByCurrentUser,
              'canEdit': task.canEdit,
              'steps': task.customSteps,
            },
          ),
        ),
      );

      if (result == true && mounted) {
        _hasChanges = true;
        await _loadWeeklyTasks();
      }
      return;
    }

    // 2. Tarea creada/asignada por otro -> TaskViewPage
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TaskViewPage(
          taskId: task.id,
          taskTitle: task.title,
          taskKeyword: task.keyword,
          timeRange: formattedTimeRange,
          beginDateTime: task.beginDateTime,
          endDateTime: task.endDateTime,
          mainImageUrl: task.resolvedImageUrl,
          mainThumbnailBytes: task.thumbnailBytes,
          initialSteps: task.customSteps,
          alternativePlans: task.alternativePlans,
          initialCompletedSteps: task.completedSteps,
          totalStepsCount: task.totalSteps,
          initialIsCompletedInApi: task.isCompletedInApi,
          showStudentAssignedActions: true,
          onDeleteTask: task.id == null
              ? null
              : () async {
            final ok = await _taskManager.deleteTask(task.id!);
            if (!mounted) return;
            if (ok) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Tarea eliminada correctamente'),
                  backgroundColor: Colors.green,
                ),
              );
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    _taskManager.lastError ??
                        'No se pudo eliminar la tarea',
                  ),
                  backgroundColor: Colors.red,
                ),
              );
              throw Exception('Delete failed');
            }
          },
        ),
      ),
    );

    if (result is Map &&
        (result['deleted'] == true ||
            result['modified'] == true ||
            result['completedSteps'] != task.completedSteps ||
            result['isCompletedInApi'] != task.isCompletedInApi) &&
        mounted) {
      _hasChanges = true;
      await _loadWeeklyTasks();
    }
  }

  Future<void> _openAddTask() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CreateTaskAccessiblePage(),
      ),
    );

    if (result == true && mounted) {
      _hasChanges = true;
      await _loadWeeklyTasks();
    }
  }

  Future<void> _openTaskPool() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const TaskPoolPage(userRole: 'student'),
      ),
    );

    if (result != null && mounted) {
      _hasChanges = true;
      await _loadWeeklyTasks();
    }
  }

  @override
  Widget build(BuildContext context) {
    final String selectedKey = _dateKey(_selectedDate);
    final List<WeeklyTaskItem> dayTasks = _tasksByDay[selectedKey] ?? [];

    final int totalPages =
    dayTasks.isEmpty ? 1 : (dayTasks.length / _itemsPerPage).ceil();
    final int safePage = _currentPage.clamp(0, totalPages - 1);
    final int startIndex = safePage * _itemsPerPage;
    final int endIndex = (startIndex + _itemsPerPage > dayTasks.length)
        ? dayTasks.length
        : startIndex + _itemsPerPage;
    final List<WeeklyTaskItem> pageTasks =
    dayTasks.isEmpty ? [] : dayTasks.sublist(startIndex, endIndex);

    return ListenableBuilder(
      listenable: _accessibilityInfo,
      builder: (context, _) {
        final Color bgColor = _accessibilityInfo.backgroundColor;
        final Color primary = _accessibilityInfo.primaryColor;
        final Color softPill = _accessibilityInfo.softPillColor;
        final Color cardBg = _accessibilityInfo.cardColor;
        final Color textCol = _accessibilityInfo.textColor;
        final Color secondaryTextCol = _accessibilityInfo.isDarkMode
            ? Colors.white70
            : Colors.black54;
        final Color dividerCol = _accessibilityInfo.isDarkMode
            ? Colors.white24
            : Colors.black38;
        final double btnScale = _accessibilityInfo.buttonScale.clamp(0.85, 1.25);

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              _volverAHorarioDiarioHoy();
            }
          },
          child: Scaffold(
            backgroundColor: bgColor,
            appBar: const SeluvisAppBar(title: 'Mi horario semanal'),
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16.0, vertical: 14.0),
                child: Column(
                  children: [
                    // 1. BOTÓN SUPERIOR "VER DÍA ACTUAL"
                    ScheduleSwitchPill(
                      label: 'VER DÍA ACTUAL',
                      pictogramUrl: _pictoCalendario?.imageUrl,
                      onTap: _volverAHorarioDiarioHoy,
                    ),
                    const SizedBox(height: 16),

                    // 2. SELECTOR SEMANAL DE 7 DÍAS (L .. D) RESPECTO A HOY
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 12),
                      decoration: BoxDecoration(
                        color: primary,
                        borderRadius: BorderRadius.circular(32),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(7, (index) {
                          final DateTime dayDate = _weekDays[index];
                          final bool isSelected =
                              _dateKey(dayDate) == _dateKey(_selectedDate);
                          final bool isToday =
                              _dateKey(dayDate) == _dateKey(_today);

                          return Expanded(
                            child: Padding(
                              padding:
                              const EdgeInsets.symmetric(horizontal: 3.0),
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedDate = dayDate;
                                    _currentPage = 0;
                                  });
                                },
                                child: Container(
                                  height: 68,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppColors.completedGreen
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(24),
                                    border: isToday && !isSelected
                                        ? Border.all(
                                        color: AppColors.completedGreen,
                                        width: 2.2)
                                        : null,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        _dayInitials[index],
                                        style: const TextStyle(
                                          fontSize: 19,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.black,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${dayDate.day}',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.black87,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // 3. CONTENEDOR PRINCIPAL DE AGENDA DEL DÍA SELECCIONADO
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Column(
                          children: [
                            // Cabecera con el nombre completo del día seleccionado
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 10),
                              decoration: BoxDecoration(
                                color: softPill,
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(24),
                                  topRight: Radius.circular(24),
                                ),
                              ),
                              child: Text(
                                _formatFullSpanishDate(_selectedDate),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.black,
                                ),
                              ),
                            ),

                            // Filas de tareas del día
                            Expanded(
                              child: _isLoading
                                  ? Center(
                                child: CircularProgressIndicator(
                                    color: primary),
                              )
                                  : pageTasks.isEmpty
                                  ? Center(
                                child: Text(
                                  'No hay tareas para este día',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: secondaryTextCol,
                                  ),
                                ),
                              )
                                  : Column(
                                children: List.generate(
                                  pageTasks.length,
                                      (index) => Expanded(
                                    child: _buildWeeklyTaskRow(
                                      pageTasks[index],
                                      textCol: textCol,
                                      secondaryTextCol:
                                      secondaryTextCol,
                                      dividerCol: dividerCol,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            // Barra inferior de paginación: "<< 1 de 2 >>"
                            Padding(
                              padding:
                              const EdgeInsets.symmetric(vertical: 10.0),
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

                    const SizedBox(height: 12),

                    // 4. BOTONES INFERIORES UNO ENCIMA DEL OTRO CON PICTOGRAMA A LA IZQUIERDA
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ElevatedButton(
                          onPressed: _openTaskPool,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: softPill,
                            foregroundColor: Colors.black87,
                            minimumSize: Size(double.infinity, 54 * btnScale),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                            elevation: 0,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (_pictoSeleccionar != null)
                                Image.network(
                                  _pictoSeleccionar!.imageUrl,
                                  width: 34,
                                  height: 34,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.playlist_add_check_rounded,
                                    color: Colors.black87,
                                    size: 28,
                                  ),
                                )
                              else
                                const Icon(
                                  Icons.playlist_add_check_rounded,
                                  color: Colors.black87,
                                  size: 28,
                                ),
                              const SizedBox(width: 12),
                              const Text(
                                'Seleccionar una tarea',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        ElevatedButton(
                          onPressed: _openAddTask,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primary,
                            foregroundColor: Colors.white,
                            minimumSize: Size(double.infinity, 54 * btnScale),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                            elevation: 0,
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_circle_outline,
                                color: Colors.white,
                                size: 30,
                              ),
                              SizedBox(width: 12),
                              Text(
                                'Añadir tarea',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildWeeklyTaskRow(
      WeeklyTaskItem task, {
        required Color textCol,
        required Color secondaryTextCol,
        required Color dividerCol,
      }) {
    final bool completed = task.isCompleted;
    final bool isActiveNow = task.isInProgress;
    final String stepsText =
    (task.customSteps == null || task.customSteps!.isEmpty)
        ? 'Sin pasos'
        : '${task.completedSteps}/${task.totalSteps} ${task.totalSteps == 1 ? 'paso' : 'pasos'}';

    // Si la tarea está activa lleva fondo verde claro, así que forzamos texto oscuro legible
    final Color rowTextColor = isActiveNow ? Colors.black : textCol;
    final Color rowSubTextColor =
    isActiveNow ? Colors.black87 : secondaryTextCol;

    return InkWell(
      onTap: () => _handleTaskTap(task),
      child: Container(
        decoration: BoxDecoration(
          color: isActiveNow ? const Color(0xFFC8E6C9) : Colors.transparent,
          border: isActiveNow
              ? Border.all(color: const Color(0xFF2E7D32), width: 3.0)
              : Border(
            bottom: BorderSide(color: dividerCol, width: 1.0),
          ),
        ),
        child: Row(
          children: [
            // Columna izquierda: Hora de inicio y Hora de fin
            Container(
              width: 88,
              height: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border(
                  right: BorderSide(
                    color: isActiveNow
                        ? const Color(0xFF2E7D32).withValues(alpha: 0.45)
                        : dividerCol,
                    width: 1.0,
                  ),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    task.startTime,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: rowTextColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    task.endTime,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: rowSubTextColor,
                    ),
                  ),
                ],
              ),
            ),

            // Contenido derecho: Miniatura / Pictograma + Título y pasos + Indicador
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                child: Row(
                  children: [
                    if (task.thumbnailBytes != null &&
                        task.thumbnailBytes!.isNotEmpty)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.memory(
                          task.thumbnailBytes!,
                          width: 64,
                          height: 64,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _buildEmptyTaskImage(),
                        ),
                      )
                    else if (task.resolvedImageUrl != null &&
                        task.resolvedImageUrl!.isNotEmpty)
                      ArasaacPictogramBox(
                        imageUrl: task.resolvedImageUrl,
                        size: 64,
                        borderRadius: 12,
                        padding: 0,
                        backgroundColor: Colors.transparent,
                      )
                    else
                      _buildEmptyTaskImage(),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            task.title,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w400,
                              color: rowTextColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            stepsText,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w400,
                              color: rowSubTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildWeeklyStatusIndicator(completed, rowTextColor),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyTaskImage() {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black26, width: 1.2),
      ),
      child: const Icon(
        Icons.image_not_supported_outlined,
        size: 28,
        color: Colors.black38,
      ),
    );
  }

  Widget _buildWeeklyStatusIndicator(bool completed, Color iconColor) {
    if (completed) {
      return Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFF4CAF50),
          border: Border.all(color: const Color(0xFF2E7D32), width: 2.0),
        ),
        child: const Center(
          child: Icon(
            Icons.check_rounded,
            size: 24,
            color: Colors.white,
          ),
        ),
      );
    }

    return SizedBox(
      width: 36,
      height: 36,
      child: Image.asset(
        'imgs/mano_abajo.png',
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => RotatedBox(
          quarterTurns: 2,
          child: Icon(
            Icons.pan_tool_alt_rounded,
            size: 30,
            color: iconColor,
          ),
        ),
      ),
    );
  }
}