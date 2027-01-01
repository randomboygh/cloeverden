extends "res://src/client/ui/map/way_to.gd"
## The points of the map the player keeps on the screen (the pin in the window of a marker or of a
## place discovered, MapView): their own markers and the places, Markers.PINNED_MOST of them at the most, kept with the
## markers in the save. Their marks (WayMarks) are a plate of the point's own colour with its picture.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Markers := preload("res://src/client/game/markers.gd")
const PlaceMarks := preload("res://src/client/game/place_marks.gd")
const PlaceNames := preload("res://src/client/game/place_names.gd")
const Deposits := preload("res://src/client/game/deposits.gd")
const MapSpots := preload("res://src/client/ui/map/map_spots.gd")
const Items := preload("res://src/shared/content/items.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const Places := preload("res://src/shared/game/player/places.gd")

## Nearer than this across the ground (world units) the player is at the point: its mark is gone. How high the ground
## there is does not count: a marker set in a cave stands on the land over it.
const FOUND := 2.0
## The plate, light, drawn in the point's colour (tools/art/things/sack_mark.py).
const PLATE := preload("res://assets/ui/point_mark.png")
## What stands on the plate of a marker without a picture: the flag it is on the map.
const FLAG := ["##.....", "####...", "######.", "####...", "##.....", "#......", "#......"]
## How often the ground under a point is looked at, ms: it is known only once the land there is built.
const LOOK_EVERY := 500

## The points kept: [key, marker (its Dictionary in Markers.list) or place ([kind, x, z])] each, made anew as the markers change.
var _points: Array = []
var _of: Markers = null
## The ground under each point, by its key: [Vector3, when it was looked at].
var _ground := {}


func _init(g) -> void:
	super(g)
	sheet = PLATE
	side = 37
	rim = 9.0
	tip = 15.0
	names_new = true
	hide_word = "[unpin]"
	walk_word = "[walk_here]"
	hidden_word = "[point_mark_back_on_the_map]"


func marked() -> Array[int]:
	if _of != game.markers:
		_of = game.markers
		_of.changed.connect(_read)
		_read()
	var out: Array[int] = []
	out.assign(range(_points.size()))
	return out


func _read() -> void:
	_points = _of.pinned()
	_ground.clear()


func key(i: int) -> Variant:
	return _points[i][0]


func of_key(id: Variant) -> int:
	for i in marked():
		if _points[i][0] == id:
			return i
	return -1


func cell(i: int) -> Vector2i:
	var p: Variant = _points[i][1]
	return p.cell if p is Dictionary else Vector2i(p[1], p[2])


func at(i: int) -> Vector3:
	var id: String = key(i)
	var now := Time.get_ticks_msec()
	if not _ground.has(id) or now - int(_ground[id][1]) >= LOOK_EVERY:
		_ground[id] = [game.call_point(cell(i)), now]
	return _ground[id][0]


func found(i: int) -> bool:
	var p: Variant = _points[i][1]
	# A name of the land taken off while the game was away.
	if p is Array and PlaceNames.is_pin(p) and game.place_names.of_pin(p).is_empty():
		return true
	return across(i) < FOUND


## The name the player gave it, else what its picture means, else «Метка».
func title(i: int) -> String:
	var p: Variant = _points[i][1]
	if p is Dictionary:
		if p.name != "":
			return p.name
		for e: Array in Markers.ICONS:
			if e[0] == p.icon:
				return Lang.t(e[1])
		return Lang.t("[marker]")
	if PlaceNames.is_pin(p):
		var e: Dictionary = game.place_names.of_pin(p)
		return "" if e.is_empty() else PlaceNames.title(e)
	if Deposits.is_pin(p):
		return Lang.t(Items.title(Deposits.item_of(p)))
	var given: String = _of.place_name(p)
	if MapSpots.is_pin(p) and given == "":
		return Lang.t(Items.title(MapSpots.item_of(p)))
	return given if given != "" else Lang.t(Places.title(p[0]))


func picture(i: int) -> Texture2D:
	var p: Variant = _points[i][1]
	if p is Dictionary:
		return Markers.pin_image(p.icon, tint(i))
	if PlaceNames.is_pin(p):
		return PlaceNames.picture(_land(p))
	if Deposits.is_pin(p):
		return ItemIcons.of_item(Deposits.item_of(p))
	if MapSpots.is_pin(p):
		return ItemIcons.of_item(MapSpots.item_of(p))
	return PlaceMarks.pin_image(Places.landmark(p[0]), _of.place_color(p))


func tint(i: int) -> Color:
	var p: Variant = _points[i][1]
	if p is Dictionary:
		return Markers.color_of(p)
	if PlaceNames.is_pin(p):
		return PlaceNames.COLORS[_land(p)]
	var given := _of.place_color(p)
	return PlaceMarks.PLATE if given < 0 else Markers.COLORS[given][1]


## White on a dark colour, dark on a light one, as on the map's pins.
func face(i: int) -> Texture2D:
	var p: Variant = _points[i][1]
	var ink := Color.WHITE if tint(i).get_luminance() < 0.55 else UiStyle.DARK_INK
	if p is Dictionary:
		return Markers.face_image(Markers.drawing(p.icon) if p.icon != "" else FLAG, ink)
	if PlaceNames.is_pin(p):
		return Markers.face_image(PlaceNames.drawing(_land(p)), ink)
	if Deposits.is_pin(p):
		return ItemIcons.of_item(Deposits.item_of(p))
	if MapSpots.is_pin(p):
		return ItemIcons.of_item(MapSpots.item_of(p))
	return Markers.face_image(PlaceMarks.PICTURES.get(Places.landmark(p[0]), FLAG), PlaceMarks.FACE if _of.place_color(p) < 0 else ink)


## The kind of form a name kept on the screen is of.
static func _land(p: Array) -> String:
	return str(p[0]).trim_prefix(PlaceNames.PIN)


func put_off(i: int, off := true) -> void:
	var p: Variant = _points[i][1]
	if p is Dictionary:
		_of.pin(_of.list.find(p), not off)
	else:
		_of.pin_place(p, not off)


func walk(i: int) -> bool:
	var there = game.controls.tap_walk
	return there.go_to(cell(i), title(i), picture(i))
