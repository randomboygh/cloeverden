extends RefCounted
## The report «Отправить отчёт» shows, copies and opens GitHub with (ReportWindow, docs/systems/logs.md): of the last run,
## which crashed (LastLog.crashed), or of this one after a long freeze (`froze`). All of it is of the anonymous part of the
## journal (docs/PRIVACY.md) but the player's own words. Its texts are internal, in English (decision 186). «Прошлый
## запуск» of «Аналитика» (DiagReport) tells the last run from here too. The menu's own scene (start.gd) makes it: only
## what that scene has loaded anyway is preloaded here.

const Protocol := preload("res://src/shared/net/protocol.gd")
const Journal := preload("res://src/shared/log/journal.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const LastLog := preload("res://src/client/ui/last_log.gd")
const LoadTrace := preload("res://src/client/common/load_trace.gd")
const StartTimes := preload("res://src/client/ui/start_times.gd")
const GlWatch := preload("res://src/client/ui/gl_watch.gd")
const UiFit := preload("res://src/client/common/ui_fit.gd")

## Where a new issue is made, with the form FORM (`.github/ISSUE_TEMPLATE/`), which puts the label `crash` on it; its
## field `short` takes the short part of the report, `report` waits for the whole of it.
const REPO := "randomboygh/cloeverden"
const FORM := "crash.yml"
## The longest link: a longer one is lost on the way through GitHub's signing in (about 4800 letters, measured
## 2026-12-22), and Windows opens none over 2048.
const LINK_MOST := 4000
const LINK_MOST_WINDOWS := 2000
## From the run told of: its errors, its last lines, and the longest of them.
const ERRORS := 30
const LINES := 40
const LINE_MOST := 400
## How much of the error stands in the issue's title.
const SIGNATURE := 80

var game
## How long this run stood still, seconds; 0: the report is of the last run, which crashed.
var froze := 0
var _run := {}


func _init(g, seconds := 0) -> void:
	game = g
	froze = seconds
	_run = this_run() if froze > 0 else last_run()


## The whole report, `words` the player's answer to «Что случилось?».
func text(words := "") -> String:
	var parts := [head()]
	if words.strip_edges() != "":
		parts.append("What happened: %s" % words.strip_edges())
	parts.append("## Device\n%s" % "\n".join(device()))
	parts.append("## %s\n%s" % ["This run" if froze > 0 else "The last run", "\n".join(told(_run))])
	return "\n\n".join(parts)


## Its first line: the build, what happened, when it is told.
func head() -> String:
	var info: Dictionary = Protocol.build_info()
	return "# %s %s · %s · %s · %s" % [Protocol.game_name(), info.get("version", "dev"), info.get("commit", "?"),
		"froze for %d s" % froze if froze > 0 else "crashed", Time.get_datetime_string_from_system(false, true)]


## The device, the system, what the picture is drawn with and how, the start before.
func device() -> Array:
	var screen := DisplayServer.screen_get_size()
	var out := ["%s, %s, screen %dx%d, %s" % [OS.get_name(), OS.get_model_name(), screen.x, screen.y,
		RenderingServer.get_video_adapter_name()], processor()]
	if OS.has_feature("web"):
		out.append("%s; draws with %s%s" % [browser(), GlWatch.renderer(), " (software, no graphics card)" if GlWatch.software() else ""])
	var values: Dictionary = game.settings.values
	var graphics := []
	for k: String in ["auto_quality"] + game.settings.QUALITIES[0].keys():
		if values.has(k):
			graphics.append("%s %s" % [k, values[k]])
	out.append("Language: %s; graphics: %s" % [Lang.code, ", ".join(graphics)])
	var before := StartTimes.before()
	if not before.is_empty():
		out.append("The start before: %s" % before[0])
	return out


## The address of a new issue: the form, the title, and the short part of the report, as many of the run's last lines in
## it as the link takes.
func link() -> String:
	var most := LINK_MOST_WINDOWS if OS.has_feature("windows") else LINK_MOST
	var out := _link_with(0)
	for n in range(1, _run.tail.size() + 1):
		var longer := _link_with(n)
		if longer.length() > most:
			break
		out = longer
	return out.left(most)


func _link_with(lines: int) -> String:
	var said := short(lines)
	var out := "https://github.com/%s/issues/new?template=%s&title=%s&short=%s" % [REPO, FORM, title().uri_encode(), said.uri_encode()]
	# GitHub's app on a phone takes such links and knows no forms: it shows the title and the body.
	if UiFit.turns():
		out += "&body=" + ("```\n%s\n```\n\nThe whole report (it is in the clipboard, paste it here):\n" % said).uri_encode()
	return out


## The issue's title: what happened, the build, the system, the error with no numbers in it, so that the same crash of
## another player is found by it.
func title() -> String:
	return "%s %s %s: %s" % ["Freeze" if froze > 0 else "Crash", _run.version, _run.system, signature(_run)]


## The short part: the build, the device, the error, the last `lines` lines.
func short(lines: int) -> String:
	var error := _last_error(_run)
	var out := [head().trim_prefix("# "), device()[0], "Error: %s" % (text_of(error).strip_edges() if error != "" else "none told")]
	if lines > 0:
		out.append("Its last lines:")
		out.append_array(_run.tail.slice(-lines))
	return "\n".join(out)


## The last error run `run` told of, "" for none.
static func _last_error(run: Dictionary) -> String:
	for i in range(run.serious.size() - 1, -1, -1):
		if Journal.level_of(run.serious[i]) == Journal.ERROR:
			return run.serious[i]
	return ""


## What run `run` ended with, the same words for the same crash: its last error, SIGNATURE letters of it, "N" for every
## number, and the first of its places: "Can't allocate a texture of N (texture_2d_initialize, texture_storage.cpp)".
static func signature(run: Dictionary) -> String:
	var line := text_of(_last_error(run))
	if line == "":
		if not run.trace.is_empty():
			return "stopped loading at %s" % _no_numbers(run.trace[-1].get_slice(" s ", 1)).left(SIGNATURE)
		return "no error told"
	# "<error> (at <function> <file>:<line> < <function> <file>:<line>)" (JournalLogger).
	var at := line.rfind(" (at ")
	var out := _no_numbers(line if at < 0 else line.left(at)).left(SIGNATURE).strip_edges()
	if at < 0:
		return out
	var place := line.substr(at + 5).get_slice(" < ", 0).trim_suffix(")")
	return "%s (%s, %s)" % [out, place.get_slice(" ", 0), place.get_slice(" ", 1).get_slice(":", 0).get_file()]


## `line` with "N" for every number that is not a part of a name: "2048x2048" and "0x7f3a" are N, "texture_2d" stays.
static func _no_numbers(line: String) -> String:
	return RegEx.create_from_string("0x[0-9a-fA-F]+|(?<![A-Za-z_0-9])[0-9]+(?:[.,x][0-9]+)*").sub(line, "N", true)


## The run before this one as its journal's file and the engine's log of it tell it (Journal.previous, LastLog.tail; the
## file holds no entry about the player): {"head": the build, when it started, "version", "system", "ended": by quitting,
## "serious": its errors and warnings, the same one once, "tail": its last lines, the oldest first, "trace": the last
## steps of a loading that never ended (LoadTrace), "engine": the engine's own lines}.
static func last_run() -> Dictionary:
	var out := {"head": "", "version": "?", "system": OS.get_name(), "ended": false, "serious": [], "tail": [],
		"trace": Array(LoadTrace.previous), "engine": "", "kept": false}
	var file := Journal.previous()
	if file != "":
		out.kept = true
		var lines := FileAccess.get_file_as_string(file).strip_edges().split("\n")
		out.head = lines[0].trim_prefix("# client · ")
		# "client · Cloeverden 0.6.1704 · 3f9c2ab · started 2026-12-22 20:31:40 · Android" (Journal.begin).
		out.version = lines[0].get_slice(" · ", 1).get_slice(" ", 1)
		var anon := []
		var serious := {}
		for l: String in lines:
			var level := Journal.level_of(l)
			if l.begins_with("# ended"):
				out.ended = true
			if l.begins_with("#") or level.ends_with("*"):
				continue
			anon.append(l.left(LINE_MOST))
			if level == Journal.ERROR or level == Journal.WARN:
				# The same error again is told once, the last time it came.
				var key := l.strip_edges().split(" ", false, 1)[-1]
				serious.erase(key)
				serious[key] = l.left(LINE_MOST)
		out.serious = serious.values().slice(-ERRORS)
		out.tail = _without_fps(anon).slice(-LINES)
	out.engine = not_in(Journal.scrub(LastLog.tail()), out.tail)
	return out


## This run, as `last_run` tells one.
func this_run() -> Dictionary:
	var info: Dictionary = Protocol.build_info()
	var out := {"head": "started %s" % Journal.started_at, "version": info.get("version", "dev"), "system": OS.get_name(),
		"ended": false, "serious": [], "tail": [], "trace": [], "engine": "", "kept": true}
	var serious := {}
	var anon := []
	for e: Array in Journal.entries(false):
		var l := Journal.line(e).left(LINE_MOST)
		anon.append(l)
		if e[1] == Journal.ERROR or e[1] == Journal.WARN:
			serious.erase(e[3])
			serious[e[3]] = l
	out.serious = serious.values().slice(-ERRORS)
	out.tail = _without_fps(anon).slice(-LINES)
	return out


## Run `run`'s lines as the report tells them.
func told(run: Dictionary) -> Array:
	var out := [run.head] if run.head != "" else []
	if froze > 0:
		out.append("Its longest freezes:")
		out.append_array(game.freeze_log.lines("critical").slice(0, 5).map(func(l: Array) -> String: return l[1]))
	elif run.kept:
		out.append("It ended %s" % ("by quitting" if run.ended else "without quitting"))
	out.append("Its errors and warnings: %d" % run.serious.size())
	out.append_array(run.serious)
	if not run.trace.is_empty():
		out.append("Its loading of a world did not end; its last steps (seconds from the start of the loading):")
		out.append_array(run.trace)
	out.append("Its last lines:")
	out.append_array(run.tail)
	if run.engine != "":
		out.append("The engine's log of it, %s" % run.engine)
	return out


## `lines` with the minute's fps line (LastLog.FPS_LINE) only the last time.
static func _without_fps(lines: Array) -> Array:
	var last := -1
	for i in lines.size():
		if text_of(lines[i]).begins_with(LastLog.FPS_LINE):
			last = i
	var out := []
	for i in lines.size():
		if i == last or not text_of(lines[i]).begins_with(LastLog.FPS_LINE):
			out.append(lines[i])
	return out


## The text of journal line `l` ("  12.345 I perf: fps 40 | …" → "fps 40 | …"), as the
## engine's log printed it.
static func text_of(l: String) -> String:
	var at := l.find(": ")
	return l.substr(at + 2) if at >= 0 else l


## The engine's log `engine` (LastLog.tail: its name, then lines) without the lines the
## journal's last lines `tail` hold too (Journal prints its entries into it).
static func not_in(engine: String, tail: Array) -> String:
	if engine == "" or tail.is_empty():
		return engine
	var said := {}
	for l: String in tail:
		said[text_of(l)] = true
	var lines := engine.split("\n")
	var out := PackedStringArray([lines[0]])
	for l: String in lines.slice(1):
		if not said.has(l):
			out.append(l)
	return "\n".join(out)


## The processor and the device's memory: "CPU: Intel ..., 8 threads; memory 16.0 GB, free 7.2 GB"
## (what a browser does not tell is left out).
static func processor() -> String:
	var line := "CPU: %s, %d threads" % [OS.get_processor_name() if OS.get_processor_name() != "" else "?",
		OS.get_processor_count()]
	var mem := OS.get_memory_info()
	var total := float(mem.get("physical", -1))
	if total > 0.0:
		line += "; memory %.1f GB" % (total / 1073741824.0)
		var free := float(mem.get("available", -1))
		if free >= 0.0:
			line += ", free %.1f GB" % (free / 1073741824.0)
	return line


## The browser as it names itself (its user agent).
static func browser() -> String:
	return str(JavaScriptBridge.eval("navigator.userAgent", true))
