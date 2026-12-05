// Users: a new account signs in with its temporary password and must change it; an administrator cannot
// lock themselves out; accounts are disabled and passwords reset.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ui_support.dart';

Future<void> chooseInDialog(WidgetTester tester, String current, String choice) async {
  await tester.tap(find.text(current).last);
  await settle(tester);
  await tester.tap(find.text(choice).last);
  await settle(tester);
}

void main() {
  testWidgets('desktop: a new user signs in with the temporary password and must change it', (tester) async {
    desktop(tester);
    await openAsAdmin(tester, 'Users');
    expect(find.text('cashier'), findsOneWidget);

    await tester.tap(find.text('New user'));
    await settle(tester);
    await fill(tester, 'Login ID *', 'meena');
    await fill(tester, 'Full name *', 'Meena Joshi');
    await fill(tester, 'Temporary password *', 'welcome-123');
    await tester.tap(find.widgetWithText(FilledButton, 'Create user'));
    await settle(tester);
    expect(find.text('Meena Joshi'), findsOneWidget);
    expect(find.text('Must change at next sign-in'), findsWidgets);

    // The menu scrolls as one: with every administrator page listed, Sign out is below a 900-pixel window.
    await tester.ensureVisible(find.text('Sign out'));
    await settle(tester);
    await tester.tap(find.text('Sign out'));
    await settle(tester);
    await signIn(tester, 'meena', 'welcome-123');
    expect(find.text('Choose a new password'), findsOneWidget);
  });

  testWidgets('desktop: an administrator cannot take away their own access', (tester) async {
    desktop(tester);
    final api = await openAsAdmin(tester, 'Users');
    await tester.tap(find.text('admin').first);
    await settle(tester);
    await tester.tap(find.text('Edit / reset password'));
    await settle(tester);
    await chooseInDialog(tester, 'Administrator', 'Staff');
    await tester.tap(find.widgetWithText(FilledButton, 'Save changes'));
    await settle(tester);
    expect(find.textContaining('cannot remove your own administrator access'), findsOneWidget);
    expect(api.services.users.list().firstWhere((u) => u['username'] == 'admin')['role'], 'admin');
  });

  testWidgets('desktop: a cashier is disabled and their password reset', (tester) async {
    desktop(tester);
    final api = await openAsAdmin(tester, 'Users');
    await tester.tap(find.text('cashier'));
    await settle(tester);
    await tester.tap(find.text('Edit / reset password'));
    await settle(tester);
    await chooseInDialog(tester, 'Active', 'Disabled');
    await fill(tester, 'Reset password (optional)', 'fresh-start-9');
    await tester.tap(find.widgetWithText(FilledButton, 'Save changes'));
    await settle(tester);
    final cashier = api.services.users.list().firstWhere((u) => u['username'] == 'cashier');
    expect(cashier['active'], isFalse);
    expect(cashier['mustChangePassword'], isTrue);
    expect(find.text('Disabled'), findsOneWidget);
  });

  testWidgets('phone: users are tiles and tapping one opens its form', (tester) async {
    phone(tester);
    await openAsAdmin(tester, 'Users');
    await tester.tap(find.textContaining('(@cashier)'));
    await settle(tester);
    expect(find.text('Edit cashier'), findsOneWidget);
  });
}
