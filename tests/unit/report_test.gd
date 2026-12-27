extends "res://tests/unit/test_case.gd"
## «Отправить отчёт» (docs/systems/logs.md, docs/PRIVACY.md): what the last run leaves behind, what was pressed last in it
## and how the report tells it (LastLog, RunReport), the title and the link of the issue on GitHub, what of the player the
## journal's anonymous lines hold back, and a consent given to an older version of the policy (Settings.asks_again).

const Journal := preload("res://src/shared/log/journal.gd")
const LastLog := preload("res://src/client/ui/debug/last_log.gd")
const RunReport := preload("res://src/client/ui/debug/run_report.gd")
const PerfPanel := preload("res://src/client/ui/debug/perf_panel.gd")
const Settings := preload("res://src/client/ui/settings/settings.gd")

const TOOK_TEXTURE := " 2498.771 E engine: Can't allocate a texture of 2048x2048 (at texture_2d_initialize drivers/gles3/storage/texture_storage.cpp:1127 < texture_2d_create drivers/gles3/storage/texture_storage.cpp:870)"


func run() -> void:
	_test_private_lines()
	_test_last_run()
	_test_page()
	_test_presses()
	_test_engine_tail()
	_test_signature()
	_test_link()
	_test_consent_again()
	_test_free_memory()


## The free memory a report tells: on Windows not the page file's too.
func _test_free_memory() -> void:
	var mem := {"physical": 16, "free": 5, "available": 21}
	_check(RunReport.free_memory(mem, true) == 5.0 and RunReport.free_memory(mem, false) == 21.0, "free on Windows, available elsewhere")
	_check(RunReport.free_memory({}, true) == -1.0 and RunReport.free_memory({}, false) == -1.0, "nothing where it is not told")


## An anonymous line names no world, server, player or address, wherever the text of it came from (an error of the engine
## names the file it is about); a line about the player keeps them.
func _test_private_lines() -> void:
	var told := {
		"cannot write user://saves/w1234567/world.dat: full": "cannot write user://saves/…/world.dat: full",
		"cannot read 'user://saves/w-77/players/a1b2c3.dat'": "cannot read 'user://saves/…'",
		"maps/play.example.org_7777/9_4.map is cut": "maps/…/9_4.map is cut",
		"wss://play.example.org:7777/x refused": "wss://… refused",
		"the saves are read, 3 maps": "the saves are read, 3 maps",
	}
	for line: String in told:
		var got := Journal.scrub(line)
		_check(got == told[line] or line.contains("players/") and not got.contains("a1b2c3") and not got.contains("w-77"),
			"an anonymous line names no world, player or server: %s" % got)
		_check(Journal.scrub(line, true) == line, "a line about the player keeps them: %s" % Journal.scrub(line, true))
	var b := Button.new()
	b.text = "Мир бабушки"
	_check(not PerfPanel.tap_text(b).contains("бабушки"), "a tap before a freeze does not tell a world's name: %s" % PerfPanel.tap_text(b))
	b.text = "[settings]"
	_check(PerfPanel.tap_text(b).contains("[settings]"), "it tells the game's own buttons: %s" % PerfPanel.tap_text(b))
	b.free()


## The run before this one as its journal's file tells it: how it ended, each error once, its last lines without the
## player's and with one minute's line.
func _test_last_run() -> void:
	var role: String = Journal._role
	Journal._role = "unit"
	DirAccess.make_dir_recursive_absolute(Journal.DIR)
	var path := Journal.DIR.path_join("20260101-000000-unit.log")
	var lines := ["# unit · Cloeverden 0.6.1704 · 3f9c2ab · started 2026-01-01 00:00:00 · Android",
		"    1.000 I start: up", "    2.000 E view: twice", "    3.000 I* act: about the player", "    4.000 E view: twice",
		"   61.000 I perf: fps 40 | a", "  121.000 I perf: fps 41 | b", TOOK_TEXTURE]
	for i in 60:
		lines.append("  300.%03d I world: chunk %d" % [i, i])
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	var run := _last_run()
	_check(run.kept and not run.ended and run.version == "0.6.1704" and run.serious.size() == 2 and run.serious[0].begins_with("    4.000"),
		"the build, how it ended, and each error once: %s" % [run])
	_check(run.tail.size() == RunReport.LINES and run.tail[-1].ends_with("chunk 59"), "its last lines, the newest at the end")
	_check(not "\n".join(RunReport.lines_of(run)).contains("about the player"), "nothing about the player is told")
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string("\n".join(lines.slice(0, 7)) + "\n# ended at 130.000\n")
	f.close()
	run = _last_run()
	_check(run.ended and run.tail == ["    1.000 I start: up", "    2.000 E view: twice", "    4.000 E view: twice", "  121.000 I perf: fps 41 | b"],
		"a run that ended by quitting, the minute's line the last time only: %s" % [run.tail])
	# A version before this report named the town, the player's file, the world and the server in anonymous lines.
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string("\n".join([lines[0], "    1.000 I server: real weather: Tver: +3 (code 3)",
		"    2.000 W save: saves/w_991/chunks could not be read", "    3.000 I net: joining wss://home.example:9 as a client",
		"    4.000 E save: Ann.json could not become 5f2c.json: Failed", "    5.000 I perf: freeze 90 ms: drawing 70 · tap press Ann's world"]) + "\n")
	f.close()
	run = _last_run()
	_check(run.tail == ["    2.000 W save: saves/…/chunks could not be read", "    3.000 I net: joining wss://… as a client",
		"    5.000 I perf: freeze 90 ms: drawing 70"] and run.serious == [run.tail[0]],
		"a run of a version that named the player's things tells none of them: %s" % [run])
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string("\n".join([lines[0].replace(".1704", ".%d" % RunReport.NAMELESS_SINCE), "    5.000 I perf: freeze 90 ms: drawing 70 · tap press [menu]"]) + "\n")
	f.close()
	_check(_last_run().tail == ["    5.000 I perf: freeze 90 ms: drawing 70 · tap press [menu]"], "a newer one keeps what was tapped, a key")
	# The engine's log of such a run holds the same texts, as they were printed.
	_check("\n".join(RunReport.nameless(PackedStringArray(["godot.log:", "real weather: Tver: +3 (code 3)",
		"freeze 90 ms: drawing 70 · tap press Ann's world", "fps 40 | a · b"]))) == "godot.log:\nfreeze 90 ms: drawing 70\nfps 40 | a · b",
		"nor does the engine's log of it")
	DirAccess.remove_absolute(path)
	run = _last_run()
	_check(not run.kept and RunReport.lines_of(run).is_empty(), "with no run before, nothing is told")
	Journal._role = role


## The last run without the engine's own log, which is of whatever this machine ran before the test.
func _last_run() -> Dictionary:
	var run := RunReport.last_run()
	run.engine = ""
	return run


## In a browser the page keeps the run's first line and the last ones at once; the next start puts them after the file's,
## which gets them a minute at a time, or tells them alone when the file is of a run before.
func _test_page() -> void:
	var was: PackedStringArray = LastLog._lines
	LastLog._lines = PackedStringArray()
	LastLog._keep("# client · started")
	for i in LastLog.PAGE_LINES + 5:
		LastLog._keep("line %d" % i)
	var kept: PackedStringArray = LastLog._lines
	_check(kept.size() == LastLog.PAGE_LINES + 1 and kept[0] == "# client · started" and kept[1] == "line 5" and kept[-1] == "line 44",
		"the page keeps the first line and the last %d: %s" % [LastLog.PAGE_LINES, kept])
	LastLog._lines = was
	var file := PackedStringArray(["# run 2", "a", "b", "c"])
	_check(RunReport.with_page(file, PackedStringArray(["# run 2", "b", "c", "d"])) == PackedStringArray(["# run 2", "a", "b", "c", "d"]),
		"what the file did not get comes after it, nothing twice")
	_check(RunReport.with_page(file, PackedStringArray(["# run 3", "a"])) == PackedStringArray(["# run 3", "a"])
		and RunReport.with_page(PackedStringArray(), PackedStringArray(["# run 3", "a"])).size() == 2,
		"a file of a run before is left out")
	_check(RunReport.with_page(file, PackedStringArray()) == file, "off the web the file alone")
	# The page hears the lines the file gets, the first one too: nothing about the player.
	var heard := []
	var path: String = Journal.path
	Journal.path = "user://report_test.log"
	Journal.line_sink = func(l: String) -> void: heard.append(l)
	Journal.debug("act", "about the player", true)
	Journal.debug("view", "for everyone")
	Journal.line_sink = Callable()
	Journal._pending.clear()
	Journal.path = path
	_check(heard.size() == 1 and heard[0].ends_with("view: for everyone"), "the page is told only the anonymous lines: %s" % [heard])


## What was pressed last is on the disk before it does its work, while the game is in front only, and the report of a run
## that crashed tells it: in its text, its short part and its title when no error was told.
func _test_presses() -> void:
	var was := [LastLog._begun, LastLog._front, LastLog.pressed_now, LastLog.presses, LastLog.crashed]
	LastLog._begun = true
	LastLog.pressed_now = PackedStringArray()
	LastLog.running(true)
	for i in LastLog.PRESSES:
		LastLog.pressed("press Button «[things]»" if i % 2 == 0 else "lift Button «[things]»")
	LastLog.pressed("lift Button «[cards]»")
	var kept := LastLog._presses_in(FileAccess.get_file_as_string(LastLog.RUNNING))
	_check(kept.size() == LastLog.PRESSES and kept[-1].ends_with(" lift Button «[cards]»") and kept[0].ends_with(" lift Button «[things]»"),
		"the last presses are kept, the newest at the end: %s" % [kept])
	LastLog.running(false)
	LastLog.pressed("lift world")
	_check(not FileAccess.file_exists(LastLog.RUNNING), "sent away, the game leaves no mark of a crash behind, whatever is let go then")
	_check(LastLog._presses_in("1").is_empty() and LastLog._presses_in("").is_empty(), "a version that kept none tells none")
	LastLog.presses = kept
	var run := _run_of([])
	run.presses = RunReport.last_run().presses
	_check(run.presses == Array(kept) and RunReport.signature(run) == "no error told after lift Button «[cards]»",
		"a crash with no error is known by what was pressed: %s" % RunReport.signature(run))
	_check(RunReport.lines_of(run).slice(-LastLog.PRESSES - 1) == [RunReport.PRESSES_HEAD] + Array(kept), "the report ends with them")
	var report := RunReport.new({"settings": _quiet().new(null)})
	report.run = run
	_check(report.short(0).ends_with("\nPressed last: " + kept[-1]), "its short part tells the last one: %s" % report.short(0))
	run = _run_of([TOOK_TEXTURE])
	run.presses = Array(kept)
	_check(RunReport.signature(run).begins_with("Can't allocate"), "an error told goes before them")
	LastLog._begun = was[0]
	LastLog._front = was[1]
	LastLog.pressed_now = was[2]
	LastLog.presses = was[3]
	LastLog.crashed = was[4]
	# The game's keys by what they do, never what is written with them.
	var said := func(code: int, writing := false, down := true) -> String:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.pressed = down
		return PerfPanel.key_text(e, writing)
	_check([said.call(KEY_F3), said.call(KEY_K), said.call(KEY_ESCAPE), said.call(KEY_ESCAPE, true)] == ["stats", "book", "Esc", "Esc"],
		"a key of the game is told by what it does")
	_check([said.call(KEY_K, true), said.call(KEY_K, false, false), said.call(KEY_W), said.call(KEY_F9)] == ["", "", "", ""],
		"one of a word being written, one let go, one of walking and one that does nothing are not")


## The end of the last run's log by the engine: of the newest file, the errors told before its last lines first.
func _test_engine_tail() -> void:
	DirAccess.make_dir_recursive_absolute(LastLog.DIR)
	var files := ["godot2099-01-01T00.00.00.log", "godot2099-01-02T00.00.00.log"]
	for file: String in files:
		var lines := PackedStringArray(["ERROR: refused", "   at: compile (x.cpp:1)", "fps 40 | a"])
		for i in RunReport.ENGINE_LINES:
			lines.append("line %d of %s" % [i, file])
		FileAccess.open(LastLog.DIR.path_join(file), FileAccess.WRITE).store_string("\n".join(lines))
	_check(LastLog.newest() == files[1], "the newest log is the last run's: %s" % LastLog.newest())
	var told := RunReport.engine_tail()
	_check(told.begins_with("%s:\nERROR: refused\n   at: compile (x.cpp:1)\n...\nline 0 of %s\n" % [files[1], files[1]])
		and told.ends_with("\nline %d of %s" % [RunReport.ENGINE_LINES - 1, files[1]]), "its end is told, the errors before it too: %s" % told)
	for file: String in files:
		DirAccess.remove_absolute(LastLog.DIR.path_join(file))


## The same crash of two players has one title: its error without its numbers, where it happened.
func _test_signature() -> void:
	var run := _run_of([TOOK_TEXTURE])
	_check(RunReport.signature(run) == "Can't allocate a texture of N (texture_2d_initialize, texture_storage.cpp)",
		"the error with N for its numbers and the first place: %s" % RunReport.signature(run))
	run = _run_of([TOOK_TEXTURE, "    1.000 W view: the video memory is low: 1480 MB of 1536"])
	_check(RunReport.signature(run).begins_with("Can't allocate"), "a warning after it does not hide it")
	run = _run_of(["    1.000 E script: Invalid access to key 'x2' at 0x7f3a (at step res://src/a.gd:12)"])
	_check(RunReport.signature(run) == "Invalid access to key 'x2' at N (step, a.gd)", "names keep their numbers: %s" % RunReport.signature(run))
	run = _run_of([])
	_check(RunReport.signature(run) == "no error told", "a crash with no error says so")
	run.trace = ["0.50 s the world is read", "12.25 s chunk 14 of 81"]
	_check(RunReport.signature(run) == "stopped loading at chunk N of N", "a loading that never ended: %s" % RunReport.signature(run))
	run.died = "RuntimeError: memory access out of bounds"
	_check(RunReport.signature(run) == "RuntimeError: memory access out of bounds", "what stopped the page goes first")
	run = _run_of([])
	run.over = false
	run.freezes = ["12:04  7120 ms: drawing 6804, chunks 210 · tap", "3:10  5230 ms: chunks 5100"]
	_check(RunReport.signature(run) == "drawing", "a freeze by what took the most of it: %s" % RunReport.signature(run))


## The link fits what GitHub's signing in and Windows let through, whatever the error is written in, and is whole; the
## short part goes into the body too only for a phone, whose GitHub app knows no forms.
func _test_link() -> void:
	var report := RunReport.new({"settings": _quiet().new(null)})
	var long := "    9.000 E script: %s (at step res://src/a.gd:12)" % "ошибка ".repeat(80)
	for serious: Array in [[TOOK_TEXTURE], [long]]:
		report.run = _run_of(serious)
		report.run.tail = []
		for i in RunReport.LINES:
			report.run.tail.append("  %d.000 I perf: freeze %d ms: drawing 52, chunks 12 · torch" % [100 + i, 60 + i])
		for most: int in [RunReport.LINK_MOST, RunReport.LINK_MOST_WINDOWS]:
			for phone: bool in [false, true]:
				var link := report.link_within(most, phone)
				_check(link.length() <= most and link.begins_with("https://github.com/randomboygh/cloeverden/issues/new?template=crash.yml&title=Crash%20"),
					"the link fits %d: %d" % [most, link.length()])
				_check(link.contains("&body=") == phone and not link.contains("labels="), "the body only for a phone, no labels")
				var said := link.get_slice("&short=", 1).get_slice("&body=", 0).uri_decode()
				_check(report.short(RunReport.LINES).begins_with(said.get_slice("\nError: ", 0)) and said.contains("\nError: ")
					and not said.contains("\uFFFD"), "the short part arrives whole: %s" % said.left(200))
	report.run = _run_of([TOOK_TEXTURE])
	report.run.tail = ["    1.000 I start: up", TOOK_TEXTURE]
	_check(report.link_within(RunReport.LINK_MOST, false).uri_decode().contains(RunReport.LAST_LINES_HEAD + "\n    1.000 I start: up\n"),
		"the last lines come with it while they fit")
	_check(report.text("Копал  ").contains("What happened: Копал\n") and not report.text(" ").contains("What happened"),
		"the player's words stand under the first line, if any")


## A run of errors `serious` that ended without quitting.
func _run_of(serious: Array) -> Dictionary:
	return {"kept": true, "over": true, "head": "", "version": "0.6.1704", "system": "Android", "ended": false, "died": "",
		"serious": serious, "tail": serious.duplicate(), "freezes": [], "presses": [], "trace": [], "engine": ""}


## The settings that touch neither the picture nor the sound.
func _quiet() -> GDScript:
	var quiet := GDScript.new()
	quiet.source_code = "extends \"res://src/client/ui/settings/settings.gd\"\nfunc apply() -> void:\n\tpass\n"
	quiet.reload()
	return quiet


## A consent given to an older version of the policy holds no more, and is asked for once: until it is answered the old
## record stays in the file, so the next start asks too.
func _test_consent_again() -> void:
	var was: String = Settings.path
	Settings.path = "user://test_consent.cfg"
	var quiet := _quiet()
	for given: Array in [["improve", true, true], ["analytics", true, false], ["", false, false]]:
		for yes: bool in [true, false]:
			var cfg := ConfigFile.new()
			cfg.set_value("privacy", "version", 1)
			cfg.set_value("privacy", "analytics", given[1])
			cfg.set_value("privacy", "improve", given[2])
			cfg.set_value("privacy", "given", {"analytics": "2026-11-30 01:23:45 by player"})
			cfg.save(Settings.path)
			var s = quiet.new(null)
			s.load()
			_check(s.asks_again == given[0] and not s.analytics and not s.improve, "an older consent holds no more and is asked for: %s" % [given])
			s.keep("freeze_quiet", true)
			s = quiet.new(null)
			s.load()
			_check(s.asks_again == given[0] and s.values.freeze_quiet, "unanswered, it is asked for at the next start")
			if given[0] == "":
				continue
			s.set_consent(given[0], yes)
			s = quiet.new(null)
			s.load()
			_check(s.asks_again == "" and s.analytics == yes and s.improve == (yes and given[2]), "answered once, it holds: %s, %s" % [given, yes])
	for p: String in [Settings.path, Settings.path + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	Settings.path = was
