// Shared set-up for widget tests: screen sizes, letting API calls finish, signing in.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/api/api.dart';
import 'package:phoebix/ui/app.dart';

import 'support.dart';

/// A demo shop whose admin already chose their own password ('counter-2026').
Future<LocalApi> readyShop() async {
  final services = await demoShop();
  await services.admin();
  await services.auth.changePassword('admin123', 'counter-2026');
  services.auth.logout();
  return LocalApi(services);
}

void desktop(WidgetTester tester) {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
}

/// Lets the API calls (real futures) finish between frames.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> signIn(WidgetTester tester, String username, String password) async {
  await tester.enterText(find.byKey(const Key('login-username')), username);
  await tester.enterText(find.byKey(const Key('login-password')), password);
  await tester.tap(find.text('Sign in'));
  await settle(tester);
}

/// The demo shop, signed in as the administrator, on [page] (a menu label).
Future<LocalApi> openAsAdmin(WidgetTester tester, String page) async {
  final api = (await tester.runAsync(readyShop))!;
  await tester.pumpWidget(PhoebixApp(api: api));
  await signIn(tester, 'admin', 'counter-2026');
  await openPage(tester, page);
  return api;
}

/// Opens [page] from the menu: the sidebar, or on a phone the drawer.
Future<void> openPage(WidgetTester tester, String page) async {
  var menu = find.text(page).first;
  if (find.byTooltip('Open navigation menu').evaluate().isNotEmpty) {
    await tester.tap(find.byTooltip('Open navigation menu'));
    await settle(tester);
    menu = find.descendant(of: find.byType(Drawer), matching: find.text(page));
  }
  await tester.tap(menu);
  await settle(tester);
}

/// Types into the form field labelled [label] in the open dialog.
Future<void> fill(WidgetTester tester, String label, String text) async {
  await tester.enterText(find.widgetWithText(TextField, label), text);
}
