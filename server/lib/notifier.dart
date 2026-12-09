/// What the head office does on its own, once a minute: raises branches that went silent, looks at every branch's
/// stock again when the day changes (batches come near their expiry with no push to say so), sends new alerts to
/// the owners' browsers, and once a day backs the database up.
library;

import 'dart:async';
import 'dart:io';

import 'package:phoebix_core/text.dart';

import 'store.dart';
import 'webpush.dart';

class AlertNotifier {
  AlertNotifier(this.store, {this.subject, this.transport = httpPush, this.log, this.backups});

  final HqStore store;

  /// Who sends, for the push services (mailto: or https:); without it no pushes are sent, and alerts only show in
  /// the app.
  final String? subject;
  final PushTransport transport;
  final void Function(String message)? log;

  /// Where the daily backup goes; none when null.
  final Backups? backups;

  late final VapidKeys _keys = store.vapidKeys;
  String? _day;
  Timer? _timer;
  Future<void>? _running;

  /// One round. Gives how many pushes were delivered.
  Future<int> tick() async {
    store.checkSilentBranches();
    final day = isoDate(store.clock().add(const Duration(hours: 5, minutes: 30)));
    if (day != _day) {
      if (_day != null) store.refreshStockAlerts();
      _day = day;
      final backup = backups?.run(store, day);
      if (backup != null) log?.call('Backed up to $backup');
    }
    final jobs = store.takeNotifications();
    final from = subject;
    if (from == null) return 0;
    var sent = 0;
    for (final (target, message) in jobs) {
      try {
        final status = await sendPush(target, message, keys: _keys, subject: from, now: store.clock(),
            transport: transport);
        if (status == 404 || status == 410) {
          store.dropSubscription(target.endpoint);
        } else if (status >= 200 && status < 300) {
          sent++;
        } else {
          log?.call('Push to ${Uri.parse(target.endpoint).host} answered $status');
        }
      } on IOException catch (error) {
        log?.call('Push to ${Uri.parse(target.endpoint).host} failed: $error');
      } on TimeoutException {
        log?.call('Push to ${Uri.parse(target.endpoint).host} timed out');
      }
    }
    return sent;
  }

  /// A round now and then every minute; a round still running is not overlapped.
  void start() {
    void round() => _running ??= tick().then((_) {}, onError: (Object error) => log?.call('Alerts: $error'))
        .whenComplete(() => _running = null);
    round();
    _timer ??= Timer.periodic(const Duration(minutes: 1), (_) => round());
  }

  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
    await _running;
  }
}

/// A copy of the database each day in [directory] (hq-YYYY-MM-DD.sqlite3), keeping the newest [keep].
class Backups {
  Backups(this.directory, {this.keep = 14});

  final String directory;
  final int keep;

  /// Today's copy unless it exists: its path, or null when there was nothing to do.
  String? run(HqStore store, String day) {
    final dir = Directory(directory)..createSync(recursive: true);
    final path = '${dir.path}${Platform.pathSeparator}hq-$day.sqlite3';
    if (File(path).existsSync()) return null;
    store.backupTo(path);
    final copies = dir.listSync().whereType<File>()
        .where((f) => RegExp(r'hq-\d{4}-\d{2}-\d{2}\.sqlite3$').hasMatch(f.path)).toList()
      ..sort((a, b) => b.path.compareTo(a.path));
    for (final old in copies.skip(keep)) {
      old.deleteSync();
    }
    return path;
  }
}
