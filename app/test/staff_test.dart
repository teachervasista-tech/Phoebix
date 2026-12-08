// Branch staff from the owner: the head office (the real server, in memory) adds a cashier at KPHB, switches the
// account off and gives it a new temporary password; KPHB takes each change at its next sync, and the person signs
// in with the password the owner was shown and must choose their own.
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/services/accounts.dart';
import 'package:phoebix/services/core.dart';
import 'package:phoebix_hq_server/store.dart';
import 'package:phoebix_sync_protocol/sync_protocol.dart';

import 'support.dart';
import 'transfer_test.dart' show Chain;

void main() {
  test('a cashier added by the owner signs in at KPHB, is switched off, and gets a new password', () async {
    final chain = await Chain.make();
    final added = await chain.hq.store.addBranchUser(chain.owner, branch: chain.id('KPHB'), username: 'asha',
        name: 'Asha Rao', role: 'staff');
    await chain.kphb.hq.pushPending();
    final user = await chain.kphb.auth.login('asha', added['password']! as String);
    expect(user, allOf(containsPair('name', 'Asha Rao'), containsPair('role', 'staff'),
        containsPair('mustChangePassword', true)));
    await chain.kphb.auth.changePassword(added['password']! as String, 'asha-own-1');
    await chain.kphb.admin();
    await chain.kphb.hq.pushPending();
    final atHq = chain.hq.store.staffFor(chain.owner)['branches']! as List;
    final kphb = (atHq.firstWhere((b) => (b as Map)['name'] == 'KPHB') as Map)['users']! as List;
    expect(kphb.firstWhere((u) => (u as Map)['username'] == 'asha'),
        allOf(containsPair('mustChange', false), containsPair('active', true)));

    chain.hq.store.setBranchUserActive(chain.owner, chain.id('KPHB'), 'asha', active: false);
    await chain.kphb.hq.pushPending();
    await expectLater(chain.kphb.auth.login('asha', 'asha-own-1'), throwsA(isA<AuthError>()));

    chain.hq.store.setBranchUserActive(chain.owner, chain.id('KPHB'), 'asha', active: true);
    final reset = await chain.hq.store.resetBranchUserPassword(chain.owner, chain.id('KPHB'), 'asha');
    await chain.kphb.hq.pushPending();
    await expectLater(chain.kphb.auth.login('asha', 'asha-own-1'), throwsA(isA<AuthError>()), reason: 'replaced');
    expect(await chain.kphb.auth.login('asha', reset['password']! as String), containsPair('mustChangePassword', true));
  });

  test('what a branch cannot do is passed over: a taken username, an unknown one, its last administrator', () async {
    final chain = await Chain.make();
    final svc = chain.kphb;
    final before = svc.db.read((r) => r.users.all());
    final admins = before.where((u) => u['role'] == 'admin' && u['active'] == true).toList();
    expect(admins, hasLength(1), reason: 'the sample shop has one administrator');
    final admin = admins.single['username']! as String;
    svc.db.write((r) {
      final now = utcStamp();
      applyBranchUser(r, {'action': BranchUser.add, 'username': admin, 'name': 'Someone else', 'role': 'staff',
          BranchUser.passwordHash: r'pbkdf2_sha256$1$00$00'}, now);
      applyBranchUser(r, {'action': BranchUser.setActive, 'username': 'nobody', 'active': false}, now);
      applyBranchUser(r, {'action': BranchUser.setActive, 'username': admin, 'active': false}, now);
      applyBranchUser(r, {'action': BranchUser.resetPassword, 'username': admin, BranchUser.passwordHash: 'plain'}, now);
      applyBranchUser(r, {'action': 'promote', 'username': admin}, now);
    });
    expect(svc.db.read((r) => r.users.all()), before);
  });
}
