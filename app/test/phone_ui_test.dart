// Phones and tablets through the screens, over a real hub on the loopback address: the PC turns the hub on
// and shows a pairing code; a phone pairs with it, signs in and works on the PC's data, and goes back to
// pairing once the PC removes it.
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/api/api.dart';
import 'package:phoebix/api/protocol.dart';
import 'package:phoebix/api/remote.dart';
import 'package:phoebix/hub/server.dart';
import 'package:phoebix/ui/app.dart';
import 'package:phoebix/ui/phone.dart';
import 'package:phoebix/ui/state.dart';

import 'support.dart';
import 'ui_support.dart';

/// Real network calls need real time between frames (this file runs with the live test binding).
Future<void> settleNet(WidgetTester tester, [int rounds = 20]) async {
  for (var i = 0; i < rounds; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 40));
    await tester.pump();
  }
}

int freePort() => 20000 + Random().nextInt(20000);

Future<void> signInLive(WidgetTester tester, String username, String password) async {
  await tester.enterText(find.byKey(const Key('login-username')), username);
  await tester.enterText(find.byKey(const Key('login-password')), password);
  await tester.tap(find.text('Sign in'));
  await settleNet(tester);
}

/// Scrolls [finder] into view, then taps it.
Future<void> tapLive(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await settleNet(tester, 5);
  await tester.tap(finder);
  await settleNet(tester);
}

/// Switches page through the app state (the live test window is too short to show the whole menu).
Future<void> openPageLive(WidgetTester tester, String page) async {
  final state = AppScope.of(tester.element(find.byType(Scaffold).first), listen: false);
  state.open(pages.firstWhere((p) => p.label == page).key);
  await settleNet(tester);
}

void main() {
  // Real time and real frames, as in the app: a TLS connection does not finish under the fake test clock.
  LiveTestWidgetsFlutterBinding.ensureInitialized().framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  // Widget tests answer every HTTP request with 400 unless told otherwise; these talk to a real hub.
  setUp(() => HttpOverrides.global = null);
  testWidgets('PC: phones are switched on, a code is shown, and the dialog closes once a phone pairs', (tester) async {
    desktop(tester);
    final folder = (await tester.runAsync(() => Directory.systemTemp.createTemp('phoebix-pc')))!;
    final services = (await tester.runAsync(demoShop))!;
    final control = HubController(services, folder.path, host: '127.0.0.1', discovery: null);
    addTearDown(() => tester.runAsync(() async {
          await control.stop();
          await folder.delete(recursive: true);
        }));
    await tester.runAsync(() async {
      await services.admin();
      await services.auth.changePassword('admin123', 'counter-2026');
      services.auth.logout();
    });
    await tester.pumpWidget(PhoebixApp(api: LocalApi(services, hub: control)));
    await signInLive(tester, 'admin', 'counter-2026');
    await openPageLive(tester, 'Settings');
    expect(find.text('Off. Phones and tablets cannot connect.'), findsOneWidget);

    final port = freePort();
    await tapLive(tester, find.text('Allow phones and tablets'));
    await tester.ensureVisible(find.widgetWithText(TextField, 'Port'));
    await fill(tester, 'Port', '$port');
    await tapLive(tester, find.widgetWithText(OutlinedButton, 'Save'));
    expect(find.textContaining('Ready for phones at 127.0.0.1:$port'), findsOneWidget);

    await tapLive(tester, find.text('Pair a phone or tablet…'));
    final link = tester.widget<SelectableText>(find.byKey(const Key('pairing-link'))).data!;
    expect(link, startsWith('phoebix://pair?h=127.0.0.1&p=$port'));

    await tester.runAsync(() => RemoteApi.pair(link, 'Counter phone'));
    // The dialog checks every two seconds.
    for (var i = 0; i < 6 && find.byKey(const Key('pairing-link')).evaluate().isNotEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 600)));
      await tester.pump(const Duration(seconds: 1));
    }
    await settleNet(tester);
    expect(find.byKey(const Key('pairing-link')), findsNothing);
    expect(find.text('Counter phone'), findsOneWidget);
  });

  testWidgets('phone: pair with the text, sign in, work on the PC data; removed on the PC means pairing again',
      (tester) async {
    phone(tester);
    final folder = (await tester.runAsync(() => Directory.systemTemp.createTemp('phoebix-phone')))!;
    final services = (await tester.runAsync(demoShop))!;
    await tester.runAsync(services.admin);
    final hub = (await tester.runAsync(
        () => Hub(services, folder.path, port: 0, host: '127.0.0.1', discovery: null).start()))!;
    addTearDown(() => tester.runAsync(() async {
          await hub.stop();
          await folder.delete(recursive: true);
        }));
    final link = hub.pairingLink(services.devices.startPairing()['code']! as String);

    HubLink? stored;
    await tester.pumpWidget(PhoneRoot(
      load: () async => stored,
      save: (l) async => stored = l,
      forget: () async => stored = null,
      connect: (l, moved) => RemoteApi(l, onLinkChanged: moved, discover: false),
    ));
    await settleNet(tester, 4);
    expect(find.text('Connect to your shop PC'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('pair-text')), link);
    await tester.tap(find.byKey(const Key('pair-connect')));
    await settleNet(tester);
    expect(stored?.token, isNotEmpty);
    expect(find.byKey(const Key('login-username')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('login-username')), 'admin');
    await tester.enterText(find.byKey(const Key('login-password')), 'admin123');
    await tester.tap(find.text('Sign in'));
    await settleNet(tester);
    // The demo admin still has the temporary password: the change happens on the PC's data.
    expect(find.text('Choose a new password'), findsOneWidget);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'admin123');
    await tester.enterText(fields.at(1), 'phone-pass-26');
    await tester.enterText(fields.at(2), 'phone-pass-26');
    await tester.tap(find.text('Change password'));
    await settleNet(tester);
    expect(find.text("Today's sales"), findsOneWidget);
    final admin = services.users.list().firstWhere((u) => u['username'] == 'admin');
    expect(admin['mustChangePassword'], isFalse);

    // Settings on a phone has no phones-and-tablets panel (that belongs to the PC).
    await openPageLive(tester, 'Settings');
    await settleNet(tester);
    expect(find.text('Store profile'), findsOneWidget);
    expect(find.text('Allow phones and tablets'), findsNothing);

    // The PC removes this phone: its next request sends it back to pairing, saying why.
    services.devices.revoke(services.devices.list().single['id']! as int);
    await openPageLive(tester, 'Customers');
    await settleNet(tester);
    expect(find.text('Connect to your shop PC'), findsOneWidget);
    expect(find.textContaining('not paired with the PC'), findsOneWidget);
    expect(stored, isNull);
  });
}
