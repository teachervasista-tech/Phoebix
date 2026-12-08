// The PC's own screens from M5: activating the licence before sign-in, the licence panel, backing up from
// Settings, and saving the PhonePe keys.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/api/api.dart';
import 'package:phoebix/services/container.dart';
import 'package:phoebix/services/licensing.dart';
import 'package:phoebix/ui/app.dart';
import 'package:phoebix_sync_protocol/sync_protocol.dart';

import 'hq_support.dart';
import 'keygen_fake.dart';
import 'support.dart';
import 'ui_support.dart';

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('phoebix-pc-ui'));
  tearDown(() => tmp.deleteSync(recursive: true));

  testWidgets('desktop: the licence is activated before sign-in, then shown in Settings', (tester) async {
    desktop(tester);
    final now = DateTime.utc(2026, 11, 28, 9);
    final keygen = FakeKeygen(() => now);
    final services = (await tester.runAsync(() async {
      await keygen.init();
      keygen.addLicense('KEY-UI-0001');
      final shop = await demoShop();
      final license = LicenseService('${tmp.path}${Platform.pathSeparator}license', fingerprint: 'd' * 64,
          transport: keygen.transport, accountId: account, publicKeyHex: keygen.publicHex, clock: () => now);
      final services = Services(shop.db, gateway: FakeGateway(), license: license, hasher: fastHash);
      await services.admin();
      await services.auth.changePassword('admin123', 'counter-2026');
      services.auth.logout();
      return services;
    }))!;
    final api = LocalApi(services);
    final status = (await tester.runAsync(() => api.record('license.status')))!;
    await tester.pumpWidget(PhoebixApp(api: api, licence: status));
    await settle(tester);
    expect(find.text('Activate this computer'), findsOneWidget);
    expect(find.byKey(const Key('login-username')), findsNothing);

    await tester.enterText(find.byKey(const Key('licence-key')), 'WRONG');
    await tester.tap(find.byKey(const Key('licence-activate')));
    await settle(tester);
    expect(find.textContaining('does not exist'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('licence-key')), 'KEY-UI-0001');
    await tester.tap(find.byKey(const Key('licence-activate')));
    await settle(tester);
    expect(find.byKey(const Key('login-username')), findsOneWidget);

    await signIn(tester, 'admin', 'counter-2026');
    await openPage(tester, 'Settings');
    await tester.ensureVisible(find.byKey(const Key('licence-status')));
    final text = tester.widget<Text>(find.byKey(const Key('licence-status'))).data!;
    expect(text, contains('Licensed · Test Pharmacy'));
    expect(text, contains('…I-0001'), reason: 'only the end of the key is shown');

    // The licence is suspended: the next check sends the PC back to the activation screen.
    keygen.licenses['KEY-UI-0001']!['status'] = 'SUSPENDED';
    await tester.tap(find.text('Check licence now'));
    await settle(tester);
    expect(find.text('Activate this computer'), findsOneWidget);
    expect(find.textContaining('suspended'), findsOneWidget);
  });

  testWidgets('desktop: back up now from Settings, and save the PhonePe keys', (tester) async {
    desktop(tester);
    final backups = '${tmp.path}${Platform.pathSeparator}backups';
    final services = (await tester.runAsync(() async {
      final shop = await demoShop();
      final services = Services(shop.db, backupDir: backups, hasher: fastHash);
      await services.admin();
      await services.auth.changePassword('admin123', 'counter-2026');
      services.auth.logout();
      return services;
    }))!;
    await tester.pumpWidget(PhoebixApp(api: LocalApi(services)));
    await signIn(tester, 'admin', 'counter-2026');
    expect(find.text('No backup has been taken yet'), findsOneWidget, reason: 'the dashboard warns');
    await openPage(tester, 'Settings');
    expect(find.text('No backup has been taken yet.'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('backup-now')));
    await tester.tap(find.byKey(const Key('backup-now')));
    // A real backup (copy and zip): wait for it rather than a fixed time, which a busy test machine can outrun.
    String backupStatus() => tester.widget<Text>(find.byKey(const Key('backup-status'))).data!;
    for (var i = 0; i < 40 && !backupStatus().startsWith('Last backup '); i++) {
      await settle(tester);
    }
    final status = backupStatus();
    expect(status, startsWith('Last backup '));
    expect(status, endsWith('· OK'));
    expect(Directory(backups).listSync().where((f) => f.path.endsWith('.zip')), hasLength(1));

    await tester.ensureVisible(find.byKey(const Key('save-phonepe')));
    expect(find.textContaining('Off: enter all three keys'), findsOneWidget);
    await fill(tester, 'Client ID', 'M22TEST');
    await fill(tester, 'Client version', '1');
    await fill(tester, 'Client secret', 'secret-value');
    await tester.tap(find.byKey(const Key('save-phonepe')));
    await settle(tester);
    expect(find.textContaining('On: the New Sale page offers UPI'), findsOneWidget);
    expect(services.payments.isConfigured(), isTrue);
    expect(find.text('secret-value'), findsNothing, reason: 'the secret is not shown again');
  });

  testWidgets('desktop: Settings connects the PC to a head office, shows how sending goes, and disconnects',
      (tester) async {
    desktop(tester);
    final hq = Hq();
    final services = (await tester.runAsync(() async {
      final shop = await demoShop();
      final services = Services(shop.db, gateway: FakeGateway(), hasher: fastHash, hqTransport: hq.transport,
          appVersion: '2.1.0');
      await services.admin();
      await services.auth.changePassword('admin123', 'counter-2026');
      services.auth.logout();
      return services;
    }))!;
    await tester.pumpWidget(PhoebixApp(api: LocalApi(services)));
    await signIn(tester, 'admin', 'counter-2026');
    await openPage(tester, 'Settings');

    await tester.ensureVisible(find.byKey(const Key('hq-connect')));
    await tester.enterText(find.byKey(const Key('hq-server')), 'http://hq.example.com');
    await tester.enterText(find.byKey(const Key('hq-code')), formatEnrolCode(hq.code(branch: 'KPHB')));
    await tester.tap(find.byKey(const Key('hq-connect')));
    await settle(tester);
    expect(find.textContaining('must start with https://'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('hq-server')), server);
    await tester.tap(find.byKey(const Key('hq-connect')));
    for (var i = 0; i < 4; i++) {
      await settle(tester);
    }
    await tester.ensureVisible(find.byKey(const Key('hq-status')));
    final status = tester.widget<Text>(find.byKey(const Key('hq-status'))).data!;
    expect(status, contains('Connected to Sri Sai Pharmacy as KPHB'));
    expect(status, contains('nothing waiting'));
    expect(hq.records()['product'], isNotEmpty);

    await tester.tap(find.text('Disconnect…'));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Disconnect'));
    await settle(tester);
    expect(find.byKey(const Key('hq-connect')), findsOneWidget);
    expect(hq.store.branches(hq.org).single['revoked_at'], isNotNull);
  });
}
