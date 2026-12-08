// Settings: store profile (and the menu shows the new name), bank details checked, the phones & tablets switch,
// and removing a paired device. Also every page opens cleanly on the desktop and on a phone, with 48 dp tap targets.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/ui/app.dart';
import 'package:phoebix/ui/state.dart';

import 'ui_support.dart';

void main() {
  testWidgets('desktop: the store profile is checked and saved, and the menu shows the new name', (tester) async {
    desktop(tester);
    final api = await openAsAdmin(tester, 'Settings');
    await fill(tester, 'Store name', 'Sanjeevani Medicals');
    await fill(tester, 'GSTIN', '12345');
    await tester.tap(find.byKey(const Key('save-store')));
    await settle(tester);
    expect(find.text('Enter a valid 15-character GSTIN or leave it blank.'), findsOneWidget);

    await fill(tester, 'GSTIN', '');
    await tester.tap(find.byKey(const Key('save-store')));
    await settle(tester);
    expect(api.services.settings.store()['name'], 'Sanjeevani Medicals');
    expect(find.textContaining('Sanjeevani Medicals ·'), findsOneWidget); // the menu's store line
  });

  testWidgets('desktop: bank details must be complete; the hub port is checked', (tester) async {
    desktop(tester);
    final api = await openAsAdmin(tester, 'Settings');
    await fill(tester, 'Bank name', 'HDFC Bank');
    await tester.tap(find.byKey(const Key('save-bank')));
    await settle(tester);
    expect(find.text('Enter account holder, bank, account number and IFSC together.'), findsOneWidget);

    await fill(tester, 'Account holder', 'Sanjeevani Medicals');
    await fill(tester, 'Account number', '50100012345678');
    await fill(tester, 'IFSC', 'HDFC0001234');
    await tester.tap(find.byKey(const Key('save-bank')));
    await settle(tester);
    expect(api.services.settings.bank()['ifsc'], 'HDFC0001234');

    await tester.ensureVisible(find.widgetWithText(TextField, 'Port'));
    await fill(tester, 'Port', '80');
    await tester.tap(find.widgetWithText(OutlinedButton, 'Save'));
    await settle(tester);
    expect(find.text('Choose a port between 1024 and 65535.'), findsOneWidget);
    await tester.tap(find.text('Allow phones and tablets'));
    await fill(tester, 'Port', '8800');
    await tester.tap(find.widgetWithText(OutlinedButton, 'Save'));
    await settle(tester);
    expect(api.services.devices.hubSettings(), {'enabled': true, 'port': 8800});
  });

  testWidgets('desktop: a paired device is removed', (tester) async {
    desktop(tester);
    final api = (await tester.runAsync(readyShop))!;
    await tester.pumpWidget(PhoebixApp(api: api));
    await signIn(tester, 'admin', 'counter-2026');
    final code = api.services.devices.startPairing()['code']! as String;
    api.services.devices.completePairing(code, 'Counter tablet');
    await openPage(tester, 'Settings');
    expect(find.text('Counter tablet'), findsOneWidget);
    await tester.ensureVisible(find.text('Counter tablet'));
    await tester.tap(find.text('Counter tablet'));
    await settle(tester);
    await tester.ensureVisible(find.text('Remove device'));
    await tester.tap(find.text('Remove device'));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await settle(tester);
    expect(find.text('Removed'), findsOneWidget);
    expect(api.services.devices.deviceForToken('anything'), isNull);
  });

  for (final (size, setUp) in [('desktop', desktop), ('phone', phone), ('phone on its side', phoneLandscape)]) {
    testWidgets('$size: every page opens without an error', (tester) async {
      setUp(tester);
      await openAsAdmin(tester, 'Dashboard');
      // Head-office pages show only once the PC is connected: transfers_ui_test.dart opens those.
      for (final page in pages.where((p) => !p.headOffice)) {
        await openPage(tester, page.label);
        expect(tester.takeException(), isNull, reason: page.label);
        // On a phone every button, field and row is at least 48 x 48 dp, Android's accessibility minimum.
        if (size != 'desktop') await expectLater(tester, meetsGuideline(androidTapTargetGuideline), reason: page.label);
      }
    });
  }
}
