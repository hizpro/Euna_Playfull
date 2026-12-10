import 'package:drift/drift.dart';

import '../database.dart';
import '../tables.dart';

part 'downloads_dao.g.dart';

/// Tracks download jobs (state, progress, lease, local path).
@DriftAccessor(tables: [DownloadJobs, Videos])
class DownloadsDao extends DatabaseAccessor<AppDatabase> with _$DownloadsDaoMixin {
  DownloadsDao(super.db);

  Stream<List<DownloadJob>> watchJobs() =>
      (select(downloadJobs)..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
          .watch();

  Future<List<DownloadJob>> allJobs() =>
      (select(downloadJobs)..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
          .get();

  Future<DownloadJob?> jobForVideo(String videoId) =>
      (select(downloadJobs)..where((t) => t.videoId.equals(videoId)))
          .getSingleOrNull();

  Future<int> upsertJob({
    required String videoId,
    required String state,
    DateTime? retryAfter,
    DateTime? leaseExpiresAt,
    String? localPath,
    int downloadedBytes = 0,
    int? totalBytes,
  }) async {
    final existing = await jobForVideo(videoId);
    final now = DateTime.now();
    if (existing == null) {
      return into(downloadJobs).insert(DownloadJobsCompanion.insert(
        videoId: videoId,
        state: state,
        retryAfter: Value(retryAfter),
        leaseExpiresAt: Value(leaseExpiresAt),
        localPath: Value(localPath),
        downloadedBytes: Value(downloadedBytes),
        totalBytes: Value(totalBytes),
        updatedAt: Value(now),
      ));
    }
    await (update(downloadJobs)..where((t) => t.id.equals(existing.id))).write(
      DownloadJobsCompanion(
        state: Value(state),
        retryAfter: Value(retryAfter),
        leaseExpiresAt: Value(leaseExpiresAt),
        localPath: Value(localPath),
        downloadedBytes: Value(downloadedBytes),
        totalBytes: Value(totalBytes),
        updatedAt: Value(now),
      ),
    );
    return existing.id;
  }

  Future<void> deleteJob(int id) async =>
      (delete(downloadJobs)..where((t) => t.id.equals(id))).go();

  Future<void> deleteAllJobs() async => delete(downloadJobs).go();

  /// Sum of bytes for jobs in the 'done' state.
  Future<int> totalDownloadedBytes() async {
    final sum = downloadJobs.downloadedBytes.sum();
    final query = selectOnly(downloadJobs)
      ..addColumns([sum])
      ..where(downloadJobs.state.equals('done'));
    final row = await query.getSingle();
    final v = row.read(sum);
    return v ?? 0;
  }

  /// Mark the corresponding video as offline-available.
  Future<void> markVideoOffline(String videoId, {String? localPath}) async {
    await (update(videos)..where((t) => t.id.equals(videoId)))
        .write(VideosCompanion(isOfflineAvailable: const Value(true)));
  }

  Future<void> markVideoOnlineOnly(String videoId) async {
    await (update(videos)..where((t) => t.id.equals(videoId)))
        .write(const VideosCompanion(isOfflineAvailable: Value(false)));
  }
}
