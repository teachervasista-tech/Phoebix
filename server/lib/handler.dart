/// The head-office server's HTTP interface, as a shelf handler over an [HqStore]. TLS is left to the reverse
/// proxy in front of it (Caddy, nginx); bin/server.dart serves plain HTTP on localhost.
library;

import 'dart:async';
import 'dart:convert';

import 'package:phoebix_sync_protocol/sync_protocol.dart';
import 'package:shelf/shelf.dart';

import 'store.dart';

/// The largest request body accepted: a push of [maxChangesPerPush] bills with many lines fits easily.
const maxBodyBytes = 16 * 1024 * 1024;

Response _json(int status, Map<String, Object?> body) =>
    Response(status, body: jsonEncode(body), headers: {'content-type': 'application/json; charset=utf-8'});

Response _refused(int status, String message) => _json(status, {'error': message});

Future<Object?> _body(Request request) async {
  final bytes = <int>[];
  await for (final chunk in request.read()) {
    bytes.addAll(chunk);
    if (bytes.length > maxBodyBytes) throw const Refusal(413, 'The request is too large.');
  }
  try {
    return jsonDecode(utf8.decode(bytes));
  } on FormatException {
    throw const Refusal(400, 'The request is not JSON.');
  }
}

/// The version of the protocol the caller speaks, or throws [Refusal] when it is too old or too new.
void _checkVersion(Request request) {
  final version = int.tryParse(request.headers[protocolHeader] ?? '');
  if (version == null) throw const Refusal(400, 'The request does not say which protocol it uses.');
  if (version < protocolVersion - 1) {
    throw const Refusal(426, 'Update Phoebix on this computer to keep sending to the head office.');
  }
  if (version > protocolVersion) {
    throw const Refusal(400, 'This branch is newer than the head-office server. Ask Vasista Tech to update it.');
  }
}

String _bearer(Request request) {
  final header = request.headers['authorization'] ?? '';
  if (!header.startsWith('Bearer ') || header.length < 12) {
    throw const Refusal(401, 'This branch is not enrolled with the head office. Connect it again.');
  }
  return header.substring(7).trim();
}

/// Every route of the server. [log] hears about refusals other than bad codes and tokens (for the console).
Handler hqHandler(HqStore store, {void Function(String message)? log}) => (request) async {
      final path = '/${request.url.path}';
      final route = '${request.method} $path';
      try {
        switch (route) {
          case 'GET $healthPath':
            return _json(200, {'ok': true, 'protocol': protocolVersion});
          case 'POST $enrolPath':
            _checkVersion(request);
            final reply = store.enrol(EnrolRequest.fromJson(await _body(request)));
            log?.call('enrolled branch ${reply.branchId} (${reply.branchName}) for ${reply.orgName}');
            return _json(201, reply.toJson());
          case 'POST $pushPath':
            _checkVersion(request);
            final branch = store.branchFor(_bearer(request));
            final push = PushRequest.fromJson(await _body(request));
            final acked = store.store(branch, push, appVersion: request.headers['x-phoebix-app'] ?? '');
            return _json(200, PushReply(acked).toJson());
          case 'DELETE $branchPath':
            final branch = store.branchFor(_bearer(request));
            store.revoke(branch.id);
            log?.call('branch ${branch.id} (${branch.name}) disconnected itself');
            return _json(200, {'ok': true});
        }
        return _refused(404, 'Not found.');
      } on Refusal catch (refusal) {
        if (refusal.status >= 500 || refusal.status == 413) log?.call('$route: ${refusal.message}');
        return _refused(refusal.status, refusal.message);
      } on ProtocolError catch (error) {
        log?.call('$route: ${error.message}');
        return _refused(400, error.message);
      }
    };
