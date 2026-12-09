// Phoebix Owner's service worker: shows the alerts the head office pushes, even with the app closed, and opens
// the app when one is clicked. Registered by lib/push_web.dart; it replaces Flutter's own service worker, which
// web/flutter_bootstrap.js does not register.
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (event) => event.waitUntil(self.clients.claim()));

self.addEventListener('push', (event) => {
  let alert = {};
  try {
    alert = event.data ? event.data.json() : {};
  } catch (_) {
    alert = { body: event.data ? event.data.text() : '' };
  }
  event.waitUntil(self.registration.showNotification(alert.title || 'Phoebix', {
    body: alert.body || '',
    tag: alert.tag || 'alerts',
    icon: 'icons/Icon-192.png',
    badge: 'icons/Icon-192.png',
    data: { url: alert.url || self.registration.scope },
  }));
});

self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  const url = new URL(event.notification.data && event.notification.data.url || self.registration.scope,
      self.location.origin).href;
  event.waitUntil(self.clients.matchAll({ type: 'window', includeUncontrolled: true }).then((windows) => {
    const open = windows.find((w) => w.url.startsWith(self.registration.scope));
    return open ? open.focus() : self.clients.openWindow(url);
  }));
});
