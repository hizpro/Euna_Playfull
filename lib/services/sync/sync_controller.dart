import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/database.dart';
import '../../core/errors/app_exceptions.dart';
import '../api/api_client.dart';
import 'catalog_sync.dart';

/// High-level controller that the UI talks to. Exposes sync state and
/// triggers sync passes on demand or on a timer.
class SyncController {
  SyncController(this._ref);

  final Ref _ref;

  /// Stream of the single SyncState row (last version + last error).
  Stream<SyncStateData?> watchSyncState() {
    final dao = _ref.read(catalogDaoProvider);
    return dao.currentSyncState().asStream().asyncExpand((_) async* {
      // Drift doesn't expose a stream for a single row without a query; emit
      // periodic refreshes for the parent UI.
      while (true) {
        final s = await dao.currentSyncState();
        yield s;
        await Future.delayed(const Duration(seconds: 3));
      }
    });
  }

  /// Triggers an immediate sync pass. Returns the new catalog version or null
  /// if not modified.
  Future<int?> syncNow() async {
    final sync = _ref.read(catalogSyncProvider);
    try {
      return await sync.syncOnce();
    } on AppException catch (e) {
      debugPrint('EUNA sync failed: ${e.message}');
      rethrow;
    }
  }

  /// Last-success timestamp + error string for the UI badge.
  Future<({DateTime? lastSuccessAt, String? lastError, int version})>
      currentState() async {
    final s = await _ref.read(catalogDaoProvider).currentSyncState();
    return (
      lastSuccessAt: s?.lastSuccessAt,
      lastError: s?.lastError,
      version: s?.catalogVersion ?? 0,
    );
  }

  /// Best-effort health check; never throws.
  Future<bool> checkHealth() async {
    final api = _ref.read(apiClientProvider);
    try {
      return await api.getHealth();
    } catch (_) {
      return false;
    }
  }
}

final syncControllerProvider = Provider<SyncController>((ref) => SyncController(ref));
