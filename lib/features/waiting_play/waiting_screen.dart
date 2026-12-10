import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/colors.dart';
import 'kiku_progress.dart';

/// Soft waiting screen shown while Kiku "prepares" a video for the child.
///
/// Never uses the words "queue" or "download". Kiku's glow animates from
/// 0.3 -> 1.0 over [AppConfig.waitingGlowDuration]. If the wait exceeds
/// [AppConfig.waitingLongFallback], the "Kiku sleeping" fallback is shown.
class WaitingScreen extends ConsumerStatefulWidget {
  const WaitingScreen({super.key});

  @override
  ConsumerState<WaitingScreen> createState() => _WaitingScreenState();
}

class _WaitingScreenState extends ConsumerState<WaitingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glow;
  late final Animation<double> _glowCurve;
  bool _longFallback = false;

  @override
  void initState() {
    super.initState();
    _glow = AnimationController(
      vsync: this,
      duration: AppConfig.waitingGlowDuration,
    );
    _glowCurve = CurvedAnimation(parent: _glow, curve: Curves.easeInOut);
    _glow.forward();
    Future.delayed(AppConfig.waitingLongFallback, () {
      if (mounted) setState(() => _longFallback = true);
    });
  }

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_longFallback) {
      return _KikuSleepingScreen();
    }
    return Scaffold(
      backgroundColor: EunaColors.warmCream,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedBuilder(
              animation: _glowCurve,
              builder: (context, _) {
                final g = 0.3 + 0.7 * _glowCurve.value;
                return KikuProgress(glowIntensity: g);
              },
            ),
            const SizedBox(height: 24),
            const Text(
              'Kiku sedang menyiapkan video',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: EunaColors.softNavy,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'Kiku is getting the video ready',
              style: TextStyle(
                fontSize: 13,
                color: EunaColors.softNavy.withValues(alpha: 0.6),
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KikuSleepingScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: EunaColors.warmCream,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const KikuProgress(glowIntensity: 0.15),
            const SizedBox(height: 24),
            const Text(
              'Kiku sedang tidur, coba lagi nanti',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: EunaColors.softNavy,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
