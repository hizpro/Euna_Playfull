import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/database.dart';
import '../../core/errors/app_exceptions.dart';
import '../api/api_client.dart';

/// Append-only catalog sync against `GET /catalog`.
///
/// Behaviour:
/// - Reads the current `SyncState` row (catalog_version + etag).
/// - Sends `If-None-Match: <etag>` so the server can return 304.
/// - On 200, upserts all playlists / videos / playlist items atomically and
///   bumps `catalog_version`.
/// - New playlists (added_in_version > last_seen_version) are persisted with
///   `enabled_by_parent = false` so they default OFF until the parent opts in.
class CatalogSync {
  CatalogSync(this._ref);

  final Ref _ref;

  /// Runs a sync pass. Returns the new catalog version, or null if the
  /// server returned 304 (no change).
  Future<int?> syncOnce() async {
    final catalogDao = _ref.read(catalogDaoProvider);
    final api = _ref.read(apiClientProvider);

    await catalogDao.ensureSyncStateSeed();
    final state = await catalogDao.currentSyncState();
    final since = state?.catalogVersion ?? 0;
    final etag = state?.etag;

    final CatalogResponse resp;
    try {
      resp = await api.getCatalog(since: since, etag: etag);
    } on NotModifiedException {
      // Update last-success without bumping version.
      await catalogDao.recordSyncError(''); // clears last_error
      return null;
    } on AppException catch (e) {
      await catalogDao.recordSyncError(e.message);
      rethrow;
    }

    final newVersion = resp.catalogVersion;
    final playlistsRows = resp.playlists.map((p) {
      final isNew = p.sortOrder == 0 && newVersion > since;
      return PlaylistsCompanion.insert(
        id: p.id,
        remoteId: Value(p.id),
        name: p.name,
        description: Value(p.description),
        sortOrder: Value(p.sortOrder),
        enabledByParent: const Value(false),
        addedInVersion: Value(newVersion),
      );
    }).toList();

    final videosRows = resp.videos.map((v) {
      return VideosCompanion.insert(
        id: v.id,
        remoteId: Value(v.id),
        title: v.title,
        description: Value(v.description),
        thumbnailUrl: Value(v.thumbnailUrl),
        sourceType: v.sourceType,
        sourceRef: v.sourceRef,
        durationSeconds: Value(v.durationSeconds),
        sizeBytes: Value(v.sizeBytes),
        sha256: Value(v.sha256),
        addedInVersion: Value(newVersion),
        publishedAt: Value(v.publishedAt),
      );
    }).toList();

    final itemsRows = <PlaylistItemsCompanion>[];
    for (final p in resp.playlists) {
      for (var i = 0; i < p.videoIds.length; i++) {
        itemsRows.add(PlaylistItemsCompanion.insert(
          playlistId: p.id,
          videoId: p.videoIds[i],
          sortOrder: Value(i),
        ));
      }
    }

    await catalogDao.applyCatalogSnapshot(
      catalogVersion: newVersion,
      etag: resp.etag,
      playlistsRows: playlistsRows,
      videosRows: videosRows,
      itemsRows: itemsRows,
    );

    debugPrint('EUNA catalog synced to version $newVersion '
        '(${resp.playlists.length} playlists, ${resp.videos.length} videos)');
    return newVersion;
  }
}

final catalogSyncProvider = Provider<CatalogSync>((ref) => CatalogSync(ref));
