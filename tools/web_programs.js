(function () {
  'use strict';
  // Put into the game's page by tools/web_patch.py, before the engine's script: which of the engine's shader programs
  // the browser builds, and when.
  //
  // Stubs. The engine asks for each shader's four programs with the sky's radiance map, which the game never has
  // (tools/web_patch.py): they are not built at all. The engine hears that they are; a draw with one is left out and
  // told on the console as a SHADER ERROR.
  //
  // Put off. A program linked while `on` (behind the loading screen, src/client/view/shader_queue.gd) is not built
  // then. The engine hears at once that it is, draws nothing with it and goes on making the world, and the browser
  // builds the programs one after another in its graphics process, where a phone's takes 16 s for all of them
  // (Adreno 840, 2026-12-23). No question is put to WebGL on the way: an answer waits for every program given before
  // it. What the engine asked and set of a program meanwhile (the places of its uniforms, the first values of the
  // textures' ones, the binding points of its blocks) is kept, and done once all are built. A program drawn with before
  // that is waited for, as each is without this.
  //
  // Behind the menu (src/client/view/world_ahead.gd) the same goes gently (`behind`): the picture of a phone stands while its
  // graphics process builds a program.
  //
  // `?nostub` in the page's address leaves all of it out, `?noahead` the putting off.
  if (typeof WebGL2RenderingContext === 'undefined' || location.search.indexOf('nostub') >= 0) return;

  // How many programs are given to the browser at once: two, so that it has the next one while the page is busy, and
  // up to MOST while they are light, HEAVY together (`weigh`); twice as many where it builds several at once.
  var MOST = 8, HEAVY = 40;
  // ms with nothing built after which the fences are not believed any more (a browser that never tells of one): the
  // programs are then asked for outright, as without this.
  var STUCK = 30000;
  // ms between two looks after which the page is taken to have been away, not the browser to be stuck.
  var AWAY = 2000;
  // Behind the menu, the frames of its picture between two programs.
  var FRAMES = 3;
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
  var gl_block = p.getUniformBlockIndex, gl_bind = p.uniformBlockBinding;

  var stubs = window.cloeverden_stubs = {programs: 0, drawn: 0};
  // The program the engine draws with now.
  var current = null;
  // The programs put off: not given to the browser yet, given, and built but not the engine's yet.
  var queue = [], flying = [], built = [];
  var waiting = false, moved = 0, looked = 0, blind = false;
  // Whether the browser is given as many as it takes (`begin`), or one at a time (`behind`), and the ms the next one may take
  // then: by its weight and `pace`, the ms a unit of it took of late (an Adreno 840's to begin with). The frames since the last.
  var fast = true, most = Infinity, pace = 6, shown = 0;
  // The frame `pump` waits for then, and whether BUILDING is set.
  var frame = 0, marked = false;
  // Whether the browser builds several at once and tells which are done (KHR_parallel_shader_compile), null till it is
  // asked.
  var parallel = null;

  // What the game's scripts see (ShaderQueue, WorldAhead).
  var ahead = {
    // Whether the programs linked now are put off.
    on: false,
    // Whether the frame under way only asks for programs: nothing is drawn with one that was put off, built since or not.
    asking: false,
    // Whether the engine's frame under way is one no one will see (`loop`): it need not draw.
    unseen: false,
    // Since `begin`: programs put off, built, not built for a fault, waited for as they were drawn with, draws left out;
    // when the first was given to the browser and when the last was done, and how long all this held the page (ms).
    asked: 0, built: 0, failed: 0, forced: 0, skipped: 0, began: 0, ended: 0, held: 0,
    // The weight of what was put off, and of what is built of it.
    weight: 0, done: 0,
    // Whether a page before this one died over a program behind the menu (BUILDING).
    died: died(),
    // A loading begins, or the menu's work: the count starts from what was not come to before it, and the browser is given
    // as many as it takes.
    begin: function () {
      ahead.asked = queue.length + flying.length;
      ahead.weight = weights(queue) + weights(flying);
      ahead.built = ahead.failed = ahead.forced = ahead.skipped = 0;
      ahead.began = ahead.ended = ahead.held = ahead.done = 0;
      if (!fast) {
        cancelAnimationFrame(frame);
        waiting = false;
        mark(false);
      }
      fast = true;
      most = Infinity;
      if (ahead.left()) later();
    },
    // Behind the menu, from now on: one program at a time, the lightest first, and only one thought to take `ms` at most;
    // with 0 none (the menu is in use, or a loading was left).
    behind: function (ms) {
      fast = false;
      most = ms;
      if (ahead.left()) later();
    },
    // How many are still to be built, of those that may be now.
    left: function () { return (most ? queue.length : 0) + flying.length + built.length; },
    // The engine's next frame (index.js, patched), true when it is seen to here. The browser gives the page no frame while
    // its graphics process builds a program, up to a second on a phone, so behind a loading screen the engine's loop goes by
    // a timer then.
    loop: function (step) {
      if (!fast || !ahead.left() || document.visibilityState !== 'visible') {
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
  if (location.search.indexOf('noahead') < 0) window.cloeverden_ahead = ahead;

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

  function weights(list) {
    return list.reduce(function (sum, prog) { return sum + prog.cloeverden_late.weight; }, 0);
  }

  function submit(prog) {
    var late = prog.cloeverden_late, gl = late.gl;
    late.shaders.forEach(function (sh) {
      gl_source.call(gl, sh, sh.cloeverden_text);
      sh.cloeverden_text = undefined;
      gl_compile.call(gl, sh);
    });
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
      ahead.done += prog.cloeverden_late.weight;
    }
    leave(built, prog);
    settle(prog);
  }

  // Behind the menu: the lightest of the programs left, unless it may take too long now.
  function next() {
    var least = queue.reduce(function (a, b) { return b.cloeverden_late.weight < a.cloeverden_late.weight ? b : a; });
    return least.cloeverden_late.weight * pace <= most ? least : null;
  }

  // Takes what is done and gives the browser more.
  function pump() {
    var t = performance.now();
    waiting = false;
    var all = queue.concat(flying, built);
    if (!all.length) {
      // The one under way was drawn with, or let go, before it was built.
      mark(false);
      return;
    }
    var gl = all[0].cloeverden_late.gl;
    if (parallel === null) parallel = !!gl.getExtension('KHR_parallel_shader_compile');
    if (gl.isContextLost()) {
      // Nothing will be drawn any more: nothing is waited for.
      all.forEach(function (prog) { prog.cloeverden_late = null; });
      queue = [];
      flying = [];
      built = [];
      if (marked) {
        kept(String(Date.now() + WEEK));
        marked = false;
      }
      return;
    }
    if (t - looked > AWAY) moved = t;
    looked = t;
    shown++;
    if (flying.length && t - moved > STUCK) blind = true;
    while (flying.length && landed(flying[0])) {
      var late = flying[0].cloeverden_late;
      moved = t;
      shown = 0;
      ahead.built++;
      ahead.done += late.weight;
      if (!fast && late.given) pace += ((t - late.given) / late.weight - pace) / 4;
      built.push(flying.shift());
    }
    if (!fast) {
      var prog = queue.length && !flying.length && shown >= FRAMES ? next() : null;
      if (prog) {
        moved = t;
        mark(true);
        leave(queue, prog);
        submit(prog);
      }
    }
    var weight = weights(flying), times = parallel ? 2 : 1;
    while (fast && queue.length && (flying.length < 2 * times || flying.length < MOST * times && weight < HEAVY * times)) {
      if (!flying.length) moved = t;
      weight += queue[0].cloeverden_late.weight;
      submit(queue.shift());
    }
    if ((!queue.length || !fast) && !flying.length && built.length) {
      // Nothing is under way, so the questions of it are answered at once.
      built.splice(0).forEach(settle);
      ahead.ended = performance.now();
    }
    if (!flying.length) mark(false);
    ahead.held += performance.now() - t;
    if (ahead.left()) later();
  }
  function later() {
    if (waiting) return;
    waiting = true;
    if (fast) setTimeout(pump, 4);
    else frame = requestAnimationFrame(pump);
  }

  p.shaderSource = function (sh, text) {
    if (typeof text !== 'string' || text.indexOf('SceneData') < 0) return gl_source.call(this, sh, text);
    if (text.indexOf('\n#define USE_RADIANCE_MAP\n') >= 0) {
      sh.cloeverden_stub = true;
      return undefined;
    }
    text = text.replace(TONEMAPPED, '\n');
    sh.cloeverden_depth = text.indexOf('\n#define MODE_RENDER_DEPTH') >= 0;
    if (sh.cloeverden_depth) text = text.replace(NO_PICTURE, '$1true');
    if (!ahead.on) return gl_source.call(this, sh, text);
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
    if (prog && sh && sh.cloeverden_text !== undefined) {
      var late = prog.cloeverden_late = prog.cloeverden_late || new Late(this);
      late.shaders.push(sh);
      late.chars += sh.cloeverden_text.length;
      late.depth = sh.cloeverden_depth;
    }
    return gl_attach.call(this, prog, sh);
  };
  p.linkProgram = function (prog) {
    if (prog && prog.cloeverden_stub) return undefined;
    if (!prog || !prog.cloeverden_late) return gl_link.call(this, prog);
    prog.cloeverden_ahead = true;
    prog.cloeverden_late.weight = weigh(prog.cloeverden_late);
    ahead.weight += prog.cloeverden_late.weight;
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
