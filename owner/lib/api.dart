/// The head-office server's owner routes ([ownerPath]), over HTTPS. Every answer is JSON; a refusal carries
/// {error} with a message for the person, which [ApiError] holds.
library;

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:phoebix_core/json.dart';
import 'package:phoebix_sync_protocol/sync_protocol.dart';

/// What went wrong, in words for the owner. [status] is the HTTP status, 0 when the server was not reached.
class ApiError implements Exception {
  const ApiError(this.message, {this.status = 0});

  final String message;
  final int status;

  /// The sign-in has ended (expired, signed out elsewhere, password changed): sign in again.
  bool get needsSignIn => status == 401;

  @override
  String toString() => message;
}

class OwnerApi {
  OwnerApi(this.client, {this.timeout = const Duration(seconds: 20)});

  final http.Client client;
  final Duration timeout;

  /// 'https://hq.example.com', checked with headOfficeAddress.
  String server = '';

  /// The session token, while signed in.
  String? token;

  Future<Json> _send(String method, String path, {Map<String, String>? query, Object? body}) async {
    final url = Uri.parse('$server$ownerPath/$path')
        .replace(queryParameters: query == null || query.isEmpty ? null : query);
    final request = http.Request(method, url)
      ..headers.addAll({
        protocolHeader: '$protocolVersion',
        'accept': 'application/json',
        if (token != null) 'authorization': 'Bearer $token',
        if (body != null) 'content-type': 'application/json; charset=utf-8',
      });
    if (body != null) request.body = jsonEncode(body);
    final http.Response response;
    try {
      response = await http.Response.fromStream(await client.send(request).timeout(timeout));
    } on TimeoutException {
      throw const ApiError('The head office took too long to answer. Try again.');
    } on http.ClientException {
      throw const ApiError('Cannot reach the head office. Check the address and the internet connection.');
    }
    Object? json;
    try {
      json = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      json = null;
    }
    if (json is! Map) {
      throw ApiError('The head office gave an answer Phoebix cannot read (${response.statusCode}). Check the address.',
          status: response.statusCode == 401 ? 0 : response.statusCode);
    }
    final reply = json.cast<String, Object?>();
    if (response.statusCode >= 400) {
      throw ApiError(reply['error'] is String ? reply['error']! as String : 'The head office refused (${response.statusCode}).',
          status: response.statusCode);
    }
    return reply;
  }

  /// Signs in; keeps the token. Gives {token, user}.
  Future<Json> login(String username, String password) async {
    final reply = await _send('POST', 'login', body: {'username': username, 'password': password});
    token = reply.str('token');
    return reply;
  }

  Future<void> logout() async {
    try {
      await _send('POST', 'logout');
    } finally {
      token = null;
    }
  }

  /// Gives {user}.
  Future<Json> changePassword(String current, String next) =>
      _send('POST', 'password', body: {'current': current, 'next': next});

  /// {user, branches}.
  Future<Json> me() => _send('GET', 'me');

  Future<Json> dashboard(String day) => _send('GET', 'dashboard', query: {'day': day});

  Future<Json> branch(String id, String day) => _send('GET', 'branches/${Uri.encodeComponent(id)}', query: {'day': day});

  /// [filter] is '', 'low' or 'expiring'.
  Future<Json> stock({String search = '', String filter = '', required String day}) => _send('GET', 'stock',
      query: {if (search.isNotEmpty) 'q': search, if (filter.isNotEmpty) 'filter': filter, 'day': day});

  Future<Json> sales(String start, String end) => _send('GET', 'sales', query: {'start': start, 'end': end});

  /// {transfers}, newest first; only [status] ones when given.
  Future<Json> transfers({String status = ''}) =>
      _send('GET', 'transfers', query: {if (status.isNotEmpty) 'status': status});

  Future<Json> transfer(String id) => _send('GET', 'transfers/${Uri.encodeComponent(id)}');

  /// [lines]: {productId, units} as the sending branch knows the product. Gives {transfer}.
  Future<Json> createTransfer({required String from, required String to, required List<Json> lines,
          String note = ''}) =>
      _send('POST', 'transfers', body: {'from': from, 'to': to, 'note': note, 'lines': lines});

  Future<Json> cancelTransfer(String id) => _send('POST', 'transfers/${Uri.encodeComponent(id)}/cancel');

  /// What [from] has in stock to send: {products: [{productId, name, barcode, unitsPerPack, stock, expiry}], more}.
  Future<Json> transferStock(String from, {String search = ''}) =>
      _send('GET', 'transfer-stock', query: {'from': from, if (search.isNotEmpty) 'q': search});

  /// The central product list: {products: [{id, details, linked, ownPrice, otherPrice}], more, total}.
  Future<Json> centralProducts({String search = ''}) =>
      _send('GET', 'products', query: {if (search.isNotEmpty) 'q': search});

  /// {product, branches: [{id, name, waiting, productId, price, mrp, localPrice}]}.
  Future<Json> centralProduct(String id) => _send('GET', 'products/${Uri.encodeComponent(id)}');

  /// A new central product ([id] null) or a change to one, from the product form (prices in rupees). Gives
  /// what [centralProduct] gives.
  Future<Json> saveCentralProduct(String? id, Json form) =>
      _send('POST', id == null ? 'products' : 'products/${Uri.encodeComponent(id)}', body: form);

  /// Adds [branch]'s products to the central list: {added, skipped}.
  Future<Json> importCentralProducts(String branch) => _send('POST', 'products/import', body: {'branch': branch});

  /// Each branch's staff: {branches: [{id, name, lastPushAt, users: [{username, name, role, active, mustChange}],
  /// waiting: [{action, username, ...}]}]}.
  Future<Json> staff() => _send('GET', 'users');

  /// A new account at [branch]; [role] is admin or staff. Gives {username, password}: the temporary password.
  Future<Json> addStaff({required String branch, required String username, required String name,
          required String role}) =>
      _send('POST', 'users', body: {'branch': branch, 'username': username, 'name': name, 'role': role});

  String _staffPath(String branch, String username) =>
      'users/${Uri.encodeComponent(branch)}/${Uri.encodeComponent(username)}';

  Future<Json> setStaffActive(String branch, String username, {required bool active}) =>
      _send('POST', '${_staffPath(branch, username)}/active', body: {'active': active});

  /// Gives {username, password}: the new temporary password.
  Future<Json> resetStaffPassword(String branch, String username) =>
      _send('POST', '${_staffPath(branch, username)}/password');

  /// {now, alerts: [{id, kind, branch: {id, name}, title, detail, createdAt, resolvedAt, open}], unread, seenThrough,
  /// pushKey}: newest first.
  Future<Json> alerts() => _send('GET', 'alerts');

  /// The alerts up to [through] (an alert id) have been seen.
  Future<void> markAlertsSeen(int through) => _send('POST', 'alerts/seen', body: {'through': through});

  /// {refundOver}: paise; 0 means refunds are not raised.
  Future<Json> alertSettings() => _send('GET', 'alerts/settings');

  /// [refundOver] in rupees, as typed; empty or 0: never. Gives what [alertSettings] gives.
  Future<Json> saveAlertSettings(String refundOver) =>
      _send('POST', 'alerts/settings', body: {'refundOver': refundOver});

  /// A browser's push subscription ({endpoint, keys}), to send it new alerts.
  Future<void> subscribePush(Json subscription) => _send('POST', 'alerts/subscribe', body: subscription);

  Future<void> unsubscribePush(String endpoint) => _send('POST', 'alerts/unsubscribe', body: {'endpoint': endpoint});
}
