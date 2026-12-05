// The registration screens on a new, unlicensed PC: four steps, then licence activation.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/api/api.dart';
import 'package:phoebix/data/database.dart';
import 'package:phoebix/services/bootstrap.dart';
import 'package:phoebix/services/container.dart';
import 'package:phoebix/services/licensing.dart';
import 'package:phoebix/ui/activation.dart';
import 'package:phoebix/ui/app.dart';

import 'keygen_fake.dart';
import 'registration_test.dart' show FakeRelay, business, store;
import 'support.dart';
import 'ui_support.dart';

void main() {
  late Directory root;
  late FakeRelay relay;

  setUp(() => root = Directory.systemTemp.createTempSync('phoebix-registration-ui'));
  tearDown(() => root.deleteSync(recursive: true));

  /// Phoebix opened on a new PC that has no licence.
  Future<LocalApi> openNewPc(WidgetTester tester) async {
    desktop(tester);
    relay = FakeRelay();
    final api = (await tester.runAsync(() async {
      final now = DateTime.utc(2026, 12, 5, 9);
      final keygen = FakeKeygen(() => now);
      await keygen.init();
      final licence = LicenseService(root.path, fingerprint: 'f' * 64, transport: keygen.transport,
          accountId: account, publicKeyHex: keygen.publicHex, clock: () => now);
      await licence.status();
      final db = Database.memory();
      await bootstrap(db, hasher: fastHash);
      return LocalApi(Services(db, license: licence, hasher: fastHash, relay: relay.call,
          relayUrl: 'https://script.google.com/macros/s/test/exec'));
    }))!;
    final (licence, registration) = (await tester.runAsync(
        () async => (await api.record('license.status'), await api.record('registration.status'))))!;
    await tester.pumpWidget(PhoebixApp(api: api, licence: licence, registration: registration));
    await settle(tester);
    return api;
  }

  Future<void> fill(WidgetTester tester, String group, Map<String, String> values) async {
    for (final e in values.entries) {
      if (e.key == 'businessType') continue;
      await tester.enterText(find.byKey(Key('registration-$group-${e.key}')), e.value);
    }
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.tap(find.byKey(Key(key)));
    await settle(tester);
  }

  Future<void> walkToReview(WidgetTester tester) async {
    expect(find.text('Step 1 of 4: Business'), findsOneWidget);
    await tapKey(tester, 'registration-next');
    expect(find.textContaining('owner name are required'), findsOneWidget, reason: 'an empty step does not pass');
    await fill(tester, 'business', business);
    await tapKey(tester, 'registration-next');
    expect(find.text('Step 2 of 4: Store'), findsOneWidget);
    await fill(tester, 'store', store);
    await tapKey(tester, 'registration-next');
    expect(find.text('Step 3 of 4: Bank account'), findsOneWidget);
    await tapKey(tester, 'registration-skip-bank');
    expect(find.text('Step 4 of 4: Review'), findsOneWidget);
    expect(find.text('Lakshmi Pharmacy'), findsOneWidget);
    expect(find.text('Not given'), findsOneWidget);
  }

  testWidgets('a new PC registers the shop, then shows licence activation', (tester) async {
    await openNewPc(tester);
    await walkToReview(tester);
    await tapKey(tester, 'registration-submit');

    expect(find.byType(ActivationPage), findsOneWidget);
    expect(find.byKey(const Key('registration-sent')), findsOneWidget);
    expect(relay.posts.single.$2['subject'], 'Activation request - Lakshmi Pharmacy - Ravi Kumar');
  });

  testWidgets('offline: the shop can try again or go on to activation and send it from there', (tester) async {
    await openNewPc(tester);
    await walkToReview(tester);
    relay.offline = true;
    await tapKey(tester, 'registration-submit');
    expect(find.text('Registration saved, email not sent'), findsOneWidget);

    await tapKey(tester, 'registration-retry');
    expect(find.text('Registration saved, email not sent'), findsOneWidget);
    await tapKey(tester, 'registration-continue');
    expect(find.byType(ActivationPage), findsOneWidget);
    expect(find.byKey(const Key('registration-sent')), findsNothing);

    relay.offline = false;
    await tapKey(tester, 'registration-send-again');
    expect(find.byKey(const Key('registration-sent')), findsOneWidget);
    expect(relay.posts, hasLength(1));
  });
}
