extends RefCounted
## The game's journal (docs/systems/logs.md): what the game, the server and the engine
## tell of their work, an entry each: when (milliseconds from the start), how much it
## matters (ERROR, WARN, INFO, DEBUG), which part of the game tells it (a category: see
## CATS) and the text, in English (internal text, decision 186). An entry about the player
## (their place, their actions, the server they play on: `detail`) is shown only with
## «Помощь в улучшении»; the rest is anonymous, for «Аналитика» (docs/PRIVACY.md).
## The last KEEP entries stay in memory; every run writes its anonymous entries (never the
## details) to its own file under DIR (the last RUNS of each role kept), every FLUSH_MS by a
## task of the engine's WorkerThreadPool where the build has threads, and at once when the
## game goes away (flush, end); the engine's messages and errors come in through
## JournalLogger. The journal stays on the device: nothing sends it anywhere, and the
## windows of «Настройки → Другое → Отладка» show it only with the player's consent
## (Settings.analytics). Everything is static: one journal a process, the server in it
## (single player) writing into the same one.

const JournalLogger := preload("res://src/shared/log/journal_logger.gd")
const TableLock := preload("res://src/shared/content/table_lock.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const DIR := "user://journal"
## The runs whose files are kept for each role (this one and the ones before it).
const RUNS := 3
## The entries kept in memory.
const KEEP := 4000
## A run's file grows to this many bytes; after that only warnings and errors go in. In the
## browser every write stores the whole file in IndexedDB again: smaller, less often.
const FILE_MOST := 2 * 1024 * 1024
const WEB_FILE_MOST := 512 * 1024
## Milliseconds between writes of the file.
const FLUSH_MS := 10000
const WEB_FLUSH_MS := 60000
const ERROR := "E"
const WARN := "W"
const INFO := "I"
const DEBUG := "D"
## The categories, for docs/systems/logs.md: who tells what.
const CATS := {
	"start": "the start: the engine, the scripts, the mods, the menu, the world's first frames",
	"world": "the world: made, loaded, saved, its generation",
	"net": "the link with the server: joining, leaving, the requests and their bytes",
	"server": "the server's side: logins, commands, ticks, saving",
	"save": "saves and settings on the disk",
	"mods": "the mods: reading, checking, files from servers",
	"perf": "the speed: freezes, the minute's frames, the quality chosen by itself",
	"ui": "windows, pages, messages to the player",
	"sound": "sound and music",
	"input": "keys, touch, the back gesture",
	"game": "the rules of play as the player meets them (death, sleep, level ups)",
	"act": "the player's actions: the requests to the rules and what came back (detail)",
	"report": "the player's own marks of a problem (detail)",
	"view": "drawing: shaders, the picture's parts, the camera",
	"engine": "the engine's own messages and errors (JournalLogger)",
	"script": "the scripts' runtime errors (JournalLogger)",
	"shader": "the shaders' errors (JournalLogger)",
}

## This run's entries, the oldest first: [ms, level, category, text, detail].
static var _entries := []
static var _mutex := Mutex.new()
static var _file_mutex := Mutex.new()
## Lines not yet written to the file.
static var _pending := PackedStringArray()
## This run's file, "" before begin.
static var path := ""
static var _role := "client"
static var _written := 0
static var _full := false
static var _flushed_at := 0
## The task writing the file now (WorkerThreadPool), -1 for none.
static var _task := -1
## No task: every write at once on the main thread, as in the browser (tests).
static var threads_off := false
## The file's writes this run and the slowest of them (µs), for «Аналитика»: on a PC the file written in a frame held
## it ~75 ms once in a while, the virus scanner reading it at its closing (2026-12-14), hence the task.
static var writes := 0
static var slowest_write_us := 0
static var _logger: JournalLogger = null
## Texts that would name the player's computer (its user's folders), written short.
static var _scrub := []
## The folder of a world (named by its seed, WorldStore.world_dir) or of a server's map (by the server, MapKeeper), and a
## player's record in it: the engine's errors and the saves' name the files they are about.
static var _worlds := RegEx.create_from_string("\\b(saves|maps)/[^/\\s'\",:;)]+(?:/players/[^/\\s'\",:;)]+)?")
## The address of a server.
static var _servers := RegEx.create_from_string("\\b(wss?)://[^\\s'\",;)]+")
## 1 when the entries about the player are printed too (_echoes), -1 not yet known.
static var _echo := -1
## Errors and warnings of this run.
static var errors := 0
## Where a loading got to, told step by step (trace) to whoever listens: the client's
## LoadTrace while a world loads in a browser, which keeps the last steps where a page that
## hangs leaves them (the journal's file is written a minute at a time there). None: nothing.
static var trace_sink := Callable()
## Hears the first line of the run's file and each that comes after begin: in a browser, where the file is stored a
## minute at a time, LastLog keeps the last of them where a page that dies leaves them. None: nothing.
static var line_sink := Callable()
## Hears each entry about the player (detail), as it is told: the client's PlayLog, with the player's consent. None: nothing.
static var detail_sink := Callable()
static var warnings := 0
## When this run began, the device's clock ("2026-11-30 01:23:45").
static var started_at := ""


## Starts the journal of this process once (later calls do nothing): its file under DIR
## (older runs of `role` beyond RUNS removed) with `header` on top, and the engine's
## messages taken in. `role`: "client" or "server" (a server of its own).
static func begin(role: String, header: String) -> void:
	if path != "":
		return
	_role = role
	_echo = -1
	started_at = Time.get_datetime_string_from_system(false, true)
	for p: String in [OS.get_user_data_dir(), OS.get_environment("HOME"), OS.get_environment("USERPROFILE")]:
		if p.length() > 3:
			_scrub.append(p)
	DirAccess.make_dir_recursive_absolute(DIR)
	var stamp := started_at.replace("-", "").replace(":", "").replace(" ", "-")
	prune()
	path = DIR.path_join("%s-%s.log" % [stamp, role])
	var first := "# %s · %s · started %s · %s" % [role, header, started_at, OS.get_name()]
	if line_sink.is_valid():
		line_sink.call(first)
	_mutex.lock()
	_pending.insert(0, first)
	# What was told before the file was there (the mods' data read as the scripts load).
	for e: Array in _entries:
		if not e[4]:
			_pending.append(line(e))
	_mutex.unlock()
	_logger = JournalLogger.new()
	_logger.sink = Callable(load("res://src/shared/log/journal.gd"), "_from_engine")
	OS.add_logger(_logger)
	flush(true)


static func error(cat: String, text: String, detail := false) -> void:
	add(ERROR, cat, text, detail)


static func warn(cat: String, text: String, detail := false) -> void:
	add(WARN, cat, text, detail)


static func info(cat: String, text: String, detail := false) -> void:
	add(INFO, cat, text, detail)


## Tells trace_sink, if one listens, the step about to begin (`what`, plain English): a
## loading that never ends shows where it stopped (LoadTrace). Not kept in the journal.
static func trace(what: String) -> void:
	if trace_sink.is_valid():
		trace_sink.call(what)


## An entry only for the journal: never printed (the browser's console is slow, the
## engine's log would fill), seen in its windows and its file.
static func debug(cat: String, text: String, detail := false) -> void:
	add(DEBUG, cat, text, detail)


## Adds an entry; ERROR, WARN and INFO are printed too, as before the journal (the engine's
## log and the server's terminal show them), errors and warnings to stderr; an entry about
## the player only where the print is not kept (_echoes).
static func add(level: String, cat: String, text: String, detail := false) -> void:
	text = scrub(text, detail)
	_put([Time.get_ticks_msec(), level, cat, text, detail])
	if level != DEBUG and (not detail or _echoes()):
		if _logger != null:
			_logger.echo_thread = OS.get_thread_caller_id()
		if level == INFO:
			print(text)
		else:
			printerr("%s: %s: %s" % ["ERROR" if level == ERROR else "WARNING", cat, text])
		if _logger != null:
			_logger.echo_thread = -1
	if path != "" and Time.get_ticks_msec() - _flushed_at >= (WEB_FLUSH_MS if OS.has_feature("web") else FLUSH_MS):
		flush()


## The entries about the player are printed in the browser (its console is not kept), by a
## server of its own (its terminal is its owner's) and in a headless run (the tests); in the
## player's game on a computer or a phone the engine's log file (user://logs) would keep
## them past the run, and «Аналитика» shows its end (LastLog).
static func _echoes() -> bool:
	if _echo < 0:
		_echo = 1 if _role == "server" or OS.has_feature("web") or DisplayServer.get_name() == "headless" else 0
	return _echo == 1


## `text` with the user's folders (they would name the player's computer) written "~" (once begin found them) and, unless
## it is about the player anyway (`detail`), the folders that name a world or a player and the servers' addresses "…".
## The unseen mark of a phrase with values (Lang.line) goes: an app the report is pasted into warns of hidden characters.
static func scrub(text: String, detail := false) -> String:
	text = text.replace(Lang.LINE, "")
	for p: String in _scrub:
		text = text.replace(p, "~")
	if not detail and (text.contains("saves/") or text.contains("maps/")):
		text = _worlds.sub(text, "$1/…", true)
	if not detail and text.contains("ws"):
		text = _servers.sub(text, "$1://…", true)
	return text


## From JournalLogger: what the engine said, any thread; never prints or writes.
static func _from_engine(level: String, cat: String, text: String) -> void:
	_put([Time.get_ticks_msec(), level, cat, scrub(text), false])


static func _put(e: Array) -> void:
	_mutex.lock()
	_entries.append(e)
	if _entries.size() > KEEP + KEEP / 8:
		_entries = _entries.slice(_entries.size() - KEEP)
	if e[1] == ERROR:
		errors += 1
	elif e[1] == WARN:
		warnings += 1
	# The file keeps what «Прошлый запуск» shows: no entry about the player.
	var kept := "" if path == "" or e[4] else line(e)
	if kept != "":
		_pending.append(kept)
	_mutex.unlock()
	if kept != "" and line_sink.is_valid():
		line_sink.call(kept)
	if e[4] and detail_sink.is_valid():
		detail_sink.call(e)


## Entry `e` as a line: "   12.345 W net: the server is gone", a «*» after the level of an
## entry about the player (detail).
static func line(e: Array) -> String:
	return "%9.3f %s%s %s: %s" % [e[0] / 1000.0, e[1], "*" if e[4] else "", e[2], e[3]]


## The entries of this run, the oldest first: with `detail` those about the player too;
## only those from `since_ms` (Time.get_ticks_msec), only those of `levels` ("EW": the
## errors and warnings) when given.
static func entries(detail := true, since_ms := 0, levels := "") -> Array:
	_mutex.lock()
	var out := []
	for e: Array in _entries:
		if e[0] >= since_ms and (detail or not e[4]) and (levels == "" or levels.contains(e[1])):
			out.append(e)
	_mutex.unlock()
	return out


## Writes the lines not written yet to this run's file (past FILE_MOST only warnings and
## errors): by a task of the engine's WorkerThreadPool where the build has threads (a PC, the
## Android app, a server: `can_thread`), so that a slow disk or a virus scanner holds no frame;
## at once with `now` (the game going away or closed: the task before it waited for), in the
## browser and with `threads_off`. Only the main thread writes (the entries come from any):
## another one leaves its lines for the next write.
static func flush(now := false) -> void:
	if path == "" or OS.get_thread_caller_id() != OS.get_main_thread_id():
		return
	if _task >= 0:
		# One write at a time, in order: the next waits for the one under way.
		if not now and not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	_flushed_at = Time.get_ticks_msec()
	_mutex.lock()
	var lines := _pending
	_pending = PackedStringArray()
	_mutex.unlock()
	if lines.is_empty():
		return
	if not now and can_thread():
		_task = WorkerThreadPool.add_task(Callable(load("res://src/shared/log/journal.gd"), "_write").bind(lines),
			true, "journal")
	else:
		_write(lines)


## Whether the file may be written by a task: the build has threads (not the browser), the device a second core.
static func can_thread() -> bool:
	return not threads_off and TableLock.threads()


## Appends `lines` to the file (flush, on its task or the main thread), timing it (writes, slowest_write_us).
static func _write(lines: PackedStringArray) -> void:
	_file_mutex.lock()
	var from := Time.get_ticks_usec()
	if _full:
		lines = _serious(lines)
	var text := "\n".join(lines) + "\n"
	if not _full and _written + text.length() > (WEB_FILE_MOST if OS.has_feature("web") else FILE_MOST):
		_full = true
		text = "\n".join(_serious(lines)) + "\n# the file is full: only warnings and errors from here\n"
	var f := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if f != null:
		f.seek_end()
		f.store_string(text)
		f.close()
		_written += text.length()
	writes += 1
	slowest_write_us = maxi(slowest_write_us, Time.get_ticks_usec() - from)
	_file_mutex.unlock()


static func _serious(lines: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for l in lines:
		var level := level_of(l)
		if level.begins_with(ERROR) or level.begins_with(WARN):
			out.append(l)
	return out


## The level of a line of a journal's file (line): "E", "I*"…; "" for a line of the file's
## own ("# …").
static func level_of(l: String) -> String:
	var parts := l.strip_edges().split(" ", false, 2)
	return parts[1] if parts.size() > 1 and not l.begins_with("#") else ""


## The game is closed: the file ends with a line saying so (a run's file without it
## ended otherwise: a crash, the app killed, the page closed).
static func end() -> void:
	if path == "":
		return
	_mutex.lock()
	_pending.append("# ended at %.3f" % (Time.get_ticks_msec() / 1000.0))
	_mutex.unlock()
	flush(true)


## The files of the runs of this role kept, the newest first (this one too).
static func runs() -> Array:
	var out := []
	if not DirAccess.dir_exists_absolute(DIR):
		return out
	for f in DirAccess.get_files_at(DIR):
		if f.ends_with("-%s.log" % _role):
			out.append(DIR.path_join(f))
	out.sort()
	out.reverse()
	return out


## Removes the oldest files of this role's runs, so that with the one about to begin
## there are RUNS.
static func prune() -> void:
	var kept := runs()
	for i in range(RUNS - 1, kept.size()):
		DirAccess.remove_absolute(kept[i])


## The file of the run before this one, "" when there is none.
static func previous() -> String:
	for p: String in runs():
		if p != path:
			return p
	return ""


## Forgets the entries of this run kept in memory (its file stays).
static func clear() -> void:
	_mutex.lock()
	_entries.clear()
	errors = 0
	warnings = 0
	_mutex.unlock()
