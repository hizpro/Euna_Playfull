import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/database.dart';

/// Async list of parent-enabled playlists, suitable for the child home grid.
final enabledPlaylistsProvider =
    StreamProvider<List<Playlist>>((ref) {
  final dao = ref.watch(catalogDaoProvider);
  return dao.watchEnabledPlaylists();
});

/// Async count of videos in a playlist.
final playlistVideoCountProvider =
    FutureProvider.family<int, String>((ref, playlistId) async {
  final dao = ref.watch(catalogDaoProvider);
  return dao.videoCountForPlaylist(playlistId);
});

/// Controller that exposes the catalog sync trigger for the child home
/// (rarely used from child mode but handy for the "refresh" affordance).
class ChildHomeController {
  ChildHomeController(this._ref);
  final Ref _ref;

  Future<void> ensureContentLoaded() async {
    try {
      final playlists = await _ref.read(enabledPlaylistsProvider.future);
      debugPrint('EUNA child home: ${playlists.length} enabled playlists');
    } catch (e) {
      debugPrint('EUNA child home load failed: $e');
    }
  }
}

final childHomeControllerProvider =
    Provider<ChildHomeController>((ref) => ChildHomeController(ref));
