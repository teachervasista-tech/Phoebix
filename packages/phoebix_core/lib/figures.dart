/// The figures a pharmacy's dashboard shows: today's sales, the week, stock alerts, and what customers owe it and
/// it owes distributors. Worked out from records (records.dart), by the branch app for its own data and by the
/// head-office server for each branch's, so the owner app shows the same numbers as each branch.
library;

import 'models.dart';
import 'records.dart';
import 'rules.dart' as rules;
import 'text.dart';
import 'trade.dart' as trade;

int _int(Object? value) => value is int ? value : value is num ? value.round() : 0;

/// Bills that count: all but cancelled ones.
List<Row> liveSales(Iterable<Row> sales) => sales.where((s) => s['status'] != 'Cancelled').toList();

int sumOf(Iterable<Row> rows, String key) => rows.fold<int>(0, (total, row) => total + _int(row[key]));

/// What credit customers owe in all (receivable), what is owed to distributors in all (payable), and each
/// distributor still owed money with the amount.
(int, int, List<(Row, int)>) dues({required List<Row> customers, required List<Row> sales,
    required List<Row> saleReturns, required List<Row> payments, required List<Row> purchases,
    required List<Row> distributors}) {
  var receivable = 0;
  for (final c in customers) {
    final balance = trade.customerBalance(sales.where((s) => s['customerId'] == c['id']).toList(),
        saleReturns.where((x) => x['customerId'] == c['id']).toList(),
        payments.where((p) => p['partyType'] == 'customer' && p['partyId'] == c['id']).toList());
    if (balance > 0) receivable += balance;
  }
  final owed = <(Row, int)>[];
  for (final d in distributors) {
    final balance = trade.distributorBalance(_int(d['openingBalance']),
        purchases.where((p) => p['distributorId'] == d['id'] && p['status'] != 'Cancelled').toList(),
        payments.where((p) => p['partyType'] == 'distributor' && p['partyId'] == d['id']).toList());
    if (balance > 0) owed.add((d, balance));
  }
  return (receivable, owed.fold<int>(0, (sum, e) => sum + e.$2), owed);
}

/// Products running low, or with stock close to its expiry.
List<Row> stockAlerts(List<Row> products) => products.where((p) {
      final product = Product.fromJson(p);
      return rules.isLowStock(product) || product.batches.any((b) => b.stock > 0 && rules.isNearExpiry(b.expiry));
    }).toList();

/// Why [product] is in [stockAlerts].
String alertNote(Row product) {
  final p = Product.fromJson(product);
  if (p.batches.any((b) => b.stock > 0 && rules.isExpired(b.expiry))) return 'Expired stock — return it';
  if (rules.isLowStock(p)) return 'Low stock';
  return 'Near expiry — return in time';
}

/// The dashboard on [day] (YYYY-MM-DD; today by default). [sales] newest first, as the database lists them.
Row dashboardFigures({required List<Row> products, required List<Row> customers, required List<Row> sales,
    required (int, int, List<(Row, int)>) dues, String? day}) {
  final (receivable, payable, owed) = dues;
  final live = liveSales(sales);
  final on = day ?? today();
  final todays = live.where((s) => s['date'] == on).toList();
  final days = [for (var i = 6; i >= 0; i--) addDays(on, -i)];
  final alerts = stockAlerts(products);
  final sortedOwed = [...owed]..sort((a, b) => b.$2.compareTo(a.$2));
  return {
    'todayTotal': sumOf(todays, 'total'), 'todayCount': todays.length, 'todayItems': sumOf(todays, 'items'),
    'week': [for (final d in days) [d, sumOf(live.where((s) => s['date'] == d), 'total')]],
    'alerts': alerts, 'alertNotes': {for (final p in alerts) p['id']: alertNote(p)},
    'recent': live.take(5).toList(), 'customerCount': customers.length, 'productCount': products.length,
    'creditDue': receivable, 'payable': payable,
    'paymentAlerts': [for (final (d, b) in sortedOwed) {'name': d['name'], 'balance': b}],
  };
}
