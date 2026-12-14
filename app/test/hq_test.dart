// Head office: a branch enrols with the real head-office server (in memory, through its HTTP handler) and pushes
// what changes; a single shop records nothing.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/data/database.dart';
import 'package:phoebix/services/bootstrap.dart';
import 'package:phoebix/services/container.dart';
import 'package:phoebix/services/core.dart';
import 'package:phoebix/services/hq.dart';
import 'package:phoebix/services/licensing.dart';
import 'package:phoebix/data/schema.dart' show schemaVersion;
import 'package:sqlite3/sqlite3.dart' as sql;
import 'package:phoebix_core/text.dart' show today;
import 'package:phoebix_hq_server/books.dart';
import 'package:phoebix_sync_protocol/sync_protocol.dart';

import 'hq_support.dart';
import 'keygen_fake.dart';
import 'support.dart';

Future<Services> branch(Hq hq, {LicenseService? license}) async {
  final db = Database.memory();
  await bootstrap(db, sample: sampleData(), hasher: fastHash);
  final svc = Services(db, hasher: fastHash, hqTransport: hq.transport, appVersion: '2.1.0', license: license);
  await svc.admin();
  return svc;
}

int pending(Services svc) => svc.db.read((r) => r.sync.pendingCount());

void main() {
  test('a single shop records nothing to send', () async {
    final hq = Hq();
    final svc = await branch(hq);
    final product = svc.inventory.products().first;
    svc.db.write((r) => r.products.setPrices(product['id']! as String, 999, 1200));
    expect(pending(svc), 0);
    expect(svc.db.read((r) => r.sync.enabled), isFalse);
    final status = svc.hq.status();
    expect((status['available'], status['enrolled']), (true, false));
  });

  test('enrolling sends everything the branch holds, but never password hashes', () async {
    final hq = Hq();
    final svc = await branch(hq);
    final status = await svc.hq.enrol(server, formatEnrolCode(hq.code(branch: 'Ameerpet')));
    expect(status['enrolled'], isTrue);
    expect((status['orgName'], status['branchName'], status['pending'], status['lastError']),
        ('Sri Sai Pharmacy', 'Ameerpet', 0, ''));

    final held = hq.records();
    expect(held['product']!.length, svc.inventory.products().length);
    expect(held['sale']!.length, svc.db.read((r) => r.sales.all()).length);
    expect(held['store']!['store']!['name'], isNotEmpty);
    expect(held['user']!.values.map((u) => u['username']), containsAll(['admin', 'cashier']));
    expect(jsonEncode(held['user']), isNot(contains('password_hash')));
    expect(jsonEncode(held).contains(r'$pbkdf2'), isFalse);
  });

  test('later changes are sent once each, as the record is now', () async {
    final hq = Hq();
    final svc = await branch(hq);
    await svc.hq.enrol(server, hq.code());
    final product = svc.inventory.products().first;
    final id = product['id']! as String;
    svc.db.write((r) => r.products.setPrices(id, 1000, 1500));
    svc.db.write((r) => r.products.setPrices(id, 1100, 1500));
    final batch = batchesOf(product).firstWhere((b) => (b['stock']! as int) > 5);
    final sale = svc.billing.checkout({'lines': [{'productId': id, 'batchId': batch['id'], 'qty': 2}]}, 'Cash');
    expect(pending(svc), greaterThan(3), reason: 'two price changes, the bill, the batch it sold from…');

    await svc.hq.pushPending();
    expect(pending(svc), 0);
    final held = hq.records();
    expect(held['product']![id]!['price'], 1100);
    expect(held['sale']![sale['id']]!['total'], isNotNull);
    final stockNow = batchesOf(svc.inventory.products().firstWhere((p) => p['id'] == id))
        .firstWhere((b) => b['id'] == batch['id'])['stock'];
    expect(stockNow, lessThan(batch['stock']! as int));
    expect(held['batch']![batch['id']]!['stock'], stockNow);
  });

  test('a deleted record is deleted at the head office', () async {
    final hq = Hq();
    final svc = await branch(hq);
    svc.db.write((r) => r.offers.add('o-test', 'Winter', 500, 'percent', '2027-01-31'));
    await svc.hq.enrol(server, hq.code());
    expect(hq.records()['offer']!.containsKey('o-test'), isTrue);
    svc.db.write((r) => r.offers.delete('o-test'));
    await svc.hq.pushPending();
    expect(hq.records()['offer']?.containsKey('o-test') ?? false, isFalse);
  });

  test('offline, changes wait on the PC and the reason shows; they go when it is back', () async {
    final hq = Hq();
    final svc = await branch(hq);
    await svc.hq.enrol(server, hq.code());
    hq.offline = true;
    final id = svc.inventory.products().first['id']! as String;
    svc.db.write((r) => r.products.setPrices(id, 4242, 5000));
    await svc.hq.pushPending();
    expect(pending(svc), 1);
    expect(svc.hq.status()['lastError'], contains('Cannot reach the head office'));

    hq.offline = false;
    await svc.hq.syncNow();
    expect(pending(svc), 0);
    expect(svc.hq.status()['lastError'], '');
    expect(hq.records()['product']![id]!['price'], 4242);
  });

  test('a refused code leaves the branch as it was', () async {
    final hq = Hq();
    final svc = await branch(hq);
    final code = hq.code();
    await svc.hq.enrol(server, code);
    final other = await branch(hq);
    await expectLater(other.hq.enrol(server, code),
        throwsA(isA<ServiceError>().having((e) => e.message, 'message', contains('already been used'))));
    expect(other.hq.status()['enrolled'], isFalse);
    expect(other.db.read((r) => r.sync.enabled), isFalse);
    await expectLater(svc.hq.enrol(server, hq.code()), throwsA(isA<ServiceError>()), reason: 'already connected');
    await expectLater(other.hq.enrol(server, 'abc'), throwsA(isA<ServiceError>()));
  });

  test('disconnecting stops recording, and the head office refuses the old token', () async {
    final hq = Hq();
    final svc = await branch(hq);
    await svc.hq.enrol(server, hq.code());
    final status = await svc.hq.disconnect();
    expect(status['enrolled'], isFalse);
    expect(hq.store.branches(hq.org).single['revoked_at'], isNotNull);
    final id = svc.inventory.products().first['id']! as String;
    svc.db.write((r) => r.products.setPrices(id, 1, 2));
    expect(pending(svc), 0);
  });

  test('after a restore everything is sent again, so the head office drops what the data no longer has', () async {
    final hq = Hq();
    final svc = await branch(hq);
    svc.db.write((r) => r.offers.add('o-gone', 'Old offer', 500, 'percent', '2027-01-31'));
    await svc.hq.enrol(server, hq.code());
    // As if the backup predates the offer: it is not in the restored data.
    svc.db.write((r) {
      r.sync.setEnabled(false);
      r.offers.delete('o-gone');
      r.sync.setEnabled(true);
    });
    svc.hq.afterRestore();
    await svc.hq.pushPending();
    expect(pending(svc), 0);
    expect(hq.records()['offer']?.containsKey('o-gone') ?? false, isFalse);
    expect(hq.records()['product']!.length, svc.inventory.products().length);
  });

  test('a licence without branches cannot connect; one with MULTI_BRANCH can', () async {
    final root = Directory.systemTemp.createTempSync('phoebix-hq-licence');
    addTearDown(() => root.deleteSync(recursive: true));
    final now = DateTime.utc(2026, 12, 8, 9);
    final keygen = FakeKeygen(() => now);
    await keygen.init();
    keygen
      ..addLicense('KEY-SHOP-0001')
      ..addLicense('KEY-CHAIN-001', entitlements: [multiBranchEntitlement]);
    LicenseService pc(String folder) => LicenseService('${root.path}${Platform.pathSeparator}$folder',
        fingerprint: folder.padRight(64, '0'), transport: keygen.transport, accountId: account,
        publicKeyHex: keygen.publicHex, clock: () => now);

    final hq = Hq();
    final shopLicence = pc('shop');
    await shopLicence.activate('KEY-SHOP-0001');
    final shop = await branch(hq, license: shopLicence);
    expect(shop.hq.status()['available'], isFalse);
    expect(shop.hq.status()['reason'], contains('single shop'));
    await expectLater(shop.hq.enrol(server, hq.code()), throwsA(isA<ServiceError>()));

    final chainLicence = pc('chain');
    final licence = await chainLicence.activate('KEY-CHAIN-001');
    expect(licence['entitlements'], [multiBranchEntitlement]);
    final chain = await branch(hq, license: chainLicence);
    expect(chain.hq.status()['available'], isTrue);
    expect((await chain.hq.enrol(server, hq.code()))['enrolled'], isTrue);
  });

  test('the head-office address must be https, except on this computer', () {
    expect(serverAddress(' https://hq.example.com/ '), 'https://hq.example.com');
    expect(serverAddress('http://localhost:8080'), 'http://localhost:8080');
    expect(serverAddress('http://127.0.0.1:8080/'), 'http://127.0.0.1:8080');
    for (final bad in ['', 'hq.example.com', 'http://hq.example.com', 'ftp://hq.example.com', 'https://hq.example.com?x=1']) {
      expect(() => serverAddress(bad), throwsA(isA<ServiceError>()), reason: bad);
    }
  });

  test('only an administrator sees or changes the head-office connection', () async {
    final hq = Hq();
    final svc = await branch(hq);
    await svc.staff();
    expect(() => svc.hq.status(), throwsA(isA<AuthError>()));
    await expectLater(svc.hq.enrol(server, hq.code()), throwsA(isA<AuthError>()));
  });

  test('a database from before head offices opens with the outbox off', () async {
    final dir = Directory.systemTemp.createTempSync('phoebix-hq-migrate');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = '${dir.path}${Platform.pathSeparator}shop.sqlite3';
    final db = Database.open(file);
    await bootstrap(db, sample: sampleData(), hasher: fastHash);
    db.close();
    // Back to version 2: no outbox, no triggers, no central products.
    final raw = sql.sqlite3.open(file);
    for (final r in raw.select("SELECT name FROM sqlite_master WHERE type = 'trigger' AND name LIKE 'sync_%'")) {
      raw.execute('DROP TRIGGER ${r['name']}');
    }
    raw
      ..execute('DROP TABLE sync_outbox')
      ..execute('DROP TABLE sync_state')
      ..execute('ALTER TABLE products DROP COLUMN central_id; ALTER TABLE products DROP COLUMN local_price;')
      ..execute(dropVersion6)
      ..execute('PRAGMA user_version = 2')
      ..close();

    final reopened = Database.open(file);
    addTearDown(reopened.close);
    expect(reopened.read((r) => (r.sync.enabled, r.sync.pendingCount())), (false, 0));
    final sales = reopened.read((r) => r.sales.all()).length;
    expect(sales, greaterThan(0), reason: 'the data is kept');
    final version = sql.sqlite3.open(file, mode: sql.OpenMode.readOnly);
    addTearDown(version.close);
    expect(version.select('PRAGMA user_version').first.columnAt(0), schemaVersion);
  });

  test("the head office works out the branch's dashboard exactly as the branch does", () async {
    final hq = Hq();
    final svc = await branch(hq);
    await svc.hq.enrol(server, hq.code());
    final product = svc.inventory.products().firstWhere((p) => batchesOf(p).any((b) => (b['stock']! as int) > 5));
    final batch = batchesOf(product).firstWhere((b) => (b['stock']! as int) > 5);
    final line = {'productId': product['id'], 'batchId': batch['id'], 'qty': 2};
    svc.billing.checkout({'lines': [line]}, 'Cash');
    final cancelled = svc.billing.checkout({'lines': [line]}, 'Cash');
    svc.billing.cancel(cancelled['id']! as String);
    final distributor = svc.purchases.addDistributor({'name': 'Alpha Distributors', 'openingBalance': 50000});
    svc.purchases.payDistributor(distributor['id']! as String, 100, 'Cash');
    await svc.hq.pushPending();

    Object? plain(Object? value) => jsonDecode(jsonEncode(value));
    final atBranch = svc.reports.dashboard()..remove('backupWarning')..remove('refillsDue');
    final atHq = Book(hq.records()).dashboard(today());
    expect((atBranch['todayCount']! as int) > 0 && (atBranch['alerts']! as List).isNotEmpty &&
        (atBranch['paymentAlerts']! as List).isNotEmpty, isTrue,
        reason: 'there are bills today, stock alerts and money owed, so the comparison means something');
    expect(plain(atHq), plain(atBranch));
  });
}
