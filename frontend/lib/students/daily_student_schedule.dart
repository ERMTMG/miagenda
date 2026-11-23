import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../api/student_task_manager.dart';
import '../task/alta_tarea.dart';
import 'weekly_student_schedule.dart';
import '../task/task_view.dart';
import '../components/app_colors.dart';
import '../components/custom_app_bar.dart';
import '../components/pill_pagination.dart';
import '../components/arasaac_pictogram_box.dart';

class StudentTaskItem {
  final int? id;
  final String title;
  final String keyword;
  final String? timeRange;
  final String? startDateTimeLabel;
  final String? durationLabel;
  int completedSteps;
  final int totalSteps;
  ArasaacPictogram? pictogram;
  String? directImageUrl;
  final Uint8List? thumbnailBytes;
  final List<TaskStepViewItem>? customSteps;
  final List<AlternativePlanViewItem>? alternativePlans;

  StudentTaskItem({
    this.id,
    required this.title,
    required this.keyword,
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
  });

  bool get isCompleted => totalSteps > 0 && completedSteps >= totalSteps;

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

  List<StudentTaskItem> _tasks = [];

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
      final results = await Future.wait([
        _arasaacService.searchPictograms('hoja'),
        _arasaacService.searchPictograms('calendario'),
        _arasaacService.searchPictograms('reloj'),
        _taskManager.getTodayTasks(),
      ]);

      final List<ArasaacPictogram> hojaRes = results[0] as List<ArasaacPictogram>;
      final List<ArasaacPictogram> calRes = results[1] as List<ArasaacPictogram>;
      final List<ArasaacPictogram> relojRes = results[2] as List<ArasaacPictogram>;
      final List<dynamic> apiTasks = results[3] as List<dynamic>;

      final now = DateTime.now();
      final List<StudentTaskItem> loadedTasks = [];

      for (final raw in apiTasks) {
        if (raw is! Map) continue;
        final map = Map<String, dynamic>.from(raw);

        final dynamic rawBegin = map['beginTime'] ?? map['begin_time'];
        if (rawBegin != null) {
          final DateTime? beginDt = DateTime.tryParse(rawBegin.toString())?.toLocal();
          if (beginDt != null &&
              (beginDt.year != now.year ||
                  beginDt.month != now.month ||
                  beginDt.day != now.day)) {
            continue;
          }
        }

        loadedTasks.add(_mapApiTaskToItem(map));
      }

      await Future.wait(
        loadedTasks.map((task) async {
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
        if (hojaRes.isNotEmpty) _pictoHoja = hojaRes.first;
        if (calRes.isNotEmpty) _pictoCalendario = calRes.first;
        if (relojRes.isNotEmpty) _pictoReloj = relojRes.first;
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
    final int? id = int.tryParse((map['id'] ?? map['taskId'] ?? map['task_id'] ?? '').toString());
    final String title = (map['title'] ?? map['name'] ?? 'Sin título').toString();

    final dynamic rawBegin = map['beginTime'] ?? map['begin_time'];
    final String? timeRange = _buildTimeRange(rawBegin, map['duration']);
    final String? durationLabel = _formatDuration(map);

    final List rawSteps = (map['steps'] is List) ? map['steps'] : [];
    final List<TaskStepViewItem> parsedSteps = rawSteps.isNotEmpty
        ? _parseStepsFromResult(rawSteps, title.toLowerCase())
        : [];

    final bool isCompletedApi = map['completed'] == true || map['completed'] == 1;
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
      thumbBytes = Uint8List.fromList(List<int>.from(rawThumb['data']));
    }

    return StudentTaskItem(
      id: id,
      title: title,
      keyword: title.toLowerCase(),
      timeRange: timeRange,
      durationLabel: durationLabel,
      completedSteps: completedSteps,
      totalSteps: totalSteps,
      thumbnailBytes: thumbBytes,
      customSteps: parsedSteps.isNotEmpty ? parsedSteps : null,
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

  List<TaskStepViewItem> _parseStepsFromResult(
      List rawSteps, String fallbackKeyword) {
    return rawSteps.map((step) {
      if (step is Map) {
        final String desc = (step['description'] ??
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

  List<AlternativePlanViewItem> _parseAlternativePlansFromResult(
      List rawPlans, String fallbackKeyword) {
    return rawPlans.map((plan) {
      if (plan is Map) {
        final String planName =
        (plan['name'] ?? plan['title'] ?? 'Plan alternativo').toString();
        final dynamic planPicId = plan['pictogramId'];
        final List rawPlanSteps = (plan['steps'] as List?) ?? [];
        final parsedPlanSteps =
        _parseStepsFromResult(rawPlanSteps, planName.toLowerCase());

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

  Future<void> _openTaskDetail(StudentTaskItem task) async {
    final String? effectiveTimeRange = task.timeRange ??
        (task.startDateTimeLabel != null
            ? '${task.startDateTimeLabel!.replaceAll('\n', ' ')}${task.durationLabel != null ? ' (${task.durationLabel})' : ''}'
            : null);

    final completedReturned = await Navigator.push<int>(
      context,
      MaterialPageRoute(
        builder: (context) => TaskViewPage(
          taskTitle: task.title,
          taskKeyword: task.keyword,
          timeRange: effectiveTimeRange,
          mainImageUrl: task.resolvedImageUrl,
          initialSteps: task.customSteps,
          alternativePlans: task.alternativePlans,
          initialCompletedSteps: task.completedSteps,
          totalStepsCount: task.totalSteps,
        ),
      ),
    );

    if (completedReturned != null && mounted) {
      setState(() {
        task.completedSteps = completedReturned;
      });
    }
  }

  Future<void> _openAddTask() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AddTaskPage()),
    );

    if (result != null && result is Map<String, dynamic> && mounted) {
      final String name = (result['name'] ?? 'Nueva tarea').toString();
      final List rawSteps = (result['steps'] as List?) ?? [];
      final List rawAltPlans = (result['alternativePlans'] as List?) ?? [];

      final parsedSteps =
      _parseStepsFromResult(rawSteps, name.toLowerCase());
      final parsedAltPlans =
      _parseAlternativePlansFromResult(rawAltPlans, name.toLowerCase());

      final int total = parsedSteps.isNotEmpty ? parsedSteps.length : 1;
      final String? startLabel = _formatStartDateTime(result['startDateTime']);
      final String? durationLabel = _formatDuration(result);
      final dynamic mainPictoId = result['mainPictogramId'];

      final nuevaTarea = StudentTaskItem(
        title: name,
        keyword: name.toLowerCase(),
        startDateTimeLabel: startLabel,
        durationLabel: durationLabel,
        completedSteps: 0,
        totalSteps: total,
        directImageUrl: mainPictoId != null
            ? 'https://static.arasaac.org/pictograms/$mainPictoId/${mainPictoId}_500.png'
            : null,
        customSteps: parsedSteps.isNotEmpty ? parsedSteps : null,
        alternativePlans: parsedAltPlans,
      );

      if (nuevaTarea.directImageUrl == null) {
        try {
          final pictos =
          await _arasaacService.searchPictograms(nuevaTarea.keyword);
          if (pictos.isNotEmpty) {
            nuevaTarea.pictogram = pictos.first;
          }
        } catch (_) {}
      }

      if (!mounted) return;
      setState(() {
        _tasks.add(nuevaTarea);
        _currentPage = (_tasks.length - 1) ~/ _itemsPerPage;
      });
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
    final List<StudentTaskItem> pageTasks =
    _tasks.isEmpty ? [] : _tasks.sublist(startIndex, endIndex);

    final int activeTaskIndexInPage =
    pageTasks.indexWhere((task) => !task.isCompleted);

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
                        () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                          const WeeklyStudentSchedulePage(),
                        ),
                      );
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
                    final task = pageTasks[index];
                    final bool isCurrentActive =
                        index == activeTaskIndexInPage;

                    return _buildTaskCard(
                      task: task,
                      isCurrentActive: isCurrentActive,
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

              const SizedBox(height: 14),

              // 5. BOTÓN INFERIOR "+ Añadir tarea"
              SizedBox(
                width: 280,
                child: ElevatedButton(
                  onPressed: _openAddTask,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryLilac,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_circle, color: Colors.white, size: 28),
                      SizedBox(width: 14),
                      Text(
                        'Añadir tarea',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w400,
                          color: Colors.white,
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
    );
  }

  Widget _buildTaskCard({
    required StudentTaskItem task,
    required bool isCurrentActive,
  }) {
    final bool completed = task.isCompleted;
    final String stepsText =
        '${task.completedSteps}/${task.totalSteps} ${task.totalSteps == 1 ? 'paso' : 'pasos'}';

    final bool hasScheduleInfo = task.timeRange != null ||
        task.startDateTimeLabel != null ||
        task.durationLabel != null;

    return GestureDetector(
      onTap: () => _openTaskDetail(task),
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
              onTap: () {
                setState(() {
                  if (completed) {
                    task.completedSteps = 0;
                  } else {
                    task.completedSteps = task.totalSteps;
                  }
                });
              },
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
          ],
        ),
      ),
    );
  }
}