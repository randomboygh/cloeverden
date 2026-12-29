// The page's script that keeps the engine's wasm on the device (tools/web_cache.py, KEEPER), with a stand-in for the
// browser's Cache Storage and for the network: builds of the site one after another, opened by one browser. A second,
// no browser (the lint job): node tests/web_cache_test.mjs
import { execFileSync } from 'node:child_process';
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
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

// A build as the site holds it: the engine's script and wasm as told, the rest the same in all.
function build(js, wasm) {
  const dir = mkdtempSync(join(tmpdir(), 'web_cache_'));
  folders.push(dir);
  const files = { 'index.html': PAGE, 'index.js': js, 'index.wasm': wasm, 'index.audio.worklet.js': 'mix',
    'index.audio.position.worklet.js': 'position', 'index.pck': 'game' };
  Object.entries(files).forEach(([name, text]) => writeFileSync(join(dir, name), text));
  execFileSync('python3', ['-B', TOOL, dir]);
  const html = readFileSync(join(dir, 'index.html'), 'utf8');
  const config = JSON.parse(html.match(/GODOT_CONFIG = (\{.*?\});/)[1]);
  return { dir, html, config, wasm: `${config.executable}.wasm`, bytes: wasm };
}

// A browser's Cache Storage: a file is kept once all of it has come.
class Store {
  constructor() { this.all = new Map(); }

  async keys() { return [...this.all.keys()]; }

  async delete(name) { return this.all.delete(name); }

  async open(name) {
    if (!this.all.has(name)) this.all.set(name, new Map());
    const kept = this.all.get(name);
    return {
      match: async (key) => kept.get(key)?.clone(),
      put: async (key, response) => {
        const { status, headers } = response;
        kept.set(key, new Response(await response.arrayBuffer(), { status, headers }));
      },
    };
  }
}

// The build `site` opened in the browser of `store`: the page's script, then the files as the engine's loader asks for
// them. `cut`: the network breaks off in the middle of the wasm. What the network was asked for ('wasm', 'pck'), whether
// the page says the wasm came from memory (src/client/ui/debug/start_times.gd reads it) and what the engine got for one.
async function start(site, store, cut = false) {
  const net = [];
  const window = {
    async fetch(input) {
      const name = input.split('/').pop();
      net.push(name.split('.').pop());
      const file = join(site.dir, name);
      if (!existsSync(file)) return new Response('not found', { status: 404 });
      const data = readFileSync(file);
      const body = cut && name === site.wasm ? new ReadableStream({
        start(c) { c.enqueue(new Uint8Array(data.subarray(0, 2))); },
        pull(c) { c.error(new Error('the network is gone')); },
      }) : data;
      return new Response(body, { headers: { 'content-type': 'application/wasm' } });
    },
  };
  if (store) window.caches = store;
  const context = { window, navigator: {}, performance: { now: () => 5 }, caches: store };
  for (const [, script] of site.html.matchAll(/<script>(.*?)<\/script>/gs)) runInNewContext(script, context);
  const [wasm] = await Promise.all([site.wasm, site.config.mainPack].map(async (name) => {
    const got = await window.fetch(name);
    return got.ok ? got.text() : `${got.status}`;
  })).catch((e) => [e.message]);
  // The put goes on beside the engine's reading.
  await new Promise((done) => { setTimeout(done, 5); });
  return { net: net.sort().join(), wasm, memory: window.cloeverden_start?.wasm > 0, kept: store instanceof Store ? await store.keys() : [] };
}

const first = build('engine 1', 'wasm A');
const store = new Store();
let seen = await start(first, store);
check(seen.net === 'pck,wasm' && !seen.memory && seen.wasm === 'wasm A', 'a first start has the engine over the network');
check(seen.kept.length === 1 && seen.kept[0].startsWith('wasm-'), `and keeps it: ${seen.kept}`);
seen = await start(first, store);
check(seen.net === 'pck' && seen.memory && seen.wasm === 'wasm A', 'the next start has it from memory');

const fixed = build('engine 2', 'wasm A');
check(fixed.wasm !== first.wasm && existsSync(join(fixed.dir, fixed.wasm)), 'a change of the engine\'s script gives all its files a new name');
seen = await start(fixed, store);
check(seen.net === 'pck' && seen.memory && seen.wasm === 'wasm A', 'and the wasm, the same as before, still comes from memory');

const newer = build('engine 2', 'wasm B');
seen = await start(newer, store);
check(seen.net === 'pck,wasm' && !seen.memory && seen.wasm === 'wasm B', 'a new wasm comes over the network');
check(seen.kept.length === 1, `and the one before is let go of: ${seen.kept}`);

const old = new Store();
for (const name of ['engine-0123456789ab', 'shaders']) await old.open(name);
seen = await start(first, old);
check(!seen.kept.includes('engine-0123456789ab') && seen.kept.includes('shaders') && seen.kept.length === 2, `what versions before kept goes, what is not the engine's stays: ${seen.kept}`);

const torn = new Store();
seen = await start(first, torn, true);
check(seen.wasm !== 'wasm A', `the network broke off in the middle of it: ${seen.wasm}`);
seen = await start(first, torn);
check(seen.net === 'pck,wasm' && seen.wasm === 'wasm A', 'half an engine is not kept');

const gone = build('engine 3', 'wasm A');
rmSync(join(gone.dir, gone.wasm));
const empty = new Store();
await start(gone, empty);
seen = await start(first, empty);
check(seen.net === 'pck,wasm' && seen.wasm === 'wasm A', 'nor is the site\'s answer that it has no such file');

seen = await start(first, null);
check(seen.net === 'pck,wasm' && seen.wasm === 'wasm A', 'a browser without the store asks the network');
const refuses = () => Promise.reject(new Error('refused'));
seen = await start(first, { keys: refuses, open: refuses, delete: refuses });
check(seen.net === 'pck,wasm' && seen.wasm === 'wasm A', 'and so does one that refuses it');

folders.forEach((dir) => rmSync(dir, { recursive: true, force: true }));
console.log(failed ? `${failed} failed` : 'all passed');
process.exit(failed ? 1 : 0);
