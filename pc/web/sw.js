const CACHE = "random-web-v4.2.1";
const ASSETS = ["./", "./index.html", "./stage.html", "./icon.png", "./manifest.json"];

self.addEventListener("install", (e) => {
  if (self.location.hostname === "tauri.localhost") {
    e.waitUntil(self.skipWaiting());
    return;
  }
  e.waitUntil(caches.open(CACHE).then((c) => c.addAll(ASSETS)).then(() => self.skipWaiting()));
});

self.addEventListener("activate", (e) => {
  if (self.location.hostname === "tauri.localhost") {
    e.waitUntil(
      caches.keys().then((keys) => Promise.all(keys.map((k) => caches.delete(k))))
        .then(() => self.registration.unregister())
        .then(() => self.clients.matchAll({ type: "window" }))
        .then((clients) => clients.forEach((c) => c.navigate(c.url)))
    );
    return;
  }
  e.waitUntil(
    caches.keys().then((keys) => Promise.all(keys.filter((k) => k !== CACHE).map((k) => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

self.addEventListener("fetch", (e) => {
  if (e.request.method !== "GET") return;
  const isSameOrigin = e.request.url.startsWith(self.location.origin);
  if (!isSameOrigin) return;
  // Network-first so online users always see the latest version, falling back to cache offline
  e.respondWith(
    fetch(e.request).then((res) => {
      if (res.ok) {
        const clone = res.clone();
        caches.open(CACHE).then((c) => c.put(e.request, clone));
      }
      return res;
    }).catch(() => caches.match(e.request).then((hit) => hit || caches.match("./index.html")))
  );
});
