// Service Worker: macht die App offline nutzbar.
// Strategie: online immer die aktuelle Version laden (Netz zuerst), offline aus dem Speicher.
// Bei neuen Versionen CACHE hochzählen, damit alte Speicherstände aufgeräumt werden.
const CACHE = 'rezeptbuch-v4';
const ASSETS = [
  './', './index.html', './manifest.webmanifest', './config.js', './vendor/supabase.js',
  './icons/icon-192.png', './icons/icon-512.png', './icons/maskable-512.png', './icons/apple-touch-icon.png'
];

self.addEventListener('install', e => {
  // cache:'reload' umgeht den Browser-Cache, damit wirklich die neuen Dateien gespeichert werden
  e.waitUntil(caches.open(CACHE).then(c => c.addAll(ASSETS.map(u => new Request(u, { cache: 'reload' })))));
  self.skipWaiting();
});

self.addEventListener('activate', e => {
  e.waitUntil(caches.keys().then(keys => Promise.all(keys.filter(k => k !== CACHE).map(k => caches.delete(k)))));
  self.clients.claim();
});

self.addEventListener('fetch', e => {
  const req = e.request;
  if (req.method !== 'GET' || new URL(req.url).origin !== location.origin) return;
  e.respondWith(
    fetch(req, { cache: 'no-cache' })
      .then(res => {
        if (res.ok) {
          const cp = res.clone();
          const key = req.mode === 'navigate' ? './index.html' : req.url.split('?')[0];
          caches.open(CACHE).then(c => c.put(key, cp));
        }
        return res;
      })
      .catch(() => caches.match(req.mode === 'navigate' ? './index.html' : req, { ignoreSearch: true }))
  );
});
