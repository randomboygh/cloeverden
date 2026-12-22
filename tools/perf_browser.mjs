// Starts an exported web build in headless Chrome as a weak phone would, walks two minutes in it and prints what that
// cost, a line `PERF <name> <number>` each: tools/perf_compare.py --browser sets a pull request's build against main's
// by them (the CI job `phone`; the user's pick 2026-12-22, decision 241). What the numbers are and are not:
// - the processor is slowed RATE times by Chrome itself, as its developer tools do it; the window is a phone's and the
//   browser says it is an Android one, so the game goes the phone's ways, and having no worker threads in a browser it
//   makes the land, its meshes and the saves in the frames;
// - nothing is drawn (tools/browser_game.mjs, NULL_DRAW): what a GPU takes, only a phone tells (the benchmark,
//   docs/systems/logs.md «Benchmark»);
// - a frame is the game's code in it (the time inside the browser's animation frame), not the frames a second; standing,
//   the middle one, what runs every frame (a few frames that finish a far chunk moved the average by a fifth), walking,
//   the average, with the land made and built on the way;
// - CI's machines slowed down so are slower than the phones the game is played on (2026-12-22: the menu after 34 or 57 s,
//   by the kind of machine, the world 66 or 125 s later; the owner's Xiaomi takes 10 and 14): the numbers are for setting
//   two builds side by side on one machine.
// Run from the repo root, with playwright-core in node_modules (CHROME_PATH: a Chrome that is not the system's):
//     node tools/perf_browser.mjs <folder of the web build> [seconds of walking]
import { openGame } from './browser_game.mjs';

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

const game = await openGame(dir, { view: { viewport: VIEWPORT, isMobile: true, hasTouch: true, userAgent: PHONE } });
const { page, say, line, need, where, hold, frames, finish } = game;
const out = (name, value) => console.log(`PERF ${name} ${value.toFixed(2)}`);
const told = (m) => `${m.n} frames, ${m.mean.toFixed(1)} ms a frame (middle ${m.middle.toFixed(1)}, 95th percentile ${m.p95.toFixed(1)}), ${m.calls.toFixed(0)} calls, ${(m.vertices / 1000).toFixed(0)}k vertices`;

// Walks east for `most` seconds along the line of the start, round what stops the player; the units walked.
async function walk(most) {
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

const devtools = await game.context.newCDPSession(page);
await devtools.send('Emulation.setCPUThrottlingRate', { rate: RATE });
await page.goto(`${game.url}/index.html?quality=${QUALITY}`);
await need(/^main menu shown/, MENU_MOST, 'The main menu');
say('the main menu is shown');
const { load, warm } = await game.enterWorld(2 * RATE, { world: WORLD_MOST, warm: WARM_MOST });
// A fresh player is shown the controls card first: read, it is gone. A build from before the card has none; both stand as
// long before they are measured.
const entered = Date.now();
if (await line(/^controls card takes taps/, CARD_MOST)) {
  await page.keyboard.press('Enter', { delay: 100 });
  await need(/^controls card closed/, CARD_MOST, 'The game after the controls card');
}
await page.waitForTimeout(Math.max(5000, (CARD_MOST + 5) * 1000 - (Date.now() - entered)));
await frames();
await page.waitForTimeout(STAND_SECONDS * 1000);
const stand = await frames();
say(`standing: ${told(stand)}`);
await frames();
const walked = await walk(Number(walkSeconds));
const going = await frames();
say(`walking: ${told(going)}, ${walked.toFixed(0)} units`);
if (walked < LEAST_UNITS_A_SECOND * Number(walkSeconds)) {
  console.log(`the player went ${walked.toFixed(0)} units in ${walkSeconds} s: that is no walk (a window over the game?)`);
  await finish(1);
}

const time = (what) => Number((load.match(what) || [0, 0])[1]);
const built = warm.match(/browser built (\d+) programs, ([\d.]+) s of it in WebGL/) || [];
const errors = game.errors();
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
