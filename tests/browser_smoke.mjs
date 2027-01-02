// Opens the exported web build in headless Chrome (software WebGL): as a desktop browser,
// as a phone in landscape whose toolbar hides the bottom of the page, and as a phone
// held upright opening a link to a server, then as an iPhone tapping a field there. Plays
// a little in the first two, joins in the third, kills its page and sends the report of that
// (GitHub's page is answered here, nothing leaves the machine), prints the browser console and a
// screenshot of each as base64, and fails on
// script, shader or WebGL errors or touch controls outside the visible screen. Software WebGL
// draws a frame in a second or more and the page is free meanwhile (tools/web_patch.py
// OWN_PICTURE), so what a key or a tap brings is waited for (`answer`), never taken for there
// after a time, and the test sends as few events as it can.
// Run from the repo root after exporting to build/web, tools/web_patch.py, tools/first_programs.mjs and serving it on port 8060:
//     node tests/browser_smoke.mjs [desktop] [phone] [upright]     (all when none is named)
import { chromium } from 'playwright-core';

const URL = 'http://localhost:8060/index.html';
// The phones draw the lightest preset (Settings.use_page_quality): they test the layout
// and the touch, and their frames, three times the desktop's pixels, take seconds each;
// the desktop draws the default picture, so every shader is still drawn.
const LIGHT = `${URL}?quality=0`;
// Phone toolbar the page is laid out under, in CSS pixels.
const TOOLBAR = 60;
const asked = process.argv.slice(2);
const runs = (name) => asked.length === 0 || asked.includes(name);

const browser = await chromium.launch({
  executablePath: process.env.CHROME_PATH || '/usr/bin/google-chrome',
  args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'],
});
const errors = [];

// The button `key` of a line like "menu page multi: join [P: (x, y), S: (w, h)], host …".
const rectOf = (line, key) => {
  const at = line.indexOf(` ${key} [`);
  return at < 0 ? '' : line.slice(at + key.length + 2, line.indexOf(']', at) + 1);
};

// Software WebGL has 32 texture units, phones and most desktop browsers 16: the page is
// told 16, so Godot keeps its own textures (the sun's shadows, the sky) in the top units
// as there, and a shader with too many samplers shares a unit with them and is refused
// (GL_INVALID_OPERATION below), as the grass was after #754 (tools/lint.py MAX_SAMPLERS).
const sixteenUnits = () => {
  const proto = WebGL2RenderingContext.prototype;
  const get = proto.getParameter;
  proto.getParameter = function (key) {
    if (key === this.MAX_TEXTURE_IMAGE_UNITS || key === this.MAX_VERTEX_TEXTURE_IMAGE_UNITS) return 16;
    if (key === this.MAX_COMBINED_TEXTURE_IMAGE_UNITS) return 32;
    return get.call(this, key);
  };
};

// Opens the page, goes into the world from the main menu and waits until it is built:
// a new player's way is «Одиночная игра», a character made in «Персонаж» and a world in «Мир» (the same
// world, so the menu goes straight in): the phone taps the buttons, the desktop presses Enter. In a browser
// that played already (`last`, its context) the phone taps «Продолжить» as soon as it can.
async function open(name, options, init, tapDpr, url = URL, last = null) {
  const context = last || await browser.newContext(options);
  if (!last) await context.addInitScript(sixteenUnits);
  if (init) await context.addInitScript(init);
  const page = await context.newPage();
  const log = [];
  page.on('console', (m) => {
    const text = m.text();
    log.push(text);
    console.log(`[${name} console.${m.type()}] ${text}`);
    if (/SCRIPT ERROR|SHADER ERROR|Parse Error|Invalid call|Invalid access|Invalid get|Invalid set|GL_INVALID_OPERATION/.test(text)) errors.push(`${name}: ${text}`);
  });
  page.on('pageerror', (e) => {
    console.log(`[${name} pageerror] ${e.message}`);
    errors.push(`${name}: ${e.message}`);
  });
  await page.goto(url);
  // The main menu and the setup screen print where their buttons are.
  const waitFor = async (prefix, what, seconds = 120) => {
    const deadline = Date.now() + seconds * 1000;
    const line = () => log.find((t) => t.startsWith(prefix));
    while (!line() && Date.now() < deadline) await page.waitForTimeout(500);
    if (!line()) errors.push(`${name}: ${what} did not show within ${seconds} s`);
    return line();
  };
  const tap = async (rect) => {
    const r = (rect.match(/-?[\d.]+/g) || []).map(Number);
    const x = (r[0] + r[2] / 2) / tapDpr;
    const y = (r[1] + r[3] / 2) / tapDpr;
    // A tap outside the viewport lands nowhere: say so instead of waiting in vain later.
    const view = page.viewportSize();
    if (x < 0 || y < 0 || x >= view.width || y >= view.height) errors.push(`${name}: the button at ${rect} is outside the visible screen (${view.width}x${view.height} CSS px)`);
    await page.touchscreen.tap(x, y);
  };
  const menu = await waitFor('main menu shown', 'the main menu');
  // The shaders built behind the menu, those a loading would else build.
  let early = 0;
  if (menu && last) {
    const play = rectOf(menu, 'play');
    if (!play) errors.push(`${name}: no «Продолжить» for a player with a world: ${menu}`);
    else await tap(play);
  } else if (menu && tapDpr) {
    // The easter egg: ten taps on the sparrow of the name blow it up and bring out the
    // «Тестирование» buttons (the flask is tapped in the game below).
    const sparrow = rectOf(menu, 'sparrow');
    for (let i = 0; sparrow && i < 10; i++) {
      await tap(sparrow);
      await page.waitForTimeout(120);
    }
    await waitFor('easter egg', 'the easter egg after ten taps on the sparrow');
    // «Тестирование» came into the page at once: its buttons stand anew.
    const top = await waitFor('menu page top', 'the first page with «Тестирование»');
    if (top && !rectOf(top, 'test')) errors.push(`${name}: no «Тестирование» after the easter egg: ${top}`);
    await tap(rectOf(top || menu, 'single'));
    const who = await waitFor('characters shown', 'the window «Персонаж»');
    if (who) await tap(rectOf(who, 'create'));
    const setup = await waitFor('world setup shown', 'a new world in the window «Мир»');
    if (setup) await tap(setup);
  } else if (menu) {
    // Nobody touches the menu: the rest of the game comes behind it by itself (rest.gd). The phone asks for it before.
    await waitFor('the rest of the game is here', 'the rest of the game behind the menu');
    // Then what every world needs is made there: the materials and their shaders (world_ahead.gd), 73 s on a usual
    // runner (2026-12-25).
    const made = await waitFor('Behind the menu: ', 'what every world needs, behind the menu', 300);
    const [built, asked] = ((made || '').match(/(\d+) of (\d+) programs/) || []).slice(1).map(Number);
    if (!(built >= 20 && built === asked)) errors.push(`${name}: the shaders built behind the menu: ${made}`);
    early = built;
    await page.keyboard.press('Enter');
    if (await waitFor('characters shown', 'the window «Персонаж»')) await page.keyboard.press('Enter');
    if (await waitFor('world setup shown', 'a new world in the window «Мир»')) await page.keyboard.press('Enter');
  }
  // Wait until the world is built (main.gd prints "world ready"). Under software GL the
  // loading goes a frame of seconds at a time: a phone is ready in about 130 s on a
  // usual runner and a quarter slower on a slow one, which broke the old 180 s limit
  // again and again (2026-11-14). The limit only catches a world that never comes.
  const deadline = Date.now() + 300000;
  while (!log.some((t) => t.includes('world ready')) && Date.now() < deadline) await page.waitForTimeout(1000);
  if (!log.some((t) => t.includes('world ready'))) errors.push(`${name}: world was not ready within 300 s`);
  // The menu goes in once the shader warm-up behind it is done (ShaderWarmup) and the
  // world's first frames have settled (menu_loading.gd _settle). The warm-up starts when the
  // world is ready and under software GL goes a frame of seconds at a time: a phone's took
  // 150 s on a fast runner, 230 s on a usual one and 285 s on a slow one, which closed the
  // menu 77 s after the old limit of three minutes from the world's readiness (2026-12-05).
  // So the wait is for the warm-up's summary line (up to seven minutes), then for the menu.
  if (menu) {
    const closed = () => log.some((t) => t.includes('main menu closed'));
    const ready = log.some((t) => t.includes('world ready'));
    const warm = Math.max(deadline + 60000, Date.now() + (ready ? 420000 : 0));
    while (!closed() && !log.some((t) => t.startsWith('Warm-up: ')) && Date.now() < warm) await page.waitForTimeout(1000);
    const settled = Date.now() + 120000;
    while (!closed() && Date.now() < settled) await page.waitForTimeout(1000);
    if (!closed()) errors.push(`${name}: the main menu did not go into the world`);
    // The echo of each cave's bus can be made of what the build was given (tools/web_echo.js), and rings on after a click.
    const echoes = await page.evaluate(async () => {
      const heard = [];
      for (const bus of Object.keys(window.cloeverden_echo.buses)) {
        const ctx = new OfflineAudioContext(1, 22050, 44100), click = ctx.createBufferSource(), from = ctx.createGain(), to = ctx.createGain();
        click.buffer = ctx.createBuffer(1, 1, 44100);
        click.buffer.getChannelData(0)[0] = 1;
        click.connect(from).connect(to).connect(ctx.destination);
        window.cloeverden_echo.join(ctx, bus, from, to);
        click.start();
        heard.push((await ctx.startRendering()).getChannelData(0).slice(4410).some((v) => Math.abs(v) > 0.001));
      }
      return heard;
    });
    if (echoes.length !== 2 || echoes.includes(false)) errors.push(`${name}: the echo of caves: ${JSON.stringify(echoes)}`);
    // The others were built while the world was made (tools/web_programs.js): each that was put off, and none waited for.
    const ahead = await page.evaluate(() => {
      const all = window.cloeverden_ahead;
      return all && { ...Object.fromEntries(Object.entries(all).filter(([, value]) => typeof value !== 'function')), left: all.left() };
    });
    if (!ahead || ahead.asked < (early ? 5 : 20) || ahead.built !== ahead.asked || ahead.left || ahead.failed || ahead.forced) errors.push(`${name}: the shaders built beside the world, ${early} there before: ${JSON.stringify(ahead)}`);
    // The second start needs those of the first, the first one those that came with the build (tools/first_programs.mjs), and
    // the page began them by itself; what stands round the player may bring a few.
    if (!(ahead && ahead.shipped === !last && ahead.kept >= 20 && ahead.kept - ahead.used <= 3 && ahead.others <= 3 && ahead.used >= ahead.asked)) errors.push(`${name}: the ${last ? "last start's" : "build's"} shaders: ${JSON.stringify(ahead)}`);
    // The first start has the engine's wasm and the game's pack over the network, the second one both from the page's own
    // store (tools/web_cache.py).
    const engine = await page.evaluate(() => (window.cloeverden_start.wasm ? 'memory' : 'the network'));
    if (engine !== (last ? 'memory' : 'the network')) errors.push(`${name}: the engine's wasm came from ${engine}`);
    const pack = await page.evaluate(() => (window.cloeverden_start.pck ? 'memory' : 'the network'));
    if (pack !== (last ? 'memory' : 'the network')) errors.push(`${name}: the game's pack came from ${pack}`);
  }
  // The first entry of a player who never ran the game shows the controls card (ControlsCard), once the menu has
  // faded: a dozen frames after it closed, and two more until the card takes a tap. Closed as a player does it, on a
  // phone by a tap on «Got it», on a computer by Enter. A frame takes 11 s on the slowest runners (2026-12-22): the
  // limits only catch a card that never comes or never goes.
  const readCard = async () => {
    if (!log.some((t) => t.includes('main menu closed'))) return;
    const card = await waitFor('controls card takes taps', 'the controls card on the first entry', 300);
    if (!card) return;
    if (tapDpr) await tap(card);
    else await page.keyboard.press('Enter');
    await waitFor('controls card closed', 'the game after the controls card was read', 300);
  };
  return { context, page, log, readCard };
}

// The first line of the console after the `from`th that starts so, '' when none came in `seconds`.
async function answer(page, log, from, prefix, seconds = 40) {
  const line = () => log.slice(from).find((t) => t.startsWith(prefix));
  const deadline = Date.now() + seconds * 1000;
  while (!line() && Date.now() < deadline) await page.waitForTimeout(100);
  return line() || '';
}

// F3 prints the layout and player state; returns the parsed line.
async function debug(page, log) {
  const before = log.length;
  await page.keyboard.press('F3');
  const line = await answer(page, log, before, 'debug:');
  const nums = (s) => (s || '').match(/-?[\d.]+/g)?.map(Number) || [];
  const field = (re) => nums(line.match(re)?.[1]);
  return {
    line,
    screen: field(/screen \(([^)]*)\)/),
    ui: field(/ ui (\[[^\]]*\])/),
    stick: field(/stick (\[[^\]]*\])/),
    buttons: field(/buttons (\[[^\]]*\])/),
    jump: field(/jump (\[[^\]]*\])/),
    hotbar: field(/hotbar (\[[^\]]*\])/),
    menu: field(/menu (\[[^\]]*\])/),
    test: field(/test (\[[^\]]*\])/),
    season: field(/season (\[[^\]]*\])/),
    player: field(/player \(([^)]*)\)/),
  };
}

// `debug` once the control `key` stands where it stood a frame before: a page just opened is laid out a frame later.
async function settled(page, log, key) {
  let was = await debug(page, log);
  for (let i = 0; i < 5; i += 1) {
    const now = await debug(page, log);
    if (now[key][2] > 0 && now[key].join() === was[key].join()) return now;
    was = now;
  }
  return was;
}

// The device's screen is kept on by `want`: the browser's 'lock', a 'film' or '' for nothing (tools/web_patch.py AWAKE).
async function keptOn(name, page, want, when) {
  const deadline = Date.now() + 30000;
  const told = () => page.evaluate(() => [window.cloeverden_awake.by(), window.cloeverden_awake.line()]);
  let [by, line] = await told();
  while (by !== want && Date.now() < deadline) {
    await page.waitForTimeout(500);
    [by, line] = await told();
  }
  if (by !== want) errors.push(`${name}: ${when} the screen should be kept on by «${want || 'nothing'}»: ${line}`);
}

async function screenshot(name, page) {
  // A software-WebGL winter frame takes over 3 s, and the screenshot waits behind the
  // frames already queued: the default 30 s is not always enough.
  const shot = await page.screenshot({ type: 'jpeg', quality: 70, scale: 'css', timeout: 120000 });
  console.log(`SCREENSHOT_BASE64 ${name} ${shot.toString('base64')}`);
}

// --- Desktop: keyboard and mouse -------------------------------------------------
if (runs('desktop')) {
  const { context, page, log, readCard } = await open('desktop', { viewport: { width: 1280, height: 720 } },
    // The lock the browser gave last, for the test to let go of as the browser does of a hidden tab's.
    () => {
      const request = WakeLock.prototype.request;
      WakeLock.prototype.request = function (type) {
        return request.call(this, type).then((lock) => { window.smokeLock = lock; return lock; });
      };
    });
  // The walk and the dig fall into the dozen frames before the controls card comes, so waiting for it costs little.
  for (const key of ['KeyD', 'KeyS']) {
    await page.keyboard.down(key);
    await page.waitForTimeout(800);
    await page.keyboard.up(key);
  }
  // Dig in front of the player and switch to winter to exercise shaders and meshing.
  await page.mouse.click(660, 380);
  await page.keyboard.press('KeyZ');
  await page.keyboard.press('KeyZ');
  await readCard();
  await page.waitForTimeout(1000);
  await screenshot('desktop', page);
  // The tab hidden: the game goes quiet and stops under its pause menu (src/client/away.gd);
  // shown again, the sound comes back. The browser lets go of the screen with the tab, and the
  // page asks it to keep it on again (tools/web_patch.py AWAKE).
  const seen = (state) => page.evaluate((s) => {
    Object.defineProperty(document, 'visibilityState', { configurable: true, get: () => s });
    document.dispatchEvent(new Event('visibilitychange'));
    if (s === 'hidden') window.smokeLock?.release();
  }, state);
  await keptOn('desktop', page, 'lock', 'in the game');
  await seen('hidden');
  await keptOn('desktop', page, '', 'in a hidden tab');
  // Longer than the page waits to ask again for a lock let go of while it is looked at (a second).
  await page.waitForTimeout(1500);
  await seen('visible');
  await page.waitForTimeout(1000);
  await keptOn('desktop', page, 'lock', 'back in the game');
  for (const line of ['sent to the background: muted', 'the game paused while in the background', 'back from the background: sound on']) {
    if (!log.some((t) => t.includes(line))) errors.push(`desktop: a hidden tab did not log «${line}»`);
  }
  await context.close();
}

// --- Phone in landscape, with a toolbar covering the bottom of the page ----------
if (runs('phone')) {
  const dpr = 3;
  const { context, page, log, readCard } = await open(
    'phone',
    { viewport: { width: 844, height: 390 }, deviceScaleFactor: dpr, isMobile: true, hasTouch: true },
    // The page believes it is TOOLBAR px taller than what is visible, as some mobile
    // browsers report while their toolbar is shown; and its browser cannot be asked to keep the
    // screen on, so a film behind the game does (tools/web_patch.py AWAKE).
    `Object.defineProperty(window, 'innerHeight', { configurable: true,
      get: () => document.documentElement.clientHeight + ${TOOLBAR} });
    delete Navigator.prototype.wakeLock;`,
    dpr,
    LIGHT,
  );
  await readCard();
  await keptOn('phone', page, 'film', 'with no lock in the browser');
  const d0 = await debug(page, log);
  console.log(`phone layout: ${d0.line}`);
  const visibleBottom = (390 * dpr);
  const inside = (r) => r.length === 4 && r[0] >= 0 && r[1] >= 0 && r[0] + r[2] <= 844 * dpr + 1 && r[1] + r[3] <= visibleBottom + 1;
  if (!inside(d0.stick)) errors.push(`phone: joystick is outside the visible screen: ${d0.stick}`);
  if (!inside(d0.buttons)) errors.push(`phone: the action button is outside the visible screen: ${d0.buttons}`);
  if (!inside(d0.jump)) errors.push(`phone: the jump button is outside the visible screen: ${d0.jump}`);
  if (!inside(d0.hotbar)) errors.push(`phone: the hotbar is outside the visible screen: ${d0.hotbar}`);
  if (!inside(d0.menu)) errors.push(`phone: the menu button is outside the visible screen: ${d0.menu}`);

  if (d0.stick.length === 4) {
    // Push the joystick to the right till the player has walked for two frames at least (0.2 in each): drawn in software a
    // frame takes seconds, and a push of a second may last one.
    const cdp = await context.newCDPSession(page);
    const cx = (d0.stick[0] + d0.stick[2] / 2) / dpr;
    const cy = (d0.stick[1] + d0.stick[3] / 2) / dpr;
    await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [{ x: cx, y: cy }] });
    await cdp.send('Input.dispatchTouchEvent', { type: 'touchMove', touchPoints: [{ x: cx + 40, y: cy }] });
    let d1 = d0;
    const walked = () => d1.player[0] - d0.player[0] > 0.3;
    for (let i = 0; i < 8 && !walked(); i++) d1 = await debug(page, log);
    await cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
    if (!walked()) errors.push(`phone: joystick did not move the player: ${d0.player} -> ${d1.player}`);

    // Hold the joystick with one finger and jump with another: the second finger
    // must reach the jump button.
    if (d1.jump.length === 4) {
      const jx = (d1.jump[0] + d1.jump[2] / 2) / dpr;
      const jy = (d1.jump[1] + d1.jump[3] / 2) / dpr;
      await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [{ x: cx, y: cy, id: 0 }] });
      await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [{ x: cx, y: cy, id: 0 }, { x: jx, y: jy, id: 1 }] });
      await page.waitForTimeout(600);
      let rose = false;
      let last = d1;
      for (let i = 0; i < 3 && !rose; i++) {
        last = await debug(page, log);
        rose = last.player[1] - d1.player[1] > 0.05;
      }
      await cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
      if (!rose) errors.push(`phone: jump with a second finger while holding the joystick did nothing: ${d1.player} -> ${last.player}`);
    }
  }
  if (d0.test.length === 4 && d0.test[2] > 0) {
    // Open the playtest page with the flask button and tap the season's "next" arrow.
    const center = (r) => [(r[0] + r[2] / 2) / dpr, (r[1] + r[3] / 2) / dpr];
    await page.touchscreen.tap(...center(d0.test));
    const d2 = await settled(page, log, 'season');
    if (d2.season.length === 4 && d2.season[2] > 0) {
      const before = log.length;
      await page.touchscreen.tap(...center(d2.season));
      if (!(await answer(page, log, before, 'season:'))) errors.push('phone: the season arrow on the playtest page did not react to a tap');
    } else {
      errors.push(`phone: the playtest page did not open: ${d2.line}`);
    }
    await page.keyboard.press('Escape');
    await page.waitForTimeout(500);
  }
  if (d0.menu.length === 4) {
    // The pause menu opens and closes.
    const center = (r) => [(r[0] + r[2] / 2) / dpr, (r[1] + r[3] / 2) / dpr];
    await page.touchscreen.tap(...center(d0.menu));
    await page.waitForTimeout(500);
    const d3 = await debug(page, log);
    if (!/menu \[/.test(d3.line)) errors.push(`phone: no debug line after opening the menu: ${d3.line}`);
    await page.keyboard.press('Escape');
    await page.waitForTimeout(500);
  }
  await screenshot('phone', page);
  // The game opened again, once the shaders it asked for are kept: a few are written between two of its frames, which take a
  // second each here.
  const until = Date.now() + 120000;
  while (!(await page.evaluate(() => window.cloeverden_texts.written)) && Date.now() < until) await page.waitForTimeout(500);
  // The page left while it is looked at: what was not saved yet goes on in the next one (tools/web_draft.js), the player
  // where they stood.
  const stood = (await debug(page, log)).player;
  await page.goto('about:blank');
  await page.close();
  const again = await open('phone again', null, null, dpr, LIGHT, context);
  if (!again.log.some((t) => t.startsWith("Put back from the last page's draft"))) errors.push('phone again: no draft of the page left');
  const stands = (await debug(again.page, again.log)).player;
  if (!(stood.length === 3 && Math.hypot(stands[0] - stood[0], stands[2] - stood[2]) < 0.5)) errors.push(`phone again: the player stood at ${stood} as the page was left, now at ${stands}`);
  await context.close();
}

// What a page that stays silent tells of itself, for the log: how far it has loaded, what stands on it (the engine's page says
// there what the browser lacks), whether it is given WebGL, what it has fetched and when.
const stateOf = (page) => Promise.race([
  page.evaluate(() => JSON.stringify({
    ready: document.readyState,
    says: document.body.innerText.slice(0, 300),
    webgl: !!document.createElement('canvas').getContext('webgl2'),
    fetched: performance.getEntriesByType('resource').map((r) => `${r.name.split('/').pop()} ${Math.round(r.startTime)}+${Math.round(r.duration)} ms`),
  })).catch((e) => e.message),
  new Promise((done) => { setTimeout(done, 10000, 'it does not answer'); }),
]);

// The page killed, as a phone kills one that takes too much memory, and the game opened again in its browser: the menu
// offers the report of it (docs/systems/logs.md). What the keyboard writes stands in the report shown; «Отправить» copies
// the whole of it and opens GitHub's page from the tap itself, which is answered here. The name and the server's address
// of the run before (`page`, joining as «Тест») are in neither.
async function reportAfterCrash(context, page, dpr) {
  await context.grantPermissions(['clipboard-read', 'clipboard-write']);
  const sent = [];
  await context.route(/^https:\/\/github\.com\//, (route) => {
    sent.push(route.request().url());
    return route.fulfill({ contentType: 'text/html', body: 'GitHub' });
  });
  const from = Date.now();
  const died = page.waitForEvent('crash', { timeout: 20000 }).catch(() => null);
  (await context.newCDPSession(page)).send('Page.crash').catch(() => {});
  if (!(await died)) errors.push('report: the page was not killed');
  await page.close().catch(() => {});
  const closed = Date.now();
  const again = await context.newPage();
  const log = [];
  again.on('console', (m) => {
    log.push(m.text());
    console.log(`[report console.${m.type()}] ${m.text()}`);
    if (/SCRIPT ERROR|SHADER ERROR|Parse Error|Invalid call|Invalid access|Invalid get|Invalid set|GL_INVALID_OPERATION/.test(m.text())) errors.push(`report: ${m.text()}`);
  });
  again.on('pageerror', (e) => errors.push(`report: ${e.message}`));
  await again.goto(LIGHT);
  console.log(`[report] the page was killed and closed in ${closed - from} ms, opened again in ${Date.now() - closed} ms`);
  const waitFor = async (prefix, what) => {
    const deadline = Date.now() + 120000;
    const line = () => log.find((t) => t.startsWith(prefix));
    while (!line() && Date.now() < deadline) await again.waitForTimeout(500);
    if (!line()) errors.push(`report: ${what} did not show within 120 s; the page: ${await stateOf(again)}`);
    return line() || '';
  };
  const box = (line, key) => {
    const r = (rectOf(line, key).match(/-?[\d.]+/g) || []).map((n) => Number(n) / dpr);
    if (r.length !== 4) errors.push(`report: no ${key} in: ${line}`);
    return r.length === 4 ? { x: r[0], y: r[1], width: r[2], height: r[3] } : null;
  };
  const tap = (b) => again.touchscreen.tap(b.x + b.width / 2, b.y + b.height / 2);
  const button = box(await waitFor('main menu shown', 'the main menu after the crash'), 'report');
  if (!button) return;
  await tap(button);
  const shown = await waitFor('report window shown', 'the report of the crash');
  const [words, list, send] = ['words', 'list', 'send'].map((key) => box(shown, key));
  if (!words || !list || !send) return;
  await again.waitForTimeout(1500);
  const before = (await again.screenshot({ clip: list })).toString('base64');
  await tap(words);
  await again.waitForTimeout(500);
  await again.keyboard.type('Stood by the fire');
  const until = Date.now() + 20000;
  while (Date.now() < until && (await again.screenshot({ clip: list })).toString('base64') === before) await again.waitForTimeout(500);
  if (Date.now() >= until) errors.push('report: the words typed do not stand in the report shown');
  await screenshot('report', again);
  const popup = context.waitForEvent('page', { timeout: 20000 }).catch(() => null);
  await tap(send);
  if (!(await popup)) errors.push("report: «Отправить» opened no page (a browser lets only the tap's own handler open one)");
  await waitFor('report sent: copied true, GitHub\'s page opened true', 'the report copied and its page opened');
  await again.bringToFront();
  const whole = await again.evaluate(() => navigator.clipboard.readText()).catch((e) => `unread: ${e.message}`);
  const link = decodeURIComponent(sent[0] || '');
  console.log(`[report] the link: ${link}\n[report] the clipboard: ${whole}`);
  if (sent.length !== 1 || !link.includes('/issues/new?template=crash.yml&title=Crash ')) errors.push(`report: not one new issue asked for: ${sent.join(' ')}`);
  if (!whole.includes('What happened: Stood by the fire') || !whole.includes('## The last run') || !whole.includes('join screen shown')) {
    errors.push('report: the clipboard has not the whole of it');
  }
  if (!/Pressed last \(seconds from the start\):\n\d+\.\d{3} (press|lift|key) /.test(whole)) errors.push('report: what was pressed last is not in it');
  // The joining was refused, the menu stood there since: no loading hung.
  if (/stopped loading|did not end/.test(`${link} ${whole}`)) errors.push('report: it tells of a loading that ended long before');
  for (const secret of ['Тест', '127.0.0.1']) {
    if (whole.includes(secret) || link.includes(secret)) errors.push(`report: it tells «${secret}» of the player`);
  }
}

// --- Phone held upright, opening a link to a server --------------------------------
// The link fills «Присоединиться»; with a name typed in, the keyboard's Enter starts the game
// again joined to the server, which is not there: the screen comes back saying why.
if (runs('upright')) {
  const dpr = 3;
  const context = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: dpr,
    isMobile: true, hasTouch: true });
  const page = await context.newPage();
  // Counts the keyboard's input focused inside a lifting finger's handler, and taken off it
  // after that (tools/web_patch.py TOUCH_END, VK_SHOW).
  await page.addInitScript(() => {
    window.smokeTouchFocus = 0;
    window.smokeBlurAfter = 0;
    window.smokeClickFocus = 0;
    window.smokeMouse = 0;
    const focus = HTMLElement.prototype.focus;
    HTMLElement.prototype.focus = function (options) {
      if (this.tagName === 'INPUT' && window.event && window.event.type === 'touchend') window.smokeTouchFocus += 1;
      if (this.tagName === 'INPUT' && window.event && window.event.type === 'click') window.smokeClickFocus += 1;
      return focus.call(this, options);
    };
    // Mouse events that got past the page's own listeners to the canvas (the engine's).
    window.smokeEvents = [];
    for (const name of ['touchstart', 'touchend', 'mousedown', 'mouseup', 'click']) {
      document.addEventListener(name, () => window.smokeEvents.push(`${name} ${Math.round(performance.now())}`), true);
    }
    document.addEventListener('DOMContentLoaded', () => {
      const canvas = document.getElementById('canvas');
      if (canvas) canvas.addEventListener('mousedown', () => { window.smokeMouse += 1; }, false);
    });
    // While a lifting finger's handlers run: inside a focusout listener `window.event` is the
    // focusout itself, so the finger's own blur-and-focus again (TOUCH_END) is told by this.
    window.smokeInTouchEnd = false;
    window.addEventListener('touchend', () => { window.smokeInTouchEnd = true; }, true);
    window.addEventListener('touchend', () => { window.smokeInTouchEnd = false; }, false);
    document.addEventListener('focusout', (e) => {
      if (e.target.tagName === 'INPUT' && window.smokeTouchFocus > 0 && !window.smokeInTouchEnd) {
        window.smokeBlurAfter += 1;
      }
    }, true);
  });
  const log = [];
  page.on('console', (m) => {
    const text = m.text();
    log.push(text);
    console.log(`[upright console.${m.type()}] ${text}`);
    if (/SCRIPT ERROR|SHADER ERROR|Parse Error|Invalid call|Invalid access|Invalid get|Invalid set|GL_INVALID_OPERATION/.test(text)) errors.push(`upright: ${text}`);
  });
  page.on('pageerror', (e) => errors.push(`upright: ${e.message}`));
  await page.goto(`${LIGHT}&server=127.0.0.1:9`);
  const waitFor = async (prefix, what, from = 0) => {
    const deadline = Date.now() + 120000;
    const line = () => log.slice(from).find((t) => t.startsWith(prefix));
    while (!line() && Date.now() < deadline) await page.waitForTimeout(500);
    if (!line()) errors.push(`upright: ${what} did not show within 120 s`);
    return line() || '';
  };
  const tap = async (rect) => {
    const r = (rect.match(/-?[\d.]+/g) || []).map(Number);
    const x = (r[0] + r[2] / 2) / dpr;
    const y = (r[1] + r[3] / 2) / dpr;
    if (!(r.length === 4 && x >= 0 && y >= 0 && x < 390 && y < 844)) errors.push(`upright: the button at ${rect} is outside the visible screen`);
    await page.touchscreen.tap(x, y);
  };
  const whole = (line, what, keys) => {
    for (const key of keys) {
      const r = (rectOf(line, key).match(/-?[\d.]+/g) || []).map(Number);
      if (r.length !== 4 || r[0] < 0 || r[1] < 0 || (r[0] + r[2]) / dpr > 390 || (r[1] + r[3]) / dpr > 844) {
        errors.push(`upright: ${what}'s ${key} is not on the screen: ${rectOf(line, key)}`);
      }
    }
  };
  // A device with no character yet: «Персонаж» comes before the server of the link.
  const shown = await waitFor('characters shown', 'the link to a server opening «Персонаж»');
  if (shown) {
    whole(shown, '«Персонаж»', ['name', 'create']);
    // The phone's keyboard (src/client/ui/kit/text_field.gd, tools/web_patch.py): while it is up
    // (the page made lower) a touch leaves the page's focus with its input and a finger
    // lifted off the field lets the field go; once it is put away, a touch gives the canvas
    // the focus as the engine does, and a tap on the field focuses the input again.
    await page.evaluate(() => {
      window.smokeFoci = [];
      document.addEventListener('focusin', (e) => window.smokeFoci.push(e.target.id || e.target.tagName));
    });
    const keys = () => page.evaluate(() => ({
      up: !!(window.cloeverden_tabs && window.cloeverden_tabs.up),
      act: document.activeElement ? document.activeElement.id || document.activeElement.tagName : '',
      foci: window.smokeFoci.splice(0).join(' '),
    }));
    await tap(rectOf(shown, 'name'));
    await page.waitForTimeout(500);
    let k = await keys();
    if (k.act !== 'INPUT') errors.push(`upright: a tap on the name did not give the keyboard's input the focus: ${JSON.stringify(k)}`);
    // A phone's browser may open the keyboard only for an input focused in the touch's own
    // handler (MIUI Browser, 2026-12-04): the lifting finger focuses it, and the field's
    // second ask for the keyboard, a frame later, leaves it focused.
    const touchFocus = await page.evaluate(() => ({ inTouch: window.smokeTouchFocus, after: window.smokeBlurAfter }));
    if (touchFocus.inTouch < 1 || touchFocus.after > 0) {
      errors.push(`upright: a tap on the name did not leave the keyboard's input focused in the touch: ${JSON.stringify(touchFocus)}`);
    }
    await page.setViewportSize({ width: 390, height: 480 });
    await page.waitForTimeout(800);
    await page.touchscreen.tap(4, 4);
    // The game lets the field go with a frame of its own, and a slow runner's frames take most of a second each.
    await page.waitForTimeout(500);
    k = await keys();
    for (let i = 0; k.act === 'INPUT' && i < 40; i++) {
      await page.waitForTimeout(250);
      const next = await keys();
      k = { ...next, foci: `${k.foci} ${next.foci}` };
    }
    if (!k.up) errors.push(`upright: the page made lower is not taken for the keyboard up: ${JSON.stringify(k)}`);
    if (k.foci.includes('canvas')) errors.push(`upright: a touch with the keyboard up took the focus from its input: ${JSON.stringify(k)}`);
    if (k.act === 'INPUT') errors.push(`upright: a finger lifted off the field did not let it go: ${JSON.stringify(k)}`);
    await page.setViewportSize({ width: 390, height: 844 });
    await page.waitForTimeout(800);
    await tap(rectOf(shown, 'name'));
    await page.waitForTimeout(500);
    k = await keys();
    if (k.up || !k.foci.startsWith('canvas') || k.act !== 'INPUT') {
      errors.push(`upright: with the keyboard away a tap on the field did not go canvas, then input: ${JSON.stringify(k)}`);
    }
    // Back from the background a phone's browser gives the page no window focus, and no input
    // opens the keyboard then (MIUI Browser, 2026-12-05): the first touch is let through so the
    // browser gives the focus back, its mouse events stop before the engine, and its click
    // focuses the keyboard's input (tools/web_patch.py AWAY, SWALLOW).
    await page.evaluate(() => document.dispatchEvent(new Event('visibilitychange')));
    await page.waitForTimeout(800);
    await page.evaluate(() => { window.smokeKeep = document.hasFocus; document.hasFocus = () => false; window.smokeMouse = 0; window.smokeEvents = []; });
    {
      // A finger held 400 ms: the field takes the press in a frame before it lifts, as on a phone.
      const r = (rectOf(shown, 'name').match(/-?[\d.]+/g) || []).map(Number);
      const point = { x: (r[0] + r[2] / 2) / dpr, y: (r[1] + r[3] / 2) / dpr };
      const cdp = await context.newCDPSession(page);
      await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [point] });
      await page.waitForTimeout(400);
      await cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
      await cdp.detach();
    }
    await page.waitForTimeout(500);
    const away = await page.evaluate(() => ({ click: window.smokeClickFocus, mouse: window.smokeMouse,
      act: document.activeElement ? document.activeElement.tagName : '', events: window.smokeEvents.join(', ') }));
    await page.evaluate(() => { document.hasFocus = window.smokeKeep; });
    if (away.click < 1 || away.mouse > 0 || away.act !== 'INPUT') {
      errors.push(`upright: back from the background a tap on the field did not focus the keyboard's input in its click: ${JSON.stringify(away)}`);
    }
    await page.keyboard.type('Тест');
    await page.waitForTimeout(500);
    // The keyboard's Enter, pressed in its input, reaches the engine (tools/web_patch.py
    // VK_ENTER): it ends the name, as the field lets go; from the address it passes to the password, and from there joins.
    let before = log.length;
    await page.keyboard.press('Enter');
    await page.waitForTimeout(1000);
    k = await keys();
    if (k.act === 'INPUT') errors.push(`upright: the keyboard's Enter did not end the name: ${JSON.stringify(k)}`);
    await tap(rectOf(shown, 'create'));
    const join = await waitFor('join screen shown', '«Присоединиться» once the character is made', before);
    whole(join, '«Присоединиться»', ['url', 'go', 'close']);
    await tap(rectOf(join, 'url'));
    await page.waitForTimeout(500);
    before = log.length;
    await page.keyboard.press('Enter');
    await page.waitForTimeout(1000);
    await page.keyboard.press('Enter');
    const asked = await waitFor('joining ', "the keyboard's Enter joining the server of the link", before);
    if (!asked.includes('ws://127.0.0.1:9 as Тест')) errors.push(`upright: joined not as asked: ${asked}`);
    const back = await waitFor('join screen shown', '«Присоединиться» after the failed joining', log.indexOf(asked) + 1);
    if (back && !log.some((t) => / failed: /.test(t))) errors.push('upright: the failed joining said nothing');
  }
  await screenshot('upright', page);
  await reportAfterCrash(context, page, dpr);
  await context.close();

  // An iPhone opens the keyboard only for an input focused inside the touch's own handler:
  // a tap on a field focuses the keyboard's input as the finger lifts (tools/web_patch.py).
  const phone = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: dpr,
    isMobile: true, hasTouch: true,
    userAgent: 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1' });
  const ios = await phone.newPage();
  await ios.addInitScript(() => {
    window.smokeTouchFocus = 0;
    window.smokeTouches = [];
    for (const type of ['touchstart', 'touchend']) {
      window.addEventListener(type, () => window.smokeTouches.push(
        `${type} ${Math.round(performance.now())} asked ${Math.round(window.cloeverden_vk_asked || 0)}`), true);
    }
    const focus = HTMLElement.prototype.focus;
    HTMLElement.prototype.focus = function (options) {
      if (this.tagName === 'INPUT' && window.event && window.event.type === 'touchend') window.smokeTouchFocus += 1;
      return focus.call(this, options);
    };
  });
  const iosLog = [];
  ios.on('console', (m) => {
    iosLog.push(m.text());
    if (/SCRIPT ERROR|Invalid call|Invalid access|Invalid get|Invalid set|GL_INVALID_OPERATION/.test(m.text())) errors.push(`iphone: ${m.text()}`);
  });
  ios.on('pageerror', (e) => errors.push(`iphone: ${e.message}`));
  await ios.goto(`${URL}?server=127.0.0.1:9`);
  const iosDeadline = Date.now() + 120000;
  let iosShown = '';
  while (!iosShown && Date.now() < iosDeadline) {
    await ios.waitForTimeout(500);
    iosShown = iosLog.find((t) => t.startsWith('characters shown')) || '';
  }
  if (!iosShown) {
    errors.push('iphone: «Персонаж» did not show within 120 s');
  } else {
    const r = (rectOf(iosShown, 'name').match(/-?[\d.]+/g) || []).map(Number);
    // The finger stays down until the engine took the press and asked for the keyboard, as
    // a real finger stays a frame or more: a tap with no frame between its start and its end
    // (a slow runner's frames take 1.7 s) has no field asking yet when it lifts.
    const at = { x: (r[0] + r[2] / 2) / dpr, y: (r[1] + r[3] / 2) / dpr };
    const cdp = await phone.newCDPSession(ios);
    await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [at] });
    const held = Date.now();
    while (Date.now() - held < 15000 && !(await ios.evaluate(() => window.cloeverden_vk_asked || 0))) {
      await ios.waitForTimeout(50);
    }
    const heldMs = Date.now() - held;
    await cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
    await ios.waitForTimeout(500);
    const k = await ios.evaluate(() => ({ inTouch: window.smokeTouchFocus,
      act: document.activeElement ? document.activeElement.tagName : '', touches: window.smokeTouches }));
    k.heldMs = heldMs;
    if (k.inTouch < 1 || k.act !== 'INPUT') errors.push(`iphone: a tap on the name did not focus the keyboard's input in the touch: ${JSON.stringify(k)}`);
  }
  await phone.close();
}

await browser.close();
if (errors.length) {
  for (const e of errors) console.log(`ERROR ${e}`);
  console.log(`Smoke test failed with ${errors.length} error(s)`);
  process.exit(1);
}
console.log('Smoke test passed');
