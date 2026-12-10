import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';

/// Parent-tunable screen-time limits.
class ScreenTimeSettings {
  const ScreenTimeSettings({
    this.dailyLimitMinutes = 60,
    this.windowStartHour = 7,
    this.windowEndHour = 20,
    this.breakReminders = true,
  });

  final int dailyLimitMinutes;
  final int windowStartHour;
  final int windowEndHour;
  final bool breakReminders;

  ScreenTimeSettings copyWith({
    int? dailyLimitMinutes,
    int? windowStartHour,
    int? windowEndHour,
    bool? breakReminders,
  }) =>
      ScreenTimeSettings(
        dailyLimitMinutes: dailyLimitMinutes ?? this.dailyLimitMinutes,
        windowStartHour: windowStartHour ?? this.windowStartHour,
        windowEndHour: windowEndHour ?? this.windowEndHour,
        breakReminders: breakReminders ?? this.breakReminders,
      );

  static int clampMinutes(int v) => v.clamp(
        AppConfig.screenTimeMinMinutes,
        AppConfig.screenTimeMaxMinutes,
      );
}

class ScreenTimeSettingsNotifier
    extends StateNotifier<ScreenTimeSettings> {
  ScreenTimeSettingsNotifier() : super(const ScreenTimeSettings());

  void setDailyLimit(int minutes) =>
      state = state.copyWith(dailyLimitMinutes: ScreenTimeSettings.clampMinutes(minutes));
  void setWindowStart(int hour) =>
      state = state.copyWith(windowStartHour: hour.clamp(0, 23));
  void setWindowEnd(int hour) =>
      state = state.copyWith(windowEndHour: hour.clamp(0, 23));
  void setBreakReminders(bool v) =>
      state = state.copyWith(breakReminders: v);
}

final screenTimeSettingsProvider =
    StateNotifierProvider<ScreenTimeSettingsNotifier, ScreenTimeSettings>(
        (ref) => ScreenTimeSettingsNotifier());
