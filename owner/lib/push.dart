/// Notifications of new alerts in the browser (Web Push), for the web build served by the head office. The head
/// office sends them to the browser's push service; web/push_sw.js shows them, even with the page closed. The
/// Android and Windows apps show the alerts when opened instead.
library;

import 'package:phoebix_core/json.dart';

import 'push_stub.dart' if (dart.library.js_interop) 'push_web.dart' as platform;

abstract class BrowserPush {
  /// This browser's push, or none off the web.
  factory BrowserPush() => platform.browserPush();

  /// Whether this browser can be notified: the web build, over https (or on this computer), with push support.
  bool get supported;

  /// The push service address of this browser's subscription, when it has one and may show notifications.
  Future<String?> endpoint();

  /// Asks to show notifications and subscribes with the head office's [key] (base64url): the subscription
  /// ({endpoint, keys: {p256dh, auth}}) to give the head office. Throws ApiError when the person or the browser
  /// says no.
  Future<Json> subscribe(String key);

  /// Ends this browser's subscription: its endpoint, or null when there was none.
  Future<String?> unsubscribe();
}
