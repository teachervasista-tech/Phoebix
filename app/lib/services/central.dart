/// The head office's central product list at this branch. Each central product arrives as a command
/// (services/hq.dart) and [applyCentralProduct] takes it in: the branch's product is linked to it and takes its
/// details, and its price unless this branch keeps its own price (the product's 'Own price at this branch'). A
/// product this branch does not have is added with no stock. The link and the choice reach the head office with
/// the next push, so the owner sees each branch's price.
library;

import 'package:phoebix_sync_protocol/sync_protocol.dart' show CentralProduct;

import '../data/database.dart';
import 'core.dart';

/// Takes in the central product [data] (a [CentralProduct] command's data). Something it cannot use (no id, no
/// name, no prices) is passed over.
void applyCentralProduct(Repos r, Rec data) {
  final centralId = '${data[CentralProduct.id] ?? ''}';
  final name = '${data['name'] ?? ''}'.trim();
  final price = data['price'];
  final mrp = data['mrp'];
  if (centralId.isEmpty || name.isEmpty || price is! int || mrp is! int || price <= 0 || mrp <= 0) return;
  final barcode = '${data['barcode'] ?? ''}'.trim();
  final unitsPerPack = intOf(data['unitsPerPack'], 1).clamp(1, 1 << 30);
  final allowLoose = data['allowLoose'] == true && unitsPerPack > 1;
  final hint = data[CentralProduct.productId];
  final id = r.products.byCentral(centralId)?['id'] as String? ??
      r.products.linkable(productId: hint is String ? hint : null, barcode: barcode, name: name);
  // A barcode another of this branch's products carries stays with that product.
  final holder = barcode.isEmpty ? null : r.products.byBarcode(barcode);
  final barcodeFree = holder == null || holder['id'] == id;
  if (id == null) {
    r.products.add({
      for (final k in CentralProduct.details) k: data[k],
      'id': r.products.newId(), 'name': name, 'unitsPerPack': unitsPerPack, 'allowLoose': allowLoose,
      'barcode': barcodeFree ? barcode : '', 'centralId': centralId, 'emoji': '💊', 'tone': 'thumb-blue',
    });
    return;
  }
  r.products.applyCentral(id, centralId, {...data, 'name': name});
  if (barcode.isNotEmpty && barcodeFree) r.products.setBarcode(id, barcode);
  try {
    r.products.setPack(id, unitsPerPack, allowLoose);
  } on DataError {
    // Loose units are on hand, so the stock cannot be counted in the new pack size yet: this branch keeps its own
    // until the next change after they are sold.
  }
}
