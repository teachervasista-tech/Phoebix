import 'dart:io';

import 'package:phoebix_sync_protocol/sync_protocol.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_static/shelf_static.dart';
import 'package:test/test.dart';

import 'support.dart';

const login = '$ownerPath/login';

Change row(int seq, String entity, String id, Map<String, Object?> data) =>
    Change(seq: seq, entity: entity, id: id, at: '2026-12-08T09:00:00Z', data: {'id': id, ...data});

/// A products row as the branch's database holds it.
Map<String, Object?> product(String name, {String barcode = '', int reorder = 1}) => {
      'name': name, 'brand': '', 'category': 'Tablets', 'hsn': '3004', 'reorder': reorder, 'price': 3000,
      'mrp': 3500, 'gst': 12, 'emoji': '', 'tone': '', 'units_per_pack': 10, 'allow_loose': 1, 'barcode': barcode,
      'manufacturer': '', 'composition': '', 'min_stock': 0, 'max_stock': 0, 'max_discount': 0,
    };

Map<String, Object?> batch(String productId, int stock, String expiry) => {
      'product_id': productId, 'batch': 'B$stock', 'expiry': expiry, 'stock': stock, 'purchase_rate': 2000,
      'distributor_id': null,
    };

Map<String, Object?> bill(int seq, String date, int total, {String payment = 'Cash', String status = 'Paid'}) => {
      'seq': seq, 'customer_id': null, 'customer_name': 'Walk-in', 'date': date, 'total': total, 'items': 2,
      'payment': payment, 'status': status, 'earned': 0, 'redeemed': 0, 'lines_json': '[]', 'totals_json': '{}',
      'created_at': '${date}T10:00:00Z',
    };

extension on Hq {
  /// Signs [username] in with [password]: the session token.
  Future<String> signIn(String username, String password) async {
    final (status, reply) = await call('POST', login, body: {'username': username, 'password': password});
    expect(status, 200, reason: '$reply');
    return reply['token']! as String;
  }

  /// An owner of [org] who has already changed the temporary password: their session token.
  Future<String> owner(String org, {String username = 'ravi', String role = 'owner', List<String> branches = const []})
      async {
    final temporary = await store.addOwner(org, username, 'Ravi Kumar', role: role, branchIds: branches);
    final token = await signIn(username, temporary);
    final (status, _) = await call('POST', '$ownerPath/password', token: token,
        body: {'current': temporary, 'next': 'new-secret-1'});
    expect(status, 200);
    return token;
  }

  Future<void> push(String token, List<Change> changes) async {
    final (status, reply) = await call('POST', pushPath, token: token, body: PushRequest(changes).toJson());
    expect(status, 200, reason: '$reply');
  }
}

void main() {
  test('an owner signs in with the temporary password and must change it before seeing anything', () async {
    final hq = Hq();
    final org = hq.store.createOrg('Sri Sai Pharmacy');
    await hq.enrolled(org: org);
    final temporary = await hq.store.addOwner(org, 'Ravi', 'Ravi Kumar');
    expect(temporary, hasLength(12));

    var (status, reply) = await hq.call('POST', login, body: {'username': ' RAVI ', 'password': temporary});
    expect(status, 200);
    expect(reply['user'], containsPair('mustChange', true));
    final token = reply['token']! as String;
    final other = await hq.signIn('ravi', temporary);

    (status, reply) = await hq.call('GET', '$ownerPath/dashboard', token: token);
    expect(status, 403);
    expect(reply['error'], contains('temporary password'));
    (status, reply) = await hq.call('GET', '$ownerPath/me', token: token);
    expect(status, 200);
    expect(reply['branches'], isEmpty);

    (status, reply) = await hq.call('POST', '$ownerPath/password', token: token,
        body: {'current': temporary, 'next': 'short'});
    expect(status, 400);
    (status, reply) = await hq.call('POST', '$ownerPath/password', token: token,
        body: {'current': 'wrong-one-1', 'next': 'new-secret-1'});
    expect(status, 400);
    (status, reply) = await hq.call('POST', '$ownerPath/password', token: token,
        body: {'current': temporary, 'next': 'new-secret-1'});
    expect(status, 200);
    expect(reply['user'], containsPair('mustChange', false));

    expect((await hq.call('GET', '$ownerPath/dashboard', token: token)).$1, 200);
    expect((await hq.call('GET', '$ownerPath/dashboard', token: other)).$1, 401,
        reason: 'changing the password ends the other sign-ins');
    expect((await hq.call('POST', '$ownerPath/logout', token: token)).$1, 200);
    expect((await hq.call('GET', '$ownerPath/dashboard', token: token)).$1, 401);
    expect((await hq.call('GET', '$ownerPath/dashboard')).$1, 401);
    await hq.signIn('ravi', 'new-secret-1');

    hq.now = hq.now.add(const Duration(days: 31));
    final old = await hq.signIn('ravi', 'new-secret-1');
    hq.now = hq.now.add(const Duration(days: 31));
    expect((await hq.call('GET', '$ownerPath/me', token: old)).$1, 401, reason: 'a sign-in lasts 30 days');
  });

  test('five wrong passwords lock the username for a minute; a reset ends sign-ins', () async {
    final hq = Hq();
    final org = hq.store.createOrg('Sri Sai Pharmacy');
    final temporary = await hq.store.addOwner(org, 'ravi', 'Ravi Kumar');
    for (var i = 0; i < 5; i++) {
      final (status, reply) = await hq.call('POST', login, body: {'username': 'ravi', 'password': 'nope-$i'});
      expect(status, 401);
      expect(reply['error'], 'Incorrect username or password.');
    }
    var (status, reply) = await hq.call('POST', login, body: {'username': 'ravi', 'password': temporary});
    expect(status, 429);
    expect(reply['error'], contains('Try again in'));
    hq.now = hq.now.add(const Duration(seconds: 61));
    final token = await hq.signIn('ravi', temporary);

    (status, reply) = await hq.call('POST', login, body: {'username': 'nobody', 'password': temporary});
    expect(status, 401);
    expect(reply['error'], 'Incorrect username or password.', reason: 'an unknown username reads the same');

    final fresh = await hq.store.resetPassword('ravi');
    expect(fresh, isNot(temporary));
    expect((await hq.call('GET', '$ownerPath/me', token: token)).$1, 401);
    await hq.signIn('ravi', fresh);

    expect(hq.store.setOwnerActive('ravi', active: false), isTrue);
    (status, _) = await hq.call('POST', login, body: {'username': 'ravi', 'password': fresh});
    expect(status, 401, reason: 'a switched-off account cannot sign in');
    expect(() => hq.store.addOwner(org, 'ravi', 'Someone Else'), throwsArgumentError);
    expect(() => hq.store.addOwner(org, 'mgr', 'A Manager', role: 'manager'), throwsArgumentError,
        reason: 'a manager needs branches');
  });

  test('a manager sees only their branches, and nobody sees another pharmacy or a disconnected branch', () async {
    final hq = Hq();
    final org = hq.store.createOrg('Sri Sai Pharmacy');
    await hq.enrolled(org: org);
    await hq.enrolled(org: org, branch: 'KPHB');
    await hq.enrolled(branch: 'Elsewhere');
    final ids = {for (final b in hq.store.branches(org)) b['name']: b['id']! as String};

    final manager = await hq.owner(org, username: 'kphb.mgr', role: 'manager', branches: [ids['KPHB']!]);
    var (status, reply) = await hq.call('GET', '$ownerPath/me', token: manager);
    expect([for (final b in reply['branches']! as List) (b as Map)['name']], ['KPHB']);
    (status, reply) = await hq.call('GET', '$ownerPath/branches/${ids['Main']}', token: manager);
    expect(status, 404);
    (status, reply) = await hq.call('GET', '$ownerPath/branches/${ids['KPHB']}?day=2026-12-08', token: manager);
    expect(status, 200);
    expect(reply['branch'], containsPair('name', 'KPHB'));

    final owner = await hq.owner(org);
    (status, reply) = await hq.call('GET', '$ownerPath/dashboard', token: owner);
    expect([for (final b in reply['branches']! as List) (b as Map)['name']], ['KPHB', 'Main']);
    hq.store.revoke(ids['KPHB']!);
    (status, reply) = await hq.call('GET', '$ownerPath/dashboard', token: owner);
    expect([for (final b in reply['branches']! as List) (b as Map)['name']], ['Main']);
  });

  test("the owner's figures add up each branch's, and stock is matched across branches by barcode", () async {
    final hq = Hq();
    final org = hq.store.createOrg('Sri Sai Pharmacy');
    final main = await hq.enrolled(org: org);
    final kphb = await hq.enrolled(org: org, branch: 'KPHB');
    final ids = {for (final b in hq.store.branches(org)) b['name']: b['id']! as String};
    await hq.push(main, [
      row(1, Entity.product, 'P1', product('Dolo 650', barcode: '8901')),
      row(2, Entity.batch, 'B1', batch('P1', 5, '2030-01-01')),
      row(3, Entity.product, 'P2', product('Pan-D', reorder: 0)),
      row(4, Entity.batch, 'B2', batch('P2', 40, '2030-01-01')),
      row(5, Entity.sale, 'S1', bill(1, '2026-12-08', 10000)),
      row(6, Entity.sale, 'S2', bill(2, '2026-12-07', 5000, payment: 'UPI')),
      row(7, Entity.sale, 'S3', bill(3, '2026-12-08', 9999, status: 'Cancelled')),
      row(8, Entity.store, 'store', {'name': 'Sri Sai Pharmacy', 'branch': 'Main'}),
    ]);
    await hq.push(kphb, [
      row(1, Entity.product, 'X9', product('Dolo 650 tabs', barcode: '8901')),
      row(2, Entity.batch, 'B9', batch('X9', 200, '2030-01-01')),
      row(3, Entity.sale, 'S1', bill(1, '2026-12-08', 20000)),
    ]);
    final owner = await hq.owner(org);

    var (status, reply) = await hq.call('GET', '$ownerPath/dashboard?day=2026-12-08', token: owner);
    expect(status, 200);
    expect(reply['totals'], containsPair('todayTotal', 30000));
    expect(reply['totals'], containsPair('todayCount', 2));
    final week = {for (final [d, t] in (reply['week']! as List).cast<List<Object?>>()) d: t};
    expect(week, containsPair('2026-12-08', 30000));
    expect(week, containsPair('2026-12-07', 5000));
    final branches = {for (final b in (reply['branches']! as List).cast<Map<String, Object?>>()) b['name']: b};
    expect(branches['Main'], containsPair('todayTotal', 10000));
    expect(branches['Main'], containsPair('alertCount', 1));
    expect(branches['KPHB'], containsPair('alertCount', 0));
    expect(reply['alerts'], [containsPair('product', 'Dolo 650')]);

    (status, reply) = await hq.call('GET', '$ownerPath/branches/${ids['Main']}?day=2026-12-08', token: owner);
    expect(reply['store'], containsPair('branch', 'Main'));
    expect(reply['figures'], containsPair('todayTotal', 10000));
    expect([for (final s in (reply['figures']! as Map)['recent'] as List) (s as Map)['id']], ['S2', 'S1'],
        reason: 'newest first, cancelled bills left out');

    (status, reply) = await hq.call('GET', '$ownerPath/stock', token: owner);
    final products = (reply['products']! as List).cast<Map<String, Object?>>();
    expect([for (final p in products) p['name']], ['Dolo 650 tabs', 'Pan-D'],
        reason: 'one row per barcode, named as at the first branch by name (KPHB)');
    expect(products.first['total'], 205);
    expect((products.first['branches']! as Map)[ids['Main']], containsPair('low', true));
    expect((products.first['branches']! as Map)[ids['KPHB']], containsPair('stock', 200));
    (status, reply) = await hq.call('GET', '$ownerPath/stock?filter=low', token: owner);
    expect([for (final p in reply['products']! as List) (p as Map)['name']], ['Dolo 650 tabs']);
    (status, reply) = await hq.call('GET', '$ownerPath/stock?q=pan', token: owner);
    expect([for (final p in reply['products']! as List) (p as Map)['name']], ['Pan-D']);
    expect((await hq.call('GET', '$ownerPath/stock?filter=odd', token: owner)).$1, 400);

    (status, reply) = await hq.call('GET', '$ownerPath/sales?start=2026-12-07&end=2026-12-08', token: owner);
    final sales = {for (final b in (reply['branches']! as List).cast<Map<String, Object?>>()) b['name']: b};
    expect(sales['Main'], containsPair('count', 2));
    expect(sales['Main'], containsPair('total', 15000));
    expect(sales['Main'], containsPair('payments', {'Cash': 10000, 'UPI': 5000}));
    expect(sales['KPHB'], containsPair('days', {'2026-12-08': 20000}));
    expect((await hq.call('GET', '$ownerPath/sales?start=2026-12-08&end=2026-12-07', token: owner)).$1, 400);
    expect((await hq.call('GET', '$ownerPath/sales?start=2026-1-8&end=2026-12-07', token: owner)).$1, 400);
    expect((await hq.call('GET', '$ownerPath/sales?start=2025-01-01&end=2026-12-07', token: owner)).$1, 400);
  });

  test("the owner app's web build is served at /owner/ when given", () async {
    final dir = await Directory.systemTemp.createTemp('owner_web');
    addTearDown(() => dir.delete(recursive: true));
    File('${dir.path}/index.html').writeAsStringSync('<title>Phoebix Owner</title>');
    final hq = Hq(web: createStaticHandler(dir.path, defaultDocument: 'index.html'));

    var response = await hq.handler(Request('GET', Uri.parse('http://hq.test/owner')));
    expect(response.statusCode, 302);
    expect(response.headers['location'], 'http://hq.test/owner/');
    response = await hq.handler(Request('GET', Uri.parse('http://hq.test/owner/')));
    expect(response.statusCode, 200);
    expect(await response.readAsString(), contains('Phoebix Owner'));

    final (status, _) = await Hq().call('GET', '/owner/');
    expect(status, 404, reason: 'no web build given');
  });
}
