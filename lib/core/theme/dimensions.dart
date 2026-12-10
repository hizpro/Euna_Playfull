/// Layout dimensions for EUNA SAFE WORLD.
///
/// Children's hands need large, forgiving touch targets. The minimum tap
/// target across the child UI is [touchTarget] (64dp). All radii favour
/// generous rounding for a soft, friendly feel.
class EunaDimensions {
  EunaDimensions._();

  /// Minimum tap target for any interactive element in child mode.
  static const double touchTarget = 64.0;

  /// Larger hero buttons (play, big CTA).
  static const double touchTargetLarge = 88.0;

  // Corner radii
  static const double radiusSmall = 8.0;
  static const double radiusButton = 16.0;
  static const double radiusField = 16.0;
  static const double radiusCard = 20.0;
  static const double radiusHero = 28.0;

  // Spacing scale (4pt grid)
  static const double space4 = 4.0;
  static const double space8 = 8.0;
  static const double space12 = 12.0;
  static const double space16 = 16.0;
  static const double space20 = 20.0;
  static const double space24 = 24.0;
  static const double space32 = 32.0;

  // Common sizes
  static const double characterSmall = 64.0;
  static const double characterMedium = 120.0;
  static const double characterLarge = 200.0;

  static const double playlistCardHeight = 180.0;
  static const double videoCardHeight = 132.0;

  static const double pinKeySize = 72.0;
}
