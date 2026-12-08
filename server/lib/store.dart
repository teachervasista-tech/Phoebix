/// What the head-office server keeps, in one SQLite file: pharmacy groups (orgs), one-time enrolment codes, the
/// branches that enrolled with them, and the latest state of every record each branch has pushed.
///
/// Only hashes of enrolment codes and branch tokens are stored, so a copy of this file cannot be used to enrol
/// or to push as a branch. A Postgres store can replace this one behind the same methods when there are many
/// branches.
library;

import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:phoebix_sync_protocol/sync_protocol.dart';
import 'package:sqlite3/sqlite3.dart' as sql;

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

final _random = Random.secure();

String _hash(String text) => sha256.convert(utf8.encode(text)).toString();

String _newId() => base64Url.encode(List.generate(12, (_) => _random.nextInt(256))).replaceAll('=', '');

class HqStore {
  HqStore._(this._db, {DateTime Function()? clock}) : clock = clock ?? (() => DateTime.now().toUtc()) {
    _db
      ..execute('PRAGMA foreign_keys=ON')
      ..execute('PRAGMA busy_timeout=15000')
      ..execute(_schema);
  }

  factory HqStore.open(String path, {DateTime Function()? clock}) {
    final db = sql.sqlite3.open(path)..execute('PRAGMA journal_mode=WAL');
    return HqStore._(db, clock: clock);
  }

  factory HqStore.memory({DateTime Function()? clock}) => HqStore._(sql.sqlite3.openInMemory(), clock: clock);

  final sql.Database _db;
  final DateTime Function() clock;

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
      final token = base64Url.encode(List.generate(32, (_) => _random.nextInt(256))).replaceAll('=', '');
      _db
        ..execute('INSERT INTO branches (id, org_id, name, token_hash, app_version, enrolled_at) VALUES (?, ?, ?, ?, ?, ?)',
            [id, row['org_id'], name, _hash(token), request.appVersion, _now])
        ..execute('UPDATE enrol_codes SET used_at = ?, used_by = ? WHERE code_hash = ?', [_now, id, _hash(code)]);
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
          }
        } finally {
          upsert.close();
        }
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
