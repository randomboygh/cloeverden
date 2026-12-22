// Starts an exported web build in headless Chrome as a weak phone would, walks two minutes in it and prints what that
// cost, a line `PERF <name> <number>` each: tools/perf_compare.py --browser sets a pull request's build against main's
// by them (the CI job `phone`; the user's pick 2026-12-22, decision 241). What the numbers are and are not:
// - the processor is slowed RATE times by Chrome itself, as its developer tools do it; the window is a phone's and the
//   browser says it is an Android one, so the game goes the phone's ways, and having no worker threads in a browser it
//   makes the land, its meshes and the saves in the frames;
// - nothing is drawn but the copies of pictures (NULL_DRAW): Chrome here draws on the processor, 150-300 ms a frame
//   whatever the game does, and at four frames a second a walk passes no new land. Up to the draw calls all is done as
//   on a phone; the calls and the vertices they ask for are counted. What a GPU takes, only a phone tells (the
//   benchmark, docs/systems/logs.md «Benchmark»);
// - a frame is the game's code in it (the time inside the browser's animation frame), not the frames a second; standing,
//   the middle one, what runs every frame (a few frames that finish a far chunk moved the average by a fifth), walking,
//   the average, with the land made and built on the way;
// - CI's machines slowed down so are slower than the phones the game is played on (2026-12-22: the menu after 34 or 57 s,
//   by the kind of machine, the world 66 or 125 s later; the owner's Xiaomi takes 10 and 14): the numbers are for setting
//   two builds side by side on one machine.
// Run from the repo root, with playwright-core in node_modules (CHROME_PATH: a Chrome that is not the system's):
//     node tools/perf_browser.mjs <folder of the web build> [seconds of walking]
import { chromium } from 'playwright-core';
import fs from 'node:fs';
import http from 'node:http';
import path from 'node:path';

const [dir, walkSeconds = '120'] = process.argv.slice(2);
const RATE = 4;
// A phone held level, in CSS pixels, a third of its real ones: the interface is laid out as there.
const VIEWPORT = { width: 480, height: 222 };
const PHONE = 'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36';
// «Высокое», what «Авто» starts a phone with: every effect's code runs.
const QUALITY = 2;
// The longest waits, seconds: to the menu, to the world, for its shaders, for the controls card.
const MENU_MOST = 300;
const WORLD_MOST = 600;
const WARM_MOST = 300;
const CARD_MOST = 15;
const STAND_SECONDS = 15;
// The walk looks where it is every so many seconds; stopped, it steps aside for a while; off its line by more units
// than this it comes back to it.
const LOOK_SECONDS = 1.5;
const ASIDE_SECONDS = 2.5;
const STOPPED_UNITS = 3;
const LINE_UNITS = 4;
// A walk goes a unit a second here (0.05 s of game a frame, some ten frames a second). Slower than this it was no walk:
// a window over the game takes the keys, say, and the frames told would be of standing.
const LEAST_UNITS_A_SECOND = 0.25;

// Counts the draw calls and their vertices and asks the driver for none, but for the small plain ones (a rectangle: a
// picture copied, which the game may read back, as the models made of a picture's pixels are).
const NULL_DRAW = () => {
  const count = { calls: 0, vertices: 0 };
  window.perfDraws = count;
  const skip = (name, vertices, instances) => {
    const draw = WebGL2RenderingContext.prototype[name];
    WebGL2RenderingContext.prototype[name] = function (...args) {
      count.calls += 1;
      count.vertices += args[vertices] * (instances === undefined ? 1 : args[instances]);
      if (instances !== undefined || args[vertices] > 6) args[vertices] = 0;
      return draw.apply(this, args);
    };
  };
  skip('drawArrays', 2);
  skip('drawElements', 1);
  skip('drawRangeElements', 3);
  skip('drawArraysInstanced', 2, 3);
  skip('drawElementsInstanced', 1, 4);
};

// Times what the page does in each animation frame: the engine's frame.
const TIME_FRAMES = () => {
  const request = window.requestAnimationFrame;
  window.perfFrames = [];
  window.requestAnimationFrame = (step) => request.call(window, (at) => {
    const from = performance.now();
    step(at);
    window.perfFrames.push(performance.now() - from);
  });
};

const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' };
const server = http.createServer((ask, answer) => {
  const file = path.join(dir, decodeURIComponent(ask.url.split('?')[0]));
  if (!fs.existsSync(file) || fs.statSync(file).isDirectory()) {
    answer.writeHead(404);
    answer.end();
    return;
  }
  answer.writeHead(200, {
    'Content-Type': TYPES[path.extname(file)] || 'application/octet-stream', 'Content-Length': fs.statSync(file).size,
  });
  fs.createReadStream(file).pipe(answer);
});
await new Promise((ready) => server.listen(0, ready));

const browser = await chromium.launch({
  executablePath: process.env.CHROME_PATH || '/usr/bin/google-chrome',
  args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'],
});
const context = await browser.newContext({ viewport: VIEWPORT, isMobile: true, hasTouch: true, userAgent: PHONE });
const page = await context.newPage();
await page.addInitScript(TIME_FRAMES);
await page.addInitScript(NULL_DRAW);
const started = Date.now();
const seconds = () => (Date.now() - started) / 1000;
// The console's lines with the second they came at.
const log = [];
page.on('console', (m) => { log.push([seconds(), m.text()]); if (process.env.PERF_TELL) console.log(`  ${seconds().toFixed(1)} ${m.text().slice(0, 300)}`); });
page.on('pageerror', (e) => log.push([seconds(), `SCRIPT ERROR (page): ${e.message}`]));

const say = (text) => console.log(`${seconds().toFixed(1)} ${text}`);
const out = (name, value) => console.log(`PERF ${name} ${value.toFixed(2)}`);

async function finish(code) {
  if (code !== 0) console.log(`The browser's last lines:\n${log.slice(-40).map(([at, text]) => `${at.toFixed(1)} ${text.slice(0, 400)}`).join('\n')}`);
  await browser.close();
  server.close();
  process.exit(code);
}

// The first line `like` this from the `from`th on, null when none came in `most` seconds.
async function line(like, most, from = 0) {
  const end = Date.now() + most * 1000;
  for (;;) {
    const found = log.slice(from).find(([, text]) => like.test(text));
    if (found || Date.now() > end) return found || null;
    await page.waitForTimeout(50);
  }
}

async function need(like, most, what) {
  const found = await line(like, most);
  if (!found) {
    console.log(`${what} did not come within ${most} s`);
    await finish(1);
  }
  return found;
}

// Presses Enter till a line `like` this shows: the menu may lose a press as it opens a page.
async function enter(like, what) {
  for (let i = 0; i < 20; i += 1) {
    const from = log.length;
    await page.keyboard.press('Enter', { delay: 100 });
    if (await line(like, 2 * RATE, from)) return;
  }
  console.log(`${what} did not come after 20 presses of Enter`);
  await finish(1);
}

// What `act` cost: the frames of the page meanwhile (sorted, ms) and the draw calls and vertices asked for a frame.
async function measure(act) {
  const take = () => page.evaluate(() => {
    const got = { frames: window.perfFrames, ...window.perfDraws };
    window.perfFrames = [];
    return got;
  });
  const before = await take();
  await act();
  const after = await take();
  const frames = after.frames.sort((a, b) => a - b);
  const n = Math.max(1, frames.length);
  return {
    n: frames.length,
    mean: frames.reduce((sum, ms) => sum + ms, 0) / n,
    middle: frames[Math.floor(n / 2)] || 0,
    p95: frames[Math.floor(n * 0.95)] || 0,
    calls: (after.calls - before.calls) / n,
    vertices: (after.vertices - before.vertices) / n,
  };
}

const told = (m) => `${m.n} frames, ${m.mean.toFixed(1)} ms a frame (middle ${m.middle.toFixed(1)}, 95th percentile ${m.p95.toFixed(1)}), ${m.calls.toFixed(0)} calls, ${(m.vertices / 1000).toFixed(0)}k vertices`;

// Where the player is, [x, z] in units: the line F3 prints as the statistics open; they are closed again.
async function where() {
  const from = log.length;
  await page.keyboard.press('F3');
  const found = await line(/^debug: .*player \(/, 20, from);
  await page.keyboard.press('F3');
  const at = found && found[1].match(/player \(([^)]*)\)/)[1].split(',').map(Number);
  return at ? [at[0], at[2]] : null;
}

// Walks east for `most` seconds along the line of the start, round what stops the player; the units walked.
async function walk(most) {
  let held = [];
  const hold = async (keys) => {
    for (const key of held.filter((k) => !keys.includes(k))) await page.keyboard.up(key);
    for (const key of keys.filter((k) => !held.includes(k))) await page.keyboard.down(key);
    held = keys;
  };
  const start = await where();
  const end = Date.now() + most * 1000;
  let last = start;
  let walked = 0;
  let side = 'KeyW';
  let aside = 0;
  await hold(['KeyD']);
  while (start && Date.now() < end) {
    await page.waitForTimeout(LOOK_SECONDS * 1000);
    const at = (await where()) || last;
    const moved = Math.hypot(at[0] - last[0], at[1] - last[1]);
    walked += moved;
    last = at;
    if (Date.now() < aside) continue;
    const off = at[1] - start[1];
    if (moved < STOPPED_UNITS) {
      side = side === 'KeyW' ? 'KeyS' : 'KeyW';
      aside = Date.now() + ASIDE_SECONDS * 1000;
      await hold([side]);
    } else {
      await hold(Math.abs(off) > LINE_UNITS ? ['KeyD', off > 0 ? 'KeyW' : 'KeyS'] : ['KeyD']);
    }
  }
  await hold([]);
  return walked;
}

const devtools = await context.newCDPSession(page);
await devtools.send('Emulation.setCPUThrottlingRate', { rate: RATE });
await page.goto(`http://localhost:${server.address().port}/index.html?quality=${QUALITY}`);
await need(/^main menu shown/, MENU_MOST, 'The main menu');
say('the main menu is shown');
await enter(/^menu page single/, 'The page «Одиночная игра»');
await enter(/^world \d+ /, 'The world');
// The game's own times of its start (StartTimes.line), the world's from the moment it was asked for.
const [, load] = await need(/^Loading, s: .*to menu/, WORLD_MOST, 'The world');
say(load);
const [, warm] = await need(/^Warm-up: /, WARM_MOST, 'The end of the shaders\' warm-up');
await need(/^main menu closed/, WARM_MOST, 'The game');
say(warm);
// A fresh player is shown the controls card first: read, it is gone. A build from before the card has none; both stand as
// long before they are measured.
const entered = Date.now();
if (await line(/^controls card takes taps/, CARD_MOST)) {
  await page.keyboard.press('Enter', { delay: 100 });
  await need(/^controls card closed/, CARD_MOST, 'The game after the controls card');
}
await page.waitForTimeout(Math.max(5000, (CARD_MOST + 5) * 1000 - (Date.now() - entered)));
const stand = await measure(() => page.waitForTimeout(STAND_SECONDS * 1000));
say(`standing: ${told(stand)}`);
let walked = 0;
const going = await measure(async () => { walked = await walk(Number(walkSeconds)); });
say(`walking: ${told(going)}, ${walked.toFixed(0)} units`);
if (walked < LEAST_UNITS_A_SECOND * Number(walkSeconds)) {
  console.log(`the player went ${walked.toFixed(0)} units in ${walkSeconds} s: that is no walk (a window over the game?)`);
  await finish(1);
}

const time = (what) => Number((load.match(what) || [0, 0])[1]);
const built = warm.match(/browser built (\d+) programs, ([\d.]+) s of it in WebGL/) || [];
const errors = log.filter(([, text]) => /SCRIPT ERROR|GL_INVALID_OPERATION/.test(text));
for (const [at, text] of errors.slice(0, 10)) console.log(`${at.toFixed(1)} ${text.slice(0, 400)}`);
out('to the menu, s', time(/to menu ([\d.]+) s/));
out('scripts compiled, s', time(/scripts ([\d.]+)/));
// The page's opening to the world, the wait in the menu left out: what the menu does not load comes with the world.
out('to the world in all, s', time(/to menu ([\d.]+) s/) + time(/world ([\d.]+) \(/));
out('programs of the warm-up', Number(built[1] || 0));
out('warm-up in WebGL, s', Number(built[2] || 0));
out('standing, ms a frame', stand.middle);
out('standing, draw calls', stand.calls);
out('standing, thousand vertices', stand.vertices / 1000);
out('walking, ms a frame', going.mean);
out('walking, ms a frame p95', going.p95);
out('walking, units', walked);
out('script errors', errors.length);
await finish(0);
