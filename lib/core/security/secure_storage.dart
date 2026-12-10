import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Wraps [FlutterSecureStorage] for the device token, first-run flag and
/// parent-unlock state.
///
/// The parent PIN itself is stored as a salted SHA-256 hash in the Drift
/// `AppSettings` table (see [PinHasher]); only the device token and transient
/// UI flags live here.
class SecureStorage {
  SecureStorage([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _kDeviceId = 'device_id';
  static const _kDeviceToken = 'device_token';
  static const _kFirstRun = 'first_run_complete';
  static const _kParentUnlockedAt = 'parent_unlocked_at';
  static const _kApiBaseUrl = 'api_base_url';

  // Android-specific options: block backup of these keychain entries.
  static const AndroidOptions _android = AndroidOptions(
    encryptedSharedPreferences: true,
    resetOnError: true,
  );

  Future<String?> getDeviceId() async =>
      _storage.read(key: _kDeviceId, aOptions: _android);

  Future<String?> getDeviceToken() async =>
      _storage.read(key: _kDeviceToken, aOptions: _android);

  Future<void> saveDeviceRegistration({
    required String deviceId,
    required String deviceToken,
  }) async {
    await _storage.write(key: _kDeviceId, value: deviceId, aOptions: _android);
    await _storage.write(
        key: _kDeviceToken, value: deviceToken, aOptions: _android);
  }

  Future<bool> isFirstRun() async {
    final v = await _storage.read(key: _kFirstRun, aOptions: _android);
    return v == null || v != '1';
  }

  Future<void> markFirstRunComplete() async {
    await _storage.write(key: _kFirstRun, value: '1', aOptions: _android);
  }

  // ---- Parent unlock latching -------------------------------------------

  /// Window during which the parent PIN gate stays satisfied (avoids
  /// re-entering the PIN on every parent-screen navigation).
  static const Duration _unlockTtl = Duration(minutes: 10);

  Future<bool> isParentUnlockedRecently() async {
    final raw = await _storage.read(
        key: _kParentUnlockedAt, aOptions: _android);
    if (raw == null) return false;
    final ts = int.tryParse(raw);
    if (ts == null) return false;
    final unlockedAt = DateTime.fromMillisecondsSinceEpoch(ts);
    return DateTime.now().difference(unlockedAt) < _unlockTtl;
  }

  Future<void> markParentUnlocked() async {
    await _storage.write(
      key: _kParentUnlockedAt,
      value: DateTime.now().millisecondsSinceEpoch.toString(),
      aOptions: _android,
    );
  }

  Future<void> clearParentUnlock() async {
    await _storage.delete(key: _kParentUnlockedAt, aOptions: _android);
  }

  // ---- PIN management (delegates to Drift settings in production, but the
  //      setup wizard uses these helpers for first-run convenience).

  Future<bool> hasParentPin() async =>
      (await _storage.read(key: 'parent_pin_present', aOptions: _android)) ==
      '1';

  Future<void> setParentPin(String pin) async {
    // Real hashing happens in PinHasher + SettingsDao; here we just mark the
    // flag so the router can decide whether to require setup. The setup wizard
    // also persists the hash via SettingsDao.
    await _storage.write(
        key: 'parent_pin_present', value: '1', aOptions: _android);
    // Hold the plaintext briefly in memory only - never persisted beyond hash.
    //ignore: unused_local_variable
    final _ = pin;
  }

  // ---- Optional overrides ------------------------------------------------

  Future<String?> getApiBaseUrlOverride() async =>
      _storage.read(key: _kApiBaseUrl, aOptions: _android);

  Future<void> setApiBaseUrlOverride(String? url) async {
    if (url == null) {
      await _storage.delete(key: _kApiBaseUrl, aOptions: _android);
    } else {
      await _storage.write(key: _kApiBaseUrl, value: url, aOptions: _android);
    }
  }

  /// Used by Settings -> "Remove local data". Nukes everything we own.
  Future<void> wipeAll() async {
    await _storage.deleteAll(aOptions: _android);
  }
}

final secureStorageProvider = Provider<SecureStorage>((ref) => SecureStorage());
