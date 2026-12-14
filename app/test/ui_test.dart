// The screens over a demo shop: sign-in, the forced password change, the shell, and a sale on New Sale.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/ui/words.dart';
import 'package:phoebix/api/api.dart';
import 'package:phoebix/ui/app.dart';
import 'package:phoebix/ui/invoice.dart';
import 'package:phoebix/ui/widgets.dart';

import 'support.dart';
import 'ui_support.dart';

void main() {
  test('a form error is shown on the field it names', () {
    const fields = [FieldSpec('phone', 'Phone'), FieldSpec('price', 'Price ₹ *'), FieldSpec('sale', 'Sale price ₹')];
    expect(fieldNamedIn('Enter a valid phone number (10-13 digits) or leave it blank.', fields), 'phone');
    expect(fieldNamedIn('Sale price cannot be above MRP.', fields), 'sale');
    expect(fieldNamedIn('Something else went wrong.', fields), isNull);
  });

  testWidgets('a picker: Enter takes the choice and moves on; its arrow is labelled and not a Tab stop', (tester) async {
    String? chosen;
    await tester.pumpWidget(MaterialApp(localizationsDelegates: L.localizationsDelegates, home: Scaffold(body: Column(children: [
      PickerField<String>(label: 'Doctor', entries: const [DropdownMenuEntry(value: 'd1', label: 'Dr Rao')],
          onSelected: (v) => chosen = v),
      const TextField(decoration: InputDecoration(labelText: 'Next field')),
    ]))));
    expect(find.bySemanticsLabel('Show Doctor list'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextField, 'Doctor'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Doctor'), 'Rao');
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    expect(chosen, 'd1');
    final focused = FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<TextField>();
    expect(focused?.decoration?.labelText, 'Next field');
    // Tab from the picker goes straight to the next field, not to the arrow button.
    await tester.tap(find.widgetWithText(TextField, 'Doctor'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<TextField>()?.decoration?.labelText,
        'Next field');
  });

  testWidgets('a bill shows redeemed points in rupees: 5 points take ₹5.00 off', (tester) async {
    desktop(tester);
    final svc = (await tester.runAsync(demoShop))!;
    await tester.runAsync(svc.admin);
    final customer = svc.customers.list().firstWhere((c) => (c['points']! as int) >= 5);
    final product = svc.inventory.products().first;
    final batch = batchesOf(product).firstWhere((b) => (b['stock']! as int) > 5);
    final sale = svc.billing.checkout({'lines': [{'productId': product['id'], 'batchId': batch['id'], 'qty': 2}],
        'customerId': customer['id'], 'redeem': 5}, 'Cash');
    await tester.pumpWidget(MaterialApp(localizationsDelegates: L.localizationsDelegates, home: InvoiceDialog(svc.billing.invoice(sale['id']! as String))));
    expect(find.text('-₹5.00'), findsOneWidget);
  });

  testWidgets('a wrong password is shown; a temporary one leads to the password change', (tester) async {
    desktop(tester);
    final services = await tester.runAsync(demoShop);
    await tester.pumpWidget(PhoebixApp(api: LocalApi(services!)));
    await signIn(tester, 'cashier', 'nope');
    expect(find.text('Incorrect username or password.'), findsOneWidget);

    await signIn(tester, 'cashier', 'cashier123');
    expect(find.text('Choose a new password'), findsOneWidget);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'cashier123');
    await tester.enterText(fields.at(1), 'till-2026-x');
    await tester.enterText(fields.at(2), 'till-2026-x');
    await tester.tap(find.text('Change password'));
    await settle(tester);
    expect(find.text("Today's sales"), findsOneWidget);
    // A cashier does not see administrator pages.
    expect(find.text('Users'), findsNothing);
    expect(find.text('New Sale'), findsWidgets);
  });

  testWidgets('desktop: bill a product by search and Enter, then check out in cash', (tester) async {
    desktop(tester);
    final api = await tester.runAsync(readyShop);
    await tester.pumpWidget(PhoebixApp(api: api!));
    await signIn(tester, 'admin', 'counter-2026');
    expect(find.text('Users'), findsOneWidget);

    await tester.tap(find.text('New Sale').first);
    await settle(tester);
    await tester.enterText(find.byKey(const Key('pos-search')), 'cough relief');
    await settle(tester);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
    expect(find.textContaining('Batch '), findsWidgets);
    expect(find.text('₹92.00'), findsWidgets);

    await tester.tap(find.byKey(const Key('pos-checkout')));
    await settle(tester);
    expect(find.textContaining('INV-1049'), findsWidgets);
    await tester.tap(find.text('Close'));
    await settle(tester);
    expect(find.text('Bill is empty'), findsOneWidget);
  });

  testWidgets('New Sale on a PC window of the usual height: the bill lines keep their room, nothing overflows',
      (tester) async {
    // 820 tall is Phoebix's own window; the summary used to take all of the lines' room there, and overflow below.
    tester.view.physicalSize = const Size(1320, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = await tester.runAsync(readyShop);
    await tester.pumpWidget(PhoebixApp(api: api!));
    await signIn(tester, 'admin', 'counter-2026');
    await tester.tap(find.text('New Sale').first);
    await settle(tester);
    for (final name in ['cough relief', 'antiseptic']) {
      await tester.enterText(find.byKey(const Key('pos-search')), name);
      await settle(tester);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await settle(tester);
    }
    expect(find.text('2 items in bill'), findsOneWidget);
    final checkout = find.byKey(const Key('pos-checkout'));
    final bill = find.ancestor(of: checkout, matching: find.byType(Card));
    // Both lines are on screen in the bill (not only in the product list), with the summary open.
    expect(find.textContaining('Hide summary'), findsOneWidget);
    for (final name in ['Cough Relief Syrup', 'Antiseptic Cream']) {
      expect(find.descendant(of: bill, matching: find.text(name)).hitTestable(), findsOneWidget);
    }
    expect(checkout.hitTestable(), findsOneWidget);

    // A cramped window: the lines and summary scroll; the total and Checkout stay in view, nothing overflows.
    tester.view.physicalSize = const Size(1320, 640);
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(checkout.hitTestable(), findsOneWidget);
  });

  testWidgets('phone: the menu is a drawer and New Sale switches between products and the bill', (tester) async {
    phone(tester);
    final api = await tester.runAsync(readyShop);
    await tester.pumpWidget(PhoebixApp(api: api!));
    await signIn(tester, 'admin', 'counter-2026');
    expect(find.byTooltip('Open navigation menu'), findsOneWidget);

    await tester.tap(find.byTooltip('Open navigation menu'));
    await settle(tester);
    await tester.tap(find.text('New Sale'));
    await settle(tester);
    expect(find.text('Products'), findsOneWidget);

    await tester.tap(find.text('Antiseptic Cream'));
    await settle(tester);
    await tester.tap(find.textContaining('Bill ·').last);
    await settle(tester);
    expect(find.text('Antiseptic Cream'), findsOneWidget);
    expect(find.text('1 item in bill'), findsOneWidget);
  });

  testWidgets('phone: only an administrator sees Disconnect from PC', (tester) async {
    phone(tester);
    final api = (await tester.runAsync(readyShop))!;
    await tester.runAsync(() async {
      await api.services.staff();
      await api.services.auth.changePassword('cashier123', 'till-2026-x');
      api.services.auth.logout();
    });
    await tester.pumpWidget(PhoebixApp(api: api, compact: true, onDisconnect: (_) {}));

    Future<bool> menuHasDisconnect() async {
      await tester.tap(find.byTooltip('Open navigation menu'));
      await settle(tester);
      await scrollToInMenu(tester, 'Sign out');
      return find.descendant(of: find.byType(Drawer), matching: find.text('Disconnect from PC')).evaluate().isNotEmpty;
    }

    await signIn(tester, 'admin', 'counter-2026');
    expect(await menuHasDisconnect(), isTrue);
    expect(find.textContaining('Administrator'), findsWidgets); // the role in words, not 'admin'
    await tester.tap(find.text('Sign out'));
    await settle(tester);

    await signIn(tester, 'cashier', 'till-2026-x');
    expect(await menuHasDisconnect(), isFalse);
    expect(find.text('Sign out'), findsOneWidget);
  });

  testWidgets('phone on its side: still the drawer, and every page and Sign out can be reached', (tester) async {
    phoneLandscape(tester);
    final api = await tester.runAsync(readyShop);
    await tester.pumpWidget(PhoebixApp(api: api!, compact: true));
    await signIn(tester, 'admin', 'counter-2026');
    expect(find.byTooltip('Open navigation menu'), findsOneWidget);

    await tester.tap(find.byTooltip('Open navigation menu'));
    await settle(tester);
    await tester.tap(await scrollToInMenu(tester, 'Sign out'));
    await settle(tester);
    expect(find.text('Sign in'), findsOneWidget);
  });
}
