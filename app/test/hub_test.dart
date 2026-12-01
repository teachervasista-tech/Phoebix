// The PC hub and a paired phone, over real HTTPS on the loopback address (ported from tests/test_hub.py).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/api/api.dart';
import 'package:phoebix/api/protocol.dart';
import 'package:phoebix/api/remote.dart';
import 'package:phoebix/hub/server.dart';
import 'package:phoebix/services/container.dart';

import 'support.dart';

class Shop {
  Shop(this.services, this.hub, this.folder);

  final Services services;
  final Hub hub;
  final Directory folder;

  /// A fresh pairing link, made by the signed-in administrator on the PC.
  String newPairingLink() => hub.pairingLink(services.devices.startPairing()['code']! as String);

  RemoteApi phone(HubLink link) =>
      RemoteApi(link, discoveryTargets: [InternetAddress.loopbackIPv4], findPort: hub.discovery ?? discoveryPort);

  Future<RemoteApi> pairedPhone([String name = 'Counter phone']) async => phone(await RemoteApi.pair(newPairingLink(), name));
}

Future<Shop> startShop({DateTime Function()? clock}) async {
  final services = await demoShop();
  await services.admin();
  final folder = await Directory.systemTemp.createTemp('phoebix-hub');
  final hub = await Hub(services, folder.path, port: 0, host: '127.0.0.1', discovery: 0, clock: clock).start();
  addTearDown(() async {
    await hub.stop();
    await folder.delete(recursive: true);
  });
  return Shop(services, hub, folder);
}

Future<ApiError> failure(Future<Object?> call) =>
    call.then<ApiError>((_) => throw StateError('expected a failure'), onError: (Object e) => e as ApiError);

Future<void> signInCashier(RemoteApi phone) => phone.call('auth.login', {'username': 'cashier', 'password': 'cashier123'});

void main() {
  test('ping needs no pairing; the certificate is pinned', () async {
    final shop = await startShop();
    final link = HubLink(host: '127.0.0.1', port: shop.hub.port, fingerprint: shop.hub.fingerprint);
    expect((await shop.phone(link).ping())['app'], 'phoebix');

    final impostor = HubLink(host: '127.0.0.1', port: shop.hub.port, fingerprint: 'ab' * 32);
    final error = await failure(RemoteApi(impostor, discover: false).ping());
    expect(error.message, contains('not the Phoebix PC'));
  });

  test('the certificate is made once and kept', () async {
    final shop = await startShop();
    final again = await Hub(shop.services, shop.folder.path, port: 0, host: '127.0.0.1', discovery: null).start();
    addTearDown(again.stop);
    expect(again.fingerprint, shop.hub.fingerprint);
    expect(shop.hub.fingerprint, matches(RegExp(r'^[0-9a-f]{64}$')));
  });

  test('a pairing code pairs one device only; a wrong code or token is refused', () async {
    final shop = await startShop();
    final text = shop.newPairingLink();
    final link = await RemoteApi.pair(text, 'Counter phone');
    expect(link.token, isNotEmpty);
    expect(link.name, 'Counter phone');
    expect((await failure(RemoteApi.pair(text, 'Second phone'))).message, contains('not valid'));
    expect((await failure(RemoteApi.pair('phoebix://pair?h=x', 'Phone'))).message, 'This is not a Phoebix pairing code.');

    final stranger = shop.phone(link.copyWith(token: 'not-a-token'));
    expect((await failure(stranger.call('auth.login', {'username': 'cashier', 'password': 'cashier123'}))).kind,
        'notPaired');
  });

  test('a removed device stops working at once', () async {
    final shop = await startShop();
    final phone = await shop.pairedPhone();
    await signInCashier(phone);
    final device = shop.services.devices.list().single;
    await dispatch(shop.services, 'devices.revoke', {'deviceId': device['id']});
    expect((await failure(phone.call('inventory.products'))).kind, 'notPaired');
  });

  test('every call needs sign-in except signing in; each device has its own session', () async {
    final shop = await startShop();
    final counter = await shop.pairedPhone('Counter phone');
    final tablet = await shop.pairedPhone('Store tablet');
    expect((await failure(counter.call('inventory.products'))).needsSignIn, isTrue);

    await signInCashier(counter);
    expect((await counter.call('inventory.products'))! as List, isNotEmpty);
    expect((await failure(tablet.call('inventory.products'))).needsSignIn, isTrue);
    // The PC's own window is still signed in as the administrator.
    expect(shop.services.session.user?['username'], 'admin');
  });

  test('a device idle for too long is signed out', () async {
    var now = DateTime(2026, 12, 1, 9);
    final shop = await startShop(clock: () => now);
    final phone = await shop.pairedPhone();
    await signInCashier(phone);
    now = now.add(const Duration(hours: 9));
    expect((await failure(phone.call('inventory.products'))).needsSignIn, isTrue);
  });

  test('a sale made on a phone is on the PC at once, prescription included', () async {
    final shop = await startShop();
    final phone = await shop.pairedPhone();
    await signInCashier(phone);
    final products = (await phone.call('inventory.products'))! as List;
    final syrup = (products.cast<Map<String, Object?>>()).firstWhere((p) => p['name'] == 'Cough Relief Syrup');
    final batch = (syrup['batches']! as List).cast<Map<String, Object?>>().first;
    final photo = Uint8List.fromList(List.generate(2048, (i) => i % 256));
    final sale = (await phone.call('billing.checkout', {
      'payment': 'Cash',
      'request': {
        'lines': [
          {'productId': syrup['id'], 'batchId': batch['id'], 'qty': 1, 'unit': 'pack', 'disc': '0'},
        ],
        'manual': ['percent', '0'],
        'prescription': {'name': 'rx.png', 'data': photo},
      },
    }))! as Map;
    expect(sale['id'], 'INV-1049');
    expect(shop.services.billing.sale('INV-1049')['soldBy'], containsPair('username', 'cashier'));
    final attachment = shop.services.billing.invoice('INV-1049')['attachments']! as List;
    final (name, data) = shop.services.billing.attachment((attachment.single as Map)['id']! as int);
    expect(name, 'rx.png');
    expect(data, photo);

    // And back: the phone can fetch the prescription as bytes.
    final back = (await phone.call('billing.attachment', {'attachmentId': (attachment.single as Map)['id']}))! as Map;
    expect(back['data'], photo);
  });

  test('a file path is refused; PC-only methods are not served', () async {
    final shop = await startShop();
    final phone = await shop.pairedPhone();
    await signInCashier(phone);
    final path = await failure(phone.call('billing.quote', {'request': {}, 'prescription': r'C:\rx.png'}));
    expect(path.message, contains('not a file path'));
    for (final method in ['devices.list', 'devices.startPairing', 'hub.status', 'nothing.here']) {
      expect((await failure(phone.call(method))).message, 'This action is not available on phones and tablets.',
          reason: method);
    }
  });

  test('CSV text and bill files travel by content', () async {
    final shop = await startShop();
    final phone = await shop.pairedPhone();
    await phone.call('auth.login', {'username': 'admin', 'password': 'admin123'});
    expect(await phone.call('reports.csvText', {'kind': 'customers'}), startsWith('Name,Phone'));
    final table = (await phone.call('purchases.readBillData',
        {'filename': 'bill.csv', 'data': Uint8List.fromList(utf8.encode('Item,Batch,Qty,Rate\nX,B1,2,10\n'))}))! as Map;
    expect(table['headers'], ['Item', 'Batch', 'Qty', 'Rate']);
  });

  test('a PC that moved address is found again by its fingerprint', () async {
    final shop = await startShop();
    final link = await RemoteApi.pair(shop.newPairingLink(), 'Counter phone');
    HubLink? saved;
    // The phone remembers a port where nothing listens now.
    final phone = RemoteApi(link.copyWith(port: 1), onLinkChanged: (l) => saved = l,
        discoveryTargets: [InternetAddress.loopbackIPv4], findPort: shop.hub.discovery!);
    expect((await phone.ping())['app'], 'phoebix');
    expect(saved?.port, shop.hub.port);
    expect(await findHub('cd' * 32, targets: [InternetAddress.loopbackIPv4], port: shop.hub.discovery!,
        wait: const Duration(milliseconds: 300)), isNull);
  });

  test('an unreachable PC is a plain message', () async {
    final error = await failure(RemoteApi(const HubLink(host: '127.0.0.1', port: 1, fingerprint: ''), discover: false).ping());
    expect(error.kind, 'unavailable');
    expect(error.message, contains("Can't reach the Phoebix PC"));
  });

  test('the hub controller follows the saved setting', () async {
    final services = await demoShop();
    await services.admin();
    final folder = await Directory.systemTemp.createTemp('phoebix-hubctl');
    final control = HubController(services, folder.path, host: '127.0.0.1', discovery: null);
    addTearDown(() async {
      await control.stop();
      await folder.delete(recursive: true);
    });
    expect((await control.apply())['running'], isFalse);
    services.devices.saveHubSettings({'enabled': true, 'port': 18765});
    final status = await control.apply();
    expect(status['running'], isTrue);
    expect(control.pairingLink('abc'), startsWith('phoebix://pair?h=127.0.0.1&p=18765&fp='));
    services.devices.saveHubSettings({'enabled': false, 'port': 18765});
    expect((await control.apply())['running'], isFalse);
  });

  test('the wire codec keeps bytes and nests', () {
    final value = {'a': Uint8List.fromList([0, 1, 255]), 'b': [1, 'two', {'c': Uint8List(0)}], 'd': null};
    final back = decodeBody(encodeBody(value))! as Map;
    expect(back['a'], [0, 1, 255]);
    expect(back['a'], isA<Uint8List>());
    expect(((back['b']! as List)[2] as Map)['c'], isA<Uint8List>());
    expect(back['d'], isNull);
  });
}
