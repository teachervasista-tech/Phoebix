// The head office for the owner app's tests: the real server's handler over an in-memory store, reached through
// an http MockClient instead of a network, with two branches that have pushed a little data.
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:phoebix_core/security.dart';
import 'package:phoebix_core/text.dart';
import 'package:phoebix_hq_server/handler.dart';
import 'package:phoebix_hq_server/store.dart';
import 'package:phoebix_sync_protocol/sync_protocol.dart';
import 'package:phoebix_owner/api.dart';
import 'package:phoebix_owner/state.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shelf/shelf.dart' as shelf;

const server = 'http://localhost:8080';

Change row(int seq, String entity, String id, Map<String, Object?> data) =>
    Change(seq: seq, entity: entity, id: id, at: '2026-12-08T09:00:00Z', data: {'id': id, ...data});

Map<String, Object?> product(String name, {String barcode = '', int reorder = 1}) => {
      'name': name, 'brand': '', 'category': 'Tablets', 'hsn': '3004', 'reorder': reorder, 'price': 3000,
      'mrp': 3500, 'gst': 12, 'emoji': '', 'tone': '', 'units_per_pack': 10, 'allow_loose': 1, 'barcode': barcode,
      'manufacturer': '', 'composition': '', 'min_stock': 0, 'max_stock': 0, 'max_discount': 0,
    };

Map<String, Object?> batch(String productId, int stock) => {
      'product_id': productId, 'batch': 'B$stock', 'expiry': '2030-01-01', 'stock': stock, 'purchase_rate': 2000,
      'distributor_id': null,
    };

Map<String, Object?> bill(int seq, String date, int total, {String payment = 'Cash'}) => {
      'seq': seq, 'customer_id': null, 'customer_name': 'Walk-in', 'date': date, 'total': total, 'items': 2,
      'payment': payment, 'status': 'Paid', 'earned': 0, 'redeemed': 0, 'lines_json': '[]', 'totals_json': '{}',
      'created_at': '${date}T10:00:00Z',
    };

class Hq {
  Hq() {
    org = store.createOrg('Sri Sai Pharmacy');
    main = _enrol('Main');
    kphb = _enrol('KPHB');
    final day = today();
    store.store(main, PushRequest([
      row(1, Entity.product, 'P1', product('Dolo 650', barcode: '8901')),
      row(2, Entity.batch, 'B1', batch('P1', 5)),
      row(3, Entity.product, 'P2', product('Pan-D', reorder: 0)),
      row(4, Entity.batch, 'B2', batch('P2', 40)),
      row(5, Entity.sale, 'S1', bill(1, day, 125000)),
      row(6, Entity.sale, 'S2', bill(2, addDays(day, -1), 5000, payment: 'UPI')),
    ]));
    store.store(kphb, PushRequest([
      row(1, Entity.product, 'X9', product('Dolo 650', barcode: '8901')),
      row(2, Entity.batch, 'B9', batch('X9', 200)),
      row(3, Entity.sale, 'S1', bill(1, day, 20000)),
    ]));
  }

  final store = HqStore.memory(hasher: (password) => hashPassword(password, rounds: 1));
  late final handler = hqHandler(store);
  late final String org;
  late final Branch main;
  late final Branch kphb;

  Branch _enrol(String name) {
    final code = store.issueEnrolCode(org, branchName: name);
    return store.branchFor(store.enrol(EnrolRequest(code: code, branchName: name, appVersion: '2.1.0')).token);
  }

  /// Requests go to the server's handler, as they would over the network.
  late final client = MockClient((request) async {
    final response = await handler(shelf.Request(request.method, request.url, headers: request.headers,
        body: request.bodyBytes));
    final bytes = await response.read().expand((chunk) => chunk).toList();
    return http.Response.bytes(bytes, response.statusCode, headers: response.headers);
  });

  /// The app's state over this head office, with nothing saved yet unless [saved].
  Future<OwnerState> app({Map<String, Object> saved = const {}}) async {
    SharedPreferences.setMockInitialValues(saved);
    return OwnerState(OwnerApi(client), await SharedPreferences.getInstance(), defaultServer: () => '');
  }
}
