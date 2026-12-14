// Shared set-up for service tests: an in-memory shop with the demo data, and a fake payment gateway.
import 'dart:convert';
import 'dart:io';

import 'package:phoebix/data/database.dart';
import 'package:phoebix_core/security.dart';
import 'package:phoebix/services/bootstrap.dart';
import 'package:phoebix/services/container.dart';
import 'package:phoebix/services/payments.dart';

/// Hashes with few rounds, so tests that sign in many times stay fast. Real installs use the full count.
Future<String> fastHash(String password) => hashPassword(password, rounds: 1000);

Map<String, Object?> sampleData() =>
    (jsonDecode(File('test/fixtures/sample_state.json').readAsStringSync()) as Map).cast<String, Object?>();

class FakeGateway implements PaymentGateway {
  String state = 'COMPLETED';
  int? amount;
  String mode = 'UPI_QR';
  final created = <(String, int)>[];

  @override
  bool get isConfigured => true;

  @override
  Future<(String, String?)> createOrder(String orderId, int amount, String reference) async {
    created.add((orderId, amount));
    return ('https://pay.example/checkout', 'OMO1');
  }

  @override
  Future<Map<String, Object?>> orderStatus(String orderId) async =>
      {'state': state, 'amount': amount ?? created.last.$2, 'transactionId': 'TX1', 'mode': mode};
}

/// SQL that takes away the columns version 6 added, for tests that make an older database from a new one.
const dropVersion6 = 'ALTER TABLE products DROP COLUMN schedule; ALTER TABLE doctors DROP COLUMN address; '
    'ALTER TABLE distributors DROP COLUMN drug_license_expiry; ALTER TABLE sales DROP COLUMN register_json; '
    '$dropVersion7';

/// SQL that takes away what version 7 added (refill reminders).
const dropVersion7 = 'ALTER TABLE products DROP COLUMN refill_days; ALTER TABLE customers DROP COLUMN whatsapp_opt_in; '
    'ALTER TABLE customers DROP COLUMN language; DROP TABLE refills;';

/// A shop with the demo products, customers and six sample bills.
Future<Services> demoShop({PaymentGateway? gateway}) async {
  final db = Database.memory();
  await bootstrap(db, sample: sampleData(), hasher: fastHash);
  return Services(db, gateway: gateway ?? FakeGateway(), hasher: fastHash);
}

/// A new shop: sign-in accounts and default settings only.
Future<Services> emptyShop() async {
  final db = Database.memory();
  await bootstrap(db, hasher: fastHash);
  return Services(db, hasher: fastHash);
}

extension SignIn on Services {
  Future<void> admin() => auth.login('admin', 'admin123').then((_) {});
  Future<void> staff() => auth.login('cashier', 'cashier123').then((_) {});

  Map<String, Map<String, Object?>> productsByName() => {for (final p in inventory.products()) p['name']! as String: p};
}

List<Map<String, Object?>> batchesOf(Map<String, Object?> product) =>
    [for (final b in product['batches']! as List) (b as Map).cast<String, Object?>()];

int stockOf(Map<String, Object?> product) => product['stock']! as int;
