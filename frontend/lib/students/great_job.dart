import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../components/custom_app_bar.dart';
import '../components/user_accesibility_info.dart';
import '../animated_confetti.dart';
import 'daily_student_schedule.dart'; // Ajusta esta ruta si StudentSchedulePage está en otra carpeta

class GreatJobPage extends StatefulWidget {
  final String? taskTitle;
  final int? studentId;
  final String? studentName;
  final VoidCallback? onContinuePressed;

  const GreatJobPage({
    super.key,
    this.taskTitle,
    this.studentId,
    this.studentName,
    this.onContinuePressed,
  });

  @override
  State<GreatJobPage> createState() => _GreatJobPageState();
}

class _GreatJobPageState extends State<GreatJobPage> {
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();
  final ArasaacService _arasaacService = ArasaacService();

  ArasaacPictogram? _pictoCelebracion;
  bool _pictoFailed = false;

  @override
  void initState() {
    super.initState();
    _loadCelebrationPictogram();
  }

  Future<void> _loadCelebrationPictogram() async {
    try {
      final results = await _arasaacService.searchPictograms('muy bien');
      if (!mounted) return;
      if (results.isNotEmpty) {
        setState(() {
          _pictoCelebracion = results.first;
          _pictoFailed = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _pictoFailed = true;
      });
    }
  }

  void _handleContinue() {
    if (widget.onContinuePressed != null) {
      widget.onContinuePressed!();
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const StudentSchedulePage(),
      ),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _accessibilityInfo,
      builder: (context, _) {
        final bool isDark = _accessibilityInfo.isDarkMode;
        final Color bgColor =
        isDark ? _accessibilityInfo.backgroundColor : Colors.white;
        final Color textCol = _accessibilityInfo.textColor;
        final Color badgeColor = isDark
            ? Color.alphaBlend(
          const Color(0xFF77B475).withValues(alpha: 0.35),
          _accessibilityInfo.cardColor,
        )
            : const Color(0xFF77B475);
        final Color footerBg =
        isDark ? _accessibilityInfo.cardColor : const Color(0xFFD9D9D9);
        final double btnScale = _accessibilityInfo.buttonScale.clamp(0.85, 1.25);
        final double fScale = _accessibilityInfo.fontScale;

        return Scaffold(
          backgroundColor: bgColor,
          appBar: const SeluvisAppBar(
            title: 'Tarea terminada',
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 6),

                  // Ilustración central con lluvia de confeti
                  Center(
                    child: Semantics(
                      image: true,
                      label:
                      'Celebración por terminar la tarea con lluvia de confeti y serpentinas',
                      child: _buildCelebrationIllustration(
                        strokeColor: textCol,
                        btnScale: btnScale,
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Pastilla verde "¡Muy bien!"
                  Center(
                    child: Container(
                      constraints: BoxConstraints(
                        minWidth: 220 * btnScale,
                        minHeight: 74 * btnScale,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 30,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor,
                        borderRadius: BorderRadius.circular(32),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '¡Muy bien!',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 30 * fScale,
                          fontWeight: FontWeight.w400,
                          color: Colors.black,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Texto inferior "Has terminado la tarea"
                  Text(
                    'Has terminado la tarea',
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 22 * fScale,
                      fontWeight: FontWeight.w400,
                      color: textCol,
                    ),
                  ),

                  const SizedBox(height: 22),

                  // Botón circular con flecha derecha abajo a la derecha
                  Align(
                    alignment: Alignment.centerRight,
                    child: Semantics(
                      button: true,
                      label: 'Continuar tras terminar la tarea',
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _handleContinue,
                        child: Container(
                          width: 58 * btnScale,
                          height: 58 * btnScale,
                          decoration: BoxDecoration(
                            color: bgColor,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: textCol,
                              width: 3.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            size: 36 * btnScale,
                            color: textCol,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: Container(
            color: footerBg,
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

  Widget _buildCelebrationIllustration({
    required Color strokeColor,
    required double btnScale,
  }) {
    final double width = 260 * btnScale;
    final double height = 198 * btnScale;
    final bool showPicto = _pictoCelebracion != null && !_pictoFailed;

    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (!showPicto)
            CustomPaint(
              size: Size(width, height),
              painter: _CelebrationCharacterPainter(
                strokeColor: strokeColor,
              ),
            ),
          if (showPicto)
            Positioned(
              top: 44 * btnScale,
              child: SizedBox(
                width: 130 * btnScale,
                height: 130 * btnScale,
                child: Image.network(
                  _pictoCelebracion!.imageUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) {
                    if (!_pictoFailed) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) {
                          setState(() => _pictoFailed = true);
                        }
                      });
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),
          AnimatedConfetti(
            width: width,
            height: height,
          ),
          if (!showPicto) ...[
            Positioned(
              left: 44 * btnScale,
              top: 54 * btnScale,
              child: _ExclamationMark(
                character: '¡',
                scale: btnScale,
              ),
            ),
            Positioned(
              right: 44 * btnScale,
              top: 54 * btnScale,
              child: _ExclamationMark(
                character: '!',
                scale: btnScale,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ExclamationMark extends StatelessWidget {
  final String character;
  final double scale;

  const _ExclamationMark({
    required this.character,
    required this.scale,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      character,
      style: TextStyle(
        fontSize: 44 * scale,
        height: 1.0,
        fontWeight: FontWeight.w900,
        color: const Color(0xFFD92323),
      ),
    );
  }
}

class _CelebrationCharacterPainter extends CustomPainter {
  final Color strokeColor;

  const _CelebrationCharacterPainter({
    required this.strokeColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double cx = w * 0.50;

    final Paint outlinePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final Paint fillPaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.fill;

    final double headRadius = 21 * (w / 260);
    final Offset headCenter = Offset(cx, h * 0.41);
    canvas.drawCircle(headCenter, headRadius, outlinePaint);

    canvas.drawCircle(
      Offset(cx - headRadius * 0.34, headCenter.dy - headRadius * 0.15),
      2.2,
      fillPaint,
    );
    canvas.drawCircle(
      Offset(cx + headRadius * 0.34, headCenter.dy - headRadius * 0.15),
      2.2,
      fillPaint,
    );

    final Path smile = Path()
      ..moveTo(cx - headRadius * 0.42, headCenter.dy + headRadius * 0.24)
      ..quadraticBezierTo(
        cx,
        headCenter.dy + headRadius * 0.68,
        cx + headRadius * 0.42,
        headCenter.dy + headRadius * 0.24,
      );
    canvas.drawPath(smile, outlinePaint);

    final RRect torso = RRect.fromRectAndCorners(
      Rect.fromLTRB(
        cx - headRadius * 0.78,
        headCenter.dy + headRadius + 3,
        cx + headRadius * 0.78,
        h * 0.94,
      ),
      topLeft: const Radius.circular(14),
      topRight: const Radius.circular(14),
    );
    canvas.drawRRect(torso, fillPaint);

    final double leftHandX = cx - headRadius * 1.48;
    final double rightHandX = cx + headRadius * 1.48;
    final double handY = h * 0.64;

    canvas.drawLine(
      Offset(cx - headRadius * 0.72, headCenter.dy + headRadius + 14),
      Offset(leftHandX, handY + 12),
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7.0
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      Offset(cx + headRadius * 0.72, headCenter.dy + headRadius + 14),
      Offset(rightHandX, handY + 12),
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7.0
        ..strokeCap = StrokeCap.round,
    );

    _drawThumbsUpHand(
      canvas: canvas,
      center: Offset(leftHandX, handY),
      isLeft: true,
      scale: w / 260,
      strokeColor: strokeColor,
    );
    _drawThumbsUpHand(
      canvas: canvas,
      center: Offset(rightHandX, handY),
      isLeft: false,
      scale: w / 260,
      strokeColor: strokeColor,
    );
  }

  void _drawThumbsUpHand({
    required Canvas canvas,
    required Offset center,
    required bool isLeft,
    required double scale,
    required Color strokeColor,
  }) {
    final Paint bgPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    final Paint borderPaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeJoin = StrokeJoin.round;

    final double dir = isLeft ? 1.0 : -1.0;

    final RRect fist = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + 6 * scale),
        width: 15 * scale,
        height: 15 * scale,
      ),
      Radius.circular(5 * scale),
    );
    canvas.drawRRect(fist, bgPaint);
    canvas.drawRRect(fist, borderPaint);

    final RRect thumb = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(center.dx + dir * 3.5 * scale, center.dy - 6 * scale),
        width: 6.5 * scale,
        height: 12 * scale,
      ),
      Radius.circular(3.5 * scale),
    );
    canvas.drawRRect(thumb, bgPaint);
    canvas.drawRRect(thumb, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _CelebrationCharacterPainter oldDelegate) {
    return oldDelegate.strokeColor != strokeColor;
  }
}