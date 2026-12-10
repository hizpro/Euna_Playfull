import 'package:drift/drift.dart';

import '../database.dart';
import '../tables.dart';

part 'settings_dao.g.dart';

/// Key/value settings, including the salted parent-PIN hash.
@DriftAccessor(tables: [AppSettings])
class SettingsDao extends DatabaseAccessor<AppDatabase> with _$SettingsDaoMixin {
  SettingsDao(super.db);

  Future<String?> get(String key) async {
    final row = await (select(appSettings)..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> set(String key, String value) async {
    await into(appSettings).insertOnConflictUpdate(
      AppSettingsCompanion(
        key: Value(key),
        value: Value(value),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<bool> has(String key) async =>
      (await (select(appSettings)..where((t) => t.key.equals(key)))
              .getSingleOrNull()) !=
      null;

  Future<void> remove(String key) async =>
      (delete(appSettings)..where((t) => t.key.equals(key))).go();

  Future<int> getInt(String key, {int defaultValue = 0}) async {
    final v = await get(key);
    return int.tryParse(v ?? '') ?? defaultValue;
  }

  Future<void> setInt(String key, int value) => set(key, value.toString());

  Future<bool> getBool(String key, {bool defaultValue = false}) async {
    final v = await get(key);
    if (v == null) return defaultValue;
    return v == '1' || v.toLowerCase() == 'true';
  }

  Future<void> setBool(String key, bool value) =>
      set(key, value ? '1' : '0');

  /// Convenience accessor for the parent PIN hash + salt.
  Future<({String hash, String salt})?> getPinHash() async {
    final hash = await get('parent_pin_hash');
    final salt = await get('parent_pin_salt');
    if (hash == null || salt == null) return null;
    return (hash: hash, salt: salt);
  }

  Future<void> setPinHash(String hash, String salt) async {
    await set('parent_pin_hash', hash);
    await set('parent_pin_salt', salt);
  }

  Future<void> clearPin() async {
    await remove('parent_pin_hash');
    await remove('parent_pin_salt');
  }
}
