// The owner's central product list: filled from Main, each product's price at every branch, a new product and a
// change to one, and a manager who may look but not change.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix_hq_server/store.dart';
import 'package:phoebix_owner/ui/app.dart';
import 'package:phoebix_sync_protocol/sync_protocol.dart';

import 'owner_test.dart' show screen, signedIn, tap, type;
import 'support.dart';

void main() {
  testWidgets("the list is filled from Main's products and shows how each branch takes them", (tester) async {
    screen(tester, wide: true);
    final hq = Hq();
    await tester.pumpWidget(OwnerApp(state: await signedIn(hq)));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Products'));
    expect(find.textContaining('The list is empty.'), findsOneWidget);

    await tap(tester, find.widgetWithText(OutlinedButton, 'Import from a branch'));
    await tap(tester, find.widgetWithText(SimpleDialogOption, 'Main'));
    await tap(tester, find.widgetWithText(FilledButton, 'Import'));
    expect(find.text('Added 2 products from Main.'), findsOneWidget);
    expect(find.text('Dolo 650'), findsOneWidget);
    expect(find.text('Pan-D'), findsOneWidget);

    // Main takes it as it is; KPHB keeps its own price.
    hq.store.store(hq.main, PushRequest([
      row(7, Entity.product, 'P1', {...product('Dolo 650', barcode: '8901'), 'central_id': 'CP-0001'}),
    ]));
    hq.store.store(hq.kphb, PushRequest([
      row(4, Entity.product, 'X9', {...product('Dolo 650', barcode: '8901'), 'central_id': 'CP-0001', 'price': 2800,
          'local_price': 1}),
    ]));
    await tap(tester, find.text('Dolo 650'));
    expect(find.textContaining('Price ₹30.00 · MRP ₹35.00'), findsOneWidget);
    expect(find.text('Head office price'), findsOneWidget);
    expect(find.text('Keeps its own price'), findsOneWidget);
    expect(find.text('₹28.00'), findsOneWidget, reason: "KPHB's own price");
  });

  testWidgets('a new product is checked and saved, then changed', (tester) async {
    screen(tester, wide: true);
    final hq = Hq();
    await tester.pumpWidget(OwnerApp(state: await signedIn(hq)));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Products'));
    await tap(tester, find.widgetWithText(FilledButton, 'New product'));
    await type(tester, 'Product name *', 'Shelcal 500');
    await type(tester, 'Selling price per strip/pack (₹) *', '120');
    await type(tester, 'MRP per strip/pack (₹) *', '100');
    await tap(tester, find.widgetWithText(FilledButton, 'Save product'));
    expect(find.text('Selling price cannot be higher than MRP.'), findsOneWidget);

    await type(tester, 'Selling price per strip/pack (₹) *', '90');
    await tap(tester, find.widgetWithText(FilledButton, 'Save product'));
    expect(find.text('Shelcal 500'), findsOneWidget, reason: 'back on the list');
    expect(hq.store.commandsFor(hq.main).single.data, containsPair('price', 9000));

    await tap(tester, find.text('Shelcal 500'));
    expect(find.text('On its way'), findsNWidgets(2), reason: 'neither branch has it yet');
    await tap(tester, find.widgetWithText(OutlinedButton, 'Edit'));
    await type(tester, 'Selling price per strip/pack (₹) *', '85');
    await tap(tester, find.widgetWithText(FilledButton, 'Save product'));
    expect(find.textContaining('Price ₹85.00'), findsOneWidget);
    expect(hq.store.commandsFor(hq.kphb).last.data, containsPair('price', 8500));
  });

  testWidgets('a manager sees the list but cannot change it', (tester) async {
    screen(tester, wide: true);
    final hq = Hq();
    final temporary = await hq.store.addOwner(hq.org, 'suma', 'Suma', role: 'manager', branchIds: [hq.kphb.id]);
    final state = await hq.app();
    await state.signIn(server, 'suma', temporary);
    await state.changePassword(temporary, 'new-secret-1', 'new-secret-1');
    await tester.pumpWidget(OwnerApp(state: state));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Products'));
    expect(find.text('The list is empty. An owner can start it.'), findsOneWidget);
    expect(find.text('New product'), findsNothing);
    expect(find.text('Import from a branch'), findsNothing);
  });
}
