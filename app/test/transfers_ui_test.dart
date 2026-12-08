// The Transfers page: only on a PC connected to a head office; an outgoing transfer is dispatched from it.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/api/api.dart';
import 'package:phoebix/ui/app.dart';
import 'package:phoebix_sync_protocol/sync_protocol.dart';

import 'transfer_test.dart' show Chain, stockOf;
import 'ui_support.dart';

void main() {
  testWidgets('desktop: Main dispatches what the owner asked for from Transfers', (tester) async {
    desktop(tester);
    final (chain, name, before) = (await tester.runAsync(() async {
      final chain = await Chain.make();
      final product = chain.main.inventory.products().firstWhere((p) => (p['stock']! as int) >= 30);
      chain.ask(product['id']! as String, 20);
      await chain.main.hq.pushPending();
      await chain.main.auth.changePassword('admin123', 'counter-2026');
      chain.main.auth.logout();
      return (chain, product['name']! as String, product['stock']! as int);
    }))!;
    await tester.pumpWidget(PhoebixApp(api: LocalApi(chain.main)));
    await signIn(tester, 'admin', 'counter-2026');
    expect(find.text('1 waiting'), findsOneWidget, reason: 'the menu says a transfer waits');

    await openPage(tester, 'Transfers');
    await tester.tap(find.text('Outgoing (1)'));
    await settle(tester);
    expect(find.text('To dispatch'), findsOneWidget);
    await tester.tap(find.text('TR-0001'));
    await settle(tester);
    expect(find.text(name), findsOneWidget);
    expect(find.textContaining(RegExp(r'^asked ')), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Dispatch'));
    await settle(tester);

    expect(find.text('In transit'), findsOneWidget);
    expect(find.text('1 waiting'), findsNothing);
    expect(stockOf(chain.main, name), before - 20);
    expect(chain.main.transfers.list().single['status'], TransferStatus.inTransit);
  });

  testWidgets('desktop: a single shop has no Transfers page', (tester) async {
    desktop(tester);
    await openAsAdmin(tester, 'Dashboard');
    expect(find.text('Transfers'), findsNothing);
  });
}
