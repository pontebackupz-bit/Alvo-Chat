// Starts wppconnect-server with its bundled config, enabling the
// `onselfmessage` webhook so messages typed on the connected phone (or another
// linked device) reach AlvoChat. The option has no environment variable.
const config = require('./dist/config').default;
const { initServer } = require('./dist/index');

// After the QR code is scanned, WhatsApp syncs the phone before the session
// opens. The default 3 minutes is too short for numbers with many chats:
// WPPConnect then closed the page while the phone already showed the device
// as connected. Give it 10 minutes.
const DEVICE_SYNC_TIMEOUT = 10 * 60 * 1000;

initServer({
  ...config,
  webhook: { ...config.webhook, onSelfMessage: true },
  createOptions: {
    ...config.createOptions,
    deviceSyncTimeout: DEVICE_SYNC_TIMEOUT,
  },
});
