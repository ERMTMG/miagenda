import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../api/student_task_manager.dart';
import '../task/alta_tarea.dart';
import '../task/task_pool.dart'; // Ajusta la ruta si lo tienes en otra carpeta
import 'weekly_student_schedule.dart';
import '../task/task_view.dart';
import '../components/app_colors.dart';
import '../components/custom_app_bar.dart';
import '../components/pill_pagination.dart';
import '../components/arasaac_pictogram_box.dart';
import '../task/modificar_tarea.dart';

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
  final ArasaacService _arasaacService = ArasaacService();
  final StudentTaskManager _taskManager = StudentTaskManager();

  ArasaacPictogram? _pictoHoja;
  ArasaacPictogram? _pictoCalendario;
  ArasaacPictogram? _pictoReloj;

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

  @override
  void initState() {
    super.initState();
    _loadTodayTasks();
  }

  Future<void> _loadTodayTasks() async {
    setState(() => _isLoading = true);

    try {
      // 1. Pedimos las tareas por separado para que ARASAAC no pueda romper la carga
      final List apiTasks = await _taskManager.getTodayTasks();

      // 2. Pictogramas fijos aislados en su propio try
      try {
        final fixedResults = await Future.wait([
          _arasaacService.searchPictograms('hoja'),
          _arasaacService.searchPictograms('calendario'),
          _arasaacService.searchPictograms('reloj'),
        ]);
        if (fixedResults[0].isNotEmpty) _pictoHoja = fixedResults[0].first;
        if (fixedResults[1].isNotEmpty) _pictoCalendario = fixedResults[1].first;
        if (fixedResults[2].isNotEmpty) _pictoReloj = fixedResults[2].first;
      } catch (e) {
        print('[DAILY] Error en pictogramas fijos: $e');
      }

      final now = DateTime.now();
      final List todayMaps = [];

      for (final raw in apiTasks) {
        if (raw is! Map) continue;
        final map = Map<String, dynamic>.from(raw);

        final dynamic rawBegin = map['beginTime'] ?? map['begin_time'];
        if (rawBegin != null) {
          final DateTime? beginDt =
          DateTime.tryParse(rawBegin.toString())?.toLocal();
          if (beginDt != null &&
              (beginDt.year != now.year ||
                  beginDt.month != now.month ||
                  beginDt.day != now.day)) {
            continue;
          }
        }
        todayMaps.add(map);
      }

      final List loadedTasks = [];
      for (final map in todayMaps) {
        final int? taskId = int.tryParse(
          (map['id'] ?? map['taskId'] ?? map['task_id'] ?? '').toString(),
        );
        if (taskId != null) {
          final bool ok = await _taskManager.getTaskDetails(taskId);
          if (ok) {
            if (_taskManager.tareaActual['steps'] is List) {
              map['steps'] = _taskManager.tareaActual['steps'];
            }
            map['by'] = _taskManager.tareaActual['by'];
            map['forStudent'] = _taskManager.tareaActual['forStudent'];
          }
        }
        loadedTasks.add(_mapApiTaskToItem(map));
      }

      await Future.wait(
        loadedTasks.map((t) async {
          final task = t as StudentTaskItem;
          if (task.thumbnailBytes == null && task.directImageUrl == null) {
            try {
              final pictos = await _arasaacService.searchPictograms(task.keyword);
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

    final dynamic rawBegin = map['beginTime'] ?? map['begin_time'];
    final DateTime? beginDateTime = rawBegin != null
        ? DateTime.tryParse(rawBegin.toString())?.toLocal()
        : null;

    final dynamic authorId = map['by'] ?? map['authorId'];
    final dynamic studentId = map['forStudent'];
    final bool isCreatedByCurrentUser = authorId != null &&
        studentId != null &&
        authorId.toString() == studentId.toString();

    final String? timeRange = _buildTimeRange(rawBegin, map['duration']);
    final String? durationLabel = _formatDuration(map);

    final List rawSteps = (map['steps'] is List) ? map['steps'] : [];
    final List parsedSteps = rawSteps.isNotEmpty
        ? _parseStepsFromResult(rawSteps, title.toLowerCase())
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
    }

    final bool isCompletedApi =
        map['completed'] == true || map['completed'] == 1;
    if (isCompletedApi) {
      for (final step in parsedSteps) {
        (step as TaskStepViewItem).isCompleted = true;
      }
    }

    final int totalSteps = parsedSteps.isNotEmpty ? parsedSteps.length : 1;
    final int completedSteps = map['completedSteps'] is int
        ? map['completedSteps']
        : (isCompletedApi ? totalSteps : 0);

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
      thumbnailBytes: thumbBytes,
      customSteps: parsedSteps.isNotEmpty ? parsedSteps : null,
      endDateTime: endDateTime,
      isCompletedInApi: isCompletedApi,
    );
  }

  String? _buildTimeRange(dynamic rawBegin, dynamic rawDuration) {
    if (rawBegin == null) return null;
    final DateTime? start = DateTime.tryParse(rawBegin.toString())?.toLocal();
    if (start == null) return null;

    final String startStr =
        '${start.hour.toString().padLeft(2, '0')}:${start.minute.toString().padLeft(2, '0')}';

    if (rawDuration != null) {
      final parts = rawDuration.toString().split(':');
      if (parts.length >= 2) {
        final int h = int.tryParse(parts[0]) ?? 0;
        final int m = int.tryParse(parts[1]) ?? 0;
        final int s = parts.length >= 3 ? (int.tryParse(parts[2]) ?? 0) : 0;
        final end = start.add(Duration(hours: h, minutes: m, seconds: s));
        final String endStr =
            '${end.hour.toString().padLeft(2, '0')}:${end.minute.toString().padLeft(2, '0')}';
        return '$startStr-\n$endStr';
      }
    }
    return startStr;
  }

  String? _formatStartDateTime(dynamic rawStart) {
    if (rawStart == null) return null;
    final DateTime? dt = DateTime.tryParse(rawStart.toString());
    if (dt == null) return null;
    final String day = dt.day.toString().padLeft(2, '0');
    final String month = dt.month.toString().padLeft(2, '0');
    final String hour = dt.hour.toString().padLeft(2, '0');
    final String minute = dt.minute.toString().padLeft(2, '0');
    return '$day/$month\n$hour:$minute';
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
        final String desc = (step['step'] ??
            step['description'] ??
            step['text'] ??
            step['title'] ??
            step['name'] ??
            'Paso')
            .toString();
        final dynamic picId = step['pictogramId'];
        return TaskStepViewItem(
          text: desc,
          keyword: desc.toLowerCase(),
          directImageUrl: picId != null
              ? 'https://static.arasaac.org/pictograms/$picId/${picId}_500.png'
              : null,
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
        final dynamic planPicId = plan['pictogramId'];
        final List rawPlanSteps = (plan['steps'] is List) ? plan['steps'] : [];
        final parsedPlanSteps =
        _parseStepsFromResult(rawPlanSteps, planName.toLowerCase())
            .cast<TaskStepViewItem>();

        return AlternativePlanViewItem(
          title: planName,
          keyword: planName.toLowerCase(),
          directImageUrl: planPicId != null
              ? 'https://static.arasaac.org/pictograms/$planPicId/${planPicId}_500.png'
              : null,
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
    print(
        '[TAP TAREA] id=${task.id} | esMia=${task.isCreatedByCurrentUser} | inicio=${task.beginDateTime} | ahora=${DateTime.now()} | canEdit=${task.canEdit}');
    if (task.canEdit) {
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => EditTaskPage(
            userRole: 'student',
            taskId: task.id!,
          ),
        ),
      );

      if (result == true && mounted) {
        await _loadTodayTasks();
      }
    } else {
      await _openTaskDetail(task);
    }
  }

  Future<void> _openTaskDetail(StudentTaskItem task) async {
    final String? effectiveTimeRange = task.timeRange ??
        (task.startDateTimeLabel != null
            ? '${task.startDateTimeLabel!.replaceAll('\n', ' ')}${task.durationLabel != null ? ' (${task.durationLabel})' : ''}'
            : null);

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TaskViewPage(
          taskId: task.id,
          taskTitle: task.title,
          taskKeyword: task.keyword,
          timeRange: effectiveTimeRange,
          beginDateTime: task.beginDateTime,
          endDateTime: task.endDateTime,
          mainImageUrl: task.resolvedImageUrl,
          mainThumbnailBytes: task.thumbnailBytes,
          initialSteps: task.customSteps?.cast<TaskStepViewItem>(),
          alternativePlans:
          task.alternativePlans?.cast<AlternativePlanViewItem>(),
          initialCompletedSteps: task.completedSteps,
          totalStepsCount: task.totalSteps,
          initialIsCompletedInApi: task.isCompletedInApi,
        ),
      ),
    );

    if (result is Map && mounted) {
      setState(() {
        if (result['completedSteps'] is int) {
          task.completedSteps = result['completedSteps'];
        }
        if (result['isCompletedInApi'] is bool) {
          task.isCompletedInApi = result['isCompletedInApi'];
        }
      });
    }
  }

  Future<void> _openAddTask() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AddTaskPage(userRole: 'student'),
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

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const SeluvisAppBar(title: 'Mi horario diario'),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
          child: Column(
            children: [
              // 1. PÍLDORA FECHA CON PICTOGRAMA DE HOJA
              Container(
                width: double.infinity,
                padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.softLilacPill,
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
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.eco,
                          size: 42,
                          color: Colors.brown,
                        ),
                      )
                    else
                      const Icon(
                        Icons.eco,
                        size: 42,
                        color: Colors.brown,
                      ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        _resolvedDateLabel,
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w400,
                          color: Colors.black,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 2. BOTÓN PÍLDORA "VER SEMANA"
              InkWell(
                borderRadius: BorderRadius.circular(28),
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
                child: Container(
                  width: double.infinity,
                  padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.softLilacPill,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_pictoCalendario != null)
                        Image.network(
                          _pictoCalendario!.imageUrl,
                          width: 36,
                          height: 36,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.calendar_month,
                            size: 32,
                            color: Colors.black87,
                          ),
                        )
                      else
                        const Icon(
                          Icons.calendar_month,
                          size: 32,
                          color: Colors.black87,
                        ),
                      const SizedBox(width: 14),
                      const Text(
                        'VER SEMANA',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w400,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Icon(
                        Icons.keyboard_double_arrow_right_rounded,
                        size: 34,
                        color: Colors.black,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 3. LISTA DE 3 TARJETAS DE TAREAS POR PÁGINA
              Expanded(
                child: _isLoading
                    ? const Center(
                  child: CircularProgressIndicator(
                      color: AppColors.primaryLilac),
                )
                    : _tasks.isEmpty
                    ? const Center(
                  child: Text(
                    'No tienes tareas para hoy',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.black54,
                    ),
                  ),
                )
                    : ListView.separated(
                  itemCount: pageTasks.length,
                  separatorBuilder: (_, __) =>
                  const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final task = pageTasks[index] as StudentTaskItem;

                    return _buildTaskCard(
                      task: task,
                      isCurrentActive: task.isInProgress,
                    );
                  },
                ),
              ),

              const SizedBox(height: 10),

              // 4. PAGINACIÓN: "<<  1 de 2  >>"
              PillPagination(
                currentPage: _currentPage,
                totalPages: totalPages,
                onPrevious: () => setState(() => _currentPage--),
                onNext: () => setState(() => _currentPage++),
              ),

              const SizedBox(height: 12),

              // 5. BOTONES INFERIORES: "Seleccionar una tarea" + "+ Añadir tarea"
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _openTaskPool,
                      icon: const Icon(
                        Icons.playlist_add_check_rounded,
                        color: Colors.black87,
                        size: 24,
                      ),
                      label: const Text(
                        'Seleccionar una tarea',
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.black87,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.softLilacPill,
                        foregroundColor: Colors.black87,
                        minimumSize: const Size(0, 50),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _openAddTask,
                      icon: const Icon(
                        Icons.add_circle,
                        color: Colors.white,
                        size: 24,
                      ),
                      label: const Text(
                        'Añadir tarea',
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryLilac,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 50),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTaskCard({
    required StudentTaskItem task,
    required bool isCurrentActive,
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
          color: AppColors.taskCardBg,
          borderRadius: BorderRadius.circular(28),
          border: isCurrentActive
              ? Border.all(color: AppColors.completedGreen, width: 2.2)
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
                      style: const TextStyle(
                        fontSize: 10.5,
                        height: 1.15,
                        color: Colors.black87,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  else if (task.timeRange != null)
                    Text(
                      task.timeRange!,
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.15,
                        color: Colors.black87,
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
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.access_time,
                        size: 28,
                        color: Colors.black87,
                      ),
                    )
                  else
                    const Icon(
                      Icons.access_time,
                      size: 28,
                      color: Colors.black87,
                    ),
                  if (task.durationLabel != null) ...[
                    const SizedBox(height: 3),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.75),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        task.durationLabel!,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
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
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w400,
                      color: Colors.black,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    stepsText,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () async {
                if (!task.isInProgress) {
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Solo puedes completar una tarea mientras está en curso',
                      ),
                      backgroundColor: Colors.orange,
                      duration: Duration(seconds: 2),
                    ),
                  );
                  return;
                }

                if (task.id == null) return;
                final bool ok =
                await _taskManager.toggleTaskCompletion(task.id!);
                if (!mounted) return;

                if (ok) {
                  setState(() {
                    task.isCompletedInApi = !completed;
                    task.completedSteps =
                    task.isCompletedInApi ? task.totalSteps : 0;
                    if (task.customSteps != null) {
                      for (final step in task.customSteps!) {
                        (step as TaskStepViewItem).isCompleted =
                            task.isCompletedInApi;
                      }
                    }
                  });
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        _taskManager.lastError ??
                            'No se pudo actualizar la tarea',
                      ),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: Opacity(
                opacity: task.isInProgress ? 1.0 : 0.45,
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: completed
                        ? AppColors.completedGreen
                        : Colors.transparent,
                    border: Border.all(color: Colors.black, width: 3.0),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.check_rounded,
                      size: 36,
                      color: Colors.black,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}