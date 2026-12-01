/// PhonePe Standard Checkout over HTTPS (ported from phx/services/phonepe.py). No persistence here: the
/// payment service keeps the orders.
///
/// The merchant keys are entered in Settings by an administrator and kept in the shop's database (the Python
/// app read them from a .env file). The secret is never sent back to the screens.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../data/database.dart';
import 'core.dart';
import 'payments.dart';

const phonePeReturnUrl = 'https://www.phonepe.com/';
const _timeout = Duration(seconds: 25);
const defaultPhonePeSettings = <String, Object?>{
  'environment': 'sandbox', 'clientId': '', 'clientSecret': '', 'clientVersion': '',
};

/// The stored PhonePe settings with their endpoints: {clientId, clientSecret, clientVersion, environment,
/// apiBase, tokenUrl, configured}.
Rec phonePeConfig(Rec stored) {
  final environment = '${stored['environment'] ?? 'sandbox'}' == 'production' ? 'production' : 'sandbox';
  final values = {for (final k in const ['clientId', 'clientSecret', 'clientVersion']) k: '${stored[k] ?? ''}'.trim()};
  final sandbox = environment == 'sandbox';
  final apiBase = sandbox ? 'https://api-preprod.phonepe.com/apis/pg-sandbox' : 'https://api.phonepe.com/apis/pg';
  return {
    ...values, 'environment': environment, 'apiBase': apiBase,
    'tokenUrl': sandbox ? '$apiBase/v1/oauth/token' : 'https://api.phonepe.com/apis/identity-manager/v1/oauth/token',
    'configured': values.values.every((v) => v.isNotEmpty),
  };
}

/// Sends one request: the decoded JSON object. Throws [PaymentGatewayError] with a message for the cashier.
typedef PhonePeTransport = Future<Rec> Function(String url, String method, Map<String, String> headers, List<int>? body);

Future<Rec> phonePeHttp(String url, String method, Map<String, String> headers, List<int>? body) async {
  final client = HttpClient()..connectionTimeout = _timeout;
  try {
    final request = await client.openUrl(method, Uri.parse(url)).timeout(_timeout);
    headers.forEach(request.headers.set);
    if (body != null) request.add(body);
    final response = await request.close().timeout(_timeout);
    final text = await response.transform(utf8.decoder).join().timeout(_timeout);
    Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException {
      decoded = null;
    }
    if (response.statusCode >= 400) {
      final details = decoded is Map ? decoded : const <String, Object?>{};
      throw PaymentGatewayError(
          'PhonePe request failed: ${details['message'] ?? details['code'] ?? 'HTTP ${response.statusCode}'}');
    }
    if (decoded is! Map) throw const PaymentGatewayError('PhonePe returned an invalid response.');
    return decoded.cast<String, Object?>();
  } on SocketException {
    throw const PaymentGatewayError('PhonePe could not be reached. Online payments need an internet connection.');
  } on TimeoutException {
    throw const PaymentGatewayError('PhonePe could not be reached. Online payments need an internet connection.');
  } on HandshakeException {
    throw const PaymentGatewayError('PhonePe could not be reached. Online payments need an internet connection.');
  } on HttpException {
    throw const PaymentGatewayError('PhonePe could not be reached. Online payments need an internet connection.');
  } finally {
    client.close(force: true);
  }
}

class PhonePeGateway implements PaymentGateway {
  PhonePeGateway(this.config, {PhonePeTransport? transport, DateTime Function()? clock})
      : transport = transport ?? phonePeHttp,
        clock = clock ?? DateTime.now;

  /// Over the shop's database: the keys saved in Settings, read on every call so a change applies at once.
  factory PhonePeGateway.forDatabase(Database db, {PhonePeTransport? transport}) =>
      PhonePeGateway(() => phonePeConfig(db.read((r) => r.settings.get('phonepe', defaultPhonePeSettings))),
          transport: transport);

  final Rec Function() config;
  final PhonePeTransport transport;
  final DateTime Function() clock;
  String? _token;
  DateTime _expires = DateTime.fromMillisecondsSinceEpoch(0);
  String _tokenFor = '';

  static const _notSetUp = 'PhonePe is not set up. An administrator can add the PhonePe keys in Settings.';

  @override
  bool get isConfigured => config()['configured'] == true;

  Future<String> _accessToken(Rec c) async {
    final owner = '${c['environment']}|${c['clientId']}|${c['clientVersion']}';
    final cached = _token;
    if (cached != null && owner == _tokenFor && clock().isBefore(_expires)) return cached;
    final body = Uri(queryParameters: {
      'client_id': c['clientId']! as String, 'client_secret': c['clientSecret']! as String,
      'client_version': c['clientVersion']! as String, 'grant_type': 'client_credentials',
    }).query;
    final response = await transport(c['tokenUrl']! as String, 'POST',
        {'Content-Type': 'application/x-www-form-urlencoded'}, ascii.encode(body));
    final token = response['access_token'];
    if (token is! String || token.isEmpty) throw const PaymentGatewayError('PhonePe did not return an authorization token.');
    final expiresAt = response['expires_at'];
    _expires = expiresAt is num
        ? DateTime.fromMillisecondsSinceEpoch(expiresAt.toInt() * 1000).subtract(const Duration(seconds: 60))
        : clock().add(const Duration(minutes: 5));
    _tokenFor = owner;
    return _token = token;
  }

  Future<Rec> _call(String path, {String method = 'GET', Rec? payload}) async {
    final c = config();
    if (c['configured'] != true) throw const PaymentGatewayError(_notSetUp);
    final headers = {'Authorization': 'O-Bearer ${await _accessToken(c)}', 'Content-Type': 'application/json'};
    return transport('${c['apiBase']}$path', method, headers, payload == null ? null : utf8.encode(jsonEncode(payload)));
  }

  @override
  Future<(String, String?)> createOrder(String orderId, int amount, String reference) async {
    final order = await _call('/checkout/v2/pay', method: 'POST', payload: {
      'merchantOrderId': orderId, 'amount': amount, 'expireAfter': 1200,
      'paymentFlow': {'type': 'PG_CHECKOUT', 'merchantUrls': {'redirectUrl': phonePeReturnUrl}},
      'metaInfo': {'udf1': reference.length > 256 ? reference.substring(0, 256) : reference},
    });
    final url = order['redirectUrl'];
    final providerId = order['orderId'];
    if (url is! String || !url.startsWith('https://') || providerId is! String) {
      throw const PaymentGatewayError('PhonePe did not return a valid checkout session.');
    }
    return (url, providerId);
  }

  @override
  Future<Rec> orderStatus(String orderId) async {
    final result = await _call('/checkout/v2/order/${Uri.encodeComponent(orderId)}/status?details=false');
    final details = result['paymentDetails'];
    final first = details is List && details.isNotEmpty && details.first is Map
        ? (details.first as Map).cast<String, Object?>()
        : const <String, Object?>{};
    return {'state': '${result['state'] ?? 'PENDING'}', 'amount': result['amount'],
        'transactionId': first['transactionId'], 'mode': first['paymentMode']};
  }
}
