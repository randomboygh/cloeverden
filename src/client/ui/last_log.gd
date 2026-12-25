extends RefCounted
## How the game's last run on this device ended, and the end of its log: whether it crashed (`crashed`: the main menu
## offers its report, MenuPages.open_report) and what was told last (`tail`), for that report (RunReport) and «Аналитика»
## → «Прошлый запуск» (DiagReport). An app on a phone that crashes shows no message, but the
## engine's file log (user://logs, on a computer and on Android) tells after the next start what it was doing last. The
## engine renames the last run's godot.log to godot<date and time>.log at the start, so the newest of those is it.
## A browser keeps no such file: there the page itself (PAGE) keeps, in its localStorage, that the game runs in front,
## what stopped it for good and the journal's last lines, which its file gets a minute at a time.

const Journal := preload("res://src/shared/log/journal.gd")

const DIR := "user://logs"
const LINES := 30
## How the minute's line of frame statistics starts (MainFrame._report_fps).
const FPS_LINE := "fps "
## Errors logged before the last LINES lines that are shown too (errors).
const ERRORS := 12
## Kept while the game runs in front: found at the next start, the last run ended in a
## crash, not by quitting or being sent away (main.gd _notification). It holds what was pressed last (pressed).
const RUNNING := "user://running"
## The presses and lifts kept (pressed): three taps.
const PRESSES := 6
## The journal's last lines a page keeps, its first one (the build, when the run started) besides.
const PAGE_LINES := 40

## The page's part (strict, no `arguments`: CLAUDE.md), `window.cloeverden_last`: `crashed`, `error`, `lines` and `presses`
## are of the page before, read and taken away at once. The page is in front from the start until it is hidden, left or closed. Two
## things end the game for good while the page goes on. An error of the engine's code (WebAssembly) nobody caught: no
## frame comes after it; kept until a line of the journal comes, which tells that the engine lives. The graphics context
## lost: the engine draws nothing after it and asks to reload the page; a hidden page loses it often, which is told only
## once the player came back to it. The error's text is without the addresses in it (the page's own may be a player's
## server).
const PAGE := """
(function () {
	'use strict';
	if (window.cloeverden_last) {
		return;
	}
	var store = null;
	try {
		store = window.localStorage;
	} catch (e) {
		store = null;
	}
	function take(key) {
		var kept = '';
		try {
			kept = (store && store.getItem(key)) || '';
			if (kept) {
				store.removeItem(key);
			}
		} catch (e) {
			kept = '';
		}
		return kept;
	}
	function put(key, value) {
		try {
			if (store && value) {
				store.setItem(key, value);
			} else if (store) {
				store.removeItem(key);
			}
		} catch (e) {
			store = null;
		}
	}
	var RUNNING = 'cloeverden_running';
	var ERROR = 'cloeverden_error';
	var LINES = 'cloeverden_lines';
	var PRESSES = 'cloeverden_presses';
	var ran = take(RUNNING);
	var me = { error: take(ERROR), lines: take(LINES), presses: take(PRESSES), crashed: 0 };
	me.crashed = ran || me.error ? 1 : 0;
	var stopped = false;
	var lost = false;
	me.keep = function (lines) {
		if (stopped) {
			stopped = false;
			put(ERROR, '');
		}
		put(LINES, lines);
	};
	me.press = function (presses) {
		put(PRESSES, presses);
	};
	function shown() {
		return document.visibilityState !== 'hidden';
	}
	function front(on) {
		put(RUNNING, on ? '1' : '');
	}
	document.addEventListener('visibilitychange', function () {
		front(shown());
		if (lost && shown()) {
			put(ERROR, 'The graphics context was lost while the page was hidden');
		}
	});
	window.addEventListener('pagehide', function () {
		front(false);
	});
	window.addEventListener('pageshow', function () {
		front(shown());
	});
	window.addEventListener('error', function (evt) {
		var e = evt.error;
		var stack = String((e && e.stack) || '');
		var engine = (typeof WebAssembly !== 'undefined' && e instanceof WebAssembly.RuntimeError) || stack.indexOf('wasm') >= 0;
		if (!engine || stopped || lost) {
			return;
		}
		stopped = true;
		var told = [String(evt.message || e)].concat(stack.split('\\n').slice(0, 8));
		put(ERROR, told.join('\\n').replace(/[a-z]+:\\/\\/[^\\s)]*\\//g, '').slice(0, 1500));
	});
	document.addEventListener('webglcontextlost', function (evt) {
		if (evt.target && evt.target.id === 'canvas') {
			lost = true;
			stopped = false;
			put(ERROR, shown() ? 'The graphics context was lost' : '');
		}
	}, true);
	front(shown());
	window.cloeverden_last = me;
})();
"""

## The last run crashed (begin): the main menu offers its report.
static var crashed := false
static var _begun := false
## The page's part (PAGE), null off the web.
static var _page: JavaScriptObject = null
## The journal's lines the page before this one kept: its first and the last PAGE_LINES, those its file lacks among them.
static var page_lines := PackedStringArray()
## The error that stopped it, "" for none told.
static var page_error := ""
static var _lines := PackedStringArray()
## What was pressed and let go last before the last run crashed, the oldest first (pressed).
static var presses := PackedStringArray()
## The same of this run.
static var pressed_now := PackedStringArray()
## The game is in front (running).
static var _front := false


## At the game's first start in this process (not again for another world): whether the last run crashed; the game runs
## now.
static func begin() -> void:
	if _begun:
		return
	_begun = true
	if OS.has_feature("web"):
		_begin_page()
		return
	crashed = FileAccess.file_exists(RUNNING) and tail() != ""
	if crashed:
		presses = _presses_in(FileAccess.get_file_as_string(RUNNING))
	running(true)


static func _begin_page() -> void:
	JavaScriptBridge.eval(PAGE, true)
	_page = JavaScriptBridge.get_interface("cloeverden_last")
	if _page == null:
		return
	crashed = int(_page.crashed) == 1
	page_error = Journal.scrub(str(_page.error))
	page_lines = str(_page.lines).split("\n", false)
	if crashed:
		presses = str(_page.presses).split("\n", false)
	Journal.line_sink = Callable(load("res://src/client/ui/last_log.gd"), "_keep")


## A line of the journal, kept by the page at once.
static func _keep(line: String) -> void:
	_lines.append(line)
	if _lines.size() > PAGE_LINES + 1:
		_lines.remove_at(1)
	if _page != null:
		_page.keep("\n".join(_lines))


## The game is in front (true) or was closed or sent away (false). A page tells that by itself (PAGE).
static func running(on: bool) -> void:
	if not _begun or OS.has_feature("web"):
		return
	_front = on
	if on:
		_write_running()
	elif FileAccess.file_exists(RUNNING):
		DirAccess.remove_absolute(RUNNING)


static func _write_running() -> void:
	var f := FileAccess.open(RUNNING, FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(PackedStringArray(["1"]) + pressed_now))


## The presses in the text of RUNNING, under its first line.
static func _presses_in(text: String) -> PackedStringArray:
	return text.split("\n", false).slice(1)


## Something was pressed or let go (`what`: PerfPanel.tap_text), kept at once, before it does its work: a script's error,
## which a build for players does not check for, ends the game with no word in any log (the book's «Cards» opened over a
## list scrolled down, 0.6.1767), and the report names the button then.
static func pressed(what: String) -> void:
	pressed_now.append("%.3f %s" % [Time.get_ticks_msec() / 1000.0, what])
	if pressed_now.size() > PRESSES:
		pressed_now.remove_at(0)
	if _page != null:
		_page.press("\n".join(pressed_now))
	elif _front:
		# Not once sent away: found at the next start, RUNNING would tell of a crash.
		_write_running()


## The last LINES lines of the last run's log, "" when there is none, after the errors
## logged before them (errors); in a browser the error that stopped the page before.
static func tail() -> String:
	if OS.has_feature("web"):
		return "kept by the page:\n%s" % page_error if page_error != "" else ""
	var dir := DirAccess.open(DIR)
	if dir == null:
		return ""
	var newest := ""
	for f in dir.get_files():
		if f.begins_with("godot") and f.ends_with(".log") and f != "godot.log" and f > newest:
			newest = f
	if newest == "":
		return ""
	var text := FileAccess.get_file_as_string(DIR.path_join(newest)).strip_edges()
	var lines := _without_repeats(text.split("\n"))
	var start := maxi(0, lines.size() - LINES)
	var earlier := errors(lines.slice(0, start))
	if earlier.is_empty():
		return "%s:\n%s" % [newest, "\n".join(lines.slice(start))]
	return "%s:\n%s\n...\n%s" % [newest, "\n".join(earlier), "\n".join(lines.slice(start))]


## Log lines `lines` without the minute's fps lines (MainFrame._report_fps) but the last:
## 22 of them stood in a row in a copied report (2026-12-11).
static func _without_repeats(lines: PackedStringArray) -> PackedStringArray:
	var last := -1
	for i in lines.size():
		if lines[i].begins_with(FPS_LINE):
			last = i
	var out := PackedStringArray()
	for i in lines.size():
		if i == last or not lines[i].begins_with(FPS_LINE):
			out.append(lines[i])
	return out


## The errors among log lines `lines`, each once with the line under it where the engine
## says where it was ("at: ..."), at most ERRORS: a graphics driver's refusal to build a
## shader is logged as the world loads, long before a playtest's last LINES lines (the
## trees gone on an Adreno 840, 2026-11-27, showed none of it).
static func errors(lines: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	var seen := {}
	for i in lines.size():
		var line := lines[i]
		if not (line.begins_with("ERROR:") or line.begins_with("SHADER ERROR:") or line.begins_with("USER ERROR:")) \
				or seen.has(line):
			continue
		if seen.size() >= ERRORS:
			break
		seen[line] = true
		out.append(line)
		if i + 1 < lines.size() and lines[i + 1].strip_edges().begins_with("at:"):
			out.append(lines[i + 1])
	return out
