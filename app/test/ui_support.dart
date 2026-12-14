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

/// Whether the test screen is a phone's, so the app is started with the phone (compact) look as on Android.
var phoneScreen = false;

void phone(WidgetTester tester) => _phone(tester, const Size(1080, 2340));

/// A phone on its side: wide but short (about 850 x 390).
void phoneLandscape(WidgetTester tester) => _phone(tester, const Size(2340, 1080));

void _phone(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 2.75;
  phoneScreen = true;
  addTearDown(() {
    tester.view.reset();
    phoneScreen = false;
  });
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
  await tester.tap(find.byKey(const Key('login-submit')));
  await settle(tester);
}

/// The demo shop, signed in as the administrator, on [page] (a menu label).
Future<LocalApi> openAsAdmin(WidgetTester tester, String page, {String language = 'en'}) async {
  final api = (await tester.runAsync(readyShop))!;
  await tester.pumpWidget(PhoebixApp(api: api, compact: phoneScreen, language: language));
  await signIn(tester, 'admin', 'counter-2026');
  await openPage(tester, page);
  return api;
}

/// Opens [page] from the menu: the sidebar, or on a phone the drawer.
Future<void> openPage(WidgetTester tester, String page) async {
  var menu = find.text(page).first;
  if (find.byType(DrawerButton).evaluate().isNotEmpty) {
    await tester.tap(find.byType(DrawerButton));
    await settle(tester);
    menu = await scrollToInMenu(tester, page);
  }
  await tester.tap(menu);
  await settle(tester);
}

/// Scrolls the open drawer until [text] shows (on a short screen the lower rows are built only when scrolled to).
Future<Finder> scrollToInMenu(WidgetTester tester, String text) async {
  final drawer = find.byType(Drawer);
  final item = find.descendant(of: drawer, matching: find.text(text));
  await tester.scrollUntilVisible(item, 100,
      scrollable: find.descendant(of: drawer, matching: find.byType(Scrollable)).first);
  await settle(tester);
  return item;
}

/// Types into the form field labelled [label] in the open dialog.
Future<void> fill(WidgetTester tester, String label, String text) async {
  await tester.enterText(find.widgetWithText(TextField, label), text);
}
