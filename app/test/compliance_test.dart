// The Drugs Rules in the shop: a medicine's schedule, what a bill of a scheduled medicine needs before it is made
// (at the counter and through PhonePe), the shop's licences, and a version 5 database taking the new columns.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/data/database.dart';
import 'package:phoebix/data/schema.dart';
import 'package:phoebix/print/documents.dart';
import 'package:phoebix/services/container.dart';
import 'package:phoebix/services/core.dart';
import 'package:sqlite3/sqlite3.dart' as sql;

import 'support.dart';

typedef J = Map<String, Object?>;

const _licensed = {
  'name': 'Sri Sai Medicals', 'invoicePrefix': 'SSM', 'pharmacistName': 'K. Lakshmi', 'pharmacistRegNo': 'TSPC/12345',
  'licences': [
    {'form': '20', 'number': 'TS/HYD/2024/1001', 'validUpto': '2099-03-31'},
    {'form': '21', 'number': 'TS/HYD/2024/1002', 'validUpto': '2099-03-31'},
  ],
};

void main() {
  late Services svc;
  late J product;
  late J batch;

  /// Marks the first product with stock as [schedule] and returns a bill request for one pack of it.
  J billOf(String schedule, [J extra = const {}]) {
    svc.inventory.updateProduct(product['id']! as String, {
      'name': product['name'], 'price': (product['price']! as int) / 100, 'mrp': (product['mrp']! as int) / 100,
      'gst': product['gst'], 'unitsPerPack': product['unitsPerPack'], 'schedule': schedule,
    });
    return {'lines': [{'productId': product['id'], 'batchId': batch['id'], 'qty': 1}], ...extra};
  }

  setUp(() async {
    svc = await demoShop();
    await svc.admin();
    svc.settings.saveStore(_licensed);
    product = svc.inventory.products().firstWhere((p) => (p['stock']! as int) > 5);
    batch = (product['batches']! as List).cast<J>().firstWhere((b) => (b['stock']! as int) > 2);
  });

  test("a product's schedule is saved, shown and carried onto the bill's line", () {
    final request = billOf('H');
    expect(svc.inventory.products().firstWhere((p) => p['id'] == product['id'])['schedule'], 'H');
    final sale = svc.billing.checkout({...request, 'doctorId': svc.doctors.add({'name': 'Rao'})['id']}, 'Cash');
    expect(((sale['lines']! as List).single as Map)['schedule'], 'H');
    expect(() => billOf('Z'), throwsA(isA<ServiceError>()));
  });

  test('Schedule H1 is refused until the doctor and the patient are in full', () {
    final doctor = svc.doctors.add({'name': 'Rao'});
    final patient = svc.customers.add({'name': 'Sita Devi', 'phone': '9876501234'});
    final request = billOf('H1', {'doctorId': doctor['id'], 'customerId': patient['id']});
    expect(() => svc.billing.checkout(billOf('H1'), 'Cash'), throwsA(isA<ServiceError>().having((e) => e.message,
        'message', allOf(contains('Choose the prescribing doctor'), contains('Choose the patient')))));
    expect(() => svc.billing.checkout(request, 'Cash'), throwsA(isA<ServiceError>().having((e) => e.message, 'message',
        "Add Dr Rao's registration number and address: the Schedule H1 register needs them.\n"
        "Add Sita Devi's address: the Schedule H1 register needs it.")));
    final full = svc.doctors.add({'name': 'Kavya Rao', 'registration': 'TSMC 4521', 'address': 'Ameerpet'});
    final housed = svc.customers.add({'name': 'Ramu', 'phone': '9876505678', 'address': 'KPHB Colony'});
    final sale = svc.billing.checkout({...request, 'doctorId': full['id'], 'customerId': housed['id']}, 'Cash');
    expect(sale['doctorName'], 'Kavya Rao');
  });

  test('Schedule X needs the prescription and a Form 20F licence', () {
    final doctor = svc.doctors.add({'name': 'Kavya Rao', 'registration': 'TSMC 4521', 'address': 'Ameerpet'});
    final patient = svc.customers.add({'name': 'Ramu', 'phone': '9876505678', 'address': 'KPHB Colony'});
    final request = billOf('X', {'doctorId': doctor['id'], 'customerId': patient['id']});
    final rx = {'name': 'rx.png', 'data': utf8.encode('png')};
    expect(() => svc.billing.checkout(request, 'Cash'), throwsA(isA<ServiceError>().having((e) => e.message, 'message',
        allOf(contains('Attach the prescription'), contains('no Form 20F licence')))));
    svc.settings.saveStore({..._licensed, 'licences': [...(_licensed['licences']! as List),
        {'form': '20F', 'number': 'TS/HYD/X/7', 'validUpto': '2099-03-31'}]});
    expect(svc.billing.checkout({...request, 'prescription': rx}, 'Cash')['status'], 'Paid');
  });

  test('Schedule H is a warning for the counter, and refused only by a strict store', () {
    final request = billOf('H');
    final check = svc.billing.scheduleCheck(request);
    expect(check['errors'], isEmpty);
    expect((check['warnings']! as List).single, contains('Schedule H: sell only against a prescription'));
    expect(svc.billing.scheduleCheck({...request, 'hasPrescription': true}), {'errors': <String>[], 'warnings': <String>[]});
    expect(svc.billing.checkout(request, 'Cash')['status'], 'Paid', reason: 'the counter confirmed the warning');
    svc.settings.saveStore({..._licensed, 'strictScheduleH': true});
    expect(() => svc.billing.checkout(request, 'Cash'), throwsA(isA<ServiceError>()));
  });

  test('an online payment for Schedule H1 is refused before the customer pays', () async {
    final gateway = FakeGateway();
    svc = await demoShop(gateway: gateway);
    await svc.admin();
    svc.settings.saveStore(_licensed);
    await expectLater(svc.payments.start(billOf('H1'), 'UPI'), throwsA(isA<ServiceError>()));
    expect(gateway.created, isEmpty, reason: 'no PhonePe order was made');
  });

  test('the H1 register keeps each line with the patient and doctor as billed; the invoice prints them', () {
    final doctor = svc.doctors.add({'name': 'Kavya Rao', 'registration': 'TSMC 4521', 'address': 'Ameerpet'});
    final patient = svc.customers.add({'name': 'Ramu', 'phone': '9876505678', 'address': 'KPHB Colony'});
    final sale = svc.billing.checkout(billOf('H1', {'doctorId': doctor['id'], 'customerId': patient['id']}), 'Cash');
    svc.doctors.update(doctor['id']! as String, {'name': 'Kavya Rao', 'registration': 'TSMC 9999', 'address': 'Moved'});

    final register = svc.reports.registerReport('H1');
    final row = (register['rows']! as List).cast<J>().single;
    expect(row, containsPair('invoice', sale['id']));
    expect((row['patient'], row['patientAddress']), ('Ramu', 'KPHB Colony'));
    expect((row['prescriber'], row['registration'], row['prescriberAddress']), ('Kavya Rao', 'TSMC 4521', 'Ameerpet'),
        reason: 'as the bill recorded them, not as edited since');
    expect(row['medicine'], product['name']);
    expect(svc.reports.registerReport('X')['rows'], isEmpty);
    expect(() => svc.reports.registerReport('H'), throwsA(isA<ServiceError>()));
    svc.billing.cancel(sale['id']! as String);
    expect(((svc.reports.registerReport('H1')['rows']! as List).single as Map)['status'], 'Cancelled',
        reason: 'a cancelled bill stays in the register');

    final invoice = svc.billing.invoice(sale['id']! as String);
    expect(storeLines(invoice['store']! as J), containsAll([
      'DL 20: TS/HYD/2024/1001 · 21: TS/HYD/2024/1002', 'Pharmacist: K. Lakshmi (Reg. TSPC/12345)']));
    expect(billLines(invoice), containsAll(['Patient address: KPHB Colony', 'Doctor: Dr Kavya Rao · Reg. TSMC 4521 · Ameerpet']));
    expect(itemName((invoice['lines']! as List).cast<J>().single), '${product['name']} (Rx H1)');
  });

  test("an older store profile's single licence number reads as a Form 20", () {
    svc.db.write((r) => r.settings.put('store', {'name': 'Old', 'invoicePrefix': 'OLD', 'drugLicense': 'AP/88'}));
    final store = svc.settings.store();
    expect(store['licences'], [{'form': '20', 'number': 'AP/88', 'validUpto': ''}]);
    expect(store['drugLicense'], 'AP/88');
  });

  test('a version 5 database takes the schedule, doctor address and licence-expiry columns', () {
    final tmp = Directory.systemTemp.createTempSync('phoebix-v5');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final path = '${tmp.path}${Platform.pathSeparator}shop.sqlite3';
    Database.open(path).close();
    // Back to version 5: without the columns version 6 added.
    sql.sqlite3.open(path)
      ..execute('ALTER TABLE products DROP COLUMN schedule')
      ..execute('ALTER TABLE doctors DROP COLUMN address')
      ..execute('ALTER TABLE distributors DROP COLUMN drug_license_expiry')
      ..execute('ALTER TABLE sales DROP COLUMN register_json')
      ..execute(dropVersion7)
      ..execute('PRAGMA user_version = 5')
      ..close();
    final db = Database.open(path);
    addTearDown(db.close);
    final version = sql.sqlite3.open(path);
    addTearDown(version.close);
    expect(version.select('PRAGMA user_version').first.columnAt(0), schemaVersion);
    for (final (table, column) in [('products', 'schedule'), ('doctors', 'address'), ('distributors', 'drug_license_expiry'),
      ('sales', 'register_json')]) {
      expect(version.select('PRAGMA table_info($table)').map((c) => c['name']), contains(column));
    }
  });
}
