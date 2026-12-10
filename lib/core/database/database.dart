import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'daos/catalog_dao.dart';
import 'daos/contacts_dao.dart';
import 'daos/downloads_dao.dart';
import 'daos/settings_dao.dart';
import 'daos/usage_dao.dart';
import 'tables.dart';

export 'package:drift/drift.dart' hide MigrationStrategy, Column;

export 'tables.dart';

part 'database.g.dart';

/// The EUNA local SQLite database.
///
/// Tables: Videos, Playlists, PlaylistItems, ApprovedContacts, AppSettings,
/// UsageSessions, WatchEvents, DownloadJobs, SyncState.
///
/// DAOs: CatalogDao, DownloadsDao, ContactsDao, SettingsDao, UsageDao.
///
/// After editing any table / DAO, run:
///   dart run build_runner build --delete-conflicting-outputs
/// to regenerate `database.g.dart`.
@DriftDatabase(
  tables: [
    Videos,
    Playlists,
    PlaylistItems,
    ApprovedContacts,
    AppSettings,
    UsageSessions,
    WatchEvents,
    DownloadJobs,
    SyncState,
  ],
  daos: [
    CatalogDao,
    DownloadsDao,
    ContactsDao,
    SettingsDao,
    UsageDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Open the database at the app's documents directory.
  static Future<AppDatabase> open() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'euna_safe_world.sqlite'));
    return AppDatabase(NativeDatabase.createInBackground(file));
  }

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await customStatement('PRAGMA foreign_keys = ON;');
          // Seed the singleton sync-state row.
          await into(syncState).insert(const SyncStateCompanion(id: Value(1)));
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON;');
        },
      );
}

/// Riverpod provider for the singleton [AppDatabase].
///
/// In production this is opened lazily on first read. `main.dart` may override
/// it with an already-opened instance during bootstrap.
final appDatabaseProvider = FutureProvider<AppDatabase>((ref) async {
  final db = await AppDatabase.open();
  ref.onDispose(db.close);
  return db;
});

/// Convenience synchronous accessor that resolves the latest value of
/// [appDatabaseProvider]. Throws if the database is not yet ready.
final databaseProvider = Provider<AppDatabase>((ref) {
  final asyncValue = ref.watch(appDatabaseProvider);
  return asyncValue.requireValue;
});

/// DAO providers - depend on [databaseProvider].
final catalogDaoProvider = Provider<CatalogDao>(
    (ref) => ref.watch(databaseProvider).catalogDao);
final downloadsDaoProvider = Provider<DownloadsDao>(
    (ref) => ref.watch(databaseProvider).downloadsDao);
final contactsDaoProvider = Provider<ContactsDao>(
    (ref) => ref.watch(databaseProvider).contactsDao);
final settingsDaoProvider = Provider<SettingsDao>(
    (ref) => ref.watch(databaseProvider).settingsDao);
final usageDaoProvider = Provider<UsageDao>(
    (ref) => ref.watch(databaseProvider).usageDao);
