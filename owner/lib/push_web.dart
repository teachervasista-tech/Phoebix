import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:phoebix_core/json.dart';
import 'package:web/web.dart' as web;

import 'api.dart';
import 'push.dart';

BrowserPush browserPush() => _WebPush();

@JS('JSON.stringify')
external JSString _stringify(JSAny? value);

/// web/push_sw.js, next to index.html: it shows the notifications and opens the app when one is clicked.
const _worker = 'push_sw.js';

class _WebPush implements BrowserPush {
  @override
  bool get supported =>
      web.window.isSecureContext && web.window.navigator.has('serviceWorker') && web.window.has('PushManager') &&
      web.window.has('Notification');

  Future<web.PushSubscription?> _current() async {
    if (!supported) return null;
    final registration = await web.window.navigator.serviceWorker.getRegistration().toDart;
    return registration?.pushManager.getSubscription().toDart;
  }

  @override
  Future<String?> endpoint() async {
    if (!supported || web.Notification.permission != 'granted') return null;
    return (await _current())?.endpoint;
  }

  @override
  Future<Json> subscribe(String key) async {
    final permission = (await web.Notification.requestPermission().toDart).toDart;
    if (permission != 'granted') {
      throw const ApiError('This browser is not allowed to show notifications from Phoebix. Allow them in the '
          "browser's site settings for this address, then try again.");
    }
    try {
      await web.window.navigator.serviceWorker.register(_worker.toJS).toDart;
      final registration = await web.window.navigator.serviceWorker.ready.toDart;
      final subscription = await registration.pushManager
          .subscribe(web.PushSubscriptionOptionsInit(userVisibleOnly: true, applicationServerKey: key.toJS))
          .toDart;
      return (jsonDecode(_stringify(subscription).toDart) as Map).cast<String, Object?>();
    } catch (error) {
      throw ApiError('This browser could not turn notifications on ($error).');
    }
  }

  @override
  Future<String?> unsubscribe() async {
    final subscription = await _current();
    if (subscription == null) return null;
    await subscription.unsubscribe().toDart;
    return subscription.endpoint;
  }
}
