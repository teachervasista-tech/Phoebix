/// Web Push from the head office to the owner's browsers, with no third-party account: the server's own VAPID key
/// pair (RFC 8292) says who is sending, and each message is encrypted for the browser that subscribed (RFC 8291,
/// aes128gcm). The browser's push service (Google's, Mozilla's, Apple's) only carries the encrypted bytes.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:pointycastle/export.dart' as pc;

final _p256 = pc.ECDomainParameters('secp256r1');
final _random = Random.secure();

String b64url(List<int> bytes) => base64Url.encode(bytes).replaceAll('=', '');

Uint8List unb64url(String text) => base64Url.decode(base64Url.normalize(text.trim()));

BigInt _int(List<int> bytes) => bytes.fold(BigInt.zero, (n, b) => (n << 8) | BigInt.from(b));

Uint8List _bytes(BigInt n, int length) {
  final out = Uint8List(length);
  for (var i = length - 1; i >= 0; i--) {
    out[i] = (n & BigInt.from(0xff)).toInt();
    n >>= 8;
  }
  return out;
}

/// A random private key: a number from 1 to the curve's order - 1, as 32 bytes.
Uint8List _newPrivateKey() {
  while (true) {
    final d = Uint8List.fromList(List.generate(32, (_) => _random.nextInt(256)));
    final n = _int(d);
    if (n > BigInt.zero && n < _p256.n) return d;
  }
}

/// The uncompressed public key (65 bytes, 0x04 first) of [privateKey].
Uint8List publicKeyOf(Uint8List privateKey) => (_p256.G * _int(privateKey))!.getEncoded(false);

/// Whether [key] is an uncompressed P-256 public key, as a browser's subscription gives it.
bool isPublicKey(List<int> key) {
  if (key.length != 65 || key.first != 4) return false;
  try {
    return _p256.curve.decodePoint(key) != null;
  } on ArgumentError {
    return false;
  }
}

/// The head office's VAPID key pair: browsers accept pushes signed with it for the subscriptions made with its
/// public key.
class VapidKeys {
  VapidKeys(this.privateKey) : publicKey = publicKeyOf(privateKey);

  factory VapidKeys.generate() => VapidKeys(_newPrivateKey());

  factory VapidKeys.fromJson(Map<String, Object?> json) => VapidKeys(unb64url(json['private']! as String));

  final Uint8List privateKey;
  final Uint8List publicKey;

  /// What a browser subscribes with (applicationServerKey).
  String get publicKeyText => b64url(publicKey);

  Map<String, Object?> toJson() => {'private': b64url(privateKey)};

  /// The Authorization header for a push to [endpoint]: a JWT for the push service's origin, valid 12 hours,
  /// naming [subject] (a mailto: or https: contact for the push service), signed ES256.
  String authorization(Uri endpoint, {required String subject, required DateTime now}) {
    final audience = endpoint.replace(path: '', query: null, fragment: null).origin;
    final header = b64url(utf8.encode(jsonEncode({'typ': 'JWT', 'alg': 'ES256'})));
    final claims = b64url(utf8.encode(jsonEncode({
      'aud': audience, 'exp': now.add(const Duration(hours: 12)).millisecondsSinceEpoch ~/ 1000, 'sub': subject,
    })));
    final signer = pc.ECDSASigner(pc.SHA256Digest(), pc.HMac(pc.SHA256Digest(), 64))
      ..init(true, pc.PrivateKeyParameter<pc.ECPrivateKey>(pc.ECPrivateKey(_int(privateKey), _p256)));
    final signature = signer.generateSignature(utf8.encode('$header.$claims')) as pc.ECSignature;
    final jwt = '$header.$claims.${b64url([..._bytes(signature.r, 32), ..._bytes(signature.s, 32)])}';
    return 'vapid t=$jwt, k=$publicKeyText';
  }
}

List<int> _hmac(List<int> key, List<int> data) => Hmac(sha256, key).convert(data).bytes;

/// HKDF-SHA256 (RFC 5869) for at most 32 bytes.
List<int> _hkdf(List<int> salt, List<int> ikm, List<int> info, int length) =>
    _hmac(_hmac(salt, ikm), [...info, 1]).sublist(0, length);

/// [plaintext] encrypted for one browser (RFC 8291): its public key [userAgentKey] and [authSecret], from its
/// subscription. A fresh key pair and salt are made for each message; tests pass [senderKey] and [salt].
Uint8List encryptPush(List<int> plaintext, {required List<int> userAgentKey, required List<int> authSecret,
    Uint8List? senderKey, List<int>? salt, int recordSize = 4096}) {
  final private = senderKey ?? _newPrivateKey();
  final public = publicKeyOf(private);
  final salted = salt ?? List.generate(16, (_) => _random.nextInt(256));
  final shared = (_p256.curve.decodePoint(userAgentKey)! * _int(private))!.x!.toBigInteger()!;
  final ikm = _hkdf(authSecret, _bytes(shared, 32), [...utf8.encode('WebPush: info'), 0, ...userAgentKey, ...public], 32);
  final cek = _hkdf(salted, ikm, [...utf8.encode('Content-Encoding: aes128gcm'), 0], 16);
  final nonce = _hkdf(salted, ikm, [...utf8.encode('Content-Encoding: nonce'), 0], 12);
  final cipher = pc.GCMBlockCipher(pc.AESEngine())
    ..init(true, pc.AEADParameters(pc.KeyParameter(Uint8List.fromList(cek)), 128, Uint8List.fromList(nonce), Uint8List(0)));
  final body = cipher.process(Uint8List.fromList([...plaintext, 2]));
  final size = ByteData(4)..setUint32(0, recordSize);
  return Uint8List.fromList([...salted, ...size.buffer.asUint8List(), public.length, ...public, ...body]);
}

/// A browser's push subscription: where to send, and its keys.
class PushTarget {
  const PushTarget({required this.endpoint, required this.p256dh, required this.auth});

  final String endpoint;
  final String p256dh;
  final String auth;
}

/// Sends one push: (endpoint, headers, body) -> the push service's HTTP status. Throws [IOException] when it
/// cannot be reached.
typedef PushTransport = Future<int> Function(Uri endpoint, Map<String, String> headers, List<int> body);

Future<int> httpPush(Uri endpoint, Map<String, String> headers, List<int> body) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
  try {
    final request = await client.postUrl(endpoint);
    headers.forEach(request.headers.set);
    request.contentLength = body.length;
    request.add(body);
    final response = await request.close().timeout(const Duration(seconds: 20));
    await response.drain<void>();
    return response.statusCode;
  } finally {
    client.close(force: true);
  }
}

/// Sends [message] (JSON for the service worker) to [target]: the push service's status. 404 and 410 mean the
/// subscription is gone and should be forgotten.
Future<int> sendPush(PushTarget target, Map<String, Object?> message, {required VapidKeys keys,
    required String subject, required DateTime now, PushTransport transport = httpPush}) {
  final endpoint = Uri.parse(target.endpoint);
  final body = encryptPush(utf8.encode(jsonEncode(message)), userAgentKey: unb64url(target.p256dh),
      authSecret: unb64url(target.auth));
  return transport(endpoint, {
    'authorization': keys.authorization(endpoint, subject: subject, now: now),
    'content-encoding': 'aes128gcm', 'content-type': 'application/octet-stream', 'ttl': '86400',
    'urgency': 'normal',
  }, body);
}
