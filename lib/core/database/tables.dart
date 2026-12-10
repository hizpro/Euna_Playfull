import 'package:drift/drift.dart';

/// Local copy of a video in the catalog.
///
/// `id` is the stable local identifier (== remote_id once synced). When
/// `isOfflineAvailable` is true a media file is present on disk at the path
/// resolved by [DownloadManager] / [MediaStorage]; otherwise only the metadata
/// is present and the video must be requested for download or streamed live.
class Videos extends Table {
  /// Stable video identifier from the backend.
  TextColumn get id => text()();

  /// Mirror of remote id (kept distinct to allow local-only preview rows).
  TextColumn get remoteId => text().nullable()();

  TextColumn get title => text()();
  TextColumn get description => text().nullable()();

  /// Local thumbnail cache path (may be null if only a remote URL is known).
  TextColumn get thumbnailPath => text().nullable()();
  /// Remote thumbnail URL.
  TextColumn get thumbnailUrl => text().nullable()();

  TextColumn get sourceType => text()(); // 'cdn' | 'youtube'
  TextColumn get sourceRef => text()(); // storage ref or youtube id

  IntColumn get durationSeconds => integer().withDefault(const Constant(0))();
  IntColumn get sizeBytes => integer().nullable()();
  TextColumn get sha256 => text().nullable()();

  /// True once the media file has been verified on disk.
  BoolColumn get isOfflineAvailable => boolean().withDefault(const Constant(false))();

  /// Catalog version when this row was first seen (used for "Baru" badge).
  IntColumn get addedInVersion => integer().withDefault(const Constant(0))();

  DateTimeColumn get publishedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// A curated collection of videos shown as a card on the child home.
class Playlists extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().nullable()();
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  /// Parent toggle. New playlists from sync are disabled by default.
  BoolColumn get enabledByParent => boolean().withDefault(const Constant(false))();

  IntColumn get addedInVersion => integer().withDefault(const Constant(0))();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// Many-to-many ordering between playlists and videos.
class PlaylistItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get playlistId => text().customConstraint('REFERENCES Playlists(id) ON DELETE CASCADE')();
  TextColumn get videoId => text().customConstraint('REFERENCES Videos(id) ON DELETE CASCADE')();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

/// Phone numbers a parent has approved for the child to call (emergency +
/// quick-dial). Active flags gate visibility in child mode.
class ApprovedContacts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get displayName => text()();
  TextColumn get phoneNumber => text()();
  TextColumn get relationshipLabel => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  BoolColumn get isOfficialEmergency => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

/// Generic key/value store for app configuration (parent PIN hash, toggles,
/// numeric limits). Pin hash + salt live here under keys `parent_pin_hash` and
/// `parent_pin_salt`.
class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {key};
}

/// One row per child session (between app open / unlock and close / lock).
class UsageSessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();
  IntColumn get durationSeconds => integer().withDefault(const Constant(0))();
}

/// Per-video watch events for screen-time accounting and analytics export.
class WatchEvents extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get videoId => text()();
  DateTimeColumn get startedAt => dateTime()();
  IntColumn get watchedSeconds => integer().withDefault(const Constant(0))();
}

/// Background download job state, mirrored from WorkManager + the API leases.
class DownloadJobs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get videoId => text()();
  TextColumn get state => text()(); // DownloadState.name
  DateTimeColumn get retryAfter => dateTime().nullable()();
  DateTimeColumn get leaseExpiresAt => dateTime().nullable()();
  TextColumn get localPath => text().nullable()();
  IntColumn get downloadedBytes => integer().withDefault(const Constant(0))();
  IntColumn get totalBytes => integer().nullable()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

/// Single-row table tracking the last successful catalog sync.
class SyncState extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  IntColumn get catalogVersion => integer().withDefault(const Constant(0))();
  TextColumn get etag => text().nullable()();
  DateTimeColumn get lastSuccessAt => dateTime().nullable()();
  TextColumn get lastError => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
