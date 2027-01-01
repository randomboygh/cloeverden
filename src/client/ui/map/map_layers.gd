extends PanelContainer
## What the maps show, kind by kind (backlog 2к item 6): a small window of the whole map, opened by its button
## «Показывать на карте» down the right, with a switch for each kind of KINDS, its picture left of it. A kind
## switched off is drawn on neither the minimap nor the whole map, and its pins are not tapped there
## (Minimap.shows); the player's own spot and the north always are. The kinds switched off are kept in the
## setting `map_hidden` (comma-separated), the same in every world.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")

## The kinds, in the window's order: [id, icon of UiStyle.ICONS, the switch's text].
## things: the marks of what a home is found by (beds, fires, chests, stations) and, with a compass, the home's at the
## edge; parts: doors, windows, fences, stairs; decor: furniture and the small things; lairs: beasts' dens and nests
## (Minimap.kind_of_thing); signs: the signs and their lines;
## sacks: the player's and the teammates' sacks; boats: rafts and boats left on the water; markers: the
## player's markers and those the team shows; places: the places discovered; names: the names given to mountains, lakes and islands; deposits: the ore, clay and salt seen (Deposits);
## trail: the way walked;
## treasure: the crosses of the pieces of a map; graves: the crosses where players died (Placed.is_grave); mates: the teammates and their calls «Сюда»; bells: the bells
## rung; land: the land claimed and its banners.
const KINDS := [
	["mates", "person", "[map_shows_mates]"],
	["sacks", "sack", "[map_shows_sacks]"],
	["markers", "flag", "[map_shows_markers]"],
	["things", "chest", "[map_shows_things]"],
	["places", "map_place", "[map_shows_places]"],
	["names", "map_name", "[map_shows_names]"],
	["deposits", "map_ore", "[map_shows_deposits]"],
	["treasure", "map_cross", "[map_shows_treasure]"],
	["land", "land", "[map_shows_land]"],
	["boats", "boat", "[map_shows_boats]"],
	["signs", "map_sign", "[map_shows_signs]"],
	["trail", "map_trail", "[map_shows_trail]"],
	["bells", "map_bell", "[map_shows_bells]"],
	["graves", "map_grave", "[map_shows_graves]"],
	["lairs", "nest", "[map_shows_lairs]"],
	["parts", "fence", "[map_shows_parts]"],
	["decor", "map_chair", "[map_shows_decor]"],
]
## The width of a switch's row.
const ROW_W := 200

## Tells the kinds now switched off, as `set_shown` was asked.
signal changed(hidden: Array)

var _switches := {}
var _rows: GridContainer


func _init() -> void:
	add_theme_stylebox_override("panel", UiStyle.panel(UiStyle.TIGHT))
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	var box := Kit.column(2)
	add_child(box)
	box.add_child(Kit.section("map_layers", "", "[show_on_the_map]"))
	_rows = GridContainer.new()
	_rows.add_theme_constant_override("h_separation", 12)
	_rows.add_theme_constant_override("v_separation", 2)
	box.add_child(_rows)
	for k: Array in KINDS:
		var row := Kit.row(6)
		var pic := TextureRect.new()
		pic.texture = UiStyle.icon(k[1])
		pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.custom_minimum_size = Vector2(16, 0)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(pic)
		var s := Kit.check(k[2], true, ROW_W)
		s.toggled.connect(_on_toggled.bind(k[0]))
		row.add_child(s)
		_rows.add_child(row)
		_switches[k[0]] = s


## The switches in one column, or in two where the screen has fewer than its height (`tall`) for it: a phone on its
## side, a computer's window.
func fit_in(tall: float) -> void:
	_rows.columns = 1
	if get_combined_minimum_size().y > tall:
		_rows.columns = 2


## Shows the switches as kinds `hidden` (ids of KINDS) being off, telling no one.
func show_hidden(hidden: Array) -> void:
	for id: String in _switches:
		_switches[id].show_value(not hidden.has(id))


## The kinds now switched off, in KINDS' order.
func off_kinds() -> Array:
	var off := []
	for k: Array in KINDS:
		if not _switches[k[0]].button_pressed:
			off.append(k[0])
	return off


## Switches kind `id` on or off as a player would, telling `changed`.
func set_shown(id: String, on: bool) -> void:
	_switches[id].button_pressed = on


func _on_toggled(_on: bool, _id: String) -> void:
	changed.emit(off_kinds())


## The kinds of setting value `text` (comma-separated ids), only those of KINDS.
static func parse(text: String) -> Array:
	var ids := []
	for k: Array in KINDS:
		ids.append(k[0])
	return Array(text.split(",", false)).filter(func(id: String) -> bool: return ids.has(id))
