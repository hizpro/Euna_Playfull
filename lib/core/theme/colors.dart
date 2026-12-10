import 'package:flutter/material.dart';

/// EUNA SAFE WORLD brand palette.
///
/// Exact Color constants used across the app. Names mirror the blueprint
/// (Section "Theme & Visual Language"). Do not introduce ad-hoc colors; if a
/// new tint is needed, add it here.
class EunaColors {
  EunaColors._();

  // Primary sky / water tones
  static const Color skyBlue = Color(0xFF7EC8E3);
  static const Color skyBlueDeep = Color(0xFF4A90D9);

  // Warm sun tones
  static const Color sunnyYellow = Color(0xFFFFD56B);
  static const Color sunnyYellowDeep = Color(0xFFFFC93C);

  // Coral / skin warmth
  static const Color coral = Color(0xFFFF8B7E);
  static const Color coralDeep = Color(0xFFF26B5E);

  // Mint / Turtle / nature
  static const Color mint = Color(0xFFA8E6CF);
  static const Color mintDeep = Color(0xFF7DDDB3);

  // Lilac / night accents
  static const Color lilac = Color(0xFFC8A8E3);
  static const Color lilacDeep = Color(0xFFA98ED6);

  // Cream backgrounds
  static const Color warmCream = Color(0xFFFFF6E5);
  static const Color warmCreamDeep = Color(0xFFFBEED1);

  // Inks
  static const Color softNavy = Color(0xFF2C3E5A);
  static const Color softNavyDeep = Color(0xFF1F2D43);

  // Kiku firefly glow (golden)
  static const Color kikuGlow = Color(0xFFFFD66B);
  static const Color kikuGlowDeep = Color(0xFFFFB84D);

  /// Per-playlist accent palette - cycled by sort_order when no accent is set.
  static const List<Color> playlistAccents = [
    skyBlueDeep,
    coralDeep,
    mintDeep,
    lilacDeep,
    sunnyYellowDeep,
  ];

  /// Linear gradient helper for playlist cards / hero panels.
  static List<Color> gradientFor(int index) {
    final accent = playlistAccents[index % playlistAccents.length];
    return [accent, accent.withValues(alpha: 0.78)];
  }
}
