// The API layer: one table of named calls, the same errors in-process and from the worker isolate.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/api/api.dart';
import 'package:phoebix/api/methods.dart';

import 'support.dart';

Future<ApiError?> failure(Future<Object?> call) => call.then<ApiError?>((_) => null, onError: (Object e) => e as ApiError);

void main() {
  test('calls need a signed-in user, except signing in', () async {
    final api = LocalApi(await demoShop());
    expect((await failure(api.call('inventory.products')))!.needsSignIn, isTrue);
    final user = await api.record('auth.login', {'username': 'cashier', 'password': 'cashier123'});
    expect(user['username'], 'cashier');
    expect(user.containsKey('passwordHash'), isFalse);
    expect(await api.records('inventory.products'), isNotEmpty);
  });

  test('a refusal is not a sign-out', () async {
    final api = LocalApi(await demoShop());
    await api.call('auth.login', {'username': 'cashier', 'password': 'cashier123'});
    final error = await failure(api.call('users.list'));
    expect(error!.isAuth, isTrue);
    expect(error.needsSignIn, isFalse);
  });

  test('service errors carry their message; unknown methods are refused', () async {
    final api = LocalApi(await demoShop());
    expect((await failure(api.call('auth.login', {'username': 'admin', 'password': 'wrong'})))!.message,
        'Incorrect username or password.');
    expect((await failure(api.call('nothing.here')))!.kind, 'internal');
  });

  test('a cash sale through the API', () async {
    final api = LocalApi(await demoShop());
    await api.call('auth.login', {'username': 'admin', 'password': 'admin123'});
    final syrup = (await api.records('inventory.products')).firstWhere((p) => p['name'] == 'Cough Relief Syrup');
    final batch = (syrup['batches']! as List).cast<Map<String, Object?>>().first;
    final request = {
      'lines': [
        {'productId': syrup['id'], 'batchId': batch['id'], 'qty': 2, 'unit': 'pack', 'disc': '0'},
      ],
      'manual': ['percent', '0'],
    };
    final quote = await api.record('billing.quote', {'request': request});
    expect(quote['subtotal'], 18400);
    final sale = await api.record('billing.checkout', {'request': request, 'payment': 'Cash'});
    expect(sale['id'], 'INV-1049');
    final returnable = await api.record('billing.returnable', {'saleId': 'INV-1049'});
    expect((returnable['lines']! as List).length, 1);
  });

  test('the hub allowlist leaves out the device list, pairing, backups, the licence, registration, the head office '
      'and the PhonePe keys', () {
    expect(methods.entries.where((e) => !e.value.remote).map((e) => e.key),
        everyElement(anyOf(startsWith('devices.'), startsWith('backup.'), startsWith('license.'),
            startsWith('registration.'), startsWith('hq.'), 'payments.settings', 'payments.saveSettings')));
    expect(methods['hq.enrol']!.remote, isFalse);
    expect(methods['backup.restore']!.remote, isFalse);
    expect(methods['billing.checkout']!.remote, isTrue);
    expect(methods.entries.where((e) => e.value.signedOut).map((e) => e.key).toSet(),
        {'auth.login', 'auth.currentUser', 'license.status', 'license.check', 'license.activate', 'backup.auto',
          'registration.status', 'registration.submit', 'registration.send'});
  });

  test('the worker isolate opens a database file and serves calls', () async {
    final dir = await Directory.systemTemp.createTemp('phoebix-api');
    final api = await IsolateApi.spawn('${dir.path}${Platform.pathSeparator}shop.sqlite3', sample: sampleData());
    try {
      expect((await failure(api.call('inventory.products')))!.needsSignIn, isTrue);
      await api.call('auth.login', {'username': 'cashier', 'password': 'cashier123'});
      expect((await api.records('inventory.products')).length, greaterThan(5));
      expect((await failure(api.call('users.list')))!.kind, 'auth');
    } finally {
      await api.close();
      await dir.delete(recursive: true);
    }
  }, timeout: const Timeout(Duration(minutes: 2)));
}
