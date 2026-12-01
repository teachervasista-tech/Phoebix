// The PhonePe gateway against a fake PhonePe: keys from Settings, the OAuth token, creating and checking an
// order, and the payment service recording the sale once PhonePe says it is paid.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/services/container.dart';
import 'package:phoebix/services/core.dart';
import 'package:phoebix/services/phonepe.dart';

import 'support.dart';

typedef J = Map<String, Object?>;

class FakePhonePe {
  final calls = <(String, String, Map<String, String>, String)>[];
  var state = 'PENDING';
  var amount = 0;
  var tokens = 0;

  Future<J> transport(String url, String method, Map<String, String> headers, List<int>? body) async {
    final text = body == null ? '' : utf8.decode(body);
    calls.add((url, method, headers, text));
    if (url.endsWith('/v1/oauth/token')) {
      tokens++;
      expect(Uri.splitQueryString(text)['client_secret'], 'S3CRET');
      return {'access_token': 'tok-$tokens', 'expires_at': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600};
    }
    expect(headers['Authorization'], startsWith('O-Bearer tok-'));
    if (url.endsWith('/checkout/v2/pay')) {
      amount = (jsonDecode(text) as Map)['amount'] as int;
      return {'orderId': 'OMO123', 'redirectUrl': 'https://mercury-uat.phonepe.com/transact/abc'};
    }
    if (url.contains('/checkout/v2/order/')) {
      return {'state': state, 'amount': amount,
          'paymentDetails': [{'transactionId': 'T1', 'paymentMode': 'UPI_QR'}]};
    }
    throw const PaymentGatewayError('PhonePe request failed: not found');
  }
}

void main() {
  late Services svc;
  late FakePhonePe phonepe;

  setUp(() async {
    phonepe = FakePhonePe();
    final shop = await demoShop();
    svc = Services(shop.db, gateway: PhonePeGateway.forDatabase(shop.db, transport: phonepe.transport), hasher: fastHash);
    await svc.admin();
  });

  test('keys are saved by an administrator and the secret is never shown again', () async {
    expect(svc.payments.isConfigured(), isFalse);
    await expectLater(svc.payments.start({'lines': []}, 'UPI'), throwsA(isA<PaymentGatewayError>()));
    final saved = svc.payments.saveSettings(
        {'environment': 'sandbox', 'clientId': 'CID', 'clientVersion': '1', 'clientSecret': 'S3CRET'});
    expect(saved, {'environment': 'sandbox', 'clientId': 'CID', 'clientVersion': '1', 'hasSecret': true, 'configured': true});
    expect(jsonEncode(svc.payments.settings()), isNot(contains('S3CRET')));
    // Saving again without typing the secret keeps it.
    expect(svc.payments.saveSettings({'environment': 'production', 'clientId': 'CID', 'clientVersion': '1'})['hasSecret'],
        isTrue);
    expect(() => svc.payments.saveSettings({'environment': 'live'}), throwsA(isA<ServiceError>()));
    expect(() => svc.payments.saveSettings({'clientId': 'has space'}), throwsA(isA<ServiceError>()));
    svc.auth.logout();
    await svc.staff();
    expect(() => svc.payments.settings(), throwsA(isA<AuthError>()));
  });

  test('an online payment: order, pending, then paid and recorded once', () async {
    svc.payments.saveSettings({'environment': 'sandbox', 'clientId': 'CID', 'clientVersion': '1', 'clientSecret': 'S3CRET'});
    final product = svc.inventory.products().first;
    final batch = batchesOf(product).firstWhere((b) => (b['stock']! as int) > 5);
    final started = await svc.payments.start(
        {'lines': [{'productId': product['id'], 'batchId': batch['id'], 'qty': 2}]}, 'UPI');
    expect(started['redirectUrl'], startsWith('https://'));
    expect(phonepe.calls.first.$1, 'https://api-preprod.phonepe.com/apis/pg-sandbox/v1/oauth/token');
    final orderId = started['merchantOrderId']! as String;

    expect((await svc.payments.check(orderId))['status'], 'PENDING');
    phonepe.state = 'COMPLETED';
    final done = await svc.payments.check(orderId);
    expect(done['status'], 'COMPLETED');
    final sale = recordOf(done['sale']);
    expect(sale['payment'], 'UPI');
    expect(sale['total'], phonepe.amount);
    expect(phonepe.tokens, 1, reason: 'the token is reused until it expires');
    final again = await svc.payments.check(orderId);
    expect(recordOf(again['sale'])['id'], sale['id']);
  });

  test('production uses the live endpoints', () {
    final c = phonePeConfig({'environment': 'production', 'clientId': 'a', 'clientSecret': 'b', 'clientVersion': '1'});
    expect(c['apiBase'], 'https://api.phonepe.com/apis/pg');
    expect(c['tokenUrl'], 'https://api.phonepe.com/apis/identity-manager/v1/oauth/token');
    expect(phonePeConfig({})['configured'], isFalse);
  });
}
