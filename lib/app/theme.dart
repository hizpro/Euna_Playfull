import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme/colors.dart';
import '../core/theme/dimensions.dart';
import '../core/theme/text_styles.dart';

/// Light theme used for child mode + parent mode (day).
final ThemeData eunaTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.light,
  scaffoldBackgroundColor: EunaColors.warmCream,
  colorScheme: const ColorScheme.light(
    primary: EunaColors.skyBlueDeep,
    onPrimary: EunaColors.warmCream,
    secondary: EunaColors.sunnyYellowDeep,
    onSecondary: EunaColors.softNavy,
    surface: EunaColors.warmCream,
    onSurface: EunaColors.softNavy,
    error: EunaColors.coralDeep,
    onError: EunaColors.warmCream,
  ),
  textTheme: GoogleFonts.nunitoTextTheme().copyWith(
    displayLarge: EunaTextStyles.displayLarge,
    headlineMedium: EunaTextStyles.headlineMedium,
    titleLarge: EunaTextStyles.titleLarge,
    bodyLarge: EunaTextStyles.bodyLarge,
    bodyMedium: EunaTextStyles.bodyMedium,
    labelLarge: EunaTextStyles.labelLarge,
  ),
  appBarTheme: AppBarTheme(
    backgroundColor: EunaColors.warmCream,
    foregroundColor: EunaColors.softNavy,
    elevation: 0,
    centerTitle: false,
    titleTextStyle: GoogleFonts.nunito(
      fontSize: 22,
      fontWeight: FontWeight.w800,
      color: EunaColors.softNavy,
    ),
  ),
  cardTheme: CardThemeData(
    color: EunaColors.warmCreamDeep,
    elevation: 0,
    margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(EunaDimensions.radiusCard),
    ),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      minimumSize: const Size(EunaDimensions.touchTarget, EunaDimensions.touchTarget),
      backgroundColor: EunaColors.skyBlueDeep,
      foregroundColor: EunaColors.warmCream,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(EunaDimensions.radiusButton),
      ),
      textStyle: GoogleFonts.nunito(
        fontSize: 18,
        fontWeight: FontWeight.w800,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(EunaDimensions.touchTarget, EunaDimensions.touchTarget),
      foregroundColor: EunaColors.softNavy,
      side: const BorderSide(color: EunaColors.softNavy, width: 1.5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(EunaDimensions.radiusButton),
      ),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: EunaColors.skyBlueDeep,
      textStyle: GoogleFonts.nunito(fontWeight: FontWeight.w700, fontSize: 16),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: EunaColors.warmCreamDeep,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(EunaDimensions.radiusField),
      borderSide: BorderSide.none,
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  ),
  dividerTheme: const DividerThemeData(
    color: EunaColors.warmCreamDeep,
    thickness: 1,
    space: 1,
  ),
  sliderTheme: SliderThemeData(
    activeTrackColor: EunaColors.skyBlueDeep,
    inactiveTrackColor: EunaColors.warmCreamDeep,
    thumbColor: EunaColors.sunnyYellowDeep,
    overlayColor: EunaColors.skyBlue.withValues(alpha: 0.18),
  ),
  switchTheme: SwitchThemeData(
    thumbColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
        return EunaColors.warmCream;
      }
      return EunaColors.softNavy;
    }),
    trackColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
        return EunaColors.mintDeep;
      }
      return EunaColors.warmCreamDeep;
    }),
    trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
  ),
);

/// Dark variant used for the night-mode ritual screen and "Kiku sleeping" screen.
final ThemeData eunaNightTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  scaffoldBackgroundColor: EunaColors.softNavyDeep,
  colorScheme: const ColorScheme.dark(
    primary: EunaColors.sunnyYellow,
    onPrimary: EunaColors.softNavyDeep,
    secondary: EunaColors.lilac,
    onSecondary: EunaColors.softNavyDeep,
    surface: EunaColors.softNavy,
    onSurface: EunaColors.warmCream,
    error: EunaColors.coralDeep,
    onError: EunaColors.warmCream,
  ),
  textTheme: GoogleFonts.nunitoTextTheme(ThemeData.dark().textTheme).copyWith(
    bodyLarge: EunaTextStyles.bodyLarge.copyWith(color: EunaColors.warmCream),
    headlineMedium: EunaTextStyles.headlineMedium.copyWith(color: EunaColors.warmCream),
  ),
);
