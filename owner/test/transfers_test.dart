// The owner's Transfers: a new transfer from Main's stock, cancelling one, and one that arrived short.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix_hq_server/store.dart';
import 'package:phoebix_owner/ui/app.dart';
import 'package:phoebix_sync_protocol/sync_protocol.dart';

import 'owner_test.dart' show screen, signedIn, tap, type;
import 'support.dart';

/// Chooses [item] in the dropdown labelled [label].
Future<void> choose(WidgetTester tester, String label, String item) async {
  await tap(tester, find.widgetWithText(DropdownButtonFormField<String>, label));
  await tap(tester, find.text(item).last);
}

void main() {
  testWidgets("a new transfer is made from Main's stock and waits for Main to dispatch it", (tester) async {
    screen(tester, wide: true);
    final hq = Hq();
    await tester.pumpWidget(OwnerApp(state: await signedIn(hq)));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Transfers'));
    expect(find.text('No transfers yet. Start one with New transfer.'), findsOneWidget);

    await tap(tester, find.widgetWithText(FilledButton, 'New transfer'));
    await choose(tester, 'From', 'Main');
    await choose(tester, 'To', 'KPHB');
    expect(find.text('Dolo 650'), findsOneWidget);
    await tap(tester, find.text('Pan-D'));
    await type(tester, 'Packs', '2');
    await type(tester, 'Note (optional)', 'for the weekend');
    await tap(tester, find.widgetWithText(FilledButton, 'Send transfer'));

    expect(find.text('TR-0001'), findsOneWidget, reason: 'back on the list');
    expect(find.text('Requested'), findsWidgets);
    final command = hq.store.commandsFor(hq.main).single;
    expect(command.data['note'], 'for the weekend');
    expect(command.data['lines'], [allOf(containsPair('name', 'Pan-D'), containsPair('units', 20))]);
  });

  testWidgets('more than the branch has is refused with the reason; a requested transfer can be cancelled',
      (tester) async {
    screen(tester, wide: true);
    final hq = Hq();
    await tester.pumpWidget(OwnerApp(state: await signedIn(hq)));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Transfers'));
    await tap(tester, find.widgetWithText(FilledButton, 'New transfer'));
    await choose(tester, 'From', 'Main');
    await choose(tester, 'To', 'KPHB');
    await tap(tester, find.text('Pan-D'));
    await type(tester, 'Packs', '9');
    await tap(tester, find.widgetWithText(FilledButton, 'Send transfer'));
    expect(find.textContaining('Pan-D: only 4 '), findsOneWidget);

    await type(tester, 'Packs', '1');
    await tap(tester, find.widgetWithText(FilledButton, 'Send transfer'));
    await tap(tester, find.text('TR-0001'));
    await tap(tester, find.widgetWithText(OutlinedButton, 'Cancel transfer'));
    await tap(tester, find.widgetWithText(FilledButton, 'Cancel transfer'));
    expect(find.textContaining('Cancelled by ravi'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Cancel transfer'), findsNothing);
  });

  testWidgets('a transfer that arrived short shows what was asked for, sent and received', (tester) async {
    screen(tester, wide: true);
    final hq = Hq();
    final state = await signedIn(hq);
    final owner = hq.store.ownerFor(state.api.token!);
    final transfer = hq.store.createTransfer(owner, from: hq.main.id, to: hq.kphb.id,
        lines: [{'productId': 'P2', 'units': 30}]);
    Change moved(String status, {List<Object?> sent = const [], List<Object?> received = const []}) =>
        row(10, Entity.transfer, transfer['id']! as String, {'status': status, 'sent_json': jsonEncode(sent),
            'received_json': jsonEncode(received), 'dispatched_by': 'cashier', 'received_by': 'kphb'});
    final sent = [{'line': 0, 'name': 'Pan-D', 'batch': 'B40', 'expiry': '2030-01-01', 'units': 30, 'unitsPerPack': 10}];
    hq.store.store(hq.main, PushRequest([moved(TransferStatus.inTransit, sent: sent)]));
    hq.store.store(hq.kphb, PushRequest([moved(TransferStatus.received, sent: sent, received: [{'line': 0, 'units': 25}])]));

    await tester.pumpWidget(OwnerApp(state: state));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Transfers'));
    await tap(tester, find.text('TR-0001'));
    expect(find.textContaining('Main → KPHB · Received'), findsOneWidget);
    expect(find.textContaining('Dispatched by cashier'), findsOneWidget);
    expect(find.text('3 strips'), findsNWidgets(2), reason: 'asked and sent');
    expect(find.text('2 strips + 5 tabs'), findsOneWidget, reason: 'received');
  });
}
