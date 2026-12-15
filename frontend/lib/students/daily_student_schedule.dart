import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../api/student_task_manager.dart';
import '../components/arasaac_pictogram_box.dart';
import '../components/custom_app_bar.dart';
import '../components/pill_pagination.dart';
import '../components/schedule_switch_pill.dart';
import '../components/user_accesibility_info.dart';
import '../task/create_task_accesible.dart';
import '../task/modificar_tarea.dart';
import '../task/task_pool.dart';
import '../task/task_view.dart';
import '../task/view_created_student_task.dart';
import 'weekly_student_schedule.dart';

class StudentTaskItem {
  final int? id;
  final String title;
  final String keyword;
  final DateTime? beginDateTime;
  final bool isCreatedByCurrentUser;
  final String? timeRange;
  final String? startDateTimeLabel;
  final String? durationLabel;
  int completedSteps;
  final int totalSteps;
  ArasaacPictogram? pictogram;
  String? directImageUrl;
  final Uint8List? thumbnailBytes;
  final List? customSteps;
  final List? alternativePlans;
  final DateTime? endDateTime;
  bool isCompletedInApi;

  StudentTaskItem({
    this.id,
    required this.title,
    required this.keyword,
    this.beginDateTime,
    this.isCreatedByCurrentUser = false,
    this.timeRange,
    this.startDateTimeLabel,
    this.durationLabel,
    required this.completedSteps,
    required this.totalSteps,
    this.pictogram,
    this.directImageUrl,
    this.thumbnailBytes,
    this.customSteps,
    this.alternativePlans,
    this.endDateTime,
    this.isCompletedInApi = false,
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

class StudentSchedulePage extends StatefulWidget {
  final String? dateLabel;
  final VoidCallback? onViewWeekTap;

  const StudentSchedulePage({
    super.key,
    this.dateLabel,
    this.onViewWeekTap,
  });

  @override
  State<StudentSchedulePage> createState() => _StudentSchedulePageState();
}

class _StudentSchedulePageState extends State<StudentSchedulePage> {
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();
  final ArasaacService _arasaacService = ArasaacService();
  final StudentTaskManager _taskManager = StudentTaskManager();

  ArasaacPictogram? _pictoHoja;
  ArasaacPictogram? _pictoCalendario;
  ArasaacPictogram? _pictoReloj;
  ArasaacPictogram? _pictoSeleccionar;

  bool _isLoading = true;
  int _currentPage = 0;
  static const int _itemsPerPage = 3;

  List _tasks = [];

  String get _resolvedDateLabel {
    if (widget.dateLabel != null && widget.dateLabel!.isNotEmpty) {
      return widget.dateLabel!;
    }
    const dayNames = [
      'Lunes',
      'Martes',
      'Miércoles',
      'Jueves',
      'Viernes',
      'Sábado',
      'Domingo',
    ];
    const monthNames = [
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
    final now = DateTime.now();
    return '${dayNames[now.weekday - 1]}, ${now.day} de ${monthNames[now.month - 1]}';
  }

  Timer? _activeRefreshTimer;

  @override
  void initState() {
    super.initState();
    _loadTodayTasks();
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

  Future<void> _loadTodayTasks() async {
    setState(() => _isLoading = true);

    try {
      final List apiTasks = await _taskManager.getTodayTasks();

      if (apiTasks.isNotEmpty && apiTasks.first is Map) {
        final debugMap = Map<String, dynamic>.from(apiTasks.first as Map);
        debugMap.remove('thumbnail');
        debugPrint('[DAILY RAW TASK] $debugMap');
      }

      try {
        final fixedResults = await Future.wait([
          _arasaacService.searchPictograms('hoja'),
          _arasaacService.searchPictograms('calendario'),
          _arasaacService.searchPictograms('reloj'),
          _arasaacService.searchPictograms('elegir'),
        ]);
        if (fixedResults[0].isNotEmpty) _pictoHoja = fixedResults[0].first;
        if (fixedResults[1].isNotEmpty) _pictoCalendario = fixedResults[1].first;
        if (fixedResults[2].isNotEmpty) _pictoReloj = fixedResults[2].first;
        if (fixedResults[3].isNotEmpty) _pictoSeleccionar = fixedResults[3].first;
      } catch (e) {
        print('[DAILY] Error en pictogramas fijos: $e');
      }

      final now = DateTime.now();
      final List todayMaps = [];

      for (final raw in apiTasks) {
        if (raw is! Map) continue;
        final map = Map<String, dynamic>.from(raw);

        final DateTime? beginDt = _parseBeginDateTime(map);
        if (beginDt != null &&
            (beginDt.year != now.year ||
                beginDt.month != now.month ||
                beginDt.day != now.day)) {
          continue;
        }
        todayMaps.add(map);
      }

      final List<StudentTaskItem> loadedTasks = await Future.wait(
        todayMaps.map((map) async {
          final taskMap = Map<String, dynamic>.from(map);
          final int? taskId = int.tryParse(
            (taskMap['id'] ?? taskMap['taskId'] ?? taskMap['task_id'] ?? '')
                .toString(),
          );
          if (taskId != null) {
            final bool ok = await _taskManager.getTaskDetails(taskId);
            if (ok) {
              if (_taskManager.tareaActual['steps'] is List &&
                  (_taskManager.tareaActual['steps'] as List).isNotEmpty) {
                taskMap['steps'] = _taskManager.tareaActual['steps'];
              }
              taskMap['originId'] ??= _taskManager.tareaActual['originId'];
              taskMap['beginDateTime'] ??=
                  _taskManager.tareaActual['beginDateTime'] ??
                      _taskManager.tareaActual['beginTime'];
              taskMap['duration'] ??= _taskManager.tareaActual['duration'];
            }
          }

          final int? originId =
          int.tryParse((taskMap['originId'] ?? '').toString());
          if (originId != null) {
            final vtDetailsRaw =
            await _taskManager.getStudentVirtualTaskPoolDetails(originId);
            final Map<String, dynamic>? vtDetails = vtDetailsRaw is Map
                ? Map<String, dynamic>.from(vtDetailsRaw)
                : null;

            if (vtDetails != null &&
                (taskMap['steps'] is! List ||
                    (taskMap['steps'] as List).isEmpty) &&
                vtDetails['steps'] is List) {
              taskMap['steps'] = vtDetails['steps'];
            }

            final altChain =
            await _taskManager.getStudentVirtualTaskAlternativeChain(
              originId,
              rootDetails: vtDetails,
            );
            if (altChain.isNotEmpty) {
              taskMap['alternativePlans'] = altChain;
            }
          }

          if (taskId != null) {
            final activeOverride =
            _taskManager.getActiveAlternativeOverride(taskId);
            if (activeOverride != null) {
              taskMap['title'] = activeOverride.title;
              taskMap['steps'] = activeOverride.steps;
              if (activeOverride.thumbnailBytes != null) {
                taskMap['thumbnail'] =
                    base64Encode(activeOverride.thumbnailBytes!);
              } else if (activeOverride.imageUrl != null) {
                taskMap['directImageUrl'] = activeOverride.imageUrl;
              }
            }
          }

          return _mapApiTaskToItem(taskMap);
        }),
      );

      loadedTasks.sort((a, b) {
        final dtA = a.beginDateTime ?? DateTime(2100);
        final dtB = b.beginDateTime ?? DateTime(2100);
        return dtA.compareTo(dtB);
      });

      await Future.wait(
        loadedTasks.map((task) async {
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

      if (!mounted) return;
      setState(() {
        _tasks = loadedTasks;
        _currentPage = 0;
        _isLoading = false;
      });
    } catch (e) {
      print('Error cargando horario diario: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  StudentTaskItem _mapApiTaskToItem(Map<String, dynamic> map) {
    final int? id = int.tryParse(
        (map['id'] ?? map['taskId'] ?? map['task_id'] ?? '').toString());
    final String title =
    (map['title'] ?? map['name'] ?? 'Sin título').toString();

    final DateTime? beginDateTime = _parseBeginDateTime(map);
    final List rawAltPlans =
    (map['alternativePlans'] is List) ? map['alternativePlans'] : [];
    final List parsedAltPlans = rawAltPlans.isNotEmpty
        ? _parseAlternativePlansFromResult(rawAltPlans, title.toLowerCase())
        : [];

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

    final bool isCreatedByCurrentUser = map['originId'] == null;

    final String? timeRange = _buildTimeRange(beginDateTime, endDateTime);
    final String? durationLabel = _formatDuration(map);

    final List rawSteps = (map['steps'] is List) ? map['steps'] : [];
    final List parsedSteps = rawSteps.isNotEmpty
        ? _parseStepsFromResult(rawSteps, title.toLowerCase())
        : [];

    final bool isCompletedApi =
        map['completed'] == true || map['completed'] == 1;
    if (isCompletedApi) {
      for (final step in parsedSteps) {
        (step as TaskStepViewItem).isCompleted = true;
      }
    }

    final int totalSteps = parsedSteps.isNotEmpty ? parsedSteps.length : 1;
    final int completedFromSteps = parsedSteps
        .where((s) => (s as TaskStepViewItem).isCompleted)
        .length;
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
      thumbBytes = Uint8List.fromList(List.from(rawThumb['data']).cast<int>());
    }

    return StudentTaskItem(
      id: id,
      title: title,
      keyword: title.toLowerCase(),
      beginDateTime: beginDateTime,
      isCreatedByCurrentUser: isCreatedByCurrentUser,
      timeRange: timeRange,
      durationLabel: durationLabel,
      completedSteps: completedSteps,
      totalSteps: totalSteps,
      directImageUrl: map['directImageUrl']?.toString(),
      thumbnailBytes: thumbBytes,
      customSteps: parsedSteps.isNotEmpty ? parsedSteps : null,
      alternativePlans: parsedAltPlans.isNotEmpty ? parsedAltPlans : null,
      endDateTime: endDateTime,
      isCompletedInApi: isCompletedApi,
    );
  }

  String? _buildTimeRange(DateTime? start, DateTime? end) {
    if (start == null) return null;

    final String startStr =
        '${start.hour.toString().padLeft(2, '0')}:${start.minute.toString().padLeft(2, '0')}';

    if (end != null) {
      final String endStr =
          '${end.hour.toString().padLeft(2, '0')}:${end.minute.toString().padLeft(2, '0')}';
      return '$startStr-\n$endStr';
    }
    return startStr;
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

  List _parseStepsFromResult(List rawSteps, String fallbackKeyword) {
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

  List _parseAlternativePlansFromResult(
      List rawPlans, String fallbackKeyword) {
    return rawPlans.map((plan) {
      if (plan is Map) {
        final String planName =
        (plan['name'] ?? plan['title'] ?? 'Plan alternativo').toString();
        final dynamic planPicId =
            plan['pictogramId'] ?? plan['pictogram_id'];
        final List rawPlanSteps = (plan['steps'] is List) ? plan['steps'] : [];
        final parsedPlanSteps =
        _parseStepsFromResult(rawPlanSteps, planName.toLowerCase())
            .cast<TaskStepViewItem>();

        Uint8List? planThumbBytes;
        final dynamic rawThumb = plan['thumbnail'];
        if (rawThumb is String && rawThumb.isNotEmpty) {
          try {
            planThumbBytes = base64Decode(rawThumb);
          } catch (_) {}
        } else if (rawThumb is Map && rawThumb['data'] is List) {
          planThumbBytes =
              Uint8List.fromList(List.from(rawThumb['data']).cast<int>());
        }

        return AlternativePlanViewItem(
          id: (plan['id'] ?? plan['vt_id'])?.toString(),
          title: planName,
          keyword: planName.toLowerCase(),
          directImageUrl: planPicId != null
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

  Future<void> _handleTaskTap(StudentTaskItem task) async {
    await _openTaskDetail(task);
  }

  Future<void> _openTaskDetail(StudentTaskItem task) async {
    final String? formattedTimeRange = task.timeRange != null
        ? task.timeRange!.replaceAll('\n', '')
        : (task.startDateTimeLabel != null
        ? '${task.startDateTimeLabel!.replaceAll('\n', ' ')}${task.durationLabel != null ? ' (${task.durationLabel})' : ''}'
        : null);

    if (task.isCreatedByCurrentUser) {
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ViewCreatedStudentTaskPage(
            taskData: {
              'id': task.id,
              'title': task.title,
              if (formattedTimeRange != null) 'timeRange': formattedTimeRange,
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
        await _loadTodayTasks();
      }
      return;
    }

    final List<TaskStepViewItem>? initialSteps =
    task.customSteps?.cast<TaskStepViewItem>();
    final List<AlternativePlanViewItem>? altPlans =
    task.alternativePlans?.cast<AlternativePlanViewItem>();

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
          initialSteps: initialSteps,
          alternativePlans: altPlans,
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
      await _loadTodayTasks();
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
      await _loadTodayTasks();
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
      await _loadTodayTasks();
    }
  }

  @override
  Widget build(BuildContext context) {
    final int totalPages =
    _tasks.isEmpty ? 1 : (_tasks.length / _itemsPerPage).ceil();
    final int startIndex = _currentPage * _itemsPerPage;
    final int endIndex = (startIndex + _itemsPerPage > _tasks.length)
        ? _tasks.length
        : startIndex + _itemsPerPage;
    final List pageTasks =
    _tasks.isEmpty ? [] : _tasks.sublist(startIndex, endIndex);

    return ListenableBuilder(
      listenable: _accessibilityInfo,
      builder: (context, _) {
        final Color bgColor = _accessibilityInfo.backgroundColor;
        final Color textCol = _accessibilityInfo.textColor;
        final Color softPill = _accessibilityInfo.softPillColor;
        final Color primaryCol = _accessibilityInfo.primaryColor;
        final Color cardBg = _accessibilityInfo.cardColor;
        final Color onPrimaryCol =
        _accessibilityInfo.isDarkMode ? Colors.black87 : Colors.white;

        return Scaffold(
          backgroundColor: bgColor,
          appBar: const SeluvisAppBar(title: 'Mi horario diario'),
          body: SafeArea(
            child: Padding(
              padding:
              const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(
                      color: softPill,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Row(
                      children: [
                        if (_pictoHoja != null)
                          Image.network(
                            _pictoHoja!.imageUrl,
                            width: 48,
                            height: 48,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => Icon(
                              Icons.eco,
                              size: 42,
                              color: textCol,
                            ),
                          )
                        else
                          Icon(
                            Icons.eco,
                            size: 42,
                            color: textCol,
                          ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            _resolvedDateLabel,
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w400,
                              color: textCol,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  ScheduleSwitchPill(
                    label: 'VER SEMANA',
                    pictogramUrl: _pictoCalendario?.imageUrl,
                    onTap: widget.onViewWeekTap ??
                            () async {
                          final changed = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                              const WeeklyStudentSchedulePage(),
                            ),
                          );
                          if (changed == true && mounted) {
                            await _loadTodayTasks();
                          }
                        },
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: _isLoading
                        ? Center(
                      child: CircularProgressIndicator(color: primaryCol),
                    )
                        : _tasks.isEmpty
                        ? Center(
                      child: Text(
                        'No tienes tareas para hoy',
                        style: TextStyle(
                          fontSize: 18,
                          color: textCol.withValues(alpha: 0.7),
                        ),
                      ),
                    )
                        : ListView.separated(
                      itemCount: pageTasks.length,
                      separatorBuilder: (_, __) =>
                      const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        final task =
                        pageTasks[index] as StudentTaskItem;

                        return _buildTaskCard(
                          task: task,
                          isCurrentActive: task.isInProgress,
                          cardBg: cardBg,
                          textCol: textCol,
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  PillPagination(
                    currentPage: _currentPage,
                    totalPages: totalPages,
                    onPrevious: () => setState(() => _currentPage--),
                    onNext: () => setState(() => _currentPage++),
                  ),
                  const SizedBox(height: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ElevatedButton(
                        onPressed: _openTaskPool,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: softPill,
                          foregroundColor: textCol,
                          minimumSize: const Size(double.infinity, 54),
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
                                errorBuilder: (_, __, ___) => Icon(
                                  Icons.playlist_add_check_rounded,
                                  color: textCol,
                                  size: 28,
                                ),
                              )
                            else
                              Icon(
                                Icons.playlist_add_check_rounded,
                                color: textCol,
                                size: 28,
                              ),
                            const SizedBox(width: 12),
                            Text(
                              'Seleccionar una tarea',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: textCol,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: _openAddTask,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryCol,
                          foregroundColor: onPrimaryCol,
                          minimumSize: const Size(double.infinity, 54),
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
                            Icon(
                              Icons.add_circle_outline_rounded,
                              color: onPrimaryCol,
                              size: 32,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Añadir tarea',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: onPrimaryCol,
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
        );
      },
    );
  }

  Widget _buildTaskCard({
    required StudentTaskItem task,
    required bool isCurrentActive,
    required Color cardBg,
    required Color textCol,
  }) {
    final bool completed = task.isCompleted;
    final String stepsText =
    (task.customSteps == null || task.customSteps!.isEmpty)
        ? 'Sin pasos'
        : '${task.completedSteps}/${task.totalSteps} ${task.totalSteps == 1 ? 'paso' : 'pasos'}';

    final bool hasScheduleInfo = task.timeRange != null ||
        task.startDateTimeLabel != null ||
        task.durationLabel != null;

    return GestureDetector(
      onTap: () => _handleTaskTap(task),
      child: Container(
        constraints: const BoxConstraints(minHeight: 118),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isCurrentActive ? const Color(0xFFC8E6C9) : cardBg,
          borderRadius: BorderRadius.circular(28),
          border: isCurrentActive
              ? Border.all(color: const Color(0xFF2E7D32), width: 3.0)
              : null,
        ),
        child: Row(
          children: [
            SizedBox(
              width: 68,
              child: hasScheduleInfo
                  ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (task.startDateTimeLabel != null)
                    Text(
                      task.startDateTimeLabel!,
                      style: TextStyle(
                        fontSize: 10.5,
                        height: 1.15,
                        color: textCol,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  else if (task.timeRange != null)
                    Text(
                      task.timeRange!,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.15,
                        color: textCol,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  const SizedBox(height: 4),
                  if (_pictoReloj != null)
                    Image.network(
                      _pictoReloj!.imageUrl,
                      width: 32,
                      height: 32,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => Icon(
                        Icons.access_time,
                        size: 28,
                        color: textCol,
                      ),
                    )
                  else
                    Icon(
                      Icons.access_time,
                      size: 28,
                      color: textCol,
                    ),
                  if (task.durationLabel != null) ...[
                    const SizedBox(height: 3),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: cardBg.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        task.durationLabel!,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: textCol,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              )
                  : const SizedBox.shrink(),
            ),
            if (task.thumbnailBytes != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.memory(
                  task.thumbnailBytes!,
                  width: 74,
                  height: 74,
                  fit: BoxFit.cover,
                ),
              )
            else
              ArasaacPictogramBox(imageUrl: task.resolvedImageUrl),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    task.title,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w400,
                      color: textCol,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    stepsText,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: textCol.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _buildTaskStatusIndicator(completed, textCol),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskStatusIndicator(bool completed, Color textCol) {
    if (completed) {
      return Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFF4CAF50),
          border: Border.all(color: const Color(0xFF2E7D32), width: 3.0),
        ),
        child: const Center(
          child: Icon(
            Icons.check_rounded,
            size: 38,
            color: Colors.white,
          ),
        ),
      );
    }

    return SizedBox(
      width: 58,
      height: 58,
      child: Image.asset(
        'imgs/mano_abajo.png',
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => RotatedBox(
          quarterTurns: 2,
          child: Icon(
            Icons.pan_tool_alt_rounded,
            size: 46,
            color: textCol,
          ),
        ),
      ),
    );
  }
}