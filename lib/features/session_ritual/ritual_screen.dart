import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/colors.dart';
import '../../widgets/characters/kiku_widget.dart';
import '../../widgets/characters/turtle_widget.dart';
import '../../widgets/common/large_button.dart';
import 'ritual_controller.dart';
import 'ritual_messages.dart';

/// Night-mode ritual screen.
///
/// Soft navy background, Kiku glow dimming 0.8 -> 0.2, Turtle yawning, the
/// active ritual messages cycled through. Only child-accessible button is
/// "Selamat tidur" which exits to /child (locked) or closes the app. A small
/// lock icon allows a parent to enter their PIN to extend time.
class RitualScreen extends ConsumerStatefulWidget {
  const RitualScreen({super.key});

  @override
  ConsumerState<RitualScreen> createState() => _RitualScreenState();
}

class _RitualScreenState extends ConsumerState<RitualScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _dimmer;
  int _messageIndex = 0;

  @override
  void initState() {
    super.initState();
    _dimmer = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    );
    // Smooth glow rebuilds each frame.
    _dimmer.addListener(() {
      if (mounted) setState(() {});
    });
    _dimmer.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() {
          _messageIndex =
              (_messageIndex + 1) % _activeMessages().length.clamp(1, 99);
        });
        _dimmer.forward(from: 0);
      }
    });
    _dimmer.forward();
  }

  List<String> _activeMessages() {
    final ids = ref.read(ritualControllerProvider).activeMessageIds();
    return ids.isEmpty
        ? defaultRitualMessages.where((m) => m.defaultEnabled).map((m) => m.id).toList()
        : ids;
  }

  RitualMessage _currentMessage() {
    final ids = _activeMessages();
    if (ids.isEmpty) return defaultRitualMessages.first;
    final i = _messageIndex % ids.length;
    final id = ids[i];
    return defaultRitualMessages.firstWhere(
      (m) => m.id == id,
      orElse: () => defaultRitualMessages.first,
    );
  }

  @override
  void dispose() {
    _dimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final glow = 0.8 - 0.6 * _dimmer.value;
    final msg = _currentMessage();
    return Scaffold(
      backgroundColor: EunaColors.softNavyDeep,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(
              top: 40,
              left: 0,
              right: 0,
              child: Center(
                child: KikuWidget(size: 160, glowIntensity: glow),
              ),
            ),
            Positioned(
              bottom: 200,
              left: 0,
              right: 0,
              child: Center(
                child: TurtleWidget(size: 110, yawning: true),
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              bottom: 130,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    msg.idText,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: EunaColors.warmCream,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    msg.english,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: EunaColors.warmCream.withValues(alpha: 0.7),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              bottom: 40,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  LargeButton(
                    label: 'Selamat tidur',
                    icon: Icons.bedtime,
                    backgroundColor: EunaColors.lilacDeep,
                    foregroundColor: EunaColors.warmCream,
                    onPressed: () => context.go('/child'),
                  ),
                  IconButton(
                    iconSize: 28,
                    icon: Icon(Icons.lock_outline,
                        color: EunaColors.warmCream.withValues(alpha: 0.7)),
                    onPressed: () => context.push('/parent/pin'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
