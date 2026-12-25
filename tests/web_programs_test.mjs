// The page's script that decides which of the engine's shader programs the browser builds, and when
// (tools/web_programs.js), with a stand-in for WebGL that builds a program in as many turns as it is told. The engine and
// the lines tools/web_patch.py puts into its index.js are played here as they are there. A second, no browser (the lint
// job): node tests/web_programs_test.mjs
import { readFileSync } from 'node:fs';
import { runInNewContext } from 'node:vm';

const SCRIPT = readFileSync(new URL('../tools/web_programs.js', import.meta.url), 'utf8');
let failed = 0;
const check = (ok, what) => {
  console.log(`${ok ? 'ok' : 'FAIL'}: ${what}`);
  if (!ok) failed++;
};

// A page with the script in it: `gl`, whose graphics process builds a program in `turns` turns of the page's timers, one
// after another, and `log`, what reached WebGL. `store` is what the browser keeps between two pages, `today` the date.
function open({ search = '', turns = 1, parallel = false, faulty = () => false, store = {}, today = 1e12 } = {}) {
  const log = [];
  const errors = [];
  let now = 1000;
  let lost = false;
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
  }
  // A question makes the page wait for everything given before it.
  const wait = (name) => {
    if (under_way.length) log.push(`${name} WAITS`);
    under_way.splice(0).forEach((prog) => { prog.built = true; });
  };
  Object.assign(WebGL2RenderingContext.prototype, {
    shaderSource(sh, text) { sh.text = text; },
    compileShader(sh) { log.push(`compile ${sh.name}`); },
    getShaderParameter() { wait('getShaderParameter'); return true; },
    attachShader(prog, sh) { (prog.shaders = prog.shaders || []).push(sh); },
    linkProgram(prog) {
      log.push(`link ${prog.name}`);
      prog.turns = turns;
      under_way.push(prog);
    },
    getProgramParameter(prog, what) {
      if (what === 0x91B1) return !under_way.includes(prog);
      wait(`getProgramParameter ${prog.name}`);
      return what === this.ACTIVE_UNIFORMS ? 9 : !faulty(prog.name);
    },
    useProgram(prog) { log.push(`use ${prog ? prog.name : 'none'}`); },
    deleteProgram(prog) { log.push(`delete ${prog.name}`); },
    getUniformLocation(prog, name) { wait('getUniformLocation'); return name === 'm_unused' ? null : `${prog.name}.${name}`; },
    uniform1i(place, value) { log.push(`${place} = ${value}`); },
    uniform1iv(place, value) { log.push(`${place} = [${value}]`); },
    getUniformBlockIndex(prog, name) { wait('getUniformBlockIndex'); return name === 'Unused' ? this.INVALID_INDEX : name.length; },
    uniformBlockBinding(prog, at, to) { log.push(`block ${prog.name} ${at} at ${to}`); },
    fenceSync() { return { after: under_way.at(-1) }; },
    getSyncParameter(fence) { return under_way.includes(fence.after) ? 0 : this.SIGNALED; },
    deleteSync() {},
    flush() {},
    getExtension() { return parallel ? {} : null; },
    isContextLost() { return lost; },
    getProgramInfoLog() { return 'the link failed'; },
    getShaderInfoLog() { return ''; },
    drawElements() { log.push('draw'); },
    drawArrays() { log.push('draw'); },
    drawElementsInstanced() { log.push('draw'); },
    drawArraysInstanced() { log.push('draw'); },
    drawRangeElements() { log.push('draw'); },
  });
  const window = {};
  let hidden = () => {};
  const page = {
    window, WebGL2RenderingContext, location: { search }, performance: { now: () => now }, Date: { now: () => today },
    document: { visibilityState: 'visible', addEventListener: (what, f) => { if (what === 'visibilitychange') hidden = f; } },
    localStorage: { getItem: (k) => store[k] ?? null, setItem: (k, v) => { store[k] = v; }, removeItem: (k) => { delete store[k]; } },
    console: { error: (text) => errors.push(text) },
    setTimeout: (f) => timers.push(f), clearTimeout: (id) => { timers[id - 1] = () => {}; },
    requestAnimationFrame: (f) => frames.push(f), cancelAnimationFrame: (id) => { frames[id - 1] = () => {}; },
  };
  runInNewContext(SCRIPT, page);
  return {
    gl: new WebGL2RenderingContext(), log, errors, ahead: window.cloeverden_ahead, stubs: window.cloeverden_stubs, under_way,
    document: page.document,
    lose() { lost = true; },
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

// The engine makes a program as it does for a shader drawn with for the first time (ShaderGLES3), through index.js.
function make(page, name, { defines = '', text = '', samplers = [], blocks = [] } = {}) {
  const { gl } = page;
  const prog = { name, uniformIdCounter: 1 };
  for (const part of ['vertex', 'fragment']) {
    const sh = { name: `${name}.${part}` };
    gl.shaderSource(sh, `#version 300 es\n${defines}\nstruct SceneData {};\n${text}`);
    gl.compileShader(sh);
    if (!gl.getShaderParameter(sh, gl.COMPILE_STATUS)) throw new Error('refused');
    gl.attachShader(prog, sh);
  }
  gl.linkProgram(prog);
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
  check(small.under_way.length === 8 && heavy.under_way.length === 4, `${small.under_way.length} light ones, ${heavy.under_way.length} heavy ones side by side`);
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
  check(ahead.asked === 5 && page.under_way.length === 4, `a loading has as many built at once as it may: ${page.under_way.length}`);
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

if (failed) {
  console.log(`${failed} failed`);
  process.exit(1);
}
