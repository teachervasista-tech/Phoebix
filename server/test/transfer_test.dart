import 'dart:convert';

import 'package:phoebix_sync_protocol/sync_protocol.dart';
import 'package:test/test.dart';

import 'support.dart';

const transfers = '$ownerPath/transfers';

/// The transfers table row a branch pushes for [transfer] once it has moved it on.
Change transferRow(int seq, Map<String, Object?> transfer, String status, {List<Object?> sent = const [],
    List<Object?> received = const []}) =>
    row(seq, Entity.transfer, transfer['id']! as String, {
      'status': status, 'sent_json': jsonEncode(sent), 'received_json': jsonEncode(received),
      'dispatched_by': 'cashier', 'dispatched_at': '2026-12-08T10:00:00Z', 'received_by': 'kphb.admin',
      'received_at': '2026-12-08T15:00:00Z',
    });

/// A pharmacy with Main (100 strips of Dolo 650 in stock) and KPHB, and its owner: the two branch tokens, the
/// branch ids and the owner's session.
Future<(String, String, Map<String, String>, String)> pharmacy(Hq hq) async {
  final org = hq.store.createOrg('Sri Sai Pharmacy');
  final main = await hq.enrolled(org: org);
  final kphb = await hq.enrolled(org: org, branch: 'KPHB');
  await hq.push(main, [
    row(1, Entity.product, 'P1', product('Dolo 650', barcode: '8901')),
    row(2, Entity.batch, 'B1', batch('P1', 600, '2027-06-01')),
    row(3, Entity.batch, 'B2', batch('P1', 400, '2028-01-01')),
  ]);
  final ids = {for (final b in hq.store.branches(org)) b['name']! as String: b['id']! as String};
  return (main, kphb, ids, await hq.owner(org));
}

void main() {
  test('a transfer goes from the owner to the sending branch, then to the receiving branch, and back', () async {
    final hq = Hq();
    final (main, kphb, ids, owner) = await pharmacy(hq);

    var (status, reply) = await hq.call('POST', transfers, token: owner, body: {
      'from': ids['Main'], 'to': ids['KPHB'], 'note': 'urgent',
      'lines': [{'productId': 'P1', 'units': 400}],
    });
    expect(status, 201, reason: '$reply');
    final transfer = (reply['transfer']! as Map).cast<String, Object?>();
    expect(transfer, containsPair('id', 'TR-0001'));
    expect(transfer, containsPair('status', TransferStatus.requested));
    expect(transfer['lines'], [containsPair('name', 'Dolo 650')]);

    (status, reply) = await hq.call('GET', commandsPath, token: kphb);
    expect(reply['commands'], isEmpty, reason: 'nothing for the receiving branch until it is dispatched');
    (status, reply) = await hq.call('GET', commandsPath, token: main);
    final commands = commandsFromJson(reply);
    expect(commands.single.kind, CommandKind.transfer);
    expect(commands.single.data, containsPair('status', TransferStatus.requested));
    expect((await hq.call('GET', commandsPath, token: main)).$2['commands'], hasLength(1), reason: 'until confirmed');
    await hq.call('POST', commandsAckPath, token: main, body: {'ids': [commands.single.id]});
    expect((await hq.call('GET', commandsPath, token: main)).$2['commands'], isEmpty);

    final sent = [{'productId': 'P1', 'name': 'Dolo 650', 'batch': 'B600', 'expiry': '2027-06-01', 'units': 300}];
    await hq.push(main, [transferRow(4, transfer, TransferStatus.inTransit, sent: sent)]);
    (status, reply) = await hq.call('GET', '$transfers/TR-0001', token: owner);
    expect(reply['transfer'], containsPair('status', TransferStatus.inTransit));
    expect(reply['transfer'], containsPair('sent', sent));
    expect(reply['transfer'], containsPair('dispatchedBy', 'cashier'));
    (status, reply) = await hq.call('POST', '$transfers/TR-0001/cancel', token: owner);
    expect(status, 409, reason: 'it has left the shelf');

    var incoming = commandsFromJson((await hq.call('GET', commandsPath, token: kphb)).$2);
    expect(incoming.single.data, containsPair('sent', sent));

    final received = [{'index': 0, 'units': 290}];
    await hq.push(kphb, [transferRow(1, transfer, TransferStatus.received, sent: sent, received: received)]);
    (status, reply) = await hq.call('GET', '$transfers/TR-0001', token: owner);
    expect(reply['transfer'], containsPair('status', TransferStatus.received));
    expect(reply['transfer'], containsPair('received', received));
    final told = commandsFromJson((await hq.call('GET', commandsPath, token: main)).$2);
    expect(told.single.data, containsPair('status', TransferStatus.received), reason: 'the sender sees it arrived');

    await hq.push(kphb, [transferRow(2, transfer, TransferStatus.inTransit)]);
    (status, reply) = await hq.call('GET', '$transfers/TR-0001', token: owner);
    expect(reply['transfer'], containsPair('status', TransferStatus.received), reason: 'never moves back');
    incoming = commandsFromJson((await hq.call('GET', commandsPath, token: kphb)).$2);
    expect(incoming, hasLength(1), reason: 'only the earlier, unconfirmed command');
  });

  test('a cancelled transfer that was already dispatched goes on', () async {
    final hq = Hq();
    final (main, kphb, ids, owner) = await pharmacy(hq);
    var (status, reply) = await hq.call('POST', transfers, token: owner, body: {
      'from': ids['Main'], 'to': ids['KPHB'], 'lines': [{'productId': 'P1', 'units': 10}],
    });
    final transfer = (reply['transfer']! as Map).cast<String, Object?>();
    (status, reply) = await hq.call('POST', '$transfers/${transfer['id']}/cancel', token: owner);
    expect(status, 200);
    expect(reply['transfer'], containsPair('status', TransferStatus.cancelled));
    final toMain = commandsFromJson((await hq.call('GET', commandsPath, token: main)).$2);
    expect(toMain.last.data, containsPair('status', TransferStatus.cancelled));

    await hq.push(main, [transferRow(4, transfer, TransferStatus.inTransit)]);
    (status, reply) = await hq.call('GET', '$transfers/${transfer['id']}', token: owner);
    expect(reply['transfer'], containsPair('status', TransferStatus.inTransit));
    expect(commandsFromJson((await hq.call('GET', commandsPath, token: kphb)).$2), hasLength(1));
  });

  test('a transfer is checked against what the sending branch has and who may see the branches', () async {
    final hq = Hq();
    final (_, _, ids, owner) = await pharmacy(hq);
    Future<(int, Map<String, Object?>)> send(String token, Map<String, Object?> body) =>
        hq.call('POST', transfers, token: token, body: body);
    final line = [{'productId': 'P1', 'units': 10}];

    var (status, reply) = await send(owner, {'from': ids['Main'], 'to': ids['KPHB'],
        'lines': [{'productId': 'P1', 'units': 1001}]});
    expect(status, 400);
    expect(reply['error'], startsWith('Dolo 650: only '));
    (status, reply) = await send(owner, {'from': ids['Main'], 'to': ids['Main'], 'lines': line});
    expect(reply['error'], 'Send to a different branch.');
    (status, reply) = await send(owner, {'from': ids['Main'], 'to': ids['KPHB'], 'lines': <Object?>[]});
    expect(reply['error'], 'Add at least one product.');
    (status, reply) = await send(owner, {'from': ids['Main'], 'to': ids['KPHB'],
        'lines': [{'productId': 'NOPE', 'units': 1}]});
    expect(reply['error'], 'A product is no longer at the sending branch.');

    final org = hq.store.branches(hq.store.orgs().single['id']! as String);
    final manager = await hq.owner(hq.store.orgs().single['id']! as String, username: 'kphb.mgr', role: 'manager',
        branches: [org.firstWhere((b) => b['name'] == 'KPHB')['id']! as String]);
    (status, reply) = await send(manager, {'from': ids['Main'], 'to': ids['KPHB'], 'lines': line});
    expect(reply['error'], 'Choose the branch to send from.', reason: "a manager moves only their branches' stock");

    final stranger = await hq.owner(hq.store.createOrg('Other Pharmacy'), username: 'other');
    (status, reply) = await send(owner, {'from': ids['Main'], 'to': ids['KPHB'], 'lines': line});
    expect(status, 201);
    (status, reply) = await hq.call('GET', '$transfers/TR-0001', token: stranger);
    expect(status, 404);
    (status, reply) = await hq.call('GET', transfers, token: stranger);
    expect(reply['transfers'], isEmpty);
    (status, reply) = await hq.call('GET', '$transfers?status=requested', token: owner);
    expect(reply['transfers'], hasLength(1));

    (status, reply) = await hq.call('GET', '$ownerPath/transfer-stock?from=${ids['Main']}&q=dolo', token: owner);
    expect(reply['products'], [allOf(containsPair('productId', 'P1'), containsPair('stock', 1000))]);
  });
}
