(function () {
  'use strict';
  // Put into the game's page by tools/web_patch.py, before web_programs.js: the texts of the shader programs the last
  // start of the game asked for, kept in the browser (IndexedDB), so that the next one may have them built from its first
  // seconds. A start with none kept takes those of the build (SHIPPED), and so does the first one after an update that
  // changed these: the game takes longest to come then, and they are built meanwhile.
  //
  // Together they are 12 million characters, as each holds the engine's hundred thousand, but of 8 500 different lines:
  // these are kept once, and of each program the numbers of its lines, 1.2 MB in all (2026-12-25), 0.2 as the site sends
  // the build's.
  //
  // A browser that keeps nothing (a private window, no room left) starts the game as if there were nothing kept.
  var BASE = 'cloeverden_shaders', STORE = 'programs', KEY = 'last';
  // The file of what a player's first start asks for, named by its content (tools/first_programs.mjs puts the name in, after
  // the export); '' in a build without one.
  var SHIPPED = window.cloeverden_first || '';
  // How it is written: what a page of another way has left is not read.
  var FORMAT = 1;
  // The lines' numbers are 16 bits wide. Past MANY_LINES all is written anew, without the lines no program has any more.
  var MOST_LINES = 65536, MANY_LINES = 30000;
  // The programs are written a few at a time, for TURN ms or one, as each takes a phone some of the game's frame, with PACE ms
  // between.
  var TURN = 4, PACE = 30;
  if (typeof indexedDB === 'undefined' && !SHIPPED) return;

  // The lines of the programs that are kept. A row for each of these says what web_programs.js knows it by and notes of it
  // (`id`, `scene`, `depth`, `times`, `idle`), how many characters its fragment shader's text and its vertex shader's have,
  // the numbers of their lines, and how many of these are the first one's.
  var lines = [];
  // Whether a pass that writes is under way.
  var writing = false;

  // A program that is kept.
  function Kept(row, of) {
    this.id = row.id;
    this.scene = row.scene;
    this.depth = row.depth;
    this.times = row.times;
    this.idle = row.idle;
    this.chars = row.chars;
    this.row = row;
    this.of = of;
  }
  // Its fragment shader's text (0), or its vertex shader's (1).
  Kept.prototype.text = function (i) {
    var out = [], numbers = this.row.numbers;
    for (var at = i ? this.row.first : 0; at < (i ? numbers.length : this.row.first); at++) out.push(this.of[numbers[at]]);
    return out.join('\n');
  };

  // Calls `use` with the store, for a pass that writes or not; `not` where there is none.
  function open(writes, use, not) {
    var ask;
    try {
      ask = indexedDB.open(BASE, 1);
    } catch (e) {
      not();
      return;
    }
    ask.onupgradeneeded = function () { ask.result.createObjectStore(STORE); };
    ask.onerror = not;
    ask.onsuccess = function () {
      var base = ask.result;
      try {
        var pass = base.transaction(STORE, writes ? 'readwrite' : 'readonly');
        pass.oncomplete = pass.onabort = function () { base.close(); };
        use(pass.objectStore(STORE));
      } catch (e) {
        base.close();
        not();
      }
    };
  }

  // Calls `use` with what is kept, null for nothing.
  function last(use) {
    function none() { use(null); }
    open(false, function (store) {
      var ask = store.get(KEY);
      ask.onerror = none;
      ask.onsuccess = function () { use(ask.result && ask.result.format === FORMAT ? ask.result : null); };
    }, none);
  }

  // Of the build's `set` what a start with this one's picture asks for: each of its programs says how often one with the
  // default picture does (`times[0]`), and one with the lightest, the shadows off (`times[1]`): as the page's address wants it
  // (Settings.use_page_quality), else as the last start had it. After them those of `mine`, what is kept, that are not among
  // them: what the update changed, and what only play or a world of the player's asks for. No loading waits for these, and
  // they are kept on only if they are asked for.
  function join(set, mine) {
    var picture = /[?&]quality=(\d)/.exec(location.search);
    var light = (picture ? picture[1] === '0' : mine && mine.light) ? 1 : 0;
    var among = {};
    lines = set.lines.split('\n');
    var programs = set.rows.filter(function (row) { return row.times[light] > 0; }).map(function (row) {
      among[row.id] = true;
      row.times = row.times[light];
      row.idle = 0;
      row.numbers = new Uint16Array(row.numbers);
      return new Kept(row, lines);
    });
    var old = mine ? mine.lines.split('\n') : [];
    (mine ? mine.rows : []).forEach(function (row) {
      if (among[row.id]) return;
      row.times = 0;
      row.idle = Infinity;
      programs.push(new Kept(row, old));
    });
    return programs;
  }

  var texts = window.cloeverden_texts = {
    // How many programs this page has written for the next start, 0 before.
    written: 0,
    // Whether what `read` handed out came with the build.
    shipped: false,
    // Hands `take` the programs that are kept or the build's, none where there are none: each with its `text(0)` and
    // `text(1)`, how many characters they have (`chars`), and `id`, `scene`, `depth`, `times` and `idle` as they were written.
    read: function (take) {
      last(function (mine) {
        function kept() {
          if (mine) lines = mine.lines.split('\n');
          take(mine ? mine.rows.map(function (row) { return new Kept(row, lines); }) : []);
        }
        if (!SHIPPED || mine && mine.from === SHIPPED) {
          kept();
          return;
        }
        fetch(SHIPPED).then(function (answer) { return answer.json(); }).then(function (set) {
          texts.shipped = true;
          take(join(set, mine));
        }, kept);
      });
    },
    // Keeps `programs`, like those `read` hands out, in place of all that is kept, for a player whose picture is the lightest
    // (`light`) or not. One whose texts are not kept yet is told from what is kept from then on, and lets its own go (`texts`,
    // 12 MB of all). False while the last ones are being written.
    write: function (programs, light) {
      if (writing) return false;
      writing = true;
      var rows = [], numbers = null;
      if (lines.length > MANY_LINES || !programs.some(function (one) { return one.of === lines; })) lines = [];
      function number(line) {
        if (!numbers) numbers = new Map(lines.map(function (text, i) { return [text, i]; }));
        var at = numbers.get(line);
        if (at === undefined) {
          at = lines.length;
          lines.push(line);
          numbers.set(line, at);
        }
        return at;
      }
      function put(one) {
        var both = [one.text(0), one.text(1)];
        var parts = both.map(function (text) { return text.split('\n').map(number); });
        Kept.call(one, {
          id: one.id, scene: one.scene, depth: one.depth, times: one.times, idle: one.idle, chars: both[0].length + both[1].length,
          first: parts[0].length, numbers: new Uint16Array(parts[0].concat(parts[1])),
        }, lines);
        one.text = Kept.prototype.text;
        one.texts = null;
      }
      function next() {
        var until = performance.now() + TURN;
        while (rows.length < programs.length) {
          var one = programs[rows.length], fresh = one.of !== lines;
          if (fresh) put(one);
          one.row.times = one.times;
          one.row.idle = one.idle;
          rows.push(one.row);
          if (fresh && performance.now() >= until) {
            setTimeout(next, PACE);
            return;
          }
        }
        writing = false;
        if (lines.length > MOST_LINES) return;
        open(true, function (store) {
          store.put({format: FORMAT, from: SHIPPED, light: !!light, lines: lines.join('\n'), rows: rows}, KEY).onsuccess = function () {
            texts.written = rows.length;
          };
        }, function () {});
      }
      next();
      return true;
    },
  };
})();
