// A long game in the browser, for what grows with the time played: the exported web build walks for half an hour in
// headless Chrome (.github/workflows/nightly.yml, every night on main's newest build). Once a minute it writes down the
// memory the engine and the page hold, the video memory, the objects, and the frames with their freezes; at the end it
// says whether any of them grew, and is red (exit code 1) when they did. How it is played (tools/browser_game.mjs starts
// the game, presses the keys and times the frames):
// - in laps of LAP_MINUTES, a game day each, all the same: round a square of land, with a stop on its last side (STOP),
//   and the last minute standing at the start. Its end finds the same place, the same hour and the same land made and
//   built as a lap before, so what the game holds then is the same too, but for what it never let go of. With a way of
//   its own every lap the memory grew by 20 to 40 MB an hour, no leak: land met for the first time brings its plants,
//   its beasts and its piece of the map (2026-12-22);
// - judged by the laps that end after SETTLE_MINUTES (the shaders, the caches and the pictures of the first lands fill
//   meanwhile): the middle one of the later half against the middle one of the earlier, as growth an hour (MEASURES);
// - the engine's memory is counted block by block (WATCH_MEMORY): by the length of its heap a leak would show only once
//   the hundred megabytes that lie free inside it are used up. The sizes of the blocks that grew name the leak: the
//   engine's physics, two hundred and forty never freed records a second, were found by them (2026-12-22). The video
//   card's buffers are told by their sizes too: a storm's fifty branches lying round the start were found so;
// - the developer mode is on, for its switches (SETTINGS): a day of four minutes, no hunger, cold or beasts, and nothing
//   in the way of the walk;
// - nothing is drawn (NULL_DRAW): what a video card holds beyond the engine's own count, only a device tells.
// Run from the repo root, with playwright-core in node_modules (CHROME_PATH: a Chrome that is not the system's):
//     node tools/long_session.mjs <folder of the web build> [minutes] [folder for the rows, the console, a picture]
import fs from 'node:fs';
import path from 'node:path';
import { openGame } from './browser_game.mjs';

const [dir, asked = '32', out = 'long-session'] = process.argv.slice(2);
const MINUTE = 60000;
// The window of a computer's browser, small: the land built round the player is the same, the picture is cheap.
const VIEWPORT = { width: 480, height: 222 };
// The default picture, by the page's `?quality=` (Settings.use_page_quality).
const QUALITY = 2;
const LAP_MINUTES = 4;
const LAPS = Math.max(1, Math.round(Number(asked) / LAP_MINUTES));
const SETTLE_MINUTES = 10;
// A chunk's side, units: the laps end in the middle of the start's chunk, not at its edge, so the same chunks are built
// round the player every time. NEAR: how near the middle will do, the way of a key's shortest press.
const CHUNK = 8;
const NEAR = 2;
// The first two sides of a lap's square, [key, seconds]: south, then east, farther than the game keeps the land a player
// has left, so all of it is made and built anew every lap. North and west along the start's row bring the player back.
const WAY = [['KeyS', 30], ['KeyD', 30]];
// On the way west the player stands so many units from the start till this second of the lap, as far as the land built
// there stays when they come home (ChunkStreamer's reach and UNLOAD_EXTRA, Session.DROP). Walked past, more or less of it
// was built by how fast the machine happened to be, 20 chunks and 14 MB between two laps on CI; stood by for most of a
// minute, all of it is.
const STOP = 4 * CHUNK;
const STOP_SECONDS = 170;
// A walk's units a second (less where the frames are longer than the game's longest step), and how far from the start a
// lap must come, units: the square's far corner is 163 away, less than half of it is no walk (a window over the game
// takes the keys, say).
const SPEED = 3.84;
const LEAST_OUT = 80;
// A frame whose code took so many ms is a freeze.
const FREEZE = 100;
// The longest waits, seconds: the menu, the world, the shaders' warm-up, and a game that does not answer.
const MENU_MOST = 120;
const WORLD_MOST = 300;
const WARM_MOST = 300;
const ANSWER_MOST = 180;

// The game's settings the session starts with; those under [test] act in the developer mode only. The weather comes and
// goes by itself, but with no wind (wind_strength, WIND_STRENGTHS[1]): one storm breaks fifty branches off the trees round
// the start, 5 MB of the video memory, and they lie there for three days, which are three laps.
const SETTINGS = `[game]

time_speed=4

[test]

noclip=true
no_hunger=true
no_thirst=true
no_illness=true
no_fatigue=true
no_cold=true
no_fall_damage=true
invulnerable=true
animal_attacks=false
wind_strength=1
`;

// The character a new world starts with (ServerList.player_looks): their hair grows no longer. The default's grew a style
// after six days of the game, a new picture, 4 MB.
const PLAYER = `[player]

looks={
"hair": "long"
}
`;

// The columns of a minute's row: [title, value].
const TABLE = [
  ['minute', (row) => row.minute],
  ['units from the start', (row) => row.off.toFixed(0)],
  ['engine, MB', (row) => row.engine.toFixed(1)],
  ['its heap, MB', (row) => row.length.toFixed(0)],
  ['page, MB', (row) => row.page.toFixed(1)],
  ['video, MB', (row) => row.video.toFixed(1)],
  ['its textures, MB', (row) => row.textures.toFixed(1)],
  ['objects', (row) => row.objects],
  ['nodes', (row) => row.nodes],
  ['GL objects', (row) => row.gl],
  ['chunks', (row) => row.chunks],
  ['frames', (row) => row.frames.n],
  ['a frame, ms', (row) => row.frames.mean.toFixed(1)],
  ['the worst, ms', (row) => row.frames.worst.toFixed(0)],
  ['freezes', (row) => row.freezes],
];

// The engine's memory is judged in all and once more without what wavers by megabytes from lap to lap and would hide a leak
// or look like one: the arrays, those of the land's meshes and plants most of all (their room is a power of two, and 24
// bytes stand before it), and the blocks from LARGE on (a table that has filled up is laid out anew twice as long).
const LARGE = 1 << 20;
const isArray = (size) => size >= 512 + 24 && ((size - 24) & (size - 25)) === 0;
const inRecords = ({ sizes }) => Object.entries(sizes).map(([size, n]) => [Number(size), n])
  .reduce((sum, [size, n]) => sum + (size < LARGE && !isArray(size) ? size * n : 0), 0) / 1e6;

// What is judged at the ends of the laps: [title, value, the growth an hour from which the session is red]. The limits are
// one and a half times the most the game without leaks showed in its first fourteen sessions, 2026-12-22 to 2026-12-25,
// or more (docs/testing/CI_PIPELINE.md, «The nightly run»).
const MEASURES = [
  ["the engine's small blocks, arrays left out, MB", inRecords, 10],
  ["the engine's memory in all, MB", (lap) => lap.engine, 40],
  ["the page's own memory, MB", (lap) => lap.page, 8],
  ['the video memory, MB', (lap) => lap.video, 20],
  ['objects', (lap) => lap.objects, 2000],
  ['nodes', (lap) => lap.nodes, 500],
  ['GL objects', (lap) => lap.gl, 3000],
  ["a standing frame's code, ms", (lap) => lap.frames.mean, 20],
  [`freezes a lap (frames over ${FREEZE} ms)`, (lap) => lap.lapFreezes, 25],
];

// Counts what lives in the engine's memory and what the page made on the video card.
const WATCH_MEMORY = () => {
  for (const name of ['instantiate', 'instantiateStreaming']) {
    const real = WebAssembly[name];
    WebAssembly[name] = async (...args) => {
      const made = await real.apply(WebAssembly, args);
      window.engineExports = (made.instance || made).exports;
      return made;
    };
  }
  // Goes over the engine's heap from its first block to its last, as its allocator (dlmalloc) lays them: before a block
  // stands its size, whose low bits tell whether it is in use. `sizes`: how many blocks in use there are of each size.
  window.engineMemory = () => {
    const words = new Uint32Array(window.cloeverden_wasm.buffer);
    let at = window.engineExports.emscripten_stack_get_base() >>> 2;
    let used = 0;
    let blocks = 0;
    const sizes = {};
    for (;;) {
      const size = (words[at + 1] & ~7) >>> 0;
      if (!size) break;
      if (words[at + 1] & 2) {
        used += size;
        blocks += 1;
        sizes[size] = (sizes[size] || 0) + 1;
      }
      at += size >>> 2;
    }
    return { used, blocks, sizes, read: at * 4, length: words.length * 4 };
  };
  const alive = {};
  window.glObjects = alive;
  const gl = WebGL2RenderingContext.prototype;
  for (const kind of ['Buffer', 'Texture', 'VertexArray', 'Framebuffer', 'Program', 'Query']) {
    const [make, drop] = [gl[`create${kind}`], gl[`delete${kind}`]];
    alive[kind] = 0;
    gl[`create${kind}`] = function (...args) { alive[kind] += 1; return make.apply(this, args); };
    gl[`delete${kind}`] = function (it) { if (it) alive[kind] -= 1; return drop.call(this, it); };
  }
  // What each buffer holds, in bytes. `glBuffers`: how many of them there are of each size.
  const held = new Map();
  const bound = {};
  for (const [name, at] of [['bindBuffer', 0], ['bindBufferBase', 1], ['bindBufferRange', 1]]) {
    const real = gl[name];
    gl[name] = function (to, ...rest) { bound[to] = rest[at]; return real.call(this, to, ...rest); };
  }
  const { bufferData, deleteBuffer } = gl;
  gl.bufferData = function (to, what, ...rest) {
    held.set(bound[to], typeof what === 'number' ? what : rest[2] || what.byteLength);
    return bufferData.call(this, to, what, ...rest);
  };
  gl.deleteBuffer = function (it) { held.delete(it); return deleteBuffer.call(this, it); };
  window.glBuffers = () => {
    const sizes = {};
    for (const bytes of held.values()) sizes[bytes] = (sizes[bytes] || 0) + 1;
    return sizes;
  };
};

fs.mkdirSync(out, { recursive: true });
fs.rmSync(path.join(out, 'rows.jsonl'), { force: true });
const game = await openGame(dir, { view: { viewport: VIEWPORT }, scripts: [WATCH_MEMORY] });
const { page, say } = game;
const devtools = await game.context.newCDPSession(page);
// A row a minute, and what went wrong.
const rows = [];
const wrong = [];
let answered = Date.now();

// Puts the settings and the character where the engine keeps the game's files in a browser (IndexedDB), before the game's
// page is opened.
async function writeSettings() {
  const name = fs.readFileSync(path.join(dir, 'index.html'), 'utf8').match(/<title>([^<]*)<\/title>/)[1];
  await page.goto(`${game.url}/blank`);
  await page.evaluate(async ([folder, written]) => {
    const db = await new Promise((done, failed) => {
      const ask = indexedDB.open('/userfs', 21);
      ask.onupgradeneeded = () => ask.result.createObjectStore('FILE_DATA').createIndex('timestamp', 'timestamp', { unique: false });
      ask.onsuccess = () => done(ask.result);
      ask.onerror = () => failed(ask.error);
    });
    const write = db.transaction('FILE_DATA', 'readwrite');
    const files = write.objectStore('FILE_DATA');
    const timestamp = new Date();
    for (const made of ['/userfs/godot', '/userfs/godot/app_userdata', folder]) files.put({ timestamp, mode: 0o40777 }, made);
    for (const [file, text] of written) files.put({ timestamp, mode: 0o100666, contents: new TextEncoder().encode(text) }, `${folder}/${file}`);
    await new Promise((done) => { write.oncomplete = done; });
    db.close();
  }, [`/userfs/godot/app_userdata/${name}`, [['settings.cfg', SETTINGS], ['servers.cfg', PLAYER]]]);
}

// Ten clicks on the sparrow of the main menu, whose place its line tells: the developer mode (docs/systems/ui.md).
async function turnDeveloper(menu) {
  const [, x, y, wide, high] = menu.match(/sparrow \[P: \(([-\d.]+), ([-\d.]+)\), S: \(([-\d.]+), ([-\d.]+)\)/).map(Number);
  for (let i = 0; i < 10; i += 1) {
    await page.mouse.click(x + wide / 2, y + high / 2, { delay: 60 });
    await page.waitForTimeout(120);
  }
  await game.need(/^easter egg: the sparrow blew up/, 10, 'The developer mode');
}

// Writes down what is held now and how the frames went since the last row. The page's garbage is collected first and
// the console the browser's tools keep is thrown away: neither is what the game holds.
async function writeRow(minute) {
  const frames = await game.frames();
  const debug = await game.debug();
  const [x, , z] = (debug.match(/player \(([^)]*)\)/) || ['', ''])[1].split(',').map(Number);
  const held = (what) => Number((debug.match(what) || [])[1] ?? NaN);
  await devtools.send('Runtime.discardConsoleEntries');
  await devtools.send('HeapProfiler.collectGarbage');
  const heap = await devtools.send('Runtime.getHeapUsage');
  const { engine, gl, buffers } = await page.evaluate(() => (
    { engine: window.engineMemory(), gl: window.glObjects, buffers: window.glBuffers() }));
  const row = {
    minute, off: Math.hypot(x - home[0], z - home[1]), x, z,
    engine: engine.used / 1e6, length: engine.length / 1e6, page: (heap.usedSize + heap.embedderHeapUsedSize + heap.backingStorageSize) / 1e6,
    video: held(/video ([\d.]+) MB/), textures: held(/textures ([\d.]+)/), objects: held(/objects (\d+)/),
    nodes: held(/nodes (\d+)/), chunks: held(/chunks (\d+)/), gl: Object.values(gl).reduce((sum, n) => sum + n, 0),
    frames, freezes: frames.over(FREEZE), kinds: gl, blocks: engine.blocks, sizes: engine.sizes, buffers,
  };
  rows.push(row);
  fs.appendFileSync(path.join(out, 'rows.jsonl'), `${JSON.stringify(row)}\n`);
  say(TABLE.map(([title, of]) => `${title} ${of(row)}`).join(' · '));
  answered = Date.now();
  // The frames of this counting are not the game's.
  await game.frames();
}

// Waits till `end` (a time), writing the rows of the minutes that pass.
async function pass(end) {
  while (Date.now() < end) {
    const next = begun + (rows.length + 1) * MINUTE;
    await page.waitForTimeout(Math.max(0, Math.min(end, next) - Date.now()));
    if (Date.now() >= next) await writeRow(rows.length + 1);
  }
}

// Walks to `to` ([x, z]), half of the way left at a time; says whether it was there before `end`.
async function goTo(to, end) {
  while (Date.now() < end) {
    const at = await game.where();
    const off = [to[0] - at[0], to[1] - at[1]];
    const keys = [];
    if (Math.abs(off[0]) > NEAR) keys.push(off[0] > 0 ? 'KeyD' : 'KeyA');
    if (Math.abs(off[1]) > NEAR) keys.push(off[1] > 0 ? 'KeyS' : 'KeyW');
    await game.hold(keys);
    if (keys.length === 0) return true;
    const nearer = Math.min(...off.map(Math.abs).filter((units) => units > NEAR));
    await pass(Math.min(end, Date.now() + nearer / SPEED / 2 * 1000));
  }
  await game.hold([]);
  return false;
}

const middle = (values) => {
  const sorted = [...values].sort((a, b) => a - b);
  return (sorted[Math.floor((sorted.length - 1) / 2)] + sorted[Math.ceil((sorted.length - 1) / 2)]) / 2;
};

// `values` as a line of bars; a difference of `least` or less does not fill their height.
function curve(values, least) {
  const low = Math.min(...values);
  const high = Math.max(...values, low + least);
  return values.map((value) => '▁▂▃▄▅▆▇█'[Math.round((value - low) / (high - low) * 7)]).join('');
}

// The sizes that `kind` of a row (how many there are of each size) holds more of in the `later` laps than in the
// `earlier` ones, the most first.
function grown(kind, earlier, later) {
  const count = (half, size) => middle(half.map((lap) => lap[kind][size] || 0));
  const sizes = new Set([...earlier, ...later].flatMap((lap) => Object.keys(lap[kind])));
  return [...sizes].map((size) => [size, count(later, size) - count(earlier, size)]).filter(([, more]) => more > 0)
    .sort(([a, m], [b, n]) => b * n - a * m).slice(0, 8)
    .map(([size, more]) => `${size} bytes ×${more.toFixed(0)} (${(size * more / 1e6).toFixed(2)} MB)`).join(', ') || 'none';
}

// The session told in Markdown; what grew over its limit goes to what is `wrong`.
function report() {
  // A lap whose end did not find the player back is told in the rows only.
  const laps = rows.filter((row) => row.minute % LAP_MINUTES === 0 && row.off < CHUNK / 2).map((row) => ({
    ...row, lapFreezes: rows.slice(row.minute - LAP_MINUTES, row.minute).reduce((sum, { freezes }) => sum + freezes, 0),
  }));
  const settled = laps.filter((lap) => lap.minute > SETTLE_MINUTES);
  const half = Math.floor(settled.length / 2);
  const [earlier, later] = [settled.slice(0, half), settled.slice(settled.length - half)];
  const table = [];
  if (half > 0) {
    const minutes = (some) => some.map((lap) => lap.minute).join(', ');
    const hours = (middle(later.map((lap) => lap.minute)) - middle(earlier.map((lap) => lap.minute))) / 60;
    table.push(`| | minutes ${minutes(earlier)} | minutes ${minutes(later)} | grows an hour | red from | every lap |`, '|---|--:|--:|--:|--:|---|');
    for (const [title, of, most] of MEASURES) {
      const [before, after] = [earlier, later].map((some) => middle(some.map(of)));
      const growth = (after - before) / hours;
      const told = `${growth < 0 ? '−' : '+'}${Math.abs(growth).toFixed(1)}`;
      // Not a number: the game's line of F3 (Main.print_debug) tells it no more.
      const over = !(growth < most);
      if (over) wrong.push(Number.isNaN(growth) ? `${title}: the game did not tell` : `${title}: ${told} an hour`);
      table.push(`| ${title} | ${before.toFixed(1)} | ${after.toFixed(1)} | ${over ? `**${told}**` : told} | ${most} | ${curve(laps.map(of), most * hours)} |`);
    }
    table.push('', `The sizes of the engine's blocks that grew the most: ${grown('sizes', earlier, later)}.`,
      '', `The sizes of the video card's buffers that grew the most: ${grown('buffers', earlier, later)}.`);
  } else table.push(`Too short to say what grows: that takes two laps after the first ${SETTLE_MINUTES} minutes.`);
  const every = [TABLE.map(([title]) => title), TABLE.map(() => '--:'), ...rows.map((row) => TABLE.map(([, of]) => of(row)))];
  return [
    `## ${rows.length} minutes of the game in a browser: ${wrong.length ? 'something is wrong' : 'nothing grows'}`, '',
    ...wrong.map((what) => `- **${what}**`), '', ...table, '',
    '<details><summary>Every minute</summary>', '', ...every.map((cells) => `| ${cells.join(' | ')} |`), '', '</details>', '', '',
  ].join('\n');
}

// Ends the session with the verdict on what there is of it, `problem` what cut it short.
let ended = false;
async function end(problem) {
  if (ended) return;
  ended = true;
  if (problem) wrong.push(problem);
  for (const [at, text] of game.errors().slice(0, 10)) wrong.push(`at ${at.toFixed(0)} s: ${text.slice(0, 300)}`);
  const told = report();
  console.log(told);
  if (process.env.GITHUB_STEP_SUMMARY) fs.appendFileSync(process.env.GITHUB_STEP_SUMMARY, told);
  if (process.env.GITHUB_ACTIONS) for (const what of wrong) console.log(`::error title=A long game in the browser::${what}`);
  fs.writeFileSync(path.join(out, 'console.log'), game.log.map(([at, text]) => `${at.toFixed(1)} ${text}\n`).join(''));
  await page.screenshot({ path: path.join(out, 'end.png'), timeout: 10000 }).catch(() => {});
  await game.finish(wrong.length ? 1 : 0);
}
page.on('crash', () => end('the page crashed: out of memory?'));
setInterval(() => { if (Date.now() - answered > ANSWER_MOST * 1000) end(`the game has not answered for ${ANSWER_MOST} s`); }, 5000);

// The middle of the start's chunk, [x, z], and the time the first lap began.
let home;
let begun;
try {
  await writeSettings();
  await page.goto(`${game.url}/index.html?quality=${QUALITY}`);
  const [, menu] = await game.need(/^main menu shown/, MENU_MOST, 'The main menu');
  await turnDeveloper(menu);
  answered = Date.now() + (WORLD_MOST + WARM_MOST) * 1000;
  await game.enterWorld(3, { world: WORLD_MOST, warm: WARM_MOST });
  home = (await game.where()).map((units) => (Math.floor(units / CHUNK) + 0.5) * CHUNK);
  await game.frames();
  begun = Date.now();
  answered = begun;
  for (let lap = 0; lap < LAPS; lap += 1) {
    const from = begun + lap * LAP_MINUTES * MINUTE;
    let until = from;
    for (const [key, seconds] of WAY) {
      await game.hold([key]);
      until += seconds * 1000;
      await pass(until);
    }
    const [x, z] = await game.where();
    const far = Math.hypot(x - home[0], z - home[1]);
    if (far < LEAST_OUT) wrong.push(`lap ${lap + 1} went ${far.toFixed(0)} units out: that is no walk (a window over the game?)`);
    const done = from + LAP_MINUTES * MINUTE;
    await goTo([x, home[1]], done);
    await goTo([home[0] + STOP, home[1]], done);
    await pass(from + STOP_SECONDS * 1000);
    if (!await goTo(home, done)) wrong.push(`lap ${lap + 1} did not come home`);
    await pass(done);
  }
  await end();
} catch (error) {
  await end(`the session broke off: ${error.message.split('\n')[0]}`);
}
