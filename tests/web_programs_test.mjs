// The page's scripts that decide which of the engine's shader programs the browser builds, and when
// (tools/web_programs.js), and keep the last start's or take the build's (tools/web_texts.js, tools/first_programs.mjs), with
// a stand-in for WebGL that builds a program in as many turns as it is told. The engine and the lines tools/web_patch.py puts into its index.js are played here as they
// are there. A second, no browser (the lint job): node tests/web_programs_test.mjs
import { readFileSync } from 'node:fs';
import { runInNewContext } from 'node:vm';
import { pack } from '../tools/first_programs.mjs';

const SCRIPTS = ['web_texts.js', 'web_programs.js'].map((name) => readFileSync(new URL(`../tools/${name}`, import.meta.url), 'utf8'));
let failed = 0;
const check = (ok, what) => {
  console.log(`${ok ? 'ok' : 'FAIL'}: ${what}`);
  if (!ok) failed++;
};

// The name of the program a shader's text is of (`make`), with a star where the page made it, not the engine.
const named = (sh) => sh.name || `${/^\/\/ (\S+)/m.exec(sh.text)[1]}*`;

// As much of the browser's store of objects as web_texts.js asks for: `kept` is what is in it, `later` calls back in a turn.
const objects = (kept, later) => ({
  open() {
    const ask = {};
    const store = {
      get(key) {
        const got = {};
        later(() => {
          got.result = structuredClone(kept[key]);
          got.onsuccess();
        });
        return got;
      },
      put(value, key) {
        const done = {};
        later(() => {
          kept[key] = structuredClone(value);
          done.onsuccess();
        });
        return done;
      },
    };
    later(() => {
      ask.result = { createObjectStore: () => { kept.there = true; }, transaction: () => ({ objectStore: () => store }), close() {} };
      if (!kept.there) ask.onupgradeneeded();
      ask.onsuccess();
    });
    return ask;
  },
});

// A page with the scripts in it: `gl`, whose graphics process builds a program in `turns` turns of the page's timers, one
// after another, `log`, what reached WebGL, and `sources`, the texts compiled. `store` and `kept` are what the browser keeps between two pages (the
// marks, the last start's programs), `today` the date, `slow` the ms that go by each time the page asks for the time. `first` is
// the name of the programs' file of the build, `files` what the site has, `fetched` what the page asked it for.
function open({ search = '', turns = 1, parallel = false, faulty = () => false, store = {}, kept = {}, today = 1e12, slow = 0, first = '', files = {} } = {}) {
  const log = [];
  const fetched = [];
  const sources = [];
  const errors = [];
  let now = 1000;
  let timers = [];
  let frames = [];
  const under_way = [];
  class WebGL2RenderingContext {
    COMPILE_STATUS = 1;
    LINK_STATUS = 2;
    ACTIVE_UNIFORMS = 3;
    SYNC_STATUS = 4;
    SIGNALED = 5;
    SYNC_GPU_COMMANDS_COMPLETE = 6;
    INVALID_INDEX = 7;
    VERTEX_SHADER = 8;
    FRAGMENT_SHADER = 9;
    FRAMEBUFFER_COMPLETE = 10;
  }
  // A question makes the page wait for everything given before it, but for what the page's process was told of a program
  // already: of its uniforms with whether it is linked, and of its blocks.
  const wait = (name) => {
    if (under_way.length) log.push(`${name} WAITS`);
    under_way.splice(0).forEach((prog) => { prog.built = true; });
  };
  const learn = (prog, what, name) => {
    if (prog[what]) return;
    wait(`${name} ${prog.name}`);
    prog[what] = true;
  };
  Object.assign(WebGL2RenderingContext.prototype, {
    createShader() { return {}; },
    shaderSource(sh, text) { sh.text = text; },
    compileShader(sh) {
      log.push(`compile ${named(sh)}`);
      sources.push(sh.text);
    },
    getShaderParameter() { wait('getShaderParameter'); return true; },
    deleteShader() {},
    createProgram() { return {}; },
    attachShader(prog, sh) { (prog.shaders = prog.shaders || []).push(sh); },
    detachShader(prog, sh) { prog.shaders = prog.shaders.filter((other) => other !== sh); },
    transformFeedbackVaryings() {},
    linkProgram(prog) {
      prog.name = prog.name || named(prog.shaders[0]);
      log.push(`link ${prog.name}`);
      prog.turns = turns;
      under_way.push(prog);
    },
    getProgramParameter(prog, what) {
      if (what === 0x91B1) return !under_way.includes(prog);
      learn(prog, 'told', 'getProgramParameter');
      return what === this.ACTIVE_UNIFORMS ? 9 : !faulty(prog.name);
    },
    useProgram(prog) { log.push(`use ${prog ? prog.name : 'none'}`); },
    deleteProgram(prog) { log.push(`delete ${prog.name}`); },
    getUniformLocation(prog, name) { learn(prog, 'told', 'getUniformLocation'); return name === 'm_unused' ? null : `${prog.name}.${name}`; },
    uniform1i(place, value) { log.push(`${place} = ${value}`); },
    uniform1iv(place, value) { log.push(`${place} = [${value}]`); },
    getUniformBlockIndex(prog, name) { learn(prog, 'blocks', 'getUniformBlockIndex'); return name === 'Unused' ? this.INVALID_INDEX : name.length; },
    uniformBlockBinding(prog, at, to) { log.push(`block ${prog.name} ${at} at ${to}`); },
    fenceSync() { return { after: under_way.at(-1) }; },
    getSyncParameter(fence) { return under_way.includes(fence.after) ? 0 : this.SIGNALED; },
    deleteSync() {},
    flush() {},
    getExtension() { return parallel ? {} : null; },
    isContextLost() { return !!this.lost; },
    checkFramebufferStatus() { wait('checkFramebufferStatus'); return this.FRAMEBUFFER_COMPLETE; },
    getProgramInfoLog() { return 'the link failed'; },
    getShaderInfoLog() { return ''; },
    drawElements() { log.push('draw'); },
    drawArrays() { log.push('draw'); },
    drawElementsInstanced() { log.push('draw'); },
    drawArraysInstanced() { log.push('draw'); },
    drawRangeElements() { log.push('draw'); },
  });
  const window = { cloeverden_first: first };
  let hidden = () => {};
  class HTMLCanvasElement {
    id = 'canvas';
    gl = new WebGL2RenderingContext();
    parentNode = { replaceChild: (canvas) => { canvases.push(canvas); } };
    addEventListener(what, f) { if (what === 'webglcontextlost') this.told = f; }
    cloneNode() { return new HTMLCanvasElement(); }
  }
  // Its context is what it was asked for first; `asked` counts how often it was.
  HTMLCanvasElement.prototype.getContext = function (kind, wanted) {
    this.wanted = this.wanted || wanted;
    this.asked = (this.asked || 0) + 1;
    this.gl.canvas = this;
    return this.gl;
  };
  const canvases = [new HTMLCanvasElement()];
  const strip = { position: 0 };
  const page = {
    window, WebGL2RenderingContext, HTMLCanvasElement, location: { search }, performance: { now: () => (now += slow) }, Date: { now: () => today },
    indexedDB: kept && objects(kept, (f) => timers.push(f)),
    fetch: async (name) => {
      fetched.push(name);
      return { json: async () => JSON.parse(files[name]) };
    },
    document: {
      visibilityState: 'visible', addEventListener: (what, f) => { if (what === 'visibilitychange') hidden = f; },
      getElementById: (name) => (name === 'canvas' ? canvases.at(-1) : strip),
    },
    localStorage: { getItem: (k) => store[k] ?? null, setItem: (k, v) => { store[k] = v; }, removeItem: (k) => { delete store[k]; } },
    console: { error: (text) => errors.push(text) },
    setTimeout: (f) => timers.push(f), clearTimeout: (id) => { timers[id - 1] = () => {}; },
    requestAnimationFrame: (f) => frames.push(f), cancelAnimationFrame: (id) => { frames[id - 1] = () => {}; },
  };
  SCRIPTS.forEach((text) => runInNewContext(text, page));
  return {
    log, sources, errors, fetched, ahead: window.cloeverden_ahead, stubs: window.cloeverden_stubs, texts: window.cloeverden_texts, under_way, strip, canvases,
    document: page.document,
    // The context of the canvas that is in the page now.
    get gl() { return canvases.at(-1).gl; },
    // The engine asks for the context of its canvas, as it does before anything else.
    engine(wanted = {}) {
      return canvases.at(-1).getContext('webgl2', {
        alpha: false, depth: false, stencil: false, antialias: false, premultipliedAlpha: true, preserveDrawingBuffer: false,
        powerPreference: 'default', failIfMajorPerformanceCaveat: false, ...wanted,
      });
    },
    // The canvas hears of it at the next turn.
    lose() {
      const canvas = canvases.at(-1);
      canvas.gl.lost = true;
      timers.push(() => canvas.told && canvas.told());
    },
    hide() {
      page.document.visibilityState = 'hidden';
      hidden();
    },
    // A turn of the page's timers (`ms` after the last one), in which the graphics process gets on by one.
    turn(ms = 5) {
      now += ms;
      const first = under_way[0];
      if (first && --first.turns <= 0) under_way.shift();
      const due = timers;
      timers = [];
      due.forEach((f) => f());
    },
    // The browser's next frame.
    frame() {
      const due = frames;
      frames = [];
      due.forEach((f) => f(now));
    },
  };
}

// The engine makes a program as it does for a shader drawn with for the first time (ShaderGLES3), through index.js: one of a
// world, or a `plain` one of the interface.
function make(page, name, { defines = '', text = '', samplers = [], blocks = [], plain = false, feedback = false } = {}) {
  const { gl } = page;
  let prog = { name, uniformIdCounter: 1 };
  const shaders = [[gl.VERTEX_SHADER, 'vertex'], [gl.FRAGMENT_SHADER, 'fragment']].map(([type, part]) => {
    const sh = gl.createShader(type);
    sh.name = `${name}.${part}`;
    gl.shaderSource(sh, `#version 300 es\n${defines}\n// ${name}\n// its ${part} shader\n${plain ? '' : 'struct SceneData {};\n'}${text}`);
    gl.compileShader(sh);
    if (!gl.getShaderParameter(sh, gl.COMPILE_STATUS)) throw new Error('refused');
    gl.attachShader(prog, sh);
    return sh;
  });
  if (feedback) gl.transformFeedbackVaryings(prog, ['out_place'], 1);
  // web_patch.py LINK_TWIN.
  prog = (page.ahead && page.ahead.twin(prog)) || prog;
  gl.linkProgram(prog);
  prog.shaders = prog.shaders.length ? prog.shaders : shaders;
  if (!gl.getProgramParameter(prog, gl.LINK_STATUS)) throw new Error('refused');
  // web_patch.py UNIFORM_LATE, and index.js without it: a number for each uniform.
  prog.at = {};
  for (const [sampler] of samplers) {
    prog.at[sampler] = prog.cloeverden_late ? prog.cloeverden_late.uniform(sampler) : gl.getUniformLocation(prog, sampler);
  }
  gl.useProgram(prog);
  for (const [sampler, unit] of samplers) set(page, prog, sampler, unit);
  for (const [block, to] of blocks) {
    const at = gl.getUniformBlockIndex(prog, block);
    if (at !== gl.INVALID_INDEX) gl.uniformBlockBinding(prog, at, to);
  }
  gl.useProgram(null);
  return prog;
}

// web_patch.py SET_LATE and SETS_LATE.
function set({ gl }, prog, name, value) {
  const at = prog.at[name];
  if (prog.cloeverden_late) prog.cloeverden_late.set(at, value);
  else if (typeof value === 'number') gl.uniform1i(prog.uniformLocsById ? prog.uniformLocsById[at] : at, value);
  else gl.uniform1iv(prog.uniformLocsById ? prog.uniformLocsById[at] : at, value);
}

const draw = ({ gl }, prog) => {
  gl.useProgram(prog);
  gl.drawElementsInstanced(4, 6, 5123, 0, 10);
};
const finish = (page) => {
  let turns = 0;
  while (page.ahead.left() && turns < 1000) {
    page.turn();
    page.frame();
    turns++;
  }
  return turns;
};
// A shader as long as the ground's.
const HEAVY = '-'.repeat(120000);
const waits = (page) => page.log.filter((line) => line.includes('WAITS'));

// In play a program goes to WebGL as the engine gives it.
{
  const page = open();
  const prog = make(page, 'ground', { samplers: [['m_atlas', 3]] });
  draw(page, prog);
  check(page.log.includes('link ground') && page.log.includes('ground.m_atlas = 3') && page.log.at(-1) === 'draw' && page.ahead.asked === 0,
    `off, a program is built as it is asked for: ${page.log.join(', ')}`);
}

// Behind the loading screen it is put off.
{
  const page = open({ turns: 3 });
  const { ahead } = page;
  ahead.begin();
  ahead.on = true;
  const names = ['ground', 'grass', 'water', 'tree'];
  const progs = names.map((name) => make(page, name, {
    text: HEAVY, samplers: [['m_atlas', 3], ['m_unused', 4], ['shadow_atlases', [5, 6]]], blocks: [['SceneData', 1], ['Unused', 2], ['Sky', 3]],
  }));
  draw(page, progs[0]);
  check(page.log.every((line) => line === 'use none') && ahead.skipped === 1 && ahead.asked === 4 && ahead.left() === 4,
    `put off, nothing of it reaches WebGL and nothing is drawn: ${page.log.join(', ')}`);
  ahead.on = false;
  page.turn();
  check(page.under_way.map((prog) => prog.name).join() === 'ground,grass' && waits(page).length === 0, 'two heavy ones at once, no question asked');
  page.turn();
  const before = page.log.length;
  let most = 0;
  let asked_early = false;
  while (ahead.left()) {
    page.turn();
    most = Math.max(most, page.under_way.length);
    asked_early = asked_early || ahead.left() > 0 && page.log.slice(before).some((line) => line.startsWith('use ') || line.startsWith('block '));
  }
  const links = page.log.filter((line) => line.startsWith('link '));
  check(links.join() === names.map((name) => `link ${name}`).join() && most <= 2, `built in the order asked for: ${links.join()}`);
  check(waits(page).length === 0 && !asked_early && page.errors.length === 0, `the page waited for none of them: ${waits(page).join()}`);
  const own = page.log.filter((line) => line.startsWith('ground.') || line.startsWith('block ground'));
  check(own.join() === 'ground.m_atlas = 3,ground.shadow_atlases = [5,6],block ground 9 at 1,block ground 3 at 3',
    `then it gets what the engine set of it: ${own.join()}`);
  check(ahead.built === 4 && ahead.failed === 0 && ahead.forced === 0 && ahead.done === ahead.weight && ahead.ended > ahead.began,
    'and all are told as built');
  page.log.length = 0;
  draw(page, progs[2]);
  set(page, progs[2], 'm_atlas', 8);
  set(page, progs[2], 'm_unused', 8);
  check(page.log.join() === 'use water,draw,water.m_atlas = 8,null = 8', `and are drawn with: ${page.log.join(', ')}`);
}

// What is light goes several at once, and where the browser builds several at once twice as much.
{
  const small = open({ turns: 50 });
  small.ahead.on = true;
  for (let i = 0; i < 20; i++) make(small, `small${i}`, { defines: '#define MODE_RENDER_DEPTH' });
  small.turn();
  const heavy = open({ turns: 50, parallel: true });
  heavy.ahead.on = true;
  for (let i = 0; i < 20; i++) make(heavy, `large${i}`, { text: HEAVY });
  heavy.turn();
  check(small.under_way.length === 20 && heavy.under_way.length === 4, `${small.under_way.length} light ones, ${heavy.under_way.length} heavy ones side by side`);
}

// The pass before the picture is told that nothing sees its colour; the shadows' pass and the picture know it themselves.
{
  const page = open();
  const text = 'const bool m_no_picture = IN_SHADOW_PASS;';
  const source = (prog) => prog.shaders[1].text;
  const depth = make(page, 'depth', { defines: '#define MODE_RENDER_DEPTH', text });
  const colour = make(page, 'colour', { text });
  page.ahead.on = true;
  const late = make(page, 'late', { defines: '#define MODE_RENDER_DEPTH', text });
  finish(page);
  check(source(depth).includes('m_no_picture = true;') && source(late).includes('m_no_picture = true;') && source(colour).includes('m_no_picture = IN_SHADOW_PASS;'),
    'the pass before the picture leaves the colour out');
}

// The curves of the tonemappers the game does not use are not built, put off or not.
{
  const page = open();
  const text = 'vec3 c = vec3(1.0);\n#ifdef APPLY_TONEMAPPING\nc = apply_tonemapping(c, 1.0);\n#endif';
  const defines = '#define BASE_PASS\n#define APPLY_TONEMAPPING\n#define USE_RADIANCE';
  const now = make(page, 'now', { defines, text });
  page.ahead.on = true;
  const late = make(page, 'late', { defines, text });
  finish(page);
  check([now, late].every((prog) => prog.shaders.every((sh) => !sh.text.includes('#define APPLY_TONEMAPPING')
    && sh.text.includes('#define BASE_PASS\n#define USE_RADIANCE\n'))), 'no program holds the curves of the tonemappers the game does not use');
}

// Drawn with in play before it is built, a program is waited for, as every one is without this.
{
  const page = open({ turns: 100 });
  const { ahead } = page;
  ahead.begin();
  ahead.on = true;
  const progs = ['ground', 'grass', 'water'].map((name) => make(page, name, { text: HEAVY, samplers: [['m_atlas', 3]] }));
  ahead.on = false;
  page.turn();
  draw(page, progs[2]);
  check(page.log.at(-1) === 'draw' && page.log.includes('water.m_atlas = 3') && ahead.forced === 1 && ahead.left() === 2,
    `one drawn with too early is waited for: ${page.log.slice(-6).join(', ')}`);
  finish(page);
  check(ahead.built === 3 && ahead.done === ahead.weight, 'the others are built as before');
}

// A loading that was left: what is under way is taken, the rest waits for the next loading, which counts it as its own.
{
  const page = open({ turns: 2 });
  const { ahead } = page;
  ahead.begin();
  ahead.on = true;
  const progs = ['ground', 'grass', 'water', 'tree', 'card'].map((name) => make(page, name, { text: HEAVY }));
  page.turn();
  ahead.on = false;
  ahead.behind(0);
  page.gl.deleteProgram(progs[3]);
  finish(page);
  const first = page.log.filter((line) => line.startsWith('link ')).join();
  check(first === 'link ground,link grass' && ahead.left() === 0, `left, it builds no more than was under way: ${first}`);
  ahead.begin();
  check(ahead.asked === 2 && ahead.left() === 2 && ahead.done === 0, 'the next one begins with what was not built');
  finish(page);
  const all = page.log.filter((line) => line.startsWith('link ')).join();
  check(all === 'link ground,link grass,link water,link card' && ahead.built === 2 && ahead.done === ahead.weight, `without what is gone: ${all}`);
}

// Behind the menu one program is built at a time, the lightest first, and none that would hold the picture for longer than it
// may now; a loading takes the rest at full speed.
{
  const page = open({ turns: 2 });
  const { ahead } = page;
  const links = () => page.log.filter((line) => line.startsWith('link ')).map((line) => line.slice(5)).join();
  // The browser's frames, `n` of them, 16 ms apart; the most programs under way at once.
  const frames = (n) => {
    let most = 0;
    for (let i = 0; i < n; i++) {
      page.turn(16);
      page.frame();
      most = Math.max(most, page.under_way.length);
    }
    return most;
  };
  ahead.begin();
  ahead.behind(150);
  ahead.on = true;
  ahead.asking = true;
  const texts = { ground: HEAVY, card: '-'.repeat(56000), line: '', grass: HEAVY + HEAVY };
  const progs = Object.fromEntries(Object.entries(texts).map(([name, text]) => [name, make(page, name, { text })]));
  ahead.on = false;
  ahead.asking = false;
  check(ahead.loop(() => {}) === false && page.log.every((line) => line === 'use none'), 'the menu\'s frames are the engine\'s own');
  check(!ahead.building, 'nothing is under way yet');
  for (let i = 0; i < 10 && !page.under_way.length; i++) page.frame();
  check(ahead.building, 'the game is told while a program is');
  const most = frames(40);
  check(links() === 'line,card' && most === 1 && ahead.built === 2 && waits(page).length === 0, `the light ones, one by one: ${links()}, ${most} at once`);
  check(ahead.left() === 2, 'the heavy ones wait till the menu is let be for longer');
  ahead.behind(60000);
  let between = 0;
  for (let i = 0; i < 40 && !links().includes('grass'); i++) {
    frames(1);
    between += links().endsWith('ground') && !page.under_way.length ? 1 : 0;
  }
  check(links() === 'line,card,ground,grass' && between >= 3, `then they too, ${between} frames of the picture between two: ${links()}`);
  frames(10);
  // A frame that only asks draws with none of them, built or not; the others do.
  page.log.length = 0;
  ahead.asking = true;
  draw(page, progs.ground);
  ahead.asking = false;
  draw(page, progs.ground);
  check(page.log.join() === 'use ground,use ground,draw' && ahead.skipped === 1, `a frame that asks draws nothing: ${page.log.join()}`);
  // In use, the menu is left alone; a world asked for has them all, as fast as they go.
  ahead.behind(0);
  ahead.on = true;
  const names = ['one', 'two', 'three', 'four', 'five'];
  names.forEach((name) => make(page, name));
  ahead.on = false;
  frames(20);
  check(page.log.every((line) => !line.startsWith('link ')) && ahead.left() === 0, 'in use the menu builds none');
  ahead.begin();
  page.turn();
  check(ahead.asked === 5 && page.under_way.length === 5, `a loading has as many built at once as it may: ${page.under_way.length}`);
  finish(page);
  check(ahead.built === 5 && ahead.left() === 0, 'and counts them as its own');
  // A slow phone is found to be one: what would take it too long now waits.
  const slow = open({ turns: 40 });
  slow.ahead.behind(150);
  slow.ahead.on = true;
  for (let i = 0; i < 6; i++) make(slow, `light${i}`);
  for (let i = 0; i < 1500; i++) {
    slow.turn(16);
    slow.frame();
  }
  check(slow.ahead.built > 0 && slow.ahead.built < 6, `one that takes 0.6 s for a light one is given ${slow.ahead.built} of 6`);
}

// A page that died over a program behind the menu would do so at each start: the next ones build none there for a week.
{
  const store = {};
  const KEY = 'cloeverden_menu_shaders';
  const menu = (page) => {
    page.ahead.behind(150);
    page.ahead.on = true;
    page.last = make(page, 'card');
    for (let i = 0; i < 4; i++) page.frame();
    return page;
  };
  const well = menu(open({ store, turns: 9 }));
  const under_way = store[KEY];
  for (let i = 0; i < 12; i++) {
    well.turn();
    well.frame();
  }
  check(well.ahead.died === false && under_way === 'now' && !(KEY in store), 'a mark stands while one is built, and goes with it');
  const left = menu(open({ store, turns: 9 }));
  const before = store[KEY];
  left.hide();
  check(before === 'now' && !(KEY in store), 'a page closed or put aside takes it off');
  const drawn = menu(open({ store, turns: 9 }));
  drawn.ahead.on = false;
  draw(drawn, drawn.last);
  drawn.frame();
  check(drawn.ahead.forced === 1 && !(KEY in store), 'nor does one drawn with before it is built leave it');
  menu(open({ store, turns: 9 }));
  const DAY = 24 * 3600 * 1000;
  const next = open({ store, today: 1e12 + DAY });
  const later = open({ store, today: 1e12 + 7 * DAY });
  const after = open({ store, today: 1e12 + 9 * DAY });
  check(next.ahead.died && later.ahead.died && !after.ahead.died && !(KEY in store), 'one that died leaves it, for a week');
  const lost = menu(open({ store, turns: 9 }));
  lost.lose();
  lost.frame();
  lost.hide();
  check(open({ store }).ahead.died, 'and one whose graphics died');
  // A loading's programs are built with nobody's mark: without them there is no game.
  const own = {};
  const loading = open({ store: own, turns: 9 });
  loading.ahead.begin();
  loading.ahead.on = true;
  make(loading, 'card');
  loading.turn();
  check(loading.under_way.length === 1 && !(KEY in own), 'a loading leaves none');
}

// Faults: a program the browser refuses is told, fences that never come and a lost context hold nothing up.
{
  const page = open({ faulty: (name) => name === 'grass' && page.told });
  page.ahead.on = true;
  make(page, 'ground');
  make(page, 'grass');
  page.told = true;
  finish(page);
  check(page.ahead.failed === 1 && page.errors.length === 1 && page.errors[0].startsWith('SHADER ERROR') && page.errors[0].includes('the link failed'),
    `a program refused is told: ${page.errors.join()}`);
  const stuck = open({ turns: 1e9 });
  stuck.ahead.on = true;
  ['ground', 'grass', 'water'].forEach((name) => make(stuck, name));
  stuck.turn();
  stuck.turn();
  check(stuck.ahead.built === 0, 'a program is given its time');
  stuck.turn(3600000);
  stuck.turn();
  check(stuck.ahead.built === 0, 'the time the page was away does not count');
  for (let i = 0; i < 29; i++) stuck.turn(1000);
  check(stuck.ahead.built === 0, 'nor is a long one a fault');
  for (let i = 0; i < 6; i++) stuck.turn(1000);
  check(stuck.ahead.left() === 0 && stuck.ahead.failed === 0, 'where no fence comes all are asked for outright');
  const lost = open({ turns: 1e9 });
  lost.ahead.on = true;
  const prog = make(lost, 'ground');
  make(lost, 'grass');
  lost.turn();
  lost.lose();
  lost.turn();
  lost.ahead.on = false;
  lost.gl.useProgram(prog);
  check(lost.ahead.left() === 0 && lost.ahead.forced === 0, 'after the context is lost nothing is waited for');
}

// The engine's loop: by the browser's frames, and by a timer while the graphics process is busy and no frame comes.
{
  const page = open({ turns: 1000 });
  const { ahead } = page;
  let steps = 0;
  const step = () => { steps++; };
  check(ahead.loop(step) === false && !ahead.unseen, 'with nothing to build the loop is the engine\'s own');
  ahead.on = true;
  make(page, 'ground');
  check(ahead.loop(step) === true, 'else it is the page\'s');
  page.turn();
  check(steps === 1 && ahead.unseen === false, 'a frame that asks for programs draws');
  ahead.on = false;
  ahead.loop(step);
  page.turn();
  page.frame();
  check(steps === 2 && ahead.unseen === true, 'one by the timer need not, and the browser\'s is not done twice');
  ahead.loop(step);
  page.frame();
  page.turn();
  check(steps === 3 && ahead.unseen === false, 'one the browser gives is seen');
  page.document.visibilityState = 'hidden';
  check(ahead.loop(step) === false, 'a page out of sight waits for the browser');
}

// The programs with the sky's radiance map are never built, and a draw with one is a fault.
{
  const page = open();
  const prog = make(page, 'default', { defines: '#define USE_RADIANCE_MAP', samplers: [], blocks: [['SceneData', 1]] });
  check(page.log.every((line) => line === 'use none') && page.stubs.programs === 1, `a stub never reaches WebGL: ${page.log.join(', ')}`);
  draw(page, prog);
  draw(page, prog);
  check(page.stubs.drawn === 2 && page.errors.length === 1 && page.errors[0].startsWith('SHADER ERROR'), 'a draw with one is told once');
  const plain = open({ search: '?nostub' });
  make(plain, 'default', { defines: '#define USE_RADIANCE_MAP' });
  check(plain.log.includes('link default') && plain.ahead === undefined, '?nostub leaves it all out');
  check(open({ search: '?noahead' }).ahead === undefined, '?noahead the putting off');
}

// The last start's programs. What a world asks for, by name, and the interface; `links` are the programs given to the browser.
const SCENE = { ground: HEAVY, grass: '-'.repeat(60000), line: '' };
const PLAIN = ['button', 'letters'];
const links = (page) => page.log.filter((line) => line.startsWith('link ')).map((line) => line.slice(5)).join();
const pass = (page, n) => {
  for (let i = 0; i < n; i++) {
    page.turn();
    page.frame();
  }
  return page;
};
// The engine comes, and with it the interface.
function arrive(page) {
  page.engine();
  PLAIN.forEach((name) => make(page, name, { plain: true }));
  return page;
}
// A loading that asks for the programs of `scene`, up to the world and what is kept then.
function load(page, scene = SCENE, played = () => {}) {
  const { ahead } = page;
  ahead.begin();
  page.due = ahead.left();
  ahead.on = true;
  page.progs = Object.entries(scene).map(([name, text]) => make(page, name.split(' ')[0], { text, samplers: [['m_atlas', 3]] }));
  page.asked = ahead.left();
  finish(page);
  ahead.on = false;
  ahead.keep();
  played(page);
  return pass(page, 20);
}
const enter = (page, scene, played) => load(arrive(page), scene, played);
// A start keeps what it asked for, each line once; the next one builds it from its first frame, before the engine is there.
{
  const kept = {};
  const first = enter(open({ kept }));
  const { rows, lines } = kept.last;
  const all = lines.split('\n');
  const chars = rows.reduce((n, row) => n + row.chars, 0);
  check(first.ahead.kept === 0 && links(first) === 'button,letters,ground,grass,line' && rows.length === 5 && new Set(all).size === all.length
    && rows.every((row) => row.times === 1 && row.idle === 0) && lines.length < chars / 2, `a start keeps its ${rows.length} programs: ${lines.length} characters of ${chars}`);

  const second = open({ kept, turns: 3 });
  const { ahead } = second;
  pass(second, 40);
  check(ahead.kept === 5 && links(second) === 'button*,letters*,line*,grass*' && waits(second).length === 0,
    `the next one's page has the light ones built, the interface's first: ${links(second)}`);
  second.strip.position = 0.1;
  pass(second, 1);
  check(links(second).endsWith(',ground*') && second.under_way.length === 1, 'and a heavy one while the download still lasts');
  // It is still under way as the engine comes, and what the engine asks of the interface's was asked already.
  second.under_way[0].turns = 5;
  const before = second.log.length;
  enter(second);
  const then = second.log.slice(before);
  check(waits(second).length === 0 && then.every((line) => !/^(compile|link) /.test(line)), `the engine has them at once, none is built again: ${then.join(', ')}`);
  check(second.due === 1 && second.progs.map((prog) => prog.name).join() === 'ground*,grass*,line*' && ahead.used === 5 && ahead.asked === 3 && ahead.built === 3
    && ahead.done === ahead.weight && then.includes('ground*.m_atlas = 3'), 'they are the engine\'s own from then on');
  check(second.sources.sort().join() === first.sources.sort().join(), 'their texts are the same to the letter');
  // Where one takes its time they are written one by one, the game going on between.
  const [quick, slow] = [0, 5].map((ms) => {
    let n = 0;
    enter(open({ slow: ms }), SCENE, (page) => { while (!page.texts.written && n < 50) { pass(page, 1); n++; } });
    return n;
  });
  check(quick === 3 && slow === quick + 5, `written in ${quick} turns, or in ${slow} where each takes its time`);
  const [canvas] = second.canvases;
  check(canvas.asked === 2 && canvas.wanted.alpha === false && canvas.wanted.premultipliedAlpha === true && second.errors.length === 0,
    'in the one context of its canvas, made as the engine asks for it');
  second.log.length = 0;
  draw(second, second.progs[0]);
  check(second.log.join() === 'use ground*,draw', `and are drawn with: ${second.log.join()}`);
  // An engine that would have another context is told of.
  const other = open({ kept });
  other.engine({ alpha: true });
  check(other.errors.length === 1 && other.errors[0].startsWith('SHADER ERROR: the engine asks for a context with alpha true'), `another context is a fault: ${other.errors}`);
}

// «Play» pressed at once: the loading has them built as fast as they go, and waits for those the engine has not asked for yet.
{
  const kept = {};
  enter(open({ kept }));
  const page = open({ kept, turns: 4 });
  const { ahead } = page;
  pass(page, 3);
  page.engine();
  ahead.begin();
  const all = ahead.left();
  pass(page, 2);
  check(all === 5 && page.under_way.map((prog) => prog.name).join() === 'button*,letters*,line*,grass*,ground*' && ahead.weight > 0 && ahead.done === 0,
    `a loading has all ${all} under way at once: ${links(page)}`);
  const held = page.log.length;
  check(page.gl.checkFramebufferStatus() === page.gl.FRAMEBUFFER_COMPLETE && page.log.length === held, 'a picture made to draw into is whole without a question');
  finish(page);
  check(ahead.done === ahead.weight && ahead.asked === 0, 'and they count as built before they are asked for');
  enter(page);
  check(ahead.used === 5 && ahead.built === 3 && waits(page).length === 0 && !links(page).split(',').some((name) => !name.endsWith('*')), 'and are the engine\'s as it asks');

  // The engine is quicker than the page: it has what is not begun yet built itself.
  const quick = open({ kept, turns: 4 });
  pass(quick, 3);
  enter(quick);
  check(links(quick).split(',').sort().join() === 'button*,grass,ground,letters*,line*' && quick.ahead.used === 5, `what the page has not begun the engine gives: ${links(quick)}`);
}

// An update changed a shader: what is the same is used, the loading waits for no more, and the next start has the new ones.
{
  const kept = {};
  enter(open({ kept }));
  const changed = { ...SCENE, ground: `${HEAVY}\nnew`, grass: `${SCENE.grass}\nnew` };
  const page = open({ kept });
  page.strip.position = 0.1;
  pass(page, 20);
  enter(page, changed);
  check(page.asked === 3 && page.ahead.used === 3 && page.log.includes('delete ground*') && page.log.includes('delete grass*') && page.log.includes('link ground'),
    `the changed ones are built anew, the old ones go: ${links(page)}`);
  check(kept.last.rows.length === 5 && kept.last.lines.includes('\nnew'), 'and the set kept is the new one');
  const next = pass(open({ kept }), 40);
  enter(next, changed);
  check(next.ahead.used === 5 && links(next) === 'button*,letters*,line*,grass*,ground', `which the next start has: ${links(next)}`);
}

// A text asked for twice is built twice. What play asked for is kept apart: the loading does not wait for it, and it is let go
// of when some starts have not asked for it.
{
  const kept = {};
  const twice = { ...SCENE, 'line again': '' };
  const look = (page) => ['bag', 'map'].forEach((name) => make(page, name, { text: '-'.repeat(50000), plain: true }));
  enter(open({ kept }), twice, (page) => {
    look(page);
    make(page, 'particles', { feedback: true });
    make(page, 'line');
  });
  const times = () => kept.last.rows.map((row) => `${row.times}/${row.idle}`).join();
  check(times() === '1/0,1/0,1/0,1/0,2/0,0/0,0/0', `how often the loading asked for each, and what only play did: ${times()}`);
  const page = open({ kept, turns: 2 });
  const { ahead } = page;
  pass(page, 3);
  page.engine();
  ahead.begin();
  const all = ahead.left();
  finish(page);
  check(ahead.kept === 8 && all === 6 && !links(page).includes('map'), `the loading waits for ${all} of ${ahead.kept}: ${links(page)}`);
  pass(page, 6);
  check(links(page).endsWith(',bag*,map*'), 'while the land is still being made comes what play may ask for, one by one');
  enter(page, twice, look);
  check(ahead.used === 8 && !/link (bag|map)$/m.test(page.log.join('\n')) && times() === '1/0,1/0,1/0,1/0,2/0,0/0,0/0' && waits(page).length === 0, `and play has it: ${times()}`);
  // In play none is begun: the picture would stand.
  const idle = open({ kept, turns: 2 });
  enter(idle, twice);
  check(!links(idle).includes('map') && times().endsWith(',0/1,0/1'), `a start that does not ask for it: ${times()}`);
  enter(open({ kept }), twice);
  const then = [times()];
  enter(open({ kept }), twice);
  then.push(times());
  check(then[0].endsWith(',0/2,0/2') && then[1] === '1/0,1/0,1/0,1/0,2/0', `nor do the next ones, and it is let go: ${then.join(' then ')}`);
}

// The programs that come with the build. What tools/first_programs.mjs reads of a first start with `scene`, as it does.
const asked = (scene) => {
  const page = enter(open(), scene);
  let got = [];
  page.texts.read((all) => {
    got = all.map((one) => ({ id: one.id, scene: one.scene, depth: one.depth, times: one.times, texts: [one.text(0), one.text(1)] }));
  });
  pass(page, 3);
  return got;
};
// A page's first turns, in which it looks for what is kept and then for the build's file.
const look_for = async (page) => {
  pass(page, 3);
  await new Promise((done) => { setTimeout(done); });
  return pass(page, 1);
};
const opened = (options) => look_for(open(options));
const LIGHT = { ...SCENE, ground: `${HEAVY}\nno shadows`, 'line again': '' };
{
  const sets = [asked(SCENE), asked(LIGHT)];
  const file = pack(sets);
  const { lines, rows } = JSON.parse(file);
  check(rows.length === 6 && rows.map((row) => row.times.join('')).sort().join() === '01,10,11,11,11,12' && new Set(lines.split('\n')).size === lines.split('\n').length,
    `the file of two pictures: ${rows.length} programs, asked for ${rows.map((row) => row.times.join('/')).join()} times`);
  check(pack(sets.map((set) => [...set].reverse())) === file && pack([sets[0], sets[0]]) !== file, 'the same whatever order they were asked for in');

  // A first start has them built while the game is downloaded, and keeps them as its own.
  const files = { 'programs-1.json': file };
  const kept = {};
  const page = await opened({ kept, first: 'programs-1.json', files });
  page.strip.position = 0.1;
  pass(page, 20);
  const { ahead } = page;
  check(ahead.shipped && ahead.kept === 5 && links(page) === 'button*,letters*,line*,grass*,ground*', `a first start has the build's: ${links(page)}`);
  enter(page);
  check(ahead.used === 5 && ahead.others === 0 && links(page).split(',').length === 5 && waits(page).length === 0, 'the engine asks for these and no others');
  check(page.sources.sort().join() === enter(open()).sources.sort().join(), 'their texts are the same to the letter as without them');
  check(kept.last.from === 'programs-1.json' && kept.last.light === false && kept.last.rows.map((row) => `${row.times}/${row.idle}`).join() === '1/0,1/0,1/0,1/0,1/0', 'and they are kept');
  // Where the engine is quicker than the file, what it asked for till then counts as the build's too, and is not built again.
  const slow = await look_for(arrive(open({ first: 'programs-1.json', files })));
  const { kept: of_them, used: by_then, others: strangers } = slow.ahead;
  load(pass(slow, 20));
  check(of_them === 5 && by_then === 2 && strangers === 0 && slow.ahead.used === 5 && slow.ahead.others === 0 && links(slow) === 'button,letters,line*,grass*,ground',
    `a file that comes after the engine: ${links(slow)}, ${by_then} of ${of_them} asked for by then`);
  // The next one does without the file.
  const next = await opened({ kept, first: 'programs-1.json' });
  const look = (it) => { make(it, 'map', { text: '-'.repeat(50000), plain: true }); };
  enter(next, SCENE, look);
  check(!next.ahead.shipped && next.fetched.length === 0 && next.ahead.kept === 5 && next.ahead.used === 5 && kept.last.rows.length === 6, 'the next start has its own, and one more that play asked for');

  // After an update that changed a shader the build's come first; what else is kept is waited for by none, and goes unless it
  // is asked for.
  const changed = { ...SCENE, ground: `${HEAVY}\nnew` };
  files['programs-2.json'] = pack([asked(changed), asked(LIGHT)]);
  const kepts = [kept, structuredClone(kept)];
  const updated = await opened({ kept: kepts[0], first: 'programs-2.json', files });
  updated.engine();
  updated.ahead.begin();
  const all = updated.ahead.left();
  finish(updated);
  check(updated.ahead.shipped && updated.ahead.kept === 7 && all === 5 && links(updated).startsWith('button*,letters*,line*,grass*,ground*') && updated.sources.some((text) => text.includes('// ground') && text.endsWith('\nnew')),
    `after an update ${all} of ${updated.ahead.kept} are waited for: ${links(updated)}`);
  enter(updated, changed, look);
  enter(await opened({ kept: kepts[1], first: 'programs-2.json', files }), changed);
  const names = kepts.map((one) => one.last.rows.length);
  check(updated.ahead.used === 6 && updated.ahead.others === 0 && names.join() === '6,5' && kepts.every((one) => one.last.from === 'programs-2.json'),
    `then ${names.join(' and ')} are kept: what was changed goes, what play asked for only if it did again`);

  // The lightest picture asks for others: by the page's address, then by what the last start had.
  const light = {};
  const address = await opened({ kept: light, first: 'programs-1.json', files, search: '?quality=0' });
  address.ahead.light = true;
  enter(address, LIGHT);
  const again = await opened({ kept: light, first: 'programs-2.json', files });
  again.ahead.light = true;
  enter(again, LIGHT);
  check([address, again].every(({ ahead: it }) => it.shipped && it.kept === 6 && it.used === 6 && it.others === 0) && light.last.light === true, 'the lightest picture has its own');
  const back = await opened({ kept: light, first: 'programs-1.json', files, search: '?server=there&quality=2' });
  check(back.ahead.kept === 6 && enter(back).ahead.others === 0, 'an address that asks for the default one has that');

  // No file, or no store: what there is.
  const gone = await opened({ kept: structuredClone(kepts[1]), first: 'programs-3.json', files });
  check(gone.fetched.join() === 'programs-3.json' && !gone.ahead.shipped && gone.ahead.kept === 5, 'a file that is not there leaves what is kept');
  const poor = await opened({ kept: undefined, first: 'programs-1.json', files });
  enter(poor);
  const nothing = enter(await opened({ kept: null, first: 'programs-1.json', files }));
  check([poor, nothing].every(({ ahead: it, texts }) => it.kept === 5 && it.used === 5) && nothing.texts.written === 0, 'a browser that keeps nothing has the build\'s at every start');
}

// Behind the menu they come one by one like the others, and the game goes on by a timer while it has more to do than to draw.
{
  const kept = {};
  enter(open({ kept }));
  const page = open({ kept, turns: 3 });
  const { ahead } = page;
  page.engine();
  pass(page, 6);
  ahead.behind(150, true);
  let most = 0;
  let timed = 0;
  for (let i = 0; i < 60; i++) {
    pass(page, 1);
    most = Math.max(most, page.under_way.length);
    timed += ahead.loop(() => {}) ? 1 : 0;
  }
  check(links(page) === 'button*,letters*,line*,grass*' && most === 1 && timed > 0, `one by one behind the menu: ${links(page)}`);
  ahead.behind(60000);
  let own = true;
  for (let i = 0; i < 20; i++) {
    pass(page, 1);
    own = own && ahead.loop(() => {}) === false;
  }
  check(links(page).endsWith(',ground*') && own, 'the heavy one once it is let be; a menu with nothing else to do goes by the browser\'s frames');
}

// A page out of sight builds none, one that died over one neither; a lost context leaves the engine a canvas as good as new.
{
  const kept = {};
  const store = {};
  enter(open({ kept, store }));
  const away = open({ kept, store });
  away.document.visibilityState = 'hidden';
  pass(away, 10);
  check(links(away) === '' && Object.keys(store).length === 0, 'out of sight nothing is begun');
  const page = open({ kept, store, turns: 50 });
  pass(page, 5);
  const marked = Object.values(store).join();
  const died = pass(open({ kept, store }), 10);
  check(marked === 'now' && died.ahead.died && links(died) === '', 'a page that died over one leaves the next ones as they were without all this');
  enter(died);
  check(died.ahead.kept === 0 && kept.last.rows.length === 5, 'they keep the set all the same');
  const lost = open({ kept, turns: 50 });
  pass(lost, 5);
  lost.lose();
  pass(lost, 3);
  check(lost.canvases.length === 2 && lost.canvases[1].wanted === undefined && lost.ahead.left() === 0 && !lost.ahead.weight, 'after a lost context the engine finds a new canvas');
  const idle = open({ kept });
  idle.strip.position = 0.01;
  pass(idle, 60);
  const all = links(idle).split(',').length;
  idle.lose();
  pass(idle, 2);
  check(all === 5 && idle.canvases.length === 2, 'one lost with nothing under way too');
  idle.log.length = 0;
  enter(idle);
  draw(idle, idle.progs[0]);
  check(links(idle) === [...PLAIN, ...Object.keys(SCENE)].join() && idle.log.at(-1) === 'draw', `and a world in it has its programs: ${links(idle)}`);
}

// One of the interface's is the engine's at once, though a frame that puts the world's off asks for it: the loading screen
// draws with it while they are built.
{
  const kept = {};
  const start = (page) => {
    const { ahead } = page;
    page.engine();
    ahead.begin();
    ahead.on = true;
    make(page, 'ground', { text: HEAVY });
    const card = make(page, 'card', { plain: true });
    ahead.on = false;
    pass(page, 1);
    const all = ahead.left();
    draw(page, card);
    finish(page);
    ahead.keep();
    pass(page, 20);
    return all;
  };
  start(open({ kept }));
  const page = pass(open({ kept, turns: 5 }), 3);
  const all = start(page);
  check(all === 1 && page.ahead.used === 2 && page.ahead.asked === 1 && page.ahead.forced === 0 && links(page) === 'card*,ground',
    `the interface's program is there to be drawn with, ${all} is waited for: ${JSON.stringify(page.ahead)}`);
}

// A shader held back because one of the page's programs has it goes to WebGL after all where the engine puts it into another,
// one of the interface's even while a world's are put off.
for (const [name, on] of [['line', false], ['button', true]]) {
  const kept = {};
  enter(open({ kept }));
  const page = pass(open({ kept, turns: 2 }), 40);
  const { gl } = page;
  page.engine();
  page.ahead.on = on;
  const prog = { name: 'mixed' };
  for (const [type, text] of [[gl.VERTEX_SHADER, page.sources.find((t) => t.includes(`// ${name}\n// its vertex`))], [gl.FRAGMENT_SHADER, '#version 300 es\n// other\n']]) {
    const sh = gl.createShader(type);
    gl.shaderSource(sh, text);
    gl.compileShader(sh);
    gl.attachShader(prog, sh);
  }
  page.log.length = 0;
  const twin = page.ahead.twin(prog);
  gl.linkProgram(prog);
  check(twin === null && page.log.join() === `compile ${name}*,link mixed`, `a mix of two is built as it is: ${page.log.join()}`);
}

if (failed) {
  console.log(`${failed} failed`);
  process.exit(1);
}
