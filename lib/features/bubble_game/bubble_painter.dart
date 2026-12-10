import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../core/theme/colors.dart';

/// A single floating bubble rendered by [BubblePainter].
class Bubble {
  Bubble({
    required this.center,
    required this.radius,
    required this.color,
    required this.speed,
    required this.phase,
    this.popped = false,
  });

  Offset center;
  final double radius;
  final Color color;
  final double speed; // vertical px / second upward
  final double phase; // horizontal sway phase
  bool popped;

  void update(Duration delta) {
    final dt = delta.inMicroseconds / 1000000.0;
    center = Offset(
      center.dx + math.sin(phase + DateTime.now().millisecondsSinceEpoch / 1200.0) * 8 * dt,
      center.dy - speed * dt,
    );
  }
}

/// Draws the floating, glossy bubbles. Each bubble is a translucent circle
/// with a soft white highlight.
class BubblePainter extends CustomPainter {
  BubblePainter({required this.bubbles});

  final List<Bubble> bubbles;

  @override
  void paint(Canvas canvas, Size size) {
    for (final b in bubbles) {
      if (b.popped) continue;
      // Body.
      final paint = Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.3),
          radius: 0.9,
          colors: [
            b.color.withValues(alpha: 0.35),
            b.color.withValues(alpha: 0.12),
            b.color.withValues(alpha: 0.02),
          ],
          stops: const [0.0, 0.6, 1.0],
        ).createShader(
            Rect.fromCircle(center: b.center, radius: b.radius));
      paint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
      canvas.drawCircle(b.center, b.radius, paint);

      // Rim.
      final rim = Paint()
        ..color = b.color.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;
      canvas.drawCircle(b.center, b.radius, rim);

      // Highlight.
      canvas.drawCircle(
        Offset(b.center.dx - b.radius * 0.35, b.center.dy - b.radius * 0.35),
        b.radius * 0.18,
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );
    }
  }

  @override
  bool shouldRepaint(covariant BubblePainter old) => true;
}

/// A palette of bubble colors tuned to the brand.
List<Color> bubblePalette = const [
  EunaColors.skyBlue,
  EunaColors.sunnyYellow,
  EunaColors.coral,
  EunaColors.mint,
  EunaColors.lilac,
];
