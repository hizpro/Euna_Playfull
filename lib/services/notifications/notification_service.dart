import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Thin wrapper around [FlutterLocalNotifications] for download / sync /
/// update notifications.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      await _plugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
        onDidReceiveNotificationResponse: (response) {
          debugPrint('EUNA notification tapped: ${response.payload}');
        },
      );
      _initialized = true;
    } catch (e) {
      debugPrint('EUNA notifications init failed: $e');
    }
  }

  Future<void> showDownloadComplete({required String videoTitle}) async {
    if (!_initialized) return;
    await _plugin.show(
      1001,
      'Video siap',
      videoTitle,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'downloads',
          'Unduhan',
          channelDescription: 'Status unduhan video EUNA',
          importance: Importance.low,
          priority: Priority.low,
        ),
      ),
    );
  }

  Future<void> showSyncFailed({required String message}) async {
    if (!_initialized) return;
    await _plugin.show(
      1002,
      'Sinkron katalog gagal',
      message,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'sync',
          'Sinkronisasi',
          channelDescription: 'Status sinkronisasi katalog EUNA',
          importance: Importance.defaultImportance,
        ),
      ),
    );
  }

  Future<void> showUpdateAvailable({required String version}) async {
    if (!_initialized) return;
    await _plugin.show(
      1003,
      'Pembaruan tersedia',
      'Versi $version siap dipasang',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'updates',
          'Pembaruan aplikasi',
          channelDescription: 'Pembaruan aplikasi EUNA',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }
}
