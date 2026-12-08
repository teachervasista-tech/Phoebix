part of 'store.dart';

/// The staff accounts of each branch, as the branches sent them, and the changes an owner (or a manager, for the
/// branches given to them) asks for: a new account, switching one off or on, a new temporary password. Each change
/// goes to the branch as a [CommandKind.user] command and shows as waiting until the branch confirms it; the
/// account as changed comes back with the branch's next push. A temporary password is shown to the owner once and
/// sent only as a hash, which is forgotten once the branch confirms it.
extension BranchStaff on HqStore {
  /// Each branch [owner] sees, with its staff as it last sent them and the changes on their way to it.
  Map<String, Object?> staffFor(Owner owner) => {
        'branches': [
          for (final b in branchesFor(owner))
            {
              'id': b['id'], 'name': b['name'], 'lastPushAt': b['lastPushAt'],
              'users': _staffOf(b['id']! as String),
              'waiting': [
                for (final c in commandsFor(Branch(b['id']! as String, owner.orgId, b['name']! as String)))
                  if (c.kind == CommandKind.user)
                    {for (final e in c.data.entries) if (e.key != BranchUser.passwordHash) e.key: e.value},
              ],
            },
        ],
      };

  /// A new staff account at [branch]: gives {username, password}, the temporary password to hand over.
  Future<Map<String, Object?>> addBranchUser(Owner owner, {Object? branch, Object? username, Object? name,
      Object? role}) async {
    final (branchId, branchName) = _staffBranch(owner, branch);
    final login = '${username ?? ''}'.trim().toLowerCase();
    if (!rules.usernamePattern.hasMatch(login)) {
      throw const Refusal(400, 'A username is 3-32 letters, digits, dots, dashes or underscores.');
    }
    final fullName = '${name ?? ''}'.trim();
    if (fullName.isEmpty) throw const Refusal(400, "Enter the person's full name.");
    if (fullName.length > 80) throw const Refusal(400, 'Keep the name under 80 characters.');
    if (role != 'admin' && role != 'staff') throw const Refusal(400, 'The role is admin or staff.');
    final taken = _staffOf(branchId).any((u) => u['username'] == login) ||
        _waitingUsers(branchId).any((c) => c[BranchUser.action] == BranchUser.add && c[BranchUser.username] == login);
    if (taken) throw Refusal(400, 'The username $login is already taken at $branchName.');
    final password = _temporaryPassword();
    final hash = await hasher(password);
    _staffCommand(branchId, {BranchUser.action: BranchUser.add, BranchUser.username: login, 'name': fullName,
        'role': role, BranchUser.passwordHash: hash});
    return {'username': login, 'password': password};
  }

  /// Switches [username]'s account at [branch] off or on. A branch keeps at least one active administrator.
  void setBranchUserActive(Owner owner, Object? branch, String username, {required Object? active}) {
    final (branchId, branchName) = _staffBranch(owner, branch);
    if (active is! bool) throw const Refusal(400, 'Say whether the account is to be on or off.');
    final users = _staffOf(branchId);
    final user = _staffMember(users, username, branchName);
    if (!active && user['role'] == 'admin' &&
        !users.any((u) => u['username'] != username && u['role'] == 'admin' && u['active'] == true)) {
      throw Refusal(400, '$branchName needs at least one active administrator.');
    }
    _staffCommand(branchId, {BranchUser.action: BranchUser.setActive, BranchUser.username: username, 'active': active});
  }

  /// A new temporary password for [username] at [branch]: gives {username, password}.
  Future<Map<String, Object?>> resetBranchUserPassword(Owner owner, Object? branch, String username) async {
    final (branchId, branchName) = _staffBranch(owner, branch);
    _staffMember(_staffOf(branchId), username, branchName);
    final password = _temporaryPassword();
    final hash = await hasher(password);
    _staffCommand(branchId, {BranchUser.action: BranchUser.resetPassword, BranchUser.username: username,
        BranchUser.passwordHash: hash});
    return {'username': username, 'password': password};
  }

  /// [branch] when [owner] may look after its staff: (id, name).
  (String, String) _staffBranch(Owner owner, Object? branch) {
    final found = branchesFor(owner).where((b) => b['id'] == branch).firstOrNull;
    if (found == null) throw const Refusal(400, 'Choose a branch you look after.');
    return (found['id']! as String, found['name']! as String);
  }

  static Map<String, Object?> _staffMember(List<Map<String, Object?>> users, String username, String branchName) =>
      users.where((u) => u['username'] == username).firstOrNull ??
      (throw Refusal(404, 'No user $username at $branchName (as it last sent).'));

  /// [branchId]'s staff as it last sent them, by username. Password hashes never leave a branch.
  List<Map<String, Object?>> _staffOf(String branchId) => [
        for (final r in _db.select('SELECT data FROM branch_rows WHERE branch_id = ? AND entity = ? AND deleted = 0 '
            "ORDER BY json_extract(data, '\$.username')", [branchId, Entity.user]))
          if ((jsonDecode(r['data'] as String) as Map).cast<String, Object?>() case final u)
            {'username': u['username'], 'name': u['name'], 'role': u['role'], 'active': u['active'] == 1,
                'mustChange': u['must_change_password'] == 1, 'createdAt': u['created_at']},
      ];

  List<Map<String, Object?>> _waitingUsers(String branchId) => [
        for (final r in _db.select('SELECT data FROM commands WHERE branch_id = ? AND kind = ? AND acked_at IS NULL',
            [branchId, CommandKind.user]))
          (jsonDecode(r['data'] as String) as Map).cast<String, Object?>(),
      ];

  void _staffCommand(String branchId, Map<String, Object?> data) => _db.execute(
      'INSERT INTO commands (branch_id, kind, data, created_at) VALUES (?, ?, ?, ?)',
      [branchId, CommandKind.user, jsonEncode(data), _now]);
}
