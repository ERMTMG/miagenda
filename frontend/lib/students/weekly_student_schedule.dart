import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../api/student_task_manager.dart';
import '../task/alta_tarea.dart';
import '../task/modificar_tarea.dart';
import 'daily_student_schedule.dart';
import '../task/task_view.dart';
import '../components/app_colors.dart';
import '../components/custom_app_bar.dart';
import '../components/pill_pagination.dart';
import '../components/arasaac_pictogram_box.dart';
import '../components/schedule_switch_pill.dart';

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

  ArasaacPictogram? _pictoCalendario;
  bool _isLoading = true;
  bool _hasChanges = false;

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

  Future<void> _loadWeeklyTasks() async {
    setState(() => _isLoading = true);

    try {
      // 1. Pedimos todas las tareas hasta el domingo a las 23:59:59
      final DateTime sunday = _weekDays.last;
      final DateTime endOfWeek =
      DateTime(sunday.year, sunday.month, sunday.day, 23, 59, 59);
      final List<dynamic> apiTasks =
      await _taskManager.getTasks(until: endOfWeek);

      // 2. Pictograma de calendario aislado para no bloquear nunca la carga
      try {
        final calRes = await _arasaacService.searchPictograms('calendario');
        if (calRes.isNotEmpty) _pictoCalendario = calRes.first;
      } catch (e) {
        print('[WEEKLY] Error cargando pictograma de calendario: $e');
      }

      final Set<String> validWeekKeys = _weekDays.map(_dateKey).toSet();
      final List weekMaps = [];

    for (final raw in apiTasks) {
    if (raw is! Map) continue;
    final map = Map<String, dynamic>.from(raw);

    final dynamic rawBegin = map['beginTime'] ?? map['begin_time'];
    if (rawBegin == null) continue;

    final DateTime? beginDt =
    DateTime.tryParse(rawBegin.toString())?.toLocal();
    if (beginDt == null) continue;

    if (!validWeekKeys.contains(_dateKey(beginDt))) {
    continue;
    }

    weekMaps.add(map);
    }

    // 3. Cargamos detalles (pasos, autor y alumno) de cada tarea
    final Map<String, List<WeeklyTaskItem>> grouped = {
    for (final key in validWeekKeys) key: [],
    };
    final List<WeeklyTaskItem> allLoadedTasks = [];

    for (final map in weekMaps) {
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

    final WeeklyTaskItem item = _mapApiTaskToWeeklyItem(map);
    if (item.beginDateTime != null) {
    final String key = _dateKey(item.beginDateTime!);
    grouped.putIfAbsent(key, () => []).add(item);
    allLoadedTasks.add(item);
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

    // 4. Pictogramas ARASAAC solo para tareas sin miniatura propia
    final uniqueKeywords = allLoadedTasks
        .where((t) => t.thumbnailBytes == null && t.directImageUrl == null)
        .map((t) => t.keyword)
        .toSet()
        .toList();

    if (uniqueKeywords.isNotEmpty) {
    final Map<String, ArasaacPictogram> pictoCache = {};
    await Future.wait(
    uniqueKeywords.map((kw) async {
    try {
    final pictos = await _arasaacService.searchPictograms(kw);
    if (pictos.isNotEmpty) {
    pictoCache[kw] = pictos.first;
    }
    } catch (_) {}
    }),
    );

    for (final task in allLoadedTasks) {
    if (task.thumbnailBytes == null &&
    task.directImageUrl == null &&
    pictoCache.containsKey(task.keyword)) {
    task.pictogram = pictoCache[task.keyword];
    }
    }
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
    print('Error cargando horario semanal: $e');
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

    final dynamic rawBegin = map['beginTime'] ?? map['begin_time'];
    final DateTime? beginDateTime = rawBegin != null
        ? DateTime.tryParse(rawBegin.toString())?.toLocal()
        : null;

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

    final String startStr = beginDateTime != null
        ? '${beginDateTime.hour.toString().padLeft(2, '0')}:${beginDateTime.minute.toString().padLeft(2, '0')}'
        : '--:--';
    final String endStr = endDateTime != null
        ? '${endDateTime.hour.toString().padLeft(2, '0')}:${endDateTime.minute.toString().padLeft(2, '0')}'
        : startStr;

    final dynamic authorId = map['by'] ?? map['authorId'];
    final dynamic studentId = map['forStudent'];
    final bool isCreatedByCurrentUser = authorId != null &&
        studentId != null &&
        authorId.toString() == studentId.toString();

    final List rawSteps = (map['steps'] is List) ? map['steps'] : [];
    final List<TaskStepViewItem> parsedSteps = rawSteps.isNotEmpty
        ? _parseStepsFromResult(rawSteps, title.toLowerCase())
        : [];

    final bool isCompletedApi =
        map['completed'] == true || map['completed'] == 1;
    if (isCompletedApi) {
      for (final step in parsedSteps) {
        step.isCompleted = true;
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
      thumbnailBytes: thumbBytes,
      customSteps: parsedSteps.isNotEmpty ? parsedSteps : null,
    );
  }

  List<TaskStepViewItem> _parseStepsFromResult(
      List rawSteps, String fallbackKeyword) {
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
        _hasChanges = true;
        await _loadWeeklyTasks();
      }
    } else {
      await _openWeeklyTaskDetail(task);
    }
  }

  Future<void> _openWeeklyTaskDetail(WeeklyTaskItem task) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TaskViewPage(
          taskId: task.id,
          taskTitle: task.title,
          taskKeyword: task.keyword,
          timeRange: '${task.startTime}-${task.endTime}',
          beginDateTime: task.beginDateTime,
          endDateTime: task.endDateTime,
          mainImageUrl: task.resolvedImageUrl,
          mainThumbnailBytes: task.thumbnailBytes,
          initialSteps: task.customSteps,
          alternativePlans: task.alternativePlans,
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
          if (task.isCompletedInApi != result['isCompletedInApi']) {
            _hasChanges = true;
          }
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

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _volverAHorarioDiarioHoy();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: const SeluvisAppBar(title: 'Mi horario semanal'),
        body: SafeArea(
          child: Padding(
            padding:
            const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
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
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLilac,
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
                      color: AppColors.taskCardBg,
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
                            color: AppColors.softLilacPill,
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

                        // Filas de tareas del día
                        Expanded(
                          child: _isLoading
                              ? const Center(
                            child: CircularProgressIndicator(
                                color: AppColors.primaryLilac),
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

                        // Barra inferior de paginación: "<< 1 de 2 >>"
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10.0),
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

                const SizedBox(height: 14),

                // 4. BOTÓN INFERIOR ANCHO "+ Añadir tarea"
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _openAddTask,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryLilac,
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
      ),
    );
  }

  Widget _buildWeeklyTaskRow(WeeklyTaskItem task) {
    final bool completed = task.isCompleted;
    final bool isActiveNow = task.isInProgress;
    final String stepsText =
    (task.customSteps == null || task.customSteps!.isEmpty)
        ? 'Sin pasos'
        : '${task.completedSteps}/${task.totalSteps} ${task.totalSteps == 1 ? 'paso' : 'pasos'}';

    return InkWell(
      onTap: () => _handleTaskTap(task),
      child: Container(
        decoration: BoxDecoration(
          border: isActiveNow
              ? Border.all(color: AppColors.completedGreen, width: 2.2)
              : const Border(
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

            // Contenido derecho: Miniatura / Pictograma + Título y pasos + Indicador circular
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                child: Row(
                  children: [
                    if (task.thumbnailBytes != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.memory(
                          task.thumbnailBytes!,
                          width: 64,
                          height: 64,
                          fit: BoxFit.cover,
                        ),
                      )
                    else
                      ArasaacPictogramBox(
                        imageUrl: task.resolvedImageUrl,
                        size: 64,
                        borderRadius: 12,
                        padding: 0,
                        backgroundColor: Colors.transparent,
                      ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            task.title,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w400,
                              color: Colors.black,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            stepsText,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w400,
                              color: Colors.black54,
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
                          _hasChanges = true;
                          setState(() {
                            task.isCompletedInApi = !completed;
                            task.completedSteps =
                            task.isCompletedInApi ? task.totalSteps : 0;
                            if (task.customSteps != null) {
                              for (final step in task.customSteps!) {
                                step.isCompleted = task.isCompletedInApi;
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
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: completed
                                ? AppColors.completedGreen
                                : Colors.grey[400],
                            border: Border.all(
                              color: Colors.black54,
                              width: 1.5,
                            ),
                          ),
                          child: completed
                              ? const Icon(
                            Icons.check_rounded,
                            size: 18,
                            color: Colors.black,
                          )
                              : null,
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