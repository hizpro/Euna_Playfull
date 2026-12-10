/// Input validators shared by the setup wizard and parent screens.
class Validators {
  Validators._();

  /// 4-digit numeric PIN.
  static bool isValidPin(String input) =>
      RegExp(r'^\d{4}$').hasMatch(input);

  /// E.164-ish phone number: allows +, digits, spaces, dashes; length 7-15
  /// significant digits.
  static bool isValidPhone(String input) {
    final cleaned = input.replaceAll(RegExp(r'[\s\-()]'), '');
    return RegExp(r'^\+?\d{7,15}$').hasMatch(cleaned);
  }

  /// Non-empty after trimming.
  static bool isNonEmpty(String? input) =>
      input != null && input.trim().isNotEmpty;

  /// YouTube video id is 11 characters of base64-url alphabet.
  static bool isValidYouTubeId(String id) =>
      RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(id);

  /// SHA-256 hex digest.
  static bool isValidSha256(String hash) =>
      RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(hash);
}
