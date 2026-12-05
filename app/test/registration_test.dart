// Registering a new shop on a PC that was never activated: saved as the store profile and bank account, and
// sent (to a fake Apps Script web app) to be emailed and logged, to ask for a licence key.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/api/api.dart';
import 'package:phoebix/data/database.dart';
import 'package:phoebix/services/bootstrap.dart';
import 'package:phoebix/services/container.dart';
import 'package:phoebix/services/licensing.dart';
import 'package:phoebix/services/registration.dart';

import 'keygen_fake.dart';
import 'support.dart';

/// Records what would have been posted to the Apps Script web app; [offline], [code] and [reply] make it fail.
class FakeRelay {
  final posts = <(String, Map<String, Object?>)>[];
  var offline = false;
  var code = 200;
  Map<String, Object?> reply = {'ok': true};

  Future<(int, Map<String, Object?>)> call(String url, Map<String, Object?> body) async {
    if (offline) throw const Offline('no network');
    posts.add((url, body));
    return (code, reply);
  }
}

const business = {
  'businessName': 'Sri Lakshmi Medicals', 'ownerName': 'Ravi Kumar', 'businessType': 'Proprietorship',
  'phone': '98450 12345', 'email': 'ravi@example.in', 'pan': 'abcde1234f',
};
const store = {
  'name': 'Lakshmi Pharmacy', 'address': '12 MG Road', 'city': 'Bengaluru', 'state': 'Karnataka',
  'pincode': '560001', 'phone': '080 2345 6789', 'gstin': '', 'drugLicense': 'KA-B1-123456',
};
const bank = {
  'accountHolder': 'Sri Lakshmi Medicals', 'bankName': 'HDFC Bank', 'branch': 'MG Road',
  'accountNumber': '50100123456789', 'ifsc': 'HDFC0001234', 'accountType': 'Current', 'upiId': '',
};

void main() {
  late Directory root;
  late FakeKeygen keygen;
  late FakeRelay relay;
  late LicenseService licence;

  setUp(() async {
    root = Directory.systemTemp.createTempSync('phoebix-registration');
    final now = DateTime.utc(2026, 12, 5, 9);
    keygen = FakeKeygen(() => now);
    await keygen.init();
    keygen.addLicense('KEY-AAAA-1111');
    relay = FakeRelay();
    licence = LicenseService(root.path, fingerprint: 'f' * 64, transport: keygen.transport, accountId: account,
        publicKeyHex: keygen.publicHex, clock: () => now);
    await licence.status();
  });
  tearDown(() => root.deleteSync(recursive: true));

  /// A new, empty shop on an unlicensed PC.
  Future<Services> newPc({String relayUrl = 'https://script.google.com/macros/s/test/exec'}) async {
    final db = Database.memory();
    await bootstrap(db, hasher: fastHash);
    return Services(db, license: licence, hasher: fastHash, relay: relay.call, relayUrl: relayUrl);
  }

  test('a new PC registers, the email goes out, and registration is not offered again', () async {
    final services = await newPc();
    expect(services.registration.status()['show'], isTrue);

    final status = await services.registration.submit({'business': business, 'store': store, 'bank': bank},
        version: '2.0.0');
    expect(status, containsPair('sent', true));
    expect(status['show'], isFalse);
    expect(relay.posts, hasLength(1));
    final (url, posted) = relay.posts.single;
    expect(url, 'https://script.google.com/macros/s/test/exec');
    expect(posted['subject'], 'Activation request - Lakshmi Pharmacy - Ravi Kumar');
    expect(posted['replyTo'], 'ravi@example.in');
    final fields = posted['fields']! as Map<String, Object?>;
    expect(fields, allOf(containsPair('storeName', 'Lakshmi Pharmacy'), containsPair('pan', 'ABCDE1234F'),
        containsPair('drugLicense', 'KA-B1-123456'), containsPair('computerId', 'ffffffffffff'),
        containsPair('version', '2.0.0')), reason: 'one Sheet column each');
    expect(fields.keys.where((k) => k.toLowerCase().contains('bank') || k.contains('account')), isEmpty);
    final body = posted['body']! as String;
    for (final text in ['Phoebix 2.0.0', 'Sri Lakshmi Medicals', 'ABCDE1234F', 'KA-B1-123456',
        'Bengaluru, Karnataka 560001', 'Computer ID: ffffffffffff']) {
      expect(body, contains(text));
    }
    for (final text in ['Bank', '50100123456789', 'HDFC', 'Current']) {
      expect(body, isNot(contains(text)), reason: 'bank details are never emailed ($text)');
    }
    expect(services.settings.bank()['accountNumber'], '50100123456789', reason: 'they are kept on the PC');

    final saved = services.settings.store();
    expect(saved['name'], 'Lakshmi Pharmacy');
    expect(saved['drugLicense'], 'KA-B1-123456');
    expect(saved['invoicePrefix'], isNotEmpty, reason: 'settings not on the form keep their defaults');
    expect(services.settings.bank()['ifsc'], 'HDFC0001234');

    await expectLater(services.registration.submit({'business': business, 'store': store, 'bank': bank}),
        throwsA(isA<Exception>()), reason: 'the store profile cannot be rewritten without signing in');
  });

  test('details that are not valid are refused and nothing is saved or sent', () async {
    final services = await newPc();
    for (final (data, message) in [
      ({'business': {...business, 'email': ''}, 'store': store}, 'Mobile and email are required'),
      ({'business': {...business, 'pan': 'ABC'}, 'store': store}, 'PAN'),
      ({'business': business, 'store': {...store, 'drugLicense': ''}}, 'drug licence'),
      ({'business': business, 'store': {...store, 'city': ''}}, 'address, city'),
      ({'business': business, 'store': store, 'bank': {'accountNumber': '123456789'}}, 'together'),
    ]) {
      await expectLater(services.registration.submit(data),
          throwsA(predicate((e) => '$e'.contains(message))), reason: message);
    }
    expect(relay.posts, isEmpty);
    expect(services.registration.status()['registered'], isFalse);
    expect(services.settings.store()['name'], 'Phoebix Pharmacy');
  });

  test('bank details are optional', () async {
    final services = await newPc();
    final status = await services.registration.submit({'business': business, 'store': store});
    expect(status['sent'], isTrue);
    expect(relay.posts.single.$2['body'], isNot(contains('Bank')));
  });

  test('offline: the registration is kept and sent later', () async {
    final services = await newPc();
    relay.offline = true;
    final first = await services.registration.submit({'business': business, 'store': store});
    expect(first['sent'], isFalse);
    expect(first['show'], isFalse, reason: 'the shop goes on to activation');
    expect(first['message'], contains('no internet'));
    expect(first['subject'], 'Activation request - Lakshmi Pharmacy - Ravi Kumar');
    expect(first['body'], contains('KA-B1-123456'), reason: 'for the shop to copy and send themselves');

    relay.offline = false;
    final second = await services.registration.send();
    expect(second['sent'], isTrue);
    expect(second.containsKey('body'), isFalse);
    expect(relay.posts, hasLength(1));
    await services.registration.send();
    expect(relay.posts, hasLength(1), reason: 'sent once only');
  });

  test('a refused request or a build without a form says to email the details', () async {
    final services = await newPc();
    relay.reply = {'ok': false, 'error': 'Service invoked too many times for one day: email.'};
    final refused = await services.registration.submit({'business': business, 'store': store});
    expect(refused['sent'], isFalse);
    expect(refused['message'], allOf(contains('too many times'), contains('activation@vasista-tech.com')));
    relay
      ..reply = {}
      ..code = 500;
    expect((await services.registration.send())['message'], contains('HTTP 500'));
    relay
      ..reply = {'ok': true}
      ..code = 200;
    expect((await services.registration.send())['sent'], isTrue);

    final unset = await newPc(relayUrl: '');
    final status = await unset.registration.submit({'business': business, 'store': store});
    expect(status['sent'], isFalse);
    expect(status['message'], contains('activation@vasista-tech.com'));
  });

  test('not offered on a PC that was activated, nor where no licence is needed', () async {
    final activated = await newPc();
    await licence.activate('KEY-AAAA-1111');
    expect(activated.registration.status()['show'], isFalse);

    final lapsed = await newPc();
    keygen.offline = true;
    await licence.deactivate().catchError((_) => <String, Object?>{});
    expect(lapsed.registration.status()['show'], isFalse, reason: 'the PC had a key: an existing shop');

    expect((await emptyShop()).registration.status()['show'], isFalse);
  });

  test('an unlicensed PC accepts the registration calls, signed out, but nothing else', () async {
    final services = await newPc();
    final api = LocalApi(services);
    expect((await api.record('registration.status'))['show'], isTrue);
    await expectLater(api.call('settings.saveStore', {'data': store}),
        throwsA(isA<ApiError>().having((e) => e.needsLicence, 'needsLicence', isTrue)));
    final status = await api.record('registration.submit', {'data': {'business': business, 'store': store}});
    expect(status['sent'], isTrue);
    expect(relay.posts.single.$2['body'], contains('Phoebix 2.0.0'), reason: 'the API adds the app version');
    await expectLater(dispatch(services, 'registration.status', {}, remote: true),
        throwsA(isA<ApiError>()), reason: 'phones cannot register the PC');
  });

  test('the real transport posts, then follows the web app redirect with GET to read the reply', () async {
    // Like Apps Script: POST /exec runs the script and redirects; the reply waits at /echo, which takes GET only.
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    Object? received;
    server.listen((request) async {
      final path = request.uri.path;
      if (request.method == 'POST' && path == '/exec') {
        received = jsonDecode(await utf8.decoder.bind(request).join());
        request.response
          ..statusCode = HttpStatus.found
          ..headers.set(HttpHeaders.locationHeader, '/echo?id=1');
      } else if (request.method == 'GET' && path == '/echo') {
        request.response.write(jsonEncode({'ok': true}));
      } else {
        request.response.statusCode = HttpStatus.methodNotAllowed;
      }
      await request.response.close();
    });
    try {
      final url = 'http://${server.address.host}:${server.port}/exec';
      final (code, reply) = await httpRelay(url, {'subject': 'Activation request - A - B'});
      expect(code, 200);
      expect(reply, {'ok': true});
      expect(received, {'subject': 'Activation request - A - B'});
    } finally {
      await server.close(force: true);
    }
    await expectLater(httpRelay('http://127.0.0.1:1/exec', {}), throwsA(isA<Offline>()));
  });
}
