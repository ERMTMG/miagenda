import 'dart:math' as math;
import 'package:flutter/material.dart';

class AnimatedConfetti extends StatefulWidget {
  final double width;
  final double height;
  final Duration duration;

  const AnimatedConfetti({
    super.key,
    required this.width,
    required this.height,
    this.duration = const Duration(milliseconds: 5200),
  });

  @override
  State<AnimatedConfetti> createState() => _AnimatedConfettiState();
}

class _AnimatedConfettiState extends State<AnimatedConfetti>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant AnimatedConfetti oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
      if (!_controller.isAnimating) {
        _controller.repeat();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            size: Size(widget.width, widget.height),
            painter: _ConfettiRainPainter(
              progress: _controller.value,
            ),
          );
        },
      ),
    );
  }
}

class _ConfettiRainPainter extends CustomPainter {
  final double progress;

  const _ConfettiRainPainter({
    required this.progress,
  });

  double _pseudoRandom(int index, int salt) {
    final double x = math.sin(index * 12.9898 + salt * 78.233) * 43758.5453;
    return x - x.floor();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // Serpentinas con distintas velocidades y reaparición desplazada
    final List<_StreamerSpec> streamers = [
      _StreamerSpec(
        baseX: w * 0.14,
        startY: h * 0.04,
        length: h * 0.34,
        color: const Color(0xFF7B1418),
        loops: 2.1,
        amplitude: w * 0.038,
        speed: 1.0,
      ),
      _StreamerSpec(
        baseX: w * 0.27,
        startY: h * 0.31,
        length: h * 0.27,
        color: const Color(0xFF145A28),
        loops: 1.7,
        amplitude: w * 0.030,
        speed: 1.35,
      ),
      _StreamerSpec(
        baseX: w * 0.36,
        startY: h * 0.62,
        length: h * 0.22,
        color: const Color(0xFF8C6D1F),
        loops: 1.5,
        amplitude: w * 0.024,
        speed: 0.85,
      ),
      _StreamerSpec(
        baseX: w * 0.66,
        startY: h * 0.18,
        length: h * 0.22,
        color: const Color(0xFF8C6D1F),
        loops: 1.5,
        amplitude: w * 0.024,
        speed: 1.2,
      ),
      _StreamerSpec(
        baseX: w * 0.74,
        startY: h * 0.49,
        length: h * 0.27,
        color: const Color(0xFF145A28),
        loops: 1.7,
        amplitude: w * 0.030,
        speed: 0.92,
      ),
      _StreamerSpec(
        baseX: w * 0.87,
        startY: h * 0.78,
        length: h * 0.34,
        color: const Color(0xFF7B1418),
        loops: 2.1,
        amplitude: w * 0.038,
        speed: 1.45,
      ),
    ];

    for (int sIndex = 0; sIndex < streamers.length; sIndex++) {
      final s = streamers[sIndex];
      final Paint paint = Paint()
        ..color = s.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;

      final double travelRange = h + s.length;
      final double rawTravel = s.startY + progress * travelRange * s.speed;
      final int cycle = (rawTravel / travelRange).floor();
      final double topY = (rawTravel % travelRange) - s.length;

      final double respawnShiftX =
          (_pseudoRandom(sIndex + 20, cycle) - 0.5) * (w * 0.10);
      final double anchorX =
      (s.baseX + respawnShiftX).clamp(w * 0.04, w * 0.96);

      final Path path = Path();
      const int steps = 28;
      for (int i = 0; i <= steps; i++) {
        final double t = i / steps;
        final double py = topY + s.length * t;
        final double px = anchorX +
            math.sin((t * math.pi * 2 * s.loops) +
                (progress * math.pi * 2 * s.speed) +
                sIndex * 1.7) *
                s.amplitude;
        if (i == 0) {
          path.moveTo(px, py);
        } else {
          path.lineTo(px, py);
        }
      }
      canvas.drawPath(path, paint);
    }

    // Confeti con velocidades desfasadas para romper el efecto de repetición
    final List<_ConfettiDot> dots = [
      _ConfettiDot(w * 0.19, h * 0.04, const Color(0xFF2B6CB0), 1.15),
      _ConfettiDot(w * 0.06, h * 0.14, const Color(0xFFD69E2E), 0.85),
      _ConfettiDot(w * 0.21, h * 0.17, const Color(0xFFC53030), 1.40),
      _ConfettiDot(w * 0.15, h * 0.25, const Color(0xFF2F855A), 0.95),
      _ConfettiDot(w * 0.04, h * 0.33, const Color(0xFF805AD5), 1.30),
      _ConfettiDot(w * 0.22, h * 0.36, const Color(0xFF2B6CB0), 0.78),
      _ConfettiDot(w * 0.18, h * 0.45, const Color(0xFFD53F8C), 1.50),
      _ConfettiDot(w * 0.05, h * 0.49, const Color(0xFFD69E2E), 1.05),
      _ConfettiDot(w * 0.81, h * 0.04, const Color(0xFFD69E2E), 1.25),
      _ConfettiDot(w * 0.94, h * 0.14, const Color(0xFF2F855A), 0.88),
      _ConfettiDot(w * 0.79, h * 0.17, const Color(0xFF2B6CB0), 1.38),
      _ConfettiDot(w * 0.85, h * 0.25, const Color(0xFFC53030), 0.92),
      _ConfettiDot(w * 0.96, h * 0.33, const Color(0xFF2B6CB0), 1.45),
      _ConfettiDot(w * 0.78, h * 0.36, const Color(0xFFD53F8C), 0.82),
      _ConfettiDot(w * 0.82, h * 0.45, const Color(0xFFD69E2E), 1.32),
      _ConfettiDot(w * 0.95, h * 0.49, const Color(0xFF2F855A), 1.10),
    ];

    for (int i = 0; i < dots.length; i++) {
      final dot = dots[i];
      final double rawY = dot.y + progress * h * dot.speed;
      final int cycle = (rawY / h).floor();
      final double fallY = rawY % h;

      final double respawnShiftX =
          (_pseudoRandom(i, cycle) - 0.5) * (w * 0.09);
      final double swayX = (dot.x + respawnShiftX).clamp(w * 0.03, w * 0.97) +
          math.sin((progress * math.pi * 2 * dot.speed) + i * 1.3) * 3.5;

      canvas.drawCircle(
        Offset(swayX, fallY),
        2.4,
        Paint()..color = dot.color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiRainPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _StreamerSpec {
  final double baseX;
  final double startY;
  final double length;
  final Color color;
  final double loops;
  final double amplitude;
  final double speed;

  const _StreamerSpec({
    required this.baseX,
    required this.startY,
    required this.length,
    required this.color,
    required this.loops,
    required this.amplitude,
    required this.speed,
  });
}

class _ConfettiDot {
  final double x;
  final double y;
  final Color color;
  final double speed;

  const _ConfettiDot(this.x, this.y, this.color, this.speed);
}