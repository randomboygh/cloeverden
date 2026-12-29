// The page's script that keeps the files not saved yet as the page goes (tools/web_draft.js) and the browser's store as
// tools/web_patch.py patches it (IDB_SYNC_DIRTY), with a stand-in for the engine's file system, for IndexedDB and for
// localStorage: pages closed with a pass to the store under way, before it and after it, and opened again. A second, no
// browser (the lint job): node tests/web_draft_test.mjs
import { execFileSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { runInNewContext } from 'node:vm';

const tools = fileURLToPath(new URL('../tools/', import.meta.url));
const DRAFT = readFileSync(`${tools}web_draft.js`, 'utf8');
const [STORE, SYNC] = JSON.parse(execFileSync('python3', ['-B', '-c',
  'import json, sys; sys.path.insert(0, sys.argv[1]); import web_patch as w; print(json.dumps([w.IDB_SYNC_DIRTY, w.FS_SYNC[len(w.FS):]]))', tools]));
const ROOT = '/userfs';
const WORLD = `${ROOT}/saves/1`;
const FILE = 0o100666;
const DIR = 0o40777;
let failed = 0;
const check = (ok, what) => {
  console.log(`${ok ? 'ok' : 'FAIL'}: ${what}`);
  if (!ok) failed++;
};

// As much of Emscripten's file system as the scripts ask for. `clock` gives the time a file is written at.
function files(clock) {
  const all = new Map([['/', { mode: DIR, time: 0 }], [ROOT, { mode: DIR, time: 0 }]]);
  const get = (path) => {
    if (!all.has(path)) throw new Error(`no ${path}`);
    return all.get(path);
  };
  const under = (path) => [...all.keys()].filter((p) => p.startsWith(`${path}/`));
  const FS = {
    all,
    isDir: (mode) => (mode & 0o170000) === 0o40000,
    stat: (path) => { const n = get(path); return { mode: n.mode, mtime: new Date(n.time), size: n.data ? n.data.length : 0 }; },
    readdir: (path) => ['.', '..', ...under(path).map((p) => p.slice(path.length + 1)).filter((p) => !p.includes('/'))],
    readFile: (path) => get(path).data.slice(),
    open: (path) => ({ path }),
    write: () => 0,
    writeFile(path, data) {
      get(path.slice(0, path.lastIndexOf('/')));
      FS.open(path, 'w');
      all.set(path, { mode: FILE, time: clock(), data: Uint8Array.from(data) });
    },
    mkdir(path) { all.set(path, { mode: DIR, time: clock() }); },
    mkdirTree(path) {
      path.split('/').forEach((_, i, parts) => {
        const at = parts.slice(0, i + 1).join('/');
        if (at && !all.has(at)) FS.mkdir(at);
      });
    },
    unlink(path) { get(path); all.delete(path); },
    rmdir(path) {
      if (under(path).length) throw new Error(`${path} is not empty`);
      all.delete(path);
    },
    rename(from, to) {
      [from, ...under(from)].forEach((p) => { all.set(to + p.slice(from.length), get(p)); all.delete(p); });
    },
    symlink() {},
    chmod(path, mode) { get(path).mode = mode; },
    utime(path, _at, time) { get(path).time = +time; },
  };
  return FS;
}

// What the browser keeps between pages: `kept` of IndexedDB, `local` of localStorage, which holds `room` characters.
const browser = (room = 5.2e6) => ({ kept: new Map(), local: new Map(), room, now: 1e12 });

// A page of the game in `b`: its files read from the store. `land` ends the passes to the store sent so far (`fails`: with an
// error), `sync` begins the engine's own, `go` is the page hidden or left; a page not landed loses what it sent.
function open(b) {
  const clock = () => { b.now += 1000; return b.now; };
  const FS = files(clock);
  const sent = [];
  const heard = {};
  const said = [];
  const local = {
    get length() { return b.local.size; },
    key: (i) => [...b.local.keys()][i],
    getItem: (k) => b.local.get(k) ?? null,
    removeItem: (k) => b.local.delete(k),
    setItem(k, v) {
      if (v.length > b.room) throw new Error('QuotaExceededError');
      b.local.set(k, v);
    },
  };
  const db = { transaction() {
    const tr = { ops: [], objectStore: () => tr };
    sent.push(tr);
    return tr;
  } };
  const window = { addEventListener: (what, f) => { heard[what] = f; } };
  const page = {
    window, FS, sent, localStorage: local, setTimeout: () => {}, Uint8Array,
    Date: class extends Date { static now() { return clock(); } },
    console: { log: (t) => said.push(t), warn: (t) => said.push(t) },
    document: { addEventListener() {} },
    GodotFS: { _idbfs: true, _syncing: false, sync() {
      page.GodotFS._syncing = true;
      page.IDBFS.syncfs(page.mount, false, () => { page.GodotFS._syncing = false; });
    } },
    mount: { mountpoint: ROOT },
  };
  // The engine's own parts of the store that the patch leaves as they are.
  const base = {
    DB_STORE_NAME: 'FILE_DATA',
    getDB: (_name, back) => back(null, db),
    getLocalSet: (_mount, back) => back(null, { type: 'local' }),
    getRemoteSet: (_mount, back) => back(null, { type: 'remote' }),
    reconcile(src, _dst, back) {
      if (src.type === 'remote') {
        [...b.kept].sort(([x], [y]) => (x < y ? -1 : 1)).forEach(([path, n]) => FS.all.set(path, { ...n }));
        back(null);
        return;
      }
      const tr = db.transaction();
      b.kept.forEach((_, path) => { if (!FS.all.has(path)) tr.ops.push([path]); });
      FS.all.forEach((n, path) => { if (path.startsWith(`${ROOT}/`)) tr.ops.push([path, { ...n }]); });
      tr.oncomplete = () => back(null);
      tr.onabort = () => back(new Error('aborted'));
    },
    loadLocalEntry: (path, back) => back(null, { ...FS.all.get(path) }),
    storeRemoteEntry: (tr, path, entry) => tr.ops.push([path, entry]),
    removeRemoteEntry: (tr, path) => tr.ops.push([path]),
  };
  page.base = base;
  runInNewContext(`${DRAFT}\nvar IDBFS = Object.assign(base, {${STORE}});\n${SYNC}`, page);
  const land = (fails = false) => {
    for (const tr of sent.splice(0)) {
      if (fails) {
        tr.onabort({ target: { error: new Error('no room') }, preventDefault() {} });
      } else {
        tr.ops.forEach(([path, entry]) => (entry ? b.kept.set(path, entry) : b.kept.delete(path)));
        tr.oncomplete();
      }
    }
  };
  page.IDBFS.cloeverden_track(page.mount);
  let ready = false;
  page.IDBFS.syncfs(page.mount, true, () => { ready = true; });
  land();
  return {
    FS, said, land, ready: () => ready,
    write: (path, text) => FS.writeFile(path, new TextEncoder().encode(text)),
    read: (path) => (FS.all.has(path) ? new TextDecoder().decode(FS.readFile(path)) : null),
    sync: () => page.GodotFS.sync(),
    go: () => heard.pagehide(),
  };
}

// A world saved and in the store, in a browser of `room`.
function played(room) {
  const b = browser(room);
  const p = open(b);
  p.FS.mkdirTree(`${WORLD}/chunks`);
  p.write(`${WORLD}/world.json`, 'one');
  p.write(`${WORLD}/chunks/old`, 'old');
  p.sync();
  p.land();
  return { b, p };
}

{
  const { b, p } = played();
  check(b.kept.has(`${WORLD}/world.json`) && b.local.size === 0, 'a pass that ended leaves no draft');
  p.write(`${WORLD}/world.json`, 'two');
  p.FS.mkdirTree(`${WORLD}/map`);
  const all = Uint8Array.from({ length: 256 }, (_, i) => i);
  p.FS.writeFile(`${WORLD}/chunks/new`, all);
  p.FS.unlink(`${WORLD}/chunks/old`);
  p.go();
  check(b.local.size === 1, 'the page left keeps a draft');
  const q = open(b);
  check(q.ready() && q.read(`${WORLD}/world.json`) === 'two', 'the next page has the file of the page that was left');
  check(q.FS.readFile(`${WORLD}/chunks/new`).join() === all.join(), 'every byte of it');
  check(q.read(`${WORLD}/chunks/old`) === null, 'and what was removed stays so');
  check(b.local.size === 0 && b.kept.has(`${WORLD}/chunks/new`) && !b.kept.has(`${WORLD}/chunks/old`), 'the store has it before the game starts, the draft is gone');
}
{
  const { b, p } = played();
  p.write(`${WORLD}/world.json`, 'two');
  p.sync();
  p.write(`${WORLD}/chunks/new`, 'new');
  p.go();
  const q = open(b);
  check(q.read(`${WORLD}/world.json`) === 'two' && q.read(`${WORLD}/chunks/new`) === 'new', 'a page left with a pass under way loses neither its files nor those after them');
}
{
  const { b, p } = played();
  p.write(`${WORLD}/world.json`, 'two');
  p.sync();
  p.write(`${WORLD}/chunks/new`, 'new');
  p.go();
  p.land();
  check(b.local.size === 1, 'a pass begun before the draft does not take it away');
  p.sync();
  p.land();
  check(b.local.size === 0, 'the one after it does');
}
{
  const { b, p } = played();
  p.write(`${WORLD}/world.json`, 'two');
  p.go();
  p.land(true);
  check(b.local.size === 1, 'a pass that failed leaves the draft');
  p.go();
  check(open(b).read(`${WORLD}/world.json`) === 'two', 'its files are kept again as the page goes');
}
{
  const { b, p } = played();
  p.write(`${WORLD}/world.json`, 'two');
  p.go();
  const other = [...b.local];
  p.land();
  p.write(`${WORLD}/world.json`, 'three');
  p.sync();
  p.land();
  other.forEach(([k, v]) => b.local.set(k, v));
  check(open(b).read(`${WORLD}/world.json`) === 'three', 'an old draft does not write over a newer file');
}
{
  const { b, p } = played();
  p.FS.rename(`${WORLD}/chunks`, `${WORLD}/moved`);
  p.go();
  const q = open(b);
  check(q.read(`${WORLD}/moved/old`) === 'old' && !q.FS.all.has(`${WORLD}/chunks`), 'a folder moved is kept with all in it');
}
{
  const { b, p } = played(3000);
  p.FS.mkdirTree(`${WORLD}/map`);
  p.write(`${WORLD}/map/0_0.bin`, 'm'.repeat(4000));
  p.write(`${WORLD}/world.json`, 'two');
  p.go();
  const q = open(b);
  check(q.read(`${WORLD}/world.json`) === 'two' && q.read(`${WORLD}/map/0_0.bin`) === null, 'the map is left out of a draft that does not fit with it');
  q.write(`${WORLD}/world.json`, 'w'.repeat(4000));
  q.write(`${WORLD}/chunks/new`, 'new');
  q.go();
  check(b.local.size === 0 && q.said.some((t) => t.includes('do not fit')), 'a world that does not fit is not kept in part');
}
{
  const { b } = played();
  b.local.set('cloeverden_draft:0', 'torn');
  const q = open(b);
  check(q.ready() && q.read(`${WORLD}/world.json`) === 'one' && b.local.size === 0, 'a draft that cannot be read is dropped and the game starts');
}
console.log(failed ? `${failed} failed` : 'all passed');
process.exit(failed ? 1 : 0);
