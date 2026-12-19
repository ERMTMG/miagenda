import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../api/student_task_manager.dart';
import '../task/task_view.dart';
import '../components/app_colors.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../components/pill_pagination.dart';
import '../components/arasaac_pictogram_box.dart';
import '../components/schedule_switch_pill.dart';
import '../api/professional_manager.dart';

class _TaskEmotionMeta {
  final String label;
  final String keyword;
  final IconData icon;
  final Color color;

  const _TaskEmotionMeta({
    required this.label,
    required this.keyword,
    required this.icon,
    required this.color,
  });
}

const Map<String, _TaskEmotionMeta> _kTaskEmotionMetaMap = {
  'happy': _TaskEmotionMeta(
    label: 'Alegría',
    keyword: 'alegría',
    icon: Icons.sentiment_satisfied_alt_rounded,
    color: Color(0xFF2E7D32),
  ),
  'alegría': _TaskEmotionMeta(
    label: 'Alegría',
    keyword: 'alegría',
    icon: Icons.sentiment_satisfied_alt_rounded,
    color: Color(0xFF2E7D32),
  ),
  'alegria': _TaskEmotionMeta(
    label: 'Alegría',
    keyword: 'alegría',
    icon: Icons.sentiment_satisfied_alt_rounded,
    color: Color(0xFF2E7D32),
  ),
  'bored': _TaskEmotionMeta(
    label: 'Aburrimiento',
    keyword: 'aburrimiento',
    icon: Icons.sentiment_neutral_rounded,
    color: Color(0xFF455A64),
  ),
  'aburrimiento': _TaskEmotionMeta(
    label: 'Aburrimiento',
    keyword: 'aburrimiento',
    icon: Icons.sentiment_neutral_rounded,
    color: Color(0xFF455A64),
  ),
  'tired': _TaskEmotionMeta(
    label: 'Cansancio',
    keyword: 'cansancio',
    icon: Icons.sentiment_dissatisfied_rounded,
    color: Color(0xFF3949AB),
  ),
  'cansancio': _TaskEmotionMeta(
    label: 'Cansancio',
    keyword: 'cansancio',
    icon: Icons.sentiment_dissatisfied_rounded,
    color: Color(0xFF3949AB),
  ),
  'scared': _TaskEmotionMeta(
    label: 'Miedo',
    keyword: 'miedo',
    icon: Icons.sentiment_very_dissatisfied_rounded,
    color: Color(0xFF6A1B9A),
  ),
  'miedo': _TaskEmotionMeta(
    label: 'Miedo',
    keyword: 'miedo',
    icon: Icons.sentiment_very_dissatisfied_rounded,
    color: Color(0xFF6A1B9A),
  ),
  'angry': _TaskEmotionMeta(
    label: 'Enfado',
    keyword: 'enfado',
    icon: Icons.mood_bad_rounded,
    color: Color(0xFFC62828),
  ),
  'enfado': _TaskEmotionMeta(
    label: 'Enfado',
    keyword: 'enfado',
    icon: Icons.mood_bad_rounded,
    color: Color(0xFFC62828),
  ),
  'bad': _TaskEmotionMeta(
    label: 'Tristeza',
    keyword: 'tristeza',
    icon: Icons.sentiment_dissatisfied_outlined,
    color: Color(0xFF1565C0),
  ),
  'tristeza': _TaskEmotionMeta(
    label: 'Tristeza',
    keyword: 'tristeza',
    icon: Icons.sentiment_dissatisfied_outlined,
    color: Color(0xFF1565C0),
  ),
};

_TaskEmotionMeta? _resolveTaskEmotionMeta(String? rawEmotion) {
  if (rawEmotion == null || rawEmotion.trim().isEmpty) return null;
  return _kTaskEmotionMetaMap[rawEmotion.trim().toLowerCase()];
}

class WeeklyReadOnlyTaskItem {
  final int? id;
  final String title;
  final String keyword;
  final String startTime;
  final String endTime;
  final DateTime? beginDateTime;
  final DateTime? endDateTime;
  final int completedSteps;
  final int totalSteps;
  final bool isCompletedInApi;
  ArasaacPictogram? pictogram;
  final String? directImageUrl;
  final Uint8List? thumbnailBytes;
  final List? customSteps;
  final List? alternativePlans;
  final String? emotion;
  final int? originVirtualTaskId;

  WeeklyReadOnlyTaskItem({
    this.id,
    required this.title,
    required this.keyword,
    required this.startTime,
    required this.endTime,
    this.beginDateTime,
    this.endDateTime,
    this.completedSteps = 0,
    this.totalSteps = 1,
    this.isCompletedInApi = false,
    this.pictogram,
    this.directImageUrl,
    this.thumbnailBytes,
    this.customSteps,
    this.alternativePlans,
    this.emotion,
    this.originVirtualTaskId,
  });

  bool get isCompleted =>
      isCompletedInApi || (totalSteps > 0 && completedSteps >= totalSteps);

  bool get isInProgress {
    if (beginDateTime == null || endDateTime == null) return false;
    final now = DateTime.now();
    return !now.isBefore(beginDateTime!) && !now.isAfter(endDateTime!);
  }

  String? get resolvedImageUrl => directImageUrl ?? pictogram?.imageUrl;
}

class ScheduleViewWeeklyPage extends StatefulWidget {
  final int? studentId;
  final String studentName;
  final List? initialTasks;
  final VoidCallback? onViewDailyTap;

  const ScheduleViewWeeklyPage({
    super.key,
    this.studentId,
    this.studentName = 'Alumno',
    this.initialTasks,
    this.onViewDailyTap,
  });

  @override
  State<ScheduleViewWeeklyPage> createState() =>
      _ScheduleViewWeeklyPageState();
}

class _ScheduleViewWeeklyPageState extends State<ScheduleViewWeeklyPage> {
  final ArasaacService _arasaacService = ArasaacService();
  final StudentTaskManager _taskManager = StudentTaskManager();
  final ProfessionalManager _professionalManager = ProfessionalManager();

  ArasaacPictogram? _pictoCalendario;
  final Map<String, ArasaacPictogram> _emotionPictograms = {};
  bool _isLoading = true;

  late final DateTime _today;
  late final List _weekDays;
  late DateTime _selectedDate;

  int _currentPage = 0;
  static const int _itemsPerPage = 3;

  final Map _tasksByDay = {};

  final List _dayInitials = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
  final List _dayFullNames = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];
  final List _monthNames = [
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

    _loadStudentWeeklyTasks();
  }

  String _dateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _formatFullSpanishDate(DateTime date) {
    final String dayName = _dayFullNames[date.weekday - 1].toString();
    final String monthName = _monthNames[date.month - 1].toString();
    return '$dayName, ${date.day} de $monthName';
  }

  String? _extractEmotionFromMap(Map<String, dynamic> map) {
    final dynamic raw = map['emotion'] ??
        map['completionEmotion'] ??
        map['completion_emotion'];
    if (raw == null) return null;
    final String value = raw.toString().trim();
    return value.isEmpty ? null : value;
  }

  Map<int, String> _extractEmotionsByTaskIdFromReport(
      Map<String, dynamic>? report) {
    final Map<int, String> byId = {};
    if (report == null) return byId;

    for (final value in report.values) {
      if (value is List) {
        for (final entry in value) {
          if (entry is Map) {
            final entryMap = Map<String, dynamic>.from(entry);
            final int? id = int.tryParse(
              (entryMap['id'] ??
                  entryMap['taskId'] ??
                  entryMap['task_id'] ??
                  '')
                  .toString(),
            );
            final String? emotion = _extractEmotionFromMap(entryMap);
            if (id != null && emotion != null) {
              byId[id] = emotion;
            }
          }
        }
      }
    }
    return byId;
  }

  Future<void> _loadStudentWeeklyTasks() async {
    setState(() => _isLoading = true);

    try {
      final DateTime sunday = _weekDays.last as DateTime;
      final DateTime endOfWeek =
      DateTime(sunday.year, sunday.month, sunday.day, 23, 59, 59, 999);

      final List apiTasks;
      if (widget.initialTasks != null) {
        apiTasks = List.from(widget.initialTasks!);
      } else if (widget.studentId != null) {
        apiTasks = await _professionalManager.getManagedStudentTasks(
          studentId: widget.studentId!,
          until: endOfWeek,
        );
      } else {
        apiTasks = await _taskManager.getTasks(until: endOfWeek);
      }

      // 2. Pictograma de calendario aislado
      try {
        final calRes = await _arasaacService.searchPictograms('calendario');
        if (calRes.isNotEmpty) _pictoCalendario = calRes.first;
      } catch (e) {
        print('[WEEKLY READ-ONLY] Error cargando pictograma de calendario: $e');
      }

      final Set validWeekKeys =
      _weekDays.map((d) => _dateKey(d as DateTime)).toSet();
      final List weekMaps = [];

    for (final raw in apiTasks) {
    if (raw is! Map) continue;
    final map = Map<String, dynamic>.from(raw);

    // Filtramos por alumno si viene especificado
    if (widget.studentId != null) {
    final dynamic targetStudent =
    map['forStudent'] ?? map['studentId'] ?? map['student_id'];
    if (targetStudent != null &&
    targetStudent.toString() != widget.studentId.toString()) {
    continue;
    }
    }

    final dynamic rawBegin = map['beginDateTime'];
    if (rawBegin == null) continue;

    final DateTime? beginDt =
    DateTime.tryParse(rawBegin.toString())?.toLocal();
    if (beginDt == null) continue;

    if (!validWeekKeys.contains(_dateKey(beginDt))) {
    continue;
    }

    weekMaps.add(map);
    }

    // 3. Cargamos detalles de cada tarea
      final bool isTeacherView = widget.studentId != null;
      final Map<int, Map<String, dynamic>?> vtCache = {};

      Future? getOriginVtCached(int vtId) async {
    if (vtCache.containsKey(vtId)) return vtCache[vtId];
    final raw = await _professionalManager.getVirtualTaskDetails(vtId);
    final Map<String, dynamic>? parsed =
    raw is Map ? Map<String, dynamic>.from(raw) : null;
    vtCache[vtId] = parsed;
    return parsed;
    }

    bool missingCompletedEmotion = false;
    // En la vista semanal, usa `weekMaps` en lugar de `todayMaps`.
    for (final map in weekMaps) {
    final int? taskId = int.tryParse(
    (map['id'] ?? map['taskId'] ?? map['task_id'] ?? '').toString(),
    );
    int? originVtId = _extractOriginVtId(map);

    final bool hasMapSteps =
    map['steps'] is List && (map['steps'] as List).isNotEmpty;
    final bool isCompleted =
    map['completed'] == true || map['completed'] == 1;
    final bool needEmotion = isCompleted && _extractEmotionFromMap(map) == null;

    if (taskId != null &&
    (!hasMapSteps || (needEmotion && widget.initialTasks == null))) {
    final bool ok = await _taskManager.getTaskDetails(taskId);
    if (ok) {
    final detailMap = Map<String, dynamic>.from(_taskManager.tareaActual);
    final dynamic detailSteps = detailMap['steps'];
    if (detailSteps is List && detailSteps.isNotEmpty) {
    map['steps'] = detailSteps;
    }
    map['emotion'] ??= _extractEmotionFromMap(detailMap);
    originVtId ??= _extractOriginVtId(detailMap);
    } else {
    debugPrint(
    '[SCHEDULE READ-ONLY] getTaskDetails($taskId) falló: ${_taskManager.lastError}',
    );
    }
    }

    // Respaldo para el profesor mediante la tarea virtual de origen
    final bool stillMissingSteps =
    map['steps'] is! List || (map['steps'] as List).isEmpty;
    if (isTeacherView && stillMissingSteps && originVtId != null) {
    final vtDetails = await getOriginVtCached(originVtId);
    if (vtDetails != null &&
    vtDetails['steps'] is List &&
    (vtDetails['steps'] as List).isNotEmpty) {
    map['steps'] = vtDetails['steps'];
    }
    }

    if (originVtId != null) {
    map['originId'] ??= originVtId;
    }

    debugPrint(
    '[SCHEDULE READ-ONLY] taskId=$taskId originVtId=$originVtId pasos=${map['steps'] is List ? (map['steps'] as List).length : 0}',
    );

    if (isCompleted && _extractEmotionFromMap(map) == null) {
    missingCompletedEmotion = true;
    }
    }

    // Respaldo con el informe del alumno si el backend devuelve la emoción ahí
    if (missingCompletedEmotion &&
    widget.studentId != null &&
    widget.initialTasks == null) {
    final report = await _professionalManager.getManagedStudentReport(
    studentId: widget.studentId!,
    );
    final reportEmotions = _extractEmotionsByTaskIdFromReport(report);
    for (final map in weekMaps) {
    final int? taskId = int.tryParse(
    (map['id'] ?? map['taskId'] ?? map['task_id'] ?? '').toString(),
    );
    if (taskId != null &&
    _extractEmotionFromMap(map) == null &&
    reportEmotions.containsKey(taskId)) {
    map['emotion'] = reportEmotions[taskId];
    }
    }
    }

    final Map grouped = {
    for (final key in validWeekKeys) key: [],
    };
    final List<WeeklyReadOnlyTaskItem> allLoadedTasks = [];

    for (final map in weekMaps) {
    final WeeklyReadOnlyTaskItem item = _mapApiTaskToWeeklyItem(map);
    if (item.beginDateTime != null) {
    final String key = _dateKey(item.beginDateTime!);
    (grouped.putIfAbsent(key, () => []) as List).add(item);
    allLoadedTasks.add(item);
    }
    }

    // Ordenamos las tareas de cada día cronológicamente
    for (final list in grouped.values) {
    (list as List).sort((a, b) {
    final dtA =
    (a as WeeklyReadOnlyTaskItem).beginDateTime ?? DateTime(2100);
    final dtB =
    (b as WeeklyReadOnlyTaskItem).beginDateTime ?? DateTime(2100);
    return dtA.compareTo(dtB);
    });
    }

    // 4. Pictogramas ARASAAC para tareas sin miniatura propia y emociones
    final uniqueKeywords = allLoadedTasks
        .where((item) =>
    item.thumbnailBytes == null && item.directImageUrl == null)
        .map((item) => item.keyword)
        .toSet()
        .toList();

    final Set<String> emotionKeywords = allLoadedTasks
        .map((t) => _resolveTaskEmotionMeta(t.emotion)?.keyword)
        .whereType<String>()
        .where((kw) => !_emotionPictograms.containsKey(kw))
        .toSet();

    final Map<String, ArasaacPictogram> pictoCache = {};
    await Future.wait([
    ...uniqueKeywords.map((kw) async {
    try {
    final pictos = await _arasaacService.searchPictograms(kw);
    if (pictos.isNotEmpty) {
    pictoCache[kw] = pictos.first;
    }
    } catch (_) {}
    }),
    ...emotionKeywords.map((kw) async {
    try {
    final pictos = await _arasaacService.searchPictograms(kw);
    if (pictos.isNotEmpty) {
    _emotionPictograms[kw] = pictos.first;
    }
    } catch (_) {}
    }),
    ]);

    for (final task in allLoadedTasks) {
    if (task.thumbnailBytes == null &&
    task.directImageUrl == null &&
    pictoCache.containsKey(task.keyword)) {
    task.pictogram = pictoCache[task.keyword];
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
    print('Error cargando horario semanal de solo lectura: $e');
    if (!mounted) return;
    setState(() => _isLoading = false);
    }
  }

  WeeklyReadOnlyTaskItem _mapApiTaskToWeeklyItem(Map<String, dynamic> map) {
    final int? id = int.tryParse(
      (map['id'] ?? map['taskId'] ?? map['task_id'] ?? '').toString(),
    );
    final String title =
    (map['title'] ?? map['name'] ?? 'Sin título').toString();

    final dynamic rawBegin = map['beginDateTime'];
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

    return WeeklyReadOnlyTaskItem(
      id: id,
      title: title,
      keyword: title.toLowerCase(),
      startTime: startStr,
      endTime: endStr,
      beginDateTime: beginDateTime,
      endDateTime: endDateTime,
      completedSteps: completedSteps,
      totalSteps: totalSteps,
      isCompletedInApi: isCompletedApi,
      thumbnailBytes: thumbBytes,
      customSteps: parsedSteps.isNotEmpty ? parsedSteps : null,
      emotion: _extractEmotionFromMap(map),
    );
  }

  int? _extractOriginVtId(Map<String, dynamic> map) {
    return int.tryParse(
      (map['originId'] ??
          map['originVtId'] ??
          map['origin_vt_id'] ??
          map['virtualTaskId'] ??
          map['virtual_task_id'] ??
          '')
          .toString(),
    );
  }

  String? _extractStepVideoLink(Map step) {
    final dynamic raw = step['videoLink'] ??
        step['video_link'] ??
        step['link'] ??
        step['url'] ??
        step['videoUrl'] ??
        step['stepLink'] ??
        step['linkUrl'];
    final String trimmed = (raw ?? '').toString().trim();
    return trimmed.isEmpty ? null : trimmed;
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
        final String? picId = (step['pictogramId'] ??
            step['pictogram_id'] ??
            step['pictogram'])
            ?.toString();
        return TaskStepViewItem(
          text: desc,
          keyword: desc.toLowerCase(),
          link: _extractStepVideoLink(step),
          isCompleted: step['isCompleted'] == true,
          directImageUrl: (picId != null && picId.isNotEmpty)
              ? 'https://static.arasaac.org/pictograms/$picId/${picId}_500.png'
              : (step['imageUrl'] ?? step['directImageUrl'])?.toString(),
        );
      }
      final String text = step.toString();
      return TaskStepViewItem(
        text: text,
        keyword: text.isNotEmpty ? text.toLowerCase() : fallbackKeyword,
      );
    }).toList();
  }

  void _volverAHorarioDiario() {
    if (widget.onViewDailyTap != null) {
      widget.onViewDailyTap!();
      return;
    }
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  Future<void> _openReadOnlyWeeklyTaskDetail(WeeklyReadOnlyTaskItem task) async {
    await Navigator.push(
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
          initialSteps: task.customSteps?.cast<TaskStepViewItem>(),
          alternativePlans:
          task.alternativePlans?.cast<AlternativePlanViewItem>(),
          initialCompletedSteps: task.completedSteps,
          totalStepsCount: task.totalSteps,
          initialIsCompletedInApi: task.isCompletedInApi,
          isTeacherStudentView: widget.studentId != null,
          originVirtualTaskId: task.originVirtualTaskId,
          hideBottomActionButton: widget.studentId != null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String firstName = widget.studentName.trim().isNotEmpty
        ? widget.studentName.trim().split(' ').first
        : 'Alumno';

    final String selectedKey = _dateKey(_selectedDate);
    final List dayTasks = (_tasksByDay[selectedKey] as List?) ?? [];

    final int totalPages =
    dayTasks.isEmpty ? 1 : (dayTasks.length / _itemsPerPage).ceil();
    final int safePage = _currentPage.clamp(0, totalPages - 1);
    final int startIndex = safePage * _itemsPerPage;
    final int endIndex = (startIndex + _itemsPerPage > dayTasks.length)
        ? dayTasks.length
        : startIndex + _itemsPerPage;
    final List pageTasks =
    dayTasks.isEmpty ? [] : dayTasks.sublist(startIndex, endIndex);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: SeluvisAppBar(title: 'Horario semanal de $firstName'),
      body: SafeArea(
        child: Padding(
          padding:
          const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
          child: Column(
            children: [
              // 1. BOTÓN VOLVER + PÍLDORA SUPERIOR "VER DÍA ACTUAL"
              Row(
                children: [
                  const StandardBackButton(),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ScheduleSwitchPill(
                      label: 'VER DÍA ACTUAL',
                      pictogramUrl: _pictoCalendario?.imageUrl,
                      onTap: _volverAHorarioDiario,
                    ),
                  ),
                ],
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
                    final DateTime dayDate = _weekDays[index] as DateTime;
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
                                  _dayInitials[index].toString(),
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

              // 3. CONTENEDOR PRINCIPAL DE AGENDA DEL DÍA SELECCIONADO (SOLO LECTURA)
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
                        decoration: BoxDecoration(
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
                            ? Center(
                          child: CircularProgressIndicator(
                              color: AppColors.primaryLilac),
                        )
                            : pageTasks.isEmpty
                            ? Center(
                          child: Text(
                            '$firstName no tiene tareas para este día',
                            style: const TextStyle(
                              fontSize: 16,
                              color: Colors.black54,
                            ),
                          ),
                        )
                            : Column(
                          children: List.generate(
                            pageTasks.length,
                                (index) => Expanded(
                              child: _buildReadOnlyWeeklyTaskRow(
                                pageTasks[index]
                                as WeeklyReadOnlyTaskItem,
                              ),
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

              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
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

  Widget _buildReadOnlyWeeklyTaskRow(WeeklyReadOnlyTaskItem task) {
    final bool completed = task.isCompleted;
    final bool isActiveNow = task.isInProgress;
    final _TaskEmotionMeta? emotionMeta =
    completed ? _resolveTaskEmotionMeta(task.emotion) : null;
    final ArasaacPictogram? emotionPicto =
    emotionMeta != null ? _emotionPictograms[emotionMeta.keyword] : null;

    final String stepsText =
    (task.customSteps == null || task.customSteps!.isEmpty)
        ? 'Sin pasos'
        : '${task.completedSteps}/${task.totalSteps} ${task.totalSteps == 1 ? 'paso' : 'pasos'}';

    return InkWell(
      onTap: () => _openReadOnlyWeeklyTaskDetail(task),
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

            // Contenido derecho: Miniatura / Pictograma + Título, pasos y emoción + Indicador circular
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
                          const SizedBox(height: 3),
                          Text(
                            stepsText,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w400,
                              color: Colors.black54,
                            ),
                          ),
                          if (emotionMeta != null) ...[
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.9),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: emotionMeta.color,
                                  width: 1.2,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (emotionPicto != null)
                                    Image.network(
                                      emotionPicto.imageUrl,
                                      width: 17,
                                      height: 17,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, __, ___) => Icon(
                                        emotionMeta.icon,
                                        size: 16,
                                        color: emotionMeta.color,
                                      ),
                                    )
                                  else
                                    Icon(
                                      emotionMeta.icon,
                                      size: 16,
                                      color: emotionMeta.color,
                                    ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      emotionMeta.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: emotionMeta.color,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),

                    // INDICADOR VISUAL EN SOLO LECTURA (NO INTERACTIVO)
                    Opacity(
                      opacity: completed ? 1.0 : 0.45,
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