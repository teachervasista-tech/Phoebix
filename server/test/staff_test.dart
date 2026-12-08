import 'package:phoebix_core/security.dart';
import 'package:phoebix_sync_protocol/sync_protocol.dart';
import 'package:test/test.dart';

import 'support.dart';

const users = '$ownerPath/users';

/// A users row as the branch's database sends it (never with the password hash).
Change userRow(int seq, int id, String username, {String role = 'staff', bool active = true, bool mustChange = false}) =>
    row(seq, Entity.user, '$id', {'username': username, 'name': username.toUpperCase(), 'role': role,
        'must_change_password': mustChange ? 1 : 0, 'active': active ? 1 : 0, 'created_at': '2026-12-01T09:00:00Z'});

/// A pharmacy with Main (an administrator and a cashier) and KPHB (one administrator), and its owner.
Future<(String, String, Map<String, String>, String, String)> pharmacy(Hq hq) async {
  final org = hq.store.createOrg('Sri Sai Pharmacy');
  final main = await hq.enrolled(org: org);
  final kphb = await hq.enrolled(org: org, branch: 'KPHB');
  await hq.push(main, [userRow(1, 1, 'admin', role: 'admin'), userRow(2, 2, 'cashier')]);
  await hq.push(kphb, [userRow(1, 1, 'admin', role: 'admin')]);
  final ids = {for (final b in hq.store.branches(org)) b['name']! as String: b['id']! as String};
  return (main, kphb, ids, await hq.owner(org), org);
}

/// The user commands waiting for [token]'s branch, confirmed so they are not seen again.
Future<List<Map<String, Object?>>> userCommands(Hq hq, String token) async {
  final commands = commandsFromJson((await hq.call('GET', commandsPath, token: token)).$2);
  await hq.call('POST', commandsAckPath, token: token, body: {'ids': [for (final c in commands) c.id]});
  return [for (final c in commands) if (c.kind == CommandKind.user) c.data];
}

void main() {
  test('the owner adds a cashier at KPHB with a temporary password the branch gets only as a hash', () async {
    final hq = Hq();
    final (main, kphb, ids, owner, _) = await pharmacy(hq);
    var (status, reply) = await hq.call('GET', users, token: owner);
    final branches = (reply['branches']! as List).cast<Map<String, Object?>>();
    expect([for (final b in branches) b['name']], ['KPHB', 'Main']);
    expect([for (final u in branches.last['users']! as List) (u as Map)['username']], ['admin', 'cashier']);
    expect(branches.last['users'], everyElement(isNot(contains('passwordHash'))));

    (status, reply) = await hq.call('POST', users, token: owner,
        body: {'branch': ids['KPHB'], 'username': ' Asha ', 'name': 'Asha Rao', 'role': 'staff'});
    expect(status, 201, reason: '$reply');
    expect(reply['username'], 'asha');
    final password = reply['password']! as String;
    expect(password, hasLength(12));

    (status, reply) = await hq.call('POST', users, token: owner,
        body: {'branch': ids['KPHB'], 'username': 'asha', 'name': 'Another Asha', 'role': 'staff'});
    expect((status, reply['error']), (400, 'The username asha is already taken at KPHB.'), reason: 'on its way already');
    (status, reply) = await hq.call('GET', users, token: owner);
    final waiting = ((reply['branches']! as List).first as Map)['waiting']! as List;
    expect(waiting.single, allOf(containsPair('action', 'add'), containsPair('username', 'asha'),
        isNot(contains(BranchUser.passwordHash))));

    expect(await userCommands(hq, main), isEmpty);
    final sent = (await userCommands(hq, kphb)).single;
    expect(sent, allOf(containsPair('name', 'Asha Rao'), containsPair('role', 'staff')));
    expect(await verifyPassword(password, sent[BranchUser.passwordHash]! as String), isTrue);

    // KPHB adds it and sends its users; the owner sees it, waiting for its own password.
    await hq.push(kphb, [userRow(2, 2, 'asha', mustChange: true)]);
    (status, reply) = await hq.call('GET', users, token: owner);
    final kphbNow = (reply['branches']! as List).first as Map;
    expect(kphbNow['waiting'], isEmpty);
    expect((kphbNow['users']! as List).last, allOf(containsPair('username', 'asha'), containsPair('mustChange', true)));
  });

  test('accounts are switched off and on and given new passwords; the last administrator stays on', () async {
    final hq = Hq();
    final (main, _, ids, owner, _) = await pharmacy(hq);
    final at = '$users/${ids['Main']}';
    var (status, reply) = await hq.call('POST', '$at/cashier/active', token: owner, body: {'active': false});
    expect(status, 200, reason: '$reply');
    (status, reply) = await hq.call('POST', '$at/admin/active', token: owner, body: {'active': false});
    expect((status, reply['error']), (400, 'Main needs at least one active administrator.'));
    (status, reply) = await hq.call('POST', '$at/nobody/active', token: owner, body: {'active': false});
    expect((status, reply['error']), (404, 'No user nobody at Main (as it last sent).'));
    (status, reply) = await hq.call('POST', '$at/cashier/active', token: owner, body: {'active': 'no'});
    expect(status, 400);

    (status, reply) = await hq.call('POST', '$at/cashier/password', token: owner);
    expect(status, 200, reason: '$reply');
    final password = reply['password']! as String;
    final sent = await userCommands(hq, main);
    expect([for (final c in sent) c['action']], ['active', 'password']);
    expect(sent.first, containsPair('active', false));
    expect(await verifyPassword(password, sent.last[BranchUser.passwordHash]! as String), isTrue);
  });

  test('a manager looks after only the branches given to them; another pharmacy cannot', () async {
    final hq = Hq();
    final (_, _, ids, _, org) = await pharmacy(hq);
    final manager = await hq.owner(org, username: 'suma', role: 'manager', branches: [ids['KPHB']!]);
    var (status, reply) = await hq.call('GET', users, token: manager);
    expect([for (final b in reply['branches']! as List) (b as Map)['name']], ['KPHB']);
    (status, reply) = await hq.call('POST', users, token: manager,
        body: {'branch': ids['KPHB'], 'username': 'ravi.k', 'name': 'Ravi K', 'role': 'admin'});
    expect(status, 201);
    (status, reply) = await hq.call('POST', users, token: manager,
        body: {'branch': ids['Main'], 'username': 'ravi.k', 'name': 'Ravi K', 'role': 'admin'});
    expect((status, reply['error']), (400, 'Choose a branch you look after.'));
    (status, reply) = await hq.call('POST', '$users/${ids['Main']}/cashier/password', token: manager);
    expect(status, 400);

    for (final (body, error) in [
      ({'username': 'x', 'name': 'X', 'role': 'staff'}, 'A username is 3-32 letters, digits, dots, dashes or underscores.'),
      ({'username': 'xavier', 'name': ' ', 'role': 'staff'}, "Enter the person's full name."),
      ({'username': 'xavier', 'name': 'Xavier', 'role': 'boss'}, 'The role is admin or staff.'),
    ]) {
      (status, reply) = await hq.call('POST', users, token: manager, body: {...body, 'branch': ids['KPHB']});
      expect((status, reply['error']), (400, error));
    }

    final other = await hq.owner(hq.store.createOrg('Other Pharmacy'), username: 'other');
    (status, reply) = await hq.call('POST', '$users/${ids['KPHB']}/admin/password', token: other);
    expect((status, reply['error']), (400, 'Choose a branch you look after.'));
  });
}
