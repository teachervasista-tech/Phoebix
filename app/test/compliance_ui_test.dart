// The Drugs Rules on screen: a Schedule H line is tagged and its bill confirmed at the counter, licences and the
// pharmacist are saved in Settings, and a doctor's address can be added afterwards.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/api/api.dart';
import 'package:phoebix/ui/app.dart';

import 'ui_support.dart';

/// The demo shop with Cough Relief Syrup marked as Schedule H.
Future<LocalApi> shopWithScheduleH() async {
  final api = await readyShop();
  final services = api.services;
  await services.auth.login('admin', 'counter-2026');
  final syrup = services.inventory.products().firstWhere((p) => p['name'] == 'Cough Relief Syrup');
  services.inventory.updateProduct(syrup['id']! as String, {
    'name': syrup['name'], 'price': (syrup['price']! as int) / 100, 'mrp': (syrup['mrp']! as int) / 100,
    'gst': syrup['gst'], 'unitsPerPack': syrup['unitsPerPack'], 'allowLoose': syrup['allowLoose'], 'schedule': 'H',
  });
  services.auth.logout();
  return api;
}

void main() {
  testWidgets('a Schedule H line is tagged Rx, and its bill waits for the counter to confirm', (tester) async {
    desktop(tester);
    final api = (await tester.runAsync(shopWithScheduleH))!;
    await tester.pumpWidget(PhoebixApp(api: api));
    await signIn(tester, 'admin', 'counter-2026');
    await tester.tap(find.text('New Sale').first);
    await settle(tester);
    await tester.enterText(find.byKey(const Key('pos-search')), 'cough relief');
    await settle(tester);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
    expect(find.textContaining('Rx', findRichText: true), findsWidgets);
    final before = api.services.billing.sales().length;

    await tester.tap(find.byKey(const Key('pos-checkout')));
    await settle(tester);
    expect(find.text('Prescription medicine'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(api.services.billing.sales(), hasLength(before), reason: 'not billed without confirming');

    await tester.tap(find.byKey(const Key('pos-checkout')));
    await settle(tester);
    await tester.tap(find.text('Bill it'));
    await settle(tester);
    expect(api.services.billing.sales(), hasLength(before + 1));
  });

  testWidgets('Settings keeps the licences by form, with the pharmacist', (tester) async {
    desktop(tester);
    tester.view.physicalSize = const Size(1440, 2400); // the whole Settings page at once
    final api = await openAsAdmin(tester, 'Settings');
    await tester.enterText(find.byKey(const Key('licence-20')), 'TS/HYD/2024/1001');
    await tester.enterText(find.byKey(const Key('licence-20-upto')), '2029-03-31');
    await fill(tester, 'Registered pharmacist', 'K. Lakshmi');
    await fill(tester, 'Pharmacy Council reg. no.', 'TSPC/12345');
    await tester.tap(find.byKey(const Key('save-licences')));
    await settle(tester);
    final store = api.services.settings.store();
    expect(store['licences'], [{'form': '20', 'number': 'TS/HYD/2024/1001', 'validUpto': '2029-03-31'}]);
    expect((store['pharmacistName'], store['pharmacistRegNo']), ('K. Lakshmi', 'TSPC/12345'));

    await tester.enterText(find.byKey(const Key('licence-21-upto')), '2029-03-31');
    await tester.enterText(find.byKey(const Key('licence-21')), 'TS/2');
    await tester.enterText(find.byKey(const Key('licence-21-upto')), '31-03-2029');
    await tester.tap(find.byKey(const Key('save-licences')));
    await settle(tester);
    expect(find.text('Form 21 valid up to must be a date in YYYY-MM-DD format.'), findsOneWidget);
  });

  testWidgets("a doctor's registration and address are added afterwards", (tester) async {
    desktop(tester);
    final api = await openAsAdmin(tester, 'Customers');
    await tester.runAsync(() async {
      await api.services.auth.login('admin', 'counter-2026');
      api.services.doctors.add({'name': 'Kavya Rao'});
    });
    await tester.tap(find.text('Doctors'));
    await settle(tester);
    await tester.tap(find.text('Kavya Rao'));
    await settle(tester);
    await tester.tap(find.text('Edit doctor'));
    await settle(tester);
    await fill(tester, 'Registration no. (needed for Schedule H1/X)', 'TSMC 4521');
    await fill(tester, 'Clinic address (needed for Schedule H1/X)', 'Ameerpet, Hyderabad');
    await tester.tap(find.text('Save changes'));
    await settle(tester);
    final doctor = api.services.doctors.list().single;
    expect((doctor['registration'], doctor['address']), ('TSMC 4521', 'Ameerpet, Hyderabad'));
  });
}
