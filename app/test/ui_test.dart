// The screens over a demo shop: sign-in, the forced password change, the shell, and a sale on New Sale.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/api/api.dart';
import 'package:phoebix/ui/app.dart';

import 'support.dart';
import 'ui_support.dart';

void main() {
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
}
