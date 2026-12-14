// Refill reminders: made with a bill for a customer who agreed to them, due when the medicine runs out, the
// WhatsApp message in their language, and closed (with the loyalty bonus) when they buy it again.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/data/database.dart';
import 'package:phoebix/data/schema.dart';
import 'package:phoebix/services/container.dart';
import 'package:phoebix/services/core.dart';
import 'package:phoebix_core/reminders.dart';
import 'package:phoebix_core/text.dart';
import 'package:sqlite3/sqlite3.dart' as sql;

import 'support.dart';

typedef J = Map<String, Object?>;

void main() {
  late Services svc;
  late J product;
  late J batch;
  late J sita;

  /// [packs] packs of the regular medicine for [customer], on [day] (today by default; an earlier day is back-dated).
  J buy(J customer, {int packs = 1, String? day}) => svc.billing.checkout({
        'customerId': customer['id'], 'date': ?day,
        'lines': [{'productId': product['id'], 'batchId': batch['id'], 'qty': packs}],
      }, 'Cash');

  setUp(() async {
    svc = await demoShop();
    await svc.admin();
    svc.settings.saveStore({'name': 'Sri Sai Medicals', 'invoicePrefix': 'SSM', 'phone': '040 2345 6789'});
    bool plenty(J p, J b) => (b['stock']! as int) >= 10 * (p['unitsPerPack']! as int);
    product = svc.inventory.products().firstWhere((p) => batchesOf(p).any((b) => plenty(p, b)));
    batch = batchesOf(product).firstWhere((b) => plenty(product, b));
    svc.inventory.updateProduct(product['id']! as String, {
      'name': product['name'], 'price': (product['price']! as int) / 100, 'mrp': (product['mrp']! as int) / 100,
      'gst': product['gst'], 'unitsPerPack': product['unitsPerPack'], 'refillDays': 30,
    });
    sita = svc.customers.add({'name': 'Sita Devi', 'phone': '98765 43210', 'whatsappOptIn': 'Yes', 'language': 'te'});
  });

  test('a bill makes a reminder due when the packs run out, only for a customer who agreed', () {
    final sale = buy(sita, packs: 2);
    final ravi = svc.customers.add({'name': 'Ravi', 'phone': '9876500001'});
    buy(ravi);
    svc.billing.checkout({'lines': [{'productId': product['id'], 'batchId': batch['id'], 'qty': 1}]}, 'Cash');

    final due = addDays(today(), 60);
    expect(svc.refills.due(on: addDays(due, -1)), isEmpty, reason: 'not yet');
    final reminder = svc.refills.due(on: due).single;
    expect(reminder, allOf(containsPair('customerName', 'Sita Devi'), containsPair('productName', product['name']),
        containsPair('dueDate', due), containsPair('saleId', sale['id']), containsPair('language', 'te')));
    expect(svc.reports.dashboard()['refillsDue'], 0);
  });

  test("the message is in the customer's language, and opens WhatsApp on their mobile", () {
    buy(sita, day: addDays(today(), -40));
    final reminder = svc.refills.due().single;
    final message = svc.refills.message(reminder['id']! as int);
    expect(message['number'], '919876543210');
    expect(message['text'], startsWith('నమస్తే Sita Devi, Sri Sai Medicals నుండి తీసుకున్న మీ ${product['name']}'));
    expect(message['text'], contains('040 2345 6789'));
    expect(message['url'], whatsappLink('919876543210', message['text']! as String));
    expect(svc.reports.dashboard()['refillsDue'], 1);

    svc.refills.saveTemplates({'en': 'Hi {name}', 'te': 'హాయ్ {name}, {medicine}'});
    expect(svc.refills.message(reminder['id']! as int)['text'], 'హాయ్ Sita Devi, ${product['name']}');
    expect(() => svc.refills.saveTemplates({'en': 'Hi {nmae}', 'te': 'x'}), throwsA(isA<ServiceError>()));
    svc.customers.update(sita['id']! as String, {'name': 'Sita Devi', 'phone': '98765 43210', 'whatsappOptIn': 'No'});
    expect(svc.refills.due(), isEmpty, reason: 'she no longer wants reminders');
    expect(() => svc.refills.message(reminder['id']! as int), throwsA(isA<ServiceError>()));
  });

  test('buying again closes the reminder, with the bonus once it was sent; a cancelled bill takes its reminder', () {
    svc.loyalty.toggleRule('refill');
    buy(sita, day: addDays(today(), -40));
    final reminder = svc.refills.due().single;
    svc.refills.markSent(reminder['id']! as int);
    expect(() => svc.refills.markSent(reminder['id']! as int), throwsA(isA<ServiceError>()));
    expect(svc.refills.due(), isEmpty);

    final before = svc.customers.list().firstWhere((c) => c['id'] == sita['id'])['points']! as int;
    final again = buy(sita);
    final after = svc.customers.list().firstWhere((c) => c['id'] == sita['id'])['points']! as int;
    expect(again['earned'], greaterThanOrEqualTo(refillBonusPoints));
    expect(after - before, again['earned'], reason: 'the bonus is part of what the bill earned');
    final next = svc.db.read((r) => r.refills.open(sita['id']! as String, product['id']! as String)).single;
    expect(next['saleId'], again['id'], reason: 'the old one is done; the new bill made the next one');

    svc.billing.cancel(again['id']! as String);
    expect(svc.db.read((r) => r.refills.open(sita['id']! as String, product['id']! as String)), isEmpty);
    expect(svc.customers.list().firstWhere((c) => c['id'] == sita['id'])['points'], before,
        reason: 'cancelling takes the bonus back with the rest');
  });

  test('a skipped reminder earns no bonus, and a version 6 database takes the reminder columns', () {
    svc.loyalty.toggleRule('refill');
    final first = buy(sita, day: addDays(today(), -40));
    svc.refills.skip(svc.refills.due().single['id']! as int);
    expect(buy(sita)['earned'], first['earned'], reason: 'the same pack earns the same points, with no bonus');

    final tmp = Directory.systemTemp.createTempSync('phoebix-v6');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final path = '${tmp.path}${Platform.pathSeparator}shop.sqlite3';
    Database.open(path).close();
    sql.sqlite3.open(path)
      ..execute('$dropVersion7 PRAGMA user_version = 6;')
      ..close();
    Database.open(path).close();
    final raw = sql.sqlite3.open(path);
    addTearDown(raw.close);
    expect(raw.select('PRAGMA user_version').first.columnAt(0), schemaVersion);
    expect(raw.select('PRAGMA table_info(customers)').map((c) => c['name']), containsAll(['whatsapp_opt_in', 'language']));
    expect(raw.select("SELECT name FROM sqlite_master WHERE name = 'refills'"), hasLength(1));
  });
}
