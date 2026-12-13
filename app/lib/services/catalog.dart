/// Inventory, customers, store settings and the loyalty programme.
library;

import '../data/database.dart';
import 'package:phoebix_core/barcodes.dart';
import 'package:phoebix_core/figures.dart' as figures;
import 'package:phoebix_core/models.dart';
import 'package:phoebix_core/money.dart';
import 'package:phoebix_core/rules.dart' as rules;
import 'package:phoebix_core/text.dart';
import 'package:phoebix_core/trade.dart' as trade;
import 'core.dart';

final defaultStore = const StoreProfile().toJson();
final defaultBank = const BankDetails().toJson();
final defaultRules = const LoyaltyRules().toJson();

class SettingsService {
  SettingsService(this.db, this.session);

  final Database db;
  final Session session;

  /// The store profile; one saved before licences were kept by form shows its number as a Form 20.
  Rec store() => db.read((r) {
        final stored = r.settings.get('store', defaultStore);
        return {...stored, ...StoreProfile.fromJson(stored).toJson()};
      });
  Rec bank() => db.read((r) => r.settings.get('bank', defaultBank));
  Rec loyaltyRules() => db.read((r) => r.settings.get('rules', defaultRules));

  Rec saveStore(Rec data) {
    session.requireAdmin();
    final store = wrap(() => rules.validateStore(data)).toJson();
    db.write((r) => r.settings.put('store', store));
    return store;
  }

  Rec saveBank(Rec data) {
    session.requireAdmin();
    final bank = wrap(() => rules.validateBank(data)).toJson();
    db.write((r) => r.settings.put('bank', bank));
    return bank;
  }
}

/// A product record without the fields that come from its batches.
Rec _productRow(Product p) => p.toJson()..removeWhere((k, _) => const {'batches', 'stock', 'batch', 'expiry'}.contains(k));

class InventoryService {
  InventoryService(this.db, this.session);

  final Database db;
  final Session session;

  List<Rec> products() => db.read((r) => r.products.all());

  static void _checkBarcodeFree(Repos r, String barcode, [String? productId]) {
    if (barcode.isEmpty) return;
    final owner = r.products.byBarcode(barcode);
    if (owner != null && owner['id'] != productId) {
      throw ServiceError('Barcode $barcode already belongs to ${owner['name']}.');
    }
  }

  /// A new product from the form (prices typed in rupees, opening stock in packs).
  Rec addProduct(Rec data) {
    session.requireUser();
    final clean = wrap(() => rules.validateProduct(data));
    return db.write((r) {
      _checkBarcodeFree(r, clean.product.barcode);
      final id = r.products.newId();
      r.products.add({..._productRow(clean.product), 'id': id});
      if (clean.stock > 0) r.products.addBatch('$id-batch-1', id, clean.batch, clean.expiry, clean.stock);
      return r.products.get(id)!;
    });
  }

  /// Edit a product's details, prices, barcode and pack size (administrators). A product of the head office's
  /// central list takes the head office's price unless [data]'s localPrice ('Yes') says this branch keeps its own.
  Rec updateProduct(String productId, Rec data) {
    session.requireAdmin();
    final clean = wrap(() => rules.validateProduct({...data, 'stock': 0}));
    return db.write((r) {
      final current = r.products.get(productId);
      if (current == null) throw const ServiceError('Product not found.');
      final central = '${current['centralId'] ?? ''}'.isNotEmpty;
      final local = data.containsKey('localPrice')
          ? data['localPrice'] == 'Yes' || data['localPrice'] == true
          : current['localPrice'] == true;
      if (central && !local && (clean.product.price != current['price'] || clean.product.mrp != current['mrp'])) {
        throw ServiceError(_headOfficePrice(clean.product.name));
      }
      _checkBarcodeFree(r, clean.product.barcode, productId);
      r.products.updateDetails(productId, _productRow(clean.product));
      wrap(() => r.products.setPack(productId, clean.product.unitsPerPack, clean.product.allowLoose));
      if (central) r.products.setLocalPrice(productId, local);
      return r.products.get(productId)!;
    });
  }

  static String _headOfficePrice(String name) => "$name's price comes from the head office. To set this branch's own "
      'price, choose Yes for Own price at this branch.';

  /// Stock received: [quantity] packs plus [loose] single units. A typed price or MRP (per pack, rupees) that
  /// differs from the product's changes it, which only an administrator may do.
  Rec receiveStock(String productId, Object? batch, Object? expiry, Object? quantity,
      {Object? loose = 0, Object? price, Object? mrp}) {
    final user = session.requireUser();
    return db.write((r) {
      final found = r.products.get(productId);
      if (found == null) throw const ServiceError('Product not found.');
      final product = Product.fromJson(found);
      final (batchName, units) = wrap(() => rules.validateReceive(batch, expiry, quantity, records(found['batches']),
          unitsPerPack: product.packSize, loose: loose));
      final typedPrice = price != null && price != '';
      final typedMrp = mrp != null && mrp != '';
      if (typedPrice || typedMrp) {
        final (newPrice, newMrp) = wrap(() => rules.validatePrices(typedPrice ? price : rupees(product.price),
            typedMrp ? mrp : rupees(product.mrp)));
        if (newPrice != product.price || newMrp != product.mrp) {
          if (user['role'] != 'admin') {
            throw const ServiceError('Only an administrator can change prices. Leave price and MRP as they are.');
          }
          if ('${found['centralId'] ?? ''}'.isNotEmpty && found['localPrice'] != true) {
            throw ServiceError('${_headOfficePrice(product.name)} Edit the product to do that.');
          }
          r.products.setPrices(productId, newPrice, newMrp);
        }
      }
      final match = product.batches.where((b) => b.batch == batchName && b.expiry == expiry).firstOrNull;
      if (match != null) {
        r.products.setBatchStock(match.id, match.stock + units);
      } else {
        r.products.addBatch(r.products.nextBatchId(productId), productId, batchName, expiry! as String, units);
      }
      return r.products.get(productId)!;
    });
  }

  /// A scan decoded and matched: {code, batch, expiry, raw, product (or null)}.
  Rec lookupScan(String? raw) {
    session.requireUser();
    final scan = wrap(() => parseScan(raw));
    if (scan.code.isEmpty) throw const ServiceError('Nothing was scanned.');
    return {...scan.toJson(), 'product': db.read((r) => r.products.byBarcode(scan.code))};
  }

  /// Attach a scanned barcode to a product that has none (only administrators may replace one).
  Rec linkBarcode(String productId, String? barcode) {
    session.requireUser();
    final code = wrap(() => normalizeBarcode(barcode));
    if (code.isEmpty) throw const ServiceError('Scan or type a barcode.');
    return db.write((r) {
      final product = r.products.get(productId);
      if (product == null) throw const ServiceError('Product not found.');
      final current = product['barcode']! as String;
      if (current.isNotEmpty && current != code && !session.isAdmin) {
        throw ServiceError('${product['name']} already has barcode $current; only an administrator can replace it.');
      }
      _checkBarcodeFree(r, code, productId);
      r.products.setBarcode(productId, code);
      return r.products.get(productId)!;
    });
  }

  /// How many units (tablets) a pack (strip) holds, and whether loose sale is allowed.
  Rec setPack(String productId, Object? unitsPerPack, Object? allowLoose) {
    session.requireAdmin();
    final units = wrap(() => rules.parseUnitsPerPack(unitsPerPack));
    final loose = truthy(allowLoose) && units > 1;
    return db.write((r) {
      wrap(() => r.products.setPack(productId, units, loose));
      return r.products.get(productId)!;
    });
  }

  /// Everything the counter needs about one medicine: details, batches with their distributors, and what
  /// was paid for it.
  Rec medicineInfo(String productId) {
    final (found, distributors, purchases) = db.read((r) {
      final product = r.products.get(productId);
      if (product == null) throw const ServiceError('Product not found.');
      return (product, {for (final d in r.distributors.all()) d['id']: d['name']}, r.purchases.all());
    });
    final history = <Rec>[];
    for (final p in purchases) {
      if (p['status'] == 'Cancelled') continue;
      for (final line in records(p['lines'])) {
        if (line['productId'] == productId) {
          history.add({'date': p['date'], 'distributor': p['distributorName'], 'invoiceNo': p['invoiceNo'],
              'batch': line['batch'], 'qty': line['qty'], 'free': line['free'], 'rate': line['rate'],
              'disc': line['disc'], 'landedRate': line['landedRate'], 'mrp': line['mrp']});
        }
      }
    }
    for (final b in records(found['batches'])) {
      b['distributor'] = distributors[b['distributorId']] ?? '';
    }
    final product = Product.fromJson(found);
    final perPack = product.packSize;
    double? margin;
    if (history.isNotEmpty && product.price > 0) {
      final last = intOf(history.first['landedRate']);
      margin = ((product.price - last) * 1000 / product.price).round() / 10;
    }
    return {'product': found, 'history': history, 'stockText': rules.formatStock(product.stock, perPack),
        'packs': product.stock / perPack, 'margin': margin,
        'belowMin': product.minStock > 0 && product.stock < product.minStock * perPack,
        'aboveMax': product.maxStock > 0 && product.stock > product.maxStock * perPack};
  }

  /// Reorder level, minimum and maximum stock (packs) and the largest discount allowed (%).
  Rec setLimits(String productId, Object? reorder, Object? minStock, Object? maxStock, Object? maxDiscount) {
    session.requireAdmin();
    int re, low, high, disc;
    try {
      re = isTruthy(reorder) ? wholeNumber(reorder) : 0;
      low = isTruthy(minStock) ? wholeNumber(minStock) : 0;
      high = isTruthy(maxStock) ? wholeNumber(maxStock) : 0;
      disc = maxDiscount == null || maxDiscount == '' ? 10000 : decimalNumber(maxDiscount).times(100).roundHalfUp();
    } on FormatException {
      throw const ServiceError('Stock levels must be whole numbers and the discount a number.');
    }
    if (re < 0 || low < 0 || high < 0) throw const ServiceError('Stock levels cannot be negative.');
    if (high > 0 && low > high) throw const ServiceError('Minimum stock cannot be more than maximum stock.');
    if (disc < 0 || disc > 10000) throw const ServiceError('Maximum discount must be between 0 and 100 percent.');
    return db.write((r) {
      if (r.products.get(productId) == null) throw const ServiceError('Product not found.');
      r.products.setLimits(productId, re, low, high, disc);
      return r.products.get(productId)!;
    });
  }

  /// In-stock products with the same composition (salt and strength), cheapest per unit first.
  List<Rec> substitutes(String productId) {
    final all = products();
    final product = all.where((p) => p['id'] == productId).firstOrNull;
    if (product == null) throw const ServiceError('Product not found.');
    final key = trade.compositionKey(product['composition'] as String?);
    if (key.isEmpty) throw ServiceError('Add the composition (salt) of ${product['name']} to see its substitutes.');
    final found = all
        .where((p) => p['id'] != productId && trade.compositionKey(p['composition'] as String?) == key)
        .map(Product.fromJson)
        .toList()
      ..sort((a, b) {
        final stock = (a.stock <= 0 ? 1 : 0).compareTo(b.stock <= 0 ? 1 : 0);
        if (stock != 0) return stock;
        return (a.price * b.packSize).compareTo(b.price * a.packSize); // price per unit, without rounding
      });
    final byId = {for (final p in all) p['id']: p};
    return [for (final p in found) byId[p.id]!];
  }

  List<String> manufacturers() => db.read((r) => r.products.manufacturers());

  /// Earliest-expiry unexpired batch that can supply one more [unit] beyond what the cart holds.
  static Rec? pickBatch(Rec product, Map<String, int> reserved, [String unit = 'pack']) {
    final p = Product.fromJson(product);
    return rules.availableBatch(p, reserved, need: rules.baseQty(p, unit, 1))?.toJson();
  }

  /// [(batch, qty)] covering [count] packs or loose units, earliest expiry first; null when stock is short.
  static List<(Rec, int)>? allocate(Rec product, Map<String, int> reserved, String unit, int count) =>
      rules.allocate(Product.fromJson(product), reserved, unit, count)?.map((e) => (e.$1.toJson(), e.$2)).toList();

  /// (sellable base units, whole packs obtainable) after what the cart already holds.
  static (int, int) freeUnits(Rec product, Map<String, int> reserved) =>
      rules.freeUnits(Product.fromJson(product), reserved);

  static List<Rec> alerts(List<Rec> products) => figures.stockAlerts(products);

  static String alertNote(Rec product) => figures.alertNote(product);
}

class CustomerService {
  CustomerService(this.db, this.session);

  final Database db;
  final Session session;

  List<Rec> list() => db.read((r) => r.customers.all());

  Rec add(Rec data) {
    session.requireUser();
    return db.write((r) {
      final clean = wrap(() => rules.validateCustomer(data, existingPhones: r.customers.phones()));
      final id = r.customers.newId();
      r.customers.add({...clean.toJson(), 'id': id, 'points': 0, 'tier': 'Member', 'spent': 0, 'visits': 0,
          'joined': today()});
      return r.customers.get(id)!;
    });
  }

  /// Corrects a customer's contact details, such as the address a Schedule H1 bill needs. Bills already made
  /// keep the name they were made under.
  Rec update(String customerId, Rec data) {
    session.requireUser();
    return db.write((r) {
      if (r.customers.get(customerId) == null) throw const ServiceError('Customer not found.');
      final others = [for (final c in r.customers.all()) if (c['id'] != customerId) c['phone']! as String];
      final clean = wrap(() => rules.validateCustomer(data, existingPhones: others));
      r.customers.updateDetails(customerId, clean.toJson());
      return r.customers.get(customerId)!;
    });
  }

  Rec adjustPoints(String customerId, int delta) {
    session.requireAdmin();
    return db.write((r) {
      final c = r.customers.get(customerId);
      if (c == null) throw const ServiceError('Customer not found.');
      final points = intOf(c['points']) + delta;
      if (points < 0) throw const ServiceError('Points cannot go below zero.');
      r.customers.updateLoyalty(customerId, points, intOf(c['spent']), intOf(c['visits']), c['tier']! as String);
      return r.customers.get(customerId)!;
    });
  }
}

class LoyaltyService {
  LoyaltyService(this.db, this.session);

  final Database db;
  final Session session;

  Rec loyaltyRules() => db.read((r) => r.settings.get('rules', defaultRules));

  Rec saveRules(Rec data) {
    session.requireAdmin();
    final clean = wrap(() => rules.validateRules(data));
    return db.write((r) {
      final current = r.settings.get('rules', defaultRules);
      r.settings.put('rules', {...current, 'pointsPerRupee': clean.pointsPerRupee, 'earnPer': clean.earnPer,
          'redeemMaxPercent': clean.redeemMaxPercent});
      return r.settings.get('rules', defaultRules);
    });
  }

  Rec toggleRule(String key) {
    session.requireAdmin();
    if (!const {'birthday', 'wellness', 'refill'}.contains(key)) throw const ServiceError('Unknown reward rule.');
    return db.write((r) {
      final current = r.settings.get('rules', defaultRules);
      current[key] = current[key] != true;
      r.settings.put('rules', current);
      return current;
    });
  }

  List<Rec> offers() => db.read((r) => r.offers.all());

  List<Rec> usableOffers() {
    final on = today();
    return offers().where((o) => o['enabled'] == true && (o['end']! as String).compareTo(on) >= 0).toList();
  }

  /// A new offer as typed: a percentage or rupees off the bill, until [end].
  void addOffer(Object? name, Object? discount, Object? kind, Object? end) {
    session.requireAdmin();
    final offer = wrap(() => rules.validateOffer(name, discount, kind, end));
    db.write((r) => r.offers.add('o${randomHex(8)}', offer.name, offer.discount.value, offer.discount.kind, offer.end));
  }

  void toggleOffer(String offerId) {
    session.requireAdmin();
    db.write((r) {
      final offer = r.offers.get(offerId);
      if (offer == null) throw const ServiceError('Offer not found.');
      r.offers.setEnabled(offerId, offer['enabled'] != true);
    });
  }

  void deleteOffer(String offerId) {
    session.requireAdmin();
    db.write((r) => r.offers.delete(offerId));
  }

  Rec stats() {
    final (sales, customers) = db.read((r) => (r.sales.all(), r.customers.all()));
    final month = today().substring(0, 7);
    final thisMonth = sales.where((s) => (s['date']! as String).startsWith(month));
    final buyers = {for (final s in sales) if (s['customerId'] != null) s['customerId']};
    return {
      'earned': thisMonth.fold<int>(0, (sum, s) => sum + intOf(s['earned'])),
      'redeemed': thisMonth.fold<int>(0, (sum, s) => sum + intOf(s['redeemed'])),
      'memberVisitPercent': customers.isEmpty ? 0 : (100 * buyers.length / customers.length).round(),
      'members': customers.where((c) => intOf(c['visits']) > 0).length,
      'customers': customers.length,
    };
  }
}
