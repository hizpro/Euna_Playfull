import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:workmanager/workmanager.dart';

import '../../core/config/app_config.dart';
import '../../core/database/database.dart';
import '../../core/errors/app_exceptions.dart';
import '../../core/platform/platform_channels.dart';
import '../api/api_client.dart';
import 'media_storage.dart';
import 'signed_url_validator.dart';

/// Lifecycle states for a single download job, persisted as a string in
/// [DownloadJobs.state].
enum DownloadState {
  waiting,
  queued,
  blockedStorage,
  downloading,
  verifying,
  done,
  failed;

  String get label {
    switch (this) {
      case DownloadState.waiting:
        return 'Menunggu';
      case DownloadState.queued:
        return 'Dalam antrean';
      case DownloadState.blockedStorage:
        return 'Penyimpanan penuh';
      case DownloadState.downloading:
        return 'Mengunduh';
      case DownloadState.verifying:
        return 'Memeriksa';
      case DownloadState.done:
        return 'Selesai';
      case DownloadState.failed:
        return 'Gagal';
    }
  }
}

/// Background download manager. Coordinates WorkManager jobs with the API
/// ticket flow, the local filesystem, and Drift state.
///
/// Public surface:
/// - [enqueueForVideo] / [enqueueForVideos] - register WorkManager one-shot tasks
/// - [downloadAllEnabled] - bulk enqueue all enabled-playlist videos
/// - [deleteAllDownloads] - remove local files + reset jobs
/// - [watchJobs] - stream of [DownloadJob] rows for the parent UI
class DownloadManager {
  DownloadManager(this._ref);

  final Ref _ref;

  static const String catalogSyncTaskName = 'euna-catalog-sync';
  static const String initialSyncTaskName = 'euna-initial-sync';
  static const String downloadTaskNamePrefix = 'euna-download-';

  Stream<List<DownloadJob>> watchJobs() {
    final dao = _ref.read(downloadsDaoProvider);
    return dao.watchJobs();
  }

  Future<List<DownloadJob>> allJobs() => _ref.read(downloadsDaoProvider).allJobs();

  /// Enqueue a WorkManager one-shot for a single video id.
  Future<void> enqueueForVideo(String videoId) async {
    final dao = _ref.read(downloadsDaoProvider);
    await dao.upsertJob(videoId: videoId, state: DownloadState.waiting.name);
    try {
      await Workmanager().registerOneOffTask(
        '$downloadTaskNamePrefix$videoId',
        'euna-download',
        inputData: {'video_id': videoId},
        constraints: Constraints(networkType: NetworkType.connected),
        existingWorkPolicy: ExistingWorkPolicy.keep,
      );
    } catch (_) {
      // WorkManager may be unavailable in tests; state still persisted in DB.
    }
  }

  Future<void> enqueueForVideos(Iterable<String> videoIds) async {
    for (final id in videoIds) {
      await enqueueForVideo(id);
    }
  }

  /// Enqueue downloads for every video in every parent-enabled playlist that
  /// is not already downloaded.
  Future<void> downloadAllEnabled() async {
    final catalog = _ref.read(catalogDaoProvider);
    final playlists = await catalog.enabledPlaylists();
    final seen = <String>{};
    for (final pl in playlists) {
      final videos = await catalog.videosForPlaylist(pl.id);
      for (final v in videos) {
        if (v.sourceType == 'cdn' && !v.isOfflineAvailable && seen.add(v.id)) {
          await enqueueForVideo(v.id);
        }
      }
    }
  }

  /// Remove every local file + reset every job to waiting.
  Future<void> deleteAllDownloads() async {
    final dao = _ref.read(downloadsDaoProvider);
    await MediaStorage.wipeMedia();
    final jobs = await dao.allJobs();
    for (final job in jobs) {
      if (job.videoId.isNotEmpty) {
        await dao.markVideoOnlineOnly(job.videoId);
      }
    }
    await dao.deleteAllJobs();
  }

  /// Wi-Fi-only enforcement helper. Returns false if the current network is
  /// metered and Wi-Fi-only is enabled.
  Future<bool> isNetworkAllowed({required bool wifiOnly}) async {
    if (!wifiOnly) return true;
    final result = await Connectivity().checkConnectivity();
    final unmetered = result.contains(ConnectivityResult.wifi) ||
        result.contains(ConnectivityResult.ethernet);
    return unmetered;
  }

  /// Drives a single download to completion synchronously (used by the
  /// WorkManager task body and by the parent "Download now" button).
  Future<DownloadState> runDownload({
    required String videoId,
    required bool wifiOnly,
    required int safetyReserveMb,
  }) async {
    final dao = _ref.read(downloadsDaoProvider);
    final api = _ref.read(apiClientProvider);
    final platform = _ref.read(platformChannelsProvider);

    final video = await _ref.read(catalogDaoProvider).videoById(videoId);
    if (video == null) {
      await dao.upsertJob(videoId: videoId, state: DownloadState.failed.name);
      return DownloadState.failed;
    }
    if (video.sourceType != 'cdn') {
      // YouTube videos cannot be downloaded.
      await dao.upsertJob(videoId: videoId, state: DownloadState.failed.name);
      return DownloadState.failed;
    }

    // Network gate.
    if (!await isNetworkAllowed(wifiOnly: wifiOnly)) {
      await dao.upsertJob(
        videoId: videoId,
        state: DownloadState.waiting.name,
        retryAfter: DateTime.now().add(const Duration(minutes: 15)),
      );
      return DownloadState.waiting;
    }

    // Free-space gate (before requesting a ticket).
    final freeBytes = await platform.getFreeStorageBytes();
    final reserveBytes = safetyReserveMb * 1024 * 1024;
    if (video.sizeBytes != null &&
        freeBytes - reserveBytes < video.sizeBytes!) {
      await dao.upsertJob(
        videoId: videoId,
        state: DownloadState.blockedStorage.name,
      );
      return DownloadState.blockedStorage;
    }

    // Request a lease.
    final DownloadRequestResult result;
    try {
      result = await api.requestDownloads([videoId]);
    } on QueuedException catch (e) {
      await dao.upsertJob(
        videoId: videoId,
        state: DownloadState.queued.name,
        retryAfter: DateTime.now().add(Duration(seconds: e.retryAfterSeconds)),
      );
      return DownloadState.queued;
    } on AppException catch (_) {
      await dao.upsertJob(videoId: videoId, state: DownloadState.failed.name);
      return DownloadState.failed;
    }

    if (result.refusals.isNotEmpty) {
      await dao.upsertJob(videoId: videoId, state: DownloadState.failed.name);
      return DownloadState.failed;
    }
    if (result.leases.isEmpty) {
      await dao.upsertJob(videoId: videoId, state: DownloadState.queued.name);
      return DownloadState.queued;
    }

    final lease = result.leases.first;
    await dao.upsertJob(
      videoId: videoId,
      state: DownloadState.downloading.name,
      leaseExpiresAt: lease.expiresAt,
      totalBytes: lease.sizeBytes,
    );

    // Download with HTTP Range resume to an opaque filename.
    final File target = await MediaStorage.fileFor(videoId);
    try {
      await _downloadWithResume(
        url: lease.signedUrl,
        target: target,
        expectedBytes: lease.sizeBytes,
        onProgress: (received) async {
          await dao.upsertJob(
            videoId: videoId,
            state: DownloadState.downloading.name,
            leaseExpiresAt: lease.expiresAt,
            localPath: target.path,
            downloadedBytes: received,
            totalBytes: lease.sizeBytes,
          );
        },
      );
    } catch (e) {
      await dao.upsertJob(videoId: videoId, state: DownloadState.failed.name);
      return DownloadState.failed;
    }

    // Verify SHA-256.
    await dao.upsertJob(
      videoId: videoId,
      state: DownloadState.verifying.name,
      localPath: target.path,
      downloadedBytes: lease.sizeBytes,
      totalBytes: lease.sizeBytes,
    );
    final ok = lease.sha256.isEmpty ||
        await SignedUrlValidator.verifyFile(target, lease.sha256);
    if (!ok) {
      try {
        await target.delete();
      } catch (_) {}
      await dao.upsertJob(videoId: videoId, state: DownloadState.failed.name);
      await api.completeDownload(
        leaseId: lease.leaseId,
        videoId: videoId,
        success: false,
        bytesDownloaded: 0,
      );
      return DownloadState.failed;
    }

    await dao.upsertJob(
      videoId: videoId,
      state: DownloadState.done.name,
      localPath: target.path,
      downloadedBytes: lease.sizeBytes,
      totalBytes: lease.sizeBytes,
    );
    await dao.markVideoOffline(videoId, localPath: target.path);
    await api.completeDownload(
      leaseId: lease.leaseId,
      videoId: videoId,
      success: true,
      bytesDownloaded: lease.sizeBytes,
    );
    return DownloadState.done;
  }

  Future<void> _downloadWithResume({
    required String url,
    required File target,
    required int? expectedBytes,
    required Future<void> Function(int received) onProgress,
  }) async {
    final dio = Dio();
    final startOffset = target.existsSync() ? await target.length() : 0;
    final raf = await target.open(mode: FileMode.writeOnlyAppend);
    try {
      final response = await dio.get<ResponseBody>(
        url,
        options: Options(
          responseType: ResponseType.stream,
          headers: {
            if (startOffset > 0) 'Range': 'bytes=$startOffset-',
          },
          receiveTimeout: const Duration(minutes: 5),
        ),
      );
      final stream = response.data!.stream;
      int received = startOffset;
      await for (final chunk in stream) {
        await raf.writeFrom(chunk);
        received += chunk.length;
        await onProgress(received);
      }
    } finally {
      await raf.close();
    }
  }
}

final downloadManagerProvider =
    Provider<DownloadManager>((ref) => DownloadManager(ref));

/// Top-level WorkManager task body. Must be a static / top-level function so
/// it can be invoked from the background isolate.
@pragma('vm:entry-point')
Future<void> eunaDownloadTaskDispatcher(
  Map<String, dynamic> inputData,
  String taskId,
) async {
  debugPrint('EUNA workmanager task: $taskId');
  // In the background isolate we cannot reach the ProviderScope; this stub is
  // wired to the Workmanager callbackDispatcher in main.dart. Full background
  // download execution requires a ProviderContainer built from a freshly
  // opened database, which is set up in the production callbackDispatcher.
  // The foreground [DownloadManager.runDownload] path is used when the app is
  // open; background dispatch is the production hardening work item.
  return Future.value();
}
