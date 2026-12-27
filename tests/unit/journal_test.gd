extends "res://tests/unit/test_case.gd"
## The game's journal (src/shared/log/journal.gd, docs/systems/logs.md): entries with their
## levels, categories and the player's details apart, the engine's messages taken in by
## JournalLogger, the run's file and the runs kept; what the windows of «Отладка» show
## (DiagReport, without a world: the tabs that need none).

const Journal := preload("res://src/shared/log/journal.gd")
const JournalLogger := preload("res://src/shared/log/journal_logger.gd")
const DiagReport := preload("res://src/client/ui/debug/diag_report.gd")
const RunReport := preload("res://src/client/ui/debug/run_report.gd")
const Connection := preload("res://src/client/net/connection.gd")
const Share := preload("res://src/client/common/share.gd")


func run() -> void:
	_test_entries()
	_test_engine()
	_test_private()
	_test_unseen()
	_test_file()
	_test_runs()
	_test_trimmed()
	_test_shared()


func _test_entries() -> void:
	var from := Time.get_ticks_msec()
	var errors := Journal.errors
	Journal.debug("act", "craft [axe] → true (0 ms)", true)
	Journal.warn("net", "the server answered late")
	Journal.error("save", "the world could not be saved")
	var all := Journal.entries(true, from)
	var anon := Journal.entries(false, from)
	_check(all.size() == 3 and anon.size() == 2 and anon[0][2] == "net",
		"the player's details are apart: the anonymous entries leave them out: %s" % [all])
	_check(Journal.entries(true, from, "EW").size() == 2 and Journal.errors == errors + 1,
		"errors and warnings are picked by their levels and counted")
	_check(Journal.line(all[0]).ends_with("D* act: craft [axe] → true (0 ms)") and Journal.line(all[1]).contains(" W net: "),
		"a line tells the time, the level (a star: about the player), the category and the text: %s" % Journal.line(all[0]))
	_check(Journal.level_of(Journal.line(all[0])) == "D*" and Journal.level_of("# client · started") == "",
		"a file's line gives its level back")


## What the engine says reaches the journal once: a print, an error with the script's
## place; the journal's own printed entries are not taken twice.
func _test_engine() -> void:
	var got := []
	var logger := JournalLogger.new()
	logger.sink = func(level: String, cat: String, text: String) -> void: got.append([level, cat, text])
	OS.add_logger(logger)
	print("a plain print")
	push_warning("a warning pushed")
	logger.echo_thread = OS.get_thread_caller_id()
	print("the journal's own echo")
	logger.echo_thread = -1
	OS.remove_logger(logger)
	_check(got.size() == 2 and got[0] == ["I", "engine", "a plain print"],
		"a print comes in as the engine's message, the journal's echo does not: %s" % [got])
	_check(got.size() == 2 and got[1][0] == "W" and got[1][2].begins_with("a warning pushed (at ")
		and got[1][2].contains("journal_test.gd:"), "a pushed warning comes in with the script's place: %s" % [got])


## The player's details reach no print that is kept: in a computer's or a phone's game (the
## engine's log file) an entry about the player is not printed; the user's folders are cut out
## of the entries.
func _test_private() -> void:
	var got := []
	var logger := JournalLogger.new()
	logger.sink = func(_level: String, _cat: String, text: String) -> void: got.append(text)
	OS.add_logger(logger)
	var echo: int = Journal._echo
	Journal._echo = 0
	Journal.info("net", "joining ws://10.0.0.1:7777 as someone", true)
	Journal.info("net", "joined")
	Journal._echo = echo
	OS.remove_logger(logger)
	_check(got == ["joined"], "where the print is kept an entry about the player is not printed: %s" % [got])
	var scrub: Array = Journal._scrub
	Journal._scrub = ["/home/someone"]
	Journal.warn("save", "cannot open /home/someone/worlds/a.save")
	Journal._scrub = scrub
	var last: Array = Journal.entries(false, 0, "W")[-1]
	_check(last[3] == "cannot open ~/worlds/a.save", "the user's folders are cut out of the entries: %s" % [last])


## A phrase with values, one inside another too, comes into the journal without the unseen mark it begins with (Lang.LINE);
## its words and numbers stay.
func _test_unseen() -> void:
	var phrase := Lang.line("+%d %s", [2, Lang.line("%s (%d)", ["[mushroom]", 3])])
	Journal.debug("ui", "message: %s | %s" % [phrase, phrase], true)
	Journal._from_engine("I", "engine", phrase)
	var got := Journal.entries().slice(-2)
	var told := "\n".join(got.map(func(e: Array) -> String: return Journal.line(e)))
	_check(phrase.contains(Lang.LINE) and not told.contains(Lang.LINE) and not told.contains("u001e"),
		"no unseen mark of a phrase stays in the journal: %s" % told.c_escape())
	_check(told.contains("message: [\"+%d %s\",2,") and told.contains("[mushroom]"),
		"the phrase's words and numbers stay: %s" % told.c_escape())


## The run's file: each anonymous line written (the details never), the end said.
func _test_file() -> void:
	var was: String = Journal.path
	Journal.path = "user://journal_test.log"
	if FileAccess.file_exists(Journal.path):
		DirAccess.remove_absolute(Journal.path)
	var writes: int = Journal.writes
	# Not written by the entries themselves (FLUSH_MS not passed): by the flush below.
	Journal._flushed_at = Time.get_ticks_msec()
	Journal.info("start", "into the file")
	Journal.warn("net", "about the player", true)
	Journal.flush()
	# A write by a task where the build has threads (a PC's virus scanner held a frame at it, 2026-12-14).
	_check(Journal._task >= 0 or not Journal.can_thread(), "the file is written by a task where threads are")
	# Another thread leaves its lines for the main thread's next write.
	Journal.info("start", "from a worker")
	var worker := Thread.new()
	worker.start(Callable(Journal, "flush"))
	worker.wait_to_finish()
	_check(Journal._pending.size() == 1, "a thread other than the main one writes nothing: %s" % [Journal._pending])
	Journal.end()
	var text := FileAccess.get_file_as_string(Journal.path)
	_check(text.contains(" I start: into the file\n") and not text.contains("about the player")
		and text.find("into the file") < text.find("from a worker") and text.find("from a worker") < text.find("# ended at "),
		"the run's file holds the anonymous lines in order and how the run ended: %s" % text)
	_check(Journal._task == -1 and Journal.writes == writes + 2 and Journal.slowest_write_us > 0,
		"the end waits for the task and writes at once, each write timed: %d writes" % (Journal.writes - writes))
	# Without threads (the browser) every write is at once.
	Journal.threads_off = true
	Journal.info("start", "at once")
	Journal.flush(false)
	Journal.threads_off = false
	text = FileAccess.get_file_as_string(Journal.path)
	_check(Journal._task == -1 and text.contains("at once"), "without threads the file is written at once")
	DirAccess.remove_absolute(Journal.path)
	Journal.path = was


## Only the last RUNS runs of a role are kept: the oldest go before a new one begins.
func _test_runs() -> void:
	var role: String = Journal._role
	Journal._role = "unit"
	DirAccess.make_dir_recursive_absolute(Journal.DIR)
	for stamp: String in ["20260101-000000", "20260102-000000", "20260103-000000", "20260104-000000"]:
		var f := FileAccess.open(Journal.DIR.path_join("%s-unit.log" % stamp), FileAccess.WRITE)
		f.store_string("# unit\n")
		f.close()
	Journal.prune()
	var kept := Journal.runs()
	_check(kept.size() == Journal.RUNS - 1 and kept[0].ends_with("20260104-000000-unit.log"),
		"the newest runs are kept, room left for the one beginning: %s" % [kept])
	for p: String in kept:
		DirAccess.remove_absolute(p)
	Journal._role = role


## A copied report tells nothing twice (2026-12-11): small freezes alike in a row once with
## how many, the minute's fps line of the last run once, the engine's lines the journal's
## last lines hold too left out.
func _test_trimmed() -> void:
	var kept := [[52.0, "14:15  52 ms: drawing 41, world 3 · calls 693"], [53.0, "14:15  53 ms: drawing 42, save 2 · calls 690"],
		[57.0, "14:16  57 ms: drawing 46, chunks 3 · calls 690"], [55.0, "14:20  55 ms: engine 37, browser 3"],
		[61.0, "14:28  61 ms: drawing 54, save 1"], [62.0, "14:28  62 ms: drawing 55, save 2"]]
	var grouped := DiagReport._grouped(kept)
	_check(grouped.size() == 4 and grouped[0] == "14:15  52 ms: drawing 41, world 3 · calls 693 (×3 to 14:16, 52–57 ms)"
		and grouped[1].begins_with("14:20  55 ms: engine") and grouped[3] == "14:28  62 ms: drawing 55, save 2",
		"three small freezes alike in a row are one line, two stay apart: %s" % [grouped])
	var lines := RunReport._without_fps(["fps 40 | a: 1", "freeze 51 ms", "fps 41 | b", "WARNING: x", "fps 42 | c: 2"], true)
	_check(lines == ["freeze 51 ms", "WARNING: x", "fps 42 | c: 2"],
		"the engine's log keeps the last fps line only: %s" % [lines])
	var engine := RunReport.not_in("godot.log:\nfreeze 51 ms: engine 37\nERROR: 46 resources still in use",
		["  12.345 I perf: freeze 51 ms: engine 37"])
	_check(engine == "godot.log:\nERROR: 46 resources still in use",
		"the engine's lines the journal holds are not told again: %s" % engine)
	# The pickup's request, every half second and always true, is never told.
	var from := Time.get_ticks_msec()
	var link := Connection.new(func(_bytes: PackedByteArray) -> Variant: return null)
	for i in 3:
		link.request("pickup", [0, false])
	link.request("gesture", ["wave"])
	link.request("pickup", [0, false])
	link.request("gesture", ["bow"])
	var told := Journal.entries(true, from).filter(func(e: Array) -> bool: return e[3].begins_with("pickup")).map(
		func(e: Array) -> String: return e[3])
	_check(told.is_empty(),
		"the pickup's requests are not told: %s" % [told])


## «Поделиться» hands the report over as a text file: named after what is in it, whole, the last one alone in the
## folder it is lent from; where there is nothing to share with it says so and leaves none.
func _test_shared() -> void:
	var game := _ReportGame.new()
	var diag := DiagReport.new(game)
	_check(diag.file_name("analytics").match("cloeverden-analytics-*-????-??-??-??????.txt")
		and diag.file_name("details").match("cloeverden-full-report-*-????-??-??-??????.txt"),
		"the report's file is named after its window, the version and the moment: %s" % diag.file_name("analytics"))
	game.benchmark.lines.append(["Base", "strip", ""])
	_check(diag.file_name("analytics").match("cloeverden-benchmark-*.txt") and diag.file_name("analytics").is_valid_filename(),
		"and after the benchmark once its report is there: %s" % diag.file_name("analytics"))
	Share.lay_out("the one before", "before.txt")
	var told := "ночь · 41 мс\n".repeat(4000)
	var path := Share.lay_out(told, "report.txt")
	_check(FileAccess.get_file_as_string(path) == told and Array(DirAccess.get_files_at(Share.LENT)) == ["report.txt"],
		"a long report is in the file whole, the one shared before is gone: %s" % [DirAccess.get_files_at(Share.LENT)])
	DirAccess.remove_absolute(path)
	_check(not Share.available() and not Share.takes_file() and not Share.file(told, "report.txt")
		and DirAccess.get_files_at(Share.LENT).is_empty(), "a computer has nothing to share with and keeps no file")
	DirAccess.remove_absolute(Share.LENT)


## The game as the report's name asks it: whether a benchmark was run.
class _ReportGame:
	var benchmark := _Bench.new()


class _Bench:
	var lines := []
