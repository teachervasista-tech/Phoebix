/// A paired phone's API: the same calls as on the PC, sent to the PC's hub over the shop Wi-Fi
/// (ported from phx/client/remote.py).
///
/// The connection trusts exactly one certificate, the one whose SHA-256 came in the pairing QR code, so the
/// phone only ever talks to that PC. When the PC's address changes, the phone finds it again by broadcasting
/// the fingerprint on the network.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;

import '../domain/json.dart';
import 'api.dart';
import 'protocol.dart';

const connectTimeout = Duration(seconds: 6);
const replyTimeout = Duration(seconds: 30);

const unreachable = "Can't reach the Phoebix PC. Check that Phoebix is open on the PC and that this device is on the "
    "shop's Wi-Fi.";

/// The address and port of the PC with this certificate [fingerprint], by asking the network; null if none
/// answers within [wait]. [targets] are where to ask (the broadcast address, or the loopback in tests).
Future<(String, int)?> findHub(String fingerprint,
    {List<InternetAddress>? targets, int port = discoveryPort, Duration wait = const Duration(seconds: 3)}) async {
  RawDatagramSocket socket;
  try {
    socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0)..broadcastEnabled = true;
  } on SocketException {
    return null;
  }
  final found = Completer<(String, int)?>();
  socket.listen((event) {
    if (event != RawSocketEvent.read) return;
    final packet = socket.receive();
    if (packet == null) return;
    final text = utf8.decode(packet.data, allowMalformed: true);
    final prefix = '$discoveryAnswer$fingerprint:';
    if (!text.startsWith(prefix) || found.isCompleted) return;
    final hubPort = int.tryParse(text.substring(prefix.length));
    if (hubPort != null) found.complete((packet.address.address, hubPort));
  });
  final ask = utf8.encode('$discoveryAsk$fingerprint');
  for (final target in targets ?? [InternetAddress('255.255.255.255')]) {
    try {
      socket.send(ask, target, port);
    } on SocketException {
      // A network that refuses broadcasts: nothing to find there.
    }
  }
  try {
    return await found.future.timeout(wait, onTimeout: () => null);
  } finally {
    socket.close();
  }
}

class RemoteApi implements PhoebixApi {
  RemoteApi(this.link, {this.onLinkChanged, this.discover = true, this.discoveryTargets, this.findPort = discoveryPort});

  HubLink link;

  /// The PC was found at a new address: the app saves [link] so the next start goes there directly.
  final void Function(HubLink link)? onLinkChanged;
  final bool discover;
  final List<InternetAddress>? discoveryTargets;
  
  /// The UDP port the PC answers discovery on.
  final int findPort;
  var _closed = false;

  @override
  bool get isRemote => true;

  /// Exchanges the one-time code of a pairing link for this device's token. Throws [ApiError].
  static Future<HubLink> pair(String pairingText, String deviceName) async {
    final HubLink target;
    final String code;
    try {
      (target, code) = parsePairingLink(pairingText);
    } on PairingLinkError catch (error) {
      throw ApiError('$error');
    }
    final reply = await _send(target, 'POST', '/pair', {'code': code, 'name': deviceName});
    return target.copyWith(token: reply.str('token'), name: reply.str('name'));
  }

  Future<Json> ping() => _request('GET', '/ping', null);

  @override
  Future<Object?> call(String method, [Json args = const {}]) async =>
      (await _request('POST', '/rpc', {'method': method, 'args': args}))['result'];

  @override
  Future<void> close() async => _closed = true;

  Future<Json> _request(String method, String path, Json? body) async {
    if (_closed) throw const ApiError('Phoebix is closing.', 'unavailable');
    try {
      return await _send(link, method, path, body);
    } on ApiError catch (error) {
      if (error.kind != 'unavailable' || !discover) rethrow;
      final found = await findHub(link.fingerprint, targets: discoveryTargets, port: findPort);
      if (found == null || (found.$1 == link.host && found.$2 == link.port)) rethrow;
      link = link.copyWith(host: found.$1, port: found.$2);
      onLinkChanged?.call(link);
      return _send(link, method, path, body);
    }
  }

  static Future<Json> _send(HubLink to, String method, String path, Json? body) async {
    var wrongCertificate = false;
    // No certificate authority is trusted: every certificate goes through the fingerprint check.
    final client = HttpClient(context: SecurityContext(withTrustedRoots: false))
      ..connectionTimeout = connectTimeout
      ..badCertificateCallback = (cert, host, port) {
        final matches = crypto.sha256.convert(cert.der).toString() == to.fingerprint;
        wrongCertificate = !matches;
        return matches;
      };
    try {
      final request = await client.openUrl(method, Uri(scheme: 'https', host: to.host, port: to.port, path: path));
      if (to.token.isNotEmpty) request.headers.set(HttpHeaders.authorizationHeader, 'Bearer ${to.token}');
      if (body != null) {
        final bytes = encodeBody(body);
        request.headers.contentType = ContentType.json;
        request.contentLength = bytes.length;
        request.add(bytes);
      }
      final response = await request.close().timeout(replyTimeout);
      final bytes = await response.fold<List<int>>([], (all, chunk) => all..addAll(chunk)).timeout(replyTimeout);
      final Object? decoded;
      try {
        decoded = decodeBody(bytes);
      } on FormatException {
        throw const ApiError('The Phoebix PC sent a reply this device could not read.', 'unavailable');
      }
      if (decoded is! Map) throw const ApiError('The Phoebix PC sent a reply this device could not read.', 'unavailable');
      final reply = decoded.cast<String, Object?>();
      final error = reply.obj('error');
      if (error.isNotEmpty) throw ApiError(error.str('message', 'The request failed.'), error.str('kind', 'service'));
      return reply;
    } on HandshakeException {
      throw ApiError(wrongCertificate
          ? 'The PC at this address is not the Phoebix PC this device was paired with. Pair the device again.'
          : unreachable, wrongCertificate ? 'notPaired' : 'unavailable');
    } on SocketException {
      throw const ApiError(unreachable, 'unavailable');
    } on TimeoutException {
      throw const ApiError('The Phoebix PC did not answer in time. Try again.', 'unavailable');
    } on HttpException {
      throw const ApiError('The connection to the Phoebix PC was lost. Try again.', 'unavailable');
    } finally {
      client.close(force: true);
    }
  }
}
