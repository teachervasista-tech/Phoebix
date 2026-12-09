import 'package:phoebix_core/json.dart';

import 'push.dart';

BrowserPush browserPush() => const NoPush();

/// Off the web: no browser to notify.
class NoPush implements BrowserPush {
  const NoPush();

  @override
  bool get supported => false;

  @override
  Future<String?> endpoint() async => null;

  @override
  Future<Json> subscribe(String key) => throw UnsupportedError('Notifications are for the web app.');

  @override
  Future<String?> unsubscribe() async => null;
}
