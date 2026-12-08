/// What the PC hub and a paired phone agree on: the endpoints, the JSON codec, the pairing link, discovery
/// messages, and the controls the PC's own screens have over its hub.
///
///   GET  /ping   no sign-in: {app: 'phoebix', version}; tells a phone it found a Phoebix PC.
///   POST /pair   {code, name} -> {token, deviceId, name}; the one-time code comes from the PC's QR code.
///   POST /rpc    `Authorization: Bearer TOKEN`; {method: 'billing.checkout', args: {...}} -> {result} or
///                {error: {kind, message}}. Only methods marked remote in api/methods.dart are served.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:phoebix_core/json.dart';

/// Phoebix's version (the same as pubspec.yaml; a test checks they agree). 2.0.0 is the Flutter app, after the
/// Python app's 1.x releases.
const appVersion = '2.0.0';
const defaultHubPort = 8765;

/// The hub answers discovery broadcasts on this UDP port (the phone looks for a PC that moved address).
const discoveryPort = 8766;
const discoveryAsk = 'PHOEBIX?';
const discoveryAnswer = 'PHOEBIX!';

/// A prescription photo (10 MB) base64-encoded, plus the bill.
const maxBody = 16 * 1024 * 1024;
const pairScheme = 'phoebix://pair';
const bytesTag = r'$bytes';

// ---- codec ------------------------------------------------------------------------------------------------

/// JSON-safe copy of [value]: bytes become {'$bytes': base64}, sets become lists.
Object? toWire(Object? value) {
  if (value is Uint8List) return {bytesTag: base64.encode(value)};
  if (value is Map) return {for (final e in value.entries) '${e.key}': toWire(e.value)};
  if (value is Set) return [for (final v in value) toWire(v)];
  if (value is List) return [for (final v in value) toWire(v)];
  return value;
}

/// The reverse of [toWire].
Object? fromWire(Object? value) {
  if (value is Map) {
    if (value.length == 1 && value[bytesTag] is String) return base64.decode(value[bytesTag]! as String);
    return <String, Object?>{for (final e in value.entries) '${e.key}': fromWire(e.value)};
  }
  if (value is List) return [for (final v in value) fromWire(v)];
  return value;
}

List<int> encodeBody(Object? value) => utf8.encode(jsonEncode(toWire(value)));

Object? decodeBody(List<int> bytes) => fromWire(jsonDecode(utf8.decode(bytes)));

// ---- the link a phone keeps -----------------------------------------------------------------------------------

/// Where the paired PC is, the SHA-256 of its certificate (pinned), and this phone's token.
class HubLink {
  const HubLink({required this.host, required this.port, required this.fingerprint, this.token = '', this.name = ''});

  factory HubLink.fromJson(Json j) => HubLink(host: j.str('host'), port: j.integer('port', defaultHubPort),
      fingerprint: j.str('fingerprint').toLowerCase(), token: j.str('token'), name: j.str('name'));

  final String host;
  final int port;
  final String fingerprint;
  final String token;

  /// This device's name as the PC knows it.
  final String name;

  HubLink copyWith({String? host, int? port, String? token, String? name}) => HubLink(host: host ?? this.host,
      port: port ?? this.port, fingerprint: fingerprint, token: token ?? this.token, name: name ?? this.name);

  Json toJson() => {'host': host, 'port': port, 'fingerprint': fingerprint, 'token': token, 'name': name};
}

class PairingLinkError implements Exception {
  const PairingLinkError();

  @override
  String toString() => 'This is not a Phoebix pairing code.';
}

/// `phoebix://pair?h=HOST&p=PORT&fp=SHA256&c=CODE` (CODE is the one-time pairing code).
String pairingLink(String host, int port, String fingerprint, String code) =>
    Uri(scheme: 'phoebix', host: 'pair', queryParameters: {'h': host, 'p': '$port', 'fp': fingerprint, 'c': code})
        .toString();

/// The PC's address and certificate from a pairing link, and the one-time code. Throws [PairingLinkError].
(HubLink, String) parsePairingLink(String text) {
  final uri = Uri.tryParse(text.trim());
  final q = uri?.queryParameters ?? const <String, String>{};
  final port = int.tryParse(q['p'] ?? '');
  if (uri == null || uri.scheme != 'phoebix' || uri.host != 'pair' || port == null ||
      !RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(q['fp'] ?? '') || (q['h'] ?? '').isEmpty || (q['c'] ?? '').isEmpty) {
    throw const PairingLinkError();
  }
  return (HubLink(host: q['h']!, port: port, fingerprint: q['fp']!.toLowerCase()), q['c']!);
}

// ---- the PC's control of its own hub -----------------------------------------------------------------------------

/// What the PC's screens can do with its hub (implemented in hub/server.dart, held next to the services).
abstract class HubControl {
  /// Starts or stops the hub to match the saved settings; gives [status].
  Future<Json> apply();

  /// {running, address, port, fingerprint, error}.
  Json status();

  /// The link (shown as a QR code) a phone uses to pair with [code].
  String pairingLink(String code);

  /// A device was removed: drop its signed-in session at once.
  void forget(int deviceId);

  /// The data was replaced (a backup restored): drop every device's session.
  void forgetAll();

  Future<void> stop();
}
