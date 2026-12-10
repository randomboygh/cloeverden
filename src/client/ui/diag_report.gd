extends RefCounted
## What the two windows of «Настройки → Другое → Отладка» show and copy (docs/systems/logs.md),
## each only with the player's consent (Settings.analytics, Settings.improve,
## docs/PRIVACY.md). «Аналитика», anonymous: Система (the build, the device, the frame,
## memory, the start and the starts before, the link without its address, the shader
## probe), Фризы (FreezeLog, by their length), Ошибки (the journal's errors and warnings of
## this run), Прошлый запуск (the journal's file of the run before and the end of the
## engine's log of it, LastLog). «Подробные данные», about the player too: Место (the world,
## the place, the camera, the time, the weather, the light, the server's address), Моды,
## Настройки, Журнал (every entry of the last JOURNAL_MINUTES) and Отметки («Сообщить о
## проблеме»: the player's marks of a moment, mark). After a run of the benchmark
## «Аналитика» has its report too, a tab of its own (Benchmark, `tabs`). The tabs are
## pictures, the one shown with its name (the user's ask 2026-12-02: six names do not stand
## across an upright phone). The texts are internal, in English
## (decision 186); a copied page starts with a header and puts each tab under a «##»
## heading, so it reads whole wherever it is pasted (a chat with Claude, an issue).

const Lang := preload("res://src/shared/content/lang.gd")
const Content := preload("res://src/shared/content/content.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Journal := preload("res://src/shared/log/journal.gd")
const StartTimes := preload("res://src/client/ui/start_times.gd")
const LastLog := preload("res://src/client/ui/last_log.gd")
const GlWatch := preload("res://src/client/ui/gl_watch.gd")
const ShaderProbe := preload("res://src/client/view/shader_probe.gd")
const ShaderWarmup := preload("res://src/client/view/shader_warmup.gd")
const FreezeLog := preload("res://src/client/ui/freeze_log.gd")
const LoadTrace := preload("res://src/client/common/load_trace.gd")

## The tabs of each window: key, name and picture (UiStyle.ICONS).
const TABS := {
	"analytics": [["system", "[system_tab]", "device"], ["freezes", "[freezes_tab]", "snow"],
		["errors", "[errors_tab]", "warning"], ["last", "[last_run_tab]", "clock"]],
	"details": [["place", "[place_tab]", "target"], ["mods", "[mods_tab]", "cells"],
		["values", "[settings_tab]", "sliders"], ["journal", "[journal_tab]", "log"], ["reports", "[reports_tab]", "flag"]],
}
## The tab of the last benchmark's report, the last of «Аналитика» once there is one (tabs).
const BENCH_TAB := ["bench", "[benchmark]", "gauge"]
## Each tab's heading in a copied text.
const HEADINGS := {"system": "System", "freezes": "Freezes", "errors": "Errors and warnings", "last": "Last run",
	"bench": "Benchmark", "place": "Place", "mods": "Mods", "values": "Settings", "journal": "Journal",
	"reports": "Marks"}
## The bands of freezes on «Фризы», the worst first (FreezeLog.BANDS).
const BANDS := [["critical", "from 200 ms"], ["big", "100–200 ms"], ["small", "50–100 ms"]]
## How far back «Журнал» goes.
const JOURNAL_MINUTES := 10
## The lines of a tab shown in the window at most (the newest): a phone builds a label a
## line slowly; the copied text has them all.
const SHOWN_MOST := 300
## From the run before: its errors and its last lines.
const LAST_ERRORS := 30
const LAST_LINES := 40
const LAST_LINES_HEAD := "Its last lines:"
const TRACE_HEAD := "Its loading of a world did not end; its last steps (seconds from the start of the loading):"
## The tabs with «Очистить» (user 2026-12-01): the logs that grow while the game runs.
## «Фризы» forgets its freezes (FreezeLog.clear); the others show and copy only what came
## after the tap (`cleared`), the journal itself keeps it all.
const CLEARS := ["freezes", "errors", "journal", "reports"]

## When each tab of CLEARS was last cleared (Time.get_ticks_msec), for this run.
static var cleared := {}

var game


func _init(g) -> void:
	game = g


## The tabs of window `page` (TABS), «Бенчмарк» with them after a run.
func tabs(page: String) -> Array:
	var bench = game.get("benchmark")
	if page == "analytics" and bench != null and not bench.lines.is_empty():
		return TABS[page] + [BENCH_TAB]
	return TABS[page]

## The paragraphs of tab `tab` as the window shows them, the newest first where they are
## a log: [text, look] each, look "ink", "muted", "danger", "accent" or "strip" (a section's
## strip).
func paragraphs(tab: String) -> Array:
	match tab:
		"freezes":
			var out := [[game.freeze_log.usual_line(), "muted"]]
			for band: Array in BANDS:
				var lines: Array = game.freeze_log.lines(band[0])
				out.append(["%s · %d" % [band[1], lines.size()], "strip"])
				for l: Array in lines.slice(0, SHOWN_MOST):
					out.append([l[1], "danger" if l[0] >= 200.0 else ("accent" if l[0] >= 100.0 else "ink")])
			return out
		"errors":
			var out := []
			for l: Array in _counted(Journal.entries(false, _from("errors"), "EW")):
				out.append([l[1], "danger" if l[0] == Journal.ERROR else "accent"])
			out.reverse()
			return out.slice(0, SHOWN_MOST) if not out.is_empty() else [["[no_errors]", "muted"]]
		"journal":
			var out := []
			for e: Array in Journal.entries(true, _journal_from()):
				out.append([Journal.line(e), _look(e[1])])
			out.reverse()
			return out.slice(0, SHOWN_MOST)
		"reports":
			var out := []
			for e: Array in Journal.entries(true, _from("reports"), Journal.INFO):
				if e[2] == "report":
					out.append([Journal.line(e), "ink"])
			out.reverse()
			return out if not out.is_empty() else [["[no_marks_yet]", "muted"]]
		"bench":
			# A short line a case, a strip a group (the copy has the whole).
			return game.benchmark.shown()
		"last":
			# Its last lines the newest first, as the other logs: the end of the run on top.
			var tail := []
			var head := _last_run(tail)
			tail.reverse()
			var at := head.find(LAST_LINES_HEAD)
			var shown: Array = head.slice(0, at + 1) + tail + head.slice(at + 1) if at >= 0 else head
			return shown.map(func(l: String) -> Array: return [l, _look(Journal.level_of(l))])
	var out := []
	for l: String in lines(tab):
		out.append([l, "strip" if l.begins_with("## ") else "ink"])
	return out


## Tab `tab`'s text as it is copied: its lines, a log the oldest first.
func text(tab: String) -> String:
	return "\n".join(lines(tab))


## The lines of tab `tab` (TABS) in the copied order.
func lines(tab: String) -> Array:
	match tab:
		"system":
			return _system()
		"freezes":
			var out := [game.freeze_log.usual_line()]
			for band: Array in BANDS:
				var kept: Array = game.freeze_log.lines(band[0])
				out.append("%s: %d" % [band[1], kept.size()])
				for i in range(kept.size() - 1, -1, -1):
					out.append(kept[i][1])
			return out
		"errors":
			var out := []
			for l: Array in _counted(Journal.entries(false, _from("errors"), "EW")):
				out.append(l[1])
			return out if not out.is_empty() else ["none"]
		"last":
			var tail := []
			var head := _last_run(tail)
			var at := head.find(LAST_LINES_HEAD)
			return head.slice(0, at + 1) + tail + head.slice(at + 1) if at >= 0 else head
		"bench":
			return game.benchmark.copied()
		"place":
			return _place()
		"mods":
			return _mods()
		"values":
			var s = game.settings
			var out := ["Settings:"]
			for k in s.values:
				out.append("%s: %s" % [k, JSON.stringify(s.values[k])])
			out.append("Test settings: %s%s" % ["developer mode, " if s.testing_unlocked else "",
				JSON.stringify(s.test_changed()) if not s.test_changed().is_empty() else "as they come"])
			return out
		"journal":
			var out := []
			for e: Array in Journal.entries(true, _journal_from()):
				out.append(Journal.line(e))
			return out
		"reports":
			var out := []
			for e: Array in Journal.entries(true, _from("reports"), Journal.INFO):
				if e[2] == "report":
					out.append(Journal.line(e))
			return out if not out.is_empty() else ["none"]
	return []


## The whole of window `page` ("analytics" or "details") as copied: the header, then each
## tab under its heading; the details come with the analytics' tabs before theirs (whoever
## reads them needs both).
func page_text(page: String) -> String:
	var parts := [header(page)]
	for p: String in (["analytics", "details"] if page == "details" else ["analytics"]):
		for t: Array in tabs(p):
			parts.append("## %s\n%s" % [HEADINGS[t[0]], text(t[0])])
	return "\n\n".join(parts)


## The first lines of a copied text: what it is, the build, when.
func header(page: String) -> String:
	var info: Dictionary = Protocol.build_info()
	return "# %s %s · %s · %s: %s, %s (started %s, %d s ago)" % [Protocol.game_name(), info.get("version", "dev"),
		info.get("commit", "?"), info.get("date", "?"), "full report" if page == "details" else "analytics",
		Time.get_datetime_string_from_system(false, true), Journal.started_at, Time.get_ticks_msec() / 1000]


## How many tab `tab` holds, for its name; -1 for a tab without a count.
func count(tab: String) -> int:
	match tab:
		"freezes":
			return game.freeze_log.lines("all").size()
		"errors":
			return Journal.entries(false, _from("errors"), "EW").size()
		"reports":
			return lines("reports").size() if lines("reports") != ["none"] else 0
	return -1


## «Сообщить о проблеме»: the moment marked in the journal with the player's `note` and
## where they are, for whoever reads the details.
func mark(note: String) -> void:
	var at := "in the menu"
	if _in_world():
		var cell := Vector3i((game.player.position / game.CELL).floor())
		at = "at x %d, y %d, level %d" % [cell.x, cell.z, cell.y]
	Journal.info("report", "the player marked a problem: \"%s\" · %s · %s" % [note.strip_edges(), at,
		game.freeze_log.usual_line()], true)
	Journal.flush()


## A world is open (the windows open from the main menu's settings too).
func _in_world() -> bool:
	return game.player != null and game.ready_to_play


## [level, line] of `entries`, a repeated text once with how many times it came ("×3").
func _counted(entries: Array) -> Array:
	var order := []
	var seen := {}
	for e: Array in entries:
		var key: String = e[1] + e[2] + e[3]
		if seen.has(key):
			seen[key][1] += 1
			seen[key][2] = e
			continue
		seen[key] = [e[1], 1, e]
		order.append(key)
	var out := []
	for key: String in order:
		var s: Array = seen[key]
		out.append([s[0], Journal.line(s[2]) + (" ×%d" % s[1] if s[1] > 1 else "")])
	return out


func _journal_from() -> int:
	return maxi(_from("journal"), Time.get_ticks_msec() - JOURNAL_MINUTES * 60000)


## «Очистить» on tab `tab` (CLEARS).
func clear(tab: String) -> void:
	if tab == "freezes":
		game.freeze_log.clear()
	elif tab in CLEARS:
		# After the entries of this very moment too.
		cleared[tab] = Time.get_ticks_msec() + 1


## The first moment tab `tab` shows: after its last «Очистить».
static func _from(tab: String) -> int:
	return int(cleared.get(tab, 0))


static func _look(level: String) -> String:
	return {"E": "danger", "W": "accent", "D": "muted"}.get(level, "ink")


func _system() -> Array:
	var info: Dictionary = Protocol.build_info()
	var view: Vector2 = game.get_viewport().get_visible_rect().size
	var screen := DisplayServer.screen_get_size()
	var out := [
		"%s %s · %s · %s" % [Protocol.game_name(), info.get("version", "dev"), info.get("commit", "?"), info.get("date", "?")],
		"Device: %s, %s, screen %dx%d, window %dx%d, %s, %s" % [OS.get_name(), OS.get_model_name(), screen.x, screen.y,
			view.x, view.y, RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_driver_name()],
		"Language: %s; interface: %s" % [Lang.code, _picked(["ui_size", "controls_size", "fps_limit"])],
		"Graphics: %s" % _picked(["auto_quality"] + game.settings.QUALITIES[0].keys()),
		game.freeze_log.usual_line(),
		"Frame: draw calls %d, objects %d, video memory %d MB, static memory %d MB, chunks %d" % [
			roundi(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			roundi(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
			roundi(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0),
			roundi(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0), game.perf.chunks],
	]
	if OS.has_feature("web"):
		out.append("Browser: %s; draws with %s%s" % [_browser(), GlWatch.renderer(),
			" (software, no graphics card)" if GlWatch.software() else ""])
	out.append(StartTimes.line())
	if ShaderWarmup.summary != "":
		out.append(ShaderWarmup.summary)
	var past := StartTimes.past()
	out.append("Earlier starts:" + (" none" if past.is_empty() else ""))
	out.append_array(past.slice(0, 3))
	if game.net != null:
		out.append("Server: %s, requests %d, bytes out %d, in %d, coding %.1f ms, waiting %d" % [
			"over the net" if game.link.socket != null else "in the game (loop)", game.net.requests, game.net.sent_bytes,
			game.net.received_bytes, game.net.coding_us / 1000.0, game.net.pending()])
	if not ShaderProbe.results().is_empty():
		out.append_array(ShaderProbe.report().split("\n"))
	out.append("Journal: %d errors, %d warnings this run" % [Journal.errors, Journal.warnings])
	return out


## The settings of `keys` there are: "pixel_scale 2, shadows true, …".
func _picked(keys: Array) -> String:
	var out := []
	var values: Dictionary = game.settings.values
	for k: String in keys:
		if values.has(k):
			out.append("%s %s" % [k, values[k]])
	return ", ".join(out)


## The browser as it names itself (its user agent).
static func _browser() -> String:
	return str(JavaScriptBridge.eval("navigator.userAgent", true))


## The run before this one: its journal (how it ended, its errors and warnings; its last
## lines, the oldest first, go into `tail`, told after LAST_LINES_HEAD) and the end of the
## engine's log of it. The file holds no entry about the player (Journal).
## A load of a world the page before left unfinished (LoadTrace): its last steps.
func _trace(out: Array) -> void:
	if not LoadTrace.previous.is_empty():
		out.append(TRACE_HEAD)
		out.append_array(LoadTrace.previous)


func _last_run(tail: Array) -> Array:
	var out := []
	var file := Journal.previous()
	if file != "":
		var lines := FileAccess.get_file_as_string(file).strip_edges().split("\n")
		var anon := []
		var serious := {}
		var ended := false
		for l: String in lines:
			var level := Journal.level_of(l)
			if l.begins_with("# ended"):
				ended = true
			if l.begins_with("#"):
				if l == lines[0]:
					out.append(l.trim_prefix("# "))
				continue
			if level.ends_with("*"):
				continue
			anon.append(l)
			if (level == Journal.ERROR or level == Journal.WARN) and serious.size() < LAST_ERRORS:
				# The same error again is told once, the last time it came.
				serious[l.strip_edges().split(" ", false, 1)[-1]] = l
		out.append("It ended %s" % ("by quitting" if ended else "without quitting: a crash, the app or page closed or sent away"))
		out.append("Its errors and warnings: %d" % serious.size())
		out.append_array(serious.values())
		_trace(out)
		out.append(LAST_LINES_HEAD)
		tail.append_array(anon.slice(maxi(0, anon.size() - LAST_LINES)))
	if file == "":
		_trace(out)
	var engine := Journal.scrub(LastLog.tail())
	if engine != "":
		out.append("The engine's log of it%s, %s" % [" (it crashed)" if LastLog.crashed else "", engine])
	return out if not out.is_empty() else ["[no_log_yet]"]


func _place() -> Array:
	if not _in_world():
		return ["No world is open"]
	var s = game.settings
	var clock = game.clock
	var sky = game.sky
	var p: Vector3 = game.player.position
	var cell := Vector3i((p / game.CELL).floor())
	var minutes := int(clock.time_of_day * 24.0 * 60.0)
	var out := [
		"World: %s, settings %s" % ["test" if s.in_test_world() else "seed %d" % game.world_seed, JSON.stringify(game.world_options)],
		"Player: x %d, y %d, level %d, cut %d" % [cell.x, cell.z, cell.y, game.chunks.cut_level],
		"Camera: turn %d°, tilt %d, left alone %d s" % [posmod(game.view.turn_steps * 45, 360), game.view.tilt_steps, int(game.view.idle)],
		"Time: day %d, %s, %02d:%02d, speed ×%s%s%s" % [clock.day, clock.SEASON_IDS[clock.season], minutes / 60, minutes % 60,
			str(clock.time_speed * s.time_boost), ", real time" if clock.real_time else "", ", real season" if clock.real_season else ""],
		"Weather: %s%s, clouds %.2f, rain %.2f, snow %.2f, fog %.2f, wind %.2f to %d°, snow cover %.2f, puddles %.2f" % [
			clock.WEATHERS[clock.weather].id, "" if clock.weather_auto else " (picked)", clock.clouds, clock.rain,
			clock.snowing, clock.fog, clock.storm_wind, roundi(rad_to_deg(clock.wind_angle)), clock.snow, clock.puddles],
		"Light: day %.2f, moon %.2f%s" % [sky.daylight, sky.moon, " (picked)" if clock.moon_pin >= 0.0 or sky.moon_override >= 0.0 else ""],
		"Air: %.1f°%s" % [game.hud.air(), " (picked)" if clock.air_pinned() else ""],
	]
	if game.net != null:
		out.append("Server: %s" % ("over the net %s" % game.link.join_url if game.link.socket != null else "in the game (loop)"))
	return out


## The mods on (Content.BUNDLES): each with its version, and which of its bundles when not all.
func _mods() -> Array:
	var out := ["Mods on:"]
	for mod: String in Content.available():
		var mine: Array = Content.bundles_of(mod)
		var on := mine.filter(func(b: String) -> bool: return b in Content.BUNDLES)
		if on.is_empty():
			continue
		var line := "%s %s" % [mod, str(Content.info(mod).get("version", "?"))]
		if on.size() < mine.size():
			line += " (%d of %d: %s)" % [on.size(), mine.size(), ", ".join(on.map(func(b: String) -> String: return b.get_file()))]
		out.append(line)
	out.append("Files hash: %s" % Content.playing())
	return out
