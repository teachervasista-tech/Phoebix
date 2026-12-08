// A fake Keygen that signs real machine files with a test Ed25519 key: validate-key, machine create,
// check-out and delete, with licence-key authorisation.
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart' as hash;
import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/services/licensing.dart';

const account = 'acct-test';

typedef J = Map<String, Object?>;

String _uuid() => List.generate(32, (_) => Random().nextInt(16).toRadixString(16)).join();

class FakeKeygen {
  FakeKeygen(this.now);

  DateTime Function() now;
  late SimpleKeyPair signingKey;
  late String publicHex;
  final licenses = <String, J>{};
  final machines = <String, J>{};
  var offline = false;

  Future<void> init() async {
    signingKey = await Ed25519().newKeyPair();
    publicHex = _hexOf((await signingKey.extractPublicKey()).bytes);
  }

  static String _hexOf(List<int> bytes) => [for (final b in bytes) b.toRadixString(16).padLeft(2, '0')].join();

  void addLicense(String key, {int max = 1, String status = 'ACTIVE', String? expiry,
          List<String> entitlements = const []}) =>
      licenses[key] = {'id': _uuid(), 'status': status, 'expiry': expiry, 'max': max, 'name': 'Test Pharmacy',
          'entitlements': entitlements};

  Map<String, J> _machinesOf(String key) =>
      {for (final e in machines.entries) if (e.value['licenseKey'] == key) e.key: e.value};

  Future<(int, J)> transport(String method, String url, Map<String, String> headers, J? sent) async {
    if (offline) throw const Offline('no network');
    // As Keygen would read it: through JSON.
    final body = sent == null ? null : (jsonDecode(jsonEncode(sent)) as Map).cast<String, Object?>();
    const base = 'https://api.keygen.sh/v1/accounts/$account';
    expect(url, startsWith(base));
    final uri = Uri.parse(url);
    final path = uri.path.substring(Uri.parse(base).path.length);
    final authKey = (headers['Authorization'] ?? '').replaceFirst('License ', '');
    if (method == 'POST' && path == '/licenses/actions/validate-key') {
      final meta = body!['meta']! as J;
      final key = meta['key']! as String;
      final fingerprint = (meta['scope']! as J)['fingerprint'];
      final lic = licenses[key];
      if (lic == null) return (200, <String, Object?>{'meta': {'valid': false, 'code': 'NOT_FOUND'}, 'data': null});
      final data = {'id': lic['id'], 'type': 'licenses'};
      if (lic['status'] != 'ACTIVE') return (200, <String, Object?>{'meta': {'valid': false, 'code': lic['status']}, 'data': data});
      if (!_machinesOf(key).values.any((m) => m['fingerprint'] == fingerprint)) {
        return (200, <String, Object?>{'meta': {'valid': false, 'code': 'NO_MACHINE'}, 'data': data});
      }
      return (200, <String, Object?>{'meta': {'valid': true, 'code': 'VALID'}, 'data': data});
    }
    final lic = licenses[authKey];
    if (lic == null) return (401, <String, Object?>{'errors': [{'title': 'Unauthorized'}]});
    if (method == 'POST' && path == '/machines') {
      final data = body!['data']! as J;
      if ((((data['relationships']! as J)['license']! as J)['data']! as J)['id'] != lic['id']) {
        return (403, <String, Object?>{'errors': [{'title': 'Forbidden'}]});
      }
      if (_machinesOf(authKey).length >= (lic['max']! as int)) {
        return (422, <String, Object?>{'errors': [{'title': 'Unprocessable resource', 'code': 'MACHINE_LIMIT_EXCEEDED',
            'detail': 'machine count has exceeded maximum allowed by current policy'}]});
      }
      final id = _uuid();
      machines[id] = {'fingerprint': (data['attributes']! as J)['fingerprint'], 'licenseKey': authKey};
      return (201, <String, Object?>{'data': {'id': id, 'type': 'machines'}});
    }
    if (path.startsWith('/machines/')) {
      final ident = path.split('/')[2];
      final id = _machinesOf(authKey).entries.where((e) => e.key == ident || e.value['fingerprint'] == ident)
          .map((e) => e.key).firstOrNull;
      if (id == null) return (404, <String, Object?>{'errors': [{'title': 'Not found'}]});
      if (method == 'DELETE') {
        machines.remove(id);
        return (204, <String, Object?>{});
      }
      if (path.endsWith('/actions/check-out')) {
        final ttl = int.parse(uri.queryParameters['ttl']!);
        final include = (uri.queryParameters['include'] ?? '').split(',');
        return (200, <String, Object?>{'data': {'type': 'machine-files', 'attributes': {
          'certificate': await certificate(authKey, id, ttl, withEntitlements: include.contains('license.entitlements'))}}});
      }
    }
    return (404, <String, Object?>{'errors': [{'title': 'Not found'}]});
  }

  Future<String> certificate(String key, String machineId, int ttl, {SimpleKeyPair? signWith,
      bool withEntitlements = false}) async {
    final lic = licenses[key]!;
    final fingerprint = machines[machineId]!['fingerprint']! as String;
    final issued = now();
    final payload = {
      'meta': {'issued': issued.toIso8601String(), 'expiry': issued.add(Duration(seconds: ttl)).toIso8601String(), 'ttl': ttl},
      'data': {'type': 'machines', 'id': machineId, 'attributes': {'fingerprint': fingerprint}},
      'included': [
        {'type': 'licenses', 'id': lic['id'],
            'attributes': {'name': lic['name'], 'status': lic['status'], 'expiry': lic['expiry']}},
        // As Keygen's JSON:API includes them: one object per entitlement.
        if (withEntitlements)
          for (final code in lic['entitlements']! as List<String>)
            {'type': 'entitlements', 'id': _uuid(), 'attributes': {'code': code, 'name': code}},
      ],
    };
    final aesKey = hash.sha256.convert(utf8.encode(key + fingerprint)).bytes;
    final nonce = List.generate(12, (_) => Random.secure().nextInt(256));
    final sealed = await AesGcm.with256bits().encrypt(utf8.encode(jsonEncode(payload)), secretKey: SecretKey(aesKey), nonce: nonce);
    final enc = [sealed.cipherText, nonce, sealed.mac.bytes].map(base64.encode).join('.');
    final sig = await Ed25519().sign(utf8.encode('machine/$enc'), keyPair: signWith ?? signingKey);
    final blob = base64.encode(utf8.encode(jsonEncode({'enc': enc, 'sig': base64.encode(sig.bytes), 'alg': 'aes-256-gcm+ed25519'})));
    final lines = [for (var i = 0; i < blob.length; i += 80) blob.substring(i, min(i + 80, blob.length))];
    return '-----BEGIN MACHINE FILE-----\n${lines.join('\n')}\n-----END MACHINE FILE-----\n';
  }
}
