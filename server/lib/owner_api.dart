/// The owner app's routes under [ownerPath]: signing in, figures across the branches the person may see, stock
/// transfers, the central product list, branch staff accounts and alerts. Each answer is worked out from what the branches last pushed (books.dart), so it is as fresh as their
/// last push; 'now' and each branch's 'lastPushAt' let the app say how fresh.
library;

import 'package:phoebix_core/text.dart';
import 'package:phoebix_sync_protocol/sync_protocol.dart';
import 'package:shelf/shelf.dart';

import 'books.dart';
import 'store.dart';

/// The most products one stock answer lists; the app asks the owner to search for the rest.
const maxStockRows = 300;

/// The longest span one sales answer covers.
const maxSalesDays = 366;

/// Answers [request] for [path] (under [ownerPath]); [body] reads the JSON body, [bearer] the session token.
/// Throws [Refusal] for anything it turns down.
Future<(int, Map<String, Object?>)> ownerRoute(HqStore store, Request request, String path,
    {required Future<Object?> Function() body, required String Function() bearer}) async {
  final route = '${request.method} ${path.substring(ownerPath.length)}';
  if (route == 'POST /login') {
    final json = await body();
    final (token, owner) = await store.login(_text(json, 'username'), _text(json, 'password'));
    return (200, {'token': token, 'user': owner.toJson()});
  }
  final token = bearer();
  final owner = store.ownerFor(token);
  switch (route) {
    case 'POST /logout':
      store.logout(token);
      return (200, <String, Object?>{'ok': true});
    case 'POST /password':
      final json = await body();
      final changed = await store.changePassword(owner, token, _text(json, 'current'), _text(json, 'next'));
      return (200, {'user': changed.toJson()});
    case 'GET /me':
      return (200, {'user': owner.toJson(), 'branches': owner.mustChange ? const <Object?>[] : store.branchesFor(owner)});
  }
  if (owner.mustChange) throw const Refusal(403, 'Change your temporary password first.');
  final query = request.url.queryParameters;
  final branches = store.branchesFor(owner);
  final now = store.clock().toIso8601String();
  Book book(Map<String, Object?> branch) => Book(store.records(branch['id']! as String));

  if (route == 'GET /dashboard') {
    final day = _day(query['day']);
    final rows = <Map<String, Object?>>[];
    final alerts = <Map<String, Object?>>[];
    final week = <String, int>{};
    for (final branch in branches) {
      final figures = book(branch).dashboard(day);
      final branchAlerts = figures['alerts']! as List;
      final notes = figures['alertNotes']! as Map;
      for (final p in branchAlerts.cast<Row>()) {
        alerts.add({'branchId': branch['id'], 'branch': branch['name'], 'product': p['name'], 'note': notes[p['id']]});
      }
      for (final [d as String, total as int] in (figures['week']! as List).cast<List<Object?>>()) {
        week[d] = (week[d] ?? 0) + total;
      }
      rows.add({...branch, 'todayTotal': figures['todayTotal'], 'todayCount': figures['todayCount'],
          'todayItems': figures['todayItems'], 'creditDue': figures['creditDue'], 'payable': figures['payable'],
          'alertCount': branchAlerts.length, 'week': figures['week']});
    }
    int total(String key) => rows.fold(0, (sum, r) => sum + (r[key]! as int));
    return (200, {
      'now': now, 'day': day, 'branches': rows,
      'totals': {for (final k in ['todayTotal', 'todayCount', 'todayItems', 'creditDue', 'payable']) k: total(k)},
      'week': [for (final e in week.entries) [e.key, e.value]], 'alerts': alerts,
    });
  }
  if (route.startsWith('GET /branches/')) {
    final id = Uri.decodeComponent(route.substring('GET /branches/'.length));
    final branch = branches.where((b) => b['id'] == id).firstOrNull;
    if (branch == null) throw const Refusal(404, 'That branch is not one you can see.');
    final day = _day(query['day']);
    final b = book(branch);
    return (200, {'now': now, 'day': day, 'branch': branch, 'store': b.store, 'figures': b.dashboard(day)});
  }
  if (route == 'GET /stock') {
    final day = _day(query['day']);
    final search = (query['q'] ?? '').trim().toLowerCase();
    final filter = query['filter'] ?? '';
    if (!{'', 'low', 'expiring'}.contains(filter)) throw const Refusal(400, 'The filter is low or expiring.');
    final products = <String, Map<String, Object?>>{};
    for (final branch in branches) {
      for (final p in book(branch).products) {
        if (search.isNotEmpty &&
            !['name', 'brand', 'barcode', 'composition'].any((k) => '${p[k] ?? ''}'.toLowerCase().contains(search))) {
          continue;
        }
        final row = products.putIfAbsent(productKey(p), () => {'name': p['name'], 'barcode': p['barcode'],
            'unitsPerPack': p['unitsPerPack'], 'branches': <String, Object?>{}, 'total': 0});
        (row['branches']! as Map)[branch['id']] = stockAt(p, day: day);
        row['total'] = (row['total']! as int) + (p['stock']! as int);
      }
    }
    final listed = products.values.where((row) {
      final at = (row['branches']! as Map).values.cast<Map<String, Object?>>();
      return filter.isEmpty || at.any((s) => s[filter] == true);
    }).toList()
      ..sort((a, b) => '${a['name']}'.toLowerCase().compareTo('${b['name']}'.toLowerCase()));
    return (200, {
      'now': now, 'branches': [for (final b in branches) {'id': b['id'], 'name': b['name']}],
      'products': listed.take(maxStockRows).toList(), 'more': listed.length > maxStockRows,
    });
  }
  if (route == 'GET /sales') {
    final start = _day(query['start']);
    final end = _day(query['end']);
    if (end.compareTo(start) < 0) throw const Refusal(400, 'The end date is before the start date.');
    if (parseIsoDate(end)!.difference(parseIsoDate(start)!).inDays >= maxSalesDays) {
      throw const Refusal(400, 'Choose a year or less.');
    }
    return (200, {
      'now': now, 'start': start, 'end': end,
      'branches': [for (final b in branches) {'id': b['id'], 'name': b['name'], ...book(b).salesBetween(start, end)}],
    });
  }
  if (route == 'GET /transfers') {
    final status = query['status'] ?? '';
    if (status.isNotEmpty && !TransferStatus.all.contains(status)) throw const Refusal(400, 'Unknown status.');
    return (200, {'now': now, 'transfers': store.transfersFor(owner, status: status)});
  }
  if (route == 'POST /transfers') {
    final json = await body();
    if (json is! Map) throw const Refusal(400, 'The request is not a transfer.');
    final transfer = store.createTransfer(owner, from: json['from'], to: json['to'], lines: json['lines'],
        note: json['note']);
    return (201, {'transfer': transfer});
  }
  if (route == 'GET /transfer-stock') {
    final from = branches.where((b) => b['id'] == query['from']).firstOrNull;
    if (from == null) throw const Refusal(400, 'Choose the branch to send from.');
    final search = (query['q'] ?? '').trim().toLowerCase();
    final products = [
      for (final p in book(from).products)
        if ((p['stock']! as int) > 0 &&
            (search.isEmpty ||
                ['name', 'brand', 'barcode', 'composition'].any((k) => '${p[k] ?? ''}'.toLowerCase().contains(search))))
          {'productId': p['id'], 'name': p['name'], 'barcode': p['barcode'], 'unitsPerPack': p['unitsPerPack'],
              'stock': p['stock'], 'expiry': p['expiry']},
    ];
    return (200, {'products': products.take(50).toList(), 'more': products.length > 50});
  }
  if (route == 'GET /products') return (200, {'now': now, ...store.centralProducts(owner, search: query['q'] ?? '')});
  if (route == 'POST /products') return (201, store.saveCentralProduct(owner, null, await body()));
  if (route == 'POST /products/import') {
    final json = await body();
    return (200, store.importCentralProducts(owner, json is Map ? json['branch'] : null));
  }
  final productRoute = RegExp(r'^(GET|POST) /products/([^/]+)$').firstMatch(route);
  if (productRoute != null) {
    final id = Uri.decodeComponent(productRoute.group(2)!);
    if (productRoute.group(1) == 'GET') return (200, {'now': now, ...store.centralProduct(owner, id)});
    return (200, store.saveCentralProduct(owner, id, await body()));
  }
  if (route == 'GET /users') return (200, {'now': now, ...store.staffFor(owner)});
  if (route == 'POST /users') {
    final json = await body();
    if (json is! Map) throw const Refusal(400, 'The request is not an account.');
    return (201, await store.addBranchUser(owner, branch: json['branch'], username: json['username'],
        name: json['name'], role: json['role']));
  }
  final userRoute = RegExp(r'^POST /users/([^/]+)/([^/]+)/(active|password)$').firstMatch(route);
  if (userRoute != null) {
    final branch = Uri.decodeComponent(userRoute.group(1)!);
    final username = Uri.decodeComponent(userRoute.group(2)!);
    if (userRoute.group(3) == 'password') return (200, await store.resetBranchUserPassword(owner, branch, username));
    final json = await body();
    store.setBranchUserActive(owner, branch, username, active: json is Map ? json['active'] : null);
    return (200, <String, Object?>{'ok': true});
  }
  switch (route) {
    case 'GET /alerts':
      return (200, {'now': now, ...store.alertsFor(owner), 'pushKey': store.vapidKeys.publicKeyText});
    case 'POST /alerts/seen':
      final json = await body();
      store.markAlertsSeen(owner, json is Map ? json['through'] : null);
      return (200, {'unread': store.unreadAlerts(owner)});
    case 'GET /alerts/settings':
      return (200, store.alertSettings(owner));
    case 'POST /alerts/settings':
      final json = await body();
      return (200, store.saveAlertSettings(owner, json is Map ? json['refundOver'] : null));
    case 'POST /alerts/subscribe':
      store.subscribePush(owner, await body());
      return (200, <String, Object?>{'ok': true});
    case 'POST /alerts/unsubscribe':
      final json = await body();
      store.unsubscribePush(owner, json is Map ? json['endpoint'] : null);
      return (200, <String, Object?>{'ok': true});
  }
  final transferRoute = RegExp(r'^(GET|POST) /transfers/([^/]+)(/cancel)?$').firstMatch(route);
  if (transferRoute != null) {
    final id = Uri.decodeComponent(transferRoute.group(2)!);
    if (transferRoute.group(1) == 'GET' && transferRoute.group(3) == null) {
      return (200, {'now': now, 'transfer': store.transferFor(owner, id)});
    }
    if (transferRoute.group(1) == 'POST' && transferRoute.group(3) != null) {
      return (200, {'transfer': store.cancelTransfer(owner, id)});
    }
  }
  throw const Refusal(404, 'Not found.');
}

String _text(Object? json, String key) {
  final value = json is Map ? json[key] : null;
  if (value is! String) throw Refusal(400, 'The request has no $key.');
  return value;
}

/// A YYYY-MM-DD day from the query, or the server's today when none is given.
String _day(String? value) {
  if (value == null || value.isEmpty) return today();
  final day = parseIsoDate(value);
  if (day == null || value.length != 10) throw const Refusal(400, 'Dates are YYYY-MM-DD.');
  return isoDate(day);
}
