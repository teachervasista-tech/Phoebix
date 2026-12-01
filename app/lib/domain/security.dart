/// Password hashing: PBKDF2-HMAC-SHA256, stored as `pbkdf2_sha256$rounds$salt-hex$hash-hex`
/// (the same format the Python app used).
library;

import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

const iterations = 240000;

/// Makes a stored hash from a password (tests pass a faster one).
typedef PasswordHasher = Future<String> Function(String password);

String _hex(List<int> bytes) => bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

List<int> _unhex(String text) {
  if (text.length.isOdd || !RegExp(r'^[0-9a-fA-F]*$').hasMatch(text)) throw const FormatException('hex');
  return [for (var i = 0; i < text.length; i += 2) int.parse(text.substring(i, i + 2), radix: 16)];
}

Future<List<int>> _derive(String password, List<int> salt, int rounds) async {
  final algorithm = Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: rounds, bits: 256);
  final key = await algorithm.deriveKey(secretKey: SecretKey(utf8.encode(password)), nonce: salt);
  return key.extractBytes();
}

/// A new hash for [password]. [rounds] is lowered only by tests; verification reads it from the stored value.
Future<String> hashPassword(String password, {Random? random, int rounds = iterations}) async {
  final source = random ?? Random.secure();
  final salt = [for (var i = 0; i < 16; i++) source.nextInt(256)];
  return 'pbkdf2_sha256\$$rounds\$${_hex(salt)}\$${_hex(await _derive(password, salt, rounds))}';
}

/// True when [password] matches [stored]. A malformed stored value never matches.
Future<bool> verifyPassword(String password, String stored) async {
  final parts = stored.split(r'$');
  if (parts.length != 4) return false;
  try {
    final rounds = int.parse(parts[1]);
    if (rounds < 1) return false;
    final expected = parts[3].toLowerCase();
    final candidate = _hex(await _derive(password, _unhex(parts[2]), rounds));
    return _sameText(candidate, expected);
  } on FormatException {
    return false;
  }
}

/// Compares in time that does not depend on where the texts differ.
bool _sameText(String a, String b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
  }
  return diff == 0;
}
