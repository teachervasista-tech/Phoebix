/// Head office: a branch of a pharmacy group sends what changes in its database to the group's head-office server,
/// for the owner app to show across branches. A single shop never uses it.
///
/// * Only a licence with the MULTI_BRANCH entitlement may connect (development builds and tests have no licence
///   and may). The owner gets a one-time enrolment code; [HqService.enrol] sends it and keeps the token.
/// * From then on the database's triggers note every change in the outbox (data/schema.dart), and
///   [HqService.pushPending] sends it in batches: every minute, on Sync now, and after enrolling. The branch keeps
///   working offline; what was not sent waits in the outbox.
/// * After each push the branch fetches the head office's commands and confirms them, so they come once: stock
///   transfers to dispatch or receive are stored (services/transfers.dart acts on them with staff), and products
///   of the central list are taken in (services/central.dart), and so are changes to staff accounts
///   (services/accounts.dart).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:phoebix_sync_protocol/sync_protocol.dart';

import '../data/database.dart';
import 'accounts.dart';
import 'central.dart';
import 'core.dart';
import 'licensing.dart';

/// Sends one JSON request: (HTTP status, decoded JSON reply or {}). Throws [Offline] when the server cannot be
/// reached.
typedef HqTransport = Future<(int, Rec)> Function(String method, String url, Map<String, String> headers, Rec? body);

const hqTimeout = Duration(seconds: 30);

/// How often a connected branch sends what changed.
const pushInterval = Duration(minutes: 1);

const _key = 'hq';

Future<(int, Rec)> httpHq(String method, String url, Map<String, String> headers, Rec? body) async {
  final client = HttpClient()..connectionTimeout = hqTimeout;
  try {
    final request = await client.openUrl(method, Uri.parse(url)).timeout(hqTimeout);
    headers.forEach(request.headers.set);
    if (body != null) {
      request.headers.contentType = ContentType.json;
      request.add(utf8.encode(jsonEncode(body)));
    }
    final response = await request.close().timeout(hqTimeout);
    final text = await response.transform(utf8.decoder).join().timeout(hqTimeout);
    Object? decoded;
    try {
      decoded = text.isEmpty ? null : jsonDecode(text);
    } on FormatException {
      decoded = null;
    }
    return (response.statusCode, decoded is Map ? decoded.cast<String, Object?>() : <String, Object?>{});
  } on SocketException catch (error) {
    throw Offline(error.message);
  } on TimeoutException {
    throw const Offline('The head office did not answer in time.');
  } on HandshakeException catch (error) {
    throw Offline(error.message);
  } on HttpException catch (error) {
    throw Offline(error.message);
  } finally {
    client.close(force: true);
  }
}

/// [text] as a head-office address ('https://hq.example.com'), or throws [ServiceError]. Plain http is allowed only
/// on this computer, for trying a server out.
String serverAddress(String? text) {
  try {
    return headOfficeAddress(text);
  } on ProtocolError catch (error) {
    throw ServiceError(error.message);
  }
}

class HqService {
  HqService(this.db, this.session, {this.license, HqTransport? transport, this.appVersion = '', DateTime Function()? clock})
      : transport = transport ?? httpHq,
        clock = clock ?? (() => DateTime.now().toUtc());

  final Database db;
  final Session session;

  /// This PC's licence; null where none is needed (development builds, tests): then any PC may connect.
  final LicenseService? license;
  final HqTransport transport;
  final String appVersion;
  final DateTime Function() clock;

  Future<void>? _pushing;
  Timer? _timer;

  /// Why this PC may not connect to a head office, or null when it may.
  String? get unavailableReason {
    final licence = license;
    if (licence == null) return null;
    if (!licence.ok) return 'Activate the licence first.';
    if (!licence.entitled(multiBranchEntitlement)) {
      return 'This licence is for a single shop. To see several branches together in the owner app, ask Vasista '
          'Tech to add branches to your licence.';
    }
    return null;
  }

  Rec? _enrolment() {
    final saved = db.read((r) => r.settings.has(_key) ? r.settings.get(_key, const {}) : null);
    return saved == null || '${saved['token'] ?? ''}'.isEmpty ? null : saved;
  }

  void _note(Rec changes) => db.write((r) {
        if (r.settings.has(_key)) r.settings.put(_key, {...r.settings.get(_key, const {}), ...changes});
      });

  Map<String, String> _headers({String? token}) => {
        protocolHeader: '$protocolVersion',
        if (appVersion.isNotEmpty) 'x-phoebix-app': appVersion,
        if (token != null) 'authorization': 'Bearer $token',
      };

  static String _refusal(int status, Rec reply) =>
      reply['error'] is String ? reply['error']! as String : 'The head office answered with an error ($status).';

  /// What Settings shows: whether this PC may connect, and if it is connected, to whom and how sending goes.
  Rec status() {
    session.requireAdmin();
    final saved = _enrolment();
    final reason = unavailableReason;
    return {
      'available': reason == null, 'reason': reason ?? '', 'enrolled': saved != null,
      'pending': db.read((r) => r.sync.pendingCount()),
      if (saved != null) ...{
        for (final k in ['server', 'orgName', 'branchName', 'branchId', 'enrolledAt', 'lastPushAt', 'lastError',
            'lastErrorAt'])
          k: saved[k] ?? '',
      },
    };
  }

  /// Connects this PC to the head office at [server] with a one-time [code], then sends everything it holds.
  Future<Rec> enrol(String? server, String? code) async {
    session.requireAdmin();
    final reason = unavailableReason;
    if (reason != null) throw ServiceError(reason);
    if (_enrolment() != null) throw const ServiceError('This computer is already connected to a head office.');
    final address = serverAddress(server);
    final plain = normaliseEnrolCode(code ?? '');
    if (plain == null) throw const ServiceError('Enter the 9-character enrolment code, such as 7K4-Q2M-95X.');
    final store = db.read((r) => r.settings.get('store', const {}));
    final name = ['${store['name'] ?? ''}', '${store['branch'] ?? ''}'].where((s) => s.trim().isNotEmpty).join(' · ');
    final int answer;
    final Rec reply;
    try {
      (answer, reply) = await transport('POST', '$address$enrolPath', _headers(),
          EnrolRequest(code: plain, branchName: name.isEmpty ? 'Branch' : name, appVersion: appVersion.isEmpty ? '?' : appVersion)
              .toJson());
    } on Offline {
      throw const ServiceError('Cannot reach the head office. Check the address and the internet connection.');
    }
    if (answer != 201) throw ServiceError(_refusal(answer, reply));
    final EnrolReply enrolled;
    try {
      enrolled = EnrolReply.fromJson(reply);
    } on ProtocolError {
      throw const ServiceError('The head office gave an answer Phoebix does not understand. Check the address.');
    }
    db.write((r) {
      r.settings.put(_key, {
        'server': address, 'orgId': enrolled.orgId, 'orgName': enrolled.orgName, 'branchId': enrolled.branchId,
        'branchName': enrolled.branchName, 'token': enrolled.token, 'enrolledAt': clock().toIso8601String(),
        'lastPushAt': '', 'lastError': '', 'lastErrorAt': '',
      });
      r.sync
        ..setEnabled(true)
        ..queueEverything();
    });
    await pushPending();
    return status();
  }

  /// Sends what waits in the outbox, a batch at a time, until it is empty or sending fails, then fetches the
  /// head office's commands. One exchange runs at a time; a call while one runs waits for it. Never throws: a
  /// failure is kept for [status].
  Future<void> pushPending() => _pushing ??= _exchange().whenComplete(() => _pushing = null);

  Future<void> _exchange() async {
    if (await _push()) await _pull();
  }

  /// True when everything was sent.
  Future<bool> _push() async {
    while (true) {
      final saved = _enrolment();
      if (saved == null) return false;
      final reason = unavailableReason;
      if (reason != null) return _fail(reason);
      final (request, through) = db.read((r) => _batch(r.sync));
      if (through == 0) return true;
      final int status;
      final Rec reply;
      try {
        (status, reply) = await transport('POST', '${saved['server']}$pushPath', _headers(token: '${saved['token']}'),
            request.toJson());
      } on Offline {
        return _fail('Cannot reach the head office; changes wait on this computer.');
      }
      final acked = status == 200 && reply['ackedThrough'] == request.lastSeq;
      if (!acked) return _fail(status == 200 ? 'The head office did not confirm the changes.' : _refusal(status, reply));
      db.write((r) {
        r.sync.forget(through);
        if (r.settings.has(_key)) {
          r.settings.put(_key, {...r.settings.get(_key, const {}), 'lastPushAt': clock().toIso8601String(), 'lastError': ''});
        }
      });
    }
  }

  /// Notes [message] for [status]; false, for [_push].
  bool _fail(String message) {
    _note({'lastError': message, 'lastErrorAt': clock().toIso8601String()});
    return false;
  }

  /// Fetches the head office's commands, stores what this branch understands, and confirms it, until none are
  /// left. A kind this version does not know stays unconfirmed, for an update to act on.
  Future<void> _pull() async {
    while (true) {
      final saved = _enrolment();
      if (saved == null) return;
      final headers = _headers(token: '${saved['token']}');
      final List<Command> commands;
      try {
        final (status, reply) = await transport('GET', '${saved['server']}$commandsPath', headers, null);
        if (status != 200) {
          _fail(_refusal(status, reply));
          return;
        }
        commands = commandsFromJson(reply);
      } on Offline {
        _fail('Cannot reach the head office; changes wait on this computer.');
        return;
      } on ProtocolError {
        _fail('The head office sent something this version of Phoebix does not understand. Update Phoebix.');
        return;
      }
      final ids = db.write((r) {
        final stored = <int>[];
        for (final c in commands) {
          switch (c.kind) {
            case CommandKind.transfer:
              // One for another branch is not this branch's to act on; confirmed all the same.
              final direction = _directionOf(c.data, saved['branchId']);
              if (direction != null) r.transfers.apply(c.data, direction, clock().toIso8601String());
            case CommandKind.product:
              applyCentralProduct(r, c.data);
            case CommandKind.user:
              applyBranchUser(r, c.data, clock().toIso8601String());
            default:
              continue;
          }
          stored.add(c.id);
        }
        return stored;
      });
      if (ids.isEmpty) return;
      try {
        final (status, reply) = await transport('POST', '${saved['server']}$commandsAckPath', headers, {'ids': ids});
        if (status != 200) {
          _fail(_refusal(status, reply));
          return;
        }
      } on Offline {
        return; // Stored here already; the head office sends them again and they change nothing.
      }
      if (commands.length < maxCommandsPerPull) return;
    }
  }

  static String? _directionOf(Rec transfer, Object? branchId) {
    final from = transfer['from'];
    final to = transfer['to'];
    if (from is Map && from['id'] == branchId) return 'out';
    if (to is Map && to['id'] == branchId) return 'in';
    return null;
  }

  /// The next push from the outbox, and the last outbox seq it covers (0: nothing to send). A reset row starts
  /// a batch of its own, so the head office forgets before, never after, what follows it.
  static (PushRequest, int) _batch(SyncRepo sync) {
    final rows = sync.pending(maxChangesPerPush);
    if (rows.isEmpty) return (const PushRequest([]), 0);
    final reset = rows.first['op'] == 'reset';
    final taken = <Rec>[if (reset) rows.first];
    for (final row in rows.skip(reset ? 1 : 0)) {
      if (row['op'] == 'reset') break;
      taken.add(row);
    }
    // A record changed several times is sent once, as it is now, at the place of its last change.
    final latest = <(String, String), Rec>{
      for (final row in taken) if (row['op'] != 'reset') ('${row['entity']}', '${row['id']}'): row,
    };
    final changes = [
      for (final row in latest.values.toList()..sort((a, b) => (a['seq']! as int).compareTo(b['seq']! as int)))
        if (sync.current('${row['entity']}', '${row['id']}') case final data?)
          Change(seq: row['seq']! as int, entity: '${row['entity']}', id: '${row['id']}', at: '${row['at']}', data: data)
        else
          Change.deleted(seq: row['seq']! as int, entity: '${row['entity']}', id: '${row['id']}', at: '${row['at']}'),
    ];
    return (PushRequest(changes, reset: reset), taken.last['seq']! as int);
  }

  /// Sends what is waiting now (Settings → Sync now) and gives [status].
  Future<Rec> syncNow() async {
    session.requireAdmin();
    if (_enrolment() == null) throw const ServiceError('This computer is not connected to a head office.');
    await pushPending();
    return status();
  }

  /// Stops sending, forgets the head office and empties the outbox. The head office is told when it can be
  /// reached, and stops accepting this computer's token.
  Future<Rec> disconnect() async {
    session.requireAdmin();
    final saved = _enrolment();
    if (saved == null) throw const ServiceError('This computer is not connected to a head office.');
    await _pushing;
    try {
      await transport('DELETE', '${saved['server']}$branchPath', _headers(token: '${saved['token']}'), null);
    } on Offline {
      // Disconnected here all the same; Vasista Tech can revoke the token on the server.
    }
    db.write((r) {
      r.sync.setEnabled(false);
      r.settings.remove(_key);
    });
    return status();
  }

  /// After a restore from a backup the head office may hold records the restored data no longer has: when the
  /// restored data is connected, everything is sent again from a reset.
  void afterRestore() {
    if (_enrolment() == null) return;
    db.write((r) {
      r.sync
        ..setEnabled(true)
        ..forget(1 << 62)
        ..queueEverything();
    });
    unawaited(pushPending());
  }

  /// Sends now and then every [pushInterval] (the PC's worker calls it once at start).
  void start() {
    _timer ??= Timer.periodic(pushInterval, (_) => unawaited(pushPending()));
    unawaited(pushPending());
  }

  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
    await _pushing;
  }
}
