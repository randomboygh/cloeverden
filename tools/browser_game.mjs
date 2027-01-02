// The exported web build in headless Chrome, played by the keyboard: what tools/perf_browser.mjs (the CI job `phone`)
// and tools/long_session.mjs (the nightly long session) share. `openGame(<folder of the web build>, …)` serves the
// folder and opens a page for it; its members wait for the console's lines, press the keys, walk and time the frames.
// Nothing is drawn but the copies of pictures (NULL_DRAW): Chrome here draws on the processor, 150-300 ms a frame
// whatever the game does, and at four frames a second a walk passes no new land. Up to the draw calls all is done as on
// a phone; the calls and the vertices they ask for are counted.
// Needs playwright-core in node_modules (CHROME_PATH: a Chrome that is not the system's).
import { chromium } from 'playwright-core';
import fs from 'node:fs';
import http from 'node:http';
import path from 'node:path';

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

// Serves the files of `dir` on a free port of this machine; an empty page at /blank (for what must be there before the game).
async function serve(dir) {
  const server = http.createServer((ask, answer) => {
    const name = decodeURIComponent(ask.url.split('?')[0]);
    const file = path.join(dir, name);
    if (name === '/blank') {
      answer.writeHead(200, { 'Content-Type': 'text/html' });
      answer.end('<!doctype html>');
      return;
    }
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
  return server;
}

// The build in `dir` in a page of its own, not gone to yet: `view` are the page's options (Playwright's newContext),
// `args` more of Chrome's, `scripts` functions run in the page before the game's own.
export async function openGame(dir, { view, args = [], scripts = [] }) {
  const server = await serve(dir);
  const browser = await chromium.launch({
    executablePath: process.env.CHROME_PATH || '/usr/bin/google-chrome',
    args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', ...args],
  });
  const context = await browser.newContext(view);
  const page = await context.newPage();
  for (const script of [TIME_FRAMES, NULL_DRAW, ...scripts]) await page.addInitScript(script);
  const started = Date.now();
  const seconds = () => (Date.now() - started) / 1000;
  // The console's lines with the second they came at.
  const log = [];
  page.on('console', (m) => { log.push([seconds(), m.text()]); if (process.env.PERF_TELL) console.log(`  ${seconds().toFixed(1)} ${m.text().slice(0, 300)}`); });
  page.on('pageerror', (e) => log.push([seconds(), `SCRIPT ERROR (page): ${e.message}`]));
  const say = (text) => console.log(`${seconds().toFixed(1)} ${text}`);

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

  // Presses Enter till a world begins, `wait` seconds a press: the menu may lose one as it opens a page. A new player makes a
  // character («Персонаж») and a world («Мир») on the way; a build of before had the page «Одиночная игра» there.
  async function enter(wait) {
    for (let i = 0; i < 20; i += 1) {
      const from = log.length;
      await page.keyboard.press('Enter', { delay: 100 });
      const next = await line(/^(menu page single|characters shown|world setup shown|world \d+ )/, wait, from);
      if (next && /^world \d+ /.test(next[1])) return;
    }
    console.log('The world did not come after 20 presses of Enter');
    await finish(1);
  }

  // From the main menu into the world: the game's own times of its start (StartTimes.line), the world's from the
  // moment it was asked for, and what its shaders took («Warm-up: …»). `most`: the longest waits, seconds.
  async function enterWorld(wait, most) {
    await enter(wait);
    const [, load] = await need(/^Loading, s: .*to menu/, most.world, 'The world');
    say(load);
    const [, warm] = await need(/^Warm-up: /, most.warm, 'The end of the shaders\' warm-up');
    await need(/^main menu closed/, most.warm, 'The game');
    say(warm);
    return { load, warm };
  }

  // The line F3 prints as the statistics open (Main.print_debug), "" when none came; they are closed again.
  async function debug() {
    const from = log.length;
    await page.keyboard.press('F3');
    const found = await line(/^debug: .*player \(/, 20, from);
    await page.keyboard.press('F3');
    return found ? found[1] : '';
  }

  // Where the player is, [x, z] in units; null when the game did not say.
  async function where() {
    const at = (await debug()).match(/player \(([^)]*)\)/);
    const [x, , z] = at ? at[1].split(',').map(Number) : [];
    return at ? [x, z] : null;
  }

  // Holds `keys` down, letting go of the ones held before.
  let held = [];
  async function hold(keys) {
    for (const key of held.filter((k) => !keys.includes(k))) await page.keyboard.up(key);
    for (const key of keys.filter((k) => !held.includes(k))) await page.keyboard.down(key);
    held = keys;
  }

  // The frames of the page since the last call (sorted, ms) and the draw calls and vertices asked for a frame.
  let drawn = { calls: 0, vertices: 0 };
  async function frames() {
    const got = await page.evaluate(() => {
      const taken = { frames: window.perfFrames, calls: window.perfDraws.calls, vertices: window.perfDraws.vertices };
      window.perfFrames = [];
      return taken;
    });
    const sorted = got.frames.sort((a, b) => a - b);
    const n = Math.max(1, sorted.length);
    const stats = {
      n: sorted.length,
      mean: sorted.reduce((sum, ms) => sum + ms, 0) / n,
      middle: sorted[Math.floor(n / 2)] || 0,
      p95: sorted[Math.floor(n * 0.95)] || 0,
      worst: sorted[sorted.length - 1] || 0,
      over: (ms) => sorted.filter((t) => t > ms).length,
      calls: (got.calls - drawn.calls) / n,
      vertices: (got.vertices - drawn.vertices) / n,
    };
    drawn = got;
    return stats;
  }

  return {
    page, context, browser, log, say, seconds, finish, line, need, enterWorld, debug, where, hold, frames,
    url: `http://localhost:${server.address().port}`,
    errors: () => log.filter(([, text]) => /SCRIPT ERROR|GL_INVALID_OPERATION/.test(text)),
  };
}
