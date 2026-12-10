import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/colors.dart';

/// Kiku - EUNA's firefly companion.
///
/// A plush, rounded little creature (NOT a realistic insect): a soft teardrop
/// body, two big glossy eyes with white highlights, tiny translucent wings,
/// and a warm golden radial glow whose intensity scales with [glowIntensity]
/// (0.0 .. 1.0). The glow extends beyond the body via a blurred radial layer.
class KikuWidget extends StatelessWidget {
  const KikuWidget({
    super.key,
    this.size = 120,
    this.glowIntensity = 0.6,
    this.glowColor,
  });

  final double size;
  final double glowIntensity;
  final Color? glowColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _KikuPainter(
          size: size,
          glowIntensity: glowIntensity.clamp(0.0, 1.0),
          glowColor: glowColor ?? EunaColors.kikuGlow,
        ),
      ),
    );
  }
}

class _KikuPainter extends CustomPainter {
  _KikuPainter({
    required this.size,
    required this.glowIntensity,
    required this.glowColor,
  });

  final double size;
  final double glowIntensity;
  final Color glowColor;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final s = size;
    final center = Offset(s / 2, s / 2);
    final bodyRadius = s * 0.26;

    canvas.save();
    canvas.translate(center.dx, center.dy);

    // ---- Glow halo (drawn first, behind the body) ----------------------
    _drawGlow(canvas, bodyRadius);

    // ---- Wings (behind body) -------------------------------------------
    _drawWings(canvas, bodyRadius);

    // ---- Body ----------------------------------------------------------
    final bodyPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment(-0.2, -0.3),
        radius: 1.0,
        colors: [
          glowColor.withValues(alpha: 0.95),
          glowColor.withValues(alpha: 0.55),
        ],
        stops: const [0.0, 1.0],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: bodyRadius));
    canvas.drawCircle(Offset.zero, bodyRadius, bodyPaint);

    // Body outline
    final outline = Paint()
      ..color = EunaColors.kikuGlowDeep
      ..style = PaintingStyle.stroke
      ..strokeWidth = bodyRadius * 0.10;
    canvas.drawCircle(Offset.zero, bodyRadius, outline);

    // ---- Face ----------------------------------------------------------
    // Big glossy eyes.
    _drawEye(canvas, Offset(-bodyRadius * 0.30, -bodyRadius * 0.05), bodyRadius);
    _drawEye(canvas, Offset(bodyRadius * 0.30, -bodyRadius * 0.05), bodyRadius);

    // Tiny smile.
    final smilePaint = Paint()
      ..color = const Color(0xFF7A4A1F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = bodyRadius * 0.08
      ..strokeCap = StrokeCap.round;
    final smile = Path();
    smile.moveTo(-bodyRadius * 0.18, bodyRadius * 0.30);
    smile.quadraticBezierTo(
      0,
      bodyRadius * 0.45,
      bodyRadius * 0.18,
      bodyRadius * 0.30,
    );
    canvas.drawPath(smile, smilePaint);

    // Rosy cheeks.
    final cheek = Paint()..color = EunaColors.coral.withValues(alpha: 0.55);
    canvas.drawCircle(
      Offset(-bodyRadius * 0.55, bodyRadius * 0.15),
      bodyRadius * 0.12,
      cheek,
    );
    canvas.drawCircle(
      Offset(bodyRadius * 0.55, bodyRadius * 0.15),
      bodyRadius * 0.12,
      cheek,
    );

    // Tiny antennae (soft, plush - not spindly).
    final antPaint = Paint()
      ..color = EunaColors.kikuGlowDeep
      ..style = PaintingStyle.stroke
      ..strokeWidth = bodyRadius * 0.06
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(-bodyRadius * 0.25, -bodyRadius * 0.85),
      Offset(-bodyRadius * 0.45, -bodyRadius * 1.25),
      antPaint,
    );
    canvas.drawLine(
      Offset(bodyRadius * 0.25, -bodyRadius * 0.85),
      Offset(bodyRadius * 0.45, -bodyRadius * 1.25),
      antPaint,
    );
    canvas.drawCircle(
      Offset(-bodyRadius * 0.45, -bodyRadius * 1.30),
      bodyRadius * 0.10,
      Paint()..color = EunaColors.sunnyYellow,
    );
    canvas.drawCircle(
      Offset(bodyRadius * 0.45, -bodyRadius * 1.30),
      bodyRadius * 0.10,
      Paint()..color = EunaColors.sunnyYellow,
    );

    canvas.restore();
  }

  void _drawGlow(Canvas canvas, double bodyRadius) {
    if (glowIntensity <= 0.01) return;
    final glowRadius = bodyRadius * (1.6 + glowIntensity * 2.4);
    final glowPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 1.0,
        colors: [
          glowColor.withValues(alpha: 0.55 * glowIntensity),
          glowColor.withValues(alpha: 0.20 * glowIntensity),
          glowColor.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: glowRadius));
    // Soft blur for a fuzzy firefly glow.
    glowPaint.maskFilter =
        MaskFilter.blur(BlurStyle.normal, bodyRadius * 0.6);
    canvas.drawCircle(Offset.zero, glowRadius, glowPaint);
  }

  void _drawWings(Canvas canvas, double bodyRadius) {
    final wingPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;
    final wingOutline = Paint()
      ..color = EunaColors.lilacDeep.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = bodyRadius * 0.05;

    for (final sign in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(sign * bodyRadius * 0.4, -bodyRadius * 0.1);
      canvas.rotate(sign * -0.5);
      final wing = Path();
      wing.moveTo(0, 0);
      wing.quadraticBezierTo(
        sign * bodyRadius * 0.9,
        -bodyRadius * 0.7,
        sign * bodyRadius * 1.0,
        bodyRadius * 0.0,
      );
      wing.quadraticBezierTo(
        sign * bodyRadius * 0.6,
        bodyRadius * 0.35,
        0,
        0,
      );
      canvas.drawPath(wing, wingPaint);
      canvas.drawPath(wing, wingOutline);
      canvas.restore();
    }
  }

  void _drawEye(Canvas canvas, Offset center, double bodyRadius) {
    // White sclera.
    canvas.drawOval(
      Rect.fromCenter(
        center: center,
        width: bodyRadius * 0.32,
        height: bodyRadius * 0.40,
      ),
      Paint()..color = Colors.white,
    );
    // Iris.
    canvas.drawCircle(
      center,
      bodyRadius * 0.15,
      Paint()..color = const Color(0xFF2C3E5A),
    );
    // Highlight.
    canvas.drawCircle(
      Offset(center.dx + bodyRadius * 0.05, center.dy - bodyRadius * 0.05),
      bodyRadius * 0.06,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _KikuPainter old) =>
      old.size != size ||
      old.glowIntensity != glowIntensity ||
      old.glowColor != glowColor;
}

/// Test-only painter accessor.
@visibleForTesting
CustomPainter kikuPainterForTest({
  double size = 120,
  double glowIntensity = 0.6,
  Color? glowColor,
}) =>
    _KikuPainter(
      size: size,
      glowIntensity: glowIntensity,
      glowColor: glowColor ?? EunaColors.kikuGlow,
    );

// ignore: unused_element
double _deg(double d) => d * math.pi / 180;
