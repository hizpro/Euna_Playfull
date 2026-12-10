import 'package:drift/drift.dart';

import '../database.dart';
import '../tables.dart';

part 'usage_dao.g.dart';

/// Tracks child usage sessions and per-video watch events.
@DriftAccessor(tables: [UsageSessions, WatchEvents])
class UsageDao extends DatabaseAccessor<AppDatabase> with _$UsageDaoMixin {
  UsageDao(super.db);

  Future<int> startSession() async {
    return into(usageSessions).insert(
      UsageSessionsCompanion.insert(startedAt: DateTime.now()),
    );
  }

  Future<void> endSession(int sessionId, {required int durationSeconds}) async {
    await (update(usageSessions)..where((t) => t.id.equals(sessionId))).write(
      UsageSessionsCompanion(
        endedAt: Value(DateTime.now()),
        durationSeconds: Value(durationSeconds),
      ),
    );
  }

  Future<int> recordWatch({
    required String videoId,
    required int watchedSeconds,
  }) async {
    return into(watchEvents).insert(WatchEventsCompanion.insert(
      videoId: videoId,
      startedAt: DateTime.now(),
      watchedSeconds: Value(watchedSeconds),
    ));
  }

  /// Total seconds watched today (resets at local midnight).
  Future<int> secondsWatchedToday() async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final sumExp = watchEvents.watchedSeconds.sum();
    final query = selectOnly(watchEvents)
      ..addColumns([sumExp])
      ..where(watchEvents.startedAt.isBiggerOrEqualValue(start));
    final row = await query.getSingle();
    return row.read(sumExp) ?? 0;
  }

  /// Total seconds watched in the current calendar day, as a stream for the
  /// screen-time screen.
  Stream<int> watchSecondsTodayStream() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final sumExp = watchEvents.watchedSeconds.sum();
    final query = selectOnly(watchEvents)
      ..addColumns([sumExp])
      ..where(watchEvents.startedAt.isBiggerOrEqualValue(start));
    return query.map((row) => row.read(sumExp) ?? 0).watchSingle();
  }
}
