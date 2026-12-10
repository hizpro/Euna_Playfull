import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'bubble_audio.dart';
import 'bubble_painter.dart';

/// A floating bubble layer that sits behind child screens. Bubbles drift
/// upward, sway gently, and pop (with a soft sound) when the child taps them.
///
/// Wraps [child] in a Stack so the layer is non-intrusive.
class BubbleLayer extends ConsumerStatefulWidget {
  const BubbleLayer({super.key, required this.child, this.count = 4});
  final Widget child;
  final int count;

  @override
  ConsumerState<BubbleLayer> createState() => _BubbleLayerState();
}

class _BubbleLayerState extends ConsumerState<BubbleLayer>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final List<Bubble> _bubbles = [];
  Duration _lastElapsed = Duration.zero;
  final math.Random _rng = math.Random();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _seed());
    _ticker = createTicker(_onTick)..start();
  }

  void _seed() {
    if (!mounted) return;
    final size = context.size;
    if (size == null) return;
    _bubbles.clear();
    for (var i = 0; i < widget.count; i++) {
      _bubbles.add(_spawn(size));
    }
  }

  Bubble _spawn(Size size) {
    final palette = bubblePalette;
    return Bubble(
      center: Offset(
        _rng.nextDouble() * size.width,
        size.height + _rng.nextDouble() * size.height * 0.5,
      ),
      radius: 18 + _rng.nextDouble() * 28,
      color: palette[_rng.nextInt(palette.length)],
      speed: 18 + _rng.nextDouble() * 24,
      phase: _rng.nextDouble() * math.pi * 2,
    );
  }

  void _onTick(Duration elapsed) {
    final dt = elapsed - _lastElapsed;
    _lastElapsed = elapsed;
    if (dt == Duration.zero) return;
    final size = context.size;
    if (size == null) return;
    for (final b in _bubbles) {
      b.update(dt);
      if (b.center.dy < -b.radius) {
        // Respawn at bottom.
        b.center = Offset(
          _rng.nextDouble() * size.width,
          size.height + b.radius,
        );
        b.popped = false;
      }
    }
    setState(() {});
  }

  void _onTapDown(TapDownDetails details) {
    final settings = ref.read(bubbleSettingsProvider);
    if (!settings.enabled) return;
    for (final b in _bubbles) {
      if (b.popped) continue;
      final d = (b.center - details.localPosition).distance;
      if (d <= b.radius + 8) {
        setState(() => b.popped = true);
        if (settings.sound) {
          BubbleAudio.instance.pop();
        }
        // Respawn after a short delay.
        Future.delayed(const Duration(milliseconds: 600), () {
          if (!mounted) return;
          final size = context.size;
          if (size == null) return;
          b.center = Offset(
            _rng.nextDouble() * size.width,
            size.height + b.radius,
          );
          b.popped = false;
        });
        break;
      }
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(bubbleSettingsProvider);
    return Stack(
      children: [
        widget.child,
        if (settings.enabled && settings.effects)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTapDown: _onTapDown,
              child: CustomPaint(
                painter: BubblePainter(bubbles: _bubbles),
              ),
            ),
          ),
      ],
    );
  }
}
