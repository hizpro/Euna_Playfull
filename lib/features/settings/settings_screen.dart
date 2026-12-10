import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/platform/platform_channels.dart';
import '../../core/theme/colors.dart';
import '../../features/bubble_game/bubble_audio.dart';
import '../../features/emergency_call/emergency_call_button.dart';
import '../../widgets/common/toggle_switch.dart';

/// Persistent-ish app settings used by the parent settings screen. Persisted
/// to the settings DAO in production; here held in-memory for simplicity with
/// the DAO as the durable store.
class AppSettingsState {
  const AppSettingsState({
    this.bubblesEnabled = AppConfig.bubblesEnabledDefault,
    this.bubbleSound = AppConfig.bubbleSoundDefault,
    this.bubbleEffects = AppConfig.bubbleEffectsDefault,
    this.waitingPlayEnabled = true,
    this.waitingLongFallbackSeconds = 120,
    this.flagSecure = AppConfig.flagSecureDefault,
    this.storageSafetyReserveMb = AppConfig.storageSafetyReserveMb,
    this.storageLimitMb = AppConfig.storageLimitMb,
    this.wifiOnlyDownloads = AppConfig.wifiOnlyDownloadsDefault,
    this.emergencyCallEnabled = AppConfig.emergencyCallEnabledDefault,
  });

  final bool bubblesEnabled;
  final bool bubbleSound;
  final bool bubbleEffects;
  final bool waitingPlayEnabled;
  final int waitingLongFallbackSeconds;
  final bool flagSecure;
  final int storageSafetyReserveMb;
  final int storageLimitMb;
  final bool wifiOnlyDownloads;
  final bool emergencyCallEnabled;

  AppSettingsState copyWith({
    bool? bubblesEnabled,
    bool? bubbleSound,
    bool? bubbleEffects,
    bool? waitingPlayEnabled,
    int? waitingLongFallbackSeconds,
    bool? flagSecure,
    int? storageSafetyReserveMb,
    int? storageLimitMb,
    bool? wifiOnlyDownloads,
    bool? emergencyCallEnabled,
  }) =>
      AppSettingsState(
        bubblesEnabled: bubblesEnabled ?? this.bubblesEnabled,
        bubbleSound: bubbleSound ?? this.bubbleSound,
        bubbleEffects: bubbleEffects ?? this.bubbleEffects,
        waitingPlayEnabled: waitingPlayEnabled ?? this.waitingPlayEnabled,
        waitingLongFallbackSeconds:
            waitingLongFallbackSeconds ?? this.waitingLongFallbackSeconds,
        flagSecure: flagSecure ?? this.flagSecure,
        storageSafetyReserveMb:
            storageSafetyReserveMb ?? this.storageSafetyReserveMb,
        storageLimitMb: storageLimitMb ?? this.storageLimitMb,
        wifiOnlyDownloads: wifiOnlyDownloads ?? this.wifiOnlyDownloads,
        emergencyCallEnabled:
            emergencyCallEnabled ?? this.emergencyCallEnabled,
      );
}

class AppSettingsNotifier extends StateNotifier<AppSettingsState> {
  AppSettingsNotifier(this._ref) : super(const AppSettingsState());
  final Ref _ref;

  void setBubblesEnabled(bool v) {
    state = state.copyWith(bubblesEnabled: v);
    _ref.read(bubbleSettingsProvider.notifier).setEnabled(v);
  }

  void setBubbleSound(bool v) {
    state = state.copyWith(bubbleSound: v);
    _ref.read(bubbleSettingsProvider.notifier).setSound(v);
  }

  void setBubbleEffects(bool v) {
    state = state.copyWith(bubbleEffects: v);
    _ref.read(bubbleSettingsProvider.notifier).setEffects(v);
  }

  void setWaitingPlay(bool v) => state = state.copyWith(waitingPlayEnabled: v);
  void setWaitingLongFallback(int seconds) =>
      state = state.copyWith(waitingLongFallbackSeconds: seconds);
  void setFlagSecure(bool v) => state = state.copyWith(flagSecure: v);
  void setStorageReserve(int mb) =>
      state = state.copyWith(storageSafetyReserveMb: mb);
  void setStorageLimit(int mb) => state = state.copyWith(storageLimitMb: mb);
  void setWifiOnly(bool v) => state = state.copyWith(wifiOnlyDownloads: v);
  void setEmergencyCall(bool v) {
    state = state.copyWith(emergencyCallEnabled: v);
    _ref.read(emergencyCallEnabledProvider.notifier).state = v;
  }
}

final appSettingsProvider =
    StateNotifierProvider<AppSettingsNotifier, AppSettingsState>(
        (ref) => AppSettingsNotifier(ref));

/// Parent settings screen.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appSettingsProvider);
    final notifier = ref.read(appSettingsProvider.notifier);
    final platform = ref.read(platformChannelsProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Pengaturan', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 8),
        const _SectionHeader('Efek gelembung'),
        ToggleSwitch(
          label: 'Tampilkan gelembung',
          value: state.bubblesEnabled,
          onChanged: notifier.setBubblesEnabled,
        ),
        ToggleSwitch(
          label: 'Suara gelembung',
          value: state.bubbleSound,
          onChanged: notifier.setBubbleSound,
        ),
        ToggleSwitch(
          label: 'Efek visual gelembung',
          value: state.bubbleEffects,
          onChanged: notifier.setBubbleEffects,
        ),
        const SizedBox(height: 16),
        const _SectionHeader('Tunggu main'),
        ToggleSwitch(
          label: 'Aktifkan layar tunggu',
          subtitle: 'Layar "Kiku sedang menyiapkan video"',
          value: state.waitingPlayEnabled,
          onChanged: notifier.setWaitingPlay,
        ),
        Text('Batas tunggu sebelum "Kiku tidur": '
            '${state.waitingLongFallbackSeconds} detik'),
        Slider(
          min: 30,
          max: 300,
          divisions: 27,
          value: state.waitingLongFallbackSeconds.toDouble(),
          onChanged: (v) => notifier.setWaitingLongFallback(v.toInt()),
        ),
        const SizedBox(height: 16),
        const _SectionHeader('Keamanan & penyimpanan'),
        ToggleSwitch(
          label: 'Blokir tangkapan layar di pemutar',
          subtitle: 'FLAG_SECURE',
          value: state.flagSecure,
          onChanged: (v) async {
            notifier.setFlagSecure(v);
            try {
              await platform.setSecureFlag(v);
            } catch (_) {}
          },
        ),
        Text('Cadangan aman penyimpanan: ${state.storageSafetyReserveMb} MB'),
        Slider(
          min: 50,
          max: 1024,
          divisions: 19,
          value: state.storageSafetyReserveMb.toDouble(),
          onChanged: (v) => notifier.setStorageReserve(v.toInt()),
        ),
        Text('Batas penyimpanan unduhan: ${state.storageLimitMb} MB'),
        Slider(
          min: 256,
          max: 4096,
          divisions: 15,
          value: state.storageLimitMb.toDouble(),
          onChanged: (v) => notifier.setStorageLimit(v.toInt()),
        ),
        const SizedBox(height: 16),
        const _SectionHeader('Unduhan'),
        ToggleSwitch(
          label: 'Unduh hanya via Wi-Fi',
          value: state.wifiOnlyDownloads,
          onChanged: notifier.setWifiOnly,
        ),
        const SizedBox(height: 16),
        const _SectionHeader('Panggilan darurat'),
        ToggleSwitch(
          label: 'Aktifkan tombol panggilan darurat',
          subtitle: 'Hanya muncul bila ada kontak aktif',
          value: state.emergencyCallEnabled,
          onChanged: notifier.setEmergencyCall,
        ),
        const SizedBox(height: 24),
        TextButton(
          onPressed: () => context.push('/parent/about'),
          child: const Text('Tentang & Privasi'),
        ),
        const SizedBox(height: 8),
        Text(
          'Aplikasi: ${AppConfig.appId} v1.0.0+1',
          style: const TextStyle(fontSize: 12),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: EunaColors.skyBlueDeep,
        ),
      ),
    );
  }
}
