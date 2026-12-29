// The page's script that keeps the engine's wasm and the game's pack on the device and asks for the changed parts alone
// (tools/web_cache.py, web_cache.js), with a stand-in for the browser's Cache Storage and for the network: builds of the
// site one after another, opened by one browser. A second, no browser (the lint job): node tests/web_cache_test.mjs
import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { existsSync, mkdtempSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { runInNewContext } from 'node:vm';

const TOOL = fileURLToPath(new URL('../tools/web_cache.py', import.meta.url));
// As much of the export's page as the tool looks for.
const PAGE = '<html><script src="index.js"></script><script>const GODOT_CONFIG = {"args":[],"executable":"index",'
  + '"fileSizes":{"index.pck":4,"index.wasm":4}};</script></html>';
let failed = 0;
const check = (ok, what) => {
  console.log(`${ok ? 'ok' : 'FAIL'}: ${what}`);
  if (!ok) failed++;
};
const folders = [];

// Bytes that look like packed ones and are the same for the same `seed`.
function noise(seed, size) {
  const out = [];
  for (let i = 0; i * 32 < size; i += 1) out.push(createHash('sha256').update(`${seed} ${i}`).digest());
  return Buffer.concat(out).subarray(0, size);
}

// A pack as the engine writes one (version 3): the header, the files each on a border of 32 bytes, the list of them.
function packOf(files) {
  const BASE = 112;
  const head = Buffer.alloc(BASE);
  head.write('GDPC');
  head.writeUInt32LE(3, 4);
  const [bodies, list] = [[], []];
  let at = 0;
  for (const [name, data] of Object.entries(files)) {
    const path = Buffer.alloc(Math.ceil(name.length / 4) * 4);
    path.write(name);
    const fields = Buffer.alloc(40);
    fields.writeUInt32LE(path.length, 0);
    fields.writeBigUInt64LE(BigInt(at), 4);
    fields.writeBigUInt64LE(BigInt(data.length), 12);
    list.push(fields.subarray(0, 4), path, fields.subarray(4));
    const padded = Buffer.alloc(Math.ceil(data.length / 32) * 32);
    data.copy(padded);
    bodies.push(padded);
    at += padded.length;
  }
  head.writeBigUInt64LE(BigInt(BASE), 24);
  head.writeBigUInt64LE(BigInt(BASE + at), 32);
  const count = Buffer.alloc(4);
  count.writeUInt32LE(Object.keys(files).length);
  return Buffer.concat([head, ...bodies, count, ...list]);
}

// The game's files: many small ones and a large one.
const GAME = Object.fromEntries(Array.from({ length: 60 }, (_, i) => [`src/file_${i}.gdc`, noise(i, 1000 + i * 150)]));
GAME['content_cache.bin'] = noise('content', 400000);

// A build as the site holds it: the engine's script and wasm and the game's files as told, the rest the same in all.
function build(js, wasm, game = GAME) {
  const dir = mkdtempSync(join(tmpdir(), 'web_cache_'));
  folders.push(dir);
  const files = { 'index.html': PAGE, 'index.js': js, 'index.wasm': wasm, 'index.audio.worklet.js': 'mix',
    'index.audio.position.worklet.js': 'position', 'index.pck': packOf(game) };
  Object.entries(files).forEach(([name, text]) => writeFileSync(join(dir, name), text));
  execFileSync('python3', ['-B', TOOL, dir]);
  const html = readFileSync(join(dir, 'index.html'), 'utf8');
  const config = JSON.parse(html.match(/GODOT_CONFIG = (\{.*?\});/)[1]);
  return { dir, html, config, wasm: `${config.executable}.wasm`, pack: readFileSync(join(dir, 'index.pck')) };
}

// A browser's Cache Storage: a file is kept once all of it has come.
class Store {
  constructor() { this.all = new Map(); }

  async has(name) { return this.all.has(name); }

  async keys() { return [...this.all.keys()]; }

  async delete(name) { return this.all.delete(name); }

  async open(name) {
    if (!this.all.has(name)) this.all.set(name, new Map());
    const kept = this.all.get(name);
    return {
      delete: async (key) => kept.delete(key),
      match: async (key) => kept.get(key)?.clone(),
      put: async (key, response) => {
        const { status, headers } = response;
        kept.set(key, new Response(await response.arrayBuffer(), { status, headers }));
      },
    };
  }
}

// The build `site` opened in the browser of `store`: the page's script, then the files as the engine's loader asks for
// them. `cut`: the network breaks off in the middle of the wasm. `lost`: what the network has none of, by the start of its
// path; `now`: the build the site has by now, not the page's own; `update`: the running game brings that one in instead
// of the engine's asking (updates.gd). What the network was asked for ('wasm', 'pck', how many 'parts' and their bytes),
// whether the page says the wasm and how much of the pack came from memory (src/client/ui/debug/start_times.gd reads it),
// what the engine got for each, and whether the page was loaded anew.
async function start(site, store, { cut = false, lost = [], now = site, update = false } = {}) {
  const seen = { net: [], parts: 0, bytes: 0, reloaded: 0 };
  const session = new Map();
  const window = {
    async fetch(input) {
      const name = input.split('/').slice(input.startsWith('parts/') ? -2 : -1).join('/');
      if (name.startsWith('parts/')) seen.parts += 1;
      else seen.net.push(name.split('.').pop());
      const file = join(now.dir, name);
      if (lost.some((l) => name.startsWith(l)) || !existsSync(file)) return new Response('not found', { status: 404 });
      const data = readFileSync(file);
      if (name.startsWith('parts/')) seen.bytes += data.length;
      const body = cut && name === site.wasm ? new ReadableStream({
        start(c) { c.enqueue(new Uint8Array(data.subarray(0, 2))); },
        pull(c) { c.error(new Error('the network is gone')); },
      }) : data;
      return new Response(body, { headers: { 'content-type': 'application/wasm' } });
    },
    location: { href: 'https://site/game/index.html', reload: () => { seen.reloaded += 1; } },
  };
  if (store) window.caches = store;
  const sessionStorage = { getItem: (k) => session.get(k) ?? null, setItem: (k, v) => session.set(k, v), removeItem: (k) => session.delete(k) };
  const context = { window, navigator: {}, performance: { now: () => 5 }, caches: store, sessionStorage, setTimeout,
    crypto, Response, Blob, ReadableStream, TransformStream, Uint8Array, ArrayBuffer };
  for (const [, script] of site.html.matchAll(/<script>(.*?)<\/script>/gs)) runInNewContext(script, context);
  if (update) {
    await window.cloeverden_update();
  } else {
    const take = async (name) => {
      const got = await window.fetch(name);
      return got.ok ? Buffer.from(await got.arrayBuffer()) : `${got.status}`;
    };
    const [wasm, pack] = await Promise.all([site.wasm, site.config.mainPack].map((name) => take(name).catch((e) => e.message)));
    Object.assign(seen, { wasm: `${wasm}`, whole: site.pack.equals(Buffer.from(pack)) });
  }
  // What is kept goes on beside the engine's reading.
  await new Promise((done) => { setTimeout(done, 40); });
  const { wasm: had, pck } = window.cloeverden_start;
  return Object.assign(seen, { net: seen.net.sort().join(), memory: had > 0, had: pck?.[1] || 0, kept: store instanceof Store ? await store.keys() : [] });
}

// The stores of `kind` among those kept.
const of = (all, kind) => all.filter((name) => name.startsWith(kind));

const first = build('engine 1', 'wasm A');
const store = new Store();
let seen = await start(first, store);
check(seen.net === 'pck,wasm' && !seen.memory && seen.wasm === 'wasm A', 'a first start has the engine over the network');
check(seen.kept.length === 2 && of(seen.kept, 'wasm-').length === 1 && of(seen.kept, 'pack-').length === 1 && seen.whole && !seen.had, `and the pack, whole, and keeps both: ${seen.kept}`);
seen = await start(first, store);
check(seen.net === '' && !seen.parts && seen.memory && seen.wasm === 'wasm A' && seen.whole && seen.had === first.pack.length, 'the next start has both from memory');

const fixed = build('engine 2', 'wasm A');
check(fixed.wasm !== first.wasm && existsSync(join(fixed.dir, fixed.wasm)), 'a change of the engine\'s script gives all its files a new name');
seen = await start(fixed, store);
check(seen.net === '' && seen.memory && seen.wasm === 'wasm A', 'and the wasm, the same as before, still comes from memory');

const newer = build('engine 2', 'wasm B');
seen = await start(newer, store);
check(seen.net === 'wasm' && !seen.memory && seen.wasm === 'wasm B', 'a new wasm comes over the network');
check(of(seen.kept, 'wasm-').length === 1, `and the one before is let go of: ${seen.kept}`);

const old = new Store();
for (const name of ['engine-0123456789ab', 'shaders']) await old.open(name);
seen = await start(first, old);
check(!seen.kept.includes('engine-0123456789ab') && seen.kept.includes('shaders') && of(seen.kept, 'wasm-').length === 1, `what versions before kept goes, what is not the engine's stays: ${seen.kept}`);

const torn = new Store();
seen = await start(first, torn, { cut: true });
check(seen.wasm !== 'wasm A', `the network broke off in the middle of it: ${seen.wasm}`);
seen = await start(first, torn);
check(seen.net === 'wasm' && seen.wasm === 'wasm A', 'half an engine is not kept');

const gone = build('engine 3', 'wasm A');
rmSync(join(gone.dir, gone.wasm));
const empty = new Store();
await start(gone, empty);
seen = await start(first, empty);
check(seen.net === 'wasm' && seen.wasm === 'wasm A', 'nor is the site\'s answer that it has no such file');

seen = await start(first, null);
check(seen.net === 'pck,wasm' && seen.whole && seen.wasm === 'wasm A', 'a browser without the store asks the network');
const refuses = () => Promise.reject(new Error('refused'));
seen = await start(first, { has: refuses, keys: refuses, open: refuses, delete: refuses });
check(seen.net === 'pck,wasm' && seen.whole && seen.wasm === 'wasm A', 'and so does one that refuses it');

// The pack. An update: a script longer than it was (everything after it moves), a change inside the large file, a script gone.
const content = Buffer.from(GAME['content_cache.bin']);
noise('new', 3000).copy(content, 200000);
const rest = { ...GAME };
delete rest['src/file_40.gdc'];
const next = build('engine 1', 'wasm A', { ...rest, 'src/file_7.gdc': noise('7 anew', 5000), 'content_cache.bin': content });
check(Buffer.concat(next.html.match(/parts:'([^']+)'/)[1].split(',').map((p) => readFileSync(join(next.dir, 'parts', `${p.split(' ')[0]}.pck`)))).equals(next.pack), `the parts put together are the pack: ${readdirSync(join(next.dir, 'parts')).length} of them`);
const phone = async () => { const s = new Store(); await start(first, s); return s; };
let device = await phone();
seen = await start(next, device);
check(seen.net === '' && seen.whole && seen.parts > 2 && seen.bytes < next.pack.length / 4 && seen.had + seen.bytes === next.pack.length, `an update brings the changed parts alone: ${seen.parts} of ${seen.bytes} bytes, ${seen.had} from memory`);
check(of(seen.kept, 'pack-').length === 1 && !seen.reloaded, `and the pack before is let go of: ${seen.kept}`);
seen = await start(next, device);
check(seen.net === '' && !seen.parts && seen.whole && seen.had === next.pack.length, 'the start after it asks the network for nothing');
seen = await start(first, device);
check(seen.net === '' && seen.whole && seen.parts > 0, 'the pack put together serves the next update');

device = await phone();
seen = await start(first, device, { now: next, update: true });
check(seen.net === 'html' && seen.parts > 2 && of(seen.kept, 'pack-').length === 1, `the running game brings the update in: ${seen.net}, ${seen.parts} parts`);
seen = await start(next, device);
check(seen.net === '' && !seen.parts && seen.whole, 'and the page loaded anew has it all');
seen = await start(next, device, { update: true });
check(seen.net === 'html' && !seen.parts, 'an update that is here already asks for the page alone');

device = await phone();
seen = await start(next, device, { lost: ['parts/'] });
check(seen.net === 'pck' && seen.whole && !seen.reloaded, 'parts the site does not have are cut from the whole pack');
device = await phone();
seen = await start(next, device, { lost: ['parts/'], now: newer });
check(!seen.whole && seen.reloaded === 1, 'the site has another build by now: the page is loaded anew');
seen = await start(next, device);
check(seen.whole && !seen.reloaded, 'and what was kept is still good');

device = new Store();
seen = await start(next, device, { now: first });
seen = await start(next, device);
check(seen.net === 'pck' && seen.whole, 'a pack of another length than the page\'s own is not kept as it');

device = await phone();
const spoiled = await device.open(of(await device.keys(), 'pack-')[0]);
const bytes = Buffer.from(first.pack);
bytes.fill(0, 30000, 30100);
await spoiled.put('pack', new Response(bytes));
seen = await start(next, device);
check(seen.whole && !seen.reloaded, 'a part spoiled in the store comes over the network');

device = await phone();
await (await device.open(of(await device.keys(), 'pack-')[0])).delete('list');
seen = await start(next, device);
check(seen.net === 'pck' && seen.whole && !seen.parts, 'half a pack is no pack');

const other = build('engine 1', 'wasm A', Object.fromEntries(Object.entries(GAME).map(([name, data]) => [name, noise(`${name} anew`, data.length)])));
device = await phone();
seen = await start(other, device);
check(seen.net === 'pck' && seen.whole && !seen.parts, 'an update that changed nearly everything comes whole');

folders.forEach((dir) => rmSync(dir, { recursive: true, force: true }));
console.log(failed ? `${failed} failed` : 'all passed');
process.exit(failed ? 1 : 0);
