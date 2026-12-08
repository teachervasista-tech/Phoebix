/// Sign-in, password change and user administration, here and from the head office.
library;

import '../data/database.dart';
import 'package:phoebix_core/rules.dart' as rules;
import 'package:phoebix_core/security.dart';
import 'package:phoebix_core/text.dart';
import 'package:phoebix_sync_protocol/sync_protocol.dart' show BranchUser;
import 'core.dart';

const maxFailures = 5;
const lockSeconds = 60;

/// A hash of a random, discarded password: checked for unknown usernames so that a wrong username takes as
/// long to refuse as a wrong password.
const _dummyHash = r'pbkdf2_sha256$240000$d3b37f24d84b869d3d2f83c48b5cabbb$'
    'bc26845236fea891d7d0c3813a5a1f0d865600fe49f9ccb70cfe6fe9be837ec4';

Rec publicUser(Rec user) => Map.of(user)..remove('passwordHash');

/// A change to a staff account the head office sent (services/hq.dart; see [BranchUser]): a new account with a
/// temporary password, switching one off or on, or a new temporary password. A temporary password must be changed
/// at the first sign-in. What cannot be done is passed over: a username this branch already has, an account it
/// does not have, or switching off its last active administrator.
void applyBranchUser(Repos r, Rec data, String now) {
  final username = '${data[BranchUser.username] ?? ''}'.trim().toLowerCase();
  if (!rules.usernamePattern.hasMatch(username)) return;
  final user = r.users.byUsername(username);
  final hash = data[BranchUser.passwordHash];
  final validHash = hash is String && hash.startsWith(r'pbkdf2_sha256$');
  switch (data[BranchUser.action]) {
    case BranchUser.add:
      final name = '${data['name'] ?? ''}'.trim();
      final role = data['role'];
      if (user != null || !validHash || name.isEmpty || (role != 'admin' && role != 'staff')) return;
      r.users.add(username, name, role! as String, hash, true, now);
    case BranchUser.setActive:
      final active = data['active'];
      if (user == null || active is! bool) return;
      if (!active && user['role'] == 'admin' && user['active'] == true && r.users.activeAdminCount() <= 1) return;
      r.users.update(user['id']! as int, user['name']! as String, user['role']! as String, active,
          user['passwordHash']! as String, user['mustChangePassword'] == true);
    case BranchUser.resetPassword:
      if (user == null || !validHash) return;
      r.users.update(user['id']! as int, user['name']! as String, user['role']! as String, user['active'] == true,
          hash, true);
  }
}

class AuthService {
  AuthService(this.db, this.session,
      {Map<String, (int, DateTime?)>? failures, DateTime Function()? clock, this.hasher = hashPassword})
      : failures = failures ?? {},
        clock = clock ?? DateTime.now;

  final Database db;
  final Session session;

  /// Failed attempts per username, and when a lock ends. Shared by every session on this PC.
  final Map<String, (int, DateTime?)> failures;
  final DateTime Function() clock;
  final PasswordHasher hasher;

  Future<Rec> login(String? username, String? password) async {
    final key = (username ?? '').trim().toLowerCase();
    final (count, lockedUntil) = failures[key] ?? (0, null);
    final now = clock();
    if (lockedUntil != null && lockedUntil.isAfter(now)) {
      final seconds = lockedUntil.difference(now).inSeconds + 1;
      throw AuthError('Too many failed attempts. Try again in $seconds seconds.');
    }
    final user = db.read((r) => r.users.byUsername(key));
    final valid = await verifyPassword(password ?? '', (user?['passwordHash'] as String?) ?? _dummyHash);
    if (user == null || !valid || user['active'] != true) {
      final failed = count + 1;
      failures[key] = failed >= maxFailures ? (0, clock().add(const Duration(seconds: lockSeconds))) : (failed, null);
      throw const AuthError('Incorrect username or password.');
    }
    failures.remove(key);
    final signedIn = publicUser(user);
    session.user = signedIn;
    return signedIn;
  }

  void logout() => session.user = null;

  Future<Rec> changePassword(String? current, String? next) async {
    final user = session.requireUser();
    wrap(() => rules.validatePassword(next));
    if (current == next) throw const ServiceError('Choose a new password that is different from the current one.');
    final row = db.read((r) => r.users.get(user['id']! as int))!;
    if (!await verifyPassword(current ?? '', row['passwordHash']! as String)) {
      throw const AuthError('Current password is incorrect.');
    }
    final hash = await hasher(next!);
    final updated = db.write((r) {
      r.users.update(row['id']! as int, row['name']! as String, row['role']! as String, row['active'] == true, hash, false);
      return publicUser(r.users.get(row['id']! as int)!);
    });
    session.user = updated;
    return updated;
  }
}

class UserService {
  UserService(this.db, this.session, {this.hasher = hashPassword});

  final Database db;
  final Session session;
  final PasswordHasher hasher;

  List<Rec> list() {
    session.requireAdmin();
    return db.read((r) => [for (final u in r.users.all()) publicUser(u)]);
  }

  Future<Rec> create(String? username, String? name, String? role, String? password) async {
    session.requireAdmin();
    final login = wrap(() => cleanText(username, 'Username', 32)).toLowerCase();
    if (!rules.usernamePattern.hasMatch(login)) {
      throw const ServiceError('Username must be 3-32 characters: letters, digits, dot, dash or underscore.');
    }
    final fullName = wrap(() => cleanText(name, 'Name', 80));
    if (fullName.isEmpty) throw const ServiceError("Enter the user's full name.");
    if (role != 'admin' && role != 'staff') throw const ServiceError('Role must be admin or staff.');
    wrap(() => rules.validatePassword(password));
    final hash = await hasher(password!);
    return db.write((r) {
      final id = wrap(() => r.users.add(login, fullName, role!, hash, true, utcStamp()));
      return publicUser(r.users.get(id)!);
    });
  }

  Future<Rec> update(int userId, String? name, String? role, bool active, {String? newPassword}) async {
    final acting = session.requireAdmin();
    final fullName = wrap(() => cleanText(name, 'Name', 80));
    if (fullName.isEmpty) throw const ServiceError("Enter the user's full name.");
    if (role != 'admin' && role != 'staff') throw const ServiceError('Role must be admin or staff.');
    if (userId == acting['id'] && (role != 'admin' || !active)) {
      throw const ServiceError('You cannot remove your own administrator access or deactivate your own account.');
    }
    String? newHash;
    if (newPassword != null && newPassword.isNotEmpty) {
      wrap(() => rules.validatePassword(newPassword));
      newHash = await hasher(newPassword);
    }
    return db.write((r) {
      final row = r.users.get(userId);
      if (row == null) throw const ServiceError('User not found.');
      r.users.update(userId, fullName, role!, active, newHash ?? row['passwordHash']! as String,
          newHash != null || row['mustChangePassword'] == true);
      if (r.users.activeAdminCount() == 0) throw const ServiceError('At least one active administrator is required.');
      return publicUser(r.users.get(userId)!);
    });
  }
}
