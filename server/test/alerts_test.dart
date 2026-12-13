import 'dart:io';

import 'package:phoebix_hq_server/notifier.dart';
import 'package:phoebix_hq_server/store.dart';
import 'package:phoebix_hq_server/webpush.dart';
import 'package:phoebix_sync_protocol/sync_protocol.dart';
import 'package:test/test.dart';

import 'support.dart';

const alerts = '$ownerPath/alerts';

/// A sale_returns row as the branch's database holds it.
Map<String, Object?> refund(String date, int total) => {
      'sale_id': 'B-0007', 'customer_name': 'Walk-in', 'date': date, 'total': total, 'refund_mode': 'Cash',
      'created_by': 'cashier', 'lines_json': '[]',
    };

/// A browser's push subscription, with a real P-256 key.
Map<String, Object?> subscription(String endpoint) => {
      'endpoint': endpoint,
      'keys': {'p256dh': VapidKeys.generate().publicKeyText, 'auth': b64url(List.filled(16, 7))},
    };

/// A pharmacy with Main and KPHB, its owner and a manager of KPHB.
Future<(String, String, String, String, String)> pharmacy(Hq hq) async {
  final org = hq.store.createOrg('Sri Sai Pharmacy');
  final main = await hq.enrolled(org: org);
  final kphb = await hq.enrolled(org: org, branch: 'KPHB');
  final ids = {for (final b in hq.store.branches(org)) b['name']! as String: b['id']! as String};
  final owner = await hq.owner(org);
  final manager = await hq.owner(org, username: 'suma', role: 'manager', branches: [ids['KPHB']!]);
  return (main, kphb, owner, manager, org);
}

Future<List<Map<String, Object?>>> listed(Hq hq, String token) async {
  final (status, reply) = await hq.call('GET', alerts, token: token);
  expect(status, 200, reason: '$reply');
  return (reply['alerts']! as List).cast<Map<String, Object?>>();
}

void main() {
  test("a branch's drug licence is raised before it lapses, and closes when it is renewed", () async {
    final hq = Hq(); // the day is 2026-12-08 in India
    final (main, _, owner, _, _) = await pharmacy(hq);
    Map<String, Object?> store(String form20Upto) => {'name': 'Sri Sai Pharmacy', 'branch': 'Main', 'licences': [
      {'form': '20', 'number': 'TS/HYD/2024/1001', 'validUpto': form20Upto},
      {'form': '21', 'number': 'TS/HYD/2024/1002', 'validUpto': '2029-03-31'},
      {'form': '20F', 'number': 'TS/HYD/X/7'},
    ]};
    await hq.push(main, [row(1, Entity.store, 'store', store('2027-01-20'))]);
    var list = await listed(hq, owner);
    expect([for (final a in list) (a['kind'], a['title'], a['detail'])], [
      ('licence', 'Form 20 drug licence lapses soon at Main',
          'Form 20 licence TS/HYD/2024/1001 lapses on 2027-01-20 (43 days left).'),
    ], reason: 'Form 21 is years away and 20F has no date, so neither is raised');

    hq.now = DateTime.utc(2027, 1, 25, 9);
    hq.store.refreshStockAlerts();
    list = await listed(hq, await hq.signIn('ravi', 'new-secret-1'));
    expect(list.single['title'], 'Form 20 drug licence has lapsed at Main', reason: 'the same alert, brought up to date');

    await hq.push(main, [row(2, Entity.store, 'store', store('2031-12-31'))]);
    expect((await listed(hq, await hq.signIn('ravi', 'new-secret-1'))).where((a) => a['open'] == true), isEmpty,
        reason: 'renewed');
  });

  test('low and expiring stock is raised once and closes when it clears', () async {
    final hq = Hq();
    var (main, _, owner, _, _) = await pharmacy(hq);
    await hq.push(main, [
      row(1, Entity.product, 'P1', product('Dolo 650', reorder: 10)),
      row(2, Entity.batch, 'B1', batch('P1', 50, '2027-02-01')),
      row(3, Entity.product, 'P2', product('Pan-D', reorder: 0)),
      row(4, Entity.batch, 'B2', batch('P2', 5, '2030-01-01')),
    ]);
    var list = await listed(hq, owner);
    expect([for (final a in list) (a['kind'], a['title'], a['open'])], unorderedEquals([
      ('low', 'Dolo 650 is low at Main', true),
      ('expiring', 'Dolo 650 expires soon at Main', true),
    ]), reason: 'Pan-D has no reorder level');
    expect(list.first['branch'], containsPair('name', 'Main'));

    await hq.push(main, [row(5, Entity.batch, 'B1', batch('P1', 45, '2027-02-01'))]);
    expect(await listed(hq, owner), hasLength(2), reason: 'still the same two, not raised again');

    await hq.push(main, [
      row(6, Entity.batch, 'B1', batch('P1', 0, '2027-02-01')),
      row(7, Entity.batch, 'B3', batch('P1', 500, '2028-06-01')),
    ]);
    list = await listed(hq, owner);
    expect(list, hasLength(2));
    expect(list, everyElement(allOf(containsPair('open', false), contains('resolvedAt'))));
    expect(list.map((a) => a['resolvedAt']), everyElement(isNotNull));

    // Days pass: the new batch comes within 90 days of its expiry with no push to say so.
    hq.now = DateTime.utc(2028, 4, 1, 9);
    hq.store.refreshStockAlerts();
    owner = await hq.signIn('ravi', 'new-secret-1');
    expect((await listed(hq, owner)).where((a) => a['open'] == true).single['title'], 'Dolo 650 expires soon at Main');
    hq.now = DateTime.utc(2028, 6, 2, 9);
    await hq.push(main, [row(8, Entity.batch, 'B3', batch('P1', 400, '2028-06-01'))]);
    owner = await hq.signIn('ravi', 'new-secret-1');
    expect((await listed(hq, owner)).where((a) => a['open'] == true).single['title'], 'Dolo 650 has expired at Main',
        reason: 'the expiring alert stays open as the batch expires');
  });

  test('a branch that stops sending during the day is raised, and closes when it sends again', () async {
    final hq = Hq();
    final (main, kphb, owner, _, _) = await pharmacy(hq);
    await hq.push(main, [sale(1, 'B-1', 100)]);
    await hq.push(kphb, [sale(1, 'K-1', 100)]);
    hq.now = DateTime.utc(2026, 12, 8, 17); // 22:30 in India: the shops are shut
    hq.store.checkSilentBranches();
    expect(await listed(hq, owner), isEmpty);

    hq.now = DateTime.utc(2026, 12, 9, 4); // 09:30 the next morning
    await hq.push(kphb, [sale(2, 'K-2', 100)]);
    hq.store.checkSilentBranches();
    hq.store.checkSilentBranches();
    var list = await listed(hq, owner);
    expect(list.single['title'], 'Main has not synced for 19 hours');
    expect(list.single['detail'], startsWith('Last sync 2026-12-08 at 14:30.'));

    await hq.push(main, [sale(2, 'B-2', 100)]);
    list = await listed(hq, owner);
    expect(list.single['open'], isFalse);
  });

  test('cancelled bills and large refunds are raised once; old ones from the first push are not', () async {
    final hq = Hq();
    final (main, _, owner, manager, _) = await pharmacy(hq);
    await hq.push(main, [
      row(1, Entity.sale, 'B-0001', {...bill(1, '2026-10-01', 5000, status: 'Cancelled')}),
      row(2, Entity.sale, 'B-0002', {...bill(2, '2026-12-08', 25000, status: 'Cancelled'), 'cancelled_by': 'admin'}),
      row(3, Entity.sale, 'B-0003', bill(3, '2026-12-08', 25000)),
      row(4, Entity.saleReturn, 'R-0001', refund('2026-12-08', 150000)),
      row(5, Entity.saleReturn, 'R-0002', refund('2026-12-08', 60000)),
    ]);
    await hq.push(main, [row(6, Entity.sale, 'B-0002', {...bill(2, '2026-12-08', 25000, status: 'Cancelled')})]);
    var list = await listed(hq, owner);
    expect([for (final a in list) (a['kind'], a['title'], a['open'])], [
      ('refund', 'Refund of ₹1,500.00 at Main', false),
      ('cancelled', 'Bill B-0002 cancelled at Main', false),
    ]);
    expect(list.last['detail'], '₹250.00 · Walk-in · cancelled by admin');
    expect(list.first['detail'], 'Walk-in · Cash · bill B-0007 · by cashier');

    // Only an owner sets the amount; a manager of KPHB sees none of Main's alerts.
    var (status, reply) = await hq.call('POST', '$alerts/settings', token: manager, body: {'refundOver': '0'});
    expect(status, 403);
    expect(await listed(hq, manager), isEmpty);
    (status, reply) = await hq.call('POST', '$alerts/settings', token: owner, body: {'refundOver': 'lots'});
    expect(status, 400);
    (status, reply) = await hq.call('POST', '$alerts/settings', token: owner, body: {'refundOver': '500'});
    expect((status, reply['refundOver']), (200, 50000));
    (status, reply) = await hq.call('GET', '$alerts/settings', token: manager);
    expect(reply['refundOver'], 50000);
    await hq.push(main, [row(7, Entity.saleReturn, 'R-0003', refund('2026-12-08', 60000))]);
    list = await listed(hq, owner);
    expect(list.first['title'], 'Refund of ₹600.00 at Main');
  });

  test('each person has their own unread count; a manager sees only their branches', () async {
    final hq = Hq();
    final (main, kphb, owner, manager, _) = await pharmacy(hq);
    await hq.push(main, [row(1, Entity.sale, 'B-1', bill(1, '2026-12-08', 100, status: 'Cancelled'))]);
    await hq.push(kphb, [row(1, Entity.sale, 'K-1', bill(1, '2026-12-08', 100, status: 'Cancelled'))]);
    var (status, reply) = await hq.call('GET', alerts, token: owner);
    expect((reply['unread'], reply['seenThrough']), (2, 0));
    expect(reply['pushKey'], hq.store.vapidKeys.publicKeyText);
    final newest = ((reply['alerts']! as List).first as Map)['id'];
    (status, reply) = await hq.call('GET', alerts, token: manager);
    expect([for (final a in reply['alerts']! as List) (a as Map)['title']], ['Bill K-1 cancelled at KPHB']);
    expect(reply['unread'], 1);

    (status, reply) = await hq.call('POST', '$alerts/seen', token: owner, body: {'through': 'all'});
    expect(status, 400);
    (status, reply) = await hq.call('POST', '$alerts/seen', token: owner, body: {'through': newest});
    expect(status, 200, reason: '$reply');
    await hq.call('POST', '$alerts/seen', token: owner, body: {'through': 1});
    (status, reply) = await hq.call('GET', alerts, token: owner);
    expect((reply['unread'], reply['seenThrough']), (0, newest), reason: 'never goes back');
    (status, reply) = await hq.call('GET', alerts, token: manager);
    expect(reply['unread'], 1);
  });

  test('browsers subscribe; new alerts go to whoever sees them, grouped when there are many', () async {
    final hq = Hq();
    final (main, kphb, owner, manager, _) = await pharmacy(hq);
    for (final bad in [
      {'endpoint': 'http://push.test/1', 'keys': subscription('')['keys']},
      {...subscription('https://push.test/1'), 'keys': {'p256dh': 'nope', 'auth': b64url(List.filled(16, 7))}},
      {...subscription('https://push.test/1'), 'keys': {...subscription('')['keys']! as Map, 'auth': 'AAAA'}},
      'https://push.test/1',
    ]) {
      final (status, _) = await hq.call('POST', '$alerts/subscribe', token: owner, body: bad);
      expect(status, 400, reason: '$bad');
    }
    for (final (token, endpoint) in [(owner, 'https://push.test/owner'), (manager, 'https://push.test/suma')]) {
      final (status, reply) = await hq.call('POST', '$alerts/subscribe', token: token, body: subscription(endpoint));
      expect(status, 200, reason: '$reply');
    }

    await hq.push(kphb, [row(1, Entity.sale, 'K-1', bill(1, '2026-12-08', 100, status: 'Cancelled'))]);
    var jobs = hq.store.takeNotifications();
    expect({for (final (target, message) in jobs) (target.endpoint, message['title'])}, {
      ('https://push.test/owner', 'Bill K-1 cancelled at KPHB'),
      ('https://push.test/suma', 'Bill K-1 cancelled at KPHB'),
    });
    expect(hq.store.takeNotifications(), isEmpty, reason: 'each alert is sent once');

    await hq.push(main, [
      for (var i = 1; i <= 4; i++) row(i, Entity.sale, 'B-$i', bill(i, '2026-12-08', 100, status: 'Cancelled')),
    ]);
    jobs = hq.store.takeNotifications();
    expect(jobs.single.$1.endpoint, 'https://push.test/owner', reason: 'the manager does not see Main');
    expect(jobs.single.$2, allOf(containsPair('title', '4 new alerts'), containsPair('tag', 'alerts')));

    await hq.call('POST', '$alerts/unsubscribe', token: owner, body: {'endpoint': 'https://push.test/owner'});
    await hq.push(main, [row(5, Entity.sale, 'B-5', bill(5, '2026-12-08', 100, status: 'Cancelled'))]);
    expect(hq.store.takeNotifications(), isEmpty);
  });

  test('the notifier sends pushes and forgets browsers that have gone', () async {
    final hq = Hq();
    final (_, kphb, owner, manager, _) = await pharmacy(hq);
    await hq.call('POST', '$alerts/subscribe', token: owner, body: subscription('https://push.test/owner'));
    await hq.call('POST', '$alerts/subscribe', token: manager, body: subscription('https://push.test/suma'));
    final sent = <Uri, Map<String, String>>{};
    Future<int> transport(Uri endpoint, Map<String, String> headers, List<int> body) async {
      sent[endpoint] = headers;
      return endpoint.path == '/suma' ? 410 : 201;
    }

    final silent = AlertNotifier(hq.store, transport: transport);
    final notifier = AlertNotifier(hq.store, subject: 'mailto:support@example.com', transport: transport);
    await hq.push(kphb, [row(1, Entity.sale, 'K-1', bill(1, '2026-12-08', 100, status: 'Cancelled'))]);
    expect(await notifier.tick(), 1);
    expect(sent.keys.map((u) => u.path), unorderedEquals(['/owner', '/suma']));
    expect(sent.values.first['authorization'], startsWith('vapid t='));
    expect(sent.values.first, containsPair('content-encoding', 'aes128gcm'));

    sent.clear();
    await hq.push(kphb, [row(2, Entity.sale, 'K-2', bill(2, '2026-12-08', 100, status: 'Cancelled'))]);
    expect(await notifier.tick(), 1);
    expect(sent.keys.single.path, '/owner', reason: 'the gone browser was dropped');

    sent.clear();
    await hq.push(kphb, [row(3, Entity.sale, 'K-3', bill(3, '2026-12-08', 100, status: 'Cancelled'))]);
    expect(await silent.tick(), 0);
    expect(sent, isEmpty, reason: 'nothing is sent without a contact for the push services');
    expect(await notifier.tick(), 0, reason: 'and those alerts are not sent later');
  });

  test('a backup each day, keeping the newest', () {
    final hq = Hq();
    hq.store.createOrg('Sri Sai Pharmacy');
    final dir = Directory.systemTemp.createTempSync('phoebix-backups');
    addTearDown(() => dir.deleteSync(recursive: true));
    final backups = Backups(dir.path, keep: 2);
    for (final day in ['2026-12-06', '2026-12-07', '2026-12-08']) {
      expect(backups.run(hq.store, day), endsWith('hq-$day.sqlite3'));
    }
    expect(backups.run(hq.store, '2026-12-08'), isNull, reason: 'once a day');
    expect([for (final f in dir.listSync()) f.uri.pathSegments.last]..sort(),
        ['hq-2026-12-07.sqlite3', 'hq-2026-12-08.sqlite3']);
    final copy = HqStore.open('${dir.path}/hq-2026-12-08.sqlite3');
    addTearDown(copy.close);
    expect(copy.orgs().single['name'], 'Sri Sai Pharmacy');
  });
}
