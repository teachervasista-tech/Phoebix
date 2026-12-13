/// A branch's records as its own database would list them, rebuilt from the rows it pushed, and the figures the
/// owner app shows. The rows become records with the same phoebix_core functions the branch app's repositories
/// use, in the same order, and the figures come from the same phoebix_core code as the branch's dashboard: an
/// owner sees exactly the numbers the branch sees, as of its last push.
library;

import 'package:phoebix_core/compliance.dart';
import 'package:phoebix_core/figures.dart' as figures;
import 'package:phoebix_core/models.dart';
import 'package:phoebix_core/records.dart' as records;
import 'package:phoebix_core/rules.dart' as rules;
import 'package:phoebix_sync_protocol/sync_protocol.dart';

typedef Row = records.Row;

class Book {
  Book._(this.products, this.customers, this.sales, this.saleReturns, this.payments, this.purchases,
      this.distributors, this.store);

  /// From [rows] as HqStore.records gives them: {entity: {id: row}}.
  factory Book(Map<String, Map<String, Row>> rows) {
    List<Row> all(String entity) => [...?rows[entity]?.values];
    final batches = <String, List<Row>>{};
    for (final b in all(Entity.batch)) {
      batches.putIfAbsent('${b['product_id']}', () => []).add(records.batchRecord(b));
    }
    for (final list in batches.values) {
      list.sort(records.soonestBatchFirst);
    }
    return Book._(
      [for (final p in all(Entity.product)) records.productRecord(p, batches['${p['id']}'] ?? [])]
        ..sort(records.byName),
      [for (final c in all(Entity.customer)) records.customerRecord(c)!]..sort(records.byName),
      [for (final s in all(Entity.sale)) records.saleRecord(s)]..sort(records.newestSaleFirst),
      [for (final r in all(Entity.saleReturn)) records.saleReturnRecord(r)!],
      [for (final p in all(Entity.ledgerPayment)) records.ledgerRecord(p)!],
      [for (final p in all(Entity.purchase)) records.purchaseRecord(p)!],
      [for (final d in all(Entity.distributor)) records.distributorRecord(d)!]..sort(records.byName),
      rows[Entity.store]?['store'] ?? const {},
    );
  }

  final List<Row> products;
  final List<Row> customers;

  /// Newest first.
  final List<Row> sales;
  final List<Row> saleReturns;
  final List<Row> payments;
  final List<Row> purchases;
  final List<Row> distributors;

  /// The store profile: name, branch, address, GSTIN, drug licence.
  final Row store;

  (int, int, List<(Row, int)>) get dues => figures.dues(customers: customers, sales: sales,
      saleReturns: saleReturns, payments: payments, purchases: purchases, distributors: distributors);

  /// The branch's dashboard on [day], as reports.dashboard() gives it at the branch.
  Row dashboard(String day) => {
        ...figures.dashboardFigures(products: products, customers: customers, sales: sales, dues: dues, day: day),
        'licenceWarnings': licenceWarnings(StoreProfile.fromJson(store), on: day),
      };

  /// Sales from [start] to [end] (inclusive): bills, takings, items, takings by payment mode, refunds and
  /// takings per day.
  Row salesBetween(String start, String end) {
    bool within(Object? date) => '$date'.compareTo(start) >= 0 && '$date'.compareTo(end) <= 0;
    final live = figures.liveSales(sales).where((s) => within(s['date'])).toList();
    final payments = <String, int>{};
    final days = <String, int>{};
    for (final s in live) {
      payments['${s['payment']}'] = (payments['${s['payment']}'] ?? 0) + figures.sumOf([s], 'total');
      days['${s['date']}'] = (days['${s['date']}'] ?? 0) + figures.sumOf([s], 'total');
    }
    return {'count': live.length, 'total': figures.sumOf(live, 'total'), 'items': figures.sumOf(live, 'items'),
        'payments': payments, 'refunds': figures.sumOf(saleReturns.where((r) => within(r['date'])), 'total'),
        'days': days};
  }
}

/// How a product is matched across branches: by its central product when the branch linked it to one, else by
/// barcode when it has one, else by its name.
String productKey(Row product) {
  final central = '${product['centralId'] ?? ''}';
  if (central.isNotEmpty) return 'c:$central';
  final barcode = '${product['barcode'] ?? ''}'.trim();
  return barcode.isNotEmpty ? 'b:$barcode' : 'n:${'${product['name']}'.trim().toLowerCase()}';
}

/// [product]'s stock at one branch, for the stock-across-branches list.
Row stockAt(Row product, {required String day}) {
  final p = Product.fromJson(product);
  return {'stock': p.stock, 'low': rules.isLowStock(p),
      'expiring': p.batches.any((b) => b.stock > 0 && rules.isNearExpiry(b.expiry, on: day))};
}
