/// First run: the sign-in accounts and default settings, plus demo data when asked for.
library;

import '../data/database.dart';
import '../domain/money.dart';
import '../domain/security.dart';
import '../domain/text.dart';
import 'catalog.dart';
import 'core.dart';

typedef PasswordHasher = Future<String> Function(String password);

/// '@offset:30' in demo data means 30 days from [on] (today by default); other values are kept as they are.
String resolveDate(Object? value, {String? on}) {
  final match = RegExp(r'^@offset:(-?\d+)$').firstMatch('${value ?? ''}');
  return match == null ? '${value ?? ''}' : addDays(on ?? today(), int.parse(match.group(1)!));
}

/// 'MediCare · 15 tablets' -> 15; anything that is not a count of tablets or capsules -> 1.
int packSizeFromText(String? text) {
  final match = RegExp(r'(\d+)\s*(tablets?|tabs?|capsules?|caps?)\b', caseSensitive: false).firstMatch(text ?? '');
  return match == null ? 1 : int.parse(match.group(1)!);
}

/// Sign-in accounts for a new install: an administrator and a cashier, both made to change their password.
Future<void> seedUsers(Database db, {String? adminPassword, PasswordHasher hasher = hashPassword}) async {
  if (db.read((r) => r.users.count()) > 0) return;
  final adminHash = await hasher(adminPassword ?? 'admin123');
  final cashierHash = await hasher('cashier123');
  db.write((r) {
    if (r.users.count() > 0) return;
    final now = utcStamp();
    r.users.add('admin', 'Arjun Sharma', 'admin', adminHash, adminPassword == null, now);
    r.users.add('cashier', 'Priya Nair', 'staff', cashierHash, true, now);
  });
}

/// A new shop: default settings only, with no products, customers, offers or bills.
void seedEmpty(Repos r) {
  if (r.settings.has('seeded')) return;
  r.settings.put('seeded', {'at': utcStamp(), 'demo': false});
  r.settings.put('store', defaultStore);
  r.settings.put('rules', defaultRules);
  r.settings.put('bank', defaultBank);
}

/// Demo data (products, customers, sample bills) from the demo JSON, which gives money in rupees.
void seedSampleData(Repos r, Rec sample, {String? on}) {
  if (r.settings.has('seeded')) return;
  r.settings.put('seeded', {'at': utcStamp(), 'demo': true});
  r.settings.put('store', {...defaultStore, ...recordOf(sample['store']), 'name': 'Phoebix Pharmacy'});
  r.settings.put('rules', {...defaultRules, ...recordOf(sample['rules'])});
  r.settings.put('bank', defaultBank);
  for (final p in records(sample['products'])) {
    final perPack = isTruthy(p['unitsPerPack']) ? intOf(p['unitsPerPack']) : packSizeFromText(p['brand'] as String?);
    r.products.add({
      for (final k in const ['id', 'name', 'brand', 'category', 'hsn', 'reorder', 'gst', 'emoji', 'tone']) k: p[k] ?? '',
      'reorder': intOf(p['reorder']), 'gst': intOf(p['gst']), 'price': paiseFromRupees(p['price']),
      'mrp': paiseFromRupees(p['mrp']), 'unitsPerPack': perPack, 'allowLoose': p['allowLoose'] ?? perPack > 1,
    });
    final batches = records(p['batches']).isNotEmpty
        ? records(p['batches'])
        : [{'id': '${p['id']}-batch-1', 'batch': p['batch'] ?? '', 'expiry': p['expiry'] ?? '', 'stock': p['stock'] ?? 0}];
    for (final b in batches) {
      // Demo stock is counted in packs; the database holds base units.
      r.products.addBatch(b['id']! as String, p['id']! as String, '${b['batch']}', resolveDate(b['expiry'], on: on),
          intOf(b['stock']) * perPack);
    }
  }
  for (final c in records(sample['customers'])) {
    r.customers.add({...c, 'spent': paiseFromRupees(c['spent'] ?? 0)});
  }
  for (final o in records(sample['offers'])) {
    final kind = o['type']! as String;
    r.offers.add(o['id']! as String, o['name']! as String,
        kind == 'percent' ? basisPoints(o['discount']) : paiseFromRupees(o['discount']), kind, resolveDate(o['end'], on: on));
  }
  for (final t in records(sample['transactions']).reversed) {
    final seq = int.parse(RegExp(r'(\d+)$').firstMatch(t['id']! as String)!.group(1)!);
    r.sales.add({...t, 'seq': seq, 'date': resolveDate(t['date'], on: on), 'total': paiseFromRupees(t['total']),
        'soldBy': null});
  }
}

/// First start: sign-in accounts always; demo products, customers and bills only when [sample] is given. A
/// database is seeded once, so demo data never mixes with a shop's real data later.
Future<void> bootstrap(Database db, {Rec? sample, String? adminPassword, PasswordHasher hasher = hashPassword}) async {
  await seedUsers(db, adminPassword: adminPassword, hasher: hasher);
  db.write((r) => sample != null ? seedSampleData(r, sample) : seedEmpty(r));
}
