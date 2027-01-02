extends RefCounted
## The interface's novelty marks: a part of the interface new, improved, changed, fixed or made
## faster in a recent build is lit in its kind's colour (a frame round a button, a tab or a
## cell; a shade and a line under a row of a list), until the player has seen it. The way to a
## hidden one (the menu button, «Настройки», the tab) carries a dot in the same colour, one for
## each kind behind it. The rules all dots follow, the red ones too: dot.gd.
##
## MARKS is the one table: a change of the interface adds a line `id: [kind, date]`, the date
## the PR was made (UTC, "2026-12-21"). An id is a path, its parts the ways to it:
## "settings/interface/fade_when_idle" is the row «[fade_when_idle]» on the tab «Интерфейс»
## of «Настройки»; `under("settings")` is what the way's dot asks.
##
## A mark shows while it is not seen, at most AGE_DAYS after its date, and only to a device
## that ran a build older than it (Updates.before): a fresh install starts with nothing marked.
## Seen: a button when pressed, a row once it was on the screen (its light stays until its tab is
## left: `paint_page`, `saw`). Kept on this device in user://news.cfg. The setting «Новинки»
## (`news_marks`): «все» (by default), «непрочитанное» (the red dots alone), «выкл» (no dots at all).

const Updates := preload("res://src/client/net/updates.gd")
const Dot := preload("res://src/client/ui/kit/dot.gd")
const Switch := preload("res://src/client/ui/kit/switch.gd")

const PATH := "user://news.cfg"
## How long a mark shows after its date, seen or not.
const AGE_DAYS := 14
## How far a row's light reaches past its ends, UI pixels (within the list's inset, UiStyle.BAR_GAP).
const ROW_OUT := 4
## The kinds of a mark and their colours, the more important first.
const KINDS := Dot.KINDS
## The third word of a mark whose part shows only in a world: no dot leads to it from the main menu.
const WORLD := "world"
## The third word of a mark whose part shows on a computer alone: elsewhere no dot leads to it.
const PC := "pc"
## The marked parts: id → [kind, date], and WORLD or PC.
const MARKS := {
	"settings/interface/news_marks": ["new", "2026-12-21"],
	"settings/interface/fade_when_idle": ["new", "2026-12-21"],
	"settings/game/walk_to_a_tap": ["new", "2026-12-21"],
	"settings/interface/windows": ["new", "2026-12-20"],
	"settings/interface/stats_button": ["better", "2026-12-26"],
	"changes/week": ["new", "2026-12-21"],
	"settings/game/asks_place": ["new", "2026-12-22"],
	"settings/game/card_look": ["new", "2026-12-30"],
	"settings/controls/controls_card": ["new", "2026-12-22", WORLD],
	"person/duel": ["new", "2026-12-22"],
	"person/carry": ["new", "2026-12-27"],
	"person/hide": ["new", "2026-12-23"],
	"running/fights": ["new", "2026-12-23"],
	"running/load": ["new", "2026-12-26"],
	"running/backups": ["new", "2026-12-26"],
	"host/settings/backup_every": ["new", "2026-12-26"],
	"settings/interface/interface_size": ["fix", "2026-12-22"],
	"new/start": ["new", "2026-12-22"],
	"host/settings/cheats_allow": ["new", "2026-12-22"],
	"book/tips": ["new", "2026-12-22"],
	"book/items/where_from": ["better", "2026-12-23"],
	"craft/closed": ["new", "2026-12-22"],
	"craft/batch": ["new", "2026-12-22"],
	"team/server_rules": ["new", "2026-12-22"],
	"hud/book": ["new", "2026-12-22"],
	"book/album": ["new", "2026-12-22"],
	"book/album/trophy": ["new", "2026-12-29"],
	"book/album/insect": ["new", "2026-12-26"],
	"book/album/curio": ["new", "2026-12-26"],
	"book/messages": ["new", "2026-12-26"],
	"editors": ["new", "2026-12-22"],
	"works": ["new", "2026-12-22"],
	"paint/room": ["new", "2027-01-01"],
	"bag/lock": ["changed", "2026-12-22"],
	"bag/manual": ["changed", "2026-12-22"],
	"bag/order": ["changed", "2026-12-25"],
	"bag/put": ["new", "2026-12-22"],
	"bag/mark": ["changed", "2026-12-22"],
	"mend/whetstone": ["new", "2026-12-22"],
	"settings/game/ground_under_a_figure": ["changed", "2026-12-22"],
	"settings/interface/newcomer_hints": ["new", "2026-12-22"],
	"host/settings/what_is_lost": ["new", "2026-12-22"],
	"settings/game/what_is_lost": ["new", "2026-12-22"],
	"station/lay": ["changed", "2026-12-23"],
	"land/state": ["new", "2026-12-23"],
	"stores/types": ["new", "2026-12-25"],
	"stores/fold": ["better", "2026-12-26"],
	"named/book": ["new", "2026-12-25"],
	"host/settings/home_lasts": ["new", "2026-12-23"],
	"host/settings/posts_at_first": ["new", "2026-12-23"],
	"host/settings/post_per_levels": ["new", "2026-12-23"],
	"host/settings/world_waits": ["new", "2026-12-25", PC],
	"host/server/apart_from_the_game": ["new", "2026-12-25", PC],
	"settings/game/work_lock": ["new", "2026-12-25"],
	"settings/game/all_of_these": ["new", "2026-12-25"],
	"settings/game/quarry_by_levels": ["new", "2026-12-25"],
	"settings/game/plants_and_mowing": ["new", "2026-12-25"],
	"settings/game/seed_by_the_stump": ["new", "2026-12-25"],
	"settings/game/fishing_and_panning": ["new", "2026-12-25"],
	"settings/game/sharpen_by_itself": ["new", "2026-12-25"],
	"settings/game/torch_in_the_dark": ["new", "2026-12-25"],
	"settings/game/bandage_by_itself": ["new", "2026-12-25"],
	"settings/game/follow_a_player": ["new", "2026-12-25"],
	"figure/hints": ["new", "2026-12-26"],
	"person/follow": ["new", "2026-12-25"],
	"figure/slots": ["new", "2026-12-25"],
	"figure/outfits": ["new", "2026-12-30"],
	"home/page": ["new", "2026-12-30"],
	"home/errands": ["new", "2026-12-30"],
	"worlds/hand": ["new", "2026-12-25"],
	"worlds/from_file": ["better", "2027-01-02"],
	"worlds/copies": ["new", "2027-01-02"],
	"worlds/characters": ["new", "2027-01-02"],
	"running/access/owner": ["new", "2026-12-25"],
	# What an option does said under its name, on every tab: the first of them stands for all.
	"settings/game/simple_mode": ["better", "2026-12-26"],
	"settings/other/show_all_settings": ["new", "2026-12-26"],
	"settings/game/measures": ["new", "2026-12-26"],
	"settings/game/clock_format": ["new", "2026-12-26"],
	"settings/game/date_format": ["new", "2026-12-26"],
}

## The setting «Новинки» is «все» (SettingsApply).
static var enabled := true
## Every mark shown whatever its date or being seen (the screenshot tool, tests).
static var all_shown := false
## The player is in a world, not in the main menu (MenuPages).
static var in_world := true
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
	if not in_world and m.has(WORLD) or m.has(PC) and not OS.has_feature("pc"):
		return ""
	if all_shown:
		return m[0]
	_load()
	if _seen.has(id) or str(m[1]) < _start:
		return ""
	var at := Time.get_unix_time_from_datetime_string(str(m[1]))
	if Time.get_unix_time_from_system() > at + AGE_DAYS * 86400:
		return ""
	return m[0]


## The kinds of the marks that show under path `prefix`, itself and the parts below (a way to several parts names their
## paths with "|" between), or only below it, in the order of KINDS: the dots on the way to them.
static func under(prefix: String, itself := true) -> Array:
	var ways := Array(prefix.split("|"))
	return kinds(marks.keys().filter(func(id: String) -> bool:
		return ways.any(func(w: String) -> bool: return w == "" or itself and id == w or id.begins_with(w + "/"))))


## The kinds of the marks `ids` that show now, in the order of KINDS.
static func kinds(ids: Array) -> Array:
	var found := {}
	for id: String in ids:
		found[kind(id)] = true
	return KINDS.keys().filter(func(k: String) -> bool: return found.has(k))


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


## Lights the marked ones among `parts` (rows and buttons, the meta `news_id` of each its mark's id) of the page whose
## marks stand under the path `page`; `sight` (ListSight, of the page's list) then tells which of those lit the player saw.
## A mark of the page with no part here (a setting this device does not show) is seen at once: nothing would show it; but
## not those of `folded` (ids), which wait under a strip of the page.
static func paint_page(parts: Array, page: String, sight: Node, folded := []) -> void:
	var lit := {}
	for c: Control in parts:
		if c != null and c.has_meta("news_id"):
			var id: String = c.get_meta("news_id")
			paint(c, id, "frame" if c is BaseButton and not c is Switch else "fill")
			if kind(id) != "":
				lit[id] = c
	see_all(marks.keys().filter(func(m: String) -> bool: return m.begins_with(page + "/") and not lit.has(m) and not m in folded))
	sight.watch(lit)


## Gives the strip `c` the dots of the marks `ids`, whose parts lie folded under it.
static func lead(c: Control, ids: Array) -> void:
	Dot.lead(c, kinds(ids))


## The page `sight` watches is left (another tab picked, the window closed): its marked parts that were on the screen
## are seen; of `ids` alone where only their parts go (folded).
static func saw(sight: Node, ids := []) -> void:
	see_all(sight.take(ids))
	if ids.is_empty():
		sight.watch({})


## Marks `c` as mark `id` asks: `style` "frame" lights the part itself (a button, a tab, a cell: a frame in its kind's
## colour) and gives it the dots of the marks below it, "fill" lights a row (its box, a container: a shade and a line
## drawn behind its parts), "dot" gives the way to the marks under it (`id` taken as a path) their dots, one a kind
## (Dot). Call again to renew (after `see`, or the setting changed).
static func paint(c: Control, id: String, style := "frame") -> void:
	match style:
		"dot":
			Dot.lead(c, under(id))
		"frame":
			Dot.light(c, kind(id))
			Dot.lead(c, under(id, false))
		"fill":
			light_row(c, kind(id))


## Lights row `c` (its box) in the colour of kind `k` (of KINDS, "" for none), drawn behind its parts.
static func light_row(c: Control, k: String) -> void:
	c.set_meta("news", k)
	if not c.draw.is_connected(_draw_fill.bind(c)):
		c.draw.connect(_draw_fill.bind(c))
	c.queue_redraw()


## Lights button `b` and notes it seen when pressed (the light stays until painted again); `b` itself.
static func watch(b: BaseButton, id: String, style := "frame") -> BaseButton:
	paint(b, id, style)
	if not b.pressed.is_connected(see.bind(id)):
		b.pressed.connect(see.bind(id))
	return b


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
