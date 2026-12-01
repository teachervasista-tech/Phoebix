// Customers: search, adding a customer, adjusting points, collecting a credit due, and billing a customer's
// earlier bill again from their page.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/api/api.dart';
import 'package:phoebix/ui/app.dart';

import 'ui_support.dart';

Map<String, Object?> customerNamed(LocalApi api, String name) =>
    api.services.customers.list().firstWhere((c) => c['name'] == name);

/// A credit bill for Ananya Iyer: two bottles of cough syrup.
Map<String, Object?> creditSale(LocalApi api) {
  final syrup = api.services.inventory.products().firstWhere((p) => p['name'] == 'Cough Relief Syrup');
  final batch = (syrup['batches']! as List).cast<Map<String, Object?>>().first;
  return api.services.billing.checkout({
    'customerId': customerNamed(api, 'Ananya Iyer')['id'],
    'lines': [
      {'productId': syrup['id'], 'batchId': batch['id'], 'qty': 2, 'unit': 'pack', 'disc': '0'},
    ],
    'manual': ['percent', '0'],
  }, 'Credit');
}

/// Signs in, makes [before] happen through the services, then opens Customers.
Future<LocalApi> openWith(WidgetTester tester, void Function(LocalApi api) before) async {
  final api = (await tester.runAsync(readyShop))!;
  await tester.pumpWidget(PhoebixApp(api: api));
  await signIn(tester, 'admin', 'counter-2026');
  before(api);
  await openPage(tester, 'Customers');
  return api;
}

void main() {
  testWidgets('desktop: search, add a customer, and adjust their points', (tester) async {
    desktop(tester);
    final api = await openAsAdmin(tester, 'Customers');
    expect(find.text('Ananya Iyer'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Name, phone or email'), 'dev');
    await settle(tester);
    expect(find.text('Dev Patel'), findsOneWidget);
    expect(find.text('Ananya Iyer'), findsNothing);

    await tester.tap(find.text('New customer'));
    await settle(tester);
    await fill(tester, 'Name *', 'Devika Rao');
    await fill(tester, 'Phone *', '9876501234');
    await tester.tap(find.widgetWithText(FilledButton, 'Save customer'));
    await settle(tester);
    expect(find.text('Devika Rao'), findsOneWidget);

    await tester.tap(find.text('Devika Rao'));
    await settle(tester);
    await tester.tap(find.text('Adjust points'));
    await settle(tester);
    await fill(tester, 'Points to add / deduct', '25');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle(tester);
    expect(customerNamed(api, 'Devika Rao')['points'], 25);
  });

  testWidgets('desktop: a credit due is collected in part', (tester) async {
    desktop(tester);
    final api = await openWith(tester, creditSale);
    await tester.tap(find.text('Credit dues'));
    await settle(tester);
    expect(find.text('Ananya Iyer'), findsOneWidget);
    await tester.tap(find.text('Ananya Iyer'));
    await settle(tester);
    await tester.tap(find.text('Receive payment'));
    await settle(tester);
    await fill(tester, 'Amount received (₹) *', '100');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle(tester);
    expect(find.text('₹100.00'), findsOneWidget);
    expect(api.services.credit.payments(), hasLength(1));
  });

  testWidgets("desktop: a customer's earlier bill is billed again on New Sale", (tester) async {
    desktop(tester);
    late Map<String, Object?> sale;
    await openWith(tester, (api) => sale = creditSale(api));
    await tester.tap(find.text('Ananya Iyer'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('Ananya Iyer'));
    await settle(tester);
    expect(find.textContaining('${sale['id']} ·'), findsOneWidget);
    await tester.tap(find.byTooltip('Bill these items again').first);
    await settle(tester);
    expect(find.text('Cough Relief Syrup'), findsWidgets);
    expect(find.text('1 item in bill'), findsOneWidget);
  });

  testWidgets('phone: customers are listed as tiles with tier and points', (tester) async {
    phone(tester);
    await openAsAdmin(tester, 'Customers');
    expect(find.text('Ananya Iyer'), findsOneWidget);
    expect(find.textContaining('pts'), findsWidgets);
    await tester.tap(find.text('Doctors'));
    await settle(tester);
    expect(find.text('Add doctor'), findsOneWidget);
  });
}
