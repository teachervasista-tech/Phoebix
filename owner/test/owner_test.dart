// The owner app against the real head-office server (in memory): signing in, the first password change, the
// pages, and a sign-in that ends.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/rules.dart' show formatStock;
import 'package:phoebix_owner/api.dart';
import 'package:phoebix_owner/state.dart';
import 'package:phoebix_owner/ui/app.dart';
import 'package:phoebix_owner/ui/common.dart';
import 'package:phoebix_owner/ui/sales.dart';
import 'package:phoebix_ui_kit/tables.dart';

import 'support.dart';

/// A screen as big as a PC's (the side rail and wide tables) or a phone's.
void screen(WidgetTester tester, {required bool wide}) {
  tester.view.physicalSize = wide ? const Size(1400, 900) : const Size(400, 860);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> type(WidgetTester tester, String label, String text) async {
  await tester.enterText(find.widgetWithText(TextField, label), text);
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// A branch's row in the dashboard's table of branches.
Finder branchRow(String name) => find.descendant(of: find.byType(SimpleTable), matching: find.text(name));

/// Signs [username] in through the sign-in page.
Future<void> signIn(WidgetTester tester, String username, String password, {bool address = true}) async {
  if (address) await type(tester, 'Head-office address', server);
  await type(tester, 'Username', username);
  await type(tester, 'Password', password);
  await tap(tester, find.widgetWithText(FilledButton, 'Sign in'));
}

/// An owner who has already chosen a password, signed in: the app's state.
Future<OwnerState> signedIn(Hq hq) async {
  final temporary = await hq.store.addOwner(hq.org, 'ravi', 'Ravi Kumar');
  final state = await hq.app();
  await state.signIn(server, 'ravi', temporary);
  await state.changePassword(temporary, 'new-secret-1', 'new-secret-1');
  return state;
}

void main() {
  test('freshness reads the two server times', () {
    const now = '2026-12-08T10:00:00.000Z';
    expect(freshness(now, null), 'never');
    expect(freshness(now, '2026-12-08T09:59:30.000Z'), 'just now');
    expect(freshness(now, '2026-12-08T09:48:00.000Z'), '12 min ago');
    expect(freshness(now, '2026-12-08T07:00:00.000Z'), '3 h ago');
    expect(freshness(now, '2026-12-06T09:00:00.000Z'), '2 days ago');
    expect(isStale(now, '2026-12-08T07:30:00.000Z'), isFalse);
    expect(isStale(now, '2026-12-08T06:30:00.000Z'), isTrue);
    expect(isStale(now, null), isTrue);
    expect(span(const DateRange('', '2026-12-08')), ('2025-12-08', '2026-12-08'));
  });

  testWidgets('first sign-in: the temporary password must be changed, then the dashboard shows every branch',
      (tester) async {
    screen(tester, wide: true);
    final hq = Hq();
    final temporary = await hq.store.addOwner(hq.org, 'ravi', 'Ravi Kumar');
    final state = await hq.app();
    await tester.pumpWidget(OwnerApp(state: state));

    await signIn(tester, 'ravi', 'not-it-at-all');
    expect(find.text('Incorrect username or password.'), findsOneWidget);
    await type(tester, 'Head-office address', 'http://hq.example.com');
    await type(tester, 'Password', temporary);
    await tap(tester, find.widgetWithText(FilledButton, 'Sign in'));
    expect(find.text('The head-office address must start with https://.'), findsOneWidget);

    await signIn(tester, 'ravi', temporary);
    expect(find.text('Choose your password'), findsOneWidget);
    await type(tester, 'Current (temporary) password', temporary);
    await type(tester, 'New password', 'new-secret-1');
    await type(tester, 'New password again', 'new-secret-2');
    await tap(tester, find.widgetWithText(FilledButton, 'Change password'));
    expect(find.text('The two new passwords are not the same.'), findsOneWidget);
    await type(tester, 'New password again', 'new-secret-1');
    await tap(tester, find.widgetWithText(FilledButton, 'Change password'));

    expect(find.text('Dashboard'), findsWidgets);
    expect(branchRow('Main'), findsOneWidget);
    expect(branchRow('KPHB'), findsOneWidget);
    expect(find.descendant(of: find.byType(StatTiles), matching: find.text('₹1,450')), findsOneWidget,
        reason: "today's takings at both branches");
    expect(find.text('Dolo 650'), findsOneWidget, reason: 'low at Main');
    expect(state.prefs.getString(Keys.token), isNotNull, reason: 'kept for the next launch');
  });

  testWidgets('a branch opens with its own dashboard', (tester) async {
    screen(tester, wide: true);
    final hq = Hq();
    await tester.pumpWidget(OwnerApp(state: await signedIn(hq)));
    await tester.pumpAndSettle();
    await tap(tester, branchRow('Main'));
    expect(find.byType(BackButton), findsOneWidget);
    expect(find.text('Recent bills'), findsOneWidget);
    expect(find.text('S1'), findsOneWidget);
    expect(find.text('S2'), findsOneWidget);
    expect(find.text('₹1,250'), findsWidgets);
  });

  testWidgets('stock across branches, on a phone, and only the low stock', (tester) async {
    screen(tester, wide: false);
    final hq = Hq();
    await tester.pumpWidget(OwnerApp(state: await signedIn(hq), compact: true));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Stock'));
    expect(find.text('Dolo 650'), findsOneWidget, reason: 'one row for the barcode at both branches');
    expect(find.text('Pan-D'), findsOneWidget);
    expect(find.textContaining('KPHB: ${formatStock(200, 10)}'), findsOneWidget);
    await tap(tester, find.text('Low stock'));
    expect(find.text('Pan-D'), findsNothing);
    expect(find.text('Dolo 650'), findsOneWidget);
  });

  testWidgets('sales by branch for the last 7 days', (tester) async {
    screen(tester, wide: true);
    final hq = Hq();
    await tester.pumpWidget(OwnerApp(state: await signedIn(hq)));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Sales'));
    expect(find.text('Sales by branch'), findsOneWidget);
    expect(find.text('₹1,500'), findsOneWidget, reason: 'both branches, both days');
    expect(find.text('Cash ₹1,250 · UPI ₹50'), findsOneWidget, reason: 'the largest first');
  });

  testWidgets('a sign-in that ends sends the owner back to sign in, saying why', (tester) async {
    screen(tester, wide: true);
    final hq = Hq();
    final state = await signedIn(hq);
    await tester.pumpWidget(OwnerApp(state: state));
    await tester.pumpAndSettle();
    await tap(tester, branchRow('Main'));

    await hq.store.resetPassword('ravi');
    await tap(tester, find.widgetWithText(OutlinedButton, 'Refresh'));
    expect(find.text('Your sign-in has ended. Sign in again.'), findsOneWidget);
    expect(find.byType(BackButton), findsNothing, reason: 'the branch page is closed too');
    expect(state.prefs.getString(Keys.token), isNull);
  });

  testWidgets('signing out from the account menu', (tester) async {
    screen(tester, wide: false);
    final hq = Hq();
    final state = await signedIn(hq);
    await tester.pumpWidget(OwnerApp(state: state, compact: true));
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip('Account'));
    expect(find.text('Ravi Kumar (owner)'), findsOneWidget);
    await tap(tester, find.text('Sign out'));
    expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);
    expect(find.text('Your sign-in has ended. Sign in again.'), findsNothing);
    final token = state.api.token;
    expect(token, isNull);
  });

  test('a saved sign-in is used at the next launch; a refused answer reads as the server put it', () async {
    final hq = Hq();
    final first = await signedIn(hq);
    final again = await hq.app(saved: {
      Keys.server: server,
      Keys.token: first.api.token!,
      Keys.user: first.prefs.getString(Keys.user)!,
    });
    expect(again.signedIn, isTrue);
    expect((await again.api.dashboard('2026-12-08')).objects('branches'), hasLength(2));
    await expectLater(again.api.sales('2026-12-08', '2026-12-01'),
        throwsA(isA<ApiError>().having((e) => e.message, 'message', 'The end date is before the start date.')));
  });
}
