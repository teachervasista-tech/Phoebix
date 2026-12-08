/// Service-layer errors, the signed-in session, and small helpers every service uses.
library;

import 'dart:math';

import '../data/database.dart';
import 'package:phoebix_core/errors.dart';

/// A problem the user can fix; its message is shown as it is.
class ServiceError implements Exception {
  const ServiceError(this.message);

  final String message;

  @override
  String toString() => message;
}

class AuthError extends ServiceError {
  const AuthError(super.message);
}

/// Nobody is signed in (or the session ended): the user has to sign in again.
class SignInRequired extends AuthError {
  const SignInRequired() : super('Sign in to continue.');
}

class PaymentGatewayError extends ServiceError {
  const PaymentGatewayError(super.message);
}

/// Who is signed in. The desktop has one; the hub keeps one per paired device.
class Session {
  Rec? user;

  bool get isAdmin => user?['role'] == 'admin';

  Rec requireUser() {
    final current = user;
    if (current == null) throw const SignInRequired();
    return current;
  }

  Rec requireAdmin() {
    final current = requireUser();
    if (current['role'] != 'admin') throw const AuthError('Only an administrator can do this.');
    return current;
  }

  int get userId => requireUser()['id']! as int;

  String get username => requireUser()['username']! as String;

  /// Stamped on a bill: who made it.
  Rec soldBy() {
    final current = requireUser();
    return {'userId': current['id'], 'username': current['username'], 'name': current['name']};
  }
}

/// Run a domain rule; its error becomes a ServiceError with the same message, and a data constraint likewise.
T wrap<T>(T Function() call) {
  try {
    return call();
  } on RuleError catch (error) {
    throw ServiceError(error.message);
  } on DataError catch (error) {
    throw ServiceError(error.message);
  }
}

String _two(int n) => n.toString().padLeft(2, '0');

/// Local time without fractions of a second: '2026-06-15T14:05:09'.
String nowStamp([DateTime? at]) {
  final t = at ?? DateTime.now();
  return '${t.year}-${_two(t.month)}-${_two(t.day)}T${_two(t.hour)}:${_two(t.minute)}:${_two(t.second)}';
}

/// UTC time for records that cross devices.
String utcStamp() => DateTime.now().toUtc().toIso8601String();

final _random = Random.secure();

/// Random hex text, for ids that must not repeat.
String randomHex(int length) =>
    List.generate(length, (_) => _random.nextInt(16).toRadixString(16)).join();

/// A record's field as a list of records.
List<Rec> records(Object? value) =>
    value is List ? [for (final v in value) if (v is Map) v.cast<String, Object?>()] : <Rec>[];

/// A record's field as a record.
Rec recordOf(Object? value) => value is Map ? value.cast<String, Object?>() : <String, Object?>{};

int intOf(Object? value, [int fallback = 0]) =>
    value is int ? value : value is num ? value.round() : fallback;
