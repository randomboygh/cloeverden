extends RefCounted
## The names of mountains, lakes and islands as the server tells them (Protocol.PLACE_NAMES, PLACE_HERE; the rules are
## src/shared/game/people/place_names.gd): what the map writes (LandNames), what a marker shown to «Всем» may name (`form_at`,
## `why_not`), and the two things said while one walks: the name of the place come to, or that it has none yet, each once
## until the game is left. `game` is the Main node.

const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Rules := preload("res://src/shared/game/people/place_names.gd")
const Landforms := preload("res://src/shared/world/landforms.gd")
const Markers := preload("res://src/client/game/markers.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")

## How each kind is written: its colour on the map and its picture (Markers.drawing, or drawn here).
const COLORS := {"mountain": Color("#f3e7cc"), "lake": Color("#a6dcf5"), "island": Color("#d6e79a")}
const ISLAND := ["..##.#.", ".##.##.", "...#...", "...#...", "..###..", "#######", ".#####."]
const PICTURES := {"mountain": "mountain", "lake": "water"}
## What is said of each: its name in full, that it has none, and what a marker shown to «Всем» becomes.
const TITLES := {"mountain": "[mountain_named]", "lake": "[lake_named]", "island": "[island_named]"}
const UNNAMED := {"mountain": "[mountain_unnamed]", "lake": "[lake_unnamed]", "island": "[island_unnamed]"}
const BECOMES := {"mountain": "[becomes_the_mountains_name]", "lake": "[becomes_the_lakes_name]", "island": "[becomes_the_islands_name]"}
## A name kept on the screen is a place of this kind and the form's to the markers (Markers.pin_place).
const PIN := "land:"
## Seconds between two hints that a place has no name.
const HINT_EVERY := 120.0

## A name was given, mended or taken off, or what the player is at changed.
signal changed

static var _images := {}

var game
## Rules.key -> {"kind", "cell", "wide", "name", "by", "author", "at"}.
var given := {}
## What the player is at: {"form": Landforms.Form, "reached"} each.
var here: Array = []
## The player may take names off (the server's host).
var hosts := false
var _said := {}
var _hinted := -INF
## The marker that becomes a name once the server has given it: [Rules.key, its column, pinned].
var _asked: Array = []


func _init(g) -> void:
	game = g


## The PLACE_NAMES event's args (Rules.told).
func take(list: Array, all: bool) -> void:
	if all:
		given.clear()
	for e: Variant in list:
		if not e is Array or e.size() != 7 or not e[0] in Landforms.KINDS or not e[1] is Vector2i or not e[2] is int \
				or not e[3] is String or not e[4] is int or not e[5] is String or not e[6] is float:
			continue
		var k := Rules.key(e[0], e[1])
		if e[3] == "":
			given.erase(k)
			continue
		given[k] = {"kind": e[0], "cell": e[1], "wide": e[2], "name": Protocol.clean_text(e[3], Rules.NAME_MOST), "by": e[4],
			"author": Protocol.clean_text(e[5], Rules.AUTHOR_MOST), "at": e[6]}
		if not _asked.is_empty() and _asked[0] == k and e[4] == game.link.my_id(0):
			_named(given[k])
	_drop_pins()
	changed.emit()


## The PLACE_HERE event's args (Rules.here_of).
func take_here(list: Array, may: bool) -> void:
	hosts = may
	here.clear()
	for e: Variant in list:
		if e is Array and e.size() == 6 and e[0] in Landforms.KINDS and e[1] is Vector2i and e[2] is bool and e[3] is Vector2i \
				and e[4] is int and e[4] > 0 and e[5] is PackedByteArray:
			var f := Landforms.Form.new()
			f.kind = e[0]
			f.cell = e[1]
			f.from = e[3]
			f.across = e[4]
			f.bits = e[5]
			here.append({"form": f, "reached": e[2]})
	_say()
	changed.emit()


## The name of the form `f`, {} for none.
func of_form(f: Landforms.Form) -> Dictionary:
	return Rules.find(given, f)


## What the player is at that holds column `cell`, one without a name first; {} for none.
func form_at(cell: Vector2i) -> Dictionary:
	var out := {}
	for h: Dictionary in here:
		if h.form.has(cell):
			if of_form(h.form).is_empty():
				return h
			if out.is_empty():
				out = h
	return out


## Why column `cell` cannot be given the name `name` now, "" when it can.
func why_not(cell: Vector2i, name: String) -> String:
	var h := form_at(cell)
	if h.is_empty():
		return "[name_only_where_you_are]"
	if not of_form(h.form).is_empty():
		return "[place_has_a_name]"
	if not h.reached:
		return "[climb_to_the_top_first]"
	if named_lately() >= Rules.A_DAY:
		return "[named_enough_today]"
	return "[write_a_name]" if Protocol.clean_text(name, Rules.NAME_MOST) == "" else ""


func named_lately() -> int:
	return Rules.lately(given, game.link.my_id(0), game.clock.now())


func may_mend(e: Dictionary) -> bool:
	return Rules.may_mend(e, game.link.my_id(0), game.clock.now())


## Asks for the name `name` for the form that holds column `cell`; the marker there, if any, is taken off once it is given.
func ask(cell: Vector2i, name: String, pinned: bool) -> void:
	var f: Landforms.Form = form_at(cell).form
	_asked = [Rules.key(f.kind, f.cell), cell, pinned]
	game.net.request(Protocol.NAME_PLACE, [f.kind, f.cell, name])


func mend(e: Dictionary, name: String) -> void:
	game.net.request(Protocol.NAME_PLACE, [e.kind, e.cell, name])


func take_off(e: Dictionary) -> void:
	game.net.request(Protocol.UNNAME_PLACE, [e.kind, e.cell])


func _named(e: Dictionary) -> void:
	var markers: Markers = game.markers
	if markers != null:
		markers.remove(markers.list.find_custom(func(m: Dictionary) -> bool: return m.cell == _asked[1]))
		if _asked[2]:
			markers.pin_place(pin_of(e), true)
	_said[Rules.key(e.kind, e.cell)] = true
	game.hud.toast(Lang.line("[place_named]", [title(e)]))
	_asked = []


## A name kept on the screen as the markers keep it ([kind, x, z]).
static func pin_of(e: Dictionary) -> Array:
	return [PIN + e.kind, e.cell.x, e.cell.y]


## The name that what is kept, `p`, stands for: {} when it is none, or is gone.
func of_pin(p: Array) -> Dictionary:
	return given.get(Rules.key(str(p[0]).trim_prefix(PIN), Vector2i(p[1], p[2])), {}) if is_pin(p) else {}


static func is_pin(p: Array) -> bool:
	return str(p[0]).begins_with(PIN)


## The marks on the screen of the names taken off go with them.
func _drop_pins() -> void:
	var markers: Markers = game.markers
	if markers == null:
		return
	for p: Array in markers.place_pins.values():
		if is_pin(p) and of_pin(p).is_empty():
			markers.pin_place(p, false)


## «Гора Дозорная».
static func title(e: Dictionary) -> String:
	return Lang.f(TITLES[e.kind], [e.name])


## The picture of `kind` in its colour, outlined dark.
static func picture(kind: String) -> Texture2D:
	if not _images.has(kind):
		_images[kind] = Markers.outlined_image(drawing(kind), COLORS[kind])
	return _images[kind]


static func drawing(kind: String) -> Array:
	return ISLAND if kind == "island" else Markers.drawing(PICTURES[kind])


## Says the name of a place come to, or that one reached has none and may be given it.
func _say() -> void:
	if game.bot != null or game.hud == null:
		return
	for h: Dictionary in here:
		var f: Landforms.Form = h.form
		var e := of_form(f)
		var k := Rules.key(f.kind, f.cell)
		if not e.is_empty():
			if not _said.has(k):
				_said[k] = true
				game.hud.toast(title(e))
		elif h.reached and not _said.has(k) and Time.get_ticks_msec() / 1000.0 - _hinted > HINT_EVERY \
				and named_lately() < Rules.A_DAY:
			_said[k] = true
			_hinted = Time.get_ticks_msec() / 1000.0
			game.hud.toast(UNNAMED[f.kind])
