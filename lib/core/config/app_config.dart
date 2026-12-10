/// Centralised runtime configuration for the EUNA SAFE WORLD app.
///
/// Values are read from --dart-define at compile time where available, falling
/// back to the production defaults documented in the blueprint.
class AppConfig {
  AppConfig._();

  static const String _envApiBaseUrl =
      String.fromEnvironment('EUNA_API_BASE_URL', defaultValue: _defaultApiBaseUrl);

  static const String _defaultApiBaseUrl = 'https://api.hezekiahteam.com/euna/v1';

  /// Base URL of the EUNA backend (no trailing slash).
  static String get apiBaseUrl {
    final v = _apiBaseUrlOverride ?? _envApiBaseUrl;
    return v.endsWith('/') ? v.substring(0, v.length - 1) : v;
  }

  static String? _apiBaseUrlOverride;

  /// Allows tests / runtime overrides (rarely needed in production).
  static void overrideApiBaseUrl(String? url) {
    _apiBaseUrlOverride = url;
  }

  /// HTTP timeouts.
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 30);

  /// Catalog sync: minimum interval between sync attempts.
  static const Duration syncMinInterval = Duration(hours: 6);

  /// Signed URL time-to-live as observed by the client (server enforces 30m).
  static const Duration signedUrlTtl = Duration(minutes: 30);

  /// Whether FLAG_SECURE is applied to the player activity by default.
  static const bool flagSecureDefault = true;

  /// Default parent-set storage safety reserve (MB) - disk space kept free.
  static const int storageSafetyReserveMb = 200;

  /// Default storage cap for downloaded media (MB).
  static const int storageLimitMb = 1024;

  /// Maximum allowed daily screen time in minutes (slider upper bound).
  static const int screenTimeMaxMinutes = 180;
  static const int screenTimeMinMinutes = 15;

  /// Bubble effects defaults.
  static const bool bubblesEnabledDefault = true;
  static const bool bubbleSoundDefault = true;
  static const bool bubbleEffectsDefault = true;

  /// Waiting screen tuning.
  static const Duration waitingGlowDuration = Duration(seconds: 10);
  static const Duration waitingLongFallback = Duration(minutes: 2);

  /// Contact / call.
  static const bool emergencyCallEnabledDefault = false;

  /// Wi-Fi-only downloads by default.
  static const bool wifiOnlyDownloadsDefault = true;

  /// Load configuration from environment / dart-define.
  /// Safe to call multiple times.
  static void loadFromEnvironment() {
    // Values are compile-time constants; nothing to do at runtime except log.
    assert(() {
      // ignore: avoid_print
      print('EUNA AppConfig: apiBaseUrl=$apiBaseUrl');
      return true;
    }());
  }

  /// App package identifier (mirrors Android applicationId).
  static const String appId = 'com.hezekiahteam.euna';

  /// Platform channel names.
  static const String channelKiosk = '$appId/kiosk';
  static const String channelDevicePolicy = '$appId/device_policy';
  static const String channelBiometric = '$appId/biometric';
  static const String channelCalling = '$appId/calling';
  static const String channelUpdater = '$appId/updater';
  static const String channelSecureWindow = '$appId/secure_window';
  static const String channelStorage = '$appId/storage';
}
