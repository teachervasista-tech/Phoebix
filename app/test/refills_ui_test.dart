// Refill reminders on screen: the customer form asks for WhatsApp consent and a language, the Reminders tab opens
// WhatsApp with the message and marks it sent, Skip closes one, and the dashboard counts what is due.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/api/api.dart';
import 'package:phoebix/ui/app.dart';
import 'package:phoebix_core/text.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import 'ui_support.dart';

typedef J = Map<String, Object?>;

/// Stands in for WhatsApp: keeps the links the app opens.
class FakeLauncher extends Fake with MockPlatformInterfaceMixin implements UrlLauncherPlatform {
  final opened = <String>[];

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> canLaunch(String url) async => true;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    opened.add(url);
    return true;
  }
}

/// Two customers who agreed to reminders, each billed a regular medicine 40 days ago, so both are due today.
Future<void> twoDue(LocalApi api) async {
  final svc = api.services;
  await svc.auth.login('admin', 'counter-2026');
  bool plenty(J p, J b) => (b['stock']! as int) >= 10 * (p['unitsPerPack']! as int);
  final product = svc.inventory.products().firstWhere((p) => batchesOf(p).any((b) => plenty(p, b)));
  final batch = batchesOf(product).firstWhere((b) => plenty(product, b));
  svc.inventory.updateProduct(product['id']! as String, {
    'name': product['name'], 'price': (product['price']! as int) / 100, 'mrp': (product['mrp']! as int) / 100,
    'gst': product['gst'], 'unitsPerPack': product['unitsPerPack'], 'refillDays': 30,
  });
  for (final (name, phone, language) in const [('Sita Devi', '9876543210', 'te'), ('Ravi Kumar', '9876500001', 'en')]) {
    final customer = svc.customers.add({'name': name, 'phone': phone, 'whatsappOptIn': 'Yes', 'language': language});
    svc.billing.checkout({
      'customerId': customer['id'], 'date': addDays(today(), -40),
      'lines': [{'productId': product['id'], 'batchId': batch['id'], 'qty': 1}],
    }, 'Cash');
  }
  svc.auth.logout();
}

/// Picks [option] in the dropdown labelled [label] in the open dialog.
Future<void> choose(WidgetTester tester, String label, String option) async {
  await tester.tap(find.widgetWithText(DropdownButtonFormField<String>, label));
  await settle(tester);
  await tester.tap(find.text(option).last);
  await settle(tester);
}

List<J> batchesOf(J product) => [for (final b in product['batches']! as List) b as J];

void main() {
  late FakeLauncher launcher;

  setUp(() {
    final real = UrlLauncherPlatform.instance;
    launcher = FakeLauncher();
    UrlLauncherPlatform.instance = launcher;
    addTearDown(() => UrlLauncherPlatform.instance = real);
  });

  testWidgets('Send opens WhatsApp with the message and marks it sent; Skip closes the other', (tester) async {
    desktop(tester);
    final api = (await tester.runAsync(readyShop))!;
    await tester.runAsync(() => twoDue(api));
    await tester.pumpWidget(PhoebixApp(api: api));
    await signIn(tester, 'admin', 'counter-2026');
    expect(find.text('Refill reminders'), findsOneWidget, reason: 'the dashboard counts them');

    await openPage(tester, 'Customers');
    await tester.tap(find.text('Reminders'));
    await settle(tester);
    expect(find.text('Sita Devi'), findsOneWidget);
    expect(find.descendant(of: find.byType(Card), matching: find.text('తెలుగు')), findsOneWidget);
    expect(find.text('Edit messages'), findsOneWidget, reason: 'administrators edit the messages');

    await tester.tap(find.text('Sita Devi'));
    await settle(tester);
    await tester.tap(find.text('Send on WhatsApp'));
    await settle(tester);
    expect(launcher.opened.single, startsWith('https://wa.me/919876543210?text='));
    expect(Uri.decodeComponent(launcher.opened.single), contains('నమస్తే Sita Devi'));
    expect(find.text('Sita Devi'), findsNothing, reason: 'sent, so off the list');

    await tester.tap(find.text('Ravi Kumar'));
    await settle(tester);
    await tester.tap(find.text('Skip'));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Skip'));
    await settle(tester);
    expect(find.text('No refill reminders are due.'), findsOneWidget);
    expect(launcher.opened, hasLength(1), reason: 'skipping sends nothing');
    final statuses = await tester.runAsync(() async {
      await api.services.auth.login('admin', 'counter-2026');
      return api.services.db.read((r) => [
            for (final id in [1, 2]) (r.refills.get(id)!['status'], r.refills.get(id)!['sentBy']),
          ]);
    });
    expect(statuses, [('sent', 'admin'), ('skipped', 'admin')]);
  });

  testWidgets('phone: reminders are listed as tiles', (tester) async {
    phone(tester);
    final api = (await tester.runAsync(readyShop))!;
    await tester.runAsync(() => twoDue(api));
    await tester.pumpWidget(PhoebixApp(api: api, compact: true));
    await signIn(tester, 'admin', 'counter-2026');
    await openPage(tester, 'Customers');
    await tester.tap(find.text('Reminders'));
    await settle(tester);
    expect(find.widgetWithText(ListTile, 'Sita Devi'), findsOneWidget);
    expect(find.text('Send on WhatsApp'), findsOneWidget);
  });

  testWidgets('a customer agreeing to reminders needs a WhatsApp mobile', (tester) async {
    desktop(tester);
    final api = await openAsAdmin(tester, 'Customers');
    await tester.tap(find.text('New customer'));
    await settle(tester);
    await fill(tester, 'Name *', 'Sita Devi');
    await fill(tester, 'Phone *', '040 2345 6789');
    await choose(tester, 'Refill reminders on WhatsApp (customer agreed)', 'Yes');
    await choose(tester, 'Reminder language', 'తెలుగు');
    await tester.tap(find.widgetWithText(FilledButton, 'Save customer'));
    await settle(tester);
    expect(find.text('Refill reminders go to a WhatsApp mobile: enter a 10-digit Indian mobile number.'), findsOneWidget);

    await fill(tester, 'Phone *', '98765 43210');
    await tester.tap(find.widgetWithText(FilledButton, 'Save customer'));
    await settle(tester);
    final sita = api.services.customers.list().firstWhere((c) => c['name'] == 'Sita Devi');
    expect((sita['whatsappOptIn'], sita['language']), (true, 'te'));
  });
}
