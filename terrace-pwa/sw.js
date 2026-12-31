const CACHE_NAME = 'terrace-pwa-v36';
const ASSETS = [
  './index.html',
  './privacy.html',
  './support.html',
  './manifest.webmanifest',
  './icon-180.png',
  './icon-192.png',
  './icon-512.png',
  './icon-512-maskable.png',
  './fonts/fraunces-soft-700.woff2',
  './fonts/fraunces-soft-600i.woff2',
  './fonts/figtree-500-700.woff2',
  './assets/sky-dusk.webp',
  './assets/sky-morning.webp',
  './assets/tex-plaster.webp',
  './assets/tex-stone.webp',
  './assets/prop-olive.webp',
  './assets/prop-lantern.webp',
  './assets/prop-flowerbox.webp',
  './assets/prop-awning.webp',
  './assets/prop-urn.webp',
  './assets/prop-pergola.webp'
];

// Clean-URL static hosts (Cloudflare Pages, Vercel, Netlify) may 301/308 ./index.html -> ./.
// Stripping the redirected flag on cached responses prevents net::ERR_FAILED on redirect:'manual' navigations.
async function stripRedirectFlag(resp) {
  if (!resp || !resp.redirected) return resp;
  const body = await resp.arrayBuffer();
  const headers = new Headers(resp.headers);
  headers.delete('content-encoding');
  headers.delete('content-length');
  return new Response(body, {
    status: resp.status,
    statusText: resp.statusText,
    headers
  });
}

async function precacheAsset(cache, url) {
  const resp = await fetch(new Request(url, { cache: 'reload' }));
  if (!resp || !resp.ok) throw new Error(`Precache failed for ${url}: ${resp && resp.status}`);
  const clean = await stripRedirectFlag(resp);
  await cache.put(url, clean);
}

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE_NAME)
      .then((cache) => Promise.all(ASSETS.map((url) => precacheAsset(cache, url))))
      .then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys().then((keys) =>
      Promise.all(keys.filter((k) => k.startsWith('terrace-pwa-') && k !== CACHE_NAME).map((k) => caches.delete(k)))
    ).then(() => self.clients.claim())
  );
});

function fetchWithTimeout(request, timeoutMs = 1500) {
  return new Promise((resolve, reject) => {
    const ctrl = typeof AbortController !== 'undefined' ? new AbortController() : null;
    const timer = setTimeout(() => {
      if (ctrl) ctrl.abort();
      reject(new Error('timeout'));
    }, timeoutMs);
    const opts = ctrl ? { signal: ctrl.signal, cache: 'no-cache' } : { cache: 'no-cache' };
    fetch(request, opts)
      .then((resp) => {
        clearTimeout(timer);
        resolve(resp);
      })
      .catch((err) => {
        clearTimeout(timer);
        reject(err);
      });
  });
}

self.addEventListener('fetch', (event) => {
  if (event.request.method !== 'GET') return;
  if (new URL(event.request.url).origin !== self.location.origin) return;

  // Network-first with 1.5s timeout + non-200 fallback for exact scope-relative HTML pages only
  if (event.request.mode === 'navigate') {
    const reqUrl = new URL(event.request.url);
    const p = reqUrl.pathname;
    const scopePath = new URL('./', self.registration.scope).pathname;
    const normScope = scopePath.endsWith('/') ? scopePath : `${scopePath}/`;
    if (p === `${normScope}privacy/`) {
      const canonicalPrivacy = new URL('./privacy.html', self.registration.scope);
      canonicalPrivacy.search = reqUrl.search;
      event.respondWith(Response.redirect(canonicalPrivacy.href, 302));
      return;
    }
    if (p === `${normScope}support/`) {
      const canonicalSupport = new URL('./support.html', self.registration.scope);
      canonicalSupport.search = reqUrl.search;
      event.respondWith(Response.redirect(canonicalSupport.href, 302));
      return;
    }
    const isPrivacy = p === `${normScope}privacy.html` || p === `${normScope}privacy`;
    const isSupport = p === `${normScope}support.html` || p === `${normScope}support`;
    const isAppHtml = p === normScope || p === `${normScope}index.html` || (normScope.length > 1 && p === normScope.slice(0, -1));
    if (isPrivacy || isSupport || isAppHtml) {
      const cacheTarget = isPrivacy ? './privacy.html' : (isSupport ? './support.html' : './index.html');
      event.respondWith(
        fetchWithTimeout(event.request, 1500)
          .then(async (resp) => {
            // Let genuine clean-URL redirects pass straight through to the browser when online
            if (resp && resp.type === 'opaqueredirect') return resp;
            const ctype = (resp && resp.headers && resp.headers.get('content-type')) || '';
            if (resp && resp.status === 200 && resp.type === 'basic' && ctype.toLowerCase().includes('text/html')) {
              const clean = await stripRedirectFlag(resp.clone());
              event.waitUntil(
                caches.open(CACHE_NAME).then((cache) => cache.put(cacheTarget, clean)).catch(() => {})
              );
              return resp;
            }
            const cached = await caches.match(cacheTarget, { cacheName: CACHE_NAME, ignoreSearch: true });
            return cached || resp;
          })
          .catch(() => caches.match(cacheTarget, { cacheName: CACHE_NAME, ignoreSearch: true }).then((cached) => cached || Response.error()))
      );
      return;
    }
    // Never cache arbitrary non-app HTML routes in the static asset cache
    return;
  }

  // Cache-first for static assets, fonts, icons & manifest
  event.respondWith(
    caches.match(event.request, { cacheName: CACHE_NAME, ignoreSearch: true }).then((cached) => {
      if (cached) return cached;
      return fetch(event.request)
        .then(async (resp) => {
          if (resp && resp.status === 200 && resp.type === 'basic') {
            const clean = await stripRedirectFlag(resp.clone());
            event.waitUntil(
              caches.open(CACHE_NAME).then((cache) => cache.put(event.request, clean)).catch(() => {})
            );
          }
          return resp;
        })
        .catch(() => Response.error());
    })
  );
});
