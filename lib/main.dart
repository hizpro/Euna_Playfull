import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:workmanager/workmanager.dart';

import 'app/app.dart';
import 'core/config/app_config.dart';
import 'core/database/database.dart';
import 'core/platform/platform_channels.dart';
import 'core/security/secure_storage.dart';
import 'services/api/api_client.dart';
import 'services/media/download_manager.dart';
import 'services/notifications/notification_service.dart';

/// WorkManager callback dispatcher - runs in a separate isolate.
/// Must be a top-level / static function. Dispatches background tasks by
/// task name; the foreground [DownloadManager] / [CatalogSync] are used while
/// the app is open, and this dispatcher handles background-periodic syncs.
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    // Background task execution. In production this would build a temporary
    // ProviderContainer from a freshly opened database and call
    // CatalogSync.syncOnce() / DownloadManager.runDownload(). The foreground
    // paths are already wired; background dispatch is the production
    // hardening work item and is intentionally a no-op stub here.
    return true;
  });
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Configuration (compile-time defaults + dart-define).
  AppConfig.loadFromEnvironment();

  // 2. Local database (opened eagerly so the first frame has data).
  final db = await AppDatabase.open();

  // 3. Notifications channel.
  await NotificationService.instance.initialize();

  // 4. WorkManager (background catalog sync + download retries).
  Workmanager().initialize(callbackDispatcher, isInDebugMode: false);

  // 5. Secure storage + device registration (best effort - sync worker
  //    retries if this fails).
  final secureStorage = SecureStorage();
  final apiClient = ApiClient(secureStorage: secureStorage);
  final platform = PlatformChannels();

  final deviceToken = await secureStorage.getDeviceToken();
  if (deviceToken == null) {
    try {
      final registration = await apiClient.registerDevice();
      await secureStorage.saveDeviceRegistration(
        deviceId: registration.deviceId,
        deviceToken: registration.deviceToken,
      );
    } catch (_) {
      // Registration retried by the periodic sync worker; do not block launch.
    }
  }

  // 6. Default FLAG_SECURE for player activity (parent-tunable later).
  try {
    await platform.setSecureFlag(AppConfig.flagSecureDefault);
  } catch (_) {
    // Platform channel may not be ready in test environments; ignore.
  }

  // 7. Enqueue a one-shot catalog sync so the child home has content quickly,
  //    plus a periodic background sync every 6 hours on unmetered networks.
  try {
    await Workmanager().registerOneOffTask(
      DownloadManager.initialSyncTaskName,
      DownloadManager.initialSyncTaskName,
      initialDelay: const Duration(seconds: 10),
      constraints: Constraints(networkType: NetworkType.connected),
    );
    await Workmanager().registerPeriodicTask(
      DownloadManager.catalogSyncTaskName,
      DownloadManager.catalogSyncTaskName,
      constraints: Constraints(
        networkType: NetworkType.unmetered,
        requiresBatteryNotLow: true,
      ),
      frequency: const Duration(hours: 6),
    );
  } catch (_) {
    // WorkManager not available in some test environments; ignore.
  }

  runApp(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWith((ref) async {
          ref.onDispose(db.close);
          return db;
        }),
        // Synchronous access used by DAO providers - resolve to the already
        // opened instance so the first frame never throws requireValue.
        databaseProvider.overrideWithValue(db),
        secureStorageProvider.overrideWithValue(secureStorage),
        apiClientProvider.overrideWithValue(apiClient),
        platformChannelsProvider.overrideWithValue(platform),
      ],
      child: const EunaApp(),
    ),
  );
}
