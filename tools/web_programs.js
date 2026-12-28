(function () {
  'use strict';
  // Put into the game's page by tools/web_patch.py, before the engine's script: which of the engine's shader programs
  // the browser builds, and when.
  //
  // Stubs. The engine asks for each shader's four programs with the sky's radiance map, which the game never has
  // (tools/web_patch.py): they are not built at all. The engine hears that they are; a draw with one is left out and
  // told on the console as a SHADER ERROR.
  //
  // Put off. A program linked while `on` (behind the loading screen, src/client/view/shaders/shader_queue.gd) is not built
  // then. The engine hears at once that it is, draws nothing with it and goes on making the world, and the browser
  // builds the programs one after another in its graphics process, where a phone's takes 16 s for all of them
  // (Adreno 840, 2026-12-23). No question is put to WebGL on the way: an answer waits for every program given before
  // it. What the engine asked and set of a program meanwhile (the places of its uniforms, the first values of the
  // textures' ones, the binding points of its blocks) is kept, and done once all are built. A program drawn with before
  // that is waited for, as each is without this.
  //
  // Behind the menu (src/client/view/shaders/world_ahead.gd) the same goes gently (`behind`): the picture of a phone stands while its
  // graphics process builds a program.
  //
  // The last start's. The game asks for the same programs at every start, until an update changes a shader or the player
  // a setting. So their texts are kept (web_texts.js), and the page builds them from its first seconds on, while the
  // engine is still on its way, then behind the menu, then behind the loading screen while the rest of the game is
  // compiled. As the engine comes to link a program with the texts of one of them, that one becomes the engine's (`own`).
  // They are made in the context of the engine's own canvas, which the page asks for before the engine does (WANTED).
  // A first start, and the one after an update that changed them, has those that come with the build in their place.
  //
  // `?nostub` in the page's address leaves all of it out, `?noahead` the putting off and the last start's.
  if (typeof WebGL2RenderingContext === 'undefined' || location.search.indexOf('nostub') >= 0) return;

  // How many programs are given to the browser at once: two, so that it has the next one while the page is busy, and more
  // while they are thought to take less than AT_ONCE ms together; twice as many where it builds several at once.
  var AT_ONCE = 1000;
  // ms with nothing built after which the fences are not believed any more (a browser that never tells of one): the
  // programs are then asked for outright, as without this.
  var STUCK = 30000;
  // ms between two looks after which the page is taken to have been away, not the browser to be stuck.
  var AWAY = 2000;
  // Behind the menu, the frames of its picture between two programs.
  var FRAMES = 3;
  // The ms a program of the last start's may be thought to take once the engine is about to start, and while it does: a
  // question it puts to WebGL then waits for the program under way.
  var LIGHT = 150;
  // ms after which what the game asked for is kept for the next start, and how many starts a program is kept that none of
  // them asked for.
  var LATER = 3000, IDLE = 2;
  // What the engine asks its context to be: a canvas has one for good, as it was asked for first.
  var WANTED = {
    alpha: false, depth: false, stencil: false, antialias: false, premultipliedAlpha: true, preserveDrawingBuffer: false,
    powerPreference: 'default', failIfMajorPerformanceCaveat: false,
  };
  // The key in the browser's store of a program under way behind the menu. A page that finds it was opened after one that
  // died over it (a driver's fault, no memory left), and would die so at each start: none are built there for a WEEK.
  var BUILDING = 'cloeverden_menu_shaders', WEEK = 7 * 24 * 3600 * 1000;
  var COMPLETION_STATUS = 0x91B1;
  // The pass before the picture asks only how deep each point lies, as the shadows' do, but nothing in the engine's text
  // tells it to a shader: a shader with this constant leaves its colour out there too (shaders/world.gdshader).
  var NO_PICTURE = /(\bm_no_picture\s*=\s*)IN_SHADOW_PASS\b/;
  // The game's light goes to the picture as it is (a linear tonemapper, Sky.build), and the engine's function gives the
  // colour back then. With this line each lit program holds the four curves of the other tonemappers, twice.
  var TONEMAPPED = '\n#define APPLY_TONEMAPPING\n';

  var p = WebGL2RenderingContext.prototype;
  var gl_source = p.shaderSource, gl_compile = p.compileShader, gl_shader = p.getShaderParameter;
  var gl_attach = p.attachShader, gl_link = p.linkProgram, gl_program = p.getProgramParameter;
  var gl_use = p.useProgram, gl_delete = p.deleteProgram, gl_uniform = p.getUniformLocation;
  var gl_block = p.getUniformBlockIndex, gl_bind = p.uniformBlockBinding, gl_make = p.createShader;
  var gl_varyings = p.transformFeedbackVaryings, gl_whole = p.checkFramebufferStatus;
  var gl_context = HTMLCanvasElement.prototype.getContext;
  var texts = window.cloeverden_texts;

  var stubs = window.cloeverden_stubs = {programs: 0, drawn: 0};
  // The program the engine draws with now.
  var current = null;
  // The programs put off: not given to the browser yet, given, and built but not the engine's yet.
  var queue = [], flying = [], built = [];
  var waiting = false, moved = 0, looked = 0, blind = false;
  // Whether the browser is given as many as it takes (`begin`), or one at a time (`behind`), and the ms the next one may take
  // then: by its weight and `pace`, the ms a unit of it took of late (an Adreno 840's to begin with). The frames since the last.
  // Whether the loading screen is up.
  var fast = true, most = Infinity, pace = 6, shown = 0, loading = false;
  // The frame `pump` waits for then, and whether BUILDING is set.
  var frame = 0, marked = false;
  // Whether the browser builds several at once and tells which are done (KHR_parallel_shader_compile), null till it is
  // asked.
  var parallel = null;
  // The weight of what was put off since `begin`, and of what is built of it.
  var put_off = 0, put_done = 0;
  // The last start's programs (web_texts.js): those not given to the browser yet, the interface's first, then the lightest,
  // then what its loading did not ask for (`due`), and those given, each till the engine asks for it.
  var spare = [], ours = [];
  // The context they are made in, null while there is none; whether the engine has asked for it, whether the page is still
  // alone with it, whether the game has said anything yet (`begin`, `behind`), and whether it has more to do behind the menu
  // than to draw it.
  var context = null, engine = false, alone = false, heard = false, works = false;
  // Whether every program of a world the engine asked for so far was one of them: it will then ask for the others too.
  var same = false;
  // The last start's programs and what the engine asked for in this one, by the keys of their texts: how often the loading
  // asked for each (`seen`, `times` in the last start), and how many starts ago one was asked for (`idle`). Whether a world was
  // there already (`keep`), and the timer after which all this is kept.
  var known = {}, over = false, keeping = 0;
  // When the last program was done.
  var last = 0;

  // What the game's scripts see (ShaderQueue, WorldAhead).
  var ahead = {
    // Whether the programs linked now are put off.
    on: false,
    // Whether the frame under way only asks for programs: nothing is drawn with one that was put off, built since or not.
    asking: false,
    // Whether the engine's frame under way is one no one will see (`loop`): it need not draw.
    unseen: false,
    // Whether the browser builds a program now, so that a phone's shows no frame till it is done.
    get building() { return flying.length > 0; },
    // Since `begin`: programs put off, built, not built for a fault, waited for as they were drawn with, draws left out;
    // when the first was given to the browser and when the last was done, and how long all this held the page (ms).
    asked: 0, built: 0, failed: 0, forced: 0, skipped: 0, began: 0, ended: 0, held: 0,
    // The weight of what was put off, and of what is built of it; behind the loading screen the last start's are in it, as
    // in `left`.
    get weight() { return put_off + (loading && same ? weights(spare.concat(ours).filter(due)) : 0); },
    get done() { return put_done + (loading && same ? weights(ours.filter(there).filter(due)) : 0); },
    // Of the last start's programs: how many were kept, how many of them were given to the browser before the menu showed,
    // and how many the engine asked for; and how many others it asked for up to the first world. Whether they came with the
    // build, not from the last start.
    kept: 0, early: 0, used: 0, others: 0,
    get shipped() { return !!texts && texts.shipped; },
    // Whether the player's picture is the lightest, the shadows off: such a start asks for other programs of the build's.
    light: false,
    // Whether a page before this one died over a program behind the menu (BUILDING).
    died: died(),
    // A loading begins, or the menu's work: the count starts from what was not come to before it, and the browser is given
    // as many as it takes.
    begin: function () {
      var under_way = flying.filter(wanted);
      hear();
      loading = true;
      ahead.asked = queue.length + under_way.length;
      put_off = weights(queue) + weights(under_way);
      ahead.built = ahead.failed = ahead.forced = ahead.skipped = 0;
      ahead.began = ahead.ended = ahead.held = put_done = 0;
      if (!fast) {
        cancelAnimationFrame(frame);
        waiting = false;
        mark(false);
      }
      fast = true;
      most = Infinity;
      if (busy()) later();
    },
    // Behind the menu, from now on: one program at a time, the lightest first, and only one thought to take `ms` at most;
    // with 0 none (the menu is in use, or a loading was left). With `also` the game has something else to do meanwhile (Rest).
    behind: function (ms, also) {
      hear();
      loading = false;
      works = !!also;
      gently(ms);
    },
    // How many are still to be built, of those that may be now; behind the loading screen the last start's too, while the
    // engine may be thought to ask for them (`same`).
    left: function () {
      var ahead_of_it = loading && same ? spare.concat(flying.filter(ours_yet)).filter(due).length : 0;
      return (most ? queue.length : 0) + flying.filter(wanted).length + built.length + ahead_of_it;
    },
    // For index.js, patched: the program built here with the texts of the engine's `prog`, which is about to be linked, null
    // for none. The engine's number goes over to it.
    twin: function (prog) {
      var late = prog && prog.cloeverden_late;
      var twin = late && ours.find(function (one) { return one.cloeverden_late.kept.id === id(prog); });
      if (!twin) return null;
      gl_delete.call(late.gl, prog);
      return twin;
    },
    // A world is there: what the engine asked for till now is kept for the next start, and from now on what it asks for in
    // play, a stop each this time.
    keep: function () {
      loading = false;
      if (over || !texts) return;
      over = true;
      if (!same) {
        // The shaders have changed since: what is left of the last start's is asked for no more.
        ours.slice().forEach(drop);
        spare = [];
      }
      Object.keys(known).forEach(function (name) {
        var one = known[name];
        if (one.seen !== one.times || !one.seen) soon();
        one.times = one.seen;
        one.idle = one.seen ? 0 : one.idle + 1;
        if (one.idle > (same ? IDLE : 0)) delete known[name];
      });
      // The build's are the last start's from now on.
      if (texts.shipped) soon();
    },
    // The engine's next frame (index.js, patched), true when it is seen to here. The browser gives the page no frame while
    // its graphics process builds a program, up to a second on a phone, so the engine's loop goes by a timer then: behind the
    // loading screen as long as anything is left, behind the menu while one is under way and the game has more to do than to
    // draw (`works`).
    loop: function (step) {
      if (!(fast ? ahead.left() : works && flying.length) || document.visibilityState !== 'visible') {
        ahead.unseen = false;
        return false;
      }
      var timer = 0;
      var frame = requestAnimationFrame(function (at) {
        clearTimeout(timer);
        ahead.unseen = false;
        step(at);
      });
      timer = setTimeout(function () {
        cancelAnimationFrame(frame);
        // The frames that ask for programs draw, seen or not.
        ahead.unseen = !ahead.on;
        step(performance.now());
      }, 1);
      return true;
    },
  };
  if (location.search.indexOf('noahead') < 0) {
    window.cloeverden_ahead = ahead;
    HTMLCanvasElement.prototype.getContext = function (kind, wanted) {
      if (kind === 'webgl2' && this.id === 'canvas') taken(wanted);
      return gl_context.call(this, kind, wanted);
    };
    if (texts && !ahead.died) texts.read(early);
  }

  function kept(value) {
    try {
      if (value === undefined) return localStorage.getItem(BUILDING);
      if (value) localStorage.setItem(BUILDING, value);
      else localStorage.removeItem(BUILDING);
    } catch (e) { /* A browser that keeps nothing: no page is told of the one before it. */ }
    return null;
  }

  // A program is under way behind the menu, or none is.
  function mark(on) {
    if (on !== marked) kept(on ? 'now' : '');
    marked = on;
  }

  function died() {
    var was = kept();
    if (was === 'now') kept(String(Date.now() + WEEK));
    else if (was && Number(was) < Date.now()) kept('');
    return was === 'now' || Number(was) > Date.now();
  }

  // Left or put aside, a page did not die.
  document.addEventListener('visibilitychange', function () {
    if (document.visibilityState === 'visible') return;
    mark(false);
    flying.forEach(function (prog) { prog.cloeverden_late.given = 0; });
  });

  // What is kept of a program put off.
  function Late(gl) {
    this.gl = gl;
    this.shaders = [];
    this.chars = 0;
    this.depth = false;
    this.weight = 0;
    // The number the engine was given for each uniform it asked for, by name, and what it set: [number, value].
    this.numbers = {};
    this.next = 1;
    this.sets = [];
    // The uniform blocks it asked for, in that order, and the binding point given to each.
    this.blocks = [];
    this.binds = [];
    this.fence = null;
    // When it was given to the browser, 0 when the page was out of sight since.
    this.given = 0;
    // One of the last start's (web_texts.js) the engine has not asked for yet, whether it is built, and whether the page has
    // asked of it what the engine will (`ask`).
    this.kept = null;
    this.there = this.asked = false;
  }
  // For index.js, patched: the number of uniform `name`, and a value set to one.
  Late.prototype.uniform = function (name) {
    return this.numbers[name] || (this.numbers[name] = this.next++);
  };
  Late.prototype.set = function (number, value) { this.sets.push([number, value]); };

  // About how long a program takes to build, in thousands of characters over the hundred each has of the engine's: some
  // 6 ms each on an Adreno 840, a pass that asks only for the depth less than half of it.
  function weigh(late) {
    return Math.max(10, late.chars / 1000 - 100) * (late.depth ? 0.4 : 1);
  }

  // The weight of programs, or of the last start's not made yet.
  function weights(list) {
    return list.reduce(function (sum, one) { return sum + (one.cloeverden_late || one).weight; }, 0);
  }

  // Whether the engine asked for it, or it is one of ours yet.
  function wanted(prog) { return !prog.cloeverden_late.kept; }
  function ours_yet(prog) { return !wanted(prog); }

  function there(prog) { return prog.cloeverden_late.there; }

  // Whether the last start's loading asked for it: this one will too, and waits for it. The others are for play.
  function due(one) { return (one.cloeverden_late ? one.cloeverden_late.kept : one).times > 0; }

  // Whether `pump` has something to do.
  function busy() {
    return flying.length + built.length + (most ? queue.length : 0) + (alone || (fast ? loading && same : most) ? spare.length : 0) > 0;
  }

  // The game's first word: the menu is there.
  function hear() {
    if (heard) return;
    heard = true;
    ahead.early = ahead.used + ours.length;
  }

  function gently(ms) {
    fast = false;
    most = ms;
    if (busy()) later();
  }

  // The key of a shader's text: its length and two hashes of it.
  function key(text) {
    var a = 0xDEADBEEF, b = 0x41C6CE57;
    for (var i = 0; i < text.length; i++) {
      var c = text.charCodeAt(i);
      a = Math.imul(a ^ c, 0x9E3779B1);
      b = Math.imul(b ^ c, 0x5F356495);
    }
    return text.length + '.' + (a >>> 0).toString(36) + '.' + (b >>> 0).toString(36);
  }

  // The key of a program: its fragment shader's and its vertex shader's.
  function id(prog) { return (prog.cloeverden_keys || []).join(' '); }

  // A program the engine asked for that was not kept.
  function Asked(prog) {
    this.times = this.seen = 0;
    this.idle = 1;
    this.id = id(prog);
    this.texts = prog.cloeverden_texts;
    this.scene = prog.cloeverden_scene;
    this.depth = prog.cloeverden_depth;
  }
  Asked.prototype.text = function (i) { return this.texts[i]; };

  // The engine asks for a program that is not one of ours.
  function note(prog) {
    var name = id(prog);
    if (!/^\S+ \S+$/.test(name)) return;
    if (!known[name]) {
      known[name] = new Asked(prog);
      if (prog.cloeverden_scene && !over) same = false;
      if (!over) ahead.others++;
    } else if (leave(spare, known[name])) {
      ahead.used++;
    }
    count(known[name]);
  }

  // The engine asked for `one`, of the last start's or not. One let go of as the world came is kept on.
  function count(one) {
    if (!over) one.seen++;
    else if (one.idle) soon();
    one.idle = 0;
    known[one.id] = one;
  }

  function soon() {
    if (over && !keeping) keeping = setTimeout(write, LATER);
  }

  function write() {
    keeping = 0;
    if (!texts.write(Object.keys(known).map(function (name) { return known[name]; }), ahead.light)) soon();
  }

  // The last start's programs are there (web_texts.js), as a rule before the engine is. They wait for a frame of the page: the
  // browser's graphics process is up then, and asked before, the page would stand till it is (0.8 s in a browser just opened).
  function early(programs) {
    if (!programs.length) return;
    if (document.getElementById('canvas')) requestAnimationFrame(function () { start(programs); });
    else document.addEventListener('DOMContentLoaded', function () { early(programs); });
  }

  // The page has them built from here on.
  function start(programs) {
    var canvas = document.getElementById('canvas');
    context = gl_context.call(canvas, 'webgl2', WANTED);
    if (!context) return;
    // With nothing under way no one else would see it (`pump`), and the engine would come to a dead one.
    canvas.addEventListener('webglcontextlost', lose);
    programs.forEach(function (one) {
      var before = known[one.id];
      one.weight = weigh(one);
      one.seen = before ? before.seen : 0;
      if (one.seen) {
        // The engine was quicker, and has it already.
        ahead.used += Math.min(one.seen, Math.max(1, one.times));
        ahead.others--;
      }
      known[one.id] = one;
    });
    programs.sort(function (a, b) { return !a.times - !b.times || a.scene - b.scene || a.weight - b.weight; });
    // One asked for twice is built twice, one after the other: the browser then still has it.
    programs.forEach(function (one) {
      for (var i = one.seen; i < Math.max(1, one.times); i++) spare.push(one);
    });
    ahead.kept = ahead.used + spare.length;
    same = true;
    alone = !engine;
    if (!heard && engine) gently(LIGHT);
    else if (busy()) later();
  }

  // The engine asks for the context of its canvas, to be as `wanted`.
  function taken(wanted) {
    Object.keys(WANTED).forEach(function (what) {
      if (wanted && wanted[what] !== WANTED[what]) {
        console.error('SHADER ERROR: the engine asks for a context with ' + what + ' ' + wanted[what] + ', tools/web_programs.js would make it with ' + WANTED[what]);
      }
    });
    engine = true;
    if (!alone) return;
    alone = false;
    gently(LIGHT);
  }

  // How many ms the engine is thought to be on its way yet, by the strip the page shows of it (index.html).
  function coming(t) {
    var gone = document.getElementById('status-progress');
    gone = gone ? gone.position : 0;
    return gone > 0 ? t / gone - t : 0;
  }

  // Has the browser build a program of the last start's.
  function make(one) {
    var prog = context.createProgram(), late = prog.cloeverden_late = new Late(context);
    late.kept = one;
    late.weight = one.weight;
    [context.FRAGMENT_SHADER, context.VERTEX_SHADER].forEach(function (type, i) {
      var sh = gl_make.call(context, type);
      sh.cloeverden_text = one.text(i);
      late.shaders.push(sh);
      gl_attach.call(context, prog, sh);
    });
    ours.push(prog);
    submit(prog);
  }

  // One of ours is built: its shaders are not needed any more.
  function rest(prog) {
    var late = prog.cloeverden_late, gl = late.gl;
    late.there = true;
    gl.deleteSync(late.fence);
    late.fence = null;
    late.shaders.splice(0).forEach(function (sh) {
      gl.detachShader(prog, sh);
      gl.deleteShader(sh);
    });
  }

  // Nothing is under way, so what the engine will ask of the interface's programs is answered at once, and the browser's page
  // process keeps the answers: later they would wait for what is under way then.
  function ask() {
    ours.forEach(function (prog) {
      var late = prog.cloeverden_late, gl = late.gl;
      if (late.kept.scene || late.asked) return;
      late.asked = true;
      gl_program.call(gl, prog, gl.LINK_STATUS);
      gl_block.call(gl, prog, 'MaterialUniforms');
    });
  }

  // One of ours is not asked for any more.
  function drop(prog) {
    var late = prog.cloeverden_late, gl = late.gl;
    leave(ours, prog);
    leave(flying, prog);
    gl.deleteSync(late.fence);
    late.shaders.forEach(function (sh) { gl.deleteShader(sh); });
    gl_delete.call(gl, prog);
  }

  // The engine links one of ours (`twin`): it is the engine's from now on, or as one put off just now.
  function take(prog) {
    var late = prog.cloeverden_late, scene = late.kept.scene;
    leave(ours, prog);
    count(late.kept);
    late.kept = null;
    ahead.used++;
    prog.cloeverden_twin = true;
    if (!ahead.on || !scene) {
      // Its next question waits for the program, if it is not built yet. The interface's are not put off: the loading screen
      // draws with them.
      if (leave(flying, prog)) late.gl.deleteSync(late.fence);
      prog.cloeverden_late = null;
      return;
    }
    prog.cloeverden_ahead = true;
    ahead.asked++;
    put_off += late.weight;
    if (late.there) {
      ahead.built++;
      put_done += late.weight;
      built.push(prog);
    }
    later();
  }

  // The text of a shader held back goes to the browser.
  function compile(gl, sh) {
    gl_source.call(gl, sh, sh.cloeverden_text);
    sh.cloeverden_text = undefined;
    gl_compile.call(gl, sh);
  }

  function submit(prog) {
    var late = prog.cloeverden_late, gl = late.gl;
    late.shaders.forEach(function (sh) { compile(gl, sh); });
    gl_link.call(gl, prog);
    late.fence = gl.fenceSync(gl.SYNC_GPU_COMMANDS_COMPLETE, 0);
    gl.flush();
    late.given = performance.now();
    if (!ahead.began) ahead.began = late.given;
    flying.push(prog);
  }

  // Whether the browser is done with a program given to it.
  function landed(prog) {
    var late = prog.cloeverden_late, gl = late.gl;
    return blind || gl.getSyncParameter(late.fence, gl.SYNC_STATUS) === gl.SIGNALED
      && (!parallel || gl_program.call(gl, prog, COMPLETION_STATUS));
  }

  function leave(list, prog) {
    var at = list.indexOf(prog);
    if (at >= 0) list.splice(at, 1);
    return at >= 0;
  }

  // The program is the engine's from now on: what it asked and set of it is done. Waits for it if it is not built.
  function settle(prog) {
    var late = prog.cloeverden_late, gl = late.gl;
    gl.deleteSync(late.fence);
    if (!gl_program.call(gl, prog, gl.LINK_STATUS)) {
      ahead.failed++;
      console.error('SHADER ERROR: a program put off (tools/web_programs.js) was not built: ' + gl.getProgramInfoLog(prog)
        + late.shaders.map(function (sh) { return ' ' + gl.getShaderInfoLog(sh); }).join(''));
    }
    gl_use.call(gl, prog);
    // The tables index.js keeps of a program's uniforms (webglPrepareUniformLocationsBeforeFirstUse).
    var places = {}, names = {}, sizes = {};
    Object.keys(late.numbers).forEach(function (name) {
      var number = late.numbers[name];
      places[number] = gl_uniform.call(gl, prog, name);
      names[number] = name;
      sizes[name] = [1, number];
    });
    prog.uniformLocsById = places;
    prog.uniformArrayNamesById = names;
    prog.uniformSizeAndIdsByName = sizes;
    prog.uniformIdCounter = late.next;
    late.sets.forEach(function (s) {
      var place = places[s[0]];
      if (!place) return;
      if (typeof s[1] === 'number') gl.uniform1i(place, s[1]);
      else gl.uniform1iv(place, s[1]);
    });
    late.binds.forEach(function (to, i) {
      var at = gl_block.call(gl, prog, late.blocks[i]);
      if (at !== gl.INVALID_INDEX) gl_bind.call(gl, prog, at, to);
    });
    prog.cloeverden_late = null;
    gl_use.call(gl, current && (current.cloeverden_late || current.cloeverden_stub) ? null : current);
  }

  // The engine draws with a program that is not its own yet.
  function force(prog) {
    ahead.forced++;
    if (leave(queue, prog)) submit(prog);
    if (leave(flying, prog)) {
      ahead.built++;
      put_done += prog.cloeverden_late.weight;
    }
    leave(built, prog);
    settle(prog);
  }

  // Nothing will be drawn any more in the context the programs are made in: nothing is waited for.
  function lose() {
    queue.concat(flying, built).forEach(function (prog) { prog.cloeverden_late = null; });
    queue = [];
    flying = [];
    built = [];
    spare = [];
    ours = [];
    if (marked) {
      kept(String(Date.now() + WEEK));
      marked = false;
    }
    if (!alone) return;
    // The engine has not come yet: it finds another canvas, as good as new, with a context of its own.
    var canvas = context.canvas;
    alone = false;
    context = null;
    canvas.parentNode.replaceChild(canvas.cloneNode(false), canvas);
  }

  // Takes what the browser is done with.
  function land(t) {
    var from = flying.length ? flying[0].cloeverden_late.given : 0, weight = 0;
    while (flying.length && landed(flying[0])) {
      var prog = flying.shift(), late = prog.cloeverden_late;
      weight += late.weight;
      if (late.kept) {
        rest(prog);
      } else {
        ahead.built++;
        put_done += late.weight;
        built.push(prog);
      }
    }
    if (!weight) return;
    if (!flying.length) ask();
    if (from && (alone || !fast)) pace += ((t - Math.max(from, last)) / weight - pace) / 4;
    moved = last = t;
    shown = 0;
  }

  // Gives the browser what it may have now: behind the loading screen as many as it takes, what the engine asked for first;
  // behind the menu the lightest alone, unless it may take too long; and to a page still alone a few light ones or a heavy one.
  function give(t) {
    var times = parallel ? 2 : 1, weight = weights(flying);
    if (alone) {
      while (spare.length && (!flying.length || (weight + spare[0].weight) * pace <= 2 * LIGHT * times) && document.visibilityState === 'visible'
          && spare[0].weight * pace <= Math.max(LIGHT, coming(t))) {
        mark(true);
        weight += spare[0].weight;
        make(spare.shift());
      }
    } else if (!fast) {
      if (flying.length || shown < FRAMES || !queue.length && !spare.length) return;
      var one = queue.length ? queue.reduce(function (a, b) { return b.cloeverden_late.weight < a.cloeverden_late.weight ? b : a; }) : spare[0];
      if (weights([one]) * pace > most) return;
      moved = t;
      mark(true);
      if (leave(queue, one)) submit(one);
      else make(spare.shift());
    } else {
      // The land's making is waited for too, so what may be asked for in play has its turn when nothing else has.
      while ((queue.length || loading && same && spare.length && (due(spare[0]) || !flying.length && !built.length))
          && (flying.length < 2 * times || weight * pace < AT_ONCE * times)) {
        if (!flying.length) moved = t;
        weight += weights([queue[0] || spare[0]]);
        if (queue.length) submit(queue.shift());
        else make(spare.shift());
      }
    }
  }

  // Takes what is done and gives the browser more.
  function pump() {
    var t = performance.now();
    waiting = false;
    if (!busy()) {
      // The one under way was drawn with, or let go, before it was built.
      mark(false);
      return;
    }
    var gl = context || queue.concat(flying, built)[0].cloeverden_late.gl;
    if (parallel === null) parallel = !!gl.getExtension('KHR_parallel_shader_compile');
    if (gl.isContextLost()) {
      lose();
      return;
    }
    if (t - looked > AWAY) moved = t;
    looked = t;
    shown++;
    if (flying.length && t - moved > STUCK) blind = true;
    land(t);
    give(t);
    if ((!queue.length || !fast) && !flying.length && built.length) {
      // Nothing is under way, so the questions of it are answered at once.
      built.splice(0).forEach(settle);
      ahead.ended = performance.now();
      ahead.began = ahead.began || ahead.ended;
    }
    if (!flying.length) mark(false);
    ahead.held += performance.now() - t;
    if (busy()) later();
  }
  function later() {
    if (waiting) return;
    waiting = true;
    if (alone || fast) setTimeout(pump, flying.length || !alone ? 4 : 50);
    else frame = requestAnimationFrame(pump);
  }

  p.createShader = function (type) {
    var sh = gl_make.call(this, type);
    if (sh) sh.cloeverden_vertex = type === this.VERTEX_SHADER;
    return sh;
  };
  p.shaderSource = function (sh, text) {
    if (!sh || typeof text !== 'string') return gl_source.call(this, sh, text);
    sh.cloeverden_scene = text.indexOf('SceneData') >= 0;
    if (sh.cloeverden_scene) {
      if (text.indexOf('\n#define USE_RADIANCE_MAP\n') >= 0) {
        sh.cloeverden_stub = true;
        return undefined;
      }
      text = text.replace(TONEMAPPED, '\n');
      sh.cloeverden_depth = text.indexOf('\n#define MODE_RENDER_DEPTH') >= 0;
      if (sh.cloeverden_depth) text = text.replace(NO_PICTURE, '$1true');
    }
    sh.cloeverden_source = text;
    var name = sh.cloeverden_key = key(text);
    // Put off, or not to be built once more: one of ours has it.
    if (!(sh.cloeverden_scene && ahead.on) && !ours.some(function (one) { return one.cloeverden_late.kept.id.split(' ').indexOf(name) >= 0; })) {
      return gl_source.call(this, sh, text);
    }
    sh.cloeverden_text = text;
    return undefined;
  };
  p.compileShader = function (sh) {
    if (!sh || !sh.cloeverden_stub && sh.cloeverden_text === undefined) gl_compile.call(this, sh);
  };
  p.getShaderParameter = function (sh, what) {
    if (sh && (sh.cloeverden_stub || sh.cloeverden_text !== undefined) && what === this.COMPILE_STATUS) return true;
    return gl_shader.call(this, sh, what);
  };
  p.attachShader = function (prog, sh) {
    if (prog && sh && sh.cloeverden_stub && !prog.cloeverden_stub) {
      prog.cloeverden_stub = true;
      stubs.programs++;
    }
    if (prog && sh && sh.cloeverden_key) {
      var i = sh.cloeverden_vertex ? 1 : 0;
      (prog.cloeverden_keys = prog.cloeverden_keys || ['', ''])[i] = sh.cloeverden_key;
      (prog.cloeverden_texts = prog.cloeverden_texts || ['', ''])[i] = sh.cloeverden_source;
      prog.cloeverden_scene = sh.cloeverden_scene;
      prog.cloeverden_depth = !!sh.cloeverden_depth;
    }
    if (prog && sh && sh.cloeverden_text !== undefined) {
      var late = prog.cloeverden_late = prog.cloeverden_late || new Late(this);
      late.shaders.push(sh);
      late.chars += sh.cloeverden_text.length;
      late.depth = sh.cloeverden_depth;
    }
    return gl_attach.call(this, prog, sh);
  };
  // A program that hands its vertices back (the engine's particles) is not like another with the same texts.
  p.transformFeedbackVaryings = function (prog, names, mode) {
    if (prog) prog.cloeverden_keys = undefined;
    return gl_varyings.call(this, prog, names, mode);
  };
  p.linkProgram = function (prog) {
    if (!prog) return gl_link.call(this, prog);
    if (prog.cloeverden_stub) return undefined;
    var late = prog.cloeverden_late, gl = this;
    if (late && late.kept) {
      take(prog);
      return undefined;
    }
    note(prog);
    prog.cloeverden_texts = undefined;
    if (late && !(ahead.on && prog.cloeverden_scene)) {
      // Held back for a text one of ours has too, but with another beside it.
      late.shaders.forEach(function (sh) { compile(gl, sh); });
      prog.cloeverden_late = late = null;
    }
    if (!late) return gl_link.call(this, prog);
    prog.cloeverden_ahead = true;
    late.weight = weigh(late);
    put_off += late.weight;
    ahead.asked++;
    queue.push(prog);
    later();
    return undefined;
  };
  p.getProgramParameter = function (prog, what) {
    if (prog && (prog.cloeverden_late || prog.cloeverden_stub)) {
      if (what === this.LINK_STATUS) return true;
      if (what === this.ACTIVE_UNIFORMS) return 0;
    }
    return gl_program.call(this, prog, what);
  };
  p.getUniformBlockIndex = function (prog, name) {
    if (prog && prog.cloeverden_stub) return this.INVALID_INDEX;
    var late = prog && prog.cloeverden_late;
    return late ? late.blocks.push(name) - 1 : gl_block.call(this, prog, name);
  };
  p.uniformBlockBinding = function (prog, at, to) {
    var late = prog && prog.cloeverden_late;
    if (late) late.binds[at] = to;
    else gl_bind.call(this, prog, at, to);
  };
  p.deleteProgram = function (prog) {
    if (prog && prog.cloeverden_late) {
      leave(queue, prog);
      if (leave(flying, prog) || leave(built, prog)) this.deleteSync(prog.cloeverden_late.fence);
    }
    return gl_delete.call(this, prog);
  };
  p.useProgram = function (prog) {
    current = prog;
    if (prog && prog.cloeverden_late && !ahead.on) force(prog);
    if (!prog || !prog.cloeverden_late && !prog.cloeverden_stub) gl_use.call(this, prog);
  };

  // The engine asks whether each picture it makes to draw into is whole. They always are, and the answer would wait for the
  // programs under way (1-2 s behind the loading screen each, 2026-12-25).
  p.checkFramebufferStatus = function (target) {
    return flying.length ? this.FRAMEBUFFER_COMPLETE : gl_whole.call(this, target);
  };

  // Whether a draw is made: none with a program put off, nor with a stub.
  function drawn() {
    if (!current) return true;
    if (current.cloeverden_late || ahead.asking && current.cloeverden_ahead) {
      ahead.skipped++;
      return false;
    }
    if (!current.cloeverden_stub) return true;
    if (++stubs.drawn === 1) {
      console.error('SHADER ERROR: a program left out (tools/web_programs.js, stubs) is drawn with: the game draws with a sky radiance map now');
    }
    return false;
  }
  var de = p.drawElements, da = p.drawArrays, dei = p.drawElementsInstanced, dai = p.drawArraysInstanced, dre = p.drawRangeElements;
  p.drawElements = function (a, b, c, d) { if (drawn()) de.call(this, a, b, c, d); };
  p.drawArrays = function (a, b, c) { if (drawn()) da.call(this, a, b, c); };
  p.drawElementsInstanced = function (a, b, c, d, e) { if (drawn()) dei.call(this, a, b, c, d, e); };
  p.drawArraysInstanced = function (a, b, c, d) { if (drawn()) dai.call(this, a, b, c, d); };
  p.drawRangeElements = function (a, b, c, d, e, f) { if (drawn()) dre.call(this, a, b, c, d, e, f); };
})();
