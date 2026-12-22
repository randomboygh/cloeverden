extends RefCounted
## The interface's novelty marks: a part of the interface new, improved, changed, fixed or made
## faster in a recent build is lit in its kind's colour (a frame round a button, a tab or a
## cell; a shade and a line under a row of a list), until the player has seen it. The way to a
## hidden one (the menu button, «Настройки», the tab) carries a dot of that colour instead: a
## light or a dot, never both (user 2026-12-21). Another thing than the red dot of Kit.dot
## («something unread»: the book's entries, new recipes, a newer build).
##
## MARKS is the one table: a change of the interface adds a line `id: [kind, date]`, the date
## the PR was made (UTC, "2026-12-21"). An id is a path, its parts the ways to it:
## "settings/interface/fade_when_idle" is the row «[fade_when_idle]» on the tab «Интерфейс»
## of «Настройки»; `under("settings")` is what the way's dot asks.
##
## A mark shows while it is not seen, at most AGE_DAYS after its date, and only to a device
## that ran a build older than it (Updates.before): a fresh install starts with nothing marked.
## Seen: a button when pressed, a row when its tab was shown (its light stays while the tab
## stays open). Kept on this device in user://news.cfg. The setting «Новинки» (`news_marks`):
## «все» (by default), «непрочитанное» (only Kit.dot's red dots), «выкл» (no dots at all).

const Updates := preload("res://src/client/net/updates.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")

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
	"settings/interface/walk_to_a_tap": ["new", "2026-12-21"],
	"settings/interface/windows": ["new", "2026-12-20"],
	"changes/week": ["new", "2026-12-21"],
	"settings/interface/asks_place": ["new", "2026-12-22"],
	"settings/interface/controls_card": ["new", "2026-12-22"],
	"person/duel": ["new", "2026-12-22"],
	"settings/interface/interface_size": ["fix", "2026-12-22"],
	"new/start": ["new", "2026-12-22"],
	"host/settings/cheats_allow": ["new", "2026-12-22"],
	"book/tips": ["new", "2026-12-22"],
	"book/items/steps": ["new", "2026-12-22"],
	"craft/batch": ["new", "2026-12-22"],
	"hud/book": ["new", "2026-12-22"],
	"editors": ["new", "2026-12-22"],
	"works": ["new", "2026-12-22"],
	"bag/lock": ["changed", "2026-12-22"],
	"bag/manual": ["changed", "2026-12-22"],
	"bag/sort": ["changed", "2026-12-22"],
	"bag/put": ["new", "2026-12-22"],
	"bag/mark": ["changed", "2026-12-22"],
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


## Forgets what was read (tests).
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


## The kind of the newest mark shown under path `prefix` (itself or a part below; a way to several
## parts names their paths with "|" between), "" for none: the dot on the way to it.
static func under(prefix: String) -> String:
	var ways := prefix.split("|")
	var best := ""
	var best_date := ""
	for id: String in marks:
		if Array(ways).any(func(w: String) -> bool: return w == "" or id == w or id.begins_with(w + "/")):
			var k := kind(id)
			if k != "" and str(marks[id][1]) > best_date:
				best = k
				best_date = str(marks[id][1])
	return best


## Notes `id` (and every mark under it) as seen.
static func see(id: String) -> void:
	_load()
	var cfg := ConfigFile.new()
	cfg.load(path)
	var changed := false
	for m: String in marks:
		if (m == id or m.begins_with(id + "/")) and not _seen.has(m) and kind(m) != "":
			_seen[m] = true
			changed = true
	if changed:
		cfg.set_value("news", "seen", PackedStringArray(_seen.keys()))
		cfg.set_value("news", "start", _start)
		cfg.save(path)


## Lights `c` as mark `id` asks: `style` "frame" (a button, a tab, a cell), "fill" (a row:
## its box, a container, drawn behind its parts) or "dot" (the way to marks under it, `id`
## taken as a path: the dot alone, where a light would say the part itself is new). Call again
## to renew (after `see`, or the setting changed).
static func paint(c: Control, id: String, style := "frame") -> void:
	var k := under(id) if style == "dot" else kind(id)
	c.set_meta("news", [k, style])
	if c is Container:
		if not c.draw.is_connected(_draw_box.bind(c)):
			c.draw.connect(_draw_box.bind(c))
		c.queue_redraw()
		return
	var n: Control = c.get_node_or_null("News")
	if n == null and k != "":
		n = Control.new()
		n.name = "News"
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		n.set_anchors_preset(Control.PRESET_FULL_RECT)
		n.draw.connect(_draw_over.bind(n, c))
		c.add_child(n)
	if n != null:
		n.visible = k != ""
		n.queue_redraw()


## Lights button `b` and notes it seen when pressed (the light stays until painted again); `b` itself.
static func watch(b: BaseButton, id: String, style := "frame") -> BaseButton:
	paint(b, id, style)
	if not b.pressed.is_connected(see.bind(id)):
		b.pressed.connect(see.bind(id))
	return b


## Over a button: the frame inside its own (style "frame"), or the dot in its top right corner
## (style "dot"), left of Kit.dot's red one when that shows.
static func _draw_over(n: Control, c: Control) -> void:
	var m: Array = c.get_meta("news", ["", ""])
	if m[0] == "":
		return
	var col: Color = KINDS[m[0]]
	if m[1] == "frame":
		# A light or a dot, never both (the user's pick 2026-12-21).
		var r := Rect2(Vector2(2, 2), n.size - Vector2(4, 4)).abs()
		n.draw_rect(r, col, false, 1.0)
		return
	# In the very corner, off a tab's name, which reaches near its ends.
	var x := n.size.x - 2 - 8
	var red: Control = c.get_node_or_null("Dot")
	if red != null and red.visible:
		x -= 14
	dot(n, Vector2(x, 2), col)


## Behind a row: a shade of the kind's colour and a line along its bottom, ROW_OUT past its
## ends (off its name's first letter, past a switch's track); a box of style "dot" gets the dot at
## the end of its first child.
static func _draw_box(c: Control) -> void:
	var m: Array = c.get_meta("news", ["", ""])
	if m[0] == "":
		return
	var col: Color = KINDS[m[0]]
	if m[1] == "fill":
		var r := Rect2(-ROW_OUT, -1, c.size.x + 2 * ROW_OUT, c.size.y + 2)
		c.draw_rect(r, Color(col, 0.16))
		c.draw_rect(Rect2(r.position.x, r.end.y - 1, r.size.x, 1), col)
		return
	var x := c.size.x - 8
	if c.get_child_count() > 0 and c.get_child(0) is Control:
		var first: Control = c.get_child(0)
		x = first.position.x + first.size.x - 8 - 2
	dot(c, Vector2(x, floorf((c.size.y - 8) * 0.5)), col)


## A dot as Kit.dot's (8 pixels round, an EDGE rim) in colour `col`, its top left at `at`.
static func dot(ci: CanvasItem, at: Vector2, col: Color) -> void:
	for y in 8:
		var w: int = [4, 6, 8, 8, 8, 8, 6, 4][y]
		ci.draw_rect(Rect2(at.x + (8 - w) * 0.5, at.y + y, w, 1), UiStyle.EDGE)
		var f: int = [0, 4, 6, 6, 6, 6, 4, 0][y]
		if f > 0:
			ci.draw_rect(Rect2(at.x + (8 - f) * 0.5, at.y + y, f, 1), col)
