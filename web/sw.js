// Opens the app from files kept on the device. A new version downloads in the
// background and is used the next time the app opens.

// Filled in by tool/list_web_files.dart: each file and its SHA-256. While it is
// empty, everything comes from the network.
const files = {};

const appCache = 'app';
const engine = self.location.search === '?wasm' ? 'wasm' : 'js';
const unused = engine === 'wasm' ? ['main.dart.js'] : ['main.dart.wasm', 'main.dart.mjs'];

const keyFor = (path) => new URL(`${path}?v=${files[path]}`, self.registration.scope).href;

const download = async (cache, path) => {
  const key = keyFor(path);
  if (await cache.match(key)) return;
  const response = await fetch(new URL(path, self.registration.scope), { cache: 'reload' });
  const body = await response.arrayBuffer();
  const digest = new Uint8Array(await crypto.subtle.digest('SHA-256', body));
  const hash = [...digest].map((byte) => byte.toString(16).padStart(2, '0')).join('');
  // Part of another version, caught in the middle of an update. Try next time.
  if (!response.ok || hash !== files[path]) throw new Error(`Wrong version of ${path}`);
  const headers = new Headers(response.headers);
  headers.delete('content-encoding');
  headers.delete('content-length');
  await cache.put(key, new Response(body, { headers }));
};

self.addEventListener('install', (event) => {
  event.waitUntil(
    (async () => {
      const cache = await caches.open(appCache);
      const wanted = Object.keys(files).filter((path) => !unused.includes(path));
      await Promise.all(wanted.map((path) => download(cache, path)));
      await self.skipWaiting();
    })(),
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    (async () => {
      const current = new Set(Object.keys(files).map(keyFor));
      const cache = await caches.open(appCache);
      for (const request of await cache.keys()) {
        if (!current.has(request.url)) await cache.delete(request);
      }
    })(),
  );
});

self.addEventListener('fetch', (event) => {
  const { request } = event;
  if (request.method !== 'GET') return;
  // Flutter's engine and Firebase, kept by flutter_bootstrap.js. Their addresses
  // change with every version, so a kept copy is never out of date.
  if (request.url.startsWith('https://www.gstatic.com/')) {
    event.respondWith(
      caches
        .open('libraries')
        .then((cache) => cache.match(request.url))
        .then((kept) => kept ?? fetch(request)),
    );
    return;
  }
  const scope = self.registration.scope;
  if (!request.url.startsWith(scope)) return;
  let path = request.url.slice(scope.length).split(/[?#]/)[0];
  // Firebase's own pages.
  if (path.startsWith('__/')) return;
  if (request.mode === 'navigate') path = 'index.html';
  if (!Object.hasOwn(files, path)) return;
  event.respondWith(
    caches
      .open(appCache)
      .then((cache) => cache.match(keyFor(path)))
      .then((kept) => kept ?? fetch(request)),
  );
});
