import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;

import '../../core/errors/app_exceptions.dart';
import '../../core/platform/platform_channels.dart';
import '../../services/api/api_client.dart';
import '../../services/media/media_storage.dart';
import '../../services/media/signed_url_validator.dart';

// Re-exported for convenience so the UI can import a single symbol.
export '../../services/media/signed_url_validator.dart' show SignedUrlValidator;
export '../../services/media/media_storage.dart' show MediaStorage;

/// State for the app-update screen.
class UpdateState {
  const UpdateState({
    this.installedVersion,
    this.latest,
    this.loading = false,
    this.error,
    this.installing = false,
  });
  final String? installedVersion;
  final AppLatest? latest;
  final bool loading;
  final String? error;
  final bool installing;

  bool get hasUpdate {
    if (latest == null || installedVersion == null) return false;
    return latest!.version != installedVersion;
  }

  UpdateState copyWith({
    String? installedVersion,
    AppLatest? latest,
    bool? loading,
    String? error,
    bool? installing,
  }) =>
      UpdateState(
        installedVersion: installedVersion ?? this.installedVersion,
        latest: latest ?? this.latest,
        loading: loading ?? this.loading,
        error: error ?? this.error,
        installing: installing ?? this.installing,
      );
}

class UpdateController extends StateNotifier<UpdateState> {
  UpdateController(this._ref) : super(const UpdateState(loading: true));

  final Ref _ref;

  Future<void> refresh() async {
    state = state.copyWith(loading: true, error: null);
    try {
      final info = await PackageInfo.fromPlatform();
      final api = _ref.read(apiClientProvider);
      final latest = await api.getAppLatest();
      state = UpdateState(
        installedVersion: info.version,
        latest: latest,
        loading: false,
      );
    } on AppException catch (e) {
      state = state.copyWith(loading: false, error: e.message);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  Future<void> installNow() async {
    final latest = state.latest;
    if (latest == null) return;
    state = state.copyWith(installing: true, error: null);
    try {
      // 1. Download the APK to the app's update cache directory.
      final cacheDir = await MediaStorage.updateCache();
      final targetPath =
          p.join(cacheDir.path, 'euna-${latest.version}.apk');
      final target = File(targetPath);
      final dio = Dio();
      await dio.download(
        latest.apkUrl,
        target,
        options: Options(receiveTimeout: const Duration(minutes: 10)),
      );

      // 2. Verify SHA-256 client-side (defense in depth - the Kotlin
      //    ApkUpdater re-verifies before triggering PackageInstaller).
      if (latest.sha256.isNotEmpty) {
        final ok =
            await SignedUrlValidator.verifyFile(target, latest.sha256);
        if (!ok) {
          await target.delete();
          state = state.copyWith(
            installing: false,
            error: 'Checksum APK tidak cocok - unduhan dibatalkan.',
          );
          return;
        }
      }

      // 3. Hand the local file to the native installer.
      final platform = _ref.read(platformChannelsProvider);
      await platform.installApk(
        path: targetPath,
        expectedSha256: latest.sha256,
      );
      state = state.copyWith(installing: false);
    } on Exception catch (e) {
      state = state.copyWith(installing: false, error: e.toString());
    }
  }
}

final updateControllerProvider =
    StateNotifierProvider<UpdateController, UpdateState>(
        (ref) => UpdateController(ref));

