import 'package:flutter/material.dart';
import '../components/back_buttons.dart';
import '../components/custom_app_bar.dart';
import '../components/user_accesibility_info.dart';
import 'absence_item.dart';
import 'absence_menu.dart';
import '../api/professional_manager.dart';

class StatisticsPage extends StatefulWidget {
  final int completedTasksCount;
  final int incompleteTasksCount;
  final Map<String, int> emotionCounts;
  final List<AbsenceItem> absences;
  final int? studentId;
  final String? studentName;
  final String? viewerRole;
  final List<String> availablePeriods;
  final ValueChanged<List<AbsenceItem>>? onAbsencesChanged;

  const StatisticsPage({
    super.key,
    this.completedTasksCount = 0,
    this.incompleteTasksCount = 0,
    this.emotionCounts = const {},
    this.absences = const [],
    this.studentId,
    this.studentName,
    this.viewerRole,
    this.availablePeriods = const [
      'Todo',
      'Esta semana',
      'Este mes',
    ],
    this.onAbsencesChanged,
  });

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends State<StatisticsPage> {
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();
  final ProfessionalManager _professionalManager = ProfessionalManager();

  late int _completedTasksCount;
  late int _incompleteTasksCount;
  late Map<String, int> _emotionCounts;
  bool _isLoading = false;

  static const List<String> _emotionOrder = [
    'Alegría',
    'Aburrimiento',
    'Cansancio',
    'Miedo',
    'Enfado',
    'Tristeza',
  ];

  late List<AbsenceItem> _absences;
  late String _selectedPeriod;
  late String _viewerRole;

  bool get _canViewAbsences => _viewerRole == 'professional';

  Future<void> _openAbsencesPage() async {
    if (!_canViewAbsences) return;

    final dynamic result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AbsencesPage(
          initialAbsences: List<AbsenceItem>.from(_absences),
          studentId: widget.studentId,
          studentName: widget.studentName,
          onAbsencesChanged: (updatedList) {
            if (!mounted) return;
            setState(() {
              _absences = List<AbsenceItem>.from(updatedList);
            });
            widget.onAbsencesChanged?.call(_absences);
          },
        ),
      ),
    );

    if (!mounted) return;
    if (result is List<AbsenceItem>) {
      setState(() {
        _absences = List<AbsenceItem>.from(result);
      });
      widget.onAbsencesChanged?.call(_absences);
    }
  }

  @override
  void initState() {
    super.initState();
    _completedTasksCount = widget.completedTasksCount;
    _incompleteTasksCount = widget.incompleteTasksCount;
    _emotionCounts = Map<String, int>.from(widget.emotionCounts);
    _absences = List<AbsenceItem>.from(widget.absences);
    _selectedPeriod = widget.availablePeriods.isNotEmpty
        ? widget.availablePeriods.first
        : 'Todo';

    _viewerRole = (widget.viewerRole ??
        _professionalManager.profileData['role']?.toString() ??
        '')
        .trim()
        .toLowerCase();

    if (_viewerRole.isEmpty) {
      _loadViewerRole();
    }

    if (widget.studentId != null) {
      _loadStudentStatistics();
    }
  }

  Future<void> _loadViewerRole() async {
    await _professionalManager.getProfile();
    if (!mounted) return;
    setState(() {
      _viewerRole =
          (_professionalManager.profileData['role']?.toString() ?? '')
              .trim()
              .toLowerCase();
    });
  }

  String _formatDateSql(DateTime date) {
    final String y = date.year.toString().padLeft(4, '0');
    final String m = date.month.toString().padLeft(2, '0');
    final String d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  (String, String) _dateRangeForPeriod(String period) {
    final DateTime now = DateTime.now();
    switch (period) {
      case 'Esta semana':
        final DateTime monday = now.subtract(Duration(days: now.weekday - 1));
        final DateTime sunday = monday.add(const Duration(days: 6));
        return (_formatDateSql(monday), _formatDateSql(sunday));
      case 'Este mes':
        final DateTime firstDay = DateTime(now.year, now.month, 1);
        final DateTime lastDay = DateTime(now.year, now.month + 1, 0);
        return (_formatDateSql(firstDay), _formatDateSql(lastDay));
      case 'Todo':
      default:
        return ('2000-01-01', '2100-12-31');
    }
  }

  int _readInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? 0;
    return 0;
  }

  Future<void> _loadStudentStatistics() async {
    final int? studentId = widget.studentId;
    if (studentId == null) return;

    setState(() => _isLoading = true);

    final (String fromDate, String toDate) =
    _dateRangeForPeriod(_selectedPeriod);

    final Map<String, dynamic>? report =
    await _professionalManager.getManagedStudentReport(
      studentId: studentId,
      from: fromDate,
      to: toDate,
    );

    if (!mounted) return;

    if (report == null) {
      setState(() => _isLoading = false);
      final String? err = _professionalManager.lastError;
      if (err != null && err.isNotEmpty) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(err),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    final dynamic rawCompleted = report['tasksCompleted'];
    final Map<String, dynamic> completedMap = rawCompleted is Map
        ? Map<String, dynamic>.from(rawCompleted)
        : <String, dynamic>{};

    final int happyCount = _readInt(completedMap['happy']);
    final int boredCount = _readInt(completedMap['bored']);
    final int tiredCount = _readInt(completedMap['tired']);
    final int scaredCount = _readInt(completedMap['scared']);
    final int angryCount = _readInt(completedMap['angry']);
    final int sadCount =
    _readInt(completedMap['bad'] ?? completedMap['sad']);
    final int noEmotionCount = _readInt(completedMap['noEmotion']);

    final int computedCompleted = happyCount +
        boredCount +
        tiredCount +
        scaredCount +
        angryCount +
        sadCount +
        noEmotionCount;

    final int totalCompleted = completedMap.containsKey('total')
        ? _readInt(completedMap['total'])
        : (rawCompleted is num ? rawCompleted.toInt() : computedCompleted);

    final int totalIncomplete = _readInt(report['tasksNotCompleted']);

    setState(() {
      _completedTasksCount = totalCompleted;
      _incompleteTasksCount = totalIncomplete;
      _emotionCounts = {
        'Alegría': happyCount,
        'Aburrimiento': boredCount,
        'Cansancio': tiredCount,
        'Miedo': scaredCount,
        'Enfado': angryCount,
        'Tristeza': sadCount,
      };
      _isLoading = false;
    });
  }

  int _countForEmotion(String emotion) {
    final direct = _emotionCounts[emotion];
    if (direct != null) return direct;
    final lowerKey = emotion.toLowerCase();
    for (final entry in _emotionCounts.entries) {
      if (entry.key.toLowerCase() == lowerKey) {
        return entry.value;
      }
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _accessibilityInfo,
      builder: (context, _) {
        final Color bgColor = _accessibilityInfo.isDarkMode
            ? _accessibilityInfo.backgroundColor
            : Colors.white;
        final Color textCol = _accessibilityInfo.textColor;
        final Color panelBg = _accessibilityInfo.isDarkMode
            ? _accessibilityInfo.cardColor
            : const Color(0xFFD9D9D9);
        final Color pillBg = _accessibilityInfo.isDarkMode
            ? Color.alphaBlend(
          _accessibilityInfo.primaryColor.withValues(alpha: 0.24),
          _accessibilityInfo.cardColor,
        )
            : const Color(0xFFD3C5CE);
        final Color whiteBubbleBg =
        _accessibilityInfo.isDarkMode ? bgColor : Colors.white;
        final double btnScale = _accessibilityInfo.buttonScale.clamp(0.85, 1.25);
        final double fScale = _accessibilityInfo.fontScale;

        return Scaffold(
          backgroundColor: bgColor,
          appBar: const SeluvisAppBar(
            title: 'Estadísticas',
          ),
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_isLoading)
                  LinearProgressIndicator(
                    minHeight: 3,
                    color: _accessibilityInfo.primaryColor,
                  ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Bloque superior gris: Tareas realizadas + Emociones
                        Container(
                          padding: const EdgeInsets.fromLTRB(12, 16, 12, 20),
                          decoration: BoxDecoration(
                            color: panelBg,
                            borderRadius: BorderRadius.circular(28),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Fila "Tareas realizadas" + "n" + desplegable
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 11,
                                    ),
                                    decoration: BoxDecoration(
                                      color: pillBg,
                                      borderRadius: BorderRadius.circular(22),
                                    ),
                                    child: Text(
                                      'Tareas realizadas',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 15 * fScale,
                                        fontWeight: FontWeight.w400,
                                        color: textCol,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 11,
                                      ),
                                      decoration: BoxDecoration(
                                        color: whiteBubbleBg,
                                        borderRadius: BorderRadius.circular(22),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        '$_completedTasksCount',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 15 * fScale,
                                          fontWeight: FontWeight.w400,
                                          color: textCol,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  PopupMenuButton<String>(
                                    initialValue: _selectedPeriod,
                                    tooltip: 'Filtrar periodo',
                                    onSelected: (value) {
                                      setState(() {
                                        _selectedPeriod = value;
                                      });
                                      _loadStudentStatistics();
                                    },
                                    itemBuilder: (context) =>
                                        widget.availablePeriods
                                            .map(
                                              (period) => PopupMenuItem<String>(
                                            value: period,
                                            child: Text(period),
                                          ),
                                        )
                                            .toList(),
                                    child: Container(
                                      width: 22,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        color: whiteBubbleBg,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      alignment: Alignment.center,
                                      child: Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        size: 18,
                                        color: textCol,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 18),

                              // Cabecera "Emociones"
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: pillBg,
                                  borderRadius: BorderRadius.circular(22),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  'Emociones',
                                  style: TextStyle(
                                    fontSize: 17 * fScale,
                                    fontWeight: FontWeight.w400,
                                    color: textCol,
                                  ),
                                ),
                              ),

                              const SizedBox(height: 12),

                              // Lista de emociones (Alegría .. Tristeza)
                              ...List.generate(_emotionOrder.length, (index) {
                                final String emotion = _emotionOrder[index];
                                final int count = _countForEmotion(emotion);
                                return Padding(
                                  padding: EdgeInsets.only(
                                    bottom:
                                    index == _emotionOrder.length - 1 ? 0 : 8,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        flex: 4,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 9,
                                          ),
                                          decoration: BoxDecoration(
                                            color: whiteBubbleBg,
                                            borderRadius:
                                            BorderRadius.circular(20),
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            emotion,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 15 * fScale,
                                              fontWeight: FontWeight.w400,
                                              color: textCol,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        flex: 5,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 9,
                                          ),
                                          decoration: BoxDecoration(
                                            color: whiteBubbleBg,
                                            borderRadius:
                                            BorderRadius.circular(20),
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            '$count',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 15 * fScale,
                                              fontWeight: FontWeight.w400,
                                              color: textCol,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Tarjeta "Tareas incompletas" + "n"
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: panelBg,
                            borderRadius: BorderRadius.circular(28),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 11,
                                ),
                                decoration: BoxDecoration(
                                  color: pillBg,
                                  borderRadius: BorderRadius.circular(22),
                                ),
                                child: Text(
                                  'Tareas incompletas',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15 * fScale,
                                    fontWeight: FontWeight.w400,
                                    color: textCol,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 11,
                                  ),
                                  decoration: BoxDecoration(
                                    color: whiteBubbleBg,
                                    borderRadius: BorderRadius.circular(22),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    '$_incompleteTasksCount',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15 * fScale,
                                      fontWeight: FontWeight.w400,
                                      color: textCol,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        if (_canViewAbsences) ...[
                          const SizedBox(height: 18),

                          // Botón grande "Faltas" conectado a AbsencesPage
                          InkWell(
                            borderRadius: BorderRadius.circular(36),
                            onTap: _openAbsencesPage,
                            child: Container(
                              constraints: BoxConstraints(
                                minHeight: 74 * btnScale,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 16,
                              ),
                              decoration: BoxDecoration(
                                color: pillBg,
                                borderRadius: BorderRadius.circular(36),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'Faltas',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 28 * fScale,
                                  fontWeight: FontWeight.w400,
                                  color: textCol,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                // Botón inferior izquierdo Volver
                const Padding(
                  padding: EdgeInsets.fromLTRB(18, 4, 18, 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: StandardBackButton(),
                  ),
                ),
              ],
            ),
          ),

          // Pie de página Copyright
          bottomNavigationBar: Container(
            color: panelBg,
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
}