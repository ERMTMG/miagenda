import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../task/alta_tarea.dart';
import 'daily_student_schedule.dart';
import '../task/task_view.dart';

// Colores Sikkens
const ICON_COLORS = Color.fromRGBO(168, 101, 140, 1.0); // lila (y7.27.43)
const BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);
const SOFT_LILAC_PILL = Color.fromRGBO(201, 184, 194, 1.0);
const TASK_CARD_BG = Color.fromRGBO(229, 224, 221, 1.0);
const COMPLETED_GREEN = Color.fromRGBO(39, 189, 36, 1.0);

class WeeklyTaskItem {
  final String title;
  final String keyword;
  final String startTime;
  final String endTime;
  int completedSteps;
  final int totalSteps;
  ArasaacPictogram? pictogram;
  String? directImageUrl;

  WeeklyTaskItem({
    required this.title,
    required this.keyword,
    required this.startTime,
    required this.endTime,
    this.completedSteps = 0,
    this.totalSteps = 3,
    this.pictogram,
    this.directImageUrl,
  });

  bool get isCompleted => totalSteps > 0 && completedSteps >= totalSteps;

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

  ArasaacPictogram? _pictoCalendario;
  bool _isLoading = true;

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

    _seedWeeklyTasks();
    _loadArasaacPictograms();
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

  void _seedWeeklyTasks() {
    for (int i = 0; i < _weekDays.length; i++) {
      final date = _weekDays[i];
      final key = _dateKey(date);
      final bool isPastOrToday = !date.isAfter(_today);

      if (date.weekday == DateTime.saturday || date.weekday == DateTime.sunday) {
        _tasksByDay[key] = [
          WeeklyTaskItem(
            title: 'Desayunar',
            keyword: 'desayunar',
            startTime: '09:00',
            endTime: '09:30',
            completedSteps: isPastOrToday ? 3 : 0,
            totalSteps: 3,
          ),
          WeeklyTaskItem(
            title: 'Pasear',
            keyword: 'pasear',
            startTime: '11:00',
            endTime: '12:15',
            completedSteps: 0,
            totalSteps: 2,
          ),
          WeeklyTaskItem(
            title: 'Comer',
            keyword: 'comer',
            startTime: '14:00',
            endTime: '14:45',
            completedSteps: 0,
            totalSteps: 4,
          ),
          WeeklyTaskItem(
            title: 'Leer',
            keyword: 'leer',
            startTime: '17:30',
            endTime: '18:00',
            completedSteps: 0,
            totalSteps: 2,
          ),
        ];
      } else {
        _tasksByDay[key] = [
          WeeklyTaskItem(
            title: 'Desayunar',
            keyword: 'desayunar',
            startTime: '08:00',
            endTime: '08:30',
            completedSteps: isPastOrToday ? 3 : 0,
            totalSteps: 3,
          ),
          WeeklyTaskItem(
            title: 'Dibujar',
            keyword: 'dibujar',
            startTime: '09:30',
            endTime: '10:00',
            completedSteps: isPastOrToday ? 3 : 0,
            totalSteps: 3,
          ),
          WeeklyTaskItem(
            title: 'Recoger',
            keyword: 'recoger',
            startTime: '11:30',
            endTime: '12:00',
            completedSteps: isPastOrToday ? 3 : 0,
            totalSteps: 3,
          ),
          WeeklyTaskItem(
            title: 'Comer',
            keyword: 'comer',
            startTime: '13:30',
            endTime: '14:30',
            completedSteps: 0,
            totalSteps: 4,
          ),
          WeeklyTaskItem(
            title: 'Lavarse las manos',
            keyword: 'lavar manos',
            startTime: '14:30',
            endTime: '14:40',
            completedSteps: 0,
            totalSteps: 3,
          ),
          WeeklyTaskItem(
            title: 'Leer',
            keyword: 'leer',
            startTime: '16:00',
            endTime: '16:30',
            completedSteps: 0,
            totalSteps: 2,
          ),
        ];
      }
    }
  }

  Future<void> _loadArasaacPictograms() async {
    try {
      final calFuture = _arasaacService.searchPictograms('calendario');

      final allTasks = _tasksByDay.values.expand((list) => list).toList();
      final uniqueKeywords = allTasks.map((t) => t.keyword).toSet().toList();

      final keywordFutures = uniqueKeywords
          .map((kw) => _arasaacService.searchPictograms(kw))
          .toList();

      final results = await Future.wait([calFuture, ...keywordFutures]);

      final Map<String, ArasaacPictogram> pictoCache = {};
      if (results[0].isNotEmpty) {
        _pictoCalendario = results[0].first;
      }

      for (int i = 0; i < uniqueKeywords.length; i++) {
        final list = results[1 + i];
        if (list.isNotEmpty) {
          pictoCache[uniqueKeywords[i]] = list.first;
        }
      }

      for (final task in allTasks) {
        if (pictoCache.containsKey(task.keyword)) {
          task.pictogram = pictoCache[task.keyword];
        }
      }

      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _volverAHorarioDiarioHoy() {
    final String todayLabel = _formatFullSpanishDate(_today);
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => StudentSchedulePage(dateLabel: todayLabel),
        ),
      );
    }
  }

  Future<void> _openWeeklyTaskDetail(WeeklyTaskItem task) async {
    final completedReturned = await Navigator.push<int>(
      context,
      MaterialPageRoute(
        builder: (context) => TaskViewPage(
          taskTitle: task.title,
          taskKeyword: task.keyword,
          timeRange: '${task.startTime}-${task.endTime}',
          mainImageUrl: task.resolvedImageUrl,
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
      final List stepsList = (result['steps'] as List?) ?? [];
      final int total = stepsList.isNotEmpty ? stepsList.length : 1;

      DateTime startDt = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        12,
        0,
      );
      if (result['startDateTime'] != null) {
        final parsed = DateTime.tryParse(result['startDateTime'].toString());
        if (parsed != null) {
          startDt = parsed;
        }
      }

      int durationMins = 30;
      if (result['duration'] != null) {
        final parts = result['duration'].toString().split(':');
        if (parts.length >= 2) {
          final h = int.tryParse(parts[0]) ?? 0;
          final m = int.tryParse(parts[1]) ?? 0;
          if (h > 0 || m > 0) durationMins = h * 60 + m;
        }
      } else if (result['durationMinutes'] != null) {
        final m = int.tryParse(result['durationMinutes'].toString());
        if (m != null && m > 0) durationMins = m;
      }

      final DateTime endDt = startDt.add(Duration(minutes: durationMins));
      final String startStr =
          '${startDt.hour.toString().padLeft(2, '0')}:${startDt.minute.toString().padLeft(2, '0')}';
      final String endStr =
          '${endDt.hour.toString().padLeft(2, '0')}:${endDt.minute.toString().padLeft(2, '0')}';

      final dynamic mainPictoId = result['mainPictogramId'];

      final newTask = WeeklyTaskItem(
        title: name,
        keyword: name.toLowerCase(),
        startTime: startStr,
        endTime: endStr,
        completedSteps: 0,
        totalSteps: total,
        directImageUrl: mainPictoId != null
            ? 'https://static.arasaac.org/pictograms/$mainPictoId/${mainPictoId}_500.png'
            : null,
      );

      if (newTask.directImageUrl == null) {
        try {
          final pictos = await _arasaacService.searchPictograms(newTask.keyword);
          if (pictos.isNotEmpty) {
            newTask.pictogram = pictos.first;
          }
        } catch (_) {}
      }

      if (!mounted) return;
      final DateTime targetDay =
      DateTime(startDt.year, startDt.month, startDt.day);
      final String targetKey = _dateKey(targetDay);

      setState(() {
        _tasksByDay.putIfAbsent(targetKey, () => []).add(newTask);
        final bool inCurrentWeek =
        _weekDays.any((d) => _dateKey(d) == targetKey);
        if (inCurrentWeek) {
          _selectedDate = targetDay;
        }
        final list = _tasksByDay[_dateKey(_selectedDate)] ?? [];
        _currentPage = list.isEmpty ? 0 : (list.length - 1) ~/ _itemsPerPage;
      });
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
          'Mi horario semanal',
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
              // 1. BOTÓN SUPERIOR "VER DÍA ACTUAL"
              InkWell(
                borderRadius: BorderRadius.circular(28),
                onTap: _volverAHorarioDiarioHoy,
                child: Container(
                  width: double.infinity,
                  padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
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
                          width: 38,
                          height: 38,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.calendar_month,
                            size: 34,
                            color: Colors.black87,
                          ),
                        )
                      else
                        const Icon(
                          Icons.calendar_month,
                          size: 34,
                          color: Colors.black87,
                        ),
                      const SizedBox(width: 12),
                      const Text(
                        'VER DÍA ACTUAL',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w400,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(width: 12),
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

              // 2. SELECTOR SEMANAL DE 7 DÍAS (L .. D) RESPECTO A HOY
              Container(
                width: double.infinity,
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                decoration: BoxDecoration(
                  color: ICON_COLORS,
                  borderRadius: BorderRadius.circular(32),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(7, (index) {
                    final DateTime dayDate = _weekDays[index];
                    final bool isSelected =
                        _dateKey(dayDate) == _dateKey(_selectedDate);
                    final bool isToday = _dateKey(dayDate) == _dateKey(_today);

                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3.0),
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
                              color:
                              isSelected ? COMPLETED_GREEN : Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              border: isToday && !isSelected
                                  ? Border.all(
                                  color: COMPLETED_GREEN, width: 2.2)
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
                    color: TASK_CARD_BG,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    children: [
                      // Cabecera lila suave con el nombre completo del día seleccionado
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        decoration: const BoxDecoration(
                          color: SOFT_LILAC_PILL,
                          borderRadius: BorderRadius.only(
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

                      // Filas de tareas del día (tocables para abrir TaskViewPage)
                      Expanded(
                        child: _isLoading
                            ? const Center(
                          child: CircularProgressIndicator(
                              color: ICON_COLORS),
                        )
                            : pageTasks.isEmpty
                            ? const Center(
                          child: Text(
                            'No hay tareas para este día',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.black54,
                            ),
                          ),
                        )
                            : Column(
                          children: List.generate(
                            pageTasks.length,
                                (index) => Expanded(
                              child: _buildWeeklyTaskRow(
                                  pageTasks[index]),
                            ),
                          ),
                        ),
                      ),

                      // Barra inferior de paginación: "<< Pág 1 de 2 >>"
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10.0),
                        child: Container(
                          width: 265,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 5),
                          decoration: BoxDecoration(
                            color: SOFT_LILAC_PILL,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              InkWell(
                                customBorder: const CircleBorder(),
                                onTap: safePage > 0
                                    ? () {
                                  setState(() {
                                    _currentPage = safePage - 1;
                                  });
                                }
                                    : null,
                                child: Container(
                                  width: 42,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Icon(
                                    Icons.keyboard_double_arrow_left_rounded,
                                    size: 24,
                                    color: safePage > 0
                                        ? Colors.black
                                        : Colors.black38,
                                  ),
                                ),
                              ),
                              Text(
                                'Pág ${safePage + 1} de $totalPages',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.black,
                                ),
                              ),
                              InkWell(
                                customBorder: const CircleBorder(),
                                onTap: safePage < totalPages - 1
                                    ? () {
                                  setState(() {
                                    _currentPage = safePage + 1;
                                  });
                                }
                                    : null,
                                child: Container(
                                  width: 42,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Icon(
                                    Icons.keyboard_double_arrow_right_rounded,
                                    size: 24,
                                    color: safePage < totalPages - 1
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

              const SizedBox(height: 14),

              // 4. BOTÓN INFERIOR ANCHO "+ Añadir tarea"
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _openAddTask,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ICON_COLORS,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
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

  // Fila individual de tarea: al tocarla abre TaskViewPage
  Widget _buildWeeklyTaskRow(WeeklyTaskItem task) {
    return InkWell(
      onTap: () => _openWeeklyTaskDetail(task),
      child: Container(
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Colors.black38, width: 1.0),
          ),
        ),
        child: Row(
          children: [
            // Columna izquierda: Hora de inicio y Hora de fin
            Container(
              width: 88,
              height: double.infinity,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                border: Border(
                  right: BorderSide(color: Colors.black38, width: 1.0),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    task.startTime,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    task.endTime,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),
            ),

            // Contenido derecho: Pictograma ARASAAC + Nombre de tarea + Indicador circular
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                child: Row(
                  children: [
                    SizedBox(
                      width: 64,
                      height: 64,
                      child: task.resolvedImageUrl != null
                          ? Image.network(
                        task.resolvedImageUrl!,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.image_outlined,
                          size: 38,
                          color: Colors.black54,
                        ),
                      )
                          : const Icon(
                        Icons.image_outlined,
                        size: 38,
                        color: Colors.black38,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        task.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w400,
                          color: Colors.black,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          if (task.isCompleted) {
                            task.completedSteps = 0;
                          } else {
                            task.completedSteps = task.totalSteps;
                          }
                        });
                      },
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: task.isCompleted
                              ? COMPLETED_GREEN
                              : Colors.grey[400],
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
    );
  }
}