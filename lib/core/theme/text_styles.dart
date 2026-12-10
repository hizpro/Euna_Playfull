import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'colors.dart';

/// Centralised text styles. All sizes are logical pixels.
class EunaTextStyles {
  EunaTextStyles._();

  static TextStyle get displayLarge => GoogleFonts.nunito(
        fontSize: 40,
        fontWeight: FontWeight.w800,
        color: EunaColors.softNavy,
        height: 1.1,
      );

  static TextStyle get headlineMedium => GoogleFonts.nunito(
        fontSize: 28,
        fontWeight: FontWeight.w800,
        color: EunaColors.softNavy,
        height: 1.2,
      );

  static TextStyle get titleLarge => GoogleFonts.nunito(
        fontSize: 22,
        fontWeight: FontWeight.w800,
        color: EunaColors.softNavy,
      );

  static TextStyle get titleMedium => GoogleFonts.nunito(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: EunaColors.softNavy,
      );

  static TextStyle get bodyLarge => GoogleFonts.nunito(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: EunaColors.softNavy,
        height: 1.4,
      );

  static TextStyle get bodyMedium => GoogleFonts.nunito(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: EunaColors.softNavy,
        height: 1.4,
      );

  static TextStyle get bodySmall => GoogleFonts.nunito(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: EunaColors.softNavy,
        height: 1.3,
      );

  static TextStyle get labelLarge => GoogleFonts.nunito(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: EunaColors.softNavy,
        letterSpacing: 0.2,
      );

  static TextStyle get caption => GoogleFonts.nunito(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: EunaColors.softNavy.withValues(alpha: 0.7),
      );

  /// Italic byline used under the brand lockup.
  static TextStyle get byline => GoogleFonts.nunito(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        fontStyle: FontStyle.italic,
        color: EunaColors.softNavy.withValues(alpha: 0.7),
      );

  /// English subtitle under an Indonesian headline.
  static TextStyle englishSubtitle({Color? color}) => GoogleFonts.nunito(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: (color ?? EunaColors.softNavy).withValues(alpha: 0.65),
        height: 1.3,
      );
}
