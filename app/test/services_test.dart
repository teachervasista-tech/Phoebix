// Service tests, ported from the Python app's tests.
// Money is in paise throughout; form inputs (prices typed in rupees) stay as people type them.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/data/database.dart';
import 'package:phoebix/data/schema.dart' show schemaVersion;
import 'package:phoebix_core/barcodes.dart';
import 'package:phoebix_core/models.dart';
import 'package:phoebix_core/money.dart';
import 'package:phoebix_core/rules.dart' as rules;
import 'package:phoebix_core/text.dart';
import 'package:phoebix_core/trade.dart' as trade;
import 'package:phoebix/services/bootstrap.dart';
import 'package:phoebix/services/container.dart';
import 'package:phoebix/services/core.dart';
import 'package:phoebix/services/purchasing.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;

import 'support.dart';

final future = addDays(today(), 700);
final throwsService = throwsA(isA<ServiceError>());
final throwsAuth = throwsA(isA<AuthError>());

typedef J = Map<String, Object?>;

J rec(Object? value) => (value! as Map).cast<String, Object?>();
List<J> recs(Object? value) => [for (final v in value! as List) rec(v)];

/// A bill for 2 packs of the first product, from a batch with enough stock.
(J, J, J) saleRequest(Services svc, [J extra = const {}]) {
  final product = svc.inventory.products().first;
  final batch = batchesOf(product).firstWhere((b) => (b['stock']! as int) > 5);
  return ({'lines': [{'productId': product['id'], 'batchId': batch['id'], 'qty': 2}], ...extra}, product, batch);
}

/// A product's fields as the edit form sends them (prices typed in rupees).
J productForm(J product, [J changes = const {}]) => {
      ...product,
      'price': typedRupees(product['price']! as int),
      'mrp': typedRupees(product['mrp']! as int),
      ...changes,
    };

void main() {
  late Services svc;
  late FakeGateway gateway;

  setUp(() async {
    gateway = FakeGateway();
    svc = await demoShop(gateway: gateway);
  });

  group('auth', () {
    test('login and lockout', () async {
      await expectLater(svc.auth.login('admin', 'wrong'), throwsAuth);
      final user = await svc.auth.login('admin', 'admin123');
      expect(user['mustChangePassword'], isTrue);
      expect(user.containsKey('passwordHash'), isFalse);
      svc.auth.logout();
      for (var i = 0; i < 5; i++) {
        await expectLater(svc.auth.login('cashier', 'nope'), throwsAuth);
      }
      await expectLater(svc.auth.login('cashier', 'cashier123'),
          throwsA(isA<AuthError>().having((e) => e.message, 'message', contains('Too many'))));
    });

    test('changing the password clears the forced flag', () async {
      await svc.admin();
      final user = await svc.auth.changePassword('admin123', 'a-much-better-pass');
      expect(user['mustChangePassword'], isFalse);
      svc.auth.logout();
      await svc.auth.login('admin', 'a-much-better-pass');
    });

    test('staff cannot manage users, bank or store', () async {
      await svc.staff();
      expect(() => svc.users.list(), throwsAuth);
      expect(() => svc.settings.saveBank({'accountHolder': 'X'}), throwsAuth);
      expect(() => svc.settings.saveStore({'name': 'X', 'invoicePrefix': 'INV'}), throwsAuth);
    });

    test('an administrator cannot demote themselves', () async {
      await svc.admin();
      final me = svc.session.user!;
      await expectLater(svc.users.update(me['id']! as int, me['name']! as String, 'staff', true), throwsService);
    });

    test('calls without signing in are refused', () {
      expect(() => svc.customers.add({'name': 'A', 'phone': '9876543210'}), throwsAuth);
    });

    test('a lockout holds for every device of the PC', () async {
      final phone = svc.forSession();
      for (var i = 0; i < 5; i++) {
        await expectLater(phone.auth.login('cashier', 'nope'), throwsAuth);
      }
      await expectLater(svc.auth.login('cashier', 'cashier123'), throwsAuth);
      await phone.admin();
      expect(svc.session.user, isNull);
    });
  });

  group('billing', () {
    test('a sale reduces stock and records the cashier', () async {
      await svc.staff();
      final (request, product, batch) = saleRequest(svc);
      final sale = svc.billing.checkout(request, 'Cash');
      expect(rec(sale['soldBy'])['username'], 'cashier');
      expect(sale['id'], 'INV-1049');
      final after = svc.inventory.products().firstWhere((p) => p['id'] == product['id']);
      expect(batchesOf(after).firstWhere((b) => b['id'] == batch['id'])['stock'],
          (batch['stock']! as int) - 2 * (product['unitsPerPack']! as int));
    });

    test('loyalty points are earned and redeemed', () async {
      await svc.admin();
      final customer = svc.customers.list().first;
      final (request, _, _) = saleRequest(svc, {'customerId': customer['id'], 'redeem': 5});
      expect(svc.billing.quote(request)['redeem'], 5);
      final sale = svc.billing.checkout(request, 'Cash');
      final after = svc.customers.list().firstWhere((c) => c['id'] == customer['id']);
      expect(after['points'], (customer['points']! as int) - 5 + (sale['earned']! as int));
      expect(after['visits'], (customer['visits']! as int) + 1);
    });

    test('too little stock is refused with nothing changed', () async {
      await svc.admin();
      final (request, _, batch) = saleRequest(svc);
      recs(request['lines']).first['qty'] = (batch['stock']! as int) + 1;
      expect(() => svc.billing.checkout(request, 'Cash'), throwsService);
      expect(svc.billing.sales(), hasLength(6));
    });

    test('credit needs a customer; UPI goes through the gateway', () async {
      await svc.admin();
      final (request, _, _) = saleRequest(svc);
      expect(() => svc.billing.checkout(request, 'Credit'), throwsService);
      expect(() => svc.billing.checkout(request, 'UPI'), throwsService);
    });

    test('the invoice splits GST and shows the bank', () async {
      await svc.admin();
      svc.settings.saveBank({'accountHolder': 'Phoebix', 'bankName': 'HDFC', 'accountNumber': '123456789012',
          'ifsc': 'HDFC0001234', 'accountType': 'Current'});
      final (request, _, _) = saleRequest(svc);
      final sale = svc.billing.checkout(request, 'Cash');
      final invoice = svc.billing.invoice(sale['id']! as String);
      expect(invoice['intra'], isTrue);
      expect(invoice['hasBank'], isTrue);
      final split = recs(invoice['lines']).fold<int>(0, (s, l) => s + (l['cgst']! as int) + (l['sgst']! as int));
      expect(split, closeTo(rec(sale['totals'])['tax']! as int, 2));
    });

    test('an old bill keeps the store details it was made under', () async {
      await svc.admin();
      final before = svc.settings.store();
      final (request, _, _) = saleRequest(svc);
      final old = svc.billing.checkout(request, 'Cash')['id']! as String;
      final printed = svc.billing.invoice(old);
      svc.settings.saveStore({...before, 'gstin': '27AAPFU0939F1ZV', 'address': '12 New Road', 'state': 'Gujarat'});
      final reprinted = svc.billing.invoice(old);
      expect(reprinted['store'], printed['store']);
      expect(reprinted['title'], printed['title']);
      expect(reprinted['intra'], printed['intra']);
      final (again, _, _) = saleRequest(svc);
      final fresh = svc.billing.invoice(svc.billing.checkout(again, 'Cash')['id']! as String);
      expect(rec(fresh['store'])['gstin'], '27AAPFU0939F1ZV');
      expect(fresh['title'], 'TAX INVOICE');
    });
  });

  group('online payments', () {
    test('a completed payment records the sale once', () async {
      await svc.staff();
      final (request, _, _) = saleRequest(svc);
      final started = await svc.payments.start(request, 'UPI');
      expect(started['redirectUrl'], startsWith('https://'));
      final first = await svc.payments.check(started['merchantOrderId']! as String);
      final second = await svc.payments.check(started['merchantOrderId']! as String);
      expect(first['status'], 'COMPLETED');
      expect(rec(first['sale'])['id'], rec(second['sale'])['id']);
      expect(rec(rec(first['sale'])['soldBy'])['username'], 'cashier');
      expect(svc.billing.sales(), hasLength(7));
    });

    test('a pending payment records nothing', () async {
      await svc.staff();
      final (request, _, _) = saleRequest(svc);
      final started = await svc.payments.start(request, 'Card');
      gateway.state = 'PENDING';
      expect((await svc.payments.check(started['merchantOrderId']! as String))['status'], 'PENDING');
      expect(svc.billing.sales(), hasLength(6));
    });

    test('a different amount is never recorded', () async {
      await svc.staff();
      final (request, _, _) = saleRequest(svc);
      final started = await svc.payments.start(request, 'UPI');
      gateway.amount = 100;
      await expectLater(svc.payments.check(started['merchantOrderId']! as String), throwsService);
      expect(svc.billing.sales(), hasLength(6));
    });

    test('stock sold meanwhile needs reconciliation', () async {
      await svc.staff();
      final (request, product, batch) = saleRequest(svc);
      final started = await svc.payments.start(request, 'UPI');
      svc.billing.checkout({'lines': [{'productId': product['id'], 'batchId': batch['id'], 'qty': batch['stock'],
          'unit': 'loose'}]}, 'Cash');
      expect((await svc.payments.check(started['merchantOrderId']! as String))['status'], 'RECONCILIATION_REQUIRED');
    });

    test('a prescription is kept with the order and moves to the sale', () async {
      await svc.staff();
      final (request, _, _) = saleRequest(svc, {'prescription': {'name': 'rx.png', 'data': utf8.encode('png')}});
      final started = await svc.payments.start(request, 'UPI');
      final done = await svc.payments.check(started['merchantOrderId']! as String);
      final sale = svc.billing.sale(rec(done['sale'])['id']! as String);
      expect(recs(sale['attachments']).single['filename'], 'rx.png');
    });
  });

  group('catalog', () {
    test('a customer is checked and saved', () async {
      await svc.staff();
      final customer = svc.customers.add({'name': 'Ravi Kumar', 'phone': '98765 43210', 'state': 'Telangana'});
      expect(customer['initials'], 'RK');
      expect(() => svc.customers.add({'name': 'Dup', 'phone': '9876543210'}), throwsService);
      expect(() => svc.customers.add({'name': 'Bad', 'phone': '123'}), throwsService);
      expect(svc.customers.list().map((c) => c['name']), contains('Ravi Kumar'));
    });

    test('adding a product and receiving stock', () async {
      await svc.staff();
      final product = svc.inventory.addProduct({'name': 'Test Syrup', 'price': 50, 'mrp': 60, 'gst': 12, 'stock': 10,
          'batch': 'B1', 'expiry': '2099-01-01'});
      final updated = svc.inventory.receiveStock(product['id']! as String, 'B2', '2098-01-01', 5);
      expect(updated['stock'], 15);
      expect(batchesOf(updated).first['batch'], 'B2');
      expect(() => svc.inventory.receiveStock(product['id']! as String, 'B1', '2099-06-01', 1), throwsService);
      expect(() => svc.inventory.addProduct({'name': 'Bad', 'price': 70, 'mrp': 60, 'gst': 5}), throwsService);
    });

    test('bank details are checked', () async {
      await svc.admin();
      expect(() => svc.settings.saveBank({'accountHolder': 'A', 'bankName': 'B', 'accountNumber': '12',
          'ifsc': 'HDFC0001234'}), throwsService);
      final bank = svc.settings.saveBank({'accountHolder': 'A', 'bankName': 'B', 'accountNumber': '123456789',
          'ifsc': 'hdfc0001234', 'upiId': 'shop@okhdfc'});
      expect(bank['ifsc'], 'HDFC0001234');
    });

    test('an offer takes its discount off the bill', () async {
      await svc.admin();
      svc.loyalty.addOffer('Ten off', 10, 'percent', '2099-01-01');
      final offer = svc.loyalty.usableOffers().first;
      final (request, _, _) = saleRequest(svc, {'offerId': offer['id']});
      final totals = svc.billing.quote(request);
      expect(totals['discount'], closeTo((totals['subtotal']! as int) / 10, 1));
    });

    test('reports and exports', () async {
      await svc.admin();
      expect(svc.reports.csvText('sales'), contains('INV-1048'));
      expect(svc.reports.reports()['invoices'], 6);
      expect(svc.reports.dashboard(), contains('week'));
    });
  });

  group('loose tablets', () {
    J tablets({int strips = 2, bool allowLoose = true}) => svc.inventory.addProduct({'name': 'Test Tabs', 'price': 30,
        'mrp': 35, 'gst': 12, 'unitsPerPack': 10, 'allowLoose': allowLoose, 'stock': strips, 'batch': 'T1',
        'expiry': '2099-01-01'});

    test('a strip and loose tablets on one bill', () async {
      await svc.staff();
      final product = tablets();
      expect(product['stock'], 20);
      final batch = batchesOf(product).first;
      final request = {'lines': [
        {'productId': product['id'], 'batchId': batch['id'], 'qty': 1, 'unit': 'pack'},
        {'productId': product['id'], 'batchId': batch['id'], 'qty': 3, 'unit': 'loose'},
      ]};
      final quote = svc.billing.quote(request);
      expect(quote['subtotal'], 3900);
      expect(quote['total'], 4368);
      final sale = svc.billing.checkout(request, 'Cash');
      expect(sale['total'], quote['total']);
      expect(svc.productsByName()['Test Tabs']!['stock'], 7);
      final invoice = svc.billing.invoice(sale['id']! as String);
      expect(recs(invoice['lines']).map((l) => l['unitLabel']), ['strip', 'tab']);
      expect(recs(invoice['lines'])[1]['price'], 300);
    });

    test('loose sale is refused when not allowed', () async {
      await svc.staff();
      final product = tablets(allowLoose: false);
      final batch = batchesOf(product).first;
      expect(() => svc.billing.checkout({'lines': [{'productId': product['id'], 'batchId': batch['id'], 'qty': 1,
          'unit': 'loose'}]}, 'Cash'), throwsService);
    });

    test('lines together cannot sell more than the batch holds', () async {
      await svc.staff();
      final product = tablets(strips: 1);
      final batch = batchesOf(product).first;
      expect(() => svc.billing.checkout({'lines': [
        {'productId': product['id'], 'batchId': batch['id'], 'qty': 1, 'unit': 'pack'},
        {'productId': product['id'], 'batchId': batch['id'], 'qty': 1, 'unit': 'loose'},
      ]}, 'Cash'), throwsService);
    });

    test('a line without a unit is a whole pack', () async {
      await svc.staff();
      final product = tablets();
      final batch = batchesOf(product).first;
      final sale = svc.billing.checkout({'lines': [{'productId': product['id'], 'batchId': batch['id'], 'qty': 1}]}, 'Cash');
      expect(recs(sale['lines']).first['unit'], 'pack');
      expect(recs(sale['lines']).first['price'], 3000);
    });

    test('receiving strips plus loose tablets, and low stock', () async {
      await svc.staff();
      final product = tablets(strips: 0);
      final updated = svc.inventory.receiveStock(product['id']! as String, 'R1', '2099-01-01', 2, loose: 5);
      expect(updated['stock'], 25);
      expect(rules.isLowStock(Product.fromJson({...updated, 'reorder': 2})), isFalse);
      expect(rules.isLowStock(Product.fromJson({...updated, 'reorder': 3})), isTrue);
    });

    test('changing the pack size rescales whole packs only', () async {
      await svc.admin();
      final product = svc.inventory.addProduct({'name': 'Old Tabs', 'price': 20, 'mrp': 25, 'gst': 5, 'stock': 4,
          'batch': 'O1', 'expiry': '2099-01-01'});
      expect(product['stock'], 4);
      final updated = svc.inventory.setPack(product['id']! as String, '15', 'Yes');
      expect(updated['stock'], 60);
      expect(updated['allowLoose'], isTrue);
      svc.billing.checkout({'lines': [{'productId': product['id'], 'batchId': batchesOf(updated).first['id'], 'qty': 1,
          'unit': 'loose'}]}, 'Cash');
      expect(() => svc.inventory.setPack(product['id']! as String, 10, true), throwsService);
    });

    test('demo tablets get their pack size', () {
      final products = svc.productsByName();
      expect(products['Paracetamol 650 mg']!['unitsPerPack'], 15);
      expect(products['Paracetamol 650 mg']!['allowLoose'], isTrue);
      expect(products['Cough Relief Syrup']!['unitsPerPack'], 1);
      expect(products['Cough Relief Syrup']!['allowLoose'], isFalse);
    });
  });

  group('barcodes', () {
    test('scans find their product; codes stay unique; linking', () async {
      await svc.staff();
      final product = svc.inventory.addProduct({'name': 'Coded', 'price': 10, 'mrp': 12, 'gst': 5,
          'barcode': '8901234567894'});
      final found = svc.inventory.lookupScan('(01)08901234567894(10)X1');
      expect(rec(found['product'])['id'], product['id']);
      expect(found['batch'], 'X1');
      expect(svc.inventory.lookupScan('4006381333931')['product'], isNull);
      expect(() => svc.inventory.addProduct({'name': 'Dup', 'price': 10, 'mrp': 12, 'gst': 5,
          'barcode': '08901234567894'}), throwsService);
      final other = svc.inventory.products().first;
      final linked = svc.inventory.linkBarcode(other['id']! as String, '4006381333931');
      expect(linked['barcode'], '04006381333931');
      expect(() => svc.inventory.linkBarcode(other['id']! as String, '8901234567894'), throwsService);
      expect(() => svc.inventory.linkBarcode(other['id']! as String, '5012345678900'), throwsService);
    });

    test('receiving stock at a new price needs an administrator', () async {
      await svc.staff();
      final product = svc.inventory.products().first;
      final id = product['id']! as String;
      final price = product['price']! as int;
      final mrp = product['mrp']! as int;
      expect(() => svc.inventory.receiveStock(id, 'N1', '2099-01-01', 1, price: rupees(price) + 1, mrp: rupees(mrp) + 1),
          throwsService);
      final same = svc.inventory.receiveStock(id, 'N1', '2099-01-01', 1, price: typedRupees(price), mrp: typedRupees(mrp));
      expect(same['price'], price);
      svc.auth.logout();
      await svc.admin();
      final updated = svc.inventory.receiveStock(id, 'N2', '2099-01-01', 1, price: 50, mrp: 55);
      expect((updated['price'], updated['mrp']), (5000, 5500));
    });

    test('editing a product needs an administrator', () async {
      await svc.staff();
      final product = svc.inventory.products().first;
      expect(() => svc.inventory.updateProduct(product['id']! as String, productForm(product, {'name': 'X'})), throwsAuth);
      svc.auth.logout();
      await svc.admin();
      final updated =
          svc.inventory.updateProduct(product['id']! as String, productForm(product, {'name': 'Renamed', 'barcode': ''}));
      expect(updated['name'], 'Renamed');
      expect(updated['stock'], product['stock']);
      expect(updated['price'], product['price']);
    });
  });

  group('purchases', () {
    late J dist;
    late Map<String, J> products;

    setUp(() async {
      await svc.admin();
      dist = svc.purchases.addDistributor({'name': 'Sri Sai Pharma', 'phone': '9876500000', 'gstin': '36ABCDE1234F1Z5'});
      products = svc.productsByName();
    });

    J bill([String invoice = 'INV-77', List<J>? lines, J extra = const {}]) {
      final p = products['Paracetamol 650 mg']!;
      return {'distributorId': dist['id'], 'invoiceNo': invoice, 'payment': 'Credit',
          'lines': lines ?? [{'productId': p['id'], 'batch': 'NEW1', 'expiry': future, 'qty': 10, 'free': 2, 'rate': 20,
              'mrp': typedRupees(p['mrp']! as int), 'price': typedRupees(p['price']! as int), 'disc': 5, 'gst': 5}],
          ...extra};
    }

    test('a purchase adds stock and is owed to the distributor', () {
      final p = products['Paracetamol 650 mg']!;
      final purchase = svc.purchases.save(bill('INV-77', null, {'cashDiscountPct': 1, 'extraDiscount': 3}));
      final after = svc.productsByName()['Paracetamol 650 mg']!;
      expect(stockOf(after), stockOf(p) + 12 * 15); // 10 + 2 free strips of 15 tablets
      final batch = batchesOf(after).firstWhere((b) => b['batch'] == 'NEW1');
      expect(batch['purchaseRate'], 1568); // ₹188.10 taxable over 12 strips
      expect(batch['distributorId'], dist['id']);
      expect(purchase['total'], 19451); // 188.10 + 5% GST - ₹3
      expect(svc.purchases.distributorSummary(dist['id']! as String)['balance'], 19451);
      expect(svc.reports.dashboard()['payable'], 19451);
      expect(() => svc.purchases.save(bill()), throwsService);
      final info = svc.inventory.medicineInfo(p['id']! as String);
      expect(recs(info['history']).first['distributor'], 'Sri Sai Pharma');
    });

    test('an existing batch is topped up; a different expiry is refused', () {
      final p = products['Paracetamol 650 mg']!;
      final batch = batchesOf(p).first;
      final line = {'productId': p['id'], 'batch': batch['batch'], 'expiry': batch['expiry'], 'qty': 1, 'rate': 20,
          'gst': 5};
      svc.purchases.save(bill('A1', [line]));
      final after = svc.productsByName()['Paracetamol 650 mg']!;
      expect(batchesOf(after), hasLength(1));
      expect(batchesOf(after).first['stock'], (batch['stock']! as int) + 15);
      expect(() => svc.purchases.save(bill('A2', [{...line, 'expiry': future}])), throwsService);
    });

    test('staff cannot change prices through a purchase', () async {
      svc.auth.logout();
      await svc.staff();
      final p = products['Paracetamol 650 mg']!;
      expect(() => svc.purchases.save(bill('INV-77', [{'productId': p['id'], 'batch': 'X', 'expiry': future, 'qty': 1,
          'rate': 20, 'mrp': rupees(p['mrp']! as int) + 5, 'price': typedRupees(p['price']! as int)}])), throwsService);
      final saved = svc.purchases.save(bill('INV-77', [{'productId': p['id'], 'batch': 'X', 'expiry': future, 'qty': 1,
          'rate': 20}]));
      expect(saved['createdBy'], 'cashier');
    });

    test('an administrator updates prices; bad lines are refused', () {
      final p = products['Paracetamol 650 mg']!;
      svc.purchases.save(bill('INV-77', [{'productId': p['id'], 'batch': 'X', 'expiry': future, 'qty': 1, 'rate': 20,
          'mrp': 40, 'price': 35}]));
      final after = svc.productsByName()['Paracetamol 650 mg']!;
      expect((after['price'], after['mrp']), (3500, 4000));
      final bad = {'productId': p['id'], 'batch': 'Y', 'expiry': '2000-01-01', 'qty': 1, 'rate': 20};
      expect(() => svc.purchases.save(bill('E1', [bad])), throwsService);
      expect(() => svc.purchases.save(bill('E2', [{...bad, 'expiry': future, 'rate': 999}])), throwsService);
      expect(() => svc.purchases.save({...bill('E3'), 'distributorId': 'nobody'}), throwsService);
    });

    test('cancelling a purchase', () {
      final p = products['Cough Relief Syrup']!;
      final purchase = svc.purchases.save(bill('C1', [{'productId': p['id'], 'batch': 'S1', 'expiry': future, 'qty': 3,
          'rate': 60}]));
      svc.purchases.cancel(purchase['id']! as String);
      expect(svc.productsByName()['Cough Relief Syrup']!['stock'], p['stock']);
      expect(svc.purchases.distributorSummary(dist['id']! as String)['balance'], 0);
      final second = svc.purchases.save(bill('C2', [{'productId': p['id'], 'batch': 'S2', 'expiry': future, 'qty': 1,
          'rate': 60}]));
      final line = recs(second['lines']).first;
      svc.purchases.returnToDistributor(dist['id']! as String, [{'batchId': line['batchId'], 'units': 1}], reason: 'Damaged');
      expect(() => svc.purchases.cancel(second['id']! as String), throwsService);
    });

    test('returns, credit notes and payments', () async {
      final p = products['Cough Relief Syrup']!; // near expiry in the demo data
      final purchase = svc.purchases.save(bill('R1', [{'productId': p['id'], 'batch': 'S1', 'expiry': future, 'qty': 5,
          'rate': 60}]));
      final oldBatch = batchesOf(p).first;
      expect(svc.purchases.returnCandidates().map((c) => c['batchId']), contains(oldBatch['id']));
      final ret = svc.purchases.returnToDistributor(dist['id']! as String,
          [{'batchId': oldBatch['id'], 'units': 2, 'rate': 50}], reason: 'Near expiry');
      expect(ret['total'], 11200); // 2 x ₹50 + 12% GST
      final after = svc.productsByName()['Cough Relief Syrup']!;
      expect(batchesOf(after).firstWhere((b) => b['id'] == oldBatch['id'])['stock'], (oldBatch['stock']! as int) - 2);
      expect(svc.purchases.distributorSummary(dist['id']! as String)['creditNotes'], 11200);
      expect(() => svc.purchases.returnToDistributor(dist['id']! as String, [{'batchId': oldBatch['id'], 'units': 9999}]),
          throwsService);
      expect(() => svc.purchases.save(bill('R2', null, {'creditNote': 113})), throwsService);
      final second = svc.purchases.save(bill('R3', null, {'creditNote': 112}));
      expect(svc.purchases.distributorSummary(dist['id']! as String)['creditNotes'], 0);
      expect(second['creditUsed'], 11200);
      svc.purchases.payDistributor(dist['id']! as String, 100, 'Bank transfer', 'NEFT 123');
      expect(svc.purchases.distributorSummary(dist['id']! as String)['balance'],
          (purchase['total']! as int) + (second['total']! as int) - 10000);
      svc.auth.logout();
      await svc.staff();
      expect(() => svc.purchases.payDistributor(dist['id']! as String, 10, 'Cash'), throwsAuth);
    });

    test('importing a CSV bill with a column mapping', () {
      final csv = 'Sri Sai Pharma,,,,,,\nItem Name,Batch No,Exp,Qty,Free,PTR,MRP,GST%\n'
          'PARACETAMOL 650 MG,PB1,12/29,10,1,21.50,32,5%\nUnknown Medicine X,UX1,Jan-30,4,0,10,15,12\n,,,,,,,\n';
      final table = PurchaseService.readBillData('bill.csv', utf8.encode(csv));
      expect((table['headers']! as List).first, 'Item Name');
      final lines = svc.purchases.importLines(table, trade.guessMapping((table['headers']! as List).cast<String>()));
      expect(lines, hasLength(2));
      final first = lines[0];
      expect(first['productId'], products['Paracetamol 650 mg']!['id']);
      expect([first['batch'], first['expiry'], first['qty'], first['free'], first['rate'], first['gst']],
          ['PB1', '2029-12-31', '10', '1', '21.50', '5']);
      expect(lines[1]['productId'], isNull);
      expect(lines[1]['expiry'], '2030-01-31');
      final saved = svc.purchases.save({'distributorId': dist['id'], 'invoiceNo': 'CSV1', 'lines': [first]});
      expect(recs(saved['lines']).first['batch'], 'PB1');
      expect(() => PurchaseService.readBillData('nope.pdf', [1, 2, 3]), throwsService);
    });

    test('labels give products without a barcode an in-store one', () {
      final p = products['Cough Relief Syrup']!;
      final purchase = svc.purchases.save(bill('L1', [{'productId': p['id'], 'batch': 'S1', 'expiry': future, 'qty': 2,
          'free': 1, 'rate': 60}]));
      final labels = svc.purchases.labelsForPurchase(purchase['id']! as String);
      expect(labels.first['copies'], 3);
      final code = labels.first['barcode']! as String;
      expect(code, startsWith('02'));
      expect(ean13Modules(code), hasLength(95));
      expect(rec(svc.inventory.lookupScan(code.substring(1))['product'])['id'], p['id']); // scanners read 13 digits
      expect(svc.purchases.labelsForProducts([p['id']! as String]).first['barcode'], code);
    });
  });

  group('sales features', () {
    (J, J) tabs() {
      final p = svc.productsByName()['Paracetamol 650 mg']!;
      return (p, batchesOf(p).first);
    }

    test('line discount within the product limit', () async {
      await svc.admin();
      final (p, batch) = tabs();
      svc.inventory.setLimits(p['id']! as String, 5, 2, 50, 10);
      final line = {'productId': p['id'], 'batchId': batch['id'], 'qty': 2, 'unit': 'pack', 'disc': 10};
      final sale = svc.billing.checkout({'lines': [line]}, 'Cash');
      expect(rec(sale['totals'])['subtotal'], 5040); // 2 x ₹28 less 10%
      expect(recs(sale['lines']).first['disc'], 1000);
      expect(() => svc.billing.checkout({'lines': [{...line, 'disc': 15}]}, 'Cash'), throwsService);
      expect(svc.billing.quote({'lines': [{...line, 'disc': 50}]})['subtotal'], 5040); // quote clamps
      final invoice = svc.billing.invoice(sale['id']! as String);
      final sum = recs(invoice['lines']).fold<int>(0, (s, l) => s + (l['taxable']! as int) + (l['tax']! as int));
      expect(sum, closeTo(sale['total']! as int, 2));
    });

    test('doctor, back-dating and prescription', () async {
      await svc.staff();
      final doctor = svc.doctors.add({'name': 'Kavya Rao', 'specialty': 'General physician'});
      final (p, batch) = tabs();
      final png = utf8.encode('PNG fake image');
      final request = {'lines': [{'productId': p['id'], 'batchId': batch['id'], 'qty': 1}], 'doctorId': doctor['id'],
          'prescription': {'name': 'rx.png', 'data': png}};
      expect(() => svc.billing.checkout({...request, 'date': addDays(today(), -2)}, 'Cash'), throwsService);
      final sale = svc.billing.checkout(request, 'Cash');
      expect(sale['doctorName'], 'Kavya Rao');
      final attachment = recs(svc.billing.sale(sale['id']! as String)['attachments']).first;
      expect(attachment['filename'], 'rx.png');
      expect(svc.billing.attachment(attachment['id']! as int).$2, png);
      expect(svc.doctors.summary().first['bills'], 1);
      expect(() => svc.billing.checkout({...request, 'prescription': {'name': 'rx.exe', 'data': [77, 90]}}, 'Cash'),
          throwsService);
      expect(() => svc.billing.checkout({...request, 'prescription': r'C:\pc-only.png'}, 'Cash'), throwsService);
      svc.auth.logout();
      await svc.admin();
      final past = addDays(today(), -2);
      expect(svc.billing.checkout({...request, 'date': past, 'prescription': null}, 'Cash')['date'], past);
    });

    test('cancelling restores stock and points', () async {
      await svc.admin();
      final customer = svc.customers.list().first;
      final (p, batch) = tabs();
      final sale = svc.billing.checkout({'lines': [{'productId': p['id'], 'batchId': batch['id'], 'qty': 2}],
          'customerId': customer['id'], 'redeem': 5}, 'Cash');
      final result = svc.billing.cancel(sale['id']! as String);
      expect(rec(result['sale'])['status'], 'Cancelled');
      expect(svc.productsByName()['Paracetamol 650 mg']!['stock'], p['stock']);
      final after = svc.customers.list().firstWhere((c) => c['id'] == customer['id']);
      expect((after['points'], after['visits']), (customer['points'], customer['visits']));
      expect(() => svc.billing.cancel(sale['id']! as String), throwsService);
      expect(recs(svc.reports.dashboard()['recent']).map((s) => s['id']), isNot(contains(sale['id'])));
      svc.auth.logout();
      await svc.staff();
      final other = svc.billing.checkout({'lines': [{'productId': p['id'], 'batchId': batch['id'], 'qty': 1}]}, 'Cash');
      expect(() => svc.billing.cancel(other['id']! as String), throwsAuth);
    });

    test('part return and collecting credit', () async {
      await svc.staff();
      final customer = svc.customers.list()[1];
      final (p, batch) = tabs();
      int dueOf() => svc.credit.balances().where((b) => rec(b['customer'])['id'] == customer['id'])
          .map((b) => b['balance']! as int).firstOrNull ?? 0;
      final beforeDue = dueOf();
      final sale = svc.billing.checkout({'lines': [{'productId': p['id'], 'batchId': batch['id'], 'qty': 3}],
          'customerId': customer['id']}, 'Credit');
      final ret = svc.billing.returnItems(sale['id']! as String, [{'index': 0, 'qty': 1}], refundMode: 'Adjust in credit');
      expect(ret['total'], closeTo((sale['total']! as int) / 3, 1));
      expect(svc.productsByName()['Paracetamol 650 mg']!['stock'], stockOf(p) - 2 * 15);
      expect(() => svc.billing.returnItems(sale['id']! as String, [{'index': 0, 'qty': 3}]), throwsService);
      expect(() => svc.billing.cancel(sale['id']! as String), throwsService);
      final due = dueOf();
      expect(due, beforeDue + (sale['total']! as int) - (ret['total']! as int));
      expect(() => svc.credit.collect(customer['id']! as String, rupees(due) + 100, 'Cash'), throwsService);
      final left = svc.credit.collect(customer['id']! as String, 10, 'UPI', 'part payment');
      expect(left['balance'], due - 1000);
      expect(svc.reports.returnsReport()['toCustomers'], ret['total']);
      final cashSale = svc.billing.checkout({'lines': [{'productId': p['id'], 'batchId': batch['id'], 'qty': 1}]}, 'Cash');
      expect(() => svc.billing.returnItems(cashSale['id']! as String, [{'index': 0, 'qty': 1}],
          refundMode: 'Adjust in credit'), throwsService);
    });

    test('repeating a bill', () async {
      await svc.staff();
      final (p, batch) = tabs();
      final sale = svc.billing.checkout({'lines': [{'productId': p['id'], 'batchId': batch['id'], 'qty': 2,
          'unit': 'loose'}]}, 'Cash');
      expect(svc.billing.repeatRequest(sale['id']! as String)['items'],
          [{'productId': p['id'], 'unit': 'loose', 'qty': 2, 'disc': 0}]);
    });
  });

  test('a shift counts the cash it should hold', () async {
    await svc.staff();
    expect(svc.shifts.current(), isNull);
    final shift = svc.shifts.open(500);
    expect(() => svc.shifts.open(0), throwsService);
    final (request, _, _) = saleRequest(svc);
    final sale = svc.billing.checkout(request, 'Cash');
    expect(sale['shiftId'], shift['id']);
    final customer = svc.customers.list()[2];
    final p = svc.inventory.products().first;
    final creditSale = svc.billing.checkout({'lines': [{'productId': p['id'], 'batchId': batchesOf(p).first['id'],
        'qty': 1}], 'customerId': customer['id']}, 'Credit');
    svc.credit.collect(customer['id']! as String, 20, 'Cash');
    final refund = svc.billing.returnItems(sale['id']! as String, [{'index': 0, 'qty': 1}]);
    final closed = svc.shifts.close(1000, 'evening');
    final expected = 50000 + (sale['total']! as int) + 2000 - (refund['total']! as int);
    expect(closed['expectedCash'], expected);
    expect(closed['byMode'], {'Cash': sale['total'], 'Credit': creditSale['total']});
    expect(closed['difference'], 100000 - expected);
    expect(svc.shifts.current(), isNull);
    expect(svc.shifts.history(), hasLength(1));
    svc.auth.logout();
    await svc.admin();
    expect(svc.shifts.history(), hasLength(1));
  });

  test('search and substitutes', () async {
    await svc.admin();
    final products = svc.productsByName();
    final pcm = products['Paracetamol 650 mg']!;
    svc.inventory.updateProduct(pcm['id']! as String,
        productForm(pcm, {'composition': 'Paracetamol 650 mg', 'manufacturer': 'MediCare Labs'}));
    final generic = svc.inventory.addProduct({'name': 'Dolo-type 650', 'composition': 'paracetamol 650mg',
        'manufacturer': 'Other Pharma', 'price': 20, 'mrp': 25, 'gst': 5, 'unitsPerPack': 15, 'stock': 4, 'batch': 'G1',
        'expiry': future});
    expect(svc.inventory.substitutes(pcm['id']! as String).map((s) => s['id']), [generic['id']]);
    expect(() => svc.inventory.substitutes(products['Cough Relief Syrup']!['id']! as String), throwsService);
    expect(svc.search.search('paracetamol').map((r) => r['kind']), contains('product'));
    expect(svc.search.search('medicare labs').map((r) => r['kind']), contains('manufacturer'));
    expect(svc.search.search('12*12').first['kind'], 'calc');
    expect(svc.search.search('12*12').first['title'], '= 144');
    expect(svc.search.search('INV-1048').first['id'], 'INV-1048');
    svc.doctors.add({'name': 'Meera Shah'});
    expect(svc.search.search('meera shah').map((r) => (r['kind'], r['title'])), contains(('doctor', 'Meera Shah')));
  });

  group('reports', () {
    test('GST, profit and stock', () async {
      await svc.admin();
      final dist = svc.purchases.addDistributor({'name': 'Alpha Distributors'});
      final p = svc.productsByName()['Antiseptic Cream']!;
      final purchase = svc.purchases.save({'distributorId': dist['id'], 'invoiceNo': 'G1', 'lines': [
        {'productId': p['id'], 'batch': 'AC9', 'expiry': future, 'qty': 10, 'rate': 40},
      ]});
      final batch = batchesOf(svc.productsByName()['Antiseptic Cream']!).firstWhere((b) => b['batch'] == 'AC9');
      final sale = svc.billing.checkout({'lines': [{'productId': p['id'], 'batchId': batch['id'], 'qty': 2}]}, 'Cash');
      final gst = svc.reports.gstReport(start: today(), end: today());
      final row = recs(gst['rows']).firstWhere((r) => r['rate'] == '12');
      expect(row['outTax'], closeTo(rec(sale['totals'])['tax']! as int, 1));
      expect(row['inTax'], rec(purchase['totals'])['tax']);
      expect(gst['net'], (gst['outputTax']! as int) - (gst['inputTax']! as int));
      final profit = svc.reports.profitReport(start: today(), end: today());
      expect(profit['cost'], 8000);
      expect(profit['revenue'], 2 * (p['price']! as int));
      final cream = recs(svc.reports.stockReport()['rows']).firstWhere((r) => r['id'] == p['id']);
      expect(cream['cost'], 8 * 4000);
      expect(svc.reports.purchasesReport()['count'], 1);
      expect(svc.reports.salesReport()['count'] as int, greaterThan(0));
    });

    test('medicine limits need an administrator', () async {
      await svc.staff();
      final p = svc.inventory.products().first;
      expect(() => svc.inventory.setLimits(p['id']! as String, 1, 1, 5, 10), throwsAuth);
      svc.auth.logout();
      await svc.admin();
      expect(() => svc.inventory.setLimits(p['id']! as String, 1, 9, 5, 10), throwsService);
      final updated = svc.inventory.setLimits(p['id']! as String, 3, 2, 20, 12.5);
      expect([updated['reorder'], updated['minStock'], updated['maxStock'], updated['maxDiscount']], [3, 2, 20, 1250]);
    });
  });

  group('a new shop', () {
    test('starts empty and never gets demo data later', () async {
      final shop = await emptyShop();
      expect([shop.inventory.products(), shop.customers.list(), shop.billing.sales(), shop.loyalty.offers()],
          [isEmpty, isEmpty, isEmpty, isEmpty]);
      expect(shop.settings.store()['gstin'], '');
      await shop.admin();
      expect(shop.session.user!['mustChangePassword'], isTrue);
      shop.auth.logout();
      await shop.staff();
      await bootstrap(shop.db, sample: sampleData(), hasher: fastHash);
      expect(shop.inventory.products(), isEmpty);
      expect(shop.reports.dashboard()['todayTotal'], 0);
      expect(shop.reports.reports()['invoices'], 0);
    });

    test('its first bill', () async {
      final shop = await emptyShop();
      await shop.admin();
      final product = shop.inventory.addProduct({'name': 'First Tabs', 'price': 20, 'mrp': 25, 'gst': 12,
          'unitsPerPack': 10, 'stock': 5, 'batch': 'F1', 'expiry': future});
      final sale = shop.billing.checkout({'lines': [{'productId': product['id'], 'batchId': batchesOf(product).first['id'],
          'qty': 1}]}, 'Cash');
      expect(sale['id'], 'INV-1049');
      expect(shop.reports.reports()['invoices'], 1);
    });
  });

  group('database', () {
    test('a failed write changes nothing', () {
      final before = svc.billing.sales().length;
      expect(() => svc.db.write((r) {
            r.sales.add({'id': 'X-1', 'seq': 1, 'customerName': 'x', 'date': today(), 'total': 1, 'items': 1,
                'payment': 'Cash', 'status': 'Paid'});
            throw const ServiceError('stop');
          }), throwsService);
      expect(svc.billing.sales(), hasLength(before));
    });

    test('a database from a newer Phoebix is refused; a copy opens with the same data', () {
      final dir = Directory.systemTemp.createTempSync('phoebix-test-');
      addTearDown(() => dir.deleteSync(recursive: true));
      final copy = '${dir.path}/copy.sqlite3';
      svc.db.copyTo(copy);
      final reopened = Database.open(copy);
      expect(reopened.integrityOk(), isTrue);
      expect(reopened.read((r) => r.sales.all()), hasLength(6));
      reopened.close();
      final raw = sqlite3.open(copy)..execute('PRAGMA user_version = 99');
      raw.close();
      expect(() => Database.open(copy), throwsA(isA<DataError>()));
    });

    test('a version 1 database is upgraded: its bills fall back to the current store details', () {
      final dir = Directory.systemTemp.createTempSync('phoebix-test-');
      addTearDown(() => dir.deleteSync(recursive: true));
      final copy = '${dir.path}/v1.sqlite3';
      svc.db.copyTo(copy);
      sqlite3.open(copy)
        ..execute('ALTER TABLE sales DROP COLUMN store_json; ALTER TABLE products DROP COLUMN central_id; '
            'ALTER TABLE products DROP COLUMN local_price; $dropVersion6 PRAGMA user_version = 1;')
        ..close();
      final upgraded = Database.open(copy);
      expect(upgraded.read((r) => r.sales.all()), hasLength(6));
      expect(upgraded.read((r) => r.sales.all()).first['store'], isNull);
      upgraded.close();
      final raw = sqlite3.open(copy);
      expect(raw.select('PRAGMA user_version').first.columnAt(0), schemaVersion, reason: 'upgraded all the way');
      raw.close();
    });
  });

  group('paired devices', () {
    test('a pairing code works once and a removed device stops working', () async {
      await svc.admin();
      final pairing = svc.devices.startPairing();
      final paired = svc.devices.completePairing(pairing['code']! as String, '  Counter   tablet ');
      expect(paired['name'], 'Counter tablet');
      expect(() => svc.devices.completePairing(pairing['code']! as String, 'Phone 2'), throwsService);
      final token = paired['token']! as String;
      expect(svc.devices.deviceForToken(token)!['name'], 'Counter tablet');
      expect(svc.devices.deviceForToken('nope'), isNull);
      svc.devices.revoke(paired['deviceId']! as int);
      expect(svc.devices.deviceForToken(token), isNull);
      expect(() => svc.devices.revoke(paired['deviceId']! as int), throwsService);
    });

    test('only an administrator pairs devices', () async {
      await svc.staff();
      expect(() => svc.devices.startPairing(), throwsAuth);
      expect(() => svc.devices.completePairing('guess', 'x'), throwsService);
    });

    test('each paired device has its own signed-in user', () async {
      final phone = svc.forSession();
      await phone.staff();
      expect(svc.session.user, isNull);
      expect(phone.session.user!['username'], 'cashier');
      expect(identical(phone.db, svc.db), isTrue);
    });
  });

  test('money input', () {
    expect(moneyInput('1,250.50', 'Amount'), 125050);
    expect(() => moneyInput('-1', 'Amount'), throwsA(anything));
  });
}
