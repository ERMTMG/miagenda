import 'package:flutter/material.dart';
import 'user_accesibility_info.dart';

class _CircleBackArrowPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;

  const _CircleBackArrowPainter({
    required this.color,
    this.strokeWidth = 3.2,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Offset center = Offset(w / 2, h / 2);
    final double radius = (w < h ? w : h) / 2 - strokeWidth / 2;

    // Círculo exterior negro
    final Paint circlePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..isAntiAlias = true;
    canvas.drawCircle(center, radius, circlePaint);

    // Flecha gruesa rellena apuntando a la izquierda (igual que la imagen)
    final Paint arrowPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    final double leftX = w * 0.22;
    final double headRightX = w * 0.50;
    final double rightX = w * 0.78;
    final double midY = h * 0.50;
    final double shaftHalfH = h * 0.085;
    final double headHalfH = h * 0.23;

    final Path arrowPath = Path()
      ..moveTo(leftX, midY)
      ..lineTo(headRightX, midY - headHalfH)
      ..lineTo(headRightX, midY - shaftHalfH)
      ..lineTo(rightX, midY - shaftHalfH)
      ..lineTo(rightX, midY + shaftHalfH)
      ..lineTo(headRightX, midY + shaftHalfH)
      ..lineTo(headRightX, midY + headHalfH)
      ..close();

    canvas.drawPath(arrowPath, arrowPaint);
  }

  @override
  bool shouldRepaint(covariant _CircleBackArrowPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
  }
}

class _ImageBackButtonIcon extends StatelessWidget {
  final double size;
  final Color color;

  const _ImageBackButtonIcon({
    required this.size,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _CircleBackArrowPainter(
        color: color,
        strokeWidth: size * 0.075,
      ),
    );
  }
}

/// El botón flotante que usas en casi todos los formularios
class FloatingBackButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final String label;

  const FloatingBackButton({
    super.key,
    this.onPressed,
    this.label = 'Volver',
  });

  @override
  Widget build(BuildContext context) {
    final accessibilityInfo = UserAccessibilityInfo();

    return ListenableBuilder(
      listenable: accessibilityInfo,
      builder: (context, _) {
        final Color iconColor =
        accessibilityInfo.isDarkMode ? Colors.white : Colors.black;

        return Semantics(
          button: true,
          label: label,
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onPressed ?? () => Navigator.pop(context),
              child: Padding(
                padding: const EdgeInsets.all(4.0),
                child: _ImageBackButtonIcon(
                  size: 48,
                  color: iconColor,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// El botón normal de volver (para meterlo dentro de Column o Align)
class StandardBackButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isLilac;

  const StandardBackButton({
    super.key,
    this.onPressed,
    this.isLilac = true,
  });

  @override
  Widget build(BuildContext context) {
    final accessibilityInfo = UserAccessibilityInfo();

    return ListenableBuilder(
      listenable: accessibilityInfo,
      builder: (context, _) {
        final Color iconColor =
        accessibilityInfo.isDarkMode ? Colors.white : Colors.black;

        return Semantics(
          button: true,
          label: 'Volver',
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onPressed ?? () => Navigator.pop(context),
              child: Padding(
                padding: const EdgeInsets.all(4.0),
                child: _ImageBackButtonIcon(
                  size: 46,
                  color: iconColor,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}