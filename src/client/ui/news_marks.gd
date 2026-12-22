extends RefCounted
## The interface's novelty marks: a part of the interface new, improved, changed, fixed or made
## faster in a recent build is lit in its kind's colour (a frame round a button, a tab or a
## cell; a shade and a line under a row of a list), until the player has seen it. The way to a
## hidden one (the menu button, «Настройки», the tab) carries the green dot instead: a light or
## a dot, never both (user 2026-12-21). The rules all dots follow, the red ones too: dot.gd.
##
## MARKS is the one table: a change of the interface adds a line `id: [kind, date]`, the date
## the PR was made (UTC, "2026-12-21"). An id is a path, its parts the ways to it:
## "settings/interface/fade_when_idle" is the row «[fade_when_idle]» on the tab «Интерфейс»
## of «Настройки»; `under("settings")` is what the way's dot asks.
##
## A mark shows while it is not seen, at most AGE_DAYS after its date, and only to a device
## that ran a build older than it (Updates.before): a fresh install starts with nothing marked.
## Seen: a button when pressed, a row once it was on the screen (its light stays until its tab is
## left: `paint_rows`, `saw`). Kept on this device in user://news.cfg. The setting «Новинки»
## (`news_marks`): «все» (by default), «непрочитанное» (the red dots alone), «выкл» (no dots at all).

const Updates := preload("res://src/client/net/updates.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Dot := preload("res://src/client/ui/kit/dot.gd")

const PATH := "user://news.cfg"
## How long a mark shows after its date, seen or not.
const AGE_DAYS := 14
## How far a row's light reaches past its ends, UI pixels (within the list's inset, UiStyle.BAR_GAP).
const ROW_OUT := 4
## The kinds and their colours, those of «Что нового» (its icons change_<kind>, tools/build_info.py
## KINDS) and "changed" (moved, works otherwise) of its own.
const KINDS := {
	"new": UiStyle.GOOD,
	"better": Color("#9fd2f7"),
	"changed": Color("#b79be3"),
	"fix": Color("#a9b0b4"),
	"fast": Color("#f6d27a"),
}
## The marked parts: id → [kind, date].
const MARKS := {
	"settings/interface/interface_style": ["new", "2026-12-21"],
	"settings/interface/news_marks": ["new", "2026-12-21"],
	"settings/interface/fade_when_idle": ["new", "2026-12-21"],
	"settings/game/walk_to_a_tap": ["new", "2026-12-21"],
	"settings/interface/windows": ["new", "2026-12-20"],
	"changes/week": ["new", "2026-12-21"],
	"settings/interface/asks_place": ["new", "2026-12-22"],
	"person/duel": ["new", "2026-12-22"],
	"settings/interface/interface_size": ["fix", "2026-12-22"],
	"new/start": ["new", "2026-12-22"],
	"host/settings/cheats_allow": ["new", "2026-12-22"],
	"book/tips": ["new", "2026-12-22"],
	"book/items/steps": ["new", "2026-12-22"],
	"craft/batch": ["new", "2026-12-22"],
}

## The setting «Новинки» is «все» (SettingsApply).
static var enabled := true
## Every mark shown whatever its date or being seen (the screenshot tool, tests).
static var all_shown := false
## The tests' own file.
static var path := PATH
## The marks table in use (tests put their own).
static var marks: Dictionary = MARKS
static var _loaded := false
static var _start := ""
static var _seen := {}


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	_seen.clear()
	var cfg := ConfigFile.new()
	cfg.load(path)
	for k in cfg.get_value("news", "seen", PackedStringArray()):
		_seen[k] = true
	_start = str(cfg.get_value("news", "start", ""))
	if _start == "":
		# First run of this feature: what came since the day of the build run before is new; a
		# fresh install (no build before) starts from now, after every mark's date: none shown.
		Updates.note_run()
		_start = Updates.before.substr(0, 10) if Updates.before != "" else _now()
		cfg.set_value("news", "start", _start)
		cfg.save(path)


## Forgets what was read of the file (Caches.forget_marks, tests).
static func forget() -> void:
	_loaded = false


static func _now() -> String:
	return Time.get_datetime_string_from_system(true) + "Z"


## The kind of mark `id` shows now (a key of KINDS), "" for none.
static func kind(id: String) -> String:
	if not enabled or not marks.has(id):
		return ""
	var m: Array = marks[id]
	if all_shown:
		return m[0]
	_load()
	if _seen.has(id) or str(m[1]) < _start:
		return ""
	var at := Time.get_unix_time_from_datetime_string(str(m[1]))
	if Time.get_unix_time_from_system() > at + AGE_DAYS * 86400:
		return ""
	return m[0]


## Whether a mark shows under path `prefix` (itself or a part below; a way to several parts names their paths with "|"
## between): the dot on the way to it.
static func under(prefix: String) -> bool:
	var ways := Array(prefix.split("|"))
	return marks.keys().any(func(id: String) -> bool:
		return kind(id) != "" and ways.any(func(w: String) -> bool: return w == "" or id == w or id.begins_with(w + "/")))


## Notes `id` (and every mark under it) as seen.
static func see(id: String) -> void:
	see_all([id])


## Notes the marks `ids` (and every mark under them) as seen.
static func see_all(ids: Array) -> void:
	_load()
	var changed := false
	for m: String in marks:
		if not _seen.has(m) and kind(m) != "" and ids.any(func(id: String) -> bool: return m == id or m.begins_with(id + "/")):
			_seen[m] = true
			changed = true
	if changed:
		var cfg := ConfigFile.new()
		cfg.load(path)
		cfg.set_value("news", "seen", PackedStringArray(_seen.keys()))
		cfg.set_value("news", "start", _start)
		cfg.save(path)


## Lights the marked rows among `rows` (ChoiceRows.rows, the meta `news_id` of each its mark's id) of the page whose
## marks stand under the path `page`; `sight` (Sight, of the page's list) then tells which of those lit the player saw.
## A mark of the page with no row here (a setting this device does not show) is seen at once: nothing would show it.
static func paint_rows(rows: Array, page: String, sight: Node) -> void:
	var lit := {}
	for r: Dictionary in rows:
		var row: Control = r.row
		if row != null and row.has_meta("news_id"):
			var id: String = row.get_meta("news_id")
			paint(row, id, "fill")
			if kind(id) != "":
				lit[id] = row
	see_all(marks.keys().filter(func(m: String) -> bool: return m.begins_with(page + "/") and not lit.has(m)))
	sight.watch(lit)


## The page `sight` watches is left (another tab picked, the window closed): its marked rows that were on the screen are
## seen.
static func saw(sight: Node) -> void:
	see_all(sight.take())
	sight.watch({})


## Marks `c` as mark `id` asks: `style` "frame" lights the part itself (a button, a tab, a cell: a frame in its kind's
## colour), "fill" a row (its box, a container: a shade and a line drawn behind its parts), "dot" the way to the marks
## under it (`id` taken as a path: the green dot, where a light would say the part itself is new). What a control
## shows of these and of the red dot is Dot's to pick (dot.gd). Call again to renew (after `see`, or the setting
## changed).
static func paint(c: Control, id: String, style := "frame") -> void:
	match style:
		"dot":
			Dot.lead(c, under(id))
		"frame":
			Dot.light(c, KINDS.get(kind(id), Color.TRANSPARENT))
		"fill":
			light_row(c, kind(id))


## Lights row `c` (its box) in the colour of kind `k` (of KINDS, "" for none), drawn behind its parts.
static func light_row(c: Control, k: String) -> void:
	c.set_meta("news", k)
	if not c.draw.is_connected(_draw_fill.bind(c)):
		c.draw.connect(_draw_fill.bind(c))
	c.queue_redraw()


## Lights button `b` and notes it seen when pressed (the light stays until painted again).
static func watch(b: BaseButton, id: String, style := "frame") -> void:
	paint(b, id, style)
	if not b.pressed.is_connected(see.bind(id)):
		b.pressed.connect(see.bind(id))


## Behind a row: a shade of the kind's colour and a line along its bottom, ROW_OUT past its
## ends (off its name's first letter, past a switch's track).
static func _draw_fill(c: Control) -> void:
	var k: String = c.get_meta("news", "")
	if k == "":
		return
	var col: Color = KINDS[k]
	var r := Rect2(-ROW_OUT, -1, c.size.x + 2 * ROW_OUT, c.size.y + 2)
	c.draw_rect(r, Color(col, 0.16))
	c.draw_rect(Rect2(r.position.x, r.end.y - 1, r.size.x, 1), col)
