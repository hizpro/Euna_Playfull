import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One ritual message shown in the night-mode "going to bed" screen.
/// Each has an Indonesian primary line + English subtitle.
class RitualMessage {
  const RitualMessage({
    required this.id,
    required this.idText,
    required this.english,
    required this.defaultEnabled,
  });

  final String id; // stable key for storage
  final String idText;
  final String english;
  final bool defaultEnabled;
}

/// The four canonical ritual messages from the blueprint (Section 9 - Session
/// Ritual). Parents can toggle each + provide a custom variant.
const List<RitualMessage> defaultRitualMessages = [
  RitualMessage(
    id: 'ritual_kiku_sleep',
    idText: 'Kiku sudah ngantuk. Yuk temani Kiku tidur.',
    english: 'Kiku is sleepy. Let\'s help Kiku sleep.',
    defaultEnabled: true,
  ),
  RitualMessage(
    id: 'ritual_turtle_eat',
    idText: 'Kura-kura lapar. Yuk makan sayur biar kuat berenang.',
    english: 'Turtle is hungry. Let\'s eat veggies to grow strong.',
    defaultEnabled: true,
  ),
  RitualMessage(
    id: 'ritual_turtle_bath',
    idText: 'Kura-kura mau mandi. Ayo kita mandi juga!',
    english: 'Turtle wants to bathe. Let\'s wash up too!',
    defaultEnabled: false,
  ),
  RitualMessage(
    id: 'ritual_kiku_rest',
    idText: 'Kiku mau istirahat. Yuk main di luar dulu.',
    english: 'Kiku wants to rest. Let\'s play outside for a bit.',
    defaultEnabled: false,
  ),
];

/// State for the parent-tunable ritual configuration.
class RitualSettings {
  const RitualSettings({
    this.enabledIds = const [
      'ritual_kiku_sleep',
      'ritual_turtle_eat',
    ],
    this.customMessageId,
    this.customMessageEn,
  });

  final List<String> enabledIds;
  final String? customMessageId;
  final String? customMessageEn;

  RitualSettings copyWith({
    List<String>? enabledIds,
    String? customMessageId,
    String? customMessageEn,
  }) =>
      RitualSettings(
        enabledIds: enabledIds ?? this.enabledIds,
        customMessageId: customMessageId ?? this.customMessageId,
        customMessageEn: customMessageEn ?? this.customMessageEn,
      );
}

class RitualSettingsNotifier extends StateNotifier<RitualSettings> {
  RitualSettingsNotifier() : super(const RitualSettings());

  void toggle(String id) {
    final next = List<String>.from(state.enabledIds);
    if (next.contains(id)) {
      next.remove(id);
    } else {
      next.add(id);
    }
    state = state.copyWith(enabledIds: next);
  }

  void setCustomId(String? v) => state = state.copyWith(customMessageId: v);
  void setCustomEn(String? v) => state = state.copyWith(customMessageEn: v);
}

final ritualSettingsProvider =
    StateNotifierProvider<RitualSettingsNotifier, RitualSettings>(
        (ref) => RitualSettingsNotifier());
