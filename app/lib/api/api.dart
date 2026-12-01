/// The one interface the UI talks to: `api.call('billing.checkout', {...})`.
///
/// * [LocalApi] runs the services in this isolate (tests, and anywhere the work is tiny).
/// * [IsolateApi] runs them in a background isolate that owns the database, so a slow query or the password
///   hash (PBKDF2, 240,000 rounds) never freezes the window. The PC app uses this.
/// * RemoteApi (M4) sends the same calls to the PC hub from a paired phone.
library;

import 'dart:async';
import 'dart:isolate';

import '../data/database.dart';
import '../domain/json.dart';
import '../services/bootstrap.dart';
import '../services/container.dart';
import '../services/core.dart';
import 'methods.dart';

/// What went wrong, in words the user can act on. [kind] lets the UI react: 'signIn' sends the user back to
/// sign in, 'auth' is a refusal, 'unavailable' means the PC cannot be reached, 'internal' is a bug.
class ApiError implements Exception {
  const ApiError(this.message, [this.kind = 'service']);

  final String message;
  final String kind;

  /// Not allowed (for example a cashier asking for an administrator's page).
  bool get isAuth => kind == 'auth' || kind == 'signIn';

  /// Nobody is signed in any more: show the sign-in screen.
  bool get needsSignIn => kind == 'signIn';

  @override
  String toString() => message;
}

abstract class PhoebixApi {
  /// Run [method] ('service.method') with [args]. Throws [ApiError].
  Future<Object?> call(String method, [Json args = const {}]);

  Future<void> close();
}

/// Typed reads of call results.
extension ApiCalls on PhoebixApi {
  Future<Json> record(String method, [Json args = const {}]) async {
    final result = await call(method, args);
    return result is Map ? result.cast<String, Object?>() : <String, Object?>{};
  }

  Future<Json?> maybeRecord(String method, [Json args = const {}]) async {
    final result = await call(method, args);
    return result is Map ? result.cast<String, Object?>() : null;
  }

  Future<List<Json>> records(String method, [Json args = const {}]) async {
    final result = await call(method, args);
    return result is List ? [for (final r in result) if (r is Map) r.cast<String, Object?>()] : <Json>[];
  }
}

/// Runs one call against [services], turning every failure into an [ApiError].
Future<Object?> dispatch(Services services, String method, Json args, {bool remote = false}) async {
  final found = methods[method];
  if (found == null || (remote && !found.remote)) throw ApiError('Unknown request: $method', 'internal');
  try {
    if (!found.signedOut) services.session.requireUser();
    return await found.run(services, args);
  } on SignInRequired catch (error) {
    throw ApiError(error.message, 'signIn');
  } on AuthError catch (error) {
    throw ApiError(error.message, 'auth');
  } on PaymentGatewayError catch (error) {
    throw ApiError(error.message, 'payment');
  } on ServiceError catch (error) {
    throw ApiError(error.message);
  } on DataError catch (error) {
    throw ApiError(error.message);
  }
}

class LocalApi implements PhoebixApi {
  LocalApi(this.services);

  final Services services;

  @override
  Future<Object?> call(String method, [Json args = const {}]) async {
    try {
      return await dispatch(services, method, args);
    } on ApiError {
      rethrow;
    } catch (error) {
      throw ApiError('Something went wrong: $error', 'internal');
    }
  }

  @override
  Future<void> close() async => services.db.close();
}

/// Services in a background isolate over the database file at [path].
class IsolateApi implements PhoebixApi {
  IsolateApi._(this._isolate, this._send, this._replies);

  final Isolate _isolate;
  final SendPort _send;
  final ReceivePort _replies;
  final _pending = <int, Completer<Object?>>{};
  var _next = 0;
  var _closed = false;

  /// Opens (creating if needed) the database at [path]. [sample] seeds demo data into a new database.
  static Future<IsolateApi> spawn(String path, {Json? sample}) async {
    final replies = ReceivePort();
    final errors = ReceivePort();
    final isolate = await Isolate.spawn(_worker, (replies.sendPort, path, sample),
        onError: errors.sendPort, debugName: 'phoebix-services');
    final ready = Completer<SendPort>();
    late final IsolateApi api;
    replies.listen((message) {
      if (!ready.isCompleted) {
        if (message is SendPort) {
          ready.complete(message);
        } else {
          ready.completeError(ApiError('Phoebix could not open its database: ${(message as List)[1]}', 'internal'));
        }
        return;
      }
      api._reply(message as List<Object?>);
    });
    errors.listen((error) {
      final text = error is List && error.isNotEmpty ? '${error.first}' : '$error';
      if (!ready.isCompleted) ready.completeError(ApiError('Phoebix could not start: $text', 'internal'));
    });
    try {
      api = IsolateApi._(isolate, await ready.future, replies);
    } catch (_) {
      isolate.kill();
      replies.close();
      errors.close();
      rethrow;
    }
    return api;
  }

  void _reply(List<Object?> message) {
    final completer = _pending.remove(message[0]! as int);
    if (completer == null) return;
    if (message[1] == true) {
      completer.complete(message[2]);
    } else {
      completer.completeError(ApiError(message[3]! as String, message[2]! as String));
    }
  }

  @override
  Future<Object?> call(String method, [Json args = const {}]) {
    if (_closed) return Future.error(const ApiError('Phoebix is closing.', 'unavailable'));
    final id = _next++;
    final completer = _pending[id] = Completer<Object?>();
    _send.send([id, method, args]);
    return completer.future;
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    final done = ReceivePort();
    _send.send(['close', done.sendPort]);
    await done.first.timeout(const Duration(seconds: 5), onTimeout: () => null);
    done.close();
    _replies.close();
    _isolate.kill();
    for (final waiting in _pending.values) {
      waiting.completeError(const ApiError('Phoebix is closing.', 'unavailable'));
    }
    _pending.clear();
  }
}

Future<void> _worker((SendPort, String, Json?) start) async {
  final (out, path, sample) = start;
  final Services services;
  try {
    final db = Database.open(path);
    await bootstrap(db, sample: sample);
    services = Services(db);
  } catch (error) {
    out.send(['failed', '$error']);
    return;
  }
  final inbox = ReceivePort();
  out.send(inbox.sendPort);
  await for (final message in inbox) {
    final call = message as List<Object?>;
    if (call[0] == 'close') {
      services.db.close();
      (call[1]! as SendPort).send(true);
      inbox.close();
      break;
    }
    unawaited(_serve(services, out, call));
  }
}

Future<void> _serve(Services services, SendPort out, List<Object?> call) async {
  final id = call[0]! as int;
  try {
    final result = await dispatch(services, call[1]! as String, (call[2]! as Map).cast<String, Object?>());
    out.send([id, true, result]);
  } on ApiError catch (error) {
    out.send([id, false, error.kind, error.message]);
  } catch (error) {
    out.send([id, false, 'internal', 'Something went wrong: $error']);
  }
}
