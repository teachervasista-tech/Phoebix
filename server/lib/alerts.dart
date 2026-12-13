part of 'store.dart';

/// A branch that sends nothing for this long, between [_dayStarts] and [_dayEnds] India time, is raised.
const silentAfter = Duration(hours: 3);
const _dayStarts = 8;
const _dayEnds = 22;
const _india = Duration(hours: 5, minutes: 30);

/// A refund this big or bigger is raised unless the owner sets another amount (paise; 0: never).
const defaultRefundOver = 100000;

/// How long alerts that are over (and one-off ones) stay listed.
const alertDays = 30;

/// The most push subscriptions one person keeps (browsers, phones); the oldest go first.
const maxSubscriptions = 10;

/// What an alert is about. Silent, expiring, low and licence are conditions, open until they clear; cancelled and
/// refund are one-off events.
abstract final class AlertKind {
  static const silent = 'silent';
  static const expiring = 'expiring';
  static const low = 'low';
  static const licence = 'licence';
  static const cancelled = 'cancelled';
  static const refund = 'refund';

  static const conditions = {silent, expiring, low, licence};
}

/// Alerts for the owners: a branch that stopped sending, stock expiring (or expired) and low stock at a branch,
/// a bill cancelled or a large refund. Worked out from what the branches push, as they push it, and once a minute
/// for silence (AlertNotifier). A condition is raised once while it lasts and closes when it clears; an event is
/// raised once. Each person sees the alerts of the branches they see, and which ones they have not seen yet; new
/// alerts go to their browsers as Web Push notifications (webpush.dart).
extension Alerts on HqStore {
  /// The date in India now: the branches' day.
  String get _indiaDay => isoDate(clock().add(_india));

  /// After [branch]'s push, inside its transaction: it is sending again, and its stock, bills and refunds are
  /// looked at.
  void _alertsAfterPush(Branch branch, PushRequest push) {
    _db.execute('UPDATE alerts SET resolved_at = ? WHERE branch_id = ? AND kind = ? AND resolved_at IS NULL',
        [_now, branch.id, AlertKind.silent]);
    if (push.reset || push.changes.any((c) => c.entity == Entity.product || c.entity == Entity.batch)) {
      _stockAlerts(branch);
    }
    if (push.reset || push.changes.any((c) => c.entity == Entity.store)) _licenceAlerts(branch);
    // Only recent ones: the first push after enrolling sends every bill there ever was.
    final since = addDays(_indiaDay, -2);
    final refundOver = _refundOver(branch.orgId);
    for (final c in push.changes) {
      final d = c.data;
      if (d == null || '${d['date'] ?? ''}'.compareTo(since) < 0) continue;
      final total = d['total'] is int ? d['total']! as int : 0;
      if (c.entity == Entity.sale && d['status'] == 'Cancelled') {
        _event(branch, AlertKind.cancelled, c.id, 'Bill ${c.id} cancelled at ${branch.name}',
            '${inr(total)} · ${d['customer_name'] ?? ''}'
            '${'${d['cancelled_by'] ?? ''}'.isEmpty ? '' : ' · cancelled by ${d['cancelled_by']}'}');
      } else if (c.entity == Entity.saleReturn && refundOver > 0 && total >= refundOver) {
        _event(branch, AlertKind.refund, c.id, 'Refund of ${inr(total)} at ${branch.name}',
            '${d['customer_name'] ?? ''} · ${d['refund_mode'] ?? ''} · bill ${d['sale_id'] ?? ''}'
            '${'${d['created_by'] ?? ''}'.isEmpty ? '' : ' · by ${d['created_by']}'}');
      }
    }
  }

  /// Raises the low and expiring stock at [branch] as it last sent it, and closes what has cleared. Low stock is
  /// raised only for products with a reorder level, so a product a branch does not keep is not raised.
  void _stockAlerts(Branch branch) {
    final rows = <String, Map<String, Map<String, Object?>>>{Entity.product: {}, Entity.batch: {}};
    for (final r in _db.select('SELECT entity, entity_id, data FROM branch_rows WHERE branch_id = ? AND deleted = 0 '
        'AND entity IN (?, ?)', [branch.id, Entity.product, Entity.batch])) {
      rows[r['entity'] as String]![r['entity_id'] as String] =
          (jsonDecode(r['data'] as String) as Map).cast<String, Object?>();
    }
    final day = _indiaDay;
    final wanted = <(String, String), (String, String)>{};
    for (final p in Book(rows).products) {
      final product = Product.fromJson(p);
      final pack = product.packSize;
      if (product.reorder > 0 && rules.isLowStock(product)) {
        wanted[(AlertKind.low, product.id)] = ('${product.name} is low at ${branch.name}',
            '${rules.formatStock(product.stock, pack)} left; reorder level ${product.reorder} packs');
      }
      for (final b in product.batches.where((b) => b.stock > 0 && rules.isNearExpiry(b.expiry, on: day))) {
        wanted[(AlertKind.expiring, b.id)] = (
          rules.isExpired(b.expiry, on: day)
              ? '${product.name} has expired at ${branch.name}'
              : '${product.name} expires soon at ${branch.name}',
          'Batch ${b.batch}, expiry ${b.expiry}: ${rules.formatStock(b.stock, pack)}',
        );
      }
    }
    for (final r in _db.select('SELECT id, kind, key FROM alerts WHERE branch_id = ? AND kind IN (?, ?) '
        'AND resolved_at IS NULL', [branch.id, AlertKind.low, AlertKind.expiring])) {
      if (!wanted.containsKey((r['kind'] as String, r['key'] as String))) {
        _db.execute('UPDATE alerts SET resolved_at = ? WHERE id = ?', [_now, r['id']]);
      }
    }
    for (final MapEntry(key: (kind, key), value: (title, detail)) in wanted.entries) {
      _raise(branch, kind, key, title, detail);
    }
  }

  /// Raises each drug licence of [branch] that has lapsed or lapses within [licenceWarningDays], from the store
  /// profile it last sent, and closes what has been renewed. A licence with no date entered is not raised.
  void _licenceAlerts(Branch branch) {
    final row = _db.select('SELECT data FROM branch_rows WHERE branch_id = ? AND entity = ? AND deleted = 0',
        [branch.id, Entity.store]);
    final store = row.isEmpty
        ? const StoreProfile()
        : StoreProfile.fromJson((jsonDecode(row.first['data'] as String) as Map).cast<String, Object?>());
    final wanted = <String, (String, String)>{
      for (final s in licenceStatus(store, on: _indiaDay))
        if (s.state == LicenceState.expired || s.state == LicenceState.soon)
          s.licence.form: (
            s.state == LicenceState.expired
                ? 'Form ${s.licence.form} drug licence has lapsed at ${branch.name}'
                : 'Form ${s.licence.form} drug licence lapses soon at ${branch.name}',
            licenceNotice(s)!,
          ),
    };
    for (final r in _db.select('SELECT id, key FROM alerts WHERE branch_id = ? AND kind = ? AND resolved_at IS NULL',
        [branch.id, AlertKind.licence])) {
      if (!wanted.containsKey(r['key'])) _db.execute('UPDATE alerts SET resolved_at = ? WHERE id = ?', [_now, r['id']]);
    }
    for (final MapEntry(key: form, value: (title, detail)) in wanted.entries) {
      _raise(branch, AlertKind.licence, form, title, detail);
    }
  }

  /// Looks at every branch's stock and licences again: a batch or a licence comes near its date as days pass, with
  /// no push to say so.
  void refreshStockAlerts() => _transaction(() {
        for (final r in _db.select('SELECT id, org_id, name FROM branches WHERE revoked_at IS NULL')) {
          final branch = Branch(r['id'] as String, r['org_id'] as String, r['name'] as String);
          _stockAlerts(branch);
          _licenceAlerts(branch);
        }
      });

  /// Raises each branch that has sent nothing for [silentAfter], during the day in India.
  void checkSilentBranches() {
    final now = clock();
    final hour = now.add(_india).hour;
    if (hour < _dayStarts || hour >= _dayEnds) return;
    _transaction(() {
      for (final r in _db.select('SELECT id, org_id, name, last_push_at FROM branches WHERE revoked_at IS NULL '
          'AND last_push_at IS NOT NULL')) {
        final last = DateTime.parse(r['last_push_at'] as String);
        final silence = now.difference(last);
        if (silence < silentAfter) continue;
        final branch = Branch(r['id'] as String, r['org_id'] as String, r['name'] as String);
        final hours = silence.inHours;
        final at = last.add(_india);
        _raise(branch, AlertKind.silent, branch.id, '${branch.name} has not synced for $hours hours',
            'Last sync ${isoDate(at)} at ${'${at.hour}'.padLeft(2, '0')}:${'${at.minute}'.padLeft(2, '0')}. Its PC may '
            'be off or offline.');
      }
    });
  }

  /// A condition, unless it is already open: then only its words are brought up to date (stock left, expired),
  /// and it is not sent again.
  void _raise(Branch branch, String kind, String key, String title, String detail) {
    final open = _db.select('SELECT id FROM alerts WHERE branch_id = ? AND kind = ? AND key = ? AND resolved_at IS NULL',
        [branch.id, kind, key]);
    if (open.isEmpty) return _insertAlert(branch, kind, key, title, detail);
    _db.execute('UPDATE alerts SET title = ?, detail = ? WHERE id = ?', [title, detail, open.first['id']]);
  }

  /// An event, unless it was raised before.
  void _event(Branch branch, String kind, String key, String title, String detail) {
    if (_db.select('SELECT 1 FROM alerts WHERE branch_id = ? AND kind = ? AND key = ?', [branch.id, kind, key])
        .isNotEmpty) {
      return;
    }
    _insertAlert(branch, kind, key, title, detail);
  }

  void _insertAlert(Branch branch, String kind, String key, String title, String detail) => _db.execute(
      'INSERT INTO alerts (org_id, branch_id, kind, key, title, detail, created_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
      [branch.orgId, branch.id, kind, key, title, detail, _now]);

  /// The alerts of the branches [owner] sees, newest first: every open condition, and the rest of the last
  /// [alertDays] days; with how many they have not seen.
  Map<String, Object?> alertsFor(Owner owner) {
    final names = {for (final b in branchesFor(owner)) b['id']: b['name']};
    final since = clock().subtract(const Duration(days: alertDays)).toIso8601String();
    final seen = _seenThrough(owner);
    final alerts = [
      for (final r in _db.select('SELECT * FROM alerts WHERE org_id = ? AND ((resolved_at IS NULL AND kind IN '
          '(${List.filled(AlertKind.conditions.length, '?').join(', ')})) OR created_at >= ?) ORDER BY id DESC LIMIT 500',
          [owner.orgId, ...AlertKind.conditions, since]))
        if (names.containsKey(r['branch_id']))
          {
            'id': r['id'], 'kind': r['kind'], 'branch': {'id': r['branch_id'], 'name': names[r['branch_id']]},
            'title': r['title'], 'detail': r['detail'], 'createdAt': r['created_at'], 'resolvedAt': r['resolved_at'],
            'open': AlertKind.conditions.contains(r['kind']) && r['resolved_at'] == null,
          },
    ];
    return {'alerts': alerts, 'unread': alerts.where((a) => (a['id']! as int) > seen).length, 'seenThrough': seen};
  }

  /// How many alerts of the branches [owner] sees they have not seen.
  int unreadAlerts(Owner owner) => alertsFor(owner)['unread']! as int;

  /// [owner] has seen the alerts up to [through].
  void markAlertsSeen(Owner owner, Object? through) {
    if (through is! int || through < 0) throw const Refusal(400, 'Say which alerts were seen.');
    _db.execute('INSERT INTO alert_marks (user_id, seen_id) VALUES (?, ?) ON CONFLICT (user_id) DO UPDATE SET '
        'seen_id = MAX(seen_id, excluded.seen_id)', [owner.id, through]);
  }

  int _seenThrough(Owner owner) {
    final rows = _db.select('SELECT seen_id FROM alert_marks WHERE user_id = ?', [owner.id]);
    return rows.isEmpty ? 0 : rows.first['seen_id'] as int;
  }

  int _refundOver(String orgId) {
    final rows = _db.select('SELECT refund_over FROM alert_settings WHERE org_id = ?', [orgId]);
    return rows.isEmpty ? defaultRefundOver : rows.first['refund_over'] as int;
  }

  /// {refundOver}: paise; 0 means refunds are never raised.
  Map<String, Object?> alertSettings(Owner owner) => {'refundOver': _refundOver(owner.orgId)};

  /// Owners set the refund that is raised ([refundOver] in rupees; empty or 0: never).
  Map<String, Object?> saveAlertSettings(Owner owner, Object? refundOver) {
    if (owner.role != 'owner') throw const Refusal(403, 'Only an owner can change the alert settings.');
    final int paise;
    try {
      paise = moneyInput(refundOver, 'The refund amount');
    } on RuleError catch (error) {
      throw Refusal(400, error.message);
    }
    _db.execute('INSERT INTO alert_settings (org_id, refund_over) VALUES (?, ?) ON CONFLICT (org_id) DO UPDATE SET '
        'refund_over = excluded.refund_over', [owner.orgId, paise]);
    return alertSettings(owner);
  }

  // ---- Web Push ------------------------------------------------------------------------------------------

  /// The head office's VAPID keys, made the first time they are needed and kept.
  VapidKeys get vapidKeys => _vapid ??= _loadVapid();

  VapidKeys _loadVapid() {
    _db.execute("INSERT OR IGNORE INTO server_keys (name, value) VALUES ('vapid', ?)",
        [jsonEncode(VapidKeys.generate().toJson())]);
    final value = _db.select("SELECT value FROM server_keys WHERE name = 'vapid'").first['value'] as String;
    return VapidKeys.fromJson((jsonDecode(value) as Map).cast());
  }

  /// Keeps [owner]'s browser subscription ({endpoint, keys: {p256dh, auth}}, as the browser gives it).
  void subscribePush(Owner owner, Object? subscription) {
    final endpoint = subscription is Map ? subscription['endpoint'] : null;
    final keys = subscription is Map ? subscription['keys'] : null;
    final p256dh = keys is Map ? keys['p256dh'] : null;
    final auth = keys is Map ? keys['auth'] : null;
    final url = endpoint is String ? Uri.tryParse(endpoint) : null;
    bool decodes(Object? text, bool Function(List<int>) check) {
      try {
        return text is String && check(unb64url(text));
      } on FormatException {
        return false;
      }
    }

    if (url == null || url.scheme != 'https' || url.host.isEmpty || '$endpoint'.length > 2000 ||
        !decodes(p256dh, isPublicKey) || !decodes(auth, (b) => b.length == 16)) {
      throw const Refusal(400, 'That is not a browser push subscription.');
    }
    _transaction(() {
      _db.execute('INSERT INTO push_subscriptions (endpoint, user_id, p256dh, auth, created_at) VALUES (?, ?, ?, ?, ?) '
          'ON CONFLICT (endpoint) DO UPDATE SET user_id = excluded.user_id, p256dh = excluded.p256dh, '
          'auth = excluded.auth', [endpoint, owner.id, p256dh, auth, _now]);
      _db.execute('DELETE FROM push_subscriptions WHERE user_id = ? AND endpoint NOT IN (SELECT endpoint FROM '
          'push_subscriptions WHERE user_id = ? ORDER BY created_at DESC, endpoint LIMIT $maxSubscriptions)',
          [owner.id, owner.id]);
    });
  }

  void unsubscribePush(Owner owner, Object? endpoint) =>
      _db.execute('DELETE FROM push_subscriptions WHERE endpoint = ? AND user_id = ?', ['${endpoint ?? ''}', owner.id]);

  /// The push service said [endpoint] is gone.
  void dropSubscription(String endpoint) => _db.execute('DELETE FROM push_subscriptions WHERE endpoint = ?', [endpoint]);

  /// The alerts raised since the last call, as push messages for each browser of each person who sees them, and
  /// marked as notified: one message per alert, or one for them all when there are more than three.
  List<(PushTarget, Map<String, Object?>)> takeNotifications() => _transaction(() {
        final fresh = _db.select('SELECT id, org_id, branch_id, title, detail FROM alerts WHERE notified_at IS NULL '
            'ORDER BY id');
        if (fresh.isEmpty) return const [];
        _db.execute('UPDATE alerts SET notified_at = ? WHERE notified_at IS NULL AND id <= ?', [_now, fresh.last['id']]);
        final names = {for (final r in _db.select('SELECT id, name FROM branches')) r['id']: r['name']};
        final jobs = <(PushTarget, Map<String, Object?>)>[];
        for (final s in _db.select('SELECT s.endpoint, s.p256dh, s.auth, u.id, u.org_id, u.role FROM push_subscriptions s '
            'JOIN owner_users u ON u.id = s.user_id WHERE u.active = 1')) {
          final mine = _branchesOf(s['id'] as int);
          final visible = [
            for (final a in fresh)
              if (a['org_id'] == s['org_id'] && (s['role'] == 'owner' || mine.contains(a['branch_id']))) a,
          ];
          if (visible.isEmpty) continue;
          final target = PushTarget(endpoint: s['endpoint'] as String, p256dh: s['p256dh'] as String,
              auth: s['auth'] as String);
          if (visible.length <= 3) {
            for (final a in visible) {
              jobs.add((target, {'title': a['title'], 'body': a['detail'], 'tag': 'alert-${a['id']}', 'url': '/owner/'}));
            }
          } else {
            final where = {for (final a in visible) names[a['branch_id']]}.join(', ');
            jobs.add((target, {'title': '${visible.length} new alerts', 'body': '$where · open Phoebix Owner to see them',
                'tag': 'alerts', 'url': '/owner/'}));
          }
        }
        return jobs;
      });

  /// The branches a manager was given.
  Set<Object?> _branchesOf(int userId) => {
        for (final r in _db.select('SELECT branch_id FROM owner_user_branches WHERE user_id = ?', [userId]))
          r['branch_id'],
      };
}
