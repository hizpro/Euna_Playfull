import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';

/// Wraps all native platform channels used by the app.
///
/// Each method maps 1:1 to a Kotlin handler in
/// `android/app/src/main/kotlin/com/hezekiahteam/euna/`. Methods are async and
/// throw [PlatformException] on failure - callers must catch.
class PlatformChannels {
  PlatformChannels();

  static const MethodChannel _kiosk =
      MethodChannel(AppConfig.channelKiosk);
  static const MethodChannel _devicePolicy =
      MethodChannel(AppConfig.channelDevicePolicy);
  static const MethodChannel _biometric =
      MethodChannel(AppConfig.channelBiometric);
  static const MethodChannel _calling =
      MethodChannel(AppConfig.channelCalling);
  static const MethodChannel _updater =
      MethodChannel(AppConfig.channelUpdater);
  static const MethodChannel _secureWindow =
      MethodChannel(AppConfig.channelSecureWindow);
  static const MethodChannel _storage =
      MethodChannel(AppConfig.channelStorage);

  // ---- Kiosk -------------------------------------------------------------

  Future<void> setKioskMode(bool enabled) async {
    await _kiosk.invokeMethod<bool>('setKioskMode', {'enabled': enabled});
  }

  Future<bool> isDeviceOwner() async {
    final result = await _kiosk.invokeMethod<bool>('isDeviceOwner');
    return result ?? false;
  }

  Future<bool> isInLockTaskMode() async {
    final result = await _kiosk.invokeMethod<bool>('isInLockTaskMode');
    return result ?? false;
  }

  // ---- Device policy -----------------------------------------------------

  Future<void> provisionDeviceOwner({
    required String adminComponent,
    String? accountName,
  }) async {
    await _devicePolicy.invokeMethod<void>('provisionDeviceOwner', {
      'admin_component': adminComponent,
      'account_name': accountName,
    });
  }

  Future<void> setUserRestriction(String key, bool enabled) async {
    await _devicePolicy.invokeMethod<void>('setUserRestriction', {
      'key': key,
      'enabled': enabled,
    });
  }

  // ---- Biometric ---------------------------------------------------------

  /// Returns true if biometric authentication succeeded.
  Future<bool> authenticateBiometric() async {
    final result = await _biometric.invokeMethod<bool>('authenticate');
    return result ?? false;
  }

  Future<bool> isBiometricAvailable() async {
    final result = await _biometric.invokeMethod<bool>('isAvailable');
    return result ?? false;
  }

  // ---- Calling -----------------------------------------------------------

  Future<void> launchCall(String phoneNumber) async {
    await _calling.invokeMethod<void>('launchCall', {'phone': phoneNumber});
  }

  // ---- Updater -----------------------------------------------------------

  /// Installs an APK whose file is at [path], after verifying its SHA-256
  /// against [expectedSha256]. Resolves when the install session has been
  /// committed (the user may still need to confirm the system dialog).
  Future<void> installApk({
    required String path,
    required String expectedSha256,
  }) async {
    await _updater.invokeMethod<void>('installApk', {
      'path': path,
      'sha256': expectedSha256,
    });
  }

  // ---- Secure window -----------------------------------------------------

  Future<void> setSecureFlag(bool enabled) async {
    await _secureWindow.invokeMethod<bool>('setSecureFlag', {'enabled': enabled});
  }

  // ---- Storage -----------------------------------------------------------

  Future<int> getFreeStorageBytes() async {
    final result = await _storage.invokeMethod<int>('getFreeStorageBytes');
    return result ?? 0;
  }
}

final platformChannelsProvider = Provider<PlatformChannels>(
  (ref) => PlatformChannels(),
);
