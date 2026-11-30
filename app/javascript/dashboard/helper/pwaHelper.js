// AlvoChat added to a phone's home screen ("installed" web app): install
// invitation, the app icon badge and opening conversations from a push.
import { ref } from 'vue';

// Android/Chrome offers installation through this event; it is kept so the
// banner can show the browser's install dialog on a tap.
export const installPrompt = ref(null);

if (typeof window !== 'undefined') {
  window.addEventListener('beforeinstallprompt', event => {
    event.preventDefault();
    installPrompt.value = event;
  });
  window.addEventListener('appinstalled', () => {
    installPrompt.value = null;
  });
}

export const isStandalone = () =>
  window.matchMedia?.('(display-mode: standalone)').matches ||
  window.navigator.standalone === true;

export const isIOS = () =>
  /iphone|ipad|ipod/i.test(window.navigator.userAgent) ||
  (window.navigator.platform === 'MacIntel' &&
    window.navigator.maxTouchPoints > 1);

export const isPhone = () =>
  isIOS() ||
  /android/i.test(window.navigator.userAgent) ||
  window.matchMedia?.('(max-width: 768px)').matches;

export const pushSupported = () =>
  'serviceWorker' in window.navigator &&
  'PushManager' in window &&
  'Notification' in window;

export const clearAppBadge = () => {
  window.navigator.clearAppBadge?.().catch(() => {});
};

// The service worker asks the open app to show the conversation of a
// tapped notification; moving inside the app avoids reloading it.
export const followNotificationClicks = router => {
  if (!('serviceWorker' in window.navigator)) return;

  window.navigator.serviceWorker.addEventListener('message', event => {
    const { type, url } = event.data || {};
    if (type !== 'alvochat:open-url' || !url) return;

    const target = new URL(url, window.location.origin);
    if (target.origin !== window.location.origin) return;
    router.push(`${target.pathname}${target.search}`);
  });

  clearAppBadge();
  document.addEventListener('visibilitychange', () => {
    if (document.visibilityState === 'visible') clearAppBadge();
  });
};
