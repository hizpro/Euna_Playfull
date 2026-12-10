import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/database.dart';

/// Streams all playlists (parent sees both enabled and disabled).
final allPlaylistsProvider = StreamProvider<List<Playlist>>((ref) {
  final dao = ref.watch(catalogDaoProvider);
  return dao.watchPlaylists();
});

final catalogVersionProvider = FutureProvider<int>((ref) async {
  final dao = ref.watch(catalogDaoProvider);
  final s = await dao.currentSyncState();
  return s?.catalogVersion ?? 0;
});

class CatalogController {
  CatalogController(this._ref);
  final Ref _ref;

  Future<void> togglePlaylist(String playlistId, bool enabled) async {
    final dao = _ref.read(catalogDaoProvider);
    await dao.setPlaylistEnabled(playlistId, enabled);
  }
}

final catalogControllerProvider =
    Provider<CatalogController>((ref) => CatalogController(ref));
