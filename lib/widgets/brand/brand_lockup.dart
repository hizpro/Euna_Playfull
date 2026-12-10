import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/text_styles.dart';

/// The EUNA / SAFE WORLD brand lockup.
///
/// Renders "EUNA" large, "SAFE WORLD" directly beneath, and the smaller
/// italic byline "by hezekiahteam.com". Tagline optional.
class BrandLockup extends StatelessWidget {
  const BrandLockup({
    super.key,
    this.scale = 1.0,
    this.showTagline = true,
    this.alignment = CrossAxisAlignment.start,
    this.color,
  });

  /// 1.0 = display-large size; use 0.5 for the compact version in app bars.
  final double scale;
  final bool showTagline;
  final CrossAxisAlignment alignment;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ink = color ?? EunaColors.softNavy;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: alignment,
      children: [
        Text(
          'EUNA',
          style: GoogleFonts.nunito(
            fontSize: 32 * scale,
            fontWeight: FontWeight.w900,
            color: ink,
            height: 1.0,
            letterSpacing: 1.0,
          ),
        ),
        Text(
          'SAFE WORLD',
          style: GoogleFonts.nunito(
            fontSize: 18 * scale,
            fontWeight: FontWeight.w800,
            color: EunaColors.skyBlueDeep,
            height: 1.05,
            letterSpacing: 2.0,
          ),
        ),
        SizedBox(height: 4 * scale),
        Text(
          'by hezekiahteam.com',
          style: EunaTextStyles.byline.copyWith(
            fontSize: 12 * scale,
            color: ink.withValues(alpha: 0.7),
          ),
        ),
        if (showTagline) ...[
          SizedBox(height: 6 * scale),
          Text(
            'Little moments. A safer little world.',
            style: EunaTextStyles.englishSubtitle(color: ink).copyWith(
              fontStyle: FontStyle.italic,
              fontSize: 11 * scale,
            ),
          ),
        ],
      ],
    );
  }
}
