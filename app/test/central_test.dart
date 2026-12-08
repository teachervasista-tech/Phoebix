// The central product list: the owner fills it from Main at the head office (the real server, in memory); both
// branches link their own products to it; a price change reaches Main, while KPHB keeps its own price until it
// stops, when it is set back to the head office's.
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/services/container.dart';
import 'package:phoebix/services/core.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_hq_server/store.dart';

import 'transfer_test.dart' show Chain;

/// The product form for [p] as the branch app's form fills it, with [changes].
Map<String, Object?> formOf(Json p, [Map<String, Object?> changes = const {}]) => {
      for (final k in ['name', 'brand', 'manufacturer', 'composition', 'barcode', 'category', 'hsn']) k: p.str(k),
      'unitsPerPack': '${p.integer('unitsPerPack', 1)}', 'allowLoose': p.flag('allowLoose') ? 'Yes' : 'No',
      'price': (p.integer('price') / 100).toStringAsFixed(2), 'mrp': (p.integer('mrp') / 100).toStringAsFixed(2),
      'gst': '${p.integer('gst')}', 'reorder': '${p.integer('reorder')}', ...changes,
    };

void main() {
  test('both branches link to the list filled from Main; a new price reaches Main, KPHB keeps its own until it '
      'lets go', () async {
    final chain = await Chain.make();
    final count = chain.main.inventory.products().length;
    expect(chain.hq.store.importCentralProducts(chain.owner, chain.id('Main')), {'added': count, 'skipped': 0});
    await chain.main.hq.pushPending();
    await chain.kphb.hq.pushPending();
    for (final svc in [chain.main, chain.kphb]) {
      final linked = svc.inventory.products();
      expect(linked, hasLength(count), reason: 'the same sample shop: every product matched, none added');
      expect(linked.where((p) => '${p['centralId']}'.isEmpty), isEmpty);
    }
    await chain.main.hq.pushPending();
    await chain.kphb.hq.pushPending();
    final central = chain.hq.store.centralProduct(chain.owner, 'CP-0001');
    expect(central['product'], allOf(containsPair('linked', 2), containsPair('otherPrice', 0)));

    // KPHB keeps its own price for it; changing the price without saying so is refused.
    Json at(Services svc) => svc.inventory.products().firstWhere((p) => p['centralId'] == 'CP-0001');
    final kphbProduct = at(chain.kphb);
    final own = kphbProduct.integer('mrp');
    expect(() => chain.kphb.inventory.updateProduct(kphbProduct.str('id'),
        formOf(kphbProduct, {'price': (own / 100).toStringAsFixed(2)})), throwsA(isA<ServiceError>()));
    chain.kphb.inventory.updateProduct(kphbProduct.str('id'),
        formOf(kphbProduct, {'price': (own / 100).toStringAsFixed(2), 'localPrice': 'Yes'}));
    await chain.kphb.hq.pushPending();

    // The owner lowers the price and renames it.
    final p = (central['product']! as Map).cast<String, Object?>();
    final lower = (p['price']! as int) - 100;
    chain.hq.store.saveCentralProduct(chain.owner, 'CP-0001',
        formOf(p, {'name': '${p['name']} (new)', 'price': (lower / 100).toStringAsFixed(2)}));
    await chain.main.hq.pushPending();
    await chain.kphb.hq.pushPending();
    expect(at(chain.main), allOf(containsPair('price', lower), containsPair('name', '${p['name']} (new)')));
    expect(at(chain.kphb), allOf(containsPair('price', own), containsPair('name', '${p['name']} (new)'),
        containsPair('localPrice', true)), reason: 'its own price, the head office details');
    expect(() => chain.main.inventory.receiveStock(at(chain.main).str('id'), 'NEW1', '2030-01-01', 1,
        price: ((lower + 50) / 100).toStringAsFixed(2)), throwsA(isA<ServiceError>()), reason: "the head office's price");
    await chain.main.hq.pushPending();
    await chain.kphb.hq.pushPending();
    expect(chain.hq.store.centralProduct(chain.owner, 'CP-0001')['product'],
        allOf(containsPair('ownPrice', 1), containsPair('otherPrice', 1)));

    // KPHB lets go of its own price: its next exchange with the head office sets the head office's back.
    chain.kphb.inventory.updateProduct(at(chain.kphb).str('id'), formOf(at(chain.kphb), {'localPrice': 'No'}));
    await chain.kphb.hq.pushPending();
    expect(at(chain.kphb), allOf(containsPair('price', lower), containsPair('localPrice', false)));

    // A product only the head office has reaches both branches with no stock.
    chain.hq.store.saveCentralProduct(chain.owner, null, formOf({
      'name': 'Zincovit Syrup', 'category': 'Syrups', 'hsn': '3004', 'unitsPerPack': 1, 'price': 11000, 'mrp': 12500,
      'gst': 12,
    }));
    for (final svc in [chain.main, chain.kphb]) {
      await svc.hq.pushPending();
      final added = svc.inventory.products().firstWhere((p) => p['name'] == 'Zincovit Syrup');
      expect(added, allOf(containsPair('stock', 0), containsPair('price', 11000), containsPair('centralId', isNotEmpty)));
    }
    expect(chain.hq.store.commandsFor(Branch(chain.id('KPHB'), chain.hq.org, 'KPHB')), isEmpty,
        reason: 'everything was taken in');
  });
}
