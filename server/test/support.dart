/// A head-office server for tests, and what branches push to it.
library;

import 'dart:convert';

import 'package:phoebix_core/security.dart';
import 'package:phoebix_hq_server/handler.dart';
import 'package:phoebix_hq_server/store.dart';
import 'package:phoebix_sync_protocol/sync_protocol.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

/// A server over an in-memory store whose clock the test moves.
class Hq {
  Hq({Handler? web}) {
    store = HqStore.memory(clock: () => now, hasher: (password) => hashPassword(password, rounds: 1));
    handler = hqHandler(store, web: web);
  }

  var now = DateTime.utc(2026, 12, 8, 9);
  late final HqStore store;
  late final Handler handler;

  Future<(int, Map<String, Object?>)> call(String method, String path, {Object? body, String? token,
      int version = protocolVersion}) async {
    final response = await handler(Request(method, Uri.parse('http://hq.test$path'),
        body: body == null ? null : jsonEncode(body),
        headers: {protocolHeader: '$version', if (token != null) 'authorization': 'Bearer $token'}));
    return (response.statusCode, (jsonDecode(await response.readAsString()) as Map).cast<String, Object?>());
  }

  /// A branch enrolled for [org] (a new pharmacy when not given): its token.
  Future<String> enrolled({String branch = 'Main', String? org}) async {
    final code = store.issueEnrolCode(org ?? store.createOrg('Sri Sai Pharmacy'), branchName: branch);
    final (status, reply) = await call('POST', enrolPath,
        body: EnrolRequest(code: formatEnrolCode(code).toLowerCase(), branchName: branch, appVersion: '2.1.0').toJson());
    expect(status, 201, reason: '$reply');
    return EnrolReply.fromJson(reply).token;
  }
}

Change sale(int seq, String id, int total) =>
    Change(seq: seq, entity: Entity.sale, id: id, at: '2026-12-08T09:00:00Z', data: {'id': id, 'total': total});
