import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'user_accesibility_info.dart';

class _CircleForwardArrowPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;

  const _CircleForwardArrowPainter({
    required this.color,
    this.strokeWidth = 3.2,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Offset center = Offset(w / 2, h / 2);
    final double radius = (w < h ? w : h) / 2 - strokeWidth / 2;

    // Círculo exterior
    final Paint circlePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..isAntiAlias = true;
    canvas.drawCircle(center, radius, circlePaint);

    // Flecha gruesa rellena apuntando a la derecha (del revés que la de atrás)
    final Paint arrowPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    final double leftX = w * 0.22;
    final double headLeftX = w * 0.50;
    final double rightX = w * 0.78;
    final double midY = h * 0.50;
    final double shaftHalfH = h * 0.085;
    final double headHalfH = h * 0.23;

    final Path arrowPath = Path()
      ..moveTo(rightX, midY)
      ..lineTo(headLeftX, midY - headHalfH)
      ..lineTo(headLeftX, midY - shaftHalfH)
      ..lineTo(leftX, midY - shaftHalfH)
      ..lineTo(leftX, midY + shaftHalfH)
      ..lineTo(headLeftX, midY + shaftHalfH)
      ..lineTo(headLeftX, midY + headHalfH)
      ..close();

    canvas.drawPath(arrowPath, arrowPaint);
  }

  @override
  bool shouldRepaint(covariant _CircleForwardArrowPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
  }
}

class _ImageForwardButtonIcon extends StatelessWidget {
  final double size;
  final Color color;

  const _ImageForwardButtonIcon({
    required this.size,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _CircleForwardArrowPainter(
        color: color,
        strokeWidth: size * 0.075,
      ),
    );
  }
}

class StandardForwardButton extends StatelessWidget {
  final Widget? destinationPage;
  final VoidCallback? onPressed;
  final bool replaceCurrent;
  final Object? popResult;
  final String label;

  const StandardForwardButton({
    super.key,
    this.destinationPage,
    this.onPressed,
    this.replaceCurrent = false,
    this.popResult,
    this.label = 'Siguiente',
  });

  void _handleTap(BuildContext context) {
    HapticFeedback.selectionClick();

    if (onPressed != null) {
      onPressed!();
      return;
    }

    if (destinationPage != null) {
      final route = MaterialPageRoute(builder: (_) => destinationPage!);
      if (replaceCurrent) {
        Navigator.of(context).pushReplacement(route);
      } else {
        Navigator.of(context).push(route);
      }
      return;
    }

    Navigator.of(context).pop(popResult);
  }

  @override
  Widget build(BuildContext context) {
    final accessibilityInfo = UserAccessibilityInfo();
    final bool isEnabled =
        onPressed != null ||
            destinationPage != null ||
            Navigator.of(context).canPop();

    return ListenableBuilder(
      listenable: accessibilityInfo,
      builder: (context, _) {
        final Color baseColor =
        accessibilityInfo.isDarkMode ? Colors.white : Colors.black;
        final Color iconColor =
        isEnabled ? baseColor : baseColor.withValues(alpha: 0.35);

        return Semantics(
          button: true,
          label: label,
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: isEnabled ? () => _handleTap(context) : null,
              child: Padding(
                padding: const EdgeInsets.all(4.0),
                child: _ImageForwardButtonIcon(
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