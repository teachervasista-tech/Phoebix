/// The one interface the UI talks to: `api.call('billing.checkout', {...})`.
///
/// * [LocalApi] runs the services in this isolate (tests, and anywhere the work is tiny).
/// * [IsolateApi] runs them in a background isolate that owns the database, so a slow query or the password
///   hash (PBKDF2, 240,000 rounds) never freezes the window. The PC app uses this.
/// * RemoteApi (M4) sends the same calls to the PC hub from a paired phone.
library;

import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import '../data/database.dart';
import 'package:phoebix_core/json.dart';
import '../services/bootstrap.dart';
import '../services/container.dart';
import '../services/core.dart';
import '../services/licensing.dart';
import 'methods.dart';
import 'protocol.dart';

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

  /// This PC's licence is missing or no longer valid: show the activation screen.
  bool get needsLicence => kind == 'licence';

  @override
  String toString() => message;
}

abstract class PhoebixApi {
  /// Run [method] ('service.method') with [args]. Throws [ApiError].
  Future<Object?> call(String method, [Json args = const {}]);

  /// A phone working on the PC's data (some PC-only screens are hidden).
  bool get isRemote => false;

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

/// Starts the hub next to the services in the worker isolate (see hub/server.dart); [folder] holds its
/// certificate.
typedef HubFactory = HubControl Function(Services services, String folder);

/// The PC's own controls over its hub (administrators, never from a phone).
Future<Object?> _hubCall(Services services, HubControl? hub, String method, Json args) async {
  services.session.requireAdmin();
  switch (method) {
    case 'hub.status':
      return hub?.status() ?? {'running': false, 'available': false, 'error': ''};
    case 'hub.apply':
      return await hub?.apply() ?? {'running': false, 'available': false, 'error': ''};
    case 'hub.pairingLink':
      if (hub == null || hub.status()['running'] != true) throw const ServiceError('Turn on phones and tablets first.');
      return hub.pairingLink(args.str('code'));
  }
  throw ApiError('Unknown request: $method', 'internal');
}

/// Runs one call against [services], turning every failure into an [ApiError]. [remote] calls come from a
/// paired phone and may use only the methods marked remote.
Future<Object?> dispatch(Services services, String method, Json args, {bool remote = false, HubControl? hub}) async {
  final found = methods[method];
  final hubCall = !remote && method.startsWith('hub.');
  if (!hubCall && (found == null || (remote && !found.remote))) {
    throw ApiError(remote ? 'This action is not available on phones and tablets.' : 'Unknown request: $method', 'internal');
  }
  final license = services.license;
  final allowedUnlicensed = method.startsWith('license.') || method.startsWith('registration.') || method == 'backup.auto';
  if (license != null && !license.ok && !allowedUnlicensed) {
    throw ApiError('${license.last['message'] ?? 'Phoebix is not licensed on this computer.'}', 'licence');
  }
  try {
    if (hubCall) return await _hubCall(services, hub, method, args);
    if (!found!.signedOut) services.session.requireUser();
    if (remote && args['prescription'] is String) {
      throw const ServiceError('Send the prescription file itself, not a file path.');
    }
    final result = await found.run(services, args);
    if (method == 'devices.revoke') hub?.forget(args.integer('deviceId'));
    // Restored data has its own users and devices: every phone signs in again.
    if (method == 'backup.restore') hub?.forgetAll();
    // The hub waits for the licence: start it once this PC is activated.
    if (method == 'license.activate' && (license?.ok ?? false)) await hub?.apply();
    return result;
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
  LocalApi(this.services, {this.hub});

  final Services services;
  final HubControl? hub;

  @override
  bool get isRemote => false;

  @override
  Future<Object?> call(String method, [Json args = const {}]) async {
    try {
      return await dispatch(services, method, args, hub: hub);
    } on ApiError {
      rethrow;
    } catch (error) {
      throw ApiError('Something went wrong: $error', 'internal');
    }
  }

  @override
  Future<void> close() async {
    await hub?.stop();
    services.db.close();
  }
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
  /// [hub] starts the phones-and-tablets hub next to the services, keeping its certificate in [folder].
  /// Backups go to [backups] (folder/backups when not given). [licensed] requires this PC's Keygen licence,
  /// kept in folder/license.
  static Future<IsolateApi> spawn(String path,
      {Json? sample, HubFactory? hub, String folder = '.', String? backups, bool licensed = false}) async {
    final replies = ReceivePort();
    final errors = ReceivePort();
    final isolate = await Isolate.spawn(_worker,
        (replies.sendPort, path, sample, hub, folder, backups ?? '$folder${Platform.pathSeparator}backups', licensed),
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
  bool get isRemote => false;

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

Future<void> _worker((SendPort, String, Json?, HubFactory?, String, String, bool) start) async {
  final (out, path, sample, startHub, folder, backups, licensed) = start;
  final Services services;
  HubControl? hub;
  final sep = Platform.pathSeparator;
  try {
    final db = Database.open(path);
    await bootstrap(db, sample: sample);
    final license = licensed ? await LicenseService.forThisDevice('$folder${sep}license') : null;
    // Checked offline here so the window opens at once; the app checks online right after.
    await license?.status();
    services = Services(db, backupDir: backups, license: license, appVersion: appVersion);
    hub = startHub?.call(services, folder);
    // A hub that cannot start (port taken) reports it in Settings; the app itself still opens.
    if (license == null || license.ok) await hub?.apply();
    unawaited(services.backup.autoBackup('startup'));
    // Sends to the head office every minute while connected; does nothing for a single shop.
    services.hq.start();
  } catch (error) {
    out.send(['failed', '$error']);
    return;
  }
  final inbox = ReceivePort();
  out.send(inbox.sendPort);
  await for (final message in inbox) {
    final call = message as List<Object?>;
    if (call[0] == 'close') {
      await services.hq.stop();
      await hub?.stop();
      services.db.close();
      (call[1]! as SendPort).send(true);
      inbox.close();
      break;
    }
    unawaited(_serve(services, hub, out, call));
  }
}

Future<void> _serve(Services services, HubControl? hub, SendPort out, List<Object?> call) async {
  final id = call[0]! as int;
  try {
    final result = await dispatch(services, call[1]! as String, (call[2]! as Map).cast<String, Object?>(), hub: hub);
    out.send([id, true, result]);
  } on ApiError catch (error) {
    out.send([id, false, error.kind, error.message]);
  } catch (error) {
    out.send([id, false, 'internal', 'Something went wrong: $error']);
  }
}
