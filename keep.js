// Keeps the engine and the game's files on the device, each under the hash of
// what is in it. The site stamps every file as new on each update, so without
// this the whole download (about 34 MB) comes again although hardly any of it
// changed. tools/split_pack.py writes the lists into the page as kbFiles.
(function () {
  const files = window.kbFiles, real = window.fetch;
  if (!files || !window.caches || !window.ReadableStream) return;
  const NAME = 'kb94-files';
  const url = (f) => new URL(f, location.href).href;
  const wanted = new Set(Object.values(files).flat().map((p) => url(p.at)));

  // Pieces are named by hash, so what arrives can be checked before it is kept.
  async function whole(part, data) {
    if (data.byteLength !== part.size) return false;
    if (!window.crypto || !crypto.subtle) return true;
    const sum = new Uint8Array(await crypto.subtle.digest('SHA-256', data));
    const hex = Array.from(sum, (b) => b.toString(16).padStart(2, '0')).join('');
    return part.at.includes('/' + hex.slice(0, 20) + '.');
  }

  // The browser may show a page it kept for some minutes after an update, and
  // the pieces that page lists are gone by then: take the new page, once.
  async function newer() {
    const now = JSON.stringify(files);
    if (sessionStorage.getItem('kb94-reloaded') === now) return;
    sessionStorage.setItem('kb94-reloaded', now);
    await real.call(window, location.href, { cache: 'reload' });
    location.reload();
    await new Promise(() => {});
  }

  async function piece(part) {
    const at = url(part.at);
    let store = null;
    try {
      store = await caches.open(NAME);
      const kept = await store.match(at);
      if (kept) {
        const data = await kept.arrayBuffer();
        if (data.byteLength === part.size) return data;
      }
    } catch (e) { store = null; }
    for (let go = 1; ; go++) {
      try {
        const got = await real.call(window, at, go > 1 ? { cache: 'reload' } : {});
        if (got.status === 404) await newer();
        if (!got.ok) throw new Error('Failed loading ' + part.at);
        const data = await got.arrayBuffer();
        if (!await whole(part, data)) throw new Error('Damaged: ' + part.at);
        // No room, or a private window: the game still runs, it just is not kept.
        if (store) store.put(at, new Response(data)).catch(() => {});
        return data;
      } catch (e) {
        if (go === 4) throw e;
        await new Promise((ok) => setTimeout(ok, 1000 * go));
      }
    }
  }

  function together(parts, type) {
    const coming = parts.map(piece);
    coming.forEach((p) => p.catch(() => {})); // reported by the stream below
    let i = 0;
    return new Response(new ReadableStream({
      async pull(to) {
        if (i === coming.length) return to.close();
        const data = await coming[i];
        coming[i++] = null;
        to.enqueue(new Uint8Array(data));
      },
    }), { headers: { 'content-type': type } });
  }

  window.fetch = function (what, how) {
    const parts = typeof what === 'string' && files[what];
    if (!parts) return real.call(window, what, how);
    return Promise.resolve(together(parts, what.endsWith('.wasm') ? 'application/wasm' : 'application/octet-stream'));
  };

  // What earlier versions left behind.
  caches.open(NAME).then(async (store) => {
    for (const old of await store.keys()) if (!wanted.has(old.url)) await store.delete(old);
  }).catch(() => {});
})();
