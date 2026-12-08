import 'package:phoebix_sync_protocol/sync_protocol.dart';
import 'package:test/test.dart';

import 'support.dart';

const products = '$ownerPath/products';

/// The product form as the owner app sends it: prices in rupees.
Map<String, Object?> form(String name, {String price = '32.50', String mrp = '35', String barcode = ''}) => {
      'name': name, 'brand': 'Micro Labs', 'category': 'Tablets', 'hsn': '3004', 'gst': '12', 'price': price,
      'mrp': mrp, 'unitsPerPack': '15', 'allowLoose': 'Yes', 'barcode': barcode, 'manufacturer': '',
      'composition': 'Paracetamol 650 mg',
    };

/// The product commands waiting for [token]'s branch, confirmed so they are not seen again.
Future<List<Map<String, Object?>>> productCommands(Hq hq, String token) async {
  final commands = commandsFromJson((await hq.call('GET', commandsPath, token: token)).$2);
  await hq.call('POST', commandsAckPath, token: token, body: {'ids': [for (final c in commands) c.id]});
  return [for (final c in commands) if (c.kind == CommandKind.product) c.data];
}

/// A pharmacy with Main (three products) and KPHB (Dolo 650 under its own id, and Pan-D by name only), and its
/// owner: the branch tokens, the branch ids and the owner's session.
Future<(String, String, Map<String, String>, String, String)> pharmacy(Hq hq) async {
  final org = hq.store.createOrg('Sri Sai Pharmacy');
  final main = await hq.enrolled(org: org);
  final kphb = await hq.enrolled(org: org, branch: 'KPHB');
  await hq.push(main, [
    row(1, Entity.product, 'P1', product('Dolo 650', barcode: '8901')),
    row(2, Entity.product, 'P2', product('Pan-D')),
    row(3, Entity.product, 'P3', product('Shelcal 500')),
  ]);
  await hq.push(kphb, [
    row(1, Entity.product, 'X9', product('DOLO 650 tabs', barcode: '8901')),
    row(2, Entity.product, 'X4', product('pan-d')),
  ]);
  final ids = {for (final b in hq.store.branches(org)) b['name']! as String: b['id']! as String};
  return (main, kphb, ids, await hq.owner(org), org);
}

void main() {
  test("the central list is filled from Main's products and every branch is sent them, matched to its own", () async {
    final hq = Hq();
    final (main, kphb, ids, owner, _) = await pharmacy(hq);
    var (status, reply) = await hq.call('GET', products, token: owner);
    expect(reply['products'], isEmpty);

    (status, reply) = await hq.call('POST', '$products/import', token: owner, body: {'branch': ids['Main']});
    expect(status, 200, reason: '$reply');
    expect(reply, {'added': 3, 'skipped': 0});
    (status, reply) = await hq.call('GET', products, token: owner);
    final listed = (reply['products']! as List).cast<Map<String, Object?>>();
    expect([for (final p in listed) p['name']], ['Dolo 650', 'Pan-D', 'Shelcal 500']);
    expect(listed.first, allOf(containsPair('id', 'CP-0001'), containsPair('price', 3000), containsPair('linked', 0)));

    final atMain = await productCommands(hq, main);
    expect([for (final c in atMain) (c[CentralProduct.id], c[CentralProduct.productId])],
        [('CP-0001', 'P1'), ('CP-0002', 'P2'), ('CP-0003', 'P3')]);
    final atKphb = await productCommands(hq, kphb);
    expect([for (final c in atKphb) (c[CentralProduct.id], c[CentralProduct.productId])],
        [('CP-0001', 'X9'), ('CP-0002', 'X4'), ('CP-0003', null)], reason: 'by barcode, by name, and one it lacks');
    expect(atKphb.first, allOf(containsPair('name', 'Dolo 650'), containsPair('unitsPerPack', 10)));

    (status, reply) = await hq.call('POST', '$products/import', token: owner, body: {'branch': ids['KPHB']});
    expect(reply, {'added': 0, 'skipped': 2}, reason: 'already in the list, by barcode and by name');
    expect(await productCommands(hq, kphb), isEmpty);

    // Main links its products; the owner sees it.
    await hq.push(main, [row(4, Entity.product, 'P1', {...product('Dolo 650', barcode: '8901'), 'central_id': 'CP-0001'})]);
    (status, reply) = await hq.call('GET', '$products/CP-0001', token: owner);
    expect(status, 200);
    expect(reply['product'], containsPair('linked', 1));
    expect(reply['branches'], [
      allOf(containsPair('name', 'KPHB'), isNot(contains('productId')), containsPair('waiting', false)),
      allOf(containsPair('name', 'Main'), containsPair('productId', 'P1'), containsPair('price', 3000),
          containsPair('localPrice', false)),
    ]);

    // A branch enrolled later is sent the whole list.
    final later = await hq.enrolled(org: hq.store.orgs().single['id']! as String, branch: 'Ameerpet');
    expect([for (final c in await productCommands(hq, later)) c[CentralProduct.id]], ['CP-0001', 'CP-0002', 'CP-0003']);
  });

  test('a price change reaches every branch; one keeping its own price keeps it, one that drifted is set back',
      () async {
    final hq = Hq();
    final (main, kphb, ids, owner, _) = await pharmacy(hq);
    await hq.call('POST', '$products/import', token: owner, body: {'branch': ids['Main']});
    await productCommands(hq, main);
    await productCommands(hq, kphb);

    var (status, reply) = await hq.call('POST', '$products/CP-0001', token: owner,
        body: form('Dolo 650', price: '28', mrp: '33.60', barcode: '8901'));
    expect(status, 200, reason: '$reply');
    expect(reply['product'], allOf(containsPair('price', 2800), containsPair('mrp', 3360), containsPair('unitsPerPack', 15)));
    final sent = await productCommands(hq, kphb);
    expect(sent.single, allOf(containsPair('price', 2800), containsPair(CentralProduct.productId, 'X9')));
    expect(await productCommands(hq, main), hasLength(1));

    // Main takes it; KPHB keeps its own price.
    Map<String, Object?> linked(String name, int price, {int local = 0}) => {...product(name, barcode: '8901'),
        'central_id': 'CP-0001', 'price': price, 'mrp': 3360, 'local_price': local};
    await hq.push(main, [row(5, Entity.product, 'P1', linked('Dolo 650', 2800))]);
    await hq.push(kphb, [row(3, Entity.product, 'X9', linked('Dolo 650', 2500, local: 1))]);
    expect(await productCommands(hq, main), isEmpty);
    expect(await productCommands(hq, kphb), isEmpty, reason: 'its own price is its own');
    (status, reply) = await hq.call('GET', products, token: owner);
    expect((reply['products']! as List).first, allOf(containsPair('linked', 2), containsPair('ownPrice', 1),
        containsPair('otherPrice', 1)));

    // Main's staff change the price without keeping their own: it is sent the central price again, once.
    await hq.push(main, [row(6, Entity.product, 'P1', linked('Dolo 650', 2600))]);
    await hq.push(main, [row(7, Entity.product, 'P1', linked('Dolo 650', 2650))]);
    (status, reply) = await hq.call('GET', '$products/CP-0001', token: owner);
    expect((reply['branches']! as List).last, allOf(containsPair('name', 'Main'), containsPair('waiting', true)));
    final again = await productCommands(hq, main);
    expect(again.single, allOf(containsPair('price', 2800), containsPair(CentralProduct.productId, 'P1')));
  });

  test('new products are checked; only owners change the list; managers see their branches', () async {
    final hq = Hq();
    final (main, kphb, ids, owner, org) = await pharmacy(hq);
    var (status, reply) = await hq.call('POST', products, token: owner, body: form('Dolo 650', price: '40'));
    expect((status, reply['error']), (400, 'Selling price cannot be higher than MRP.'));
    (status, reply) = await hq.call('POST', products, token: owner, body: form('Dolo 650', barcode: '8901'));
    expect(status, 201, reason: '$reply');
    expect(reply['product'], containsPair('id', 'CP-0001'));
    (status, reply) = await hq.call('POST', products, token: owner, body: form('Dolo 500', barcode: '8901'));
    expect((status, reply['error']), (400, 'Barcode 8901 already belongs to Dolo 650.'));
    (status, reply) = await hq.call('POST', '$products/CP-0099', token: owner, body: form('Dolo 500'));
    expect(status, 404);
    expect((await productCommands(hq, kphb)).single, containsPair(CentralProduct.productId, 'X9'));
    expect((await productCommands(hq, main)).single, containsPair(CentralProduct.productId, 'P1'));

    (status, reply) = await hq.call('POST', '$products/import', token: owner, body: {'branch': 'nowhere'});
    expect((status, reply['error']), (400, 'Choose the branch to take the products from.'));

    final manager = await hq.owner(org, username: 'suma', role: 'manager', branches: [ids['KPHB']!]);
    (status, reply) = await hq.call('POST', products, token: manager, body: form('Shelcal'));
    expect((status, reply['error']), (403, 'Only an owner can change the central product list.'));
    (status, reply) = await hq.call('GET', '$products/CP-0001', token: manager);
    expect(status, 200);
    expect([for (final b in reply['branches']! as List) (b as Map)['name']], ['KPHB']);

    final other = await hq.owner(hq.store.createOrg('Other Pharmacy'), username: 'other');
    (status, reply) = await hq.call('GET', '$products/CP-0001', token: other);
    expect(status, 404, reason: "another pharmacy's list is not this owner's");
  });
}
