import 'dart:convert';
import 'dart:io';

import 'package:phoebix_hq_server/handler.dart';
import 'package:phoebix_hq_server/store.dart';
import 'package:phoebix_sync_protocol/sync_protocol.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

/// A server over an in-memory store whose clock the test moves.
class Hq {
  Hq() {
    store = HqStore.memory(clock: () => now);
    handler = hqHandler(store);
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

  /// A new pharmacy with one enrolled branch: its token.
  Future<String> enrolled({String branch = 'Main'}) async {
    final code = store.issueEnrolCode(store.createOrg('Sri Sai Pharmacy'));
    final (status, reply) = await call('POST', enrolPath,
        body: EnrolRequest(code: formatEnrolCode(code).toLowerCase(), branchName: branch, appVersion: '2.1.0').toJson());
    expect(status, 201, reason: '$reply');
    return EnrolReply.fromJson(reply).token;
  }
}

Change sale(int seq, String id, int total) =>
    Change(seq: seq, entity: Entity.sale, id: id, at: '2026-12-08T09:00:00Z', data: {'id': id, 'total': total});

void main() {
  test('a code enrols one branch, once, and only while it is valid', () async {
    final hq = Hq();
    final org = hq.store.createOrg('Sri Sai Pharmacy');
    final code = hq.store.issueEnrolCode(org, branchName: 'KPHB');
    Map<String, Object?> request(String c) => EnrolRequest(code: c, branchName: 'Store 01', appVersion: '2.1.0').toJson();

    final (status, reply) = await hq.call('POST', enrolPath, body: request(code));
    expect(status, 201);
    expect(reply['orgName'], 'Sri Sai Pharmacy');
    expect(reply['branchName'], 'KPHB', reason: 'the name on the code wins over the store name');

    final (again, againReply) = await hq.call('POST', enrolPath, body: request(code));
    expect(again, 403);
    expect(againReply['error'], contains('already been used'));

    final late = hq.store.issueEnrolCode(org);
    hq.now = hq.now.add(const Duration(hours: 25));
    final (expired, expiredReply) = await hq.call('POST', enrolPath, body: request(late));
    expect(expired, 403);
    expect(expiredReply['error'], contains('expired'));

    final (unknown, _) = await hq.call('POST', enrolPath, body: request('222-222-222'));
    expect(unknown, 403);
    final (garbled, _) = await hq.call('POST', enrolPath, body: request('hello'));
    expect(garbled, 400);
  });

  test('pushes keep the latest state of each record, and repeating one changes nothing', () async {
    final hq = Hq();
    final token = await hq.enrolled();
    final branchId = (hq.store.branches(hq.store.orgs().single['id']! as String).single['id'])! as String;

    final first = PushRequest([sale(1, 'B-1', 100), sale(2, 'B-2', 200)]);
    for (var i = 0; i < 2; i++) {
      final (status, reply) = await hq.call('POST', pushPath, body: first.toJson(), token: token);
      expect((status, reply['ackedThrough']), (200, 2));
    }
    await hq.call('POST', pushPath, token: token, body: PushRequest([
      sale(3, 'B-1', 150),
      const Change.deleted(seq: 4, entity: Entity.sale, id: 'B-2', at: '2026-12-08T09:05:00Z'),
    ]).toJson());
    expect(hq.store.records(branchId), {'sale': {'B-1': {'id': 'B-1', 'total': 150}}});
    expect(hq.store.branches(hq.store.orgs().single['id']! as String).single['last_seq'], 4);
  });

  test('a reset push replaces what the server held for the branch', () async {
    final hq = Hq();
    final token = await hq.enrolled();
    final branchId = (hq.store.branches(hq.store.orgs().single['id']! as String).single['id'])! as String;
    await hq.call('POST', pushPath, token: token, body: PushRequest([sale(1, 'B-1', 100), sale(2, 'B-2', 200)]).toJson());
    await hq.call('POST', pushPath, token: token, body: PushRequest([sale(9, 'B-1', 100)], reset: true).toJson());
    expect(hq.store.records(branchId)['sale']!.keys, ['B-1']);
  });

  test('branches only reach their own records, with a token that still works', () async {
    final hq = Hq();
    final main = await hq.enrolled();
    final other = await hq.enrolled(branch: 'KPHB');
    await hq.call('POST', pushPath, token: main, body: PushRequest([sale(1, 'B-1', 100)]).toJson());
    await hq.call('POST', pushPath, token: other, body: PushRequest([sale(1, 'B-1', 999)]).toJson());
    final ids = [for (final org in hq.store.orgs()) for (final b in hq.store.branches(org['id']! as String)) b['id']! as String];
    expect([for (final id in ids) hq.store.records(id)['sale']!['B-1']!['total']]..sort(), [100, 999]);

    final (none, _) = await hq.call('POST', pushPath, body: PushRequest([sale(2, 'B-2', 1)]).toJson());
    expect(none, 401);
    final (wrong, _) = await hq.call('POST', pushPath, token: 'not-a-token', body: PushRequest([]).toJson());
    expect(wrong, 401);

    final (left, _) = await hq.call('DELETE', branchPath, token: main);
    expect(left, 200);
    final (after, afterReply) = await hq.call('POST', pushPath, token: main, body: PushRequest([sale(2, 'B-2', 1)]).toJson());
    expect(after, 401);
    expect(afterReply['error'], contains('disconnected'));
  });

  test('old and future protocol versions are told what to do; malformed pushes are refused', () async {
    final hq = Hq();
    final token = await hq.enrolled();
    final (old, oldReply) = await hq.call('POST', pushPath, token: token, body: PushRequest([]).toJson(),
        version: protocolVersion - 2);
    expect(old, 426);
    expect(oldReply['error'], contains('Update Phoebix'));
    final (previous, _) = await hq.call('POST', pushPath, token: token, body: PushRequest([]).toJson(),
        version: protocolVersion - 1);
    expect(previous, 200, reason: 'the version before this one is still accepted');
    final (future, _) = await hq.call('POST', pushPath, token: token, body: PushRequest([]).toJson(),
        version: protocolVersion + 1);
    expect(future, 400);
    final (bad, badReply) = await hq.call('POST', pushPath, token: token, body: {'changes': [{'entity': 'sale'}]});
    expect(bad, 400);
    expect(badReply['error'], contains("op must be 'upsert' or 'delete'"));
    final (missing, _) = await hq.call('GET', '/v1/nothing');
    expect(missing, 404);
  });

  test('only hashes of codes and tokens are stored', () async {
    final dir = Directory.systemTemp.createTempSync('phoebix-hq-');
    try {
      final file = '${dir.path}${Platform.pathSeparator}hq.sqlite3';
      final store = HqStore.open(file);
      final org = store.createOrg('Sri Sai Pharmacy');
      final used = store.issueEnrolCode(org);
      final unused = store.issueEnrolCode(org);
      final token = store.enrol(EnrolRequest(code: used, branchName: 'Main', appVersion: '2.1.0')).token;
      store.close();
      final raw = latin1.decode(File(file).readAsBytesSync());
      for (final secret in [used, unused, token]) {
        expect(raw.contains(secret), isFalse, reason: '$secret is in the file');
      }
    } finally {
      dir.deleteSync(recursive: true);
    }
  });
}
