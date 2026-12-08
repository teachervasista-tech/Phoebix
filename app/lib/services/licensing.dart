/// Keygen.sh licensing: activate this PC, keep a signed machine file, and refuse to work without one.
///
/// * Activation (online, once per PC): validate the licence key scoped to this PC's fingerprint, register the
///   PC as a Keygen "machine" if needed, then check out a machine file.
/// * The machine file is encrypted with SHA-256(licence key + fingerprint) and signed with the account's
///   Ed25519 key. Phoebix works only while the signature verifies with the public key built into the app, the
///   file is for this PC's fingerprint, and it has not expired. Copying the app or its licence folder to
///   another PC therefore does not work, and nobody can make a machine file without Keygen's private key.
/// * At start-up and every few hours Phoebix checks online and renews the file. A licence that was suspended,
///   expired or had this PC removed stops at the next online check; offline, the PC keeps working until its
///   machine file expires.
///
/// Phones and tablets paired with a licensed PC are covered by its licence and are never activated.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart' as hash;
import 'package:cryptography/cryptography.dart';

import '../data/database.dart';
import 'core.dart';
import 'license_config.dart';

const appSalt = 'phoebix-pharmacy-desktop';
const machineFileName = 'machine.lic';
const stateFileName = 'license.json';
const _activationCodes = {'NO_MACHINE', 'NO_MACHINES', 'FINGERPRINT_SCOPE_MISMATCH'};
const clockSkew = Duration(minutes: 10);
const _jsonApi = 'application/vnd.api+json';

const _messages = {
  'NOT_FOUND': 'This licence key does not exist. Check it and try again.',
  'SUSPENDED': 'This licence has been suspended. Contact your Phoebix supplier.',
  'EXPIRED': 'This licence has expired. Contact your Phoebix supplier to renew it.',
  'BANNED': 'This licence has been blocked. Contact your Phoebix supplier.',
  'OVERDUE': 'This licence missed its required check-in. Connect to the internet and try again.',
  'TOO_MANY_MACHINES': 'This licence is already in use on its maximum number of computers. Deactivate it on '
      'another computer (Settings → Licence) or ask your supplier for more seats.',
  'NO_MACHINE': 'This computer is not activated for this licence.',
  'NO_MACHINES': 'This computer is not activated for this licence.',
  'FINGERPRINT_SCOPE_MISMATCH': 'This computer is not activated for this licence.',
};

/// The licence cannot be used; the message is shown to the user.
class LicenseError extends ServiceError {
  const LicenseError(super.message);
}

/// Keygen could not be reached (no internet, a firewall, a timeout).
class Offline implements Exception {
  const Offline(this.reason);

  final String reason;

  @override
  String toString() => reason;
}

/// Sends one request to Keygen: (HTTP status, decoded JSON or {}). Throws [Offline] when Keygen cannot be reached.
typedef KeygenTransport = Future<(int, Rec)> Function(String method, String url, Map<String, String> headers, Rec? body);

Future<(int, Rec)> httpTransport(String method, String url, Map<String, String> headers, Rec? body) async {
  final client = HttpClient()..connectionTimeout = keygenTimeout;
  try {
    final request = await client.openUrl(method, Uri.parse(url)).timeout(keygenTimeout);
    headers.forEach(request.headers.set);
    if (body != null) request.add(utf8.encode(jsonEncode(body)));
    final response = await request.close().timeout(keygenTimeout);
    final text = await response.transform(utf8.decoder).join().timeout(keygenTimeout);
    Object? decoded;
    try {
      decoded = text.isEmpty ? null : jsonDecode(text);
    } on FormatException {
      decoded = null;
    }
    return (response.statusCode, decoded is Map ? decoded.cast<String, Object?>() : <String, Object?>{});
  } on SocketException catch (error) {
    throw Offline(error.message);
  } on TimeoutException {
    throw const Offline('Keygen did not answer in time.');
  } on HandshakeException catch (error) {
    throw Offline(error.message);
  } on HttpException catch (error) {
    throw Offline(error.message);
  } finally {
    client.close(force: true);
  }
}

/// A stable raw ID for this device: the Windows MachineGuid, or a random ID kept in [folder] elsewhere.
Future<String> rawDeviceId(String folder) async {
  if (Platform.isWindows) {
    try {
      final result = await Process.run('reg', [
        'query', r'HKLM\SOFTWARE\Microsoft\Cryptography', '/v', 'MachineGuid', '/reg:64'
      ]);
      final match = RegExp(r'MachineGuid\s+REG_SZ\s+(\S+)').firstMatch('${result.stdout}');
      if (match != null) return match.group(1)!;
    } on ProcessException {
      // Falls back to an install ID below.
    }
  }
  final file = File('$folder${Platform.pathSeparator}device-id');
  try {
    final saved = file.readAsStringSync().trim();
    if (saved.isNotEmpty) return saved;
  } on FileSystemException {
    // Made below.
  }
  final made = randomHex(32);
  file
    ..createSync(recursive: true)
    ..writeAsStringSync(made);
  return made;
}

/// The licence fingerprint: the device ID hashed, so the raw ID never leaves the PC (same as the Python app).
String fingerprintOf(String rawId) =>
    hash.Hmac(hash.sha256, utf8.encode(appSalt)).convert(utf8.encode(rawId)).toString();

DateTime? _time(Object? value) => value == null || '$value'.isEmpty ? null : DateTime.tryParse('$value')?.toUtc();

String _errorsText(Rec payload) {
  final parts = <String>[];
  for (final e in records(payload['errors'])) {
    final code = '${e['code'] ?? ''}';
    if (_messages.containsKey(code)) return _messages[code]!;
    parts.add([e['title'], e['detail']].where((x) => x != null && '$x'.isNotEmpty).join(' '));
  }
  final text = parts.where((p) => p.isNotEmpty).join('; ');
  return text.isEmpty ? 'Keygen refused the request.' : text;
}

bool _machineLimit(Rec payload) => records(payload['errors'])
    .any((e) => '${e['code'] ?? ''}'.contains('MACHINE_LIMIT') || '${e['detail'] ?? ''}'.toLowerCase().contains('limit'));

List<int> _b64(String text) => base64.decode(text);

/// Checks a Keygen machine file and returns its decoded payload. Throws [LicenseError] if it is not genuine,
/// not for this PC and licence, expired, or issued in the future (the clock was turned back).
Future<Rec> verifyMachineFile(String text, String licenseKey, String fingerprint, String publicKeyHex,
    {required DateTime now}) async {
  final body = const LineSplitter()
      .convert(text)
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty && !l.startsWith('-----'))
      .join();
  final String enc;
  final String sig;
  final String alg;
  try {
    final envelope = (jsonDecode(utf8.decode(_b64(body))) as Map).cast<String, Object?>();
    (enc, sig, alg) = (envelope['enc']! as String, envelope['sig']! as String, envelope['alg']! as String);
  } on Object {
    throw const LicenseError('The licence file is damaged. Connect to the internet and activate again.');
  }
  if (alg != 'aes-256-gcm+ed25519' && alg != 'base64+ed25519') {
    throw LicenseError("Unsupported licence file algorithm '$alg'.");
  }
  bool genuine;
  try {
    final key = SimplePublicKey(_hex(publicKeyHex), type: KeyPairType.ed25519);
    genuine = await Ed25519().verify(utf8.encode('machine/$enc'), signature: Signature(_b64(sig), publicKey: key));
  } on Object {
    genuine = false;
  }
  if (!genuine) throw const LicenseError('The licence file is not genuine.');
  final Rec payload;
  try {
    final List<int> plain;
    if (alg.startsWith('aes-256-gcm')) {
      final parts = enc.split('.');
      final key = hash.sha256.convert(utf8.encode(licenseKey + fingerprint)).bytes;
      plain = await AesGcm.with256bits().decrypt(
          SecretBox(_b64(parts[0]), nonce: _b64(parts[1]), mac: Mac(_b64(parts[2]))),
          secretKey: SecretKey(key));
    } else {
      plain = _b64(enc);
    }
    payload = (jsonDecode(utf8.decode(plain)) as Map).cast<String, Object?>();
  } on Object {
    throw const LicenseError('This licence file belongs to another computer or licence key.');
  }
  final meta = recordOf(payload['meta']);
  final issued = _time(meta['issued']);
  final expiry = _time(meta['expiry']);
  if (issued == null || expiry == null) throw const LicenseError('The licence file has no validity period.');
  if (issued.isAfter(now.add(clockSkew))) {
    throw const LicenseError("This computer's date and time are wrong (earlier than the licence was issued). "
        'Correct the clock and start Phoebix again.');
  }
  if (expiry.isBefore(now)) {
    throw const LicenseError('The licence needs to be renewed online. Connect this computer to the internet and '
        'start Phoebix again.');
  }
  if (recordOf(recordOf(payload['data'])['attributes'])['fingerprint'] != fingerprint) {
    throw const LicenseError('This licence file belongs to another computer.');
  }
  final license = records(payload['included']).where((i) => i['type'] == 'licenses').firstOrNull;
  if (license != null) {
    final attributes = recordOf(license['attributes']);
    final status = '${attributes['status'] ?? ''}'.toUpperCase();
    if (const {'SUSPENDED', 'BANNED', 'EXPIRED'}.contains(status)) {
      throw LicenseError(_messages[status] ?? 'Licence status: $status.');
    }
    final licenseExpiry = _time(attributes['expiry']);
    if (licenseExpiry != null && licenseExpiry.isBefore(now)) throw LicenseError(_messages['EXPIRED']!);
  }
  return payload;
}

/// The entitlement codes a verified machine file carries ('MULTI_BRANCH'); none when it was checked out without
/// them (before this version of Phoebix, until its next renewal).
List<String> entitlementsOf(Rec payload) => [
      for (final i in records(payload['included']))
        if (i['type'] == 'entitlements' && recordOf(i['attributes'])['code'] is String)
          recordOf(i['attributes'])['code']! as String,
    ];

List<int> _hex(String text) =>
    [for (var i = 0; i + 1 < text.length; i += 2) int.parse(text.substring(i, i + 2), radix: 16)];

class LicenseService {
  LicenseService(this.folder,
      {required this.fingerprint,
      KeygenTransport? transport,
      this.accountId = keygenAccountId,
      this.publicKeyHex = keygenPublicKeyHex,
      DateTime Function()? clock,
      this.ttl = machineFileTtl,
      this.machineName = 'Phoebix PC'})
      : transport = transport ?? httpTransport,
        clock = clock ?? (() => DateTime.now().toUtc());

  /// The licence for this PC, kept in [folder].
  static Future<LicenseService> forThisDevice(String folder) async => LicenseService(folder,
      fingerprint: fingerprintOf(await rawDeviceId(folder)),
      machineName: Platform.localHostname.isEmpty ? 'Phoebix PC' : Platform.localHostname);

  final String folder;
  final String fingerprint;
  final KeygenTransport transport;
  final String accountId;
  final String publicKeyHex;
  final DateTime Function() clock;
  final Duration ttl;
  final String machineName;

  /// The last [status] result: other calls are refused while it is not ok.
  Rec last = const {'ok': false, 'message': 'The licence has not been checked yet.'};

  bool get ok => last['ok'] == true;

  /// Whether the licence checked last carries [code] (an entitlement such as 'MULTI_BRANCH').
  bool entitled(String code) => ok && (last['entitlements'] is List) && (last['entitlements']! as List).contains(code);

  bool get configured => accountId.trim().isNotEmpty && publicKeyHex.trim().length == 64;

  // ---- storage ------------------------------------------------------------------------------------------

  File _file(String name) => File('$folder${Platform.pathSeparator}$name');

  Rec _state() {
    try {
      final decoded = jsonDecode(_file(stateFileName).readAsStringSync());
      return decoded is Map ? decoded.cast<String, Object?>() : {};
    } on Object {
      return {};
    }
  }

  void _write(String name, String text) {
    Directory(folder).createSync(recursive: true);
    final partial = _file('$name.part')..writeAsStringSync(text);
    partial.renameSync(_file(name).path);
  }

  void _saveState(Rec state) => _write(stateFileName, jsonEncode(state));

  void _dropMachineFile() {
    try {
      _file(machineFileName).deleteSync();
    } on FileSystemException {
      // Already gone.
    }
  }

  // ---- Keygen API --------------------------------------------------------------------------------------

  Future<(int, Rec)> _call(String method, String path, {String? key, Rec? body, Map<String, String>? query}) {
    final headers = {'Accept': _jsonApi, if (body != null) 'Content-Type': _jsonApi, if (key != null) 'Authorization': 'License $key'};
    final url = '$keygenApiBase${Uri.encodeComponent(accountId)}$path'
        '${query == null ? '' : '?${Uri(queryParameters: query).query}'}';
    return transport(method, url, headers, body);
  }

  Future<Rec> _validate(String key) async {
    final (status, payload) = await _call('POST', '/licenses/actions/validate-key', body: {
      'meta': {'key': key, 'scope': {'fingerprint': fingerprint}}
    });
    if (status >= 500) throw Offline('Keygen returned $status');
    if (payload['errors'] != null && payload['meta'] == null) throw LicenseError(_errorsText(payload));
    return payload;
  }

  Future<String> _activateMachine(String key, String licenseId) async {
    final (status, payload) = await _call('POST', '/machines', key: key, body: {
      'data': {
        'type': 'machines',
        'attributes': {'fingerprint': fingerprint, 'platform': _short(Platform.operatingSystemVersion),
            'name': _short(machineName)},
        'relationships': {'license': {'data': {'type': 'licenses', 'id': licenseId}}},
      }
    });
    if (status >= 400 || payload['errors'] != null) {
      if (_machineLimit(payload)) throw LicenseError(_messages['TOO_MANY_MACHINES']!);
      throw LicenseError('Activation failed: ${_errorsText(payload)}');
    }
    return recordOf(payload['data'])['id']! as String;
  }

  static String _short(String text) => text.length > 60 ? text.substring(0, 60) : text;

  Future<String> _checkOut(String key, String machineId) async {
    final (status, payload) = await _call('POST', '/machines/${Uri.encodeComponent(machineId)}/actions/check-out',
        // The licence and its entitlements (such as MULTI_BRANCH) go inside the signed file, so they can be read
        // offline and cannot be added by editing it.
        key: key, query: {'encrypt': 'true', 'ttl': '${ttl.inSeconds}', 'include': 'license.entitlements,license'});
    if (status >= 400 || payload['errors'] != null) {
      throw LicenseError('Could not download the licence file: ${_errorsText(payload)}');
    }
    final certificate = recordOf(recordOf(payload['data'])['attributes'])['certificate'];
    if (certificate is! String || certificate.isEmpty) throw const LicenseError('Keygen did not return a licence file.');
    return certificate;
  }

  // ---- what the app calls ------------------------------------------------------------------------------

  /// What is on disk, checked offline: {ok, message, keyHint, fingerprint, …}. Never touches the network.
  Future<Rec> status() async {
    if (!configured) return _result(false, 'This copy of Phoebix has no licence configuration. Contact your supplier.');
    final state = _state();
    final key = '${state['key'] ?? ''}';
    if (key.isEmpty) return _result(false, 'Enter your licence key to activate Phoebix on this computer.', state);
    final now = clock();
    final lastSeen = _time(state['lastSeen']);
    if (lastSeen != null && now.isBefore(lastSeen.subtract(clockSkew))) {
      return _result(false, "This computer's date and time have gone backwards. Correct the clock and start "
          'Phoebix again.', state);
    }
    final String text;
    try {
      text = _file(machineFileName).readAsStringSync();
    } on FileSystemException {
      final reason = '${state['reason'] ?? ''}';
      return _result(false,
          reason.isNotEmpty ? reason : 'This computer is not activated. Connect to the internet and activate it.', state);
    }
    final Rec payload;
    try {
      payload = await verifyMachineFile(text, key, fingerprint, publicKeyHex, now: now);
    } on LicenseError catch (error) {
      return _result(false, error.message, state);
    }
    if (lastSeen == null || now.isAfter(lastSeen)) _saveState({...state, 'lastSeen': now.toIso8601String()});
    final license = records(payload['included']).where((i) => i['type'] == 'licenses').firstOrNull ?? {};
    final attributes = recordOf(license['attributes']);
    return _result(true, 'Licensed', state, {
      'renewBy': _time(recordOf(payload['meta'])['expiry'])!.toIso8601String(),
      'licenseName': '${attributes['name'] ?? ''}', 'licenseExpiry': attributes['expiry'],
      'entitlements': entitlementsOf(payload),
    });
  }

  Rec _result(bool ok, String message, [Rec state = const {}, Rec extra = const {}]) {
    final key = '${state['key'] ?? ''}';
    return last = {
      'ok': ok, 'required': true, 'message': message,
      'keyHint': key.isEmpty ? '' : '…${key.length > 6 ? key.substring(key.length - 6) : key}',
      'machineId': state['machineId'] ?? '', 'lastOnline': state['lastOnline'] ?? '',
      'fingerprint': fingerprint.length > 12 ? fingerprint.substring(0, 12) : fingerprint, ...extra,
    };
  }

  /// Online check: renews the machine file, or removes it when the licence or this PC was revoked.
  /// {online, changed}. Never throws for network trouble.
  Future<Rec> refresh() async {
    final state = _state();
    final key = '${state['key'] ?? ''}';
    if (!configured || key.isEmpty) return {'online': false, 'changed': false};
    String reason;
    try {
      final meta = recordOf((await _validate(key))['meta']);
      if (meta['valid'] == true) {
        final machineId = '${state['machineId'] ?? ''}'.isEmpty ? fingerprint : '${state['machineId']}';
        _write(machineFileName, await _checkOut(key, machineId));
        _saveState({...state, 'lastOnline': clock().toIso8601String(), 'reason': ''});
        return {'online': true, 'changed': false};
      }
      final code = '${meta['code'] ?? ''}';
      reason = _activationCodes.contains(code)
          ? 'This computer was removed from the licence. Activate it again.'
          : _messages[code] ?? 'Licence not valid: ${meta['detail'] ?? code}';
    } on LicenseError catch (error) {
      reason = error.message;
    } on Offline {
      return {'online': false, 'changed': false};
    }
    _dropMachineFile();
    _saveState({...state, 'reason': reason});
    return {'online': true, 'changed': true};
  }

  /// Start-up and periodic check: online when possible, then what is on disk.
  Future<Rec> check({bool online = true}) async {
    if (online) await refresh();
    return status();
  }

  /// Activates this PC with a licence key (needs internet). Gives [status], or throws [LicenseError].
  Future<Rec> activate(String? licenseKey) async {
    final key = (licenseKey ?? '').trim();
    if (!configured) throw const LicenseError('This copy of Phoebix has no licence configuration. Contact your supplier.');
    if (key.isEmpty) throw const LicenseError('Enter your licence key.');
    final String machineId;
    final String certificate;
    try {
      final payload = await _validate(key);
      final meta = recordOf(payload['meta']);
      final code = '${meta['code'] ?? ''}';
      if (meta['valid'] == true) {
        machineId = fingerprint; // already activated on this PC: the fingerprint addresses it
      } else if (_activationCodes.contains(code)) {
        final licenseId = recordOf(payload['data'])['id'];
        if (licenseId is! String) throw LicenseError(_messages['NOT_FOUND']!);
        machineId = await _activateMachine(key, licenseId);
      } else {
        throw LicenseError(_messages[code] ?? 'Licence not valid: ${meta['detail'] ?? code}');
      }
      certificate = await _checkOut(key, machineId);
    } on Offline {
      throw const LicenseError('Cannot reach the licence server. Check the internet connection and try again.');
    }
    await verifyMachineFile(certificate, key, fingerprint, publicKeyHex, now: clock());
    _write(machineFileName, certificate);
    final now = clock().toIso8601String();
    _saveState({'key': key, 'machineId': machineId, 'lastOnline': now, 'lastSeen': now, 'reason': ''});
    return status();
  }

  /// Releases this PC's seat, to move the licence to another computer. Needs internet.
  Future<Rec> deactivate() async {
    final state = _state();
    final key = '${state['key'] ?? ''}';
    if (key.isEmpty) throw const LicenseError('This computer is not activated.');
    final machineId = '${state['machineId'] ?? ''}'.isEmpty ? fingerprint : '${state['machineId']}';
    final int code;
    final Rec payload;
    try {
      (code, payload) = await _call('DELETE', '/machines/${Uri.encodeComponent(machineId)}', key: key);
    } on Offline {
      throw const LicenseError('Deactivating needs an internet connection.');
    }
    if (code >= 400 && code != 404) throw LicenseError('Deactivation failed: ${_errorsText(payload)}');
    _dropMachineFile();
    _saveState({'reason': 'This computer was deactivated.'});
    return status();
  }
}
