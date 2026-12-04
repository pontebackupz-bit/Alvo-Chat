/* eslint-disable no-restricted-globals, no-console */
/* globals clients */
const ICON = '/brand-assets/alvorada-icon-192x192.png?v=20261124';
// Android draws this in the status bar: white shape on transparent.
const BADGE = '/brand-assets/alvorada-badge-96x96.png?v=20261130';

// A new version takes over right away instead of waiting for every tab of
// the old one to close (an app on the home screen is rarely fully closed).
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', event =>
  event.waitUntil(self.clients.claim())
);

self.addEventListener('push', event => {
  let notification = {};
  try {
    notification = (event.data && event.data.json()) || {};
  } catch (error) {
    notification = { title: event.data && event.data.text() };
  }

  const shown = self.registration.showNotification(
    notification.title || 'Comercial Alvorada',
    {
      body: notification.body || '',
      icon: ICON,
      badge: BADGE,
      tag: notification.tag,
      renotify: Boolean(notification.tag),
      data: { url: notification.url },
    }
  );
  // Dot on the home screen icon until the app is opened again.
  const badge =
    self.navigator && self.navigator.setAppBadge
      ? self.navigator.setAppBadge().catch(() => {})
      : Promise.resolve();

  event.waitUntil(Promise.all([shown, badge]));
});

self.addEventListener('notificationclick', event => {
  const notification = event.notification;
  const url = notification.data && notification.data.url;
  notification.close();

  event.waitUntil(
    clients
      .matchAll({ type: 'window', includeUncontrolled: true })
      .then(windowClients => {
        // Reuse the open app (on a phone there is only one window): it moves
        // to the conversation itself, without reloading.
        const sameUrl = windowClients.find(client => client.url === url);
        const target = sameUrl || windowClients[0];
        if (target) {
          if (url && target.url !== url) {
            target.postMessage({ type: 'alvochat:open-url', url });
          }
          return 'focus' in target ? target.focus() : null;
        }
        return clients.openWindow ? clients.openWindow(url || '/') : null;
      })
  );
});
