/// What the head-office server keeps, in one SQLite file: pharmacy groups (orgs), one-time enrolment codes, the
/// branches that enrolled with them, the latest state of every record each branch has pushed, the owner app's
/// accounts and sessions, stock transfers (transfers.dart), the central product list (central.dart), changes to
/// branch staff accounts (staff.dart), alerts and browser push subscriptions (alerts.dart) and the commands
/// waiting for each branch.
///
/// Only hashes of enrolment codes, branch tokens, passwords and session tokens are stored, so a copy of this file
/// cannot be used to enrol, to push as a branch or to sign in. A Postgres store can replace this one behind the same methods when there are many
/// branches.
library;

import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:phoebix_core/compliance.dart';
import 'package:phoebix_core/errors.dart';
import 'package:phoebix_core/models.dart';
import 'package:phoebix_core/money.dart';
import 'package:phoebix_core/rules.dart' as rules;
import 'package:phoebix_core/security.dart';
import 'package:phoebix_core/text.dart';
import 'package:phoebix_sync_protocol/sync_protocol.dart';
import 'package:sqlite3/sqlite3.dart' as sql;

import 'books.dart';
import 'webpush.dart';

part 'alerts.dart';
part 'central.dart';
part 'staff.dart';
part 'transfers.dart';

const _schema = r'''
CREATE TABLE IF NOT EXISTS orgs (id TEXT PRIMARY KEY, name TEXT NOT NULL, created_at TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS enrol_codes (
  code_hash TEXT PRIMARY KEY, org_id TEXT NOT NULL REFERENCES orgs(id), branch_name TEXT NOT NULL DEFAULT '',
  created_at TEXT NOT NULL, expires_at TEXT NOT NULL, used_at TEXT, used_by TEXT
);
CREATE TABLE IF NOT EXISTS branches (
  id TEXT PRIMARY KEY, org_id TEXT NOT NULL REFERENCES orgs(id), name TEXT NOT NULL,
  token_hash TEXT NOT NULL UNIQUE, app_version TEXT NOT NULL DEFAULT '', enrolled_at TEXT NOT NULL,
  last_push_at TEXT, last_seq INTEGER NOT NULL DEFAULT 0, revoked_at TEXT
);
CREATE TABLE IF NOT EXISTS branch_rows (
  branch_id TEXT NOT NULL REFERENCES branches(id), entity TEXT NOT NULL, entity_id TEXT NOT NULL,
  seq INTEGER NOT NULL, data TEXT, deleted INTEGER NOT NULL DEFAULT 0, changed_at TEXT NOT NULL,
  received_at TEXT NOT NULL,
  PRIMARY KEY (branch_id, entity, entity_id)
);
CREATE INDEX IF NOT EXISTS idx_branches_org ON branches(org_id);
CREATE TABLE IF NOT EXISTS owner_users (
  id INTEGER PRIMARY KEY, org_id TEXT NOT NULL REFERENCES orgs(id), username TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL, role TEXT NOT NULL CHECK (role IN ('owner', 'manager')), password_hash TEXT NOT NULL,
  must_change INTEGER NOT NULL DEFAULT 1, active INTEGER NOT NULL DEFAULT 1, created_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS owner_user_branches (
  user_id INTEGER NOT NULL REFERENCES owner_users(id), branch_id TEXT NOT NULL REFERENCES branches(id),
  PRIMARY KEY (user_id, branch_id)
);
CREATE TABLE IF NOT EXISTS transfers (
  org_id TEXT NOT NULL REFERENCES orgs(id), id TEXT NOT NULL, seq INTEGER NOT NULL,
  from_branch TEXT NOT NULL REFERENCES branches(id), to_branch TEXT NOT NULL REFERENCES branches(id),
  status TEXT NOT NULL, note TEXT NOT NULL DEFAULT '', lines TEXT NOT NULL, sent TEXT NOT NULL DEFAULT '[]',
  received TEXT NOT NULL DEFAULT '[]', created_by TEXT NOT NULL, created_at TEXT NOT NULL,
  dispatched_by TEXT NOT NULL DEFAULT '', dispatched_at TEXT, received_by TEXT NOT NULL DEFAULT '', received_at TEXT,
  cancelled_by TEXT NOT NULL DEFAULT '', cancelled_at TEXT, updated_at TEXT NOT NULL,
  PRIMARY KEY (org_id, id)
);
CREATE TABLE IF NOT EXISTS commands (
  id INTEGER PRIMARY KEY AUTOINCREMENT, branch_id TEXT NOT NULL REFERENCES branches(id), kind TEXT NOT NULL,
  data TEXT NOT NULL, created_at TEXT NOT NULL, acked_at TEXT
);
CREATE TABLE IF NOT EXISTS central_products (
  org_id TEXT NOT NULL REFERENCES orgs(id), id TEXT NOT NULL, seq INTEGER NOT NULL, data TEXT NOT NULL,
  created_by TEXT NOT NULL, created_at TEXT NOT NULL, updated_by TEXT NOT NULL, updated_at TEXT NOT NULL,
  PRIMARY KEY (org_id, id)
);
CREATE INDEX IF NOT EXISTS idx_commands_branch ON commands(branch_id, acked_at);
CREATE TABLE IF NOT EXISTS alerts (
  id INTEGER PRIMARY KEY AUTOINCREMENT, org_id TEXT NOT NULL REFERENCES orgs(id),
  branch_id TEXT NOT NULL REFERENCES branches(id), kind TEXT NOT NULL, key TEXT NOT NULL, title TEXT NOT NULL,
  detail TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL, resolved_at TEXT, notified_at TEXT
);
CREATE INDEX IF NOT EXISTS idx_alerts_branch ON alerts(branch_id, kind, key);
CREATE INDEX IF NOT EXISTS idx_alerts_org ON alerts(org_id, id);
CREATE INDEX IF NOT EXISTS idx_alerts_unsent ON alerts(notified_at) WHERE notified_at IS NULL;
CREATE TABLE IF NOT EXISTS alert_marks (
  user_id INTEGER PRIMARY KEY REFERENCES owner_users(id), seen_id INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE IF NOT EXISTS alert_settings (org_id TEXT PRIMARY KEY REFERENCES orgs(id), refund_over INTEGER NOT NULL);
CREATE TABLE IF NOT EXISTS push_subscriptions (
  endpoint TEXT PRIMARY KEY, user_id INTEGER NOT NULL REFERENCES owner_users(id), p256dh TEXT NOT NULL,
  auth TEXT NOT NULL, created_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS server_keys (name TEXT PRIMARY KEY, value TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS owner_sessions (
  token_hash TEXT PRIMARY KEY, user_id INTEGER NOT NULL REFERENCES owner_users(id), created_at TEXT NOT NULL,
  expires_at TEXT NOT NULL
);
''';

/// A request the server turns down: the HTTP status and a message for the person at the branch.
class Refusal implements Exception {
  const Refusal(this.status, this.message);

  final int status;
  final String message;

  @override
  String toString() => message;
}

/// An enrolled branch, as a push authenticates it.
class Branch {
  const Branch(this.id, this.orgId, this.name);

  final String id;
  final String orgId;
  final String name;
}

/// Someone signed in to the owner app. An owner sees every branch of the pharmacy; a manager only the branches
/// given to them.
class Owner {
  const Owner({required this.id, required this.orgId, required this.orgName, required this.username,
      required this.name, required this.role, required this.mustChange});

  final int id;
  final String orgId;
  final String orgName;
  final String username;
  final String name;
  final String role;

  /// Signed in with a temporary password: only changing it, 'me' and signing out are allowed.
  final bool mustChange;

  Map<String, Object?> toJson() => {'username': username, 'name': name, 'role': role, 'mustChange': mustChange,
      'org': {'id': orgId, 'name': orgName}};
}

const ownerRoles = {'owner', 'manager'};

/// Wrong passwords in a row before a username is locked, and for how long (as in the branch app).
const maxFailures = 5;
const lockout = Duration(seconds: 60);

/// How long a sign-in lasts: a month, so a phone is not signed out every day. Changing the password or having it
/// reset ends every other sign-in.
const sessionLife = Duration(days: 30);

/// A hash of a random, discarded password: checked for unknown usernames so that a wrong username takes as long
/// to refuse as a wrong password.
const _dummyHash = r'pbkdf2_sha256$240000$d3b37f24d84b869d3d2f83c48b5cabbb$'
    'bc26845236fea891d7d0c3813a5a1f0d865600fe49f9ccb70cfe6fe9be837ec4';

/// Letters and digits that cannot be misread for each other, for temporary passwords read out over the phone.
const _passwordAlphabet = 'abcdefghjkmnpqrstuvwxyz23456789';

final _random = Random.secure();

String _hash(String text) => sha256.convert(utf8.encode(text)).toString();

String _newToken() => base64Url.encode(List.generate(32, (_) => _random.nextInt(256))).replaceAll('=', '');

String _newId() => base64Url.encode(List.generate(12, (_) => _random.nextInt(256))).replaceAll('=', '');

class HqStore {
  HqStore._(this._db, {DateTime Function()? clock, PasswordHasher? hasher})
      : clock = clock ?? (() => DateTime.now().toUtc()),
        hasher = hasher ?? hashPassword {
    _db
      ..execute('PRAGMA foreign_keys=ON')
      ..execute('PRAGMA busy_timeout=15000')
      ..execute(_schema);
  }

  factory HqStore.open(String path, {DateTime Function()? clock, PasswordHasher? hasher}) {
    final db = sql.sqlite3.open(path)..execute('PRAGMA journal_mode=WAL');
    return HqStore._(db, clock: clock, hasher: hasher);
  }

  factory HqStore.memory({DateTime Function()? clock, PasswordHasher? hasher}) =>
      HqStore._(sql.sqlite3.openInMemory(), clock: clock, hasher: hasher);

  final sql.Database _db;
  final DateTime Function() clock;

  /// Hashes owner passwords; tests pass a faster one.
  final PasswordHasher hasher;

  /// Wrong passwords in a row per username, and when a lock ends. Kept in memory: a restart clears it.
  final _failures = <String, (int, DateTime?)>{};

  /// The VAPID keys once read (alerts.dart).
  VapidKeys? _vapid;

  String get _now => clock().toIso8601String();

  T _transaction<T>(T Function() work) {
    _db.execute('BEGIN IMMEDIATE');
    try {
      final result = work();
      _db.execute('COMMIT');
      return result;
    } catch (_) {
      if (!_db.autocommit) _db.execute('ROLLBACK');
      rethrow;
    }
  }

  void close() => _db.close();

  /// A consistent copy of the database at [path] (which must not exist), safe while the server runs.
  void backupTo(String path) => _db.execute('VACUUM INTO ?', [path]);

  // ---- for Vasista Tech (bin/admin.dart) -----------------------------------------------------------------

  /// A new pharmacy group; gives its id.
  String createOrg(String name) {
    if (name.trim().isEmpty) throw ArgumentError('Give the pharmacy a name.');
    final id = _newId();
    _db.execute('INSERT INTO orgs (id, name, created_at) VALUES (?, ?, ?)', [id, name.trim(), _now]);
    return id;
  }

  /// A one-time code for one new branch of [orgId], valid for [valid]; [branchName] names the branch (else the
  /// branch's own store name is used). Gives the code as stored ('7K4Q2M95X'); only its hash is kept.
  String issueEnrolCode(String orgId, {String branchName = '', Duration valid = const Duration(hours: 24)}) {
    if (_db.select('SELECT 1 FROM orgs WHERE id=?', [orgId]).isEmpty) throw ArgumentError('No pharmacy $orgId.');
    final code = [for (var i = 0; i < enrolCodeLength; i++) enrolCodeAlphabet[_random.nextInt(enrolCodeAlphabet.length)]]
        .join();
    _db.execute('INSERT INTO enrol_codes (code_hash, org_id, branch_name, created_at, expires_at) VALUES (?, ?, ?, ?, ?)',
        [_hash(code), orgId, branchName.trim(), _now, clock().add(valid).toIso8601String()]);
    return code;
  }

  List<Map<String, Object?>> orgs() => [
        for (final r in _db.select('SELECT o.id, o.name, o.created_at, COUNT(b.id) AS branches FROM orgs o '
            'LEFT JOIN branches b ON b.org_id = o.id AND b.revoked_at IS NULL GROUP BY o.id ORDER BY o.name'))
          {for (final k in r.keys) k: r[k]},
      ];

  List<Map<String, Object?>> branches(String orgId) => [
        for (final r in _db.select('SELECT id, name, app_version, enrolled_at, last_push_at, last_seq, revoked_at, '
            '(SELECT COUNT(*) FROM branch_rows WHERE branch_id = branches.id AND deleted = 0) AS records '
            'FROM branches WHERE org_id = ? ORDER BY name', [orgId]))
          {for (final k in r.keys) k: r[k]},
      ];

  /// Stops [branchId]'s token working (a stolen PC, a closed branch). Its records are kept.
  bool revoke(String branchId) {
    _db.execute('UPDATE branches SET revoked_at = ? WHERE id = ? AND revoked_at IS NULL', [_now, branchId]);
    return _db.updatedRows == 1;
  }

  /// An owner-app account for [orgId]; gives its temporary password, which must be changed at first sign-in. A
  /// manager sees only [branchIds].
  Future<String> addOwner(String orgId, String username, String name, {String role = 'owner',
      List<String> branchIds = const []}) async {
    final login = _username(username);
    if (name.trim().isEmpty) throw ArgumentError('Give the person a name.');
    if (!ownerRoles.contains(role)) throw ArgumentError('The role is owner or manager.');
    if (_db.select('SELECT 1 FROM orgs WHERE id=?', [orgId]).isEmpty) throw ArgumentError('No pharmacy $orgId.');
    if (role == 'manager' && branchIds.isEmpty) throw ArgumentError('Name the branches the manager sees.');
    for (final id in branchIds) {
      if (_db.select('SELECT 1 FROM branches WHERE id=? AND org_id=?', [id, orgId]).isEmpty) {
        throw ArgumentError('No branch $id in this pharmacy.');
      }
    }
    final password = _temporaryPassword();
    final hash = await hasher(password);
    _transaction(() {
      if (_db.select('SELECT 1 FROM owner_users WHERE username=?', [login]).isNotEmpty) {
        throw ArgumentError('The username $login is taken.');
      }
      _db.execute('INSERT INTO owner_users (org_id, username, name, role, password_hash, created_at) '
          'VALUES (?, ?, ?, ?, ?, ?)', [orgId, login, name.trim(), role, hash, _now]);
      final id = _db.lastInsertRowId;
      for (final branch in {...branchIds}) {
        _db.execute('INSERT INTO owner_user_branches (user_id, branch_id) VALUES (?, ?)', [id, branch]);
      }
    });
    return password;
  }

  /// A new temporary password for [username] (forgotten, or a phone lost); their sign-ins end.
  Future<String> resetPassword(String username) async {
    final login = _username(username);
    final password = _temporaryPassword();
    final hash = await hasher(password);
    _transaction(() {
      _db.execute('UPDATE owner_users SET password_hash=?, must_change=1 WHERE username=?', [hash, login]);
      if (_db.updatedRows != 1) throw ArgumentError('No owner-app user $login.');
      _db.execute('DELETE FROM owner_sessions WHERE user_id = (SELECT id FROM owner_users WHERE username=?)', [login]);
    });
    _failures.remove(login);
    return password;
  }

  /// Switches an owner-app account off or on; switching off ends its sign-ins.
  bool setOwnerActive(String username, {required bool active}) {
    final login = _username(username);
    _db.execute('UPDATE owner_users SET active=? WHERE username=?', [active ? 1 : 0, login]);
    if (_db.updatedRows != 1) return false;
    if (!active) {
      _db.execute('DELETE FROM owner_sessions WHERE user_id = (SELECT id FROM owner_users WHERE username=?)', [login]);
    }
    return true;
  }

  List<Map<String, Object?>> owners(String orgId) => [
        for (final r in _db.select('SELECT username, name, role, must_change, active, created_at, '
            '(SELECT group_concat(branch_id) FROM owner_user_branches WHERE user_id = owner_users.id) AS branches '
            'FROM owner_users WHERE org_id = ? ORDER BY username', [orgId]))
          {for (final k in r.keys) k: r[k]},
      ];

  String _username(String username) {
    final login = username.trim().toLowerCase();
    if (!rules.usernamePattern.hasMatch(login)) {
      throw ArgumentError('A username is 3-32 letters, digits, dots, dashes or underscores.');
    }
    return login;
  }

  String _temporaryPassword() =>
      [for (var i = 0; i < 12; i++) _passwordAlphabet[_random.nextInt(_passwordAlphabet.length)]].join();

  // ---- for the owner app ----------------------------------------------------------------------------------

  /// Signs [username] in: a session token and who they are, or throws [Refusal].
  Future<(String, Owner)> login(String username, String password) async {
    final key = username.trim().toLowerCase();
    final (count, lockedUntil) = _failures[key] ?? (0, null);
    if (lockedUntil != null && lockedUntil.isAfter(clock())) {
      final seconds = lockedUntil.difference(clock()).inSeconds + 1;
      throw Refusal(429, 'Too many failed attempts. Try again in $seconds seconds.');
    }
    final rows = _db.select('SELECT id, password_hash, active FROM owner_users WHERE username = ?', [key]);
    final row = rows.isEmpty ? null : rows.first;
    final valid = await verifyPassword(password, (row?['password_hash'] as String?) ?? _dummyHash);
    if (row == null || !valid || row['active'] != 1) {
      final failed = count + 1;
      _failures[key] = failed >= maxFailures ? (0, clock().add(lockout)) : (failed, null);
      throw const Refusal(401, 'Incorrect username or password.');
    }
    _failures.remove(key);
    final token = _newToken();
    _db.execute('INSERT INTO owner_sessions (token_hash, user_id, created_at, expires_at) VALUES (?, ?, ?, ?)',
        [_hash(token), row['id'], _now, clock().add(sessionLife).toIso8601String()]);
    _db.execute('DELETE FROM owner_sessions WHERE expires_at < ?', [_now]);
    return (token, _owner(row['id'] as int));
  }

  /// Who [token] is signed in as, or throws [Refusal] (unknown, expired, or the account was switched off).
  Owner ownerFor(String token) {
    final rows = _db.select('SELECT s.user_id FROM owner_sessions s JOIN owner_users u ON u.id = s.user_id '
        'WHERE s.token_hash = ? AND s.expires_at > ? AND u.active = 1', [_hash(token), _now]);
    if (rows.isEmpty) throw const Refusal(401, 'Your sign-in has ended. Sign in again.');
    return _owner(rows.first['user_id'] as int);
  }

  void logout(String token) => _db.execute('DELETE FROM owner_sessions WHERE token_hash = ?', [_hash(token)]);

  /// Changes [owner]'s password; every sign-in but [token]'s ends. Gives who they are now.
  Future<Owner> changePassword(Owner owner, String token, String current, String next) async {
    try {
      rules.validatePassword(next);
    } on RuleError catch (error) {
      throw Refusal(400, error.message);
    }
    if (current == next) throw const Refusal(400, 'Choose a new password that is different from the current one.');
    final stored = _db.select('SELECT password_hash FROM owner_users WHERE id = ?', [owner.id]).first;
    if (!await verifyPassword(current, stored['password_hash'] as String)) {
      throw const Refusal(400, 'Current password is incorrect.');
    }
    final hash = await hasher(next);
    _transaction(() {
      _db
        ..execute('UPDATE owner_users SET password_hash = ?, must_change = 0 WHERE id = ?', [hash, owner.id])
        ..execute('DELETE FROM owner_sessions WHERE user_id = ? AND token_hash <> ?', [owner.id, _hash(token)]);
    });
    return _owner(owner.id);
  }

  /// The branches [owner] may see, by name: every live branch of the pharmacy for an owner, the given ones for a
  /// manager. Disconnected branches are left out.
  List<Map<String, Object?>> branchesFor(Owner owner) => [
        for (final r in _db.select('SELECT id, name, app_version, enrolled_at, last_push_at FROM branches '
            'WHERE org_id = ? AND revoked_at IS NULL AND (? = \'owner\' OR id IN '
            '(SELECT branch_id FROM owner_user_branches WHERE user_id = ?)) ORDER BY name',
            [owner.orgId, owner.role, owner.id]))
          {'id': r['id'], 'name': r['name'], 'appVersion': r['app_version'], 'enrolledAt': r['enrolled_at'],
              'lastPushAt': r['last_push_at']},
      ];

  Owner _owner(int id) {
    final r = _db.select('SELECT u.id, u.org_id, o.name AS org_name, u.username, u.name, u.role, u.must_change '
        'FROM owner_users u JOIN orgs o ON o.id = u.org_id WHERE u.id = ?', [id]).first;
    return Owner(id: r['id'] as int, orgId: r['org_id'] as String, orgName: r['org_name'] as String,
        username: r['username'] as String, name: r['name'] as String, role: r['role'] as String,
        mustChange: r['must_change'] == 1);
  }

  // ---- for branches -------------------------------------------------------------------------------------

  /// Uses up [request]'s code and enrols a new branch, or throws [Refusal].
  EnrolReply enrol(EnrolRequest request) {
    final code = normaliseEnrolCode(request.code);
    if (code == null) throw const Refusal(400, 'That is not an enrolment code. Check it and try again.');
    return _transaction(() {
      final rows = _db.select('SELECT c.org_id, c.branch_name, c.expires_at, c.used_at, o.name AS org_name '
          'FROM enrol_codes c JOIN orgs o ON o.id = c.org_id WHERE c.code_hash = ?', [_hash(code)]);
      if (rows.isEmpty) throw const Refusal(403, 'That enrolment code is not known. Check it and try again.');
      final row = rows.first;
      if (row['used_at'] != null) throw const Refusal(403, 'That enrolment code has already been used. Ask for a new one.');
      if (DateTime.parse(row['expires_at'] as String).isBefore(clock())) {
        throw const Refusal(403, 'That enrolment code has expired. Ask for a new one.');
      }
      final named = row['branch_name'] as String;
      final name = named.isNotEmpty ? named : request.branchName.trim();
      final id = _newId();
      final token = _newToken();
      _db
        ..execute('INSERT INTO branches (id, org_id, name, token_hash, app_version, enrolled_at) VALUES (?, ?, ?, ?, ?, ?)',
            [id, row['org_id'], name, _hash(token), request.appVersion, _now])
        ..execute('UPDATE enrol_codes SET used_at = ?, used_by = ? WHERE code_hash = ?', [_now, id, _hash(code)]);
      _centralToNewBranch(row['org_id'] as String, id);
      return EnrolReply(orgId: row['org_id'] as String, orgName: row['org_name'] as String, branchId: id,
          branchName: name, token: token);
    });
  }

  /// The branch [token] belongs to, or throws [Refusal] (unknown, or revoked).
  Branch branchFor(String token) {
    final rows = _db.select('SELECT id, org_id, name, revoked_at FROM branches WHERE token_hash = ?', [_hash(token)]);
    if (rows.isEmpty) throw const Refusal(401, 'This branch is not enrolled with the head office. Connect it again.');
    final row = rows.first;
    if (row['revoked_at'] != null) {
      throw const Refusal(401, 'This branch was disconnected from the head office. Ask for a new enrolment code.');
    }
    return Branch(row['id'] as String, row['org_id'] as String, row['name'] as String);
  }

  /// Stores [push] for [branch] in one transaction and gives the highest seq now stored.
  int store(Branch branch, PushRequest push, {String appVersion = ''}) => _transaction(() {
        final now = _now;
        if (push.reset) _db.execute('DELETE FROM branch_rows WHERE branch_id = ?', [branch.id]);
        final upsert = _db.prepare('INSERT INTO branch_rows (branch_id, entity, entity_id, seq, data, deleted, '
            'changed_at, received_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?) ON CONFLICT (branch_id, entity, entity_id) '
            'DO UPDATE SET seq = excluded.seq, data = excluded.data, deleted = excluded.deleted, '
            'changed_at = excluded.changed_at, received_at = excluded.received_at');
        try {
          for (final c in push.changes) {
            upsert.execute([branch.id, c.entity, c.id, c.seq, c.deleted ? null : jsonEncode(c.data), c.deleted ? 1 : 0,
                c.at, now]);
            if (c.entity == Entity.transfer && c.data != null) _transferFromBranch(branch, c.data!);
            if (c.entity == Entity.product && c.data != null) _productFromBranch(branch, c.id, c.data!);
          }
        } finally {
          upsert.close();
        }
        _alertsAfterPush(branch, push);
        _db.execute('UPDATE branches SET last_push_at = ?, last_seq = MAX(last_seq, ?), '
            "app_version = CASE WHEN ? = '' THEN app_version ELSE ? END WHERE id = ?",
            [now, push.lastSeq, appVersion, appVersion, branch.id]);
        return push.lastSeq;
      });

  /// The records [branchId] holds now: {entity: {id: data}}. Deleted ones are left out.
  Map<String, Map<String, Map<String, Object?>>> records(String branchId) {
    final out = <String, Map<String, Map<String, Object?>>>{};
    for (final r in _db.select('SELECT entity, entity_id, data FROM branch_rows WHERE branch_id = ? AND deleted = 0',
        [branchId])) {
      (out[r['entity'] as String] ??= {})[r['entity_id'] as String] =
          (jsonDecode(r['data'] as String) as Map).cast<String, Object?>();
    }
    return out;
  }
}
