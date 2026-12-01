/// Buying stock: distributors, purchase bills (typed or imported), returns to distributors, payments to them,
/// and barcode labels for what came in.
library;

import '../data/database.dart';
import '../domain/barcodes.dart';
import '../domain/models.dart';
import '../domain/money.dart';
import '../domain/rules.dart' as rules;
import '../domain/text.dart';
import '../domain/trade.dart' as trade;
import 'core.dart';
import 'csv.dart';

const maxImportBytes = 5 * 1024 * 1024;

/// Paise as a form would show the rupees: '32', '32.5', '32.05'.
String typedRupees(int paise) {
  final whole = paise ~/ 100;
  final fraction = (paise % 100).abs();
  if (fraction == 0) return '$whole';
  final cents = fraction.toString().padLeft(2, '0');
  return '$whole.${cents.endsWith('0') ? cents[0] : cents}';
}

String _maxDate(Iterable<Rec> rows) =>
    rows.map((r) => r['date']! as String).fold('', (latest, d) => d.compareTo(latest) > 0 ? d : latest);

class PurchaseService {
  PurchaseService(this.db, this.session);

  final Database db;
  final Session session;

  // ---- distributors ------------------------------------------------------------

  List<Rec> distributors() => db.read((r) => r.distributors.all());

  Rec addDistributor(Rec data) {
    session.requireUser();
    return db.write((r) {
      final clean = wrap(() => trade.validateDistributor(data,
          existingNames: [for (final d in r.distributors.all()) d['name']! as String]));
      if (clean.openingBalance != 0 && !session.isAdmin) {
        throw const ServiceError('Only an administrator can set an opening balance.');
      }
      return r.distributors.get(r.distributors.add(clean.toJson(), nowStamp()))!;
    });
  }

  Rec _summary(Repos r, Rec distributor) {
    final id = distributor['id'];
    final purchases = r.purchases.all().where((p) => p['distributorId'] == id).toList();
    final returns = r.purchaseReturns.all().where((x) => x['distributorId'] == id).toList();
    final payments = r.ledger.all('distributor').where((p) => p['partyId'] == id).toList();
    final live = purchases.where((p) => p['status'] != 'Cancelled').toList();
    return {'distributor': distributor,
        'balance': trade.distributorBalance(intOf(distributor['openingBalance']), live, payments),
        'creditNotes': trade.creditNoteBalance(returns, purchases), 'purchases': live.length,
        'purchased': live.fold<int>(0, (sum, p) => sum + intOf(p['total'])),
        'lastPurchase': _maxDate(live), 'lastPaid': _maxDate(payments)};
  }

  Rec distributorSummary(String distributorId) => db.read((r) {
        final d = r.distributors.get(distributorId);
        if (d == null) throw const ServiceError('Distributor not found.');
        return _summary(r, d);
      });

  List<Rec> summaries() => db.read((r) => [for (final d in r.distributors.all()) _summary(r, d)]);

  /// Money paid to a distributor against their bills (administrators).
  Rec payDistributor(String distributorId, Object? amount, Object? mode, [Object? note = '']) {
    final user = session.requireAdmin();
    final (paise, how, text) = wrap(() => trade.validatePayment(amount, mode, note));
    return db.write((r) {
      final d = r.distributors.get(distributorId);
      if (d == null) throw const ServiceError('Distributor not found.');
      final shift = r.shifts.openFor(user['id']! as int);
      r.ledger.add({'partyType': 'distributor', 'partyId': distributorId, 'partyName': d['name'], 'date': today(),
          'amount': paise, 'mode': how, 'note': text, 'shiftId': shift?['id'], 'createdBy': user['username'],
          'createdAt': nowStamp()});
      return _summary(r, d);
    });
  }

  List<Rec> distributorPayments() => db.read((r) => r.ledger.all('distributor'));

  // ---- purchase bills ---------------------------------------------------------------

  static trade.PurchaseLine _line(Repos r, Rec raw) {
    final product = r.products.get(raw['productId'] as String?);
    if (product == null) {
      final name = isTruthy(raw['name']) ? raw['name'] : 'a line';
      throw ServiceError("Choose the shop's product for '$name'.");
    }
    return wrap(() => trade.validatePurchaseLine(raw, product));
  }

  static trade.PurchaseTotals _totals(List<trade.PurchaseLine> lines, Rec request) => wrap(() => trade.purchaseTotals(
      lines, cashDiscountPct: request['cashDiscountPct'], extraDiscount: request['extraDiscount'],
      creditNote: request['creditNote']));

  /// Totals for a bill being typed; a line that is not valid yet raises its error.
  Rec preview(Rec request) {
    final lines = db.read((r) => [for (final raw in records(request['lines'])) _line(r, raw)]);
    return _totals(lines, request).toJson();
  }

  /// Save a distributor's bill: stock goes into its batches, and changed prices are updated.
  Rec save(Rec request) {
    final user = session.requireUser();
    final invoiceNo = wrap(() => cleanText(request['invoiceNo'], 'Invoice number', 40));
    if (invoiceNo.isEmpty) throw const ServiceError("Enter the distributor's invoice number.");
    final on = wrap(() => rules.validateBillDate(isTruthy(request['date']) ? request['date'] : today()));
    final payment = isTruthy(request['payment']) ? request['payment']! as String : 'Credit';
    if (!trade.purchasePayments.contains(payment)) throw const ServiceError('Payment must be Credit or Cash.');
    if (records(request['lines']).isEmpty) throw const ServiceError('Add at least one item to the purchase.');
    return db.write((r) {
      final distributor = r.distributors.get(request['distributorId'] as String?);
      if (distributor == null) throw const ServiceError('Choose the distributor.');
      final distributorId = distributor['id']! as String;
      if (r.purchases.findInvoice(distributorId, invoiceNo) != null) {
        throw ServiceError('Invoice $invoiceNo from ${distributor['name']} is already entered.');
      }
      final totals = _totals([for (final raw in records(request['lines'])) _line(r, raw)], request);
      if (totals.total <= 0) throw const ServiceError('The purchase total must be greater than zero.');
      final credit = intOf(_summary(r, distributor)['creditNotes']);
      if (totals.creditNote > credit) {
        throw ServiceError('${distributor['name']} has only ${inr(credit)} of credit notes.');
      }
      final stored = <Rec>[];
      for (final lt in totals.lines) {
        final line = lt.line;
        final product = Product.fromJson(r.products.get(line.productId)!);
        if (line.price != product.price || line.mrp != product.mrp) {
          if (user['role'] != 'admin') {
            throw ServiceError("${product.name}: price/MRP differ from the shop's (${typedRupees(product.price)}/"
                '${typedRupees(product.mrp)}). Only an administrator can change prices; ask one to save this bill.');
          }
          r.products.setPrices(product.id, line.price, line.mrp);
        }
        final perPack = product.packSize;
        final units = (line.qty + line.free) * perPack;
        final rate = lt.landed;
        final match = product.batches.where((b) => b.batch == line.batch).firstOrNull;
        if (match != null && match.expiry != line.expiry && match.stock > 0) {
          throw ServiceError('${product.name}: batch ${line.batch} is in stock with expiry ${match.expiry}, '
              'not ${line.expiry}.');
        }
        String batchId;
        if (match != null && match.expiry == line.expiry) {
          r.products.incrementBatch(match.id, units);
          r.products.setBatchSource(match.id, rate, distributorId);
          batchId = match.id;
        } else {
          batchId = r.products.nextBatchId(product.id);
          r.products.addBatch(batchId, product.id, line.batch, line.expiry, units, purchaseRate: rate,
              distributorId: distributorId);
        }
        stored.add({...lt.toJson(), if (line.gst != product.gst) 'shopGst': product.gst, 'batchId': batchId,
            'units': units, 'unitsPerPack': perPack, 'landedRate': rate});
      }
      final seq = r.purchases.nextSeq();
      final record = <String, Object?>{'id': 'PUR-$seq', 'seq': seq, 'distributorId': distributorId,
          'distributorName': distributor['name'], 'invoiceNo': invoiceNo, 'date': on, 'payment': payment,
          'status': payment == 'Credit' ? 'Credit' : 'Paid', 'total': totals.total, 'creditUsed': totals.creditNote,
          'lines': stored, 'totals': totals.summary(), 'createdBy': user['username'], 'createdAt': nowStamp()};
      r.purchases.add(record);
      return r.purchases.get('PUR-$seq')!;
    });
  }

  List<Rec> purchases() => db.read((r) => r.purchases.all());

  Rec purchase(String purchaseId) {
    final found = db.read((r) => r.purchases.get(purchaseId));
    if (found == null) throw const ServiceError('Purchase not found.');
    return found;
  }

  /// Undo a wrongly entered bill (administrators), if none of its stock has been sold or returned.
  Rec cancel(String purchaseId) {
    final user = session.requireAdmin();
    return db.write((r) {
      final purchase = r.purchases.get(purchaseId);
      if (purchase == null) throw const ServiceError('Purchase not found.');
      if (purchase['status'] == 'Cancelled') throw const ServiceError('This purchase is already cancelled.');
      for (final line in records(purchase['lines'])) {
        if (!r.products.decrementBatch(line['batchId']! as String, intOf(line['units']))) {
          throw ServiceError('Part of ${line['name']} batch ${line['batch']} has been sold or returned, so this '
              'purchase cannot be cancelled. Use a purchase return instead.');
        }
      }
      r.purchases.cancel(purchaseId, user['username']! as String);
      return r.purchases.get(purchaseId)!;
    });
  }

  // ---- importing a distributor's soft-copy bill ----------------------------------------

  /// A bill file's table: {headers, rows}. The header row is the first of the top 15 rows that looks like one.
  static Rec readBillData(String? filename, List<int>? data) {
    if (data == null) throw const ServiceError('The bill file could not be read.');
    if (data.length > maxImportBytes) throw const ServiceError('This file is too large to be a bill (over 5 MB).');
    final name = (filename ?? '').toLowerCase();
    final dot = name.lastIndexOf('.');
    final suffix = dot < 0 ? '' : name.substring(dot);
    List<List<String>> table;
    if (const ['.csv', '.txt', '.tsv'].contains(suffix)) {
      table = parseCsv(decodeText(data));
    } else if (const ['.xlsx', '.xlsm'].contains(suffix)) {
      throw const ServiceError('To import an Excel bill, save it as CSV first (File → Save As → CSV).');
    } else {
      throw const ServiceError("Choose a CSV file (or Excel .xlsx) exported from the distributor's bill.");
    }
    table = table.where((row) => row.any((c) => c.trim().isNotEmpty)).toList();
    if (table.length < 2) throw const ServiceError('The file has no item rows.');
    var headerAt = 0;
    for (var i = 0; i < table.length && i < 15; i++) {
      if (trade.guessMapping(table[i]).length >= 3) {
        headerAt = i;
        break;
      }
    }
    return {'headers': [for (final h in table[headerAt]) h.trim()], 'rows': table.sublist(headerAt + 1)};
  }

  /// The file's rows as purchase lines, matched to the shop's products where possible.
  List<Rec> importLines(Rec table, Map<String, int> mapping) {
    session.requireUser();
    if (!mapping.containsKey('name') && !mapping.containsKey('barcode')) {
      throw const ServiceError('Map at least the product name (or barcode) column.');
    }
    final products = db.read((r) => r.products.all());
    final rows = [for (final row in (table['rows'] as List?) ?? const <Object?>[]) if (row is List) row.cast<Object?>()];
    return [
      for (final raw in trade.rowsFromTable(rows, mapping))
        () {
          final product = trade.matchProduct(products, raw['name'] as String?, raw['barcode'] as String?, normalizeBarcode);
          raw['productId'] = product?['id'];
          raw['matched'] = product?['name'] ?? '';
          if (product != null) {
            final p = Product.fromJson(product);
            if (!isTruthy(raw['mrp'])) raw['mrp'] = typedRupees(p.mrp);
            raw['price'] = typedRupees(p.price);
            if (!isTruthy(raw['gst'])) raw['gst'] = '${p.gst}';
          }
          return raw;
        }(),
    ];
  }

  // ---- returns to the distributor -----------------------------------------------------

  /// Batches with stock that are expired or expiring soon: what is usually sent back.
  List<Rec> returnCandidates() {
    final (products, distributors) =
        db.read((r) => (r.products.all(), {for (final d in r.distributors.all()) d['id']: d['name']}));
    final rows = <Rec>[];
    for (final row in products) {
      final p = Product.fromJson(row);
      for (final b in p.batches) {
        if (b.stock > 0 && rules.isNearExpiry(b.expiry)) {
          rows.add({'productId': p.id, 'name': p.name, 'batchId': b.id, 'batch': b.batch, 'expiry': b.expiry,
              'stock': b.stock, 'unitsPerPack': p.packSize, 'stockText': rules.formatStock(b.stock, p.packSize),
              'expired': rules.isExpired(b.expiry), 'rate': b.purchaseRate, 'distributorId': b.distributorId,
              'distributor': distributors[b.distributorId] ?? ''});
        }
      }
    }
    return rows..sort((a, b) => (a['expiry']! as String).compareTo(b['expiry']! as String));
  }

  /// Goods sent back: items = [{batchId, units (base units), rate? (rupees per pack; defaults to the batch cost)}].
  Rec returnToDistributor(String distributorId, List<Rec> items, {String reason = 'Expiry'}) {
    final user = session.requireUser();
    if (!trade.returnReasons.contains(reason)) throw const ServiceError('Choose a reason for the return.');
    if (items.isEmpty) throw const ServiceError('Choose at least one batch to return.');
    return db.write((r) {
      final distributor = r.distributors.get(distributorId);
      if (distributor == null) throw const ServiceError('Choose the distributor.');
      final lines = <Rec>[];
      var total = 0;
      for (final item in items) {
        final batch = r.products.batch(item['batchId'] as String?);
        if (batch == null) throw const ServiceError('A selected batch no longer exists.');
        final product = Product.fromJson(r.products.get(batch['productId']! as String)!);
        int units, rate;
        try {
          units = isTruthy(item['units']) ? wholeNumber(item['units']) : 0;
          final typed = item['rate'];
          rate = typed == null || typed == '' ? intOf(batch['purchaseRate']) : paiseFromRupees(typed);
        } on FormatException {
          throw const ServiceError('Quantities and rates must be numbers.');
        }
        if (units < 1) throw ServiceError('${product.name}: enter a quantity to return.');
        if (rate < 0) throw ServiceError('${product.name}: rate cannot be negative.');
        if (!r.products.decrementBatch(batch['id']! as String, units)) {
          throw ServiceError('Only ${rules.formatStock(intOf(batch['stock']), product.packSize)} of ${product.name} '
              'batch ${batch['batch']} in stock.');
        }
        final (taxable, tax) = trade.returnValue(units, product.packSize, rate, product.gst);
        total += taxable + tax;
        lines.add({'productId': product.id, 'name': product.name, 'batchId': batch['id'], 'batch': batch['batch'],
            'expiry': batch['expiry'], 'units': units, 'unitsPerPack': product.packSize, 'rate': rate,
            'gst': product.gst, 'taxable': taxable, 'tax': tax, 'hsn': product.hsn});
      }
      final seq = r.purchaseReturns.nextSeq();
      r.purchaseReturns.add({'id': 'PR-$seq', 'seq': seq, 'distributorId': distributorId,
          'distributorName': distributor['name'], 'date': today(), 'reason': reason, 'total': total, 'lines': lines,
          'createdBy': user['username'], 'createdAt': nowStamp()});
      return r.purchaseReturns.get('PR-$seq')!;
    });
  }

  List<Rec> returns() => db.read((r) => r.purchaseReturns.all());

  // ---- barcode labels -------------------------------------------------------------------

  /// One label per pack received; products without a barcode get an in-store code first.
  List<Rec> labelsForPurchase(String purchaseId, {bool assign = true}) {
    final found = purchase(purchaseId);
    final lines = records(found['lines']);
    if (assign) assignBarcodes({for (final l in lines) l['productId']! as String});
    final products = db.read((r) => {for (final p in r.products.all()) p['id']: p});
    return [
      for (final l in lines)
        if (products.containsKey(l['productId']))
          {'name': l['name'], 'barcode': products[l['productId']]!['barcode'], 'batch': l['batch'],
              'expiry': l['expiry'], 'mrp': l['mrp'], 'copies': intOf(l['qty']) + intOf(l['free'])},
    ];
  }

  List<Rec> labelsForProducts(List<String> productIds, {int copies = 1}) {
    assignBarcodes(productIds.toSet());
    final products = db.read((r) => [for (final id in productIds) r.products.get(id)]);
    return [
      for (final p in products)
        if (p != null)
          {'name': p['name'], 'barcode': p['barcode'], 'batch': p['batch'], 'expiry': p['expiry'], 'mrp': p['mrp'],
              'copies': copies},
    ];
  }

  /// Give each listed product without a barcode an in-store EAN-13 (prefix 2). Returns how many were given.
  int assignBarcodes(Set<String> productIds) {
    session.requireUser();
    return db.write((r) {
      final taken = r.products.barcodes();
      var n = intOf(r.settings.get('internalBarcode', {'next': 1})['next'], 1);
      var given = 0;
      for (final id in productIds.toList()..sort()) {
        final product = r.products.get(id);
        if (product == null || (product['barcode']! as String).isNotEmpty) continue;
        var code = normalizeBarcode(internalEan13(n));
        while (taken.contains(code)) {
          n++;
          code = normalizeBarcode(internalEan13(n));
        }
        r.products.setBarcode(id, code);
        taken.add(code);
        n++;
        given++;
      }
      r.settings.put('internalBarcode', {'next': n});
      return given;
    });
  }
}
