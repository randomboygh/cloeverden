(function () {
  'use strict';
  // Put into the game's page by tools/web_cache.py: the engine's wasm and the game's pack kept in the browser's Cache
  // Storage, and after an update only the changed parts of the pack asked of the network.
  //
  // The pack is kept whole, in a store named by its bytes, beside the list of its parts. A page of another build finds in
  // it the parts its own list names too, asks the network for the rest (parts/<name>.pck, each named by its bytes) and
  // hands the engine one stream of both. Anything amiss (no store, nothing kept, too much changed) is the whole index.pck.
  const start = window.cloeverden_start = window.cloeverden_start || {};
  const net = window.fetch.bind(window);
  const PACK = 'index.pck';
  // The list is there once all of the pack is: a store without it holds half of one.
  const BYTES = 'pack', LIST = 'list';
  // With more than this share of the pack to ask for, one request for all of it is the quicker way.
  const MOST = 0.75;
  // Requests under way at once, the tries of one the network breaks off, and the wait between them (msec).
  const LANES = 32, TRIES = 4, WAIT = 1000;
  // The parts the browser has are read from its disk by as much as this at once, and so many reads go on ahead of the
  // engine's asking: beside a running game each of them waits for its frame.
  const READ = 262144, AHEAD = 24;

  // The page is of another build than the one that runs only while an update loads (cloeverden_update).
  const own = window.cloeverden_pack;

  if (navigator.serviceWorker) {
    navigator.serviceWorker.getRegistrations().then((all) => all.forEach((r) => r.unregister())).catch(() => {});
  }

  // Lets go of the stores named by `kind` but `name`.
  async function only(kind, name) {
    for (const key of await caches.keys()) if (kind.test(key) && key !== name) await caches.delete(key);
  }

  async function wasm(input, init) {
    const name = window.cloeverden_wasm_kept;
    const store = await caches.open(name);
    const hit = await store.match(name);
    if (hit) {
      start.wasm = performance.now();
      return hit;
    }
    const got = await net(input, init);
    if (got.ok) store.put(name, got.clone()).catch(() => {});
    return got;
  }

  // The parts a list names ("<name> <bytes>,…"), each with its place in the pack.
  function parts(list) {
    let at = 0;
    return list.split(',').map((line) => {
      const [name, size] = line.split(' ');
      const part = { name, size: Number(size), at };
      at += part.size;
      return part;
    });
  }

  const length = (list) => list.reduce((sum, part) => sum + part.size, 0);

  // Whether `bytes` are those of `part`: named by the first 12 digits of their SHA-256.
  async function right(bytes, part) {
    if (bytes.byteLength !== part.size) return false;
    const hash = new Uint8Array(await crypto.subtle.digest('SHA-256', bytes));
    return Array.from(hash.subarray(0, 6), (b) => b.toString(16).padStart(2, '0')).join('') === part.name;
  }

  // The pack kept under `name`: the answer and its list; null when there is none, or half of one.
  async function kept(name) {
    if (!await caches.has(name)) return null;
    const store = await caches.open(name);
    const [list, answer] = [await store.match(LIST), await store.match(BYTES)];
    return list && answer ? { list: await list.text(), answer } : null;
  }

  // Keeps `answer` as the pack `name`, and lets go of the one before.
  async function keep(name, list, answer) {
    const store = await caches.open(name);
    await store.delete(LIST);
    await store.put(BYTES, answer);
    await store.put(LIST, new Response(list));
    await only(/^pack-/, name);
  }

  // The whole pack over the network. The browser's own copy is asked after (it may be of the build before), and what comes
  // is kept only when it is as long as `list` says: a deploy may have put another build there meanwhile.
  async function whole(name, list) {
    const got = await net(PACK, { cache: 'no-cache' });
    if (!got.ok) return { answer: got, stored: null };
    const total = length(parts(list));
    let came = 0;
    const counted = got.clone().body.pipeThrough(new TransformStream({
      transform(bytes, out) {
        came += bytes.byteLength;
        out.enqueue(bytes);
      },
      flush(out) {
        if (came !== total) out.error(new Error(`the pack is ${came} bytes, not ${total}`));
      },
    }));
    const stored = keep(name, list, new Response(counted)).catch(() => {});
    return { answer: got, stored };
  }

  // The pack `name` made of the parts of the one kept, `old` (a Blob) with `where` they are in it, and of the network's.
  function patched(name, list, old, where) {
    const missing = [...new Map(list.filter((p) => !where.has(p.name)).map((p) => [p.name, p])).values()];
    const coming = new Map();
    let full = null;
    let stop = false;

    // A part cut from the whole pack: where it can not be had by itself.
    async function cutOut(part) {
      full = full || net(PACK, { cache: 'no-cache' }).then((got) => got.blob());
      const blob = (await full).slice(part.at, part.at + part.size);
      if (!await right(await blob.arrayBuffer(), part)) throw new Error('the site has another build now');
      return blob;
    }

    async function ask(part) {
      for (let i = 1; i <= TRIES && !stop; i += 1) {
        try {
          const got = await net(`parts/${part.name}.pck`);
          if (!got.ok) break;
          const blob = await got.blob();
          if (await right(await blob.arrayBuffer(), part)) return blob;
          break;
        } catch (e) {
          if (i < TRIES) await new Promise((done) => { setTimeout(done, WAIT); });
        }
      }
      return cutOut(part);
    }

    // Each of the missing has its promise at once; the lanes take them in the pack's order.
    const queue = missing.map((part) => {
      const job = { part };
      coming.set(part.name, new Promise((done, fail) => { Object.assign(job, { done, fail }); }));
      coming.get(part.name).catch(() => {});
      return job;
    });
    async function lane() {
      for (let job = queue.shift(); job && !stop; job = queue.shift()) await ask(job.part).then(job.done, job.fail);
    }
    for (let i = 0; i < LANES; i += 1) lane();

    // The pack in order: runs of parts that lie side by side in the old one, and the missing one by one.
    const runs = [];
    for (const part of list) {
      const from = where.get(part.name);
      const last = runs[runs.length - 1];
      if (from !== undefined && last && last.from !== undefined && last.from + last.size === from && last.size + part.size <= READ) {
        last.parts.push(part);
        last.size += part.size;
      } else runs.push({ from, size: part.size, parts: [part] });
    }

    // The Blobs a run is made of, and its bytes. A part found spoiled in the old pack is asked of the network.
    async function read(run) {
      if (run.from === undefined) {
        const blob = await coming.get(run.parts[0].name);
        return [[blob, await blob.arrayBuffer()]];
      }
      const blob = old.slice(run.from, run.from + run.size);
      const bytes = await blob.arrayBuffer().catch(() => new ArrayBuffer(0));
      const first = run.parts[0].at;
      const good = await Promise.all(run.parts.map((p) => right(bytes.slice(p.at - first, p.at - first + p.size), p)));
      if (good.every(Boolean)) return [[blob, bytes]];
      return Promise.all(run.parts.map(async (p, i) => {
        const piece = good[i] ? blob.slice(p.at - first, p.at - first + p.size) : await ask(p);
        return [piece, await piece.arrayBuffer()];
      }));
    }

    const blobs = [];
    const ahead = [];
    let next = 0;
    let finish;
    const stored = new Promise((done) => { finish = done; });
    const body = new ReadableStream({
      async pull(out) {
        try {
          while (next < runs.length && ahead.length < AHEAD) {
            const reading = read(runs[next]);
            reading.catch(() => {});
            ahead.push(reading);
            next += 1;
          }
          if (!ahead.length) {
            out.close();
            const text = list.map((p) => `${p.name} ${p.size}`).join();
            keep(name, text, new Response(new Blob(blobs))).catch(() => {}).then(finish);
            return;
          }
          for (const [blob, bytes] of await ahead.shift()) {
            blobs.push(blob);
            out.enqueue(new Uint8Array(bytes));
          }
        } catch (e) {
          stop = true;
          finish(e);
          out.error(e);
        }
      },
      cancel() {
        stop = true;
        finish();
      },
    });
    const answer = new Response(body, { headers: { 'content-type': 'application/octet-stream' } });
    return { answer, stored, memory: length(list) - length(missing) };
  }

  // The pack `name` with the parts of `text`: the answer for the engine, `memory`: how many of its bytes the browser had,
  // `stored`: a promise that ends once it is kept (with an error when it could not be had).
  async function pack(name, text) {
    const same = await kept(name);
    const list = parts(text);
    if (same) {
      // A page left right after its update had no time for it.
      only(/^pack-/, name).catch(() => {});
      return { answer: same.answer, stored: null, memory: length(list) };
    }
    // The last one kept first.
    for (const key of (await caches.keys()).reverse()) {
      const before = /^pack-/.test(key) && await kept(key);
      if (!before) continue;
      const where = new Map(parts(before.list).map((p) => [p.name, p.at]));
      if (length(list.filter((p) => !where.has(p.name))) > length(list) * MOST) continue;
      return patched(name, list, await before.answer.blob(), where);
    }
    return whole(name, text);
  }

  // The answer's bytes passed on to the engine, with the moment the last came. When they break off in the middle the
  // engine would wait for ever: the page is loaded anew, once, as the site most likely has a newer build by now.
  function watched({ answer, memory }) {
    if (!memory) return answer;
    const reader = answer.body.getReader();
    const body = new ReadableStream({
      async pull(out) {
        try {
          const { done, value } = await reader.read();
          if (!done) {
            out.enqueue(value);
            return;
          }
          start.pck = [performance.now(), memory];
          sessionStorage.removeItem('cloeverden_again');
          out.close();
        } catch (e) {
          if (!sessionStorage.getItem('cloeverden_again')) {
            sessionStorage.setItem('cloeverden_again', '1');
            window.location.reload();
          }
          out.error(e);
        }
      },
      cancel: (why) => reader.cancel(why),
    });
    return new Response(body, { headers: { 'content-type': 'application/octet-stream' } });
  }

  // The newer build of the site brought into the browser beside the running one, for a page loaded anew after it
  // (src/client/net/updates.gd). The page is asked past the browser's cache, which keeps it ten minutes.
  window.cloeverden_update = async function () {
    const page = net(window.location.href, { cache: 'reload' });
    if (!window.caches) {
      await Promise.all([page, net(PACK, { cache: 'reload' })]);
      return;
    }
    const newer = /cloeverden_pack=\{name:'([^']+)',parts:'([^']+)'\}/.exec(await (await page).text());
    if (!newer || await kept(newer[1])) return;
    const { answer, stored } = await pack(newer[1], newer[2]);
    const reader = answer.body.getReader();
    while (!(await reader.read()).done);
    await stored;
  };

  if (!window.caches) return;
  // The timings of the parts come beside the page's own (start_times.gd); the browser keeps 250 unless told.
  if (performance.setResourceTimingBufferSize) performance.setResourceTimingBufferSize(3000);
  only(/^(engine|wasm)-/, window.cloeverden_wasm_kept).catch(() => {});
  window.fetch = function (input, init) {
    const url = typeof input === 'string' ? input : ((input && input.url) || '');
    const name = url.split('?')[0].split('/').pop();
    if (/^engine-.*\.wasm$/.test(name)) return wasm(input, init).catch(() => net(input, init));
    if (name === PACK) return pack(own.name, own.parts).then(watched).catch(() => net(input, init));
    return net(input, init);
  };
})();
