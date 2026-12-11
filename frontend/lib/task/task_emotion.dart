import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../components/custom_app_bar.dart';
import '../components/user_accesibility_info.dart';
import '../students/view_schedule_daily.dart';

class TaskFinishedEmotionPage extends StatefulWidget {
  final String? taskTitle;
  final int? studentId;
  final String? studentName;
  final ValueChanged<String>? onSelectEmotion;
  final void Function(String? selectedEmotion)? onFinish;

  const TaskFinishedEmotionPage({
    super.key,
    this.taskTitle,
    this.studentId,
    this.studentName,
    this.onSelectEmotion,
    this.onFinish,
  });

  @override
  State<TaskFinishedEmotionPage> createState() => _TaskFinishedEmotionPageState();
}

class _EmotionOption {
  final String label;
  final String keyword;
  final IconData fallbackIcon;

  const _EmotionOption({
    required this.label,
    required this.keyword,
    required this.fallbackIcon,
  });
}

class _TaskFinishedEmotionPageState extends State<TaskFinishedEmotionPage> {
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();
  final ArasaacService _arasaacService = ArasaacService();

  static const List<_EmotionOption> _emotions = [
    _EmotionOption(
      label: 'Alegría',
      keyword: 'alegría',
      fallbackIcon: Icons.sentiment_satisfied_alt_rounded,
    ),
    _EmotionOption(
      label: 'Aburrimiento',
      keyword: 'aburrimiento',
      fallbackIcon: Icons.sentiment_neutral_rounded,
    ),
    _EmotionOption(
      label: 'Cansancio',
      keyword: 'cansancio',
      fallbackIcon: Icons.sentiment_dissatisfied_rounded,
    ),
    _EmotionOption(
      label: 'Miedo',
      keyword: 'miedo',
      fallbackIcon: Icons.sentiment_very_dissatisfied_rounded,
    ),
    _EmotionOption(
      label: 'Enfado',
      keyword: 'enfado',
      fallbackIcon: Icons.mood_bad_rounded,
    ),
    _EmotionOption(
      label: 'Tristeza',
      keyword: 'tristeza',
      fallbackIcon: Icons.sentiment_dissatisfied_outlined,
    ),
  ];

  final List<ArasaacPictogram?> _emotionPictograms =
  List<ArasaacPictogram?>.filled(_emotions.length, null);
  ArasaacPictogram? _pictoAcabar;

  String? _selectedEmotion;
  bool _isReturningToSchedule = false;

  @override
  void initState() {
    super.initState();
    _loadPictograms();
  }

  Future<void> _loadPictograms() async {
    try {
      final futures = <Future<List<ArasaacPictogram>>>[
        ..._emotions.map((e) => _arasaacService.searchPictograms(e.keyword)),
        _arasaacService.searchPictograms('terminar'),
      ];
      final results = await Future.wait(futures);
      if (!mounted) return;
      setState(() {
        for (int i = 0; i < _emotions.length; i++) {
          if (results[i].isNotEmpty) {
            _emotionPictograms[i] = results[i].first;
          }
        }
        if (results.last.isNotEmpty) {
          _pictoAcabar = results.last.first;
        }
      });
    } catch (_) {
      // Fallback visual activo si no hay conexión
    }
  }

  void _returnToDailySchedule(String? emotion) {
    if (_isReturningToSchedule) return;
    _isReturningToSchedule = true;

    if (widget.onFinish != null) {
      widget.onFinish!(emotion);
      return;
    }

    bool foundScheduleRoute = false;
    Navigator.of(context).popUntil((route) {
      if (route.settings.name == '/daily_schedule' ||
          route.settings.name == '/schedule_daily') {
        foundScheduleRoute = true;
        return true;
      }
      return route.isFirst;
    });

    if (!foundScheduleRoute && mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ScheduleViewDailyPage(
            studentId: widget.studentId,
          ),
        ),
      );
    }
  }

  void _onEmotionTap(String label) {
    setState(() {
      _selectedEmotion = label;
    });
    widget.onSelectEmotion?.call(label);
    _returnToDailySchedule(label);
  }

  void _onFinishTap() {
    _returnToDailySchedule(_selectedEmotion);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _accessibilityInfo,
      builder: (context, _) {
        final Color bgColor = _accessibilityInfo.backgroundColor;
        final Color textCol = _accessibilityInfo.textColor;
        final Color primary = _accessibilityInfo.primaryColor;
        final Color cardBg = _accessibilityInfo.cardColor;
        final Color softPill = _accessibilityInfo.softPillColor;
        final Color tileBg = _accessibilityInfo.isDarkMode
            ? cardBg
            : const Color(0xFFE7E2DF);
        final double btnScale = _accessibilityInfo.buttonScale.clamp(0.85, 1.25);
        final double fScale = _accessibilityInfo.fontScale;

        return Scaffold(
          backgroundColor: bgColor,
          appBar: const SeluvisAppBar(
            title: 'Tarea terminada!',
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 18, 22, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTrafficLightColumn(),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            '¿Qué has sentido\nrealizando esta\ntarea?',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 22 * fScale,
                              height: 1.25,
                              fontWeight: FontWeight.w400,
                              color: textCol,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _emotions.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 22,
                      mainAxisSpacing: 18,
                      childAspectRatio: 1.05,
                    ),
                    itemBuilder: (context, index) {
                      final option = _emotions[index];
                      final picto = _emotionPictograms[index];
                      final bool isSelected = _selectedEmotion == option.label;

                      return InkWell(
                        borderRadius: BorderRadius.circular(24),
                        onTap: () => _onEmotionTap(option.label),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Expanded(
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 140),
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? primary.withValues(alpha: 0.25)
                                      : tileBg,
                                  borderRadius: BorderRadius.circular(24),
                                  border: isSelected
                                      ? Border.all(color: primary, width: 3.0)
                                      : null,
                                ),
                                child: picto != null
                                    ? Image.network(
                                  picto.imageUrl,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => Icon(
                                    option.fallbackIcon,
                                    size: 56 * btnScale,
                                    color: textCol,
                                  ),
                                )
                                    : Icon(
                                  option.fallbackIcon,
                                  size: 56 * btnScale,
                                  color: textCol,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              option.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 17 * fScale,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: textCol,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 28),

                  Align(
                    alignment: Alignment.centerRight,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: _onFinishTap,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_pictoAcabar != null)
                              Image.network(
                                _pictoAcabar!.imageUrl,
                                width: 64 * btnScale,
                                height: 52 * btnScale,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Icon(
                                  Icons.front_hand_outlined,
                                  size: 48 * btnScale,
                                  color: textCol,
                                ),
                              )
                            else
                              Icon(
                                Icons.front_hand_outlined,
                                size: 48 * btnScale,
                                color: textCol,
                              ),
                            const SizedBox(height: 2),
                            Text(
                              'Acabar',
                              style: TextStyle(
                                fontSize: 18 * fScale,
                                fontWeight: FontWeight.w400,
                                color: textCol,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: Container(
            color: cardBg.withValues(alpha: 0.9),
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              children: [
                Icon(
                  Icons.copyright,
                  size: 14,
                  color: softPill == textCol ? textCol : Colors.black87,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Copyright Seluvis, 2026',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _accessibilityInfo.isDarkMode
                          ? textCol
                          : Colors.black87,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTrafficLightColumn() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildTrafficLightNode(
          color: const Color(0xFFFF2A00),
          faceIcon: Icons.sentiment_very_dissatisfied_rounded,
        ),
        _buildTrafficLightConnector(const Color(0xFFFF8800)),
        _buildTrafficLightNode(
          color: const Color(0xFFFFB700),
          faceIcon: Icons.sentiment_neutral_rounded,
        ),
        _buildTrafficLightConnector(const Color(0xFFA8C600)),
        _buildTrafficLightNode(
          color: const Color(0xFF7CE800),
          faceIcon: Icons.sentiment_satisfied_alt_rounded,
        ),
      ],
    );
  }

  Widget _buildTrafficLightNode({
    required Color color,
    required IconData faceIcon,
  }) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.black, width: 2.2),
      ),
      alignment: Alignment.center,
      child: Icon(
        faceIcon,
        size: 22,
        color: Colors.black,
      ),
    );
  }

  Widget _buildTrafficLightConnector(Color color) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: color,
        border: const Border.symmetric(
          vertical: BorderSide(color: Colors.black, width: 2.0),
        ),
      ),
    );
  }
}