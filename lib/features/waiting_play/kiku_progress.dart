import 'package:flutter/material.dart';

import '../../core/theme/colors.dart';
import '../../widgets/characters/kiku_widget.dart';

/// Kiku at a given glow intensity, used by the waiting screen.
class KikuProgress extends StatelessWidget {
  const KikuProgress({super.key, required this.glowIntensity});

  final double glowIntensity;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Soft pulsing halo behind Kiku.
        Container(
          width: 220,
          height: 220,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                EunaColors.kikuGlow.withValues(alpha: 0.35 * glowIntensity),
                EunaColors.kikuGlow.withValues(alpha: 0.0),
              ],
              stops: const [0.0, 1.0],
            ),
          ),
        ),
        KikuWidget(size: 140, glowIntensity: glowIntensity),
      ],
    );
  }
}
