import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../task/alta_tarea.dart';
import 'weekly_student_schedule.dart';
import '../task/task_view.dart';

// Colores Sikkens
const ICON_COLORS = Color.fromRGBO(168, 101, 140, 1.0); // lila (y7.27.43)
const BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);
const SOFT_LILAC_PILL = Color.fromRGBO(201, 184, 194, 1.0);
const TASK_CARD_BG = Color.fromRGBO(229, 224, 221, 1.0);
const COMPLETED_GREEN = Color.fromRGBO(39, 189, 36, 1.0);

class StudentTaskItem {
  final String title;
  final String keyword;
  final String? timeRange;
  final String? startDateTimeLabel;
  final String? durationLabel;
  int completedSteps;
  final int totalSteps;
  ArasaacPictogram? pictogram;
  String? directImageUrl;
  final List<TaskStepViewItem>? customSteps;
  final List<AlternativePlanViewItem>? alternativePlans;

  StudentTaskItem({
    required this.title,
    required this.keyword,
    this.timeRange,
    this.startDateTimeLabel,
    this.durationLabel,
    required this.completedSteps,
    required this.totalSteps,
    this.pictogram,
    this.directImageUrl,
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

  ArasaacPictogram? _pictoHoja;
  ArasaacPictogram? _pictoCalendario;
  ArasaacPictogram? _pictoReloj;

  bool _isLoading = true;
  int _currentPage = 0;
  static const int _itemsPerPage = 3;

  final List<StudentTaskItem> _tasks = [
    StudentTaskItem(
      title: 'Dibujar',
      keyword: 'dibujar',
      timeRange: '9:30-10\n:00',
      completedSteps: 3,
      totalSteps: 3,
    ),
    StudentTaskItem(
      title: 'Recoger',
      keyword: 'recoger',
      completedSteps: 3,
      totalSteps: 3,
    ),
    StudentTaskItem(
      title: 'Videojuego',
      keyword: 'videojuego',
      completedSteps: 0,
      totalSteps: 1,
    ),
    StudentTaskItem(
      title: 'Comer',
      keyword: 'comer',
      timeRange: '13:30-14\n:30',
      completedSteps: 0,
      totalSteps: 4,
    ),
    StudentTaskItem(
      title: 'Lavarse las manos',
      keyword: 'lavar manos',
      completedSteps: 0,
      totalSteps: 3,
    ),
    StudentTaskItem(
      title: 'Leer',
      keyword: 'leer',
      completedSteps: 0,
      totalSteps: 2,
    ),
  ];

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
    _loadArasaacPictograms();
  }

  Future<void> _loadArasaacPictograms() async {
    try {
      final fixedFutures = [
        _arasaacService.searchPictograms('hoja'),
        _arasaacService.searchPictograms('calendario'),
        _arasaacService.searchPictograms('reloj'),
      ];

      final taskFutures = _tasks
          .map((t) => _arasaacService.searchPictograms(t.keyword))
          .toList();

      final results = await Future.wait([...fixedFutures, ...taskFutures]);

      if (!mounted) return;
      setState(() {
        if (results[0].isNotEmpty) _pictoHoja = results[0].first;
        if (results[1].isNotEmpty) _pictoCalendario = results[1].first;
        if (results[2].isNotEmpty) _pictoReloj = results[2].first;

        for (int i = 0; i < _tasks.length; i++) {
          final list = results[3 + i];
          if (list.isNotEmpty) {
            _tasks[i].pictogram = list.first;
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

  // Convierte la lista de pasos creada en AddTaskPage a TaskStepViewItem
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

  // Convierte los planes alternativos creados en AddTaskPage a AlternativePlanViewItem
  List<AlternativePlanViewItem> _parseAlternativePlansFromResult(
      List rawPlans, String fallbackKeyword) {
    return rawPlans.map((plan) {
      if (plan is Map) {
        final String planName =
        (plan['name'] ?? plan['title'] ?? 'Plan alternativo').toString();
        final dynamic planPicId = plan['pictogramId'];
        final List rawPlanSteps = (plan['steps'] as List?) ?? [];
        final parsedPlanSteps = _parseStepsFromResult(
            rawPlanSteps, planName.toLowerCase());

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
      appBar: AppBar(
        backgroundColor: ICON_COLORS,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        elevation: 0,
        leadingWidth: 90,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12.0, top: 6.0, bottom: 6.0),
          child: Image.asset(
            'imgs/seluvis.png',
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) =>
            const Icon(Icons.school, color: Colors.white, size: 32),
          ),
        ),
        title: const Text(
          'Mi horario diario',
          style: TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w400,
          ),
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: IconButton(
              icon: const Icon(
                Icons.account_circle_outlined,
                color: Colors.black,
                size: 42,
              ),
              onPressed: () {},
            ),
          ),
        ],
      ),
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
                  color: SOFT_LILAC_PILL,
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
                    color: SOFT_LILAC_PILL,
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
                  child: CircularProgressIndicator(color: ICON_COLORS),
                )
                    : ListView.separated(
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: pageTasks.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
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
              Container(
                width: 280,
                padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: SOFT_LILAC_PILL,
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _currentPage > 0
                          ? () {
                        setState(() {
                          _currentPage--;
                        });
                      }
                          : null,
                      child: Container(
                        width: 44,
                        height: 30,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Icon(
                          Icons.keyboard_double_arrow_left_rounded,
                          size: 26,
                          color: _currentPage > 0
                              ? Colors.black
                              : Colors.black38,
                        ),
                      ),
                    ),
                    Text(
                      '${_currentPage + 1} de $totalPages',
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w400,
                        color: Colors.black,
                      ),
                    ),
                    InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _currentPage < totalPages - 1
                          ? () {
                        setState(() {
                          _currentPage++;
                        });
                      }
                          : null,
                      child: Container(
                        width: 44,
                        height: 30,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Icon(
                          Icons.keyboard_double_arrow_right_rounded,
                          size: 26,
                          color: _currentPage < totalPages - 1
                              ? Colors.black
                              : Colors.black38,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 5. BOTÓN INFERIOR "+ Añadir tarea"
              SizedBox(
                width: 280,
                child: ElevatedButton(
                  onPressed: _openAddTask,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ICON_COLORS,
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

      // PIE DE PÁGINA COPYRIGHT
      bottomNavigationBar: Container(
        color: Colors.grey[300],
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: const Row(
          children: [
            Icon(Icons.copyright, size: 14, color: Colors.black87),
            SizedBox(width: 8),
            Text(
              'Copyright Seluvis, 2026',
              style: TextStyle(color: Colors.black87, fontSize: 11),
            ),
          ],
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
        height: 118,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: TASK_CARD_BG,
          borderRadius: BorderRadius.circular(28),
          border: isCurrentActive
              ? Border.all(color: COMPLETED_GREEN, width: 2.2)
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

            Container(
              width: 92,
              height: 92,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
              child: task.resolvedImageUrl != null
                  ? Image.network(
                task.resolvedImageUrl!,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.image_outlined,
                  size: 42,
                  color: Colors.black54,
                ),
              )
                  : const Icon(
                Icons.image_outlined,
                size: 42,
                color: Colors.black38,
              ),
            ),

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
                  color: completed ? COMPLETED_GREEN : Colors.transparent,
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