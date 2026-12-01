// Reports: every tab shows; from the sales bills a bill is returned, cancelled or billed again; Ctrl+F1.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/api/api.dart';
import 'package:phoebix/ui/app.dart';

import 'ui_support.dart';

/// A cash bill for two bottles of cough syrup; its id.
String cashSale(LocalApi api) {
  final syrup = api.services.inventory.products().firstWhere((p) => p['name'] == 'Cough Relief Syrup');
  final batch = (syrup['batches']! as List).cast<Map<String, Object?>>().first;
  return api.services.billing.checkout({
    'lines': [
      {'productId': syrup['id'], 'batchId': batch['id'], 'qty': 2, 'unit': 'pack', 'disc': '0'},
    ],
    'manual': ['percent', '0'],
  }, 'Cash')['id']! as String;
}

/// Signs in as the administrator, makes a cash bill, and opens Reports → Sales bills; the bill's id.
Future<(LocalApi, String)> salesWithOneBill(WidgetTester tester) async {
  final api = (await tester.runAsync(readyShop))!;
  await tester.pumpWidget(PhoebixApp(api: api));
  await signIn(tester, 'admin', 'counter-2026');
  final id = cashSale(api);
  await openPage(tester, 'Reports');
  await tester.tap(find.text('Sales bills'));
  await settle(tester);
  return (api, id);
}

void main() {
  testWidgets('desktop: one item is returned from a bill and shows under Returns', (tester) async {
    desktop(tester);
    final (api, id) = await salesWithOneBill(tester);
    await tester.tap(find.text(id));
    await settle(tester);
    await tester.tap(find.text('Return items'));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Return'), '1');
    await tester.tap(find.text('Save return'));
    await settle(tester);
    expect(api.services.billing.returns(), hasLength(1));
    expect(find.text('₹103.04'), findsWidgets); // returned value shows on the bill's row

    await tester.tap(find.text('Returns').first);
    await settle(tester);
    expect(find.text('Customer return'), findsOneWidget);
  });

  testWidgets('desktop: cancelling a cash bill says what to give back; a bill is repeated on New Sale', (tester) async {
    desktop(tester);
    final (api, id) = await salesWithOneBill(tester);
    await tester.tap(find.text(id));
    await settle(tester);
    await tester.tap(find.text('Repeat bill'));
    await settle(tester);
    expect(find.text('1 item in bill'), findsOneWidget);

    await openPage(tester, 'Reports');
    await tester.tap(find.text(id));
    await settle(tester);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel bill'));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Cancel bill'));
    await settle(tester);
    expect(find.textContaining('in cash to the customer'), findsOneWidget);
    expect(api.services.billing.sale(id)['status'], 'Cancelled');
  });

  testWidgets('desktop: every report tab shows, and Ctrl+F1 jumps to the sales bills', (tester) async {
    desktop(tester);
    await openAsAdmin(tester, 'Reports');
    expect(find.text('Net sales (after returns)'), findsOneWidget);
    for (final (tab, shows) in [
      ('Stock', 'Stock at cost'), ('GST', 'Net GST payable'), ('Payments & dues', 'Received from customers'),
      ('Shifts', 'No shifts yet.'),
    ]) {
      await tester.tap(find.text(tab).first);
      await settle(tester);
      expect(find.text(shows), findsOneWidget, reason: tab);
    }
    await openPage(tester, 'Dashboard');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.f1);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await settle(tester);
    expect(find.textContaining('bills ·'), findsOneWidget);
  });

  testWidgets('phone: tapping a bill offers its actions', (tester) async {
    phone(tester);
    final (_, id) = await salesWithOneBill(tester);
    await tester.tap(find.textContaining('$id ·'));
    await settle(tester);
    expect(find.text('Return items'), findsOneWidget);
    expect(find.text('Cancel bill'), findsOneWidget);
    await tester.tap(find.text('Open invoice'));
    await settle(tester);
    expect(find.textContaining('Cash (Paid)'), findsOneWidget);
  });
}
