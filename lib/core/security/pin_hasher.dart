import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Salten SHA-256 hashing for the parent PIN.
///
/// PINs are NEVER stored in plaintext. We generate a 32-byte random salt per
/// device and store `salt + SHA-256(salt + pin)` in the Drift `AppSettings`
/// table under keys `parent_pin_hash` and `parent_pin_salt`.
class PinHasher {
  PinHasher._();

  static final Random _random = Random.secure();

  /// Generate a 32-byte salt encoded as hex.
  static String generateSalt() {
    final bytes = List<int>.generate(32, (_) => _random.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// Hash a PIN with the given hex salt. Returns hex digest.
  static String hash(String pin, String salt) {
    final combined = utf8.encode(salt + pin);
    return sha256.convert(combined).toString();
  }

  /// Verify a plaintext PIN against a stored hex hash + hex salt.
  static bool verify(String pin, String storedHash, String salt) {
    final candidate = hash(pin, salt);
    // Constant-time-ish comparison.
    if (candidate.length != storedHash.length) return false;
    var same = true;
    for (var i = 0; i < candidate.length; i++) {
      if (candidate[i] != storedHash[i]) same = false;
    }
    return same;
  }

  /// Convenience: produce a fresh (salt, hash) pair for a new PIN.
  static ({String salt, String hash}) hashWithRandomSalt(String pin) {
    final salt = generateSalt();
    return (salt: salt, hash: hash(pin, salt));
  }
}
