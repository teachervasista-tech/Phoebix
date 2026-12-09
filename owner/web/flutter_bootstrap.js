{{flutter_js}}
{{flutter_build_config}}

// No serviceWorkerSettings: Flutter's own service worker is not registered (it is deprecated), so web/push_sw.js,
// which shows the alerts, is the only one at /owner/.
_flutter.loader.load();
