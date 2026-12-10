import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'dart:io';

/// Verifies downloaded files against the catalog-declared SHA-256 digest.
class SignedUrlValidator {
  SignedUrlValidator._();

  /// Returns true when the file's SHA-256 matches [expectedSha256] (hex).
  static Future<bool> verifyFile(File file, String expectedSha256) async {
    if (!file.existsSync()) return false;
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString().toLowerCase() ==
        expectedSha256.toLowerCase();
  }

  /// Returns the lowercase hex SHA-256 of [bytes].
  static String hashBytes(List<int> bytes) =>
      sha256.convert(bytes).toString().toLowerCase();

  /// Returns the lowercase hex SHA-256 of [input].
  static String hashString(String input) =>
      sha256.convert(utf8.encode(input)).toString().toLowerCase();
}
