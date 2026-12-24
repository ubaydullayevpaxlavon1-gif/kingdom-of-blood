// Kingdom of Blood on the player's own device: lives only where the player said yes (see web_shell.html).
// Game files carry their fingerprint in the name, so a saved one is always right; the page itself is asked for anew
// and taken from the device only when there is no connection.
const BOX = 'kob';
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', e => e.waitUntil(self.clients.claim()));
self.addEventListener('fetch', e => {
  const u = new URL(e.request.url);
  if (e.request.method !== 'GET' || u.origin !== location.origin || u.pathname.endsWith('.apk')) return;
  if (u.pathname.startsWith('/g/')) {
    e.respondWith(caches.open(BOX).then(c => c.match(u.pathname)).then(r => r || fetch(e.request)));
  } else if (e.request.mode === 'navigate' && (u.pathname === '/' || u.pathname === '/index.html')) {
    const net = fetch(e.request), saved = () => caches.open(BOX).then(c => c.match('/'));
    const slow = new Promise(f => setTimeout(f, 4000)).then(saved);
    e.respondWith(Promise.race([net.catch(async () => (await saved()) || Response.error()), slow.then(r => r || net)]));
  } else if (e.request.mode !== 'navigate') {
    e.respondWith(fetch(e.request).catch(async err => { const r = await (await caches.open(BOX)).match(u.pathname); if (r) return r; throw err; }));
  }
});
