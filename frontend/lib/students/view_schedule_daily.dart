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
import 'view_schedule_weekly.dart'; // Ajusta a 'schedule_view_weekly.dart' si lo guardaste con ese nombre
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

class DailyReadOnlyTaskItem {
  final int? id;
  final String title;
  final String keyword;
  final DateTime? beginDateTime;
  final DateTime? endDateTime;
  final String? timeRange;
  final String? startDateTimeLabel;
  final String? durationLabel;
  final int completedSteps;
  final int totalSteps;
  ArasaacPictogram? pictogram;
  final String? directImageUrl;
  final Uint8List? thumbnailBytes;
  final List? customSteps;
  final List? alternativePlans;
  final bool isCompletedInApi;
  final String? emotion;
  final int? originVirtualTaskId;

  DailyReadOnlyTaskItem({
    this.id,
    required this.title,
    required this.keyword,
    this.beginDateTime,
    this.endDateTime,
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
    this.isCompletedInApi = false,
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

class ScheduleViewDailyPage extends StatefulWidget {
  final int? studentId;
  final String studentName;
  final String? dateLabel;
  final List? initialTasks;
  final VoidCallback? onViewWeekTap;


  const ScheduleViewDailyPage({
    super.key,
    this.studentId,
    this.studentName = 'Alumno',
    this.dateLabel,
    this.initialTasks,
    this.onViewWeekTap,
  });

  @override
  State<ScheduleViewDailyPage> createState() => _ScheduleViewDailyPageState();
}

class _ScheduleViewDailyPageState extends State<ScheduleViewDailyPage> {
  final ArasaacService _arasaacService = ArasaacService();
  final StudentTaskManager _taskManager = StudentTaskManager();
  final ProfessionalManager _professionalManager = ProfessionalManager();

  ArasaacPictogram? _pictoHoja;
  ArasaacPictogram? _pictoCalendario;
  ArasaacPictogram? _pictoReloj;
  final Map<String, ArasaacPictogram> _emotionPictograms = {};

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
    return '${dayNames[now.weekday - 1]}, ${now.day} de ${monthNames[now.month -
        1]}';
  }

  @override
  void initState() {
    super.initState();
    _loadStudentDailyTasks();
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

  Future<void> _loadStudentDailyTasks() async {
    setState(() => _isLoading = true);

    try {
      // 1. Pictogramas fijos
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
        print('[DAILY READ-ONLY] Error en pictogramas fijos: $e');
      }

      final DateTime now = DateTime.now();
      final DateTime endOfToday = DateTime(
        now.year,
        now.month,
        now.day,
        23,
        59,
        59,
        999,
      );

      // 2. Obtener tareas (pasadas por parámetro o desde la API filtrando por alumno)
      final List rawList;
      if (widget.initialTasks != null) {
        rawList = List.from(widget.initialTasks!);
      } else if (widget.studentId != null) {
        rawList = await _professionalManager.getManagedStudentTasks(
          studentId: widget.studentId!,
          until: endOfToday,
        );
      } else {
        rawList = await _taskManager.getTodayTasks();
      }

      final List todayMaps = [];

    for (final raw in rawList) {
    if (raw is! Map) continue;
    final map = Map<String, dynamic>.from(raw);

    final dynamic rawBegin = map['beginDateTime'];
    if (rawBegin == null) continue;

    final DateTime? beginDt =
    DateTime.tryParse(rawBegin.toString())?.toLocal();
    if (beginDt == null) continue;

    if (beginDt.year != now.year ||
    beginDt.month != now.month ||
    beginDt.day != now.day) {
    continue;
    }

    todayMaps.add(map);
    }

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
    for (final map in todayMaps) {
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

    final List<DailyReadOnlyTaskItem> loadedTasks = todayMaps
        .map<DailyReadOnlyTaskItem>((map) => _mapApiTaskToItem(map))
        .toList();

    // Cargamos pictogramas de tareas sin miniatura y de las emociones presentes
    final Set<String> emotionKeywords = loadedTasks
        .map((t) => _resolveTaskEmotionMeta(t.emotion)?.keyword)
        .whereType<String>()
        .where((kw) => !_emotionPictograms.containsKey(kw))
        .toSet();

    await Future.wait([
    ...loadedTasks.map((task) async {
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
    ...emotionKeywords.map((kw) async {
    try {
    final pictos = await _arasaacService.searchPictograms(kw);
    if (pictos.isNotEmpty) {
    _emotionPictograms[kw] = pictos.first;
    }
    } catch (_) {}
    }),
    ]);

    if (!mounted) return;
    setState(() {
    _tasks = loadedTasks;
    _currentPage = 0;
    _isLoading = false;
    });
    } catch (e) {
    print('Error cargando horario diario de solo lectura: $e');
    if (!mounted) return;
    setState(() => _isLoading = false);
    }
  }

  DailyReadOnlyTaskItem _mapApiTaskToItem(Map<String, dynamic> map) {
    final int? id = int.tryParse(
        (map['id'] ?? map['taskId'] ?? map['task_id'] ?? '').toString());
    final String title =
    (map['title'] ?? map['name'] ?? 'Sin título').toString();

    final DateTime? beginDateTime = map['beginDateTime'] != null
        ? DateTime.tryParse(map['beginDateTime'].toString())?.toLocal()
        : null;

    final Duration? parsedDuration = _parseDuration(map['duration']);
    final DateTime? endDateTime =
    (beginDateTime != null && parsedDuration != null)
        ? beginDateTime.add(parsedDuration)
        : null;

    String? timeRange;
    if (beginDateTime != null) {
      final String startStr =
          '${beginDateTime.hour.toString().padLeft(2, '0')}:${beginDateTime
          .minute.toString().padLeft(2, '0')}';
      if (endDateTime != null) {
        final String endStr =
            '${endDateTime.hour.toString().padLeft(2, '0')}:${endDateTime.minute
            .toString().padLeft(2, '0')}';
        timeRange = '$startStr-\n$endStr';
      } else {
        timeRange = startStr;
      }
    }

    final String? durationLabel = _formatDurationFromDuration(parsedDuration);
    final bool isCompletedApi =
        map['completed'] == true || map['completed'] == 1;

    final List rawSteps = (map['steps'] is List) ? map['steps'] : [];
    final List parsedSteps = rawSteps.isNotEmpty
        ? _parseStepsFromResult(rawSteps, title.toLowerCase())
        : [];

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

    return DailyReadOnlyTaskItem(
      id: id,
      title: title,
      keyword: title.toLowerCase(),
      beginDateTime: beginDateTime,
      endDateTime: endDateTime,
      timeRange: timeRange,
      durationLabel: durationLabel,
      completedSteps: completedSteps,
      totalSteps: totalSteps,
      thumbnailBytes: thumbBytes,
      customSteps: parsedSteps.isNotEmpty ? parsedSteps : null,
      isCompletedInApi: isCompletedApi,
      emotion: _extractEmotionFromMap(map),
    );
  }

  String? _buildTimeRange(dynamic rawBegin, dynamic rawDuration) {
    if (rawBegin == null) return null;
    final DateTime? start = DateTime.tryParse(rawBegin.toString())?.toLocal();
    if (start == null) return null;

    final String startStr =
        '${start.hour.toString().padLeft(2, '0')}:${start.minute
        .toString()
        .padLeft(2, '0')}';

    if (rawDuration != null) {
      final parts = rawDuration.toString().split(':');
      if (parts.length >= 2) {
        final int h = int.tryParse(parts[0]) ?? 0;
        final int m = int.tryParse(parts[1]) ?? 0;
        final int s = parts.length >= 3 ? (int.tryParse(parts[2]) ?? 0) : 0;
        final end = start.add(Duration(hours: h, minutes: m, seconds: s));
        final String endStr =
            '${end.hour.toString().padLeft(2, '0')}:${end.minute
            .toString()
            .padLeft(2, '0')}';
        return '$startStr-\n$endStr';
      }
    }
    return startStr;
  }

  Duration? _parseDuration(dynamic rawDuration) {
    if (rawDuration == null) return null;
    final parts = rawDuration.toString().split(':');
    if (parts.length < 2) return null;
    final int h = int.tryParse(parts[0]) ?? 0;
    final int m = int.tryParse(parts[1]) ?? 0;
    final int s = parts.length >= 3 ? (int.tryParse(parts[2]) ?? 0) : 0;
    return Duration(hours: h, minutes: m, seconds: s);
  }

  String? _formatDurationFromDuration(Duration? d) {
    if (d == null) return null;
    final int hours = d.inHours;
    final int mins = d.inMinutes.remainder(60);
    if (hours > 0 && mins > 0) return '${hours}h ${mins}m';
    if (hours > 0) return '${hours}h';
    if (mins > 0) return '$mins min';
    return null;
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

  void _openWeeklyReadOnlySchedule() {
    if (widget.onViewWeekTap != null) {
      widget.onViewWeekTap!();
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            ScheduleViewWeeklyPage(
              studentId: widget.studentId,
              studentName: widget.studentName,
              initialTasks: widget.initialTasks,
            ),
      ),
    );
  }

  Future<void> _openReadOnlyTaskDetail(DailyReadOnlyTaskItem task) async {
    final String? effectiveTimeRange = task.timeRange ??
        (task.startDateTimeLabel != null
            ? '${task.startDateTimeLabel!.replaceAll('\n', ' ')}${task
            .durationLabel != null ? ' (${task.durationLabel})' : ''}'
            : null);

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            TaskViewPage(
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
              isTeacherStudentView: widget.studentId != null,
              originVirtualTaskId: task.originVirtualTaskId,
              hideBottomActionButton: widget.studentId != null,
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String firstName = widget.studentName
        .trim()
        .isNotEmpty
        ? widget.studentName
        .trim()
        .split(' ')
        .first
        : 'Alumno';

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
      appBar: SeluvisAppBar(title: 'Horario de $firstName'),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
          child: Column(
            children: [
              // 1. BOTÓN VOLVER + PÍLDORA FECHA CON PICTOGRAMA DE HOJA
              Row(
                children: [
                  const StandardBackButton(),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.softLilacPill,
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: Row(
                        children: [
                          if (_pictoHoja != null)
                            Image.network(
                              _pictoHoja!.imageUrl,
                              width: 42,
                              height: 42,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) =>
                              const Icon(
                                Icons.eco,
                                size: 38,
                                color: Colors.brown,
                              ),
                            )
                          else
                            const Icon(
                              Icons.eco,
                              size: 38,
                              color: Colors.brown,
                            ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _resolvedDateLabel,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w400,
                                color: Colors.black,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 2. BOTÓN PÍLDORA "VER SEMANA" -> view_schedule_weekly.dart
              InkWell(
                borderRadius: BorderRadius.circular(28),
                onTap: _openWeeklyReadOnlySchedule,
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
                          errorBuilder: (_, __, ___) =>
                          const Icon(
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

              // 3. LISTA DE 3 TARJETAS DE TAREAS POR PÁGINA (SOLO LECTURA)
              Expanded(
                child: _isLoading
                    ? Center(
                  child: CircularProgressIndicator(
                      color: AppColors.primaryLilac),
                )
                    : _tasks.isEmpty
                    ? Center(
                  child: Text(
                    '$firstName no tiene tareas para hoy',
                    style: const TextStyle(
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
                    final task =
                    pageTasks[index] as DailyReadOnlyTaskItem;

                    return _buildReadOnlyTaskCard(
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

  Widget _buildReadOnlyTaskCard({
    required DailyReadOnlyTaskItem task,
    required bool isCurrentActive,
  }) {
    final bool completed = task.isCompleted;
    final _TaskEmotionMeta? emotionMeta =
    completed ? _resolveTaskEmotionMeta(task.emotion) : null;
    final ArasaacPictogram? emotionPicto =
    emotionMeta != null ? _emotionPictograms[emotionMeta.keyword] : null;

    final String stepsText =
    (task.customSteps == null || task.customSteps!.isEmpty)
        ? 'Sin pasos'
        : '${task.completedSteps}/${task.totalSteps} ${task.totalSteps == 1
        ? 'paso'
        : 'pasos'}';

    final bool hasScheduleInfo = task.timeRange != null ||
        task.startDateTimeLabel != null ||
        task.durationLabel != null;

    return GestureDetector(
      onTap: () => _openReadOnlyTaskDetail(task),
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
                  else
                    if (task.timeRange != null)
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
                      errorBuilder: (_, __, ___) =>
                      const Icon(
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
                        color: Colors.white.withValues(alpha: 0.75),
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
                  SizedBox(height: emotionMeta != null ? 5 : 10),
                  Text(
                    stepsText,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: Colors.black87,
                    ),
                  ),
                  if (emotionMeta != null) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: emotionMeta.color,
                          width: 1.4,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (emotionPicto != null)
                            Image.network(
                              emotionPicto.imageUrl,
                              width: 20,
                              height: 20,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) =>
                                  Icon(
                                    emotionMeta.icon,
                                    size: 18,
                                    color: emotionMeta.color,
                                  ),
                            )
                          else
                            Icon(
                              emotionMeta.icon,
                              size: 18,
                              color: emotionMeta.color,
                            ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              emotionMeta.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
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

// INDICADOR DE ESTADO EN SOLO LECTURA (NO INTERACTIVO)
            Opacity(
              opacity: completed ? 1.0 : 0.4,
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
                child: Center(
                  child: Icon(
                    completed ? Icons.check_rounded : Icons.schedule_rounded,
                    size: 32,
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