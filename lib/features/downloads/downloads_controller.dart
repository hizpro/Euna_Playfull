import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/database.dart';
import '../../services/media/download_manager.dart';

/// Streams the download queue (all jobs).
final downloadsJobsProvider = StreamProvider<List<DownloadJob>>((ref) {
  final dao = ref.watch(downloadsDaoProvider);
  return dao.watchJobs();
});

/// Sum of bytes used by completed downloads.
final downloadsStorageProvider = FutureProvider<int>((ref) async {
  final dao = ref.watch(downloadsDaoProvider);
  return dao.totalDownloadedBytes();
});

/// Wraps the [DownloadManager] for the parent UI.
class DownloadsController {
  DownloadsController(this._ref);
  final Ref _ref;

  DownloadManager get _manager => _ref.read(downloadManagerProvider);

  Future<void> downloadAllEnabled() async {
    await _manager.downloadAllEnabled();
  }

  Future<void> deleteAll() async {
    await _manager.deleteAllDownloads();
  }

  Future<void> enqueueOne(String videoId) async {
    await _manager.enqueueForVideo(videoId);
  }
}

final downloadsControllerProvider =
    Provider<DownloadsController>((ref) => DownloadsController(ref));
