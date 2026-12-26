// The shader programs a player's first start asks for, put beside the web build: their texts go into
// `programs-<hash>.json`, and its name into the page, which has the browser build them while the game is downloaded
// (tools/web_texts.js, tools/web_programs.js). A later start does without the file: the browser keeps what the last one
// asked for.
//
// The exported build is played for it in headless Chrome, from an empty browser to its first world, twice side by side:
// with the default picture and with the lightest one, whose programs are others (the shadows off). WebGL builds and draws
// nothing there (PAPER): which programs the engine asks for does not hang on it, and a start takes 20 s, not 45. Their texts
// are the same on every device: Mesa's GL, SwiftShader, a phone's page and a computer's asked for the same 87 (2026-12-26).
//
// After the export and its patches (web_patch.py, web_cache.py), from the repo's root:
//     node tools/first_programs.mjs [build/web]
// Needs playwright-core in node_modules (CHROME_PATH: a Chrome that is not the system's).
import { createHash } from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { gzipSync } from 'node:zlib';

// The pictures, by what the page's address says of them (Settings.use_page_quality): none, as a new player's, and the lightest.
const PICTURES = ['', '?quality=0'];
// A start of fewer programs was none: the interface's alone are some twenty.
const FEWEST = 40;
// The longest waits, seconds: the menu, the world, the end of its warm-up, what the page keeps.
const MOST = { menu: 120, world: 180, warm: 60, kept: 60 };
// How the page is told the file's name (tools/web_patch.py puts it in with none).
const NAME = /window\.cloeverden_first='[^']*'/g;
const PHONE = 'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36';

// A WebGL that says yes to every program and never builds or draws with one.
const PAPER = () => {
  const p = WebGL2RenderingContext.prototype;
  const nothing = () => {};
  ['compileShader', 'linkProgram', 'useProgram', 'uniformBlockBinding', 'drawArrays', 'drawElements', 'drawRangeElements', 'drawArraysInstanced', 'drawElementsInstanced']
    .forEach((name) => { p[name] = nothing; });
  p.getShaderParameter = () => true;
  const COUNTS = [p.ACTIVE_UNIFORMS, p.ACTIVE_ATTRIBUTES, p.ACTIVE_UNIFORM_BLOCKS];
  p.getProgramParameter = (program, what) => (COUNTS.includes(what) ? 0 : true);
  p.getUniformLocation = () => null;
  p.getUniformBlockIndex = () => p.INVALID_INDEX;
};

// The file: every line of the programs' texts once, and of each program what tools/web_texts.js reads: the numbers of its
// fragment shader's lines and of its vertex shader's, how many of them are the first one's (`first`), and how often a start
// with each of the pictures asks for it (`times`). `sets` are the pictures' programs, each {id, scene, depth, times, texts}.
// The same programs make the same file, in whatever order they were asked for: its name changes only when they do.
export function pack(sets) {
  const all = new Map();
  sets.forEach((programs, i) => programs.filter((one) => one.times > 0).forEach((one) => {
    if (!all.has(one.id)) all.set(one.id, { ...one, times: sets.map(() => 0) });
    all.get(one.id).times[i] = one.times;
  }));
  const lines = new Map();
  const number = (line) => {
    if (!lines.has(line)) lines.set(line, lines.size);
    return lines.get(line);
  };
  const rows = [...all.keys()].sort().map((id) => {
    const { scene, depth, times, texts } = all.get(id);
    const [first, second] = texts.map((text) => text.split('\n').map(number));
    return { id, scene, depth, times, chars: texts[0].length + texts[1].length, first: first.length, numbers: [...first, ...second] };
  });
  return JSON.stringify({ lines: [...lines.keys()].join('\n'), rows });
}

// What a first start of the build in `dir` asks for, up to its first world.
async function play(dir, picture) {
  const { openGame } = await import('./browser_game.mjs');
  const game = await openGame(dir, { view: { viewport: { width: 400, height: 720 }, isMobile: true, hasTouch: true, userAgent: PHONE }, scripts: [PAPER] });
  await game.page.goto(`${game.url}/index.html${picture}`);
  await game.need(/^main menu shown/, MOST.menu, 'The main menu');
  await game.enterWorld(6, MOST);
  // The page keeps them for the next start: by then all are there.
  await game.page.waitForFunction(() => window.cloeverden_texts.written > 0, null, { timeout: MOST.kept * 1000 });
  const programs = await game.page.evaluate(() => new Promise((done) => {
    window.cloeverden_texts.read((all) => done(all.map((one) => (
      { id: one.id, scene: one.scene, depth: one.depth, times: one.times, texts: [one.text(0), one.text(1)] }))));
  }));
  game.say(`${programs.length} programs${picture && ` with ${picture}`}`);
  if (programs.length < FEWEST) await game.finish(1);
  await game.browser.close();
  return programs;
}

async function main(dir) {
  const page = path.join(dir, 'index.html');
  const html = fs.readFileSync(page, 'utf8');
  if ((html.match(NAME) || []).length !== 1) throw new Error(`${page} has no place for the name of the programs' file: was tools/web_patch.py run?`);
  const named = (name) => fs.writeFileSync(page, html.replace(NAME, `window.cloeverden_first='${name}'`));
  // Without a file of an earlier run: the page would take its programs, asked for or not.
  named('');
  fs.readdirSync(dir).filter((name) => /^programs-\w+\.json$/.test(name)).forEach((name) => fs.rmSync(path.join(dir, name)));
  const sets = await Promise.all(PICTURES.map((picture) => play(dir, picture)));
  const text = pack(sets);
  const name = `programs-${createHash('sha256').update(text).digest('hex').slice(0, 12)}.json`;
  fs.writeFileSync(path.join(dir, name), text);
  named(name);
  const mb = (bytes) => (bytes / 1e6).toFixed(2);
  console.log(`${name}: ${JSON.parse(text).rows.length} programs, ${mb(Buffer.byteLength(text))} MB, ${mb(gzipSync(text).length)} as it is sent`);
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  await main(process.argv[2] || 'build/web');
  process.exit(0);
}
