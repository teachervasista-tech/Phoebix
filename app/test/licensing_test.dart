// Keygen licensing against a fake Keygen that signs real machine files with a test Ed25519 key (ported from
// tests/test_licensing.py).
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/api/api.dart';
import 'package:phoebix/services/container.dart';
import 'package:phoebix/services/licensing.dart';

import 'keygen_fake.dart';
import 'support.dart';

void main() {
  late Directory root;
  late DateTime now;
  late FakeKeygen keygen;

  setUp(() async {
    root = Directory.systemTemp.createTempSync('phoebix-licence');
    now = DateTime.utc(2026, 11, 28, 9);
    keygen = FakeKeygen(() => now);
    await keygen.init();
    keygen.addLicense('KEY-AAAA-1111');
  });
  tearDown(() => root.deleteSync(recursive: true));

  LicenseService service({String fingerprint = '', String folder = 'pc1', String? accountId, String? publicKey}) =>
      LicenseService('${root.path}${Platform.pathSeparator}$folder',
          fingerprint: fingerprint.isEmpty ? 'a' * 64 : fingerprint, transport: keygen.transport,
          accountId: accountId ?? account, publicKeyHex: publicKey ?? keygen.publicHex, clock: () => now,
          ttl: const Duration(days: 7));

  File machineFile([String folder = 'pc1']) =>
      File('${root.path}${Platform.pathSeparator}$folder${Platform.pathSeparator}machine.lic');

  test('activate, then keep working offline', () async {
    final pc = service();
    expect((await pc.check())['ok'], isFalse);
    final status = await pc.activate('  KEY-AAAA-1111 ');
    expect(status['ok'], isTrue, reason: '${status['message']}');
    expect(status['licenseName'], 'Test Pharmacy');
    expect(status['keyHint'], '…A-1111');
    expect(machineFile().existsSync(), isTrue);
    keygen.offline = true;
    now = now.add(const Duration(days: 3));
    expect((await pc.check())['ok'], isTrue, reason: "works offline within the machine file's validity");
  });

  test('a licence folder copied to another PC does not work', () async {
    await service().activate('KEY-AAAA-1111');
    final other = service(fingerprint: 'b' * 64);
    keygen.offline = true;
    final status = await other.check();
    expect(status['ok'], isFalse);
    expect(status['message'], contains('another computer'));
  });

  test('tampered, forged and damaged files are refused', () async {
    final pc = service();
    await pc.activate('KEY-AAAA-1111');
    final original = machineFile().readAsStringSync();
    final envelope = jsonDecode(utf8.decode(base64.decode(
        original.split('\n').where((l) => l.isNotEmpty && !l.startsWith('-----')).join()))) as Map;
    envelope['enc'] = 'A${(envelope['enc'] as String).substring(1)}';
    machineFile().writeAsStringSync('-----BEGIN MACHINE FILE-----\n${base64.encode(utf8.encode(jsonEncode(envelope)))}\n'
        '-----END MACHINE FILE-----\n');
    keygen.offline = true;
    expect((await pc.check())['message'], contains('not genuine'));
    final forged = await keygen.certificate('KEY-AAAA-1111', keygen.machines.keys.first, 100000000,
        signWith: await Ed25519().newKeyPair());
    machineFile().writeAsStringSync(forged);
    expect((await pc.check())['message'], contains('not genuine'));
    machineFile().writeAsStringSync('rubbish');
    expect((await pc.check())['message'], contains('damaged'));
  });

  test('an expired file needs renewing online', () async {
    final pc = service();
    await pc.activate('KEY-AAAA-1111');
    keygen.offline = true;
    now = now.add(const Duration(days: 8));
    final status = await pc.check();
    expect(status['ok'], isFalse);
    expect(status['message'], contains('renewed online'));
    keygen.offline = false;
    expect((await pc.check())['ok'], isTrue, reason: 'an online check renews the machine file');
  });

  test('a suspended licence stops at the next online check, and stays stopped offline', () async {
    final pc = service();
    await pc.activate('KEY-AAAA-1111');
    keygen.licenses['KEY-AAAA-1111']!['status'] = 'SUSPENDED';
    final status = await pc.check();
    expect(status['ok'], isFalse);
    expect(status['message'], contains('suspended'));
    expect(machineFile().existsSync(), isFalse);
    keygen.offline = true;
    expect((await pc.check())['ok'], isFalse);
  });

  test('a PC removed in the Keygen dashboard', () async {
    final pc = service();
    await pc.activate('KEY-AAAA-1111');
    keygen.machines.clear();
    final status = await pc.check();
    expect(status['ok'], isFalse);
    expect(status['message'], contains('removed'));
  });

  test('the seat limit, and deactivating to move the licence', () async {
    final first = service();
    final second = service(fingerprint: 'c' * 64, folder: 'pc2');
    await first.activate('KEY-AAAA-1111');
    await expectLater(second.activate('KEY-AAAA-1111'),
        throwsA(isA<LicenseError>().having((e) => e.message, 'message', contains('maximum number of computers'))));
    await first.deactivate();
    expect((await first.check())['ok'], isFalse);
    expect((await second.activate('KEY-AAAA-1111'))['ok'], isTrue);
  });

  test('activating the same PC again uses its existing seat', () async {
    final pc = service();
    await pc.activate('KEY-AAAA-1111');
    machineFile().deleteSync();
    expect((await pc.activate('KEY-AAAA-1111'))['ok'], isTrue);
    expect(keygen.machines, hasLength(1));
  });

  test('the clock turned back', () async {
    final pc = service();
    await pc.activate('KEY-AAAA-1111');
    now = now.add(const Duration(days: 2));
    keygen.offline = true;
    expect((await pc.check())['ok'], isTrue);
    now = now.subtract(const Duration(days: 3));
    final status = await pc.check();
    expect(status['ok'], isFalse);
    expect(status['message'], contains('date and time'));
  });

  test('a wrong key, no internet, and a build without licence settings', () async {
    final pc = service();
    await expectLater(pc.activate('WRONG'),
        throwsA(isA<LicenseError>().having((e) => e.message, 'message', contains('does not exist'))));
    keygen.offline = true;
    await expectLater(pc.activate('KEY-AAAA-1111'),
        throwsA(isA<LicenseError>().having((e) => e.message, 'message', contains('internet'))));
    final unconfigured = service(accountId: '', publicKey: '');
    expect((await unconfigured.check())['message'], contains('no licence configuration'));
    await expectLater(unconfigured.activate('KEY-AAAA-1111'), throwsA(isA<LicenseError>()));
  });

  test('a licence that expired inside the machine file', () async {
    keygen.licenses['KEY-AAAA-1111']!['expiry'] = '2026-12-01T00:00:00Z';
    final pc = service();
    await pc.activate('KEY-AAAA-1111');
    keygen.offline = true;
    now = DateTime.utc(2026, 12, 2);
    expect((await pc.check())['message'], contains('expired'));
  });

  test("this PC's real fingerprint is stable", () async {
    final folder = '${root.path}${Platform.pathSeparator}real';
    final first = fingerprintOf(await rawDeviceId(folder));
    expect(first, hasLength(64));
    expect(fingerprintOf(await rawDeviceId(folder)), first);
  });

  test('without a licence every call but the licence ones is refused, phones included', () async {
    final db = (await demoShop()).db;
    final pc = service();
    final services = Services(db, gateway: FakeGateway(), license: pc, hasher: fastHash);
    await pc.status();
    final api = LocalApi(services);
    await expectLater(api.call('auth.login', {'username': 'admin', 'password': 'admin123'}),
        throwsA(isA<ApiError>().having((e) => e.needsLicence, 'needsLicence', isTrue)));
    await expectLater(dispatch(services, 'inventory.products', {}, remote: true),
        throwsA(isA<ApiError>().having((e) => e.kind, 'kind', 'licence')));
    expect((await api.record('license.status'))['ok'], isFalse);
    expect((await api.record('license.activate', {'key': 'KEY-AAAA-1111'}))['ok'], isTrue);
    await api.call('auth.login', {'username': 'admin', 'password': 'admin123'});
    expect(await api.records('inventory.products'), isNotEmpty);
  });
}
