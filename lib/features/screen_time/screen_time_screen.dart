import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/database/database.dart';
import '../../core/theme/colors.dart';
import '../../core/utilities/time_format.dart';
import '../../widgets/common/large_button.dart';
import '../../widgets/common/toggle_switch.dart';
import '../session_ritual/ritual_messages.dart';
import 'screen_time_controller.dart';

/// Parent screen-time configuration: daily limit slider, allowed time window,
/// break reminders, and the four ritual messages with toggles + custom text.
class ScreenTimeScreen extends ConsumerWidget {
  const ScreenTimeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(screenTimeSettingsProvider);
    final notifier = ref.read(screenTimeSettingsProvider.notifier);
    final ritual = ref.watch(ritualSettingsProvider);
    final ritualNotifier = ref.read(ritualSettingsProvider.notifier);
    final usageStream = ref.watch(usageDaoProvider).watchSecondsTodayStream();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Waktu Layar', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 8),
        StreamBuilder<int>(
          stream: usageStream,
          initialData: 0,
          builder: (context, snap) {
            final watchedSeconds = snap.data ?? 0;
            final watchedMin = watchedSeconds ~/ 60;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Hari ini: ${TimeFormat.minutesToId(watchedMin)} / '
                    '${TimeFormat.minutesToId(settings.dailyLimitMinutes)}'),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: (watchedMin / settings.dailyLimitMinutes)
                      .clamp(0.0, 1.0),
                  backgroundColor: EunaColors.warmCreamDeep,
                  color: EunaColors.skyBlueDeep,
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        Text('Batas harian: ${TimeFormat.minutesToId(settings.dailyLimitMinutes)}'),
        Slider(
          min: AppConfig.screenTimeMinMinutes.toDouble(),
          max: AppConfig.screenTimeMaxMinutes.toDouble(),
          divisions: (AppConfig.screenTimeMaxMinutes -
                  AppConfig.screenTimeMinMinutes) ~/
              5,
          value: settings.dailyLimitMinutes.toDouble(),
          onChanged: (v) => notifier.setDailyLimit(v.toInt()),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Expanded(child: Text('Jam aktif:')),
            _HourPicker(
              label: 'Mulai',
              hour: settings.windowStartHour,
              onChanged: notifier.setWindowStart,
            ),
            const SizedBox(width: 8),
            _HourPicker(
              label: 'Selesai',
              hour: settings.windowEndHour,
              onChanged: notifier.setWindowEnd,
            ),
          ],
        ),
        const SizedBox(height: 8),
        ToggleSwitch(
          label: 'Pengingat istirahat',
          subtitle: 'Berikan jeda pendek setiap beberapa menit',
          value: settings.breakReminders,
          onChanged: notifier.setBreakReminders,
        ),
        const SizedBox(height: 24),
        Text('Pesan ritual', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        ...defaultRitualMessages.map((m) {
          final enabled = ritual.enabledIds.contains(m.id);
          return ToggleSwitch(
            label: m.idText,
            subtitle: m.english,
            value: enabled,
            onChanged: (_) => ritualNotifier.toggle(m.id),
          );
        }),
        const SizedBox(height: 12),
        const Text('Pesan kustom (opsional)'),
        TextField(
          decoration: const InputDecoration(labelText: 'Pesan kustom (Indonesia)'),
          onChanged: ritualNotifier.setCustomId,
        ),
        TextField(
          decoration: const InputDecoration(labelText: 'Custom message (English)'),
          onChanged: ritualNotifier.setCustomEn,
        ),
        const SizedBox(height: 24),
        LargeButton(
          label: 'Uji ritual',
          icon: Icons.bedtime,
          secondary: true,
          onPressed: () => context.push('/child/ritual'),
        ),
      ],
    );
  }
}

class _HourPicker extends StatelessWidget {
  const _HourPicker({
    required this.label,
    required this.hour,
    required this.onChanged,
  });
  final String label;
  final int hour;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label),
        const SizedBox(width: 4),
        DropdownButton<int>(
          value: hour,
          items: [
            for (var h = 0; h < 24; h++)
              DropdownMenuItem(value: h, child: Text(TimeFormat.clock(h, 0))),
          ],
          onChanged: (v) => v == null ? null : onChanged(v),
        ),
      ],
    );
  }
}
