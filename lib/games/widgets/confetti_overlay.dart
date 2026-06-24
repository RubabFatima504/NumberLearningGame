import 'dart:math';
import 'package:flutter/material.dart';

class ConfettiOverlay extends StatefulWidget {
  const ConfettiOverlay({super.key});

  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class _ConfettiOverlayState extends State<ConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  final List<_Particle> _particles = [];
  final _rng = Random();

  @override
  void initState() {
    super.initState();
    for (int i = 0; i < 60; i++) {
      _particles.add(_Particle(_rng));
    }
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))
      ..addListener(() => setState(() {}))
      ..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        size: MediaQuery.of(context).size,
        painter: _ConfettiPainter(_particles, _ctrl.value),
      ),
    );
  }
}

class _Particle {
  final double x;
  final double vy;
  final double vx;
  final double size;
  final Color color;
  final bool isCircle;

  _Particle(Random rng)
      : x = rng.nextDouble(),
        vy = 0.3 + rng.nextDouble() * 0.7,
        vx = (rng.nextDouble() - 0.5) * 0.4,
        size = 6 + rng.nextDouble() * 10,
        isCircle = rng.nextBool(),
        color = [
          const Color(0xFFFF5252),
          const Color(0xFFFFD740),
          const Color(0xFF69F0AE),
          const Color(0xFF40C4FF),
          const Color(0xFFEA80FC),
          const Color(0xFFFFAB40),
          Colors.white,
        ][rng.nextInt(7)];
}

class _ConfettiPainter extends CustomPainter {
  final List<_Particle> particles;
  final double progress;

  _ConfettiPainter(this.particles, this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final x = (p.x + p.vx * progress) * size.width;
      final y = p.vy * progress * size.height;
      final opacity = (1 - progress).clamp(0.0, 1.0);
      final paint = Paint()..color = p.color.withValues(alpha: opacity);
      if (p.isCircle) {
        canvas.drawCircle(Offset(x, y), p.size / 2, paint);
      } else {
        canvas.drawRect(
          Rect.fromCenter(center: Offset(x, y), width: p.size, height: p.size * 0.6),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.progress != progress;
}
