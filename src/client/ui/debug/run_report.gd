extends RefCounted
## The report «Отправить отчёт» shows, copies and opens GitHub with (ReportWindow, docs/systems/logs.md): of the last run,
## which crashed (LastLog.crashed), or of this one after a long freeze (`froze`). All of it is of the anonymous part of the
## journal (docs/PRIVACY.md) but the player's own words. Its texts are internal, in English (decision 186). «Прошлый
## запуск» of «Аналитика» (DiagReport) tells the last run from here too. The menu's own scene (start.gd) makes it: only
## what that scene has loaded anyway is preloaded here.

const Protocol := preload("res://src/shared/net/protocol.gd")
const Journal := preload("res://src/shared/log/journal.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const LastLog := preload("res://src/client/ui/debug/last_log.gd")
const LoadTrace := preload("res://src/client/common/load_trace.gd")
const StartTimes := preload("res://src/client/ui/debug/start_times.gd")
const GlWatch := preload("res://src/client/ui/debug/gl_watch.gd")
const UiFit := preload("res://src/client/common/ui_fit.gd")

## Where a new issue is made, with the form FORM (`.github/ISSUE_TEMPLATE/`), which puts the label `crash` on it; its
## field `short` takes the short part of the report, `report` waits for the whole of it.
const REPO := "randomboygh/cloeverden"
const FORM := "crash.yml"
## The page of the issues, for a player who opens it by hand.
const PAGE := "github.com/%s/issues" % REPO
## The longest link: a longer one is lost on the way through GitHub's signing in (about 4800 letters, measured
## 2026-12-22), and Windows opens none over 2048.
const LINK_MOST := 4000
const LINK_MOST_WINDOWS := 2000
## From the run told of: its errors, its last lines, its longest freezes, and the longest of the lines.
const ERRORS := 30
const LINES := 40
const FREEZES := 5
const LINE_MOST := 400
## From the engine's log of the last run (engine_tail): its last lines, and the errors told before them.
const ENGINE_LINES := 30
const ENGINE_ERRORS := 12
## How the minute's line of frame statistics starts (MainFrame._report_fps).
const FPS_LINE := "fps "
## How much of the error stands in the issue's title.
const SIGNATURE := 80
## The first version whose anonymous lines name nothing of the player, its number after the stage (_nameless).
const NAMELESS_SINCE := 1725
## Before a run's last lines, before what was pressed last and before the steps of a loading that never ended.
const LAST_LINES_HEAD := "Its last lines:"
const PRESSES_HEAD := "Pressed last (seconds from the start):"
const TRACE_HEAD := "Its loading of a world did not end; its last steps (seconds from the start of the loading):"

var game
## How long this run stood still, seconds; 0: the report is of the last run, which crashed.
var froze := 0
## The run it is of (last_run, this_run).
var run := {}
## Its first line and the device's (head, device), made once: the text is asked for at every letter typed, the link for
## every line that may go into it, and a browser is slow to answer.
var _head := ""
var _device := []


func _init(g, seconds := 0) -> void:
	game = g
	froze = seconds
	run = this_run() if froze > 0 else last_run()


## The whole report, `words` the player's answer to «Что случилось?».
func text(words := "") -> String:
	var parts := [head()]
	if words.strip_edges() != "":
		parts.append("What happened: %s" % words.strip_edges())
	parts.append("## Device\n%s" % "\n".join(device()))
	parts.append("## %s\n%s" % ["This run" if froze > 0 else "The last run", "\n".join(lines_of(run))])
	return "\n\n".join(parts)


## Its first line: the build, what happened, when it is told.
func head() -> String:
	if _head == "":
		var info: Dictionary = Protocol.build_info()
		_head = "# %s %s · %s · %s · %s" % [Protocol.game_name(), info.get("version", "dev"), info.get("commit", "?"),
			"froze for %d s" % froze if froze > 0 else "crashed", Time.get_datetime_string_from_system(false, true)]
	return _head


## The device, the system, what the picture is drawn with and how, the start before.
func device() -> Array:
	if not _device.is_empty():
		return _device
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
	_device = out
	return out


## The address of a new issue: the form, the title, and the short part of the report, as many of the run's last lines in
## it as the link takes (LINK_MOST).
func link() -> String:
	return link_within(LINK_MOST_WINDOWS if OS.has_feature("windows") else LINK_MOST, UiFit.turns())


## The link of `most` letters at the longest; for a phone (`phone`) with the short part in `body` too: GitHub's app there
## takes such links, knows no forms and shows only the title and the body.
func link_within(most: int, phone: bool) -> String:
	# An error in letters other than English takes six signs of a link a letter: as much of it as fits.
	var letters := LINE_MOST
	var out := _link_of(short(0, letters), phone)
	while out.length() > most and letters > 0:
		letters /= 2
		out = _link_of(short(0, letters), phone)
	for n in range(1, run.tail.size() + 1):
		var longer := _link_of(short(n, letters), phone)
		if longer.length() > most:
			break
		out = longer
	return out


func _link_of(said: String, phone: bool) -> String:
	var out := "https://github.com/%s/issues/new?template=%s&title=%s&short=%s" % [REPO, FORM, title().uri_encode(), said.uri_encode()]
	if phone:
		out += "&body=" + ("```\n%s\n```\n\nThe whole report (it is in the clipboard, paste it here):\n" % said).uri_encode()
	return out


## The issue's title: what happened, the build, the system, the error with no numbers in it, so that the same crash of
## another player is found by it.
func title() -> String:
	return "%s %s %s: %s" % ["Freeze" if froze > 0 else "Crash", run.version, run.system, signature(run)]


## The short part: the build, the device, `letters` of the error, what was pressed last, the last `lines` lines.
func short(lines: int, letters := LINE_MOST) -> String:
	var error := _last_error(run)
	var out := [head().trim_prefix("# "), device()[0], "Error: %s" % (error.left(letters) if error != "" else "none told")]
	if not run.presses.is_empty():
		out.append("Pressed last: %s" % run.presses[-1])
	if lines > 0:
		out.append(LAST_LINES_HEAD)
		out.append_array(run.tail.slice(-lines))
	return "\n".join(out)


## The last error run `run` told of, "" for none: what stopped the page, else the last one of the journal.
static func _last_error(run: Dictionary) -> String:
	if run.died != "":
		return run.died
	for i in range(run.serious.size() - 1, -1, -1):
		if Journal.level_of(run.serious[i]) == Journal.ERROR:
			return text_of(run.serious[i]).strip_edges()
	return ""


## What run `run` ended with, the same words for the same crash: its last error, SIGNATURE letters of it, "N" for every
## number, and the first of its places: "Can't allocate a texture of N (texture_2d_initialize, texture_storage.cpp)"; with
## no error told, what was pressed last. Of one that goes on, what took the most time in its longest freeze: "drawing".
static func signature(run: Dictionary) -> String:
	if not run.over:
		return str(run.freezes[0]).get_slice(" ms: ", 1).get_slice(",", 0).rstrip("0123456789 ") if not run.freezes.is_empty() else "?"
	var line := _last_error(run)
	if line == "":
		if not run.trace.is_empty():
			return "stopped loading at %s" % _no_numbers(str(run.trace[-1]).get_slice(" s ", 1)).left(SIGNATURE)
		if not run.presses.is_empty():
			# "1516.101 lift Button «[cards]»" (LastLog.pressed) without its time.
			var press := str(run.presses[-1])
			return "no error told after %s" % press.substr(press.find(" ") + 1).left(SIGNATURE)
		return "no error told"
	# "<error> (at <function> <file>:<line> < <function> <file>:<line>)" (JournalLogger).
	var at := line.rfind(" (at ")
	var out := _no_numbers(line if at < 0 else line.left(at)).left(SIGNATURE).strip_edges()
	if at < 0:
		return out
	var place := line.substr(at + 5).get_slice(" < ", 0).trim_suffix(")")
	return "%s (%s, %s)" % [out, place.get_slice(" ", 0), place.get_slice(" ", 1).get_file().get_slice(":", 0)]


## `line` with "N" for every number that is not a part of a name: "2048x2048" and "0x7f3a" are N, "texture_2d" stays.
static func _no_numbers(line: String) -> String:
	return RegEx.create_from_string("0x[0-9a-fA-F]+|(?<![A-Za-z_0-9])[0-9]+(?:[.,x][0-9]+)*").sub(line, "N", true)


## The run before this one as its journal's file, the page's own keeping and the engine's log tell it (Journal.previous,
## LastLog; none of them holds an entry about the player): {"kept": there is something of it, "over", "head": the build and
## when it started, "version", "system", "ended": by quitting, "died": the error that stopped the page, "serious": its
## errors and warnings, the same one once, "tail": its last lines, the oldest first, "presses": what was pressed last
## (LastLog.pressed), "freezes" (this_run), "trace": the last steps of a loading that never ended (LoadTrace), "engine":
## the engine's own lines}.
static func last_run() -> Dictionary:
	var out := {"kept": false, "over": true, "head": "", "version": "?", "system": OS.get_name(), "ended": false,
		"died": LastLog.page_error.get_slice("\n", 0).trim_prefix("Uncaught "), "serious": [], "tail": [], "freezes": [],
		"presses": Array(LastLog.presses), "trace": Array(LoadTrace.previous), "engine": ""}
	var file := Journal.previous()
	var lines := with_page(FileAccess.get_file_as_string(file).strip_edges().split("\n", false) if file != "" \
		else PackedStringArray(), LastLog.page_lines)
	if not lines.is_empty() and lines[0].begins_with("# "):
		out.head = lines[0].trim_prefix("# ")
		# "client · Cloeverden 0.6.1704 · 3f9c2ab · started 2026-12-22 20:31:40 · Android" (Journal.begin).
		out.version = lines[0].get_slice(" · ", 1).get_slice(" ", 1)
	out.kept = not lines.is_empty()
	var before: bool = out.version.count(".") == 2 and int(out.version.get_slice(".", 2)) < NAMELESS_SINCE
	if before:
		lines = nameless(lines)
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
			_note(serious, l)
	out.serious = serious.values().slice(-ERRORS)
	out.tail = _without_fps(anon).slice(-LINES)
	var engine := engine_tail()
	out.engine = not_in(Journal.scrub("\n".join(nameless(engine.split("\n"))) if before else engine), out.tail)
	return out


## `lines` of a run of a version before NAMELESS_SINCE, of its journal's file or of the engine's log, without what such a
## version wrote of the player into anonymous lines: the town of the real weather and a player's file (those lines go),
## what was tapped before a freeze (a button with a world's name, a server's), and the folders and addresses that
## Journal.scrub takes out of every line now.
static func nameless(lines: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for l in lines:
		if l.contains("real weather: ") or l.contains(" could not become "):
			continue
		out.append(Journal.scrub(l.get_slice(" · ", 0) if l.contains("freeze ") else l))
	return out


## The lines `file` of a journal's file with the last ones the page kept (`page`, LastLog.page_lines), which the file did
## not get; the page's alone when the file is of a run before it (their first lines differ).
static func with_page(file: PackedStringArray, page: PackedStringArray) -> PackedStringArray:
	if page.is_empty():
		return file
	if file.is_empty() or file[0] != page[0]:
		return page
	var out := file.duplicate()
	var ends := file.slice(-page.size())
	for l in page.slice(1):
		if not ends.has(l):
			out.append(l)
	return out


## This run, as `last_run` tells one, with its longest freezes.
func this_run() -> Dictionary:
	var info: Dictionary = Protocol.build_info()
	var out := {"kept": true, "over": false, "head": "started %s" % Journal.started_at, "version": info.get("version", "dev"),
		"system": OS.get_name(), "ended": false, "died": "", "serious": [], "tail": [], "freezes": [],
		"presses": Array(LastLog.pressed_now), "trace": [], "engine": ""}
	var serious := {}
	var anon := []
	for e: Array in Journal.entries(false):
		var l := Journal.line(e).left(LINE_MOST)
		anon.append(l)
		if e[1] == Journal.ERROR or e[1] == Journal.WARN:
			_note(serious, l)
	out.serious = serious.values().slice(-ERRORS)
	out.tail = _without_fps(anon).slice(-LINES)
	var freezes: Array = game.freeze_log.lines("critical")
	freezes.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	out.freezes = freezes.slice(0, FREEZES).map(func(f: Array) -> String: return f[1])
	return out


## Error or warning `l` among those kept (`serious`): the same one again is told once, the last time it came.
static func _note(serious: Dictionary, l: String) -> void:
	var key := l.strip_edges().split(" ", false, 1)[-1]
	serious.erase(key)
	serious[key] = l.left(LINE_MOST)


## Run `run` (last_run, this_run) in lines, its last ones after LAST_LINES_HEAD; [] when nothing of it was kept.
static func lines_of(run: Dictionary) -> Array:
	var out := []
	if run.kept:
		if run.head != "":
			out.append(run.head)
		if run.over:
			out.append("It ended %s" % ("by quitting" if run.ended else "without quitting: a crash, the app or page closed or sent away"))
		else:
			out.append("Its longest freezes:")
			out.append_array(run.freezes)
		out.append("Its errors and warnings: %d" % run.serious.size())
		out.append_array(run.serious)
	if not run.trace.is_empty():
		out.append(TRACE_HEAD)
		out.append_array(run.trace)
	if run.kept:
		out.append(LAST_LINES_HEAD)
		out.append_array(run.tail)
	if not run.presses.is_empty():
		out.append(PRESSES_HEAD)
		out.append_array(run.presses)
	if run.engine != "":
		out.append("The engine's log of it%s, %s" % [" (it crashed)" if LastLog.crashed else "", run.engine])
	return out


## The end of the last run's log (LastLog.newest): its name, the errors told before its last ENGINE_LINES lines
## (engine_errors) and those lines, "" when there is none; in a browser the error that stopped the page before.
static func engine_tail() -> String:
	if OS.has_feature("web"):
		return "kept by the page:\n%s" % LastLog.page_error if LastLog.page_error != "" else ""
	var newest := LastLog.newest()
	if newest == "":
		return ""
	var text := FileAccess.get_file_as_string(LastLog.DIR.path_join(newest)).strip_edges()
	var lines := _without_fps(text.split("\n"), true)
	var start := maxi(0, lines.size() - ENGINE_LINES)
	var earlier := engine_errors(lines.slice(0, start))
	if earlier.is_empty():
		return "%s:\n%s" % [newest, "\n".join(lines.slice(start))]
	return "%s:\n%s\n...\n%s" % [newest, "\n".join(earlier), "\n".join(lines.slice(start))]


## The errors among the engine's log lines `lines`, each once with the line under it where the engine
## says where it was ("at: ..."), at most ENGINE_ERRORS: a graphics driver's refusal to build a
## shader is logged as the world loads, long before a playtest's last ENGINE_LINES lines (the
## trees gone on an Adreno 840, 2026-11-27, showed none of it).
static func engine_errors(lines: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	var seen := {}
	for i in lines.size():
		var line := lines[i]
		if not (line.begins_with("ERROR:") or line.begins_with("SHADER ERROR:") or line.begins_with("USER ERROR:")) \
				or seen.has(line):
			continue
		if seen.size() >= ENGINE_ERRORS:
			break
		seen[line] = true
		out.append(line)
		if i + 1 < lines.size() and lines[i + 1].strip_edges().begins_with("at:"):
			out.append(lines[i + 1])
	return out


## `lines` with the minute's fps line (FPS_LINE) only the last time: 22 of them stood in a row in a copied report
## (2026-12-11). They are the journal's, or the engine's log's (`bare`), where only the text of one stands (text_of).
static func _without_fps(lines: Array, bare := false) -> Array:
	var last := -1
	for i in lines.size():
		if (lines[i] if bare else text_of(lines[i])).begins_with(FPS_LINE):
			last = i
	var out := []
	for i in lines.size():
		if i == last or not (lines[i] if bare else text_of(lines[i])).begins_with(FPS_LINE):
			out.append(lines[i])
	return out


## The text of journal line `l` ("  12.345 I perf: fps 40 | …" → "fps 40 | …"), as the
## engine's log printed it.
static func text_of(l: String) -> String:
	var at := l.find(": ")
	return l.substr(at + 2) if at >= 0 else l


## The engine's log `engine` (engine_tail: its name, then lines) without the lines the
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
		var free := free_memory(mem, OS.get_name() == "Windows")
		if free >= 0.0:
			line += ", free %.1f GB" % (free / 1073741824.0)
	return line


## The memory still free of what the engine tells, `mem` (OS.get_memory_info), in bytes, -1 for not told: on `windows` its
## `available` counts the page file too, elsewhere `free` leaves out what the system only keeps for speed.
static func free_memory(mem: Dictionary, windows: bool) -> float:
	return float(mem.get("free" if windows else "available", -1))


## The browser as it names itself (its user agent).
static func browser() -> String:
	return str(JavaScriptBridge.eval("navigator.userAgent", true))


## What keeps the device's screen on in the browser, as the page tells it (tools/web_patch.py AWAKE): "Screen kept on by:
## lock, asked 2", or a film and why the browser gave no lock, or nothing.
static func screen_kept() -> String:
	return str(JavaScriptBridge.eval(
		"window.cloeverden_awake ? window.cloeverden_awake.line() : 'Screen kept on by: nothing (the page is not patched)'", true))
