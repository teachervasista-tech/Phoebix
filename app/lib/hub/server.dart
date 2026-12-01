/// The HTTPS server inside the PC app that serves paired phones and tablets (ported from phx/hub/server.py).
///
/// Each paired device gets its own signed-in session over the PC's database (Services.forSession), so a phone
/// signs in as its own user. Only methods marked remote in api/methods.dart can be called; see api/protocol.dart
/// for the endpoints. The hub also answers discovery broadcasts so a phone finds the PC after its address changes.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../api/api.dart';
import '../api/protocol.dart';
import '../api/protocol.dart' as protocol show pairingLink;
import '../domain/json.dart';
import '../services/container.dart';
import '../services/core.dart';
import 'tls.dart';

const idleSignOut = Duration(hours: 8);
const requestTimeout = Duration(seconds: 30);

/// This PC's address on the shop network: a private IPv4 address, home and office ranges first.
Future<String> lanAddress() async {
  final candidates = <String>[];
  try {
    for (final nic in await NetworkInterface.list(type: InternetAddressType.IPv4)) {
      candidates.addAll(nic.addresses.where((a) => !a.isLoopback && !a.isLinkLocal).map((a) => a.address));
    }
  } on SocketException {
    return '127.0.0.1';
  }
  int rank(String a) => a.startsWith('192.168.')
      ? 0
      : a.startsWith('10.')
          ? 1
          : RegExp(r'^172\.(1[6-9]|2\d|3[01])\.').hasMatch(a)
              ? 2
              : 3;
  candidates.sort((a, b) => rank(a).compareTo(rank(b)));
  return candidates.isEmpty ? '127.0.0.1' : candidates.first;
}

class Hub {
  Hub(this.services, this.folder,
      {this.port = defaultHubPort, this.host, this.discovery = discoveryPort, this.idle = idleSignOut, DateTime Function()? clock})
      : clock = clock ?? DateTime.now;

  final Services services;
  final String folder;
  int port;

  /// Where to listen; all interfaces when null (tests use the loopback address).
  final String? host;

  /// UDP port for discovery; null turns discovery off, 0 picks a free port (tests).
  int? discovery;
  final Duration idle;
  final DateTime Function() clock;

  String fingerprint = '';
  String address = '';
  HttpServer? _server;
  RawDatagramSocket? _responder;
  final _sessions = <int, (Services, DateTime)>{};

  bool get running => _server != null;

  Future<Hub> start() async {
    final certificate = ensureCertificate(folder);
    fingerprint = certificate.fingerprint;
    final server = await HttpServer.bindSecure(host ?? InternetAddress.anyIPv4, port, certificate.context());
    server
      ..idleTimeout = requestTimeout
      ..serverHeader = 'PhoebixHub';
    _server = server;
    port = server.port;
    address = host ?? await lanAddress();
    server.listen((request) => unawaited(_handle(request)));
    final udp = discovery;
    if (udp != null) {
      try {
        final socket = await RawDatagramSocket.bind(host ?? InternetAddress.anyIPv4, udp, reuseAddress: true);
        discovery = socket.port;
        _responder = socket..listen((event) => _answer(socket, event));
      } on SocketException {
        // Discovery is a convenience: phones still reach the PC at the address they paired with.
        discovery = null;
      }
    }
    return this;
  }

  Future<void> stop() async {
    _responder?.close();
    _responder = null;
    await _server?.close(force: true);
    _server = null;
    _sessions.clear();
  }

  String pairingLink(String code) => protocol.pairingLink(address, port, fingerprint, code);

  /// Each device's own services (its own signed-in user); an idle device is signed out.
  Services sessionFor(Json device) {
    final id = device.integer('id');
    final now = clock();
    final (session, lastUsed) = _sessions[id] ?? (services.forSession(), now);
    if (now.difference(lastUsed) > idle) session.session.user = null;
    _sessions[id] = (session, now);
    return session;
  }

  void forget(int deviceId) => _sessions.remove(deviceId);

  void forgetAll() => _sessions.clear();

  void _answer(RawDatagramSocket socket, RawSocketEvent event) {
    if (event != RawSocketEvent.read) return;
    final packet = socket.receive();
    if (packet == null) return;
    final text = utf8.decode(packet.data, allowMalformed: true);
    if (text == '$discoveryAsk$fingerprint') {
      socket.send(utf8.encode('$discoveryAnswer$fingerprint:$port'), packet.address, packet.port);
    }
  }

  // ---- requests --------------------------------------------------------------------------------------------

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    try {
      final (status, body) = await _route(request);
      final bytes = encodeBody(body);
      response
        ..statusCode = status
        ..headers.contentType = ContentType.json
        ..contentLength = bytes.length
        ..add(bytes);
    } catch (_) {
      // Never leak internals to the network.
      response.statusCode = HttpStatus.internalServerError;
    } finally {
      await response.close().catchError((_) => response);
    }
  }

  static (int, Json) _error(int status, String kind, String message) =>
      (status, {'error': {'kind': kind, 'message': message}});

  Future<(int, Json)> _route(HttpRequest request) async {
    final path = request.uri.path;
    if (request.method == 'GET' && path == '/ping') return (200, {'app': 'phoebix', 'version': appVersion});
    if (request.method != 'POST' || (path != '/pair' && path != '/rpc')) return _error(404, 'notFound', 'Not found.');
    final length = request.contentLength;
    if (length > maxBody) return _error(413, 'service', 'The request is too large.');
    final Json body;
    try {
      final bytes = <int>[];
      await for (final chunk in request.timeout(requestTimeout)) {
        bytes.addAll(chunk);
        if (bytes.length > maxBody) return _error(413, 'service', 'The request is too large.');
      }
      final decoded = decodeBody(bytes);
      if (decoded is! Map) throw const FormatException('not an object');
      body = decoded.cast<String, Object?>();
    } on Object {
      return _error(400, 'service', 'The request could not be read.');
    }
    if (path == '/pair') {
      try {
        return (200, services.devices.completePairing(body.strOrNull('code'), body.strOrNull('name')));
      } on ServiceError catch (error) {
        return _error(200, 'service', error.message);
      }
    }
    final auth = request.headers.value(HttpHeaders.authorizationHeader) ?? '';
    final token = auth.startsWith('Bearer ') ? auth.substring(7).trim() : '';
    final device = services.devices.deviceForToken(token);
    if (device == null) {
      return _error(401, 'notPaired',
          'This device is not paired with the PC (or was removed). Pair it again from Settings on the PC.');
    }
    final method = body.str('method');
    final args = body['args'];
    if (args is! Map) return _error(400, 'service', 'The request could not be read.');
    try {
      final result = await dispatch(sessionFor(device), method, args.cast<String, Object?>(), remote: true);
      return (200, {'result': result});
    } on ApiError catch (error) {
      return _error(200, error.kind, error.message);
    }
  }
}

/// What the PC app holds: keeps the hub running or stopped to match the saved setting.
class HubController implements HubControl {
  HubController(this.services, this.folder, {this.host, this.discovery = discoveryPort});

  /// For IsolateApi.spawn: the hub on all interfaces, with discovery.
  static HubControl create(Services services, String folder) => HubController(services, folder);

  final Services services;
  final String folder;
  final String? host;
  final int? discovery;
  Hub? hub;
  String error = '';

  @override
  Future<Json> apply() async {
    final settings = services.devices.hubSettings();
    final wanted = settings.flag('enabled');
    final port = settings.integer('port', defaultHubPort);
    final current = hub;
    if (current != null && (!wanted || current.port != port)) {
      await current.stop();
      hub = null;
    }
    if (wanted && hub == null) {
      try {
        hub = await Hub(services, folder, port: port, host: host, discovery: discovery).start();
        error = '';
      } on SocketException catch (e) {
        hub = null;
        error = 'Could not start on port $port: ${e.osError?.message ?? e.message}. Another program may be using '
            'it; choose another port.';
      }
    }
    if (!wanted) error = '';
    return status();
  }

  @override
  Json status() {
    final h = hub;
    return {
      'available': true, 'running': h?.running ?? false, 'address': h?.address ?? '',
      'port': h?.port ?? services.devices.hubSettings().integer('port', defaultHubPort),
      'fingerprint': h?.fingerprint ?? '', 'error': error,
    };
  }

  @override
  String pairingLink(String code) {
    final h = hub;
    if (h == null) throw const ServiceError('Turn on phones and tablets first.');
    return h.pairingLink(code);
  }

  @override
  void forget(int deviceId) => hub?.forget(deviceId);

  @override
  void forgetAll() => hub?.forgetAll();

  @override
  Future<void> stop() async {
    await hub?.stop();
    hub = null;
  }
}
