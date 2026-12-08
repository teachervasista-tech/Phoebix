/// Phones and tablets that work against this PC: hub settings, one-time pairing codes, paired devices.
///
/// The PC is the hub; phones and tablets are terminals that call its services over the shop's network. An
/// administrator starts pairing on the PC, which shows a one-time code (as a QR code). The phone sends the code
/// back once and gets a long random token that identifies it from then on. Only a SHA-256 of the token is
/// stored, so reading the database does not give anyone a working token. Removing a device stops its token
/// working at once.
library;

import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import '../data/database.dart';
import 'package:phoebix_core/text.dart';
import 'core.dart';

const hubKey = 'hub';
const pairingKey = 'hubPairing';
const defaultPort = 8765;
const defaultHub = <String, Object?>{'enabled': false, 'port': defaultPort};
const pairingMinutes = 10;

String tokenHash(String token) => sha256.convert(utf8.encode(token)).toString();

final _random = Random.secure();

/// A random URL-safe text with [bytes] bytes of entropy.
String randomToken(int bytes) => base64Url.encode([for (var i = 0; i < bytes; i++) _random.nextInt(256)]).replaceAll('=', '');

bool _sameText(String a, String b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
  }
  return diff == 0;
}

class DeviceService {
  DeviceService(this.db, this.session);

  final Database db;
  final Session session;

  // ---- hub settings (administrators) ------------------------------------------------

  Rec hubSettings() => db.read((r) => r.settings.get(hubKey, defaultHub));

  Rec saveHubSettings(Rec data) {
    session.requireAdmin();
    int port;
    try {
      port = isTruthy(data['port']) ? wholeNumber(data['port']) : defaultPort;
    } on FormatException {
      throw const ServiceError('Port must be a number.');
    }
    if (port < 1024 || port > 65535) throw const ServiceError('Choose a port between 1024 and 65535.');
    db.write((r) => r.settings.put(hubKey, {'enabled': data['enabled'] == true, 'port': port}));
    return hubSettings();
  }

  // ---- pairing -----------------------------------------------------------------------

  /// A new one-time pairing code, valid for 10 minutes. Starting again replaces the previous code.
  Rec startPairing() {
    session.requireAdmin();
    final code = randomToken(16);
    final expires = nowStamp(DateTime.now().add(const Duration(minutes: pairingMinutes)));
    db.write((r) => r.settings.put(pairingKey, {'codeHash': tokenHash(code), 'expiresAt': expires}));
    return {'code': code, 'expiresAt': expires};
  }

  void cancelPairing() {
    session.requireAdmin();
    db.write((r) => r.settings.put(pairingKey, <String, Object?>{}));
  }

  /// Called by the hub when a phone presents a pairing code. Returns the device's new token (shown only once).
  Rec completePairing(String? code, String? deviceName) {
    final cleaned = words(deviceName ?? '').join(' ');
    final name = cleaned.isEmpty ? 'Mobile device' : String.fromCharCodes(cleaned.runes.take(60));
    return db.write((r) {
      final pending = r.settings.get(pairingKey, const {});
      final expected = (pending['codeHash'] as String?) ?? '';
      if (expected.isEmpty || !_sameText(expected, tokenHash(code ?? ''))) {
        throw const ServiceError('This pairing code is not valid. Start pairing again on the PC.');
      }
      if (((pending['expiresAt'] as String?) ?? '').compareTo(nowStamp()) < 0) {
        throw const ServiceError('This pairing code has expired. Start pairing again on the PC.');
      }
      final token = randomToken(32);
      final id = r.devices.add(name, tokenHash(token), nowStamp());
      r.settings.put(pairingKey, <String, Object?>{}); // one code pairs one device
      return {'token': token, 'deviceId': id, 'name': name};
    });
  }

  /// The active device this token belongs to (noting that it was seen), or null.
  Rec? deviceForToken(String? token) {
    if (token == null || token.isEmpty) return null;
    final device = db.read((r) => r.devices.activeByTokenHash(tokenHash(token)));
    final now = nowStamp();
    // "Last seen" is written at most once a minute, so ordinary calls stay read-only.
    if (device != null && ((device['lastSeen'] as String?) ?? '').padRight(16).substring(0, 16) != now.substring(0, 16)) {
      db.write((r) => r.devices.touch(device['id']! as int, now));
    }
    return device;
  }

  // ---- paired devices (administrators) ----------------------------------------------------

  List<Rec> list() {
    session.requireAdmin();
    return db.read((r) => r.devices.all());
  }

  void revoke(int deviceId) {
    session.requireAdmin();
    db.write((r) {
      if (!r.devices.revoke(deviceId, nowStamp())) throw const ServiceError('Device not found or already removed.');
    });
  }
}
