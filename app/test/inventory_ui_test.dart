// Inventory: the batch table and its filters, adding a product, and scanning a new barcode through to
// receiving stock.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/api/api.dart';

import 'ui_support.dart';

Map<String, Object?> productNamed(LocalApi api, String name) =>
    api.services.inventory.products().firstWhere((p) => p['name'] == name);

void main() {
  testWidgets('desktop: batches are listed and the low-stock filter narrows them', (tester) async {
    desktop(tester);
    await openAsAdmin(tester, 'Inventory');
    expect(find.text('Paracetamol 650 mg'), findsWidgets);
    expect(find.textContaining('9 products'), findsOneWidget);

    await tester.tap(find.text('All').last);
    await settle(tester);
    await tester.tap(find.text('Low stock').last);
    await settle(tester);
    // ORS (7 left, reorder at 24) is low; Paracetamol (84, reorder at 20) is not.
    expect(find.text('ORS Orange Sachet'), findsOneWidget);
    expect(find.text('Paracetamol 650 mg'), findsNothing);
  });

  testWidgets('desktop: add a product with opening stock', (tester) async {
    desktop(tester);
    final api = await openAsAdmin(tester, 'Inventory');
    await tester.tap(find.text('Add product'));
    await settle(tester);
    await fill(tester, 'Product name *', 'Zinc 50 mg');
    await fill(tester, 'Selling price per strip/pack (₹) *', '45');
    await fill(tester, 'MRP per strip/pack (₹) *', '50');
    await fill(tester, 'Opening stock (strips)', '3');
    await fill(tester, 'Batch no. (if stock)', 'ZN01');
    await fill(tester, 'Expiry date (if stock)', '2030-06-30');
    await tester.tap(find.widgetWithText(FilledButton, 'Add product').last);
    await settle(tester);

    expect(find.text('Zinc 50 mg'), findsOneWidget);
    final zinc = productNamed(api, 'Zinc 50 mg');
    expect(zinc['price'], 4500);
    expect(zinc['stock'], 3); // one unit per pack unless tablets per strip is set
  });

  testWidgets('desktop: a new barcode is linked to a product, then a scan receives stock with its batch', (tester) async {
    desktop(tester);
    final api = await openAsAdmin(tester, 'Inventory');
    final before = productNamed(api, 'Cough Relief Syrup')['stock']! as int;

    await tester.enterText(find.byKey(const Key('inventory-scan')), '8901234567890');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
    expect(find.text('Barcode not found'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextField, 'Choose a product'));
    await settle(tester);
    await tester.tap(find.textContaining('Cough Relief Syrup').last);
    await settle(tester);
    await tester.tap(find.text('Link barcode'));
    await settle(tester);
    // Linking goes straight on to receiving stock for that product.
    expect(find.text('Receive stock'), findsWidgets);
    await tester.tap(find.text('Cancel'));
    await settle(tester);

    // A GS1 code on the pack carries the batch and expiry.
    await tester.enterText(find.byKey(const Key('inventory-scan')), '(01)08901234567890(10)LOT7(17)301231');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
    expect(find.widgetWithText(TextField, 'LOT7'), findsOneWidget);
    expect(find.widgetWithText(TextField, '2030-12-31'), findsOneWidget);
    await fill(tester, 'Quantity *', '4');
    await tester.tap(find.widgetWithText(FilledButton, 'Receive'));
    await settle(tester);

    expect(productNamed(api, 'Cough Relief Syrup')['stock'], before + 4);
    expect(find.text('LOT7'), findsOneWidget);
  });

  testWidgets('phone: tapping a batch offers receive, info and edit', (tester) async {
    phone(tester);
    await openAsAdmin(tester, 'Inventory');
    await tester.tap(find.text('Allergy Relief 10 mg').first);
    await settle(tester);
    expect(find.text('Receive stock'), findsOneWidget);
    expect(find.text('Edit product'), findsOneWidget);
    await tester.tap(find.text('Medicine info'));
    await settle(tester);
    expect(find.text('Batches'), findsOneWidget);
  });
}
