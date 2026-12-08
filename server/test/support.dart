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

const login = '$ownerPath/login';

Change row(int seq, String entity, String id, Map<String, Object?> data) =>
    Change(seq: seq, entity: entity, id: id, at: '2026-12-08T09:00:00Z', data: {'id': id, ...data});

/// A products row as the branch's database holds it.
Map<String, Object?> product(String name, {String barcode = '', int reorder = 1}) => {
      'name': name, 'brand': '', 'category': 'Tablets', 'hsn': '3004', 'reorder': reorder, 'price': 3000,
      'mrp': 3500, 'gst': 12, 'emoji': '', 'tone': '', 'units_per_pack': 10, 'allow_loose': 1, 'barcode': barcode,
      'manufacturer': '', 'composition': '', 'min_stock': 0, 'max_stock': 0, 'max_discount': 0,
    };

Map<String, Object?> batch(String productId, int stock, String expiry) => {
      'product_id': productId, 'batch': 'B$stock', 'expiry': expiry, 'stock': stock, 'purchase_rate': 2000,
      'distributor_id': null,
    };

Map<String, Object?> bill(int seq, String date, int total, {String payment = 'Cash', String status = 'Paid'}) => {
      'seq': seq, 'customer_id': null, 'customer_name': 'Walk-in', 'date': date, 'total': total, 'items': 2,
      'payment': payment, 'status': status, 'earned': 0, 'redeemed': 0, 'lines_json': '[]', 'totals_json': '{}',
      'created_at': '${date}T10:00:00Z',
    };

extension OwnerHq on Hq {
  /// Signs [username] in with [password]: the session token.
  Future<String> signIn(String username, String password) async {
    final (status, reply) = await call('POST', login, body: {'username': username, 'password': password});
    expect(status, 200, reason: '$reply');
    return reply['token']! as String;
  }

  /// An owner of [org] who has already changed the temporary password: their session token.
  Future<String> owner(String org, {String username = 'ravi', String role = 'owner', List<String> branches = const []})
      async {
    final temporary = await store.addOwner(org, username, 'Ravi Kumar', role: role, branchIds: branches);
    final token = await signIn(username, temporary);
    final (status, _) = await call('POST', '$ownerPath/password', token: token,
        body: {'current': temporary, 'next': 'new-secret-1'});
    expect(status, 200);
    return token;
  }

  Future<void> push(String token, List<Change> changes) async {
    final (status, reply) = await call('POST', pushPath, token: token, body: PushRequest(changes).toJson());
    expect(status, 200, reason: '$reply');
  }
}
