// Purchases: typing a distributor's bill into stock, a return that becomes a credit note, paying a
// distributor, the phone layout, and importing a bill's CSV (through the API, as the file picker cannot run here).
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/api/api.dart';

import 'support.dart';
import 'ui_support.dart';

Map<String, Object?> productNamed(LocalApi api, String name) =>
    api.services.inventory.products().firstWhere((p) => p['name'] == name);

/// Adds a distributor with the "new distributor" button next to the bill's distributor box.
Future<void> addDistributor(WidgetTester tester, String name) async {
  await tester.tap(find.byTooltip('New distributor'));
  await settle(tester);
  await fill(tester, 'Distributor name *', name);
  await tester.tap(find.widgetWithText(FilledButton, 'Save distributor'));
  await settle(tester);
}

Future<void> pickFromMenu(WidgetTester tester, String label, String typed, String entry) async {
  await tester.tap(find.widgetWithText(TextField, label));
  await settle(tester);
  await tester.enterText(find.widgetWithText(TextField, label), typed);
  await settle(tester);
  await tester.tap(find.textContaining(entry).last);
  await settle(tester);
}

void main() {
  testWidgets('desktop: a typed bill goes into stock and appears in the bill list', (tester) async {
    desktop(tester);
    final api = await openAsAdmin(tester, 'Purchases');
    final before = productNamed(api, 'Paracetamol 650 mg')['stock']! as int;

    await addDistributor(tester, 'Shree Pharma');
    expect(find.textContaining('0 earlier bills'), findsOneWidget);
    await fill(tester, 'Invoice no. *', 'SP-771');
    await pickFromMenu(tester, 'Product *', 'Paracetamol', 'Paracetamol 650 mg');
    // Choosing the product fills in its MRP, sale price and GST.
    expect(find.widgetWithText(TextField, '32'), findsOneWidget);
    await fill(tester, 'Batch *', 'PCM88');
    await fill(tester, 'Expiry *', '2029-03-31');
    await fill(tester, 'Qty (packs) *', '2');
    await fill(tester, 'Rate/pack ₹ *', '20');
    await tester.tap(find.text('Add line (Ctrl+Enter)'));
    await settle(tester);
    expect(find.textContaining('Batch PCM88'), findsOneWidget);
    // 2 × ₹20 + 5% GST.
    expect(find.text('Bill total ₹42.00'), findsOneWidget);

    await tester.tap(find.byKey(const Key('purchase-save')));
    await settle(tester);
    expect(productNamed(api, 'Paracetamol 650 mg')['stock'], before + 2 * 15);
    expect(find.text('No lines yet — add them above, or import the bill.'), findsOneWidget);

    await tester.tap(find.text('Purchase bills'));
    await settle(tester);
    expect(find.text('SP-771'), findsOneWidget);
    expect(find.text('Shree Pharma'), findsOneWidget);
  });

  testWidgets('desktop: an expiring batch is returned and becomes a credit note; a payment is recorded',
      (tester) async {
    desktop(tester);
    final api = await openAsAdmin(tester, 'Purchases');
    await addDistributor(tester, 'Shree Pharma');

    await tester.tap(find.text('Returns to distributor'));
    await settle(tester);
    // The cough syrup expires within 90 days, so it is offered for return.
    await tester.tap(find.text('Cough Relief Syrup'));
    await settle(tester);
    await tester.tap(find.widgetWithText(DropdownButtonFormField<String>, 'Distributor *'));
    await settle(tester);
    await tester.tap(find.text('Shree Pharma').last);
    await settle(tester);
    await tester.tap(find.text('Save return / credit note'));
    await settle(tester);
    expect(productNamed(api, 'Cough Relief Syrup')['stock'], 0);
    expect(find.textContaining('PR-1'), findsWidgets);

    await tester.tap(find.text('Distributors & dues'));
    await settle(tester);
    await tester.tap(find.text('Shree Pharma').last);
    await settle(tester);
    await tester.tap(find.text('Record payment made'));
    await settle(tester);
    await fill(tester, 'Amount paid (₹) *', '500');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle(tester);
    expect(find.text('₹500.00'), findsOneWidget);
  });

  testWidgets('phone: short tab names fit, and the bill list opens', (tester) async {
    phone(tester);
    await openAsAdmin(tester, 'Purchases');
    expect(find.text('New bill'), findsOneWidget);
    await tester.tap(find.text('Bills'));
    await settle(tester);
    expect(find.text('No purchase bills in this period.'), findsOneWidget);
  });

  test('a distributor CSV is read, its columns guessed, and its rows matched to products', () async {
    final api = LocalApi(await demoShop());
    await api.call('auth.login', {'username': 'admin', 'password': 'admin123'});
    const csv = 'Item Name,Batch No,Exp,Qty,Free,Rate,MRP,GST %\n'
        'Paracetamol 650 mg,PX1,03/2029,5,1,21.50,32,5\n'
        'Mystery Tonic,MT9,12/2028,2,0,40,60,12\n';
    final table = await api.record('purchases.readBillData', {'filename': 'bill.csv', 'data': utf8.encode(csv)});
    expect(table['headers'], contains('Batch No'));
    final lines = await api.records('purchases.importLines', {
      'table': table,
      'mapping': {'name': 0, 'batch': 1, 'expiry': 2, 'qty': 3, 'free': 4, 'rate': 5, 'mrp': 6, 'gst': 7},
    });
    expect(lines, hasLength(2));
    expect(lines.first['matched'], 'Paracetamol 650 mg');
    expect(lines.first['expiry'], '2029-03-31');
    expect(lines.last['productId'], isNull);
    // Excel bills are read directly now (test/xlsx_test.dart); a file that is not one says so.
    final excel = await api.call('purchases.readBillData', {'filename': 'bill.xlsx', 'data': [1, 2, 3]})
        .then<String?>((_) => null, onError: (Object e) => (e as ApiError).message);
    expect(excel, contains('not an Excel .xlsx file'));
  });
}
