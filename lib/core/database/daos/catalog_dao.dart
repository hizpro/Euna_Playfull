import 'package:drift/drift.dart';

import '../database.dart';
import '../tables.dart';

part 'catalog_dao.g.dart';

/// Reads / writes the catalog (videos, playlists, playlist items) and the
/// sync-state row.
@DriftAccessor(tables: [Videos, Playlists, PlaylistItems, SyncState])
class CatalogDao extends DatabaseAccessor<AppDatabase> with _$CatalogDaoMixin {
  CatalogDao(super.db);

  // ---- Playlists ---------------------------------------------------------

  /// All playlists ordered for display, newest-version last.
  Future<List<Playlist>> allPlaylists() =>
      (select(playlists)..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
          .get();

  Stream<List<Playlist>> watchPlaylists() =>
      (select(playlists)..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
          .watch();

  Future<List<Playlist>> enabledPlaylists() =>
      (select(playlists)
            ..where((t) => t.enabledByParent.equals(true))
            ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
          .get();

  Stream<List<Playlist>> watchEnabledPlaylists() =>
      (select(playlists)
            ..where((t) => t.enabledByParent.equals(true))
            ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
          .watch();

  Future<void> setPlaylistEnabled(String playlistId, bool enabled) async {
    await (update(playlists)..where((t) => t.id.equals(playlistId)))
        .write(PlaylistsCompanion(enabledByParent: Value(enabled)));
  }

  // ---- Videos ------------------------------------------------------------

  Future<Video?> videoById(String id) =>
      (select(videos)..where((t) => t.id.equals(id))).getSingleOrNull();

  Stream<Video?> watchVideoById(String id) =>
      (select(videos)..where((t) => t.id.equals(id))).watchSingleOrNull();

  Future<List<Video>> videosForPlaylist(String playlistId) async {
    final items = await (select(playlistItems)
          ..where((t) => t.playlistId.equals(playlistId))
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
        .get();
    if (items.isEmpty) return const [];
    final ids = items.map((e) => e.videoId).toSet();
    final rows = await (select(videos)..where((t) => t.id.isIn(ids))).get();
    final byId = {for (final r in rows) r.id: r};
    return items.map((e) => byId[e.videoId]).whereType<Video>().toList();
  }

  Future<int> videoCountForPlaylist(String playlistId) async {
    final count = countAll();
    final query = selectOnly(playlistItems)
      ..addColumns([count])
      ..where(playlistItems.playlistId.equals(playlistId));
    final row = await query.getSingle();
    return row.read(count) ?? 0;
  }

  // ---- Upsert from sync payload -----------------------------------------

  /// Replace the local catalog atomically. Called by [CatalogSync] after a
  /// successful /catalog fetch. Videos + playlists are upserted (append-only
  /// server contract); playlist item ordering is replaced wholesale.
  Future<void> applyCatalogSnapshot({
    required int catalogVersion,
    String? etag,
    required List<PlaylistsCompanion> playlistsRows,
    required List<VideosCompanion> videosRows,
    required List<PlaylistItemsCompanion> itemsRows,
  }) async {
    await batch((b) {
      b.insertAllOnConflictUpdate(playlists, playlistsRows);
      b.insertAllOnConflictUpdate(videos, videosRows);
    });
    // Rebuild playlist items per playlist.
    final playlistIds = playlistsRows.map((e) => e.id.value).toSet();
    for (final pid in playlistIds) {
      await (delete(playlistItems)..where((t) => t.playlistId.equals(pid))).go();
    }
    if (itemsRows.isNotEmpty) {
      await batch((b) => b.insertAll(playlistItems, itemsRows));
    }
    await _setSyncState(catalogVersion, etag, error: null);
  }

  Future<void> _setSyncState(int version, String? etag, {String? error}) async {
    await (update(syncState)..where((t) => t.id.equals(1))).write(
      SyncStateCompanion(
        catalogVersion: Value(version),
        etag: Value(etag),
        lastSuccessAt: error == null ? Value(DateTime.now()) : const Value.absent(),
        lastError: Value(error),
      ),
    );
  }

  Future<SyncStateData?> currentSyncState() =>
      (select(syncState)..where((t) => t.id.equals(1))).getSingleOrNull();

  Future<void> ensureSyncStateSeed() async {
    final existing = await currentSyncState();
    if (existing == null) {
      await into(syncState).insert(const SyncStateCompanion(id: Value(1)));
    }
  }

  Future<void> recordSyncError(String error) async {
    await (update(syncState)..where((t) => t.id.equals(1)))
        .write(SyncStateCompanion(lastError: Value(error)));
  }
}
