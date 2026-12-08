// Branch staff in the owner app: adding a cashier with a temporary password shown once, switching an account off
// and giving it a new password, and a manager who looks after only their branch.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix_core/security.dart';
import 'package:phoebix_hq_server/store.dart';
import 'package:phoebix_owner/ui/app.dart';
import 'package:phoebix_sync_protocol/sync_protocol.dart';

import 'owner_test.dart' show screen, signedIn, tap, type;
import 'support.dart';

/// Main sends its two accounts; KPHB its one.
void sendAccounts(Hq hq) {
  Change account(int seq, int id, String username, String name, String role) => row(seq, Entity.user, '$id', {
        'username': username, 'name': name, 'role': role, 'must_change_password': 0, 'active': 1,
        'created_at': '2026-12-01T09:00:00Z'});
  hq.store.store(hq.main, PushRequest([account(10, 1, 'admin', 'Main Admin', 'admin'),
      account(11, 2, 'cashier', 'Kiran', 'staff')]));
  hq.store.store(hq.kphb, PushRequest([account(10, 1, 'admin', 'KPHB Admin', 'admin')]));
}

/// The temporary password shown in the dialog.
String shownPassword(WidgetTester tester) => tester.widget<SelectableText>(find.byType(SelectableText)).data!;

void main() {
  testWidgets('a cashier is added at KPHB and the temporary password is shown once', (tester) async {
    screen(tester, wide: true);
    final hq = Hq();
    sendAccounts(hq);
    await tester.pumpWidget(OwnerApp(state: await signedIn(hq)));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Staff'));
    expect(find.text('Kiran'), findsOneWidget);
    expect(find.text('KPHB Admin'), findsOneWidget);

    await tap(tester, find.widgetWithText(FilledButton, 'Add staff'));
    await tap(tester, find.widgetWithText(DropdownButtonFormField<String>, 'Branch'));
    await tap(tester, find.text('KPHB').last);
    await type(tester, 'Full name', 'Asha Rao');
    await type(tester, 'Username', 'a');
    await tap(tester, find.widgetWithText(FilledButton, 'Add account'));
    expect(find.text('A username is 3-32 letters, digits, dots, dashes or underscores.'), findsOneWidget);
    await type(tester, 'Username', 'asha');
    await tap(tester, find.widgetWithText(FilledButton, 'Add account'));

    expect(find.text('Temporary password'), findsOneWidget);
    final password = shownPassword(tester);
    final sent = hq.store.commandsFor(hq.kphb).single.data;
    expect(await verifyPassword(password, sent[BranchUser.passwordHash]! as String), isTrue);
    await tap(tester, find.text('Done'));
    expect(find.text('On its way: New account asha (Asha Rao, cashier)'), findsOneWidget);
  });

  testWidgets("Main's cashier is switched off and given a new password", (tester) async {
    screen(tester, wide: true);
    final hq = Hq();
    sendAccounts(hq);
    await tester.pumpWidget(OwnerApp(state: await signedIn(hq)));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Staff'));

    await tap(tester, find.text('Kiran'));
    await tap(tester, find.text('Switch off'));
    await tap(tester, find.widgetWithText(FilledButton, 'Switch off'));
    expect(find.text('On its way: Switch cashier off'), findsOneWidget);
    expect(hq.store.commandsFor(hq.main).single.data, containsPair('active', false));

    await tap(tester, find.text('Kiran'));
    await tap(tester, find.text('New password'));
    await tap(tester, find.widgetWithText(FilledButton, 'New password'));
    final password = shownPassword(tester);
    expect(await verifyPassword(password, hq.store.commandsFor(hq.main).last.data[BranchUser.passwordHash]! as String),
        isTrue);
    await tap(tester, find.text('Done'));
    expect(find.text('On its way: New password for cashier'), findsOneWidget);

    // Switching off Main's only administrator is refused with the reason.
    await tap(tester, find.text('Main Admin'));
    await tap(tester, find.text('Switch off'));
    await tap(tester, find.widgetWithText(FilledButton, 'Switch off'));
    expect(find.text('Main needs at least one active administrator.'), findsOneWidget);
  });

  testWidgets('a manager sees and looks after only the branches given to them', (tester) async {
    screen(tester, wide: true);
    final hq = Hq();
    sendAccounts(hq);
    final temporary = await hq.store.addOwner(hq.org, 'suma', 'Suma', role: 'manager', branchIds: [hq.kphb.id]);
    final state = await hq.app();
    await state.signIn(server, 'suma', temporary);
    await state.changePassword(temporary, 'new-secret-1', 'new-secret-1');
    await tester.pumpWidget(OwnerApp(state: state));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Staff'));
    expect(find.text('KPHB Admin'), findsOneWidget);
    expect(find.text('Kiran'), findsNothing);
  });
}
