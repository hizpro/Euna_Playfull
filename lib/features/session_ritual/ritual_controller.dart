import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ritual_messages.dart';

/// Cycles through the active ritual messages and animates Kiku's glow
/// (dimming from 0.8 -> 0.2) over the session ritual.
class RitualController {
  RitualController(this._ref);
  final Ref _ref;

  /// Returns the ordered list of currently-enabled ritual message ids,
  /// followed by the optional custom message (if set).
  List<String> activeMessageIds() {
    final s = _ref.read(ritualSettingsProvider);
    return s.enabledIds;
  }
}

final ritualControllerProvider =
    Provider<RitualController>((ref) => RitualController(ref));
