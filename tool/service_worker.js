const release = __RELEASE__;
const files = __FILES__;
const scope = new URL(self.registration.scope);
const prefix = 'plate-notes:' + scope.pathname + ':';
const cacheName = prefix + release;
const assets = new Set(files.map((path) => new URL(path, scope).href));
const index = new URL('index.html', scope).href;

self.addEventListener('install', (event) => {
  event.waitUntil((async () => {
    const cache = await caches.open(cacheName);
    try {
      await cache.addAll([...assets].map((url) => new Request(url, { cache: 'reload' })));
    } catch (error) {
      await caches.delete(cacheName);
      throw error;
    }
  })());
});

// A new worker waits for old app windows to close, so each client uses one release.
self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    await Promise.all(keys
      .filter((key) => key.startsWith(prefix) && key !== cacheName)
      .map((key) => caches.delete(key)));
    await self.clients.claim();
  })());
});

self.addEventListener('fetch', (event) => {
  if (event.request.method !== 'GET') return;
  const url = new URL(event.request.url);
  if (url.origin !== scope.origin || !url.pathname.startsWith(scope.pathname)) return;
  url.search = '';
  const home = event.request.mode === 'navigate' && url.pathname === scope.pathname;
  const cacheUrl = home ? index : url.href;
  if (!assets.has(cacheUrl)) return;
  event.respondWith((async () => {
    const cache = await caches.open(cacheName);
    return (await cache.match(cacheUrl)) || fetch(event.request);
  })());
});
