// The head office for tests: the real server's handler over an in-memory store, reached without a network.
import 'dart:convert';

import 'package:phoebix/services/licensing.dart';
import 'package:phoebix_core/security.dart';
import 'package:phoebix_hq_server/handler.dart';
import 'package:phoebix_hq_server/store.dart';
import 'package:shelf/shelf.dart' show Request;

const server = 'http://localhost:8080';

/// The head office, reached through its real handler without a network.
class Hq {
  final store = HqStore.memory(hasher: (password) => hashPassword(password, rounds: 1));
  late final handler = hqHandler(store);
  var offline = false;
  late final String org = store.createOrg('Sri Sai Pharmacy');

  Future<(int, Map<String, Object?>)> transport(String method, String url, Map<String, String> headers,
      Map<String, Object?>? body) async {
    if (offline) throw const Offline('no network');
    final response = await handler(Request(method, Uri.parse(url), headers: headers,
        body: body == null ? null : jsonEncode(body)));
    final text = await response.readAsString();
    return (response.statusCode, text.isEmpty ? <String, Object?>{} : (jsonDecode(text) as Map).cast<String, Object?>());
  }

  String code({String branch = ''}) => store.issueEnrolCode(org, branchName: branch);

  /// What the head office holds for the one branch of [org].
  Map<String, Map<String, Map<String, Object?>>> records() =>
      store.records(store.branches(org).single['id']! as String);
}
