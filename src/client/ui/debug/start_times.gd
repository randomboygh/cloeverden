extends RefCounted
## Where the start of the game goes, for the line «Loading» of «Аналитика» → «Система»
## (DiagReport) and the last starts kept on the device (FILE): on the web
## the page and its two downloads (the engine's wasm and the game's pck, from the network
## or the browser's cache), then in the engine the graphics, the game's scripts compiled,
## the modules built, the main menu, and the world near the player built. Each step is
## marked once per scene (mark) in the engine's msec; the page's moments come from the
## browser's own timings (`performance`), the moment the graphics were up from the
## engine's line «OpenGL API» caught by the page (export_presets.cfg, `cloeverden_start`).

const Content := preload("res://src/shared/content/content.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const ShaderEntries := preload("res://src/client/view/shaders/shader_entries.gd")

## The last starts kept, the newest first, a line each.
const FILE := "user://starts.txt"
const KEEP := 6
## How long each part of the last loading took (msec, see keep_parts; the last one that built its shaders anew apart),
## the shaders kept built since (keep_shaders), and the shares of the loading screen's strip the parts take before any
## loading was kept.
const PARTS_FILE := "user://load_parts.cfg"
const SHADERS := "res://shaders"
## Scripts compiled slower than this on a computer's browser: its code runs uncompiled, some 20 times slower (slow_code).
## All of the game's take 3 to 7 s there, those of the menu's own scene a seventh of that.
const SLOW_SCRIPTS_MS := 40000.0
const SLOW_MENU_MS := 6000.0
## `rest` is the share of the rest of the game's scripts, loaded behind the menu's own scene (Rest), where it is part of
## the loading.
const DEFAULT_SHARES := {"rest": 0.3, "setup": 0.08, "build": 0.6, "warm": 0.12, "settle": 0.2}
const ANEW_SHARES := {"setup": 0.04, "build": 0.22, "warm": 0.7, "settle": 0.04}

## The steps of this scene's start: name → Time.get_ticks_msec when it ended.
static var marks := {}
## When main.gd was compiled with every script it loads (msec): set by main.gd's own
## static var, which the engine fills right after compiling it.
static var compiled_ms := -1
## How long the rest of the game took behind the menu's own scene (rest.gd), 0 where all came at once; how long the player
## waited for it, and whether for a window of the menu (`waited_apart`: the time of the world, asked for later, holds
## none of it).
static var rest_ms := 0
static var waited_ms := 0
static var waited_apart := false
## The start began in the menu's own scene: `compiled_ms` holds that one's scripts alone.
static var menu_first := false
## The scene was started again (another world, a server): the page's part is not new.
static var again := false
## The page's timings, read once (page): {} off the web.
static var _page := {}
static var _page_read := false
## How long the land of the spawn took to lay out (msec), before the chunks.
static var spawn_ms := 0
## The world's chunks near the player: generated and meshed (msec).
static var chunks_ms := 0
static var mesh_ms := 0
## What the line of this start kept in FILE holds already (keep, add_to_kept): "start", then what was added.
static var _kept := {}
## Whether this start builds the shaders anew (shaders_anew), not asked yet at first.
static var _anew: Variant = null


## A new scene starts, its script compiled at `compiled` (msec): its steps are marked anew. The menu's own scene
## (`its_menu`) is the only one of a start that gives way to another in the middle: Main made behind it goes on with these.
static func begin(compiled: int, its_menu := false) -> void:
	compiled_ms = compiled
	menu_first = its_menu
	rest_ms = 0
	waited_ms = 0
	waited_apart = false
	again = marks.has("scene")
	marks = {"scene": Time.get_ticks_msec()}
	spawn_ms = 0
	chunks_ms = 0
	mesh_ms = 0


## Step `step` of this scene ended now (only its first time counts).
static func mark(step: String) -> void:
	if not marks.has(step):
		marks[step] = Time.get_ticks_msec()


## The browser's timings of the page, msec since it was opened: `html`, `wasm` and `pck`
## [end, bytes, bytes over the network, bytes the page itself had kept], `engine` (the engine's clock began),
## `gl` (the graphics were up), `cores`.
static func page() -> Dictionary:
	if _page_read or not OS.has_feature("web"):
		return _page
	_page_read = true
	var js: Variant = JavaScriptBridge.eval("""(function () {
		'use strict';
		var r = {now: performance.now(), cores: navigator.hardwareConcurrency || 0};
		var n = performance.getEntriesByType('navigation')[0];
		r.html = n ? n.responseEnd : 0;
		// Where the page's own wait went: a service worker started, the request sent, the answer begun.
		r.nav = n ? [n.workerStart || 0, n.requestStart || 0, n.responseStart || 0] : [];
		performance.getEntriesByType('resource').forEach(function (e) {
			var k = /\\.wasm(\\?|$)/.test(e.name) ? 'wasm' : (/\\.pck(\\?|$)/.test(e.name) ? 'pck' : '');
			if (!k) return;
			// The pack may have come in parts, each a file (tools/web_cache.js).
			var d = r[k] || [0, 0, 0];
			r[k] = [Math.max(d[0], e.responseEnd), d[1] + (e.encodedBodySize || e.decodedBodySize), d[2] + e.transferSize];
		});
		if (window.cloeverden_start && window.cloeverden_start.gl) r.gl = window.cloeverden_start.gl;
		// The wasm from the page's own cache (tools/web_cache.py) leaves no resource timing.
		if (!r.wasm && window.cloeverden_start && window.cloeverden_start.wasm) r.wasm = [window.cloeverden_start.wasm, 0, 0];
		// The rest of the pack, or all of it, that the page had: when the engine had the last of it, and the bytes.
		if (window.cloeverden_start && window.cloeverden_start.pck) {
			var kept = window.cloeverden_start.pck;
			r.pck = [kept[0], r.pck ? r.pck[1] : 0, r.pck ? r.pck[2] : 0, kept[1]];
		}
		return JSON.stringify(r);
	})()""", true)
	var parsed: Variant = JSON.parse_string(str(js)) if js != null else null
	if parsed is Dictionary:
		_page = parsed
		# The engine's clock counts from its start: where that is on the page's.
		_page.engine = float(_page.now) - Time.get_ticks_msec()
	return _page


## Seconds of `ms`, one decimal.
static func _s(ms: float) -> String:
	return "%.1f" % (ms / 1000.0)


## A download: "wasm 9.2 МБ по сети" / "from cache", and when it ended.
static func _download(what: String, d: Array) -> String:
	if float(d[1]) <= 0.0:
		# Kept by the page itself (tools/web_cache.py): found there at this moment.
		return Lang.f("%s from memory by %s", [what, _s(float(d[0]))])
	var mb := float(d[1]) / 1048576.0
	# A file from the cache moves no bytes, or a few hundred for asking it is still fresh.
	var net := "over the net" if float(d[2]) > 4096.0 else "from cache"
	if d.size() > 3:
		# After an update: the changed parts, and the rest kept by the page.
		return Lang.f("%s %.1f MB %s, %.1f MB from memory by %s", [what, mb, net, float(d[3]) / 1048576.0, _s(float(d[0]))])
	return Lang.f("%s %.1f MB %s by %s", [what, mb, net, _s(float(d[0]))])


## The page's own wait: "(воркер 0.1, запрос 0.2, ответ 0.3)", the moments it began.
static func _nav(p: Dictionary) -> String:
	var n: Array = p.get("nav", [])
	if n.size() < 3:
		return ""
	var out := []
	if float(n[0]) > 0.0:
		out.append(Lang.f("worker %s", [_s(float(n[0]))]))
	out.append(Lang.f("request %s", [_s(float(n[1]))]))
	out.append(Lang.f("response %s", [_s(float(n[2]))]))
	return " (%s)" % ", ".join(out)


## How long the scripts compiled before the first scene took (msec: the menu's own, `menu_first`, or all of the game's),
## past the graphics and the mods' data; -1 when not measured (a scene started again).
static func scripts_ms() -> float:
	if compiled_ms < 0 or again:
		return -1.0
	var p := page()
	var gl: float = float(p.gl) - float(p.engine) if p.has("gl") else 0.0
	return maxf(0.0, compiled_ms - gl - Content.read_ms - Content.load_ms)


## The browser on a computer runs the game's code many times slower than it can: Edge's
## «Enhance your security on the web» turns its compiler (JIT) off, and the scripts
## compiled in 27 s instead of 1.3 (2026-11-11), the world was built in 387 s.
static func slow_code() -> bool:
	if not OS.has_feature("web") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		return false
	return scripts_ms() > (SLOW_MENU_MS if menu_first else SLOW_SCRIPTS_MS)


## The engine's steps one after another: each with how long it took, from the engine's
## start (msec 0 of its clock); `full` names the mods' records too.
static func _steps(full := true) -> Array:
	var out := []
	var at := 0.0
	var p := page()
	if p.has("gl") and not again:
		var gl: float = float(p.gl) - float(p.engine)
		out.append(Lang.f("graphics %s", [_s(gl)]))
		at = gl
	if compiled_ms >= 0 and not again:
		# The mods' data is read and loaded while the scripts compile (Materials' static
		# init asks for it); off the web the engine's own start is in the scripts too.
		var mods := Content.read_ms + Content.load_ms
		out.append("%s %s" % ["scripts" if at > 0.0 else "engine and scripts", _s(maxf(0.0, compiled_ms - at - mods))])
		if full:
			# Files from Content.PARSED (parsed when the game was built) of all read.
			out.append(Lang.f("mod data %s (%d records: read %d ms, load %d ms, prebuilt files %d of %d)", [_s(mods),
				Content.record_count(), roundi(Content.read_ms), roundi(Content.load_ms), Content.cached_files,
				Content.cached_files + Content.parsed_files]))
		else:
			out.append(Lang.f("mods %s", [_s(mods)]))
		at = compiled_ms
	var scene: float = marks.get("scene", at)
	if not again:
		out.append(Lang.f("scene %s", [_s(scene - at)]))
	at = scene
	for step: Array in [["modules", "modules"], ["menu", "menu"]]:
		if marks.has(step[0]):
			out.append("%s %s" % [step[1], _s(marks[step[0]] - at)])
			at = marks[step[0]]
	return out


## «Загрузка»: from the page's opening (on the web) through the engine's steps to the
## world, with the cores of the device.
static func line() -> String:
	var parts := []
	var p := page()
	if not p.is_empty() and not again:
		parts.append(Lang.f("page %s%s", [_s(float(p.get("html", 0.0))), _nav(p)]))
		for k: String in ["wasm", "pck"]:
			if p.has(k):
				parts.append(_download(k, p[k]))
		parts.append(Lang.f("engine from %s", [_s(float(p.engine))]))
	elif again:
		parts.append("scene again")
	parts.append_array(_steps())
	if rest_ms > 0:
		parts.append(Lang.f("the rest behind the menu %s", [_s(rest_ms)]))
	var wait := "wait for the rest %s" % _s(waited_ms) if waited_ms > 0 else ""
	if wait != "" and waited_apart:
		parts.append(wait)
	if marks.has("world"):
		# From the moment the world was asked for (the menu's choice), not the scene's start.
		var from: float = marks.get("load", marks.get("modules", marks.scene))
		var w := Lang.f("world %s (%sspawn %s, chunks %s, meshes %s", [_s(marks.world - from),
			wait + ", " if wait != "" and not waited_apart else "", _s(spawn_ms), _s(chunks_ms), _s(mesh_ms)])
		if marks.has("ready"):
			# The shaders built ahead and the first frames, until the world showed.
			w += Lang.f(", first frames %s", [_s(maxf(0.0, marks.ready - marks.world))])
		parts.append(w + ")")
	var total := ""
	if marks.has("menu"):
		total = Lang.f(", to menu %s s", [_s(_on_page(marks.menu))])
	return Lang.f("Loading, s: %s%s%s", [", ".join(parts), total, (Lang.f(", cores %d", [int(p.cores)])) if p.has("cores") else ""])


## Msec `ms` of the engine's clock on the page's (the same off the web).
static func _on_page(ms: float) -> float:
	var p := page()
	return ms + (float(p.engine) if p.has("engine") and not again else 0.0)


## The main menu shows: this start is kept as a short line in FILE, the newest first. Its world may come only in a scene
## started again (another world, the benchmark begun from the menu), or never: what comes later is added to the line.
static func keep() -> void:
	if again or _kept.has("start"):
		return
	_kept.start = true
	var short := Lang.f("%s: to menu %s s (%s)", [Time.get_datetime_string_from_system().replace("T", " ").left(16),
		_s(_on_page(marks.get("menu", marks.get("world", marks.get("scene", 0))))), ", ".join(_steps(false))])
	var lines := past()
	lines.push_front(short)
	_write(lines)


## A world is built, `what` it is ("world", the benchmark's told apart): the first one's time goes to this start's line.
static func keep_world(what := "world") -> void:
	# Straight into a world (a server's link), no menu before it.
	keep()
	add_to_kept(what, ", %s %s s" % [what,
		_s(marks.world - marks.get("load", marks.get("modules", marks.scene)))])


## Adds `more` (", warm-up 31.2 s") to this start's line kept in FILE, once for each `what`.
static func add_to_kept(what: String, more: String) -> void:
	if not _kept.has("start") or _kept.has(what):
		return
	var lines := past()
	if lines.is_empty():
		return
	_kept[what] = true
	lines[0] = str(lines[0]) + more
	_write(lines)


static func _write(lines: Array) -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(lines.slice(0, KEEP)))


## The starts kept before this one, the newest first: without this one's line while «System» tells it as the loading's;
## in a scene started again (the benchmark's report) that tells the scene alone, so the line stays.
static func before() -> Array:
	var all := past()
	return all.slice(1) if _kept.has("start") and not again else all


## The starts kept before, the newest first (this one too once kept).
static func past() -> Array:
	if not FileAccess.file_exists(FILE):
		return []
	return Array(FileAccess.get_file_as_string(FILE).split("\n", false))


## Whether the device has the game's shaders still to build: it keeps them built, but from other ones or for another
## graphics driver (the first start, the first after an update of either), and none was warmed up since. Never in the
## browser, which keeps none: there every start builds them.
static func shaders_anew() -> bool:
	if _anew == null:
		var cfg := ConfigFile.new()
		cfg.load(PARTS_FILE)
		_anew = not OS.has_feature("web") and cfg.get_value("shaders", "key", "") != _shaders_key()
	return _anew


## The shaders are built and kept on the device (the warm-up is over). Whether they are others than an earlier start
## kept: not at the very first start, nor at the one after forget_shaders.
static func keep_shaders() -> bool:
	if OS.has_feature("web"):
		return false
	_anew = false
	var key := _shaders_key()
	return not _keep_key(key) in ["", key]


## What was kept of them is gone (Leftovers): the next start builds them anew.
static func forget_shaders() -> void:
	_keep_key("")


## The key kept before.
static func _keep_key(key: String) -> String:
	var cfg := ConfigFile.new()
	cfg.load(PARTS_FILE)
	var was := str(cfg.get_value("shaders", "key", ""))
	cfg.set_value("shaders", "key", key)
	cfg.save(PARTS_FILE)
	return was


## What the shaders kept built are built from: their code (the engine's own names for it where the build has them), the
## engine and the graphics driver.
static func _shaders_key() -> String:
	var code := ""
	if FileAccess.file_exists(ShaderEntries.NAMES):
		code = FileAccess.get_md5(ShaderEntries.NAMES)
	else:
		for file in DirAccess.get_files_at(SHADERS):
			code += FileAccess.get_md5(SHADERS.path_join(file))
	return " · ".join([code.md5_text(), Engine.get_version_info().string, RenderingServer.get_video_adapter_name(),
		RenderingServer.get_video_adapter_api_version()])


## The share of the loading screen's strip each of `parts` takes: what it took of the
## time the last loading (keep_parts), else DEFAULT_SHARES; a part never under 3 %. With `anew` by the last loading
## that built the shaders anew, else ANEW_SHARES.
static func part_shares(parts: Array, anew := false) -> Dictionary:
	var section := "ms_anew" if anew else "ms"
	var usual := ANEW_SHARES if anew else DEFAULT_SHARES
	var cfg := ConfigFile.new()
	var kept := cfg.load(PARTS_FILE) == OK
	var ms := {}
	var total := 0.0
	# A part with no time kept (the first loading; one that loads what others did not) takes its usual share.
	var usually := 0.0
	for p: String in parts:
		ms[p] = maxf(float(cfg.get_value(section, p, 0.0)), 0.0) if kept else 0.0
		total += ms[p]
		if ms[p] == 0.0:
			usually += float(usual.get(p, 0.1))
	var shares := {}
	var sum := 0.0
	for p: String in parts:
		var share := float(usual.get(p, 0.1))
		if ms[p] > 0.0:
			share = ms[p] / total * maxf(1.0 - usually, 0.1)
		shares[p] = maxf(share, 0.03)
		sum += shares[p]
	for p: String in parts:
		shares[p] /= sum
	return shares


## How long part `part` took the last loading (msec), `fallback` if none was kept.
static func last_part_ms(part: String, fallback: float) -> float:
	var cfg := ConfigFile.new()
	if cfg.load(PARTS_FILE) != OK:
		return fallback
	var v := float(cfg.get_value("ms", part, 0.0))
	return v if v > 0.0 else fallback


## Keeps how long each part of this loading took (msec by part), for the next one (`anew`: the next that builds the
## shaders anew).
static func keep_parts(times: Dictionary, anew := false) -> void:
	var section := "ms_anew" if anew else "ms"
	var cfg := ConfigFile.new()
	cfg.load(PARTS_FILE)
	# The rest of the scripts loads once a start: a world loaded later keeps its time.
	var rest: Variant = cfg.get_value(section, "rest", 0)
	if cfg.has_section(section):
		cfg.erase_section(section)
	for p: String in {"rest": rest}.merged(times, true):
		cfg.set_value(section, p, int(times.get(p, rest)))
	cfg.save(PARTS_FILE)
