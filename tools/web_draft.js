(function () {
  'use strict';
  // Put into the game's page by tools/web_patch.py: the files the game changed that the browser's store (IndexedDB) does
  // not have yet, kept as the page is hidden or left. What a page writes to IndexedDB as it closes or loads anew is
  // dropped with the page, a transaction already sent too: everything since the last autosave was lost so (2026-12-29).
  // localStorage is written at once and outlives the page. It holds about 5 million characters, so only the files that
  // wait go there, and only till a pass to the store has written them, by this page or, before the game reads its files,
  // by the next one.
  //
  // A draft is one text, all of it kept or none: a line of JSON (FORMAT, when, the files), then the files' bytes, a
  // character each. The files of one save are of one moment, so none of them is left out for want of room but those the
  // world does without (EXTRA).
  var PREFIX = 'cloeverden_draft:', FORMAT = 1;
  // As much as is tried: more never fits.
  var MOST = 5200000;
  // The maps' regions, the copies kept of the worlds, the logs and the caches: left out of a draft that does not fit with them.
  var EXTRA = /\/(map|maps|backups|logs|journal|[^/]*cache[^/]*)\//;
  // Characters made of bytes in one call.
  var PIECE = 8192;
  // This page's draft: two pages of the game do not write over each other's.
  var key = PREFIX + Date.now().toString(36) + Math.random().toString(36).slice(2, 8);
  // How many drafts this page has kept, and whether the last one is there still.
  var count = 0, there = false;

  function text(bytes) {
    var out = '';
    for (var i = 0; i < bytes.length; i += PIECE) out += String.fromCharCode.apply(null, bytes.subarray(i, i + PIECE));
    return out;
  }

  function bytes(from, at, size) {
    var out = new Uint8Array(size);
    for (var i = 0; i < size; i++) out[i] = from.charCodeAt(at + i);
    return out;
  }

  function stat(FS, path) {
    try {
      return FS.stat(path);
    } catch (e) {
      return null;
    }
  }

  // What is at `path` now, a folder with all in it, into `files`: [path, time, mode, size], the mode 0 for what is gone.
  function collect(FS, path, now, files) {
    var is = stat(FS, path);
    if (!is) {
      files[path] = [path, now, 0, 0];
    } else if (FS.isDir(is.mode)) {
      files[path] = [path, is.mtime.getTime(), is.mode, 0];
      FS.readdir(path).forEach(function (name) {
        if (name !== '.' && name !== '..') collect(FS, path + '/' + name, now, files);
      });
    } else {
      files[path] = [path, is.mtime.getTime(), is.mode, is.size];
    }
  }

  function put(FS, files) {
    var size = files.reduce(function (sum, f) { return sum + f[3]; }, 0);
    if (size > MOST) return false;
    try {
      var body = files.map(function (f) { return f[3] ? text(FS.readFile(f[0])) : ''; }).join('');
      localStorage.setItem(key, JSON.stringify([FORMAT, Date.now(), files]) + '\n' + body);
      return true;
    } catch (e) {
      return false;
    }
  }

  // Keeps what is at `paths` now. The draft before it goes even when this one does not fit: an old one would put back an
  // older moment.
  function keep(FS, paths) {
    var files = {}, now = Date.now();
    paths.forEach(function (path) { collect(FS, path, now, files); });
    // A folder stands before what is in it.
    var all = Object.keys(files).sort().map(function (path) { return files[path]; });
    drop();
    if (!all.length) return true;
    count++;
    there = put(FS, all) || put(FS, all.filter(function (f) { return !EXTRA.test(f[0]); }));
    if (!there) console.warn('The files not saved yet do not fit into a draft');
    return there;
  }

  // The number of the draft that is there, 0 for none: a pass to the store that began after it holds all of it.
  function kept() {
    return there ? count : 0;
  }

  // The draft goes, if it is still the one numbered `which` (any without it).
  function drop(which) {
    if (!there || which && which !== count) return;
    there = false;
    remove(key);
  }

  function remove(name) {
    try {
      localStorage.removeItem(name);
    } catch (e) { /* a browser that keeps nothing */ }
  }

  function erase(FS, path) {
    var is = stat(FS, path);
    if (!is) return;
    if (!FS.isDir(is.mode)) {
      FS.unlink(path);
      return;
    }
    FS.readdir(path).forEach(function (name) {
      if (name !== '.' && name !== '..') erase(FS, path + '/' + name);
    });
    FS.rmdir(path);
  }

  // Puts the files of a draft into the folder `root`, those that are not newer there; the paths changed go to `changed`.
  function restore(FS, root, draft, changed) {
    var end = draft.indexOf('\n');
    var head = JSON.parse(draft.slice(0, end));
    if (head[0] !== FORMAT) return;
    var at = end + 1;
    head[2].forEach(function (f) {
      var path = f[0], time = f[1], mode = f[2], size = f[3], from = at;
      at += size;
      if (path.indexOf(root + '/') !== 0) return;
      var is = stat(FS, path);
      if (!mode) {
        if (is && (FS.isDir(is.mode) || is.mtime.getTime() <= time)) {
          changed.push(path);
          erase(FS, path);
        }
        return;
      }
      if (FS.isDir(mode)) {
        FS.mkdirTree(path);
      } else {
        if (is && is.mtime.getTime() > time) return;
        FS.mkdirTree(path.slice(0, path.lastIndexOf('/')));
        FS.writeFile(path, bytes(draft, from, size), { canOwn: true });
        FS.chmod(path, mode);
        FS.utime(path, time, time);
      }
      changed.push(path);
    });
  }

  // Puts the drafts that pages before this one left into `root`, the oldest first, once the store's files are there.
  // Gives the paths changed and the drafts' names, for `done` once the store has these.
  function take(FS, root) {
    var names = [], changed = [];
    try {
      for (var i = 0; i < localStorage.length; i++) {
        var name = localStorage.key(i);
        if (name.indexOf(PREFIX) === 0 && name !== key) names.push(name);
      }
    } catch (e) {
      return { names: [], paths: [] };
    }
    names.sort();
    names.forEach(function (name) {
      try {
        restore(FS, root, localStorage.getItem(name) || '', changed);
      } catch (e) {
        console.warn('A draft of the files could not be read: ' + e);
      }
    });
    if (changed.length) console.log('Put back from the last page\'s draft: ' + changed.length + ' files');
    return { names: names, paths: changed };
  }

  function done(names) {
    names.forEach(remove);
  }

  window.cloeverden_draft = { keep: keep, kept: kept, drop: drop, take: take, done: done };

  // As the page goes, whatever scene the game is in; the world's save calls it again with its own files (save_game.gd).
  function hide() {
    if (window.cloeverden_fs_sync) window.cloeverden_fs_sync();
  }
  document.addEventListener('visibilitychange', function () {
    if (document.visibilityState === 'hidden') hide();
  });
  window.addEventListener('pagehide', hide);
})();
