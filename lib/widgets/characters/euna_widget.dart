import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/colors.dart';

/// EUNA - a cute expressive Asian toddler girl, curious and cheerful.
///
/// Drawn entirely with [CustomPainter]: round face, dark hair with a small
/// bun, large glossy eyes with white highlight, rosy cheeks, smiling mouth,
/// yellow shirt under sky-blue overalls, and an optional waving arm.
///
/// No external assets are required.
class EunaWidget extends StatefulWidget {
  const EunaWidget({
    super.key,
    this.size = 120,
    this.waving = false,
  });

  /// Logical size; the widget is rendered in a square of [size] x [size].
  final double size;
  final bool waving;

  @override
  State<EunaWidget> createState() => _EunaWidgetState();
}

class _EunaWidgetState extends State<EunaWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _wave;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _wave = Tween<double>(begin: -0.35, end: 0.35).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    if (widget.waving) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant EunaWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.waving && !oldWidget.waving) {
      _controller.repeat(reverse: true);
    } else if (!widget.waving && oldWidget.waving) {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _wave,
      builder: (context, child) => child!,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: CustomPaint(
          painter: _EunaPainter(
            size: widget.size,
            waving: widget.waving ? _wave.value : 0,
          ),
        ),
      ),
    );
  }
}

class _EunaPainter extends CustomPainter {
  _EunaPainter({required this.size, required this.waving});

  final double size;
  final double waving; // radians, 0 when not waving

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final s = size;
    final center = Offset(s / 2, s / 2);
    final radius = s * 0.42;

    canvas.save();
    canvas.translate(center.dx, center.dy);

    // ---- Body: yellow shirt + sky-blue overalls --------------------------
    _drawBody(canvas, s);

    // ---- Head ----------------------------------------------------------
    _drawHairBack(canvas, radius);

    // Face fill (warm peach)
    final facePaint = Paint()
      ..color = const Color(0xFFFBDDB7)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset.zero, radius, facePaint);

    // Ears
    canvas.drawCircle(
      Offset(-radius * 0.92, radius * 0.05),
      radius * 0.18,
      facePaint,
    );
    canvas.drawCircle(
      Offset(radius * 0.92, radius * 0.05),
      radius * 0.18,
      facePaint,
    );

    // Hair top (dark brown, with a soft fringe).
    _drawHairTop(canvas, radius);

    // Hair bun on top-left
    _drawBun(canvas, radius);

    // Rosy cheeks
    final cheekPaint = Paint()
      ..color = EunaColors.coral.withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(-radius * 0.45, radius * 0.28),
      radius * 0.18,
      cheekPaint,
    );
    canvas.drawCircle(
      Offset(radius * 0.45, radius * 0.28),
      radius * 0.18,
      cheekPaint,
    );

    // Eyes: large dark iris + white highlight + soft outline
    _drawEye(canvas, Offset(-radius * 0.30, -radius * 0.05), radius);
    _drawEye(canvas, Offset(radius * 0.30, -radius * 0.05), radius);

    // Smile
    final smilePaint = Paint()
      ..color = EunaColors.coralDeep
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.07
      ..strokeCap = StrokeCap.round;
    final smilePath = Path();
    smilePath.moveTo(-radius * 0.22, radius * 0.32);
    smilePath.quadraticBezierTo(
      0,
      radius * 0.55,
      radius * 0.22,
      radius * 0.32,
    );
    canvas.drawPath(smilePath, smilePaint);

    // ---- Waving arm -----------------------------------------------------
    if (waving.abs() > 0 || true) {
      // Always draw the arm; rotate when waving.
      canvas.save();
      canvas.translate(radius * 0.85, radius * 0.35);
      canvas.rotate(waving);
      _drawArm(canvas, radius);
      canvas.restore();
    }

    canvas.restore();
  }

  void _drawBody(Canvas canvas, double s) {
    final r = s * 0.42;
    // Yellow shirt shoulders.
    final shirtPaint = Paint()
      ..color = EunaColors.sunnyYellowDeep
      ..style = PaintingStyle.fill;
    final shirtPath = Path()
      ..moveTo(-r * 0.85, r * 1.05)
      ..quadraticBezierTo(0, r * 0.85, r * 0.85, r * 1.05)
      ..lineTo(r * 1.05, s * 0.55)
      ..lineTo(-r * 1.05, s * 0.55)
      ..close();
    canvas.drawPath(shirtPath, shirtPaint);

    // Sky-blue overalls (a rounded rectangle body).
    final overallsPaint = Paint()
      ..color = EunaColors.skyBlueDeep
      ..style = PaintingStyle.fill;
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(0, s * 0.40),
        width: r * 1.6,
        height: s * 0.32,
      ),
      const Radius.circular(16),
    );
    canvas.drawRRect(body, overallsPaint);

    // Overalls straps.
    final strapPaint = Paint()
      ..color = EunaColors.skyBlueDeep
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.18;
    canvas.drawLine(
      Offset(-r * 0.45, r * 0.65),
      Offset(-r * 0.30, s * 0.30),
      strapPaint,
    );
    canvas.drawLine(
      Offset(r * 0.45, r * 0.65),
      Offset(r * 0.30, s * 0.30),
      strapPaint,
    );

    // A little yellow star button.
    final starPaint = Paint()
      ..color = EunaColors.sunnyYellow
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(0, s * 0.40), r * 0.10, starPaint);
  }

  void _drawHairBack(Canvas canvas, double radius) {
    final hairPaint = Paint()
      ..color = const Color(0xFF3A2A2A)
      ..style = PaintingStyle.fill;
    // Back hair as a slightly larger circle behind the face.
    canvas.drawCircle(Offset.zero, radius * 1.06, hairPaint);
  }

  void _drawHairTop(Canvas canvas, double radius) {
    final hairPaint = Paint()
      ..color = const Color(0xFF2E1F1F)
      ..style = PaintingStyle.fill;
    // Top cap of hair with a soft fringe.
    final path = Path();
    path.moveTo(-radius * 0.95, -radius * 0.10);
    path.quadraticBezierTo(
      -radius * 0.55,
      -radius * 1.10,
      0,
      -radius * 1.05,
    );
    path.quadraticBezierTo(
      radius * 0.55,
      -radius * 1.10,
      radius * 0.95,
      -radius * 0.10,
    );
    // Fringe
    path.quadraticBezierTo(
      radius * 0.55,
      -radius * 0.45,
      radius * 0.30,
      -radius * 0.30,
    );
    path.quadraticBezierTo(
      radius * 0.10,
      -radius * 0.50,
      -radius * 0.10,
      -radius * 0.30,
    );
    path.quadraticBezierTo(
      -radius * 0.35,
      -radius * 0.50,
      -radius * 0.55,
      -radius * 0.30,
    );
    path.quadraticBezierTo(
      -radius * 0.75,
      -radius * 0.45,
      -radius * 0.95,
      -radius * 0.10,
    );
    canvas.drawPath(path, hairPaint);
  }

  void _drawBun(Canvas canvas, double radius) {
    final bunPaint = Paint()
      ..color = const Color(0xFF2E1F1F)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(-radius * 0.55, -radius * 0.95),
      radius * 0.22,
      bunPaint,
    );
    // Little red scrunchie around the bun.
    final scrunchie = Paint()
      ..color = EunaColors.coralDeep
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.06;
    canvas.drawCircle(
      Offset(-radius * 0.55, -radius * 0.95),
      radius * 0.22,
      scrunchie,
    );
  }

  void _drawEye(Canvas canvas, Offset center, double radius) {
    // White sclera.
    canvas.drawOval(
      Rect.fromCenter(center: center, width: radius * 0.28, height: radius * 0.36),
      Paint()..color = Colors.white,
    );
    // Iris (dark brown).
    final irisPaint = Paint()
      ..color = const Color(0xFF3A2A2A)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius * 0.13, irisPaint);
    // White highlight.
    canvas.drawCircle(
      Offset(center.dx + radius * 0.05, center.dy - radius * 0.05),
      radius * 0.05,
      Paint()..color = Colors.white,
    );
  }

  void _drawArm(Canvas canvas, double radius) {
    final armPaint = Paint()
      ..color = const Color(0xFFFBDDB7)
      ..style = PaintingStyle.fill;
    // Upper arm
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(radius * 0.15, radius * 0.30),
          width: radius * 0.28,
          height: radius * 0.55,
        ),
        const Radius.circular(12),
      ),
      armPaint,
    );
    // Hand
    canvas.drawCircle(
      Offset(radius * 0.15, radius * 0.58),
      radius * 0.16,
      armPaint,
    );
    // Tiny wave fingers hint (a small arc).
    final fingerPaint = Paint()
      ..color = const Color(0xFFE9C68F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.04
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(radius * 0.05, radius * 0.55),
      Offset(radius * 0.00, radius * 0.50),
      fingerPaint,
    );
    canvas.drawLine(
      Offset(radius * 0.22, radius * 0.55),
      Offset(radius * 0.28, radius * 0.50),
      fingerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _EunaPainter old) =>
      old.size != size || old.waving != waving;
}

/// Simple static entry point used by tests.
@visibleForTesting
CustomPainter eunaPainterForTest({double size = 120, double waving = 0}) =>
    _EunaPainter(size: size, waving: waving);

// Suppress unused import warnings if math not used.
// ignore: unused_element
double _deg(double d) => d * math.pi / 180;
