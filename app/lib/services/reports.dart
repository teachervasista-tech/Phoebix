/// Dashboard, reports (sales, purchases, returns, stock, GST, payments, profit) and CSV exports.
library;

import '../data/database.dart';
import 'package:phoebix_core/exact.dart';
import 'package:phoebix_core/models.dart';
import 'package:phoebix_core/rules.dart' as rules;
import 'package:phoebix_core/text.dart';
import 'package:phoebix_core/trade.dart' as trade;
import 'billing.dart';
import 'catalog.dart';
import 'core.dart';
import 'csv.dart';

bool _inRange(String day, String? start, String? end) =>
    (start == null || start.isEmpty || day.compareTo(start) >= 0) && (end == null || end.isEmpty || day.compareTo(end) <= 0);

List<Rec> _live(List<Rec> sales) => sales.where((s) => s['status'] != 'Cancelled').toList();

int _sum(Iterable<Rec> rows, String key) => rows.fold<int>(0, (total, row) => total + intOf(row[key]));

/// Rupees with 2 decimals for CSV files people open in Excel.
String _csvMoney(Object? paise) => (intOf(paise) / 100).toStringAsFixed(2);

class ReportService {
  ReportService(this.db, this.session, {this.backupWarning});

  final Database db;
  final Session session;

  /// The backup service's warning for the dashboard (null when backups are fine or not set up).
  final String? Function()? backupWarning;

  /// (customers owe the shop, shop owes distributors, [(distributor, balance)]) in paise.
  (int, int, List<(Rec, int)>) _dues(Repos r) {
    final sales = r.sales.all();
    final returns = r.saleReturns.all();
    final payments = r.ledger.all();
    var receivable = 0;
    for (final c in r.customers.all()) {
      final balance = trade.customerBalance(sales.where((s) => s['customerId'] == c['id']).toList(),
          returns.where((x) => x['customerId'] == c['id']).toList(),
          payments.where((p) => p['partyType'] == 'customer' && p['partyId'] == c['id']).toList());
      if (balance > 0) receivable += balance;
    }
    final purchases = r.purchases.all();
    final owed = <(Rec, int)>[];
    for (final d in r.distributors.all()) {
      final balance = trade.distributorBalance(intOf(d['openingBalance']),
          purchases.where((p) => p['distributorId'] == d['id'] && p['status'] != 'Cancelled').toList(),
          payments.where((p) => p['partyType'] == 'distributor' && p['partyId'] == d['id']).toList());
      if (balance > 0) owed.add((d, balance));
    }
    return (receivable, owed.fold<int>(0, (sum, e) => sum + e.$2), owed);
  }

  Rec dashboard() {
    final (products, customers, sales, dues) =
        db.read((r) => (r.products.all(), r.customers.all(), _live(r.sales.all()), _dues(r)));
    final (receivable, payable, owed) = dues;
    final day = today();
    final todays = sales.where((s) => s['date'] == day).toList();
    final days = [for (var i = 6; i >= 0; i--) addDays(day, -i)];
    final alerts = InventoryService.alerts(products);
    final sortedOwed = [...owed]..sort((a, b) => b.$2.compareTo(a.$2));
    return {
      'todayTotal': _sum(todays, 'total'), 'todayCount': todays.length, 'todayItems': _sum(todays, 'items'),
      'week': [for (final d in days) [d, _sum(sales.where((s) => s['date'] == d), 'total')]],
      'alerts': alerts, 'alertNotes': {for (final p in alerts) p['id']: InventoryService.alertNote(p)},
      'recent': sales.take(5).toList(), 'customerCount': customers.length, 'productCount': products.length,
      'creditDue': receivable, 'payable': payable,
      'paymentAlerts': [for (final (d, b) in sortedOwed) {'name': d['name'], 'balance': b}],
      'backupWarning': backupWarning?.call(),
    };
  }

  Rec reports() {
    final (products, sales, returns) = db.read((r) => (r.products.all(), _live(r.sales.all()), r.saleReturns.all()));
    final byCategory = <String, Exact>{};
    for (final row in products) {
      final p = Product.fromJson(row);
      // stock is in base units, the price is per pack
      byCategory[p.category] = (byCategory[p.category] ?? Exact.zero) + Exact.integer(p.stock * p.price).over(p.packSize);
    }
    final mix = {for (final m in rules.paymentMethods) m: 0};
    for (final s in sales) {
      final mode = s['payment']! as String;
      mix[mode] = (mix[mode] ?? 0) + intOf(s['total']);
    }
    final refunded = _sum(returns, 'total');
    final revenue = _sum(sales, 'total') - refunded;
    final categories = {for (final e in byCategory.entries) e.key: e.value.roundHalfUp()};
    return {'revenue': revenue, 'invoices': sales.length,
        'average': sales.isEmpty ? 0 : Exact.integer(revenue).over(sales.length).roundHalfUp(), 'refunded': refunded,
        'inventoryValue': categories.values.fold<int>(0, (a, b) => a + b), 'byCategory': categories, 'paymentMix': mix,
        'expiredStock': products.fold<int>(0, (sum, p) => sum +
            _sum(records(p['batches']).where((b) => rules.isExpired(b['expiry']! as String)), 'stock'))};
  }

  // ---- detailed reports ------------------------------------------------------------

  Rec salesReport({String? start, String? end}) {
    final (sales, returned, rx) = db.read((r) {
      final returned = <String, int>{};
      for (final x in r.saleReturns.all()) {
        final id = x['saleId']! as String;
        returned[id] = (returned[id] ?? 0) + intOf(x['total']);
      }
      return (r.sales.all().where((s) => _inRange(s['date']! as String, start, end)).toList(), returned,
          r.attachments.owners('sale'));
    });
    final rows = [for (final s in sales) {...s, 'returned': returned[s['id']] ?? 0, 'hasPrescription': rx.contains(s['id'])}];
    final live = _live(rows);
    return {'rows': rows, 'count': live.length, 'total': _sum(live, 'total'), 'returned': _sum(live, 'returned')};
  }

  Rec purchasesReport({String? start, String? end}) {
    final rows = db.read((r) => r.purchases.all().where((p) => _inRange(p['date']! as String, start, end)).toList());
    final live = rows.where((p) => p['status'] != 'Cancelled');
    return {'rows': rows, 'count': live.length, 'total': _sum(live, 'total'),
        'tax': live.fold<int>(0, (sum, p) => sum + intOf(recordOf(p['totals'])['tax']))};
  }

  Rec returnsReport({String? start, String? end}) {
    final (saleReturns, purchaseReturns) = db.read((r) => (
          r.saleReturns.all().where((x) => _inRange(x['date']! as String, start, end)).toList(),
          r.purchaseReturns.all().where((x) => _inRange(x['date']! as String, start, end)).toList()));
    final rows = [
      for (final x in saleReturns)
        {'kind': 'Customer return', 'id': x['id'], 'date': x['date'], 'party': x['customerName'], 'reference': x['saleId'],
            'detail': x['refundMode'], 'total': x['total'], 'by': x['createdBy']},
      for (final x in purchaseReturns)
        {'kind': 'Return to distributor', 'id': x['id'], 'date': x['date'], 'party': x['distributorName'],
            'reference': '', 'detail': x['reason'], 'total': x['total'], 'by': x['createdBy']},
    ]..sort((a, b) {
        final byDate = (b['date']! as String).compareTo(a['date']! as String);
        return byDate != 0 ? byDate : (b['id']! as String).compareTo(a['id']! as String);
      });
    return {'rows': rows, 'toCustomers': _sum(saleReturns, 'total'), 'toDistributors': _sum(purchaseReturns, 'total')};
  }

  /// Per product: stock, and its value at cost (each batch's purchase rate), at selling price and at MRP.
  Rec stockReport() {
    final products = db.read((r) => r.products.all());
    final rows = <Rec>[];
    final totals = {'cost': 0, 'sale': 0, 'mrp': 0};
    for (final row in products) {
      final p = Product.fromJson(row);
      final perPack = p.packSize;
      final cost = p.batches.fold(Exact.zero, (sum, b) => sum + Exact.integer(b.stock * b.purchaseRate).over(perPack));
      final status = p.stock <= 0
          ? 'Out of stock'
          : rules.isLowStock(p)
              ? 'Low'
              : p.maxStock > 0 && p.stock > p.maxStock * perPack
                  ? 'Over max'
                  : 'OK';
      final line = {'id': p.id, 'name': p.name, 'manufacturer': p.manufacturer, 'category': p.category,
          'stockText': rules.formatStock(p.stock, perPack), 'packs': (p.stock * 100 / perPack).round() / 100,
          'cost': cost.roundHalfUp(), 'sale': Exact.integer(p.stock * p.price).over(perPack).roundHalfUp(),
          'mrp': Exact.integer(p.stock * p.mrp).over(perPack).roundHalfUp(), 'status': status,
          'unknownCost': p.batches.any((b) => b.stock > 0 && b.purchaseRate == 0)};
      rows.add(line);
      for (final key in totals.keys) {
        totals[key] = totals[key]! + intOf(line[key]);
      }
    }
    return {'rows': rows, 'totals': totals};
  }

  /// GST collected on sales (output) and paid on purchases (input), by rate, net of returns.
  Rec gstReport({String? start, String? end}) {
    final (store, sales, customers, saleReturns, salesById, purchases, purchaseReturns) = db.read((r) => (
          StoreProfile.fromJson(r.settings.get('store', defaultStore)),
          _live(r.sales.all())
              .where((s) => _inRange(s['date']! as String, start, end) && records(s['lines']).isNotEmpty)
              .toList(),
          {for (final c in r.customers.all()) c['id']: c},
          r.saleReturns.all().where((x) => _inRange(x['date']! as String, start, end)).toList(),
          {for (final s in r.sales.all()) s['id']: s},
          r.purchases.all().where((p) => p['status'] != 'Cancelled' && _inRange(p['date']! as String, start, end)).toList(),
          r.purchaseReturns.all().where((x) => _inRange(x['date']! as String, start, end)).toList()));
    final output = <String, (Exact, Exact)>{};
    final inputs = <String, (Exact, Exact)>{};
    void add(Map<String, (Exact, Exact)> table, Object? rate, Exact taxable, Exact tax) {
      final key = '$rate';
      final slab = table[key] ?? (Exact.zero, Exact.zero);
      table[key] = (slab.$1 + taxable, slab.$2 + tax);
    }

    for (final s in sales) {
      final customer = customers[s['customerId']];
      final intra = rules.isIntraState(store, customer == null ? null : Customer.fromJson(customer));
      for (final line in rules.invoiceLines(cartLines(s['lines']), rules.CartTotals.fromJson(recordOf(s['totals'])),
          intra: intra)) {
        add(output, line.line.gst, Exact.integer(line.taxable), Exact.integer(line.tax));
      }
    }
    for (final x in saleReturns) {
      final sale = salesById[x['saleId']];
      final saleLines = sale == null ? const <Rec>[] : records(sale['lines']);
      for (final line in records(x['lines'])) {
        final index = intOf(line['index']);
        final gst = index >= 0 && index < saleLines.length ? intOf(saleLines[index]['gst']) : 0;
        final amount = Exact.integer(intOf(line['amount']));
        final taxable = amount / Exact.integer(100 + gst).over(100);
        add(output, gst, -taxable, -(amount - taxable));
      }
    }
    for (final p in purchases) {
      for (final e in recordOf(recordOf(p['totals'])['byRate']).entries) {
        final values = recordOf(e.value);
        add(inputs, e.key, Exact.integer(intOf(values['taxable'])), Exact.integer(intOf(values['tax'])));
      }
    }
    for (final x in purchaseReturns) {
      for (final line in records(x['lines'])) {
        add(inputs, line['gst'], -Exact.integer(intOf(line['taxable'])), -Exact.integer(intOf(line['tax'])));
      }
    }
    final rates = {...output.keys, ...inputs.keys}.toList()..sort((a, b) => num.parse(a).compareTo(num.parse(b)));
    final rows = [
      for (final rate in rates)
        {'rate': rate, 'outTaxable': (output[rate]?.$1 ?? Exact.zero).roundHalfUp(),
            'outTax': (output[rate]?.$2 ?? Exact.zero).roundHalfUp(),
            'inTaxable': (inputs[rate]?.$1 ?? Exact.zero).roundHalfUp(), 'inTax': (inputs[rate]?.$2 ?? Exact.zero).roundHalfUp()},
    ];
    final outTax = _sum(rows, 'outTax');
    final inTax = _sum(rows, 'inTax');
    return {'rows': rows, 'outputTax': outTax, 'inputTax': inTax, 'net': outTax - inTax};
  }

  /// Sales before GST less what the goods cost, for lines whose batch has a purchase rate.
  Rec profitReport({String? start, String? end}) {
    final (sales, store) = db.read((r) => (
          _live(r.sales.all())
              .where((s) => _inRange(s['date']! as String, start, end) && records(s['lines']).isNotEmpty)
              .toList(),
          StoreProfile.fromJson(r.settings.get('store', defaultStore))));
    var revenue = 0;
    var unknown = 0;
    var cost = Exact.zero;
    for (final s in sales) {
      for (final line in rules.invoiceLines(cartLines(s['lines']), rules.CartTotals.fromJson(recordOf(s['totals'])),
          intra: rules.isIntraState(store, null))) {
        final details = line.line.details;
        final rate = intOf(details['costRate']);
        if (rate == 0) {
          unknown += line.taxable;
          continue;
        }
        revenue += line.taxable;
        final perPack = intOf(details['unitsPerPack'], 1);
        cost += Exact.integer(intOf(details['baseQty'] ?? line.line.qty) * rate).over(perPack < 1 ? 1 : perPack);
      }
    }
    final costPaise = cost.roundHalfUp();
    return {'revenue': revenue, 'cost': costPaise, 'profit': revenue - costPaise,
        'margin': revenue == 0 ? 0 : ((revenue - costPaise) * 1000 / revenue).round() / 10, 'unknownCostSales': unknown};
  }

  Rec paymentsReport({String? start, String? end}) {
    final (ledger, sales, dues) = db.read((r) => (
          r.ledger.all().where((p) => _inRange(p['date']! as String, start, end)).toList(),
          _live(r.sales.all()).where((s) => _inRange(s['date']! as String, start, end)).toList(),
          _dues(r)));
    final mix = <String, int>{};
    for (final s in sales) {
      final mode = s['payment']! as String;
      mix[mode] = (mix[mode] ?? 0) + intOf(s['total']);
    }
    return {'rows': ledger, 'salesMix': mix, 'receivable': dues.$1, 'payable': dues.$2,
        'received': _sum(ledger.where((p) => p['partyType'] == 'customer'), 'amount'),
        'paid': _sum(ledger.where((p) => p['partyType'] == 'distributor'), 'amount')};
  }

  // ---- CSV -----------------------------------------------------------------------------

  /// An export as CSV text: 'inventory', 'customers' or 'sales'.
  String csvText(String kind) {
    switch (kind) {
      case 'inventory':
        final rows = <List<Object?>>[
          ['Product', 'Barcode', 'Manufacturer', 'Composition', 'Category', 'HSN', 'GST %', 'Batch', 'Expiry',
              'Units per pack', 'Stock (units)', 'Stock', 'Reorder level (packs)', 'Purchase rate per pack',
              'Price per pack', 'MRP per pack', 'Loose sale'],
        ];
        for (final row in db.read((r) => r.products.all())) {
          final p = Product.fromJson(row);
          final batches = p.batches.isEmpty ? [const Batch(id: '', batch: '', expiry: '', stock: 0)] : p.batches;
          for (final b in batches) {
            rows.add([p.name, p.barcode, p.manufacturer, p.composition, p.category, p.hsn, p.gst, b.batch, b.expiry,
                p.packSize, b.stock, rules.formatStock(b.stock, p.packSize), p.reorder, _csvMoney(b.purchaseRate),
                _csvMoney(p.price), _csvMoney(p.mrp), p.allowLoose ? 'Yes' : 'No']);
          }
        }
        return toCsv(rows);
      case 'customers':
        return toCsv([
          ['Name', 'Phone', 'Email', 'Tier', 'Points', 'Spent INR', 'Visits', 'Joined'],
          for (final c in db.read((r) => r.customers.all()))
            [c['name'], c['phone'], c['email'], c['tier'], c['points'], _csvMoney(c['spent']), c['visits'], c['joined']],
        ]);
      case 'sales':
        return toCsv([
          ['Invoice', 'Date', 'Customer', 'Doctor', 'Items', 'Payment', 'Status', 'Total INR', 'Sold by (login ID)'],
          for (final s in db.read((r) => r.sales.all()))
            [s['id'], s['date'], s['customerName'], s['doctorName'] ?? '', s['items'], s['payment'], s['status'],
                _csvMoney(s['total']), recordOf(s['soldBy'])['username'] ?? ''],
        ]);
    }
    throw const ServiceError('Unknown export.');
  }

  /// Any on-screen report table as CSV text.
  static String rowsCsv(List<String> headers, List<List<Object?>> rows) => toCsv([headers, ...rows]);
}
