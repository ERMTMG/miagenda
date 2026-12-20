import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../api/student_task_manager.dart';
import '../components/custom_app_bar.dart';
import '../components/error_window.dart';
import '../components/user_accesibility_info.dart';

class TaskFinishedEmotionPage extends StatefulWidget {
  final int? taskId;
  final String? taskTitle;
  final int? studentId;
  final String? studentName;
  final ValueChanged<String>? onSelectEmotion;
  final void Function(String? selectedEmotion)? onFinish;

  const TaskFinishedEmotionPage({
    super.key,
    this.taskId,
    this.taskTitle,
    this.studentId,
    this.studentName,
    this.onSelectEmotion,
    this.onFinish,
  });

  @override
  State<TaskFinishedEmotionPage> createState() =>
      _TaskFinishedEmotionPageState();
}

class _EmotionOption {
  final String label;
  final String apiValue;
  final String keyword;
  final IconData fallbackIcon;

  const _EmotionOption({
    required this.label,
    required this.apiValue,
    required this.keyword,
    required this.fallbackIcon,
  });
}

class _TaskFinishedEmotionPageState extends State<TaskFinishedEmotionPage> {
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();
  final ArasaacService _arasaacService = ArasaacService();
  final StudentTaskManager _taskManager = StudentTaskManager();

  static const List<_EmotionOption> _emotions = [
    _EmotionOption(
      label: 'Alegría',
      apiValue: 'happy',
      keyword: 'alegría',
      fallbackIcon: Icons.sentiment_satisfied_alt_rounded,
    ),
    _EmotionOption(
      label: 'Aburrimiento',
      apiValue: 'bored',
      keyword: 'aburrimiento',
      fallbackIcon: Icons.sentiment_neutral_rounded,
    ),
    _EmotionOption(
      label: 'Cansancio',
      apiValue: 'tired',
      keyword: 'cansancio',
      fallbackIcon: Icons.sentiment_dissatisfied_rounded,
    ),
    _EmotionOption(
      label: 'Miedo',
      apiValue: 'scared',
      keyword: 'miedo',
      fallbackIcon: Icons.sentiment_very_dissatisfied_rounded,
    ),
    _EmotionOption(
      label: 'Enfado',
      apiValue: 'angry',
      keyword: 'enfado',
      fallbackIcon: Icons.mood_bad_rounded,
    ),
    _EmotionOption(
      label: 'Tristeza',
      apiValue: 'bad',
      keyword: 'tristeza',
      fallbackIcon: Icons.sentiment_dissatisfied_outlined,
    ),
  ];

  final List<ArasaacPictogram?> _emotionPictograms =
  List<ArasaacPictogram?>.filled(_emotions.length, null);
  ArasaacPictogram? _pictoAcabar;

  String? _selectedEmotion;
  bool _isSubmitting = false;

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

  Future<void> _completeAndReturn(_EmotionOption? option) async {
    if (_isSubmitting) return;

    setState(() {
      _isSubmitting = true;
      if (option != null) {
        _selectedEmotion = option.label;
      }
    });

    final messenger = ScaffoldMessenger.of(context);

    if (widget.taskId != null) {
      final bool ok = await _taskManager.toggleTaskCompletion(
        widget.taskId!,
        completed: true,
        emotion: option?.apiValue,
      );

      if (!mounted) return;

      if (!ok) {
        setState(() => _isSubmitting = false);
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ErrorWindow(
              errorMessage: _taskManager.lastError ??
                  'No se pudo guardar el estado en el servidor',
              pictogramId: 38264,
            ),
          ),
        );
        return;
      }
    }

    if (option != null) {
      widget.onSelectEmotion?.call(option.label);
    }

    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          option != null
              ? '¡Tarea completada! (${option.label})'
              : '¡Tarea completada!',
        ),
        backgroundColor: const Color(0xFF4CAF50),
        duration: const Duration(seconds: 2),
      ),
    );

    if (widget.onFinish != null) {
      widget.onFinish!(option?.label);
      return;
    }

    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(<String, dynamic>{
        'completed': true,
        'emotion': option?.label,
        'apiEmotion': option?.apiValue,
      });
    }
  }

  void _onEmotionTap(_EmotionOption option) {
    _completeAndReturn(option);
  }

  void _onFinishTap() {
    _EmotionOption? selectedOption;
    if (_selectedEmotion != null) {
      for (final item in _emotions) {
        if (item.label == _selectedEmotion) {
          selectedOption = item;
          break;
        }
      }
    }
    _completeAndReturn(selectedOption);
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
        final Color tileBg = _accessibilityInfo.isDarkMode
            ? cardBg
            : const Color(0xFFE7E2DF);
        final double btnScale = _accessibilityInfo.buttonScale.clamp(0.85, 1.25);
        final double fScale = _accessibilityInfo.fontScale;

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && !_isSubmitting) {
              Navigator.of(context).pop(null);
            }
          },
          child: Scaffold(
            backgroundColor: bgColor,
            appBar: const SeluvisAppBar(
              title: '¡Tarea terminada!',
            ),
            body: SafeArea(
              child: Stack(
                children: [
                  SingleChildScrollView(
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
                                child: Column(
                                  children: [
                                    Text(
                                      '¿Qué has sentido\nrealizando esta\ntarea?',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 22 * fScale,
                                        height: 1.25,
                                        fontWeight: FontWeight.w400,
                                        color: textCol,
                                      ),
                                    ),
                                    if (widget.taskTitle != null &&
                                        widget.taskTitle!.trim().isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color:
                                          primary.withValues(alpha: 0.16),
                                          borderRadius:
                                          BorderRadius.circular(14),
                                        ),
                                        child: Text(
                                          widget.taskTitle!.trim(),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 15 * fScale,
                                            fontWeight: FontWeight.w500,
                                            color: textCol,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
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
                          gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 22,
                            mainAxisSpacing: 18,
                            childAspectRatio: 1.05,
                          ),
                          itemBuilder: (context, index) {
                            final option = _emotions[index];
                            final picto = _emotionPictograms[index];
                            final bool isSelected =
                                _selectedEmotion == option.label;

                            return InkWell(
                              borderRadius: BorderRadius.circular(24),
                              onTap: _isSubmitting
                                  ? null
                                  : () => _onEmotionTap(option),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: AnimatedContainer(
                                      duration:
                                      const Duration(milliseconds: 140),
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? primary.withValues(alpha: 0.25)
                                            : tileBg,
                                        borderRadius: BorderRadius.circular(24),
                                        border: isSelected
                                            ? Border.all(
                                            color: primary, width: 3.0)
                                            : null,
                                      ),
                                      child: picto != null
                                          ? Image.network(
                                        picto.imageUrl,
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, __, ___) =>
                                            Icon(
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
                            onTap: _isSubmitting ? null : _onFinishTap,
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
                  if (_isSubmitting)
                    Container(
                      color: Colors.black26,
                      child: Center(
                        child: CircularProgressIndicator(color: primary),
                      ),
                    ),
                ],
              ),
            ),
            bottomNavigationBar: Container(
              color: cardBg.withValues(alpha: 0.9),
              padding:
              const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Row(
                children: [
                  Icon(
                    Icons.copyright,
                    size: 14,
                    color: _accessibilityInfo.isDarkMode
                        ? textCol
                        : Colors.black87,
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