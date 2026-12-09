// Alerts in the owner app: the unread badge, the list marked seen when opened, the refund setting, and this
// browser's notifications turned on and off (with a stand-in for the browser).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/text.dart';
import 'package:phoebix_hq_server/store.dart';
import 'package:phoebix_hq_server/webpush.dart';
import 'package:phoebix_owner/api.dart';
import 'package:phoebix_owner/push.dart';
import 'package:phoebix_owner/state.dart';
import 'package:phoebix_owner/ui/app.dart';
import 'package:phoebix_sync_protocol/sync_protocol.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'owner_test.dart' show screen, signedIn, tap, type;
import 'support.dart';

/// A bill cancelled at [branch] today.
void cancel(Hq hq, Branch branch, int seq, String id) => hq.store.store(branch,
    PushRequest([row(seq, Entity.sale, id, {...bill(seq, today(), 25000), 'status': 'Cancelled'})]));

Finder rail(String label) => find.descendant(of: find.byType(NavigationRail), matching: find.text(label));

Finder badge(String count) => find.descendant(of: find.byType(Badge), matching: find.text(count));

/// A browser that says yes.
class FakePush implements BrowserPush {
  String? subscribed;

  @override
  bool get supported => true;

  @override
  Future<String?> endpoint() async => subscribed;

  @override
  Future<Json> subscribe(String key) async {
    expect(key, isNotEmpty);
    subscribed = 'https://push.test/browser';
    return {'endpoint': subscribed, 'keys': {'p256dh': VapidKeys.generate().publicKeyText,
        'auth': b64url(List.filled(16, 3))}};
  }

  @override
  Future<String?> unsubscribe() async {
    final endpoint = subscribed;
    subscribed = null;
    return endpoint;
  }
}

void main() {
  testWidgets('new alerts show on the rail and are marked seen when opened; owners set the refund', (tester) async {
    screen(tester, wide: true);
    final hq = Hq();
    cancel(hq, hq.kphb, 10, 'K-0042');
    final state = await signedIn(hq);
    await tester.pumpWidget(OwnerApp(state: state));
    await tester.pumpAndSettle();
    expect(badge('2'), findsOneWidget, reason: "Main's Dolo 650 is low, and KPHB cancelled a bill");

    await tap(tester, rail('Alerts'));
    expect(find.text('Dolo 650 is low at Main'), findsOneWidget);
    expect(find.text('Bill K-0042 cancelled at KPHB'), findsOneWidget);
    expect(find.text('New'), findsNWidgets(2));
    expect(state.unread, 0);
    expect(badge('2'), findsNothing);

    await tap(tester, find.text('Open now'));
    expect(find.text('Bill K-0042 cancelled at KPHB'), findsNothing);
    expect(find.text('Dolo 650 is low at Main'), findsOneWidget);
    expect(find.text('Notify this browser'), findsNothing, reason: 'not on the web');

    await tap(tester, find.text('Settings'));
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '1000');
    await type(tester, 'Raise refunds of (₹) or more', 'lots');
    await tap(tester, find.widgetWithText(FilledButton, 'Save'));
    expect(find.text('The refund amount must be a number.'), findsOneWidget);
    await type(tester, 'Raise refunds of (₹) or more', '500');
    await tap(tester, find.widgetWithText(FilledButton, 'Save'));
    expect(find.text('Alert settings saved.'), findsOneWidget);
    expect(hq.store.alertSettings(hq.store.ownerFor(state.api.token!))['refundOver'], 50000);

    // Seen here, so not new when the app asks again; a later one is.
    cancel(hq, hq.main, 11, 'B-0099');
    await state.refreshAlerts();
    await tester.pumpAndSettle();
    expect(state.unread, 1);
  });

  testWidgets('on a phone the bell opens the alerts', (tester) async {
    screen(tester, wide: false);
    final hq = Hq();
    final state = await signedIn(hq);
    await tester.pumpWidget(OwnerApp(state: state, compact: true));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Alerts: 1 new'), findsOneWidget);
    expect(find.text('Settings'), findsNothing, reason: 'not open yet');

    await tap(tester, find.byTooltip('Alerts: 1 new'));
    expect(find.text('Dolo 650 is low at Main'), findsOneWidget);
    await tap(tester, find.byTooltip('Back'));
    expect(find.byTooltip('Alerts'), findsOneWidget);
  });

  testWidgets('this browser is notified once turned on, and not after signing out', (tester) async {
    screen(tester, wide: true);
    final hq = Hq();
    final temporary = await hq.store.addOwner(hq.org, 'ravi', 'Ravi Kumar');
    SharedPreferences.setMockInitialValues({});
    final browser = FakePush();
    final state = OwnerState(OwnerApi(hq.client), await SharedPreferences.getInstance(), defaultServer: () => '',
        push: browser);
    await state.signIn(server, 'ravi', temporary);
    await state.changePassword(temporary, 'new-secret-1', 'new-secret-1');
    await tester.pumpWidget(OwnerApp(state: state));
    await tester.pumpAndSettle();
    await tap(tester, rail('Alerts'));
    hq.store.takeNotifications();

    await tap(tester, find.byType(Switch));
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    cancel(hq, hq.main, 10, 'B-0100');
    expect([for (final (target, message) in hq.store.takeNotifications()) (target.endpoint, message['title'])],
        [('https://push.test/browser', 'Bill B-0100 cancelled at Main')]);

    await state.signOut();
    await tester.pumpAndSettle();
    expect(browser.subscribed, isNull);
    cancel(hq, hq.main, 11, 'B-0101');
    expect(hq.store.takeNotifications(), isEmpty);
  });
}
