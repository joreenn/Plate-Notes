const release = __RELEASE__;
const files = __FILES__;
const scope = new URL(self.registration.scope);
const prefix = 'plate-notes:' + scope.pathname + ':';
const cacheName = prefix + release;
const assets = new Map(files.map((path) => {
  const canonical = new URL(path, scope);
  const versioned = new URL(canonical);
  versioned.searchParams.set('plate-release', release);
  return [canonical.href, versioned.href];
}));
const index = new URL('index.html', scope).href;

self.addEventListener('install', (event) => {
  event.waitUntil((async () => {
    const cache = await caches.open(cacheName);
    try {
      // Fetch this release's assets through distinct URLs before taking control.
      await cache.addAll([...assets.values()].map((url) => new Request(url, { cache: 'reload' })));
      await self.skipWaiting();
    } catch (error) {
      await caches.delete(cacheName);
      throw error;
    }
  })());
});

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    await Promise.all(keys
      .filter((key) => key.startsWith(prefix) && key !== cacheName)
      .map((key) => caches.delete(key)));
    await self.clients.claim();
  })());
});

self.addEventListener('message', (event) => {
  if (event.data === 'plate-notes:release') event.ports[0]?.postMessage(release);
});

self.addEventListener('fetch', (event) => {
  if (event.request.method !== 'GET') return;
  const url = new URL(event.request.url);
  if (url.origin !== scope.origin || !url.pathname.startsWith(scope.pathname)) return;
  url.search = '';
  const home = event.request.mode === 'navigate' && url.pathname === scope.pathname;
  const cacheUrl = assets.get(home ? index : url.href);
  if (!cacheUrl) return;
  event.respondWith((async () => {
    const cache = await caches.open(cacheName);
    return (await cache.match(cacheUrl)) || fetch(cacheUrl);
  })());
});
