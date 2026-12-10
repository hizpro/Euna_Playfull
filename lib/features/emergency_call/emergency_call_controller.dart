import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/platform/platform_channels.dart';
import '../../core/errors/app_exceptions.dart';

/// Controller for the emergency-call shortcut. Wraps the `calling` platform
/// channel so the UI can launch an approved phone number.
class EmergencyCallController extends StateNotifier<bool> {
  EmergencyCallController(this._ref) : super(false);

  final Ref _ref;

  Future<void> launch(String phoneNumber) async {
    state = true;
    try {
      final platform = _ref.read(platformChannelsProvider);
      await platform.launchCall(phoneNumber);
    } on Exception catch (_) {
      // Surface failure to the caller via state; UI may show a snackbar.
      state = false;
      throw const ApiException('Tidak bisa memulai panggilan telepon', statusCode: 0);
    } finally {
      state = false;
    }
  }
}

final emergencyCallControllerProvider =
    StateNotifierProvider<EmergencyCallController, bool>(
        (ref) => EmergencyCallController(ref));
