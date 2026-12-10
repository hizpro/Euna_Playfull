import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/colors.dart';

/// Turtle - a friendly, slightly timid / comical sea turtle.
///
/// Round mint shell with a hexagon honeycomb pattern (a center hexagon plus
/// six surrounding hexagons), big gentle eyes, tiny flippers, and a small
/// mouth that opens when [yawning] is true.
class TurtleWidget extends StatelessWidget {
  const TurtleWidget({
    super.key,
    this.size = 120,
    this.yawning = false,
  });

  final double size;
  final bool yawning;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _TurtlePainter(size: size, yawning: yawning),
      ),
    );
  }
}

class _TurtlePainter extends CustomPainter {
  _TurtlePainter({required this.size, required this.yawning});

  final double size;
  final bool yawning;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final s = size;
    final center = Offset(s / 2, s * 0.52);
    final shellRadius = s * 0.32;

    canvas.save();
    canvas.translate(center.dx, center.dy);

    // ---- Flippers (behind shell) ---------------------------------------
    _drawFlippers(canvas, shellRadius);

    // ---- Head (peeks above the shell) ----------------------------------
    final headPaint = Paint()
      ..color = EunaColors.mintDeep
      ..style = PaintingStyle.fill;
    final headCenter = Offset(0, -shellRadius * 0.95);
    canvas.drawCircle(headCenter, shellRadius * 0.42, headPaint);

    // Head outline.
    canvas.drawCircle(
      headCenter,
      shellRadius * 0.42,
      Paint()
        ..color = EunaColors.softNavy.withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = shellRadius * 0.05,
    );

    // Eyes.
    _drawEye(canvas, headCenter + Offset(-shellRadius * 0.18, -shellRadius * 0.08), shellRadius);
    _drawEye(canvas, headCenter + Offset(shellRadius * 0.18, -shellRadius * 0.08), shellRadius);

    // Mouth.
    if (yawning) {
      // Open yawn: a dark oval.
      final yawnPaint = Paint()..color = const Color(0xFF7A3B33);
      canvas.drawOval(
        Rect.fromCenter(
          center: headCenter + Offset(0, shellRadius * 0.20),
          width: shellRadius * 0.30,
          height: shellRadius * 0.40,
        ),
        yawnPaint,
      );
      // Tiny tongue.
      canvas.drawOval(
        Rect.fromCenter(
          center: headCenter + Offset(0, shellRadius * 0.30),
          width: shellRadius * 0.16,
          height: shellRadius * 0.12,
        ),
        Paint()..color = EunaColors.coral,
      );
    } else {
      // Gentle smile.
      final mouthPaint = Paint()
        ..color = const Color(0xFF2C3E5A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = shellRadius * 0.06
        ..strokeCap = StrokeCap.round;
      final mouth = Path();
      mouth.moveTo(headCenter.dx - shellRadius * 0.12,
          headCenter.dy + shellRadius * 0.20);
      mouth.quadraticBezierTo(
        headCenter.dx,
        headCenter.dy + shellRadius * 0.30,
        headCenter.dx + shellRadius * 0.12,
        headCenter.dy + shellRadius * 0.20,
      );
      canvas.drawPath(mouth, mouthPaint);
    }

    // ---- Shell ---------------------------------------------------------
    final shellPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment(-0.2, -0.3),
        radius: 1.0,
        colors: [EunaColors.mint, EunaColors.mintDeep],
        stops: const [0.0, 1.0],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: shellRadius));
    canvas.drawCircle(Offset.zero, shellRadius, shellPaint);

    // Shell outline.
    canvas.drawCircle(
      Offset.zero,
      shellRadius,
      Paint()
        ..color = EunaColors.softNavy.withValues(alpha: 0.30)
        ..style = PaintingStyle.stroke
        ..strokeWidth = shellRadius * 0.06,
    );

    // Hexagon pattern: center + 6 surrounding.
    final hexPaint = Paint()
      ..color = EunaColors.mintDeep.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = shellRadius * 0.05;
    final hexFill = Paint()
      ..color = EunaColors.mint.withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;

    final hexRadius = shellRadius * 0.28;
    _drawHexagon(canvas, Offset.zero, hexRadius, hexPaint, hexFill);
    for (var i = 0; i < 6; i++) {
      final angle = i * 60.0 * 3.14159265 / 180.0;
      final dx = math.cos(angle) * hexRadius * 1.7;
      final dy = math.sin(angle) * hexRadius * 1.7;
      // Only draw if inside the shell.
      if (dx * dx + dy * dy <= (shellRadius * 0.78) * (shellRadius * 0.78)) {
        _drawHexagon(
            canvas, Offset(dx, dy), hexRadius * 0.9, hexPaint, hexFill);
      }
    }

    // Tiny spots around the shell rim for character.
    final spotPaint = Paint()..color = EunaColors.mintDeep.withValues(alpha: 0.7);
    for (var i = 0; i < 8; i++) {
      final angle = i * 45.0 * 3.14159265 / 180.0;
      canvas.drawCircle(
        Offset(
          math.cos(angle) * shellRadius * 0.92,
          math.sin(angle) * shellRadius * 0.92,
        ),
        shellRadius * 0.04,
        spotPaint,
      );
    }

    canvas.restore();
  }

  void _drawHexagon(
    Canvas canvas,
    Offset center,
    double radius,
    Paint outline,
    Paint fill,
  ) {
    final path = Path();
    for (var i = 0; i < 6; i++) {
      final angle = (60 * i - 30) * 3.14159265 / 180.0;
      final p = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, fill);
    canvas.drawPath(path, outline);
  }

  void _drawEye(Canvas canvas, Offset center, double shellRadius) {
    canvas.drawOval(
      Rect.fromCenter(
        center: center,
        width: shellRadius * 0.22,
        height: shellRadius * 0.28,
      ),
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      center,
      shellRadius * 0.10,
      Paint()..color = const Color(0xFF2C3E5A),
    );
    canvas.drawCircle(
      Offset(center.dx + shellRadius * 0.04, center.dy - shellRadius * 0.04),
      shellRadius * 0.04,
      Paint()..color = Colors.white,
    );
  }

  void _drawFlippers(Canvas canvas, double shellRadius) {
    final flipperPaint = Paint()
      ..color = EunaColors.mintDeep
      ..style = PaintingStyle.fill;
    // Front flippers (near head).
    for (final sign in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(sign * shellRadius * 0.85, -shellRadius * 0.55);
      canvas.rotate(sign * -0.8);
      final flipper = Path();
      flipper.moveTo(0, 0);
      flipper.quadraticBezierTo(
        sign * shellRadius * 0.6,
        -shellRadius * 0.3,
        sign * shellRadius * 0.7,
        shellRadius * 0.0,
      );
      flipper.quadraticBezierTo(
        sign * shellRadius * 0.4,
        shellRadius * 0.25,
        0,
        shellRadius * 0.15,
      );
      flipper.close();
      canvas.drawPath(flipper, flipperPaint);
      canvas.restore();
    }
    // Back flippers (near tail).
    for (final sign in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(sign * shellRadius * 0.7, shellRadius * 0.7);
      canvas.rotate(sign * 0.6);
      final flipper = Path();
      flipper.moveTo(0, 0);
      flipper.quadraticBezierTo(
        sign * shellRadius * 0.45,
        shellRadius * 0.2,
        sign * shellRadius * 0.5,
        shellRadius * 0.5,
      );
      flipper.quadraticBezierTo(
        sign * shellRadius * 0.2,
        shellRadius * 0.35,
        0,
        shellRadius * 0.1,
      );
      flipper.close();
      canvas.drawPath(flipper, flipperPaint);
      canvas.restore();
    }
    // Tail.
    final tail = Path();
    tail.moveTo(0, shellRadius * 0.85);
    tail.lineTo(-shellRadius * 0.12, shellRadius * 1.10);
    tail.lineTo(shellRadius * 0.12, shellRadius * 1.10);
    tail.close();
    canvas.drawPath(tail, flipperPaint);
  }

  @override
  bool shouldRepaint(covariant _TurtlePainter old) =>
      old.size != size || old.yawning != yawning;
}

/// Test-only painter accessor.
@visibleForTesting
CustomPainter turtlePainterForTest({
  double size = 120,
  bool yawning = false,
}) =>
    _TurtlePainter(size: size, yawning: yawning);
