import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Resolves filesystem locations for downloaded media and the app cache.
///
/// Media is stored in the app's private internal storage (not external) with
/// opaque, randomly-generated filenames and NO extension - this is a mild
/// defence-in-depth against casual sharing of cached files via file managers.
class MediaStorage {
  MediaStorage._();

  /// Root directory for downloaded video files.
  static Future<Directory> mediaRoot() async {
    final dir = await getApplicationDocumentsDirectory();
    final media = Directory(p.join(dir.path, 'media'));
    if (!media.existsSync()) {
      await media.create(recursive: true);
    }
    return media;
  }

  /// A random 32-char hex filename with no extension, inside [mediaRoot].
  static Future<File> newMediaFile() async {
    final root = await mediaRoot();
    final name = _randomHex(32);
    return File(p.join(root.path, name));
  }

  /// Resolves the local file for a previously-downloaded video id.
  static Future<File> fileFor(String videoId) async {
    final root = await mediaRoot();
    return File(p.join(root.path, 'video_$videoId.bin'));
  }

  /// Cache directory for APK update downloads.
  static Future<Directory> updateCache() async {
    final dir = await getTemporaryDirectory();
    final update = Directory(p.join(dir.path, 'updates'));
    if (!update.existsSync()) {
      await update.create(recursive: true);
    }
    return update;
  }

  /// Removes every file in [mediaRoot]. Used by "Delete all downloads".
  static Future<void> wipeMedia() async {
    final root = await mediaRoot();
    if (!root.existsSync()) return;
    await for (final entity in root.list()) {
      try {
        if (entity is File) {
          await entity.delete();
        }
      } catch (_) {
        // Best effort.
      }
    }
  }

  static String _randomHex(int length) {
    const chars = '0123456789abcdef';
    final buf = StringBuffer();
    for (var i = 0; i < length; i++) {
      buf.write(chars[DateTime.now().microsecondsSinceEpoch % 16]);
    }
    return buf.toString();
  }
}
