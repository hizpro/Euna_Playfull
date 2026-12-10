import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/config/app_config.dart';
import 'bubble_painter.dart';

/// Soft "pop" sound effect when a child taps a bubble. Uses [just_audio].
///
/// In production this loads `assets/audio/bubble_pop.mp3`. If the asset is
/// missing it silently no-ops so the bubble UI still works.
class BubbleAudio {
  BubbleAudio._();
  static final BubbleAudio instance = BubbleAudio._();

  final AudioPlayer _player = AudioPlayer();
  bool _loaded = false;
  bool _enabled = AppConfig.bubbleSoundDefault;

  Future<void> load() async {
    if (_loaded) return;
    try {
      await _player.setAsset('assets/audio/bubble_pop.mp3');
      await _player.setVolume(0.4);
      _loaded = true;
    } catch (_) {
      // Asset optional; ignore.
    }
  }

  void setEnabled(bool enabled) {
    _enabled = enabled;
  }

  Future<void> pop() async {
    if (!_enabled) return;
    if (!_loaded) await load();
    if (!_loaded) return;
    try {
      await _player.seek(Duration.zero);
      await _player.play();
    } catch (_) {
      // Ignore audio failures.
    }
  }

  Future<void> dispose() => _player.dispose();
}

/// Riverpod-held bubble settings, persisted via the settings dao elsewhere.
class BubbleSettings {
  const BubbleSettings({
    this.enabled = AppConfig.bubblesEnabledDefault,
    this.sound = AppConfig.bubbleSoundDefault,
    this.effects = AppConfig.bubbleEffectsDefault,
  });
  final bool enabled;
  final bool sound;
  final bool effects;

  BubbleSettings copyWith({bool? enabled, bool? sound, bool? effects}) =>
      BubbleSettings(
        enabled: enabled ?? this.enabled,
        sound: sound ?? this.sound,
        effects: effects ?? this.effects,
      );
}

class BubbleSettingsNotifier extends StateNotifier<BubbleSettings> {
  BubbleSettingsNotifier() : super(const BubbleSettings());

  void setEnabled(bool v) => state = state.copyWith(enabled: v);
  void setSound(bool v) {
    state = state.copyWith(sound: v);
    BubbleAudio.instance.setEnabled(v);
  }

  void setEffects(bool v) => state = state.copyWith(effects: v);
}

final bubbleSettingsProvider =
    StateNotifierProvider<BubbleSettingsNotifier, BubbleSettings>(
  (ref) => BubbleSettingsNotifier(),
);
