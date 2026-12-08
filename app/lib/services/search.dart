/// Global search: medicines, customers, doctors, distributors, manufacturers, bills, and sums typed as text.
library;

import '../data/database.dart';
import 'package:phoebix_core/money.dart';
import 'package:phoebix_core/text.dart';
import 'package:phoebix_core/trade.dart' as trade;
import 'core.dart';

const limitPerKind = 8;

bool _hit(String text, List<Object?> fields) {
  final haystack = fields.map((f) => f == null ? '' : '$f').join(' ').toLowerCase();
  return words(text).every(haystack.contains);
}

/// '= 1,234.5': a calculator result with Western thousands separators and up to 4 decimals.
String _calcTitle(num value) {
  final fixed = value.abs().toStringAsFixed(4);
  final parts = fixed.split('.');
  final whole = parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  var fraction = parts[1].replaceAll(RegExp(r'0+$'), '');
  fraction = fraction.isEmpty ? '' : '.$fraction';
  return '= ${value < 0 ? '-' : ''}$whole$fraction';
}

String _join(List<Object?> parts) => parts.where((p) => p != null && '$p'.isNotEmpty).join(' · ');

class SearchService {
  SearchService(this.db, this.session);

  final Database db;
  final Session session;

  /// [{kind, id, title, detail}]: the best matches of each kind. A calculation comes first, as kind 'calc'.
  List<Rec> search(String? query) {
    session.requireUser();
    final text = words((query ?? '').toLowerCase()).join(' ');
    if (text.isEmpty) return [];
    final results = <Rec>[];
    final value = trade.calculate(text);
    if (value != null) {
      results.add({'kind': 'calc', 'id': '$value', 'title': _calcTitle(value),
          'detail': 'Calculator · Enter copies the result'});
    }
    final (products, customers, doctors, distributors, sales, purchases, manufacturers) = db.read((r) => (
          r.products.all(), r.customers.all(), r.doctors.all(), r.distributors.all(), r.sales.all(),
          r.purchases.all(), r.products.manufacturers()));
    void add(Iterable<Rec> rows) => results.addAll(rows.take(limitPerKind));

    add([
      for (final p in products)
        if (_hit(text, [p['name'], p['brand'], p['composition'], p['manufacturer'], p['barcode'], p['hsn']]))
          {'kind': 'product', 'id': p['id'], 'title': p['name'],
              'detail': _join([p['composition'], p['manufacturer'], p['category']])},
    ]);
    add([
      for (final c in customers)
        if (_hit(text, [c['name'], c['phone'], c['email']]))
          {'kind': 'customer', 'id': c['id'], 'title': c['name'], 'detail': 'Customer · ${c['phone']}'},
    ]);
    add([
      for (final d in doctors)
        if (_hit(text, [d['name'], d['phone'], d['registration'], d['specialty']]))
          {'kind': 'doctor', 'id': d['id'], 'title': d['name'], 'detail': _join(['Doctor', d['specialty'], d['phone']])},
    ]);
    add([
      for (final d in distributors)
        if (_hit(text, [d['name'], d['phone'], d['gstin']]))
          {'kind': 'distributor', 'id': d['id'], 'title': d['name'],
              'detail': _join(['Distributor', d['phone'], d['gstin']])},
    ]);
    add([
      for (final m in manufacturers)
        if (_hit(text, [m])) {'kind': 'manufacturer', 'id': m, 'title': m, 'detail': 'Manufacturer · show its products'},
    ]);
    add([
      for (final s in sales)
        if (_hit(text, [s['id'], s['customerName']]))
          {'kind': 'sale', 'id': s['id'], 'title': s['id'],
              'detail': 'Sales bill · ${s['date']} · ${s['customerName']} · ${inr(intOf(s['total']))} · ${s['status']}'},
    ]);
    add([
      for (final p in purchases)
        if (_hit(text, [p['id'], p['invoiceNo'], p['distributorName']]))
          {'kind': 'purchase', 'id': p['id'], 'title': '${p['invoiceNo']} (${p['id']})',
              'detail': 'Purchase bill · ${p['date']} · ${p['distributorName']} · ${inr(intOf(p['total']))}'},
    ]);
    return results;
  }
}
