extends "res://tests/unit/test_case.gd"
## The windows of everything marked on the whole map (MapSpots) and the list of what lies under one finger (MapPick): what is
## told of a thing, a boat, a teammate, a call, and the bare ground; a thing's own name and pin, kept with the markers and
## forgotten with the thing.

const Minimap := preload("res://src/client/ui/map/minimap.gd")
const MapView := preload("res://src/client/ui/map/map_view.gd")
const MapSpots := preload("res://src/client/ui/map/map_spots.gd")
const Markers := preload("res://src/client/game/markers.gd")

const ME := 1
const CHEST := "tools:chest"
const FIRE := "core:campfire"


## What the map asks of the land (Land): the claim of the east half is Ann's.
class LandStub:
	extends RefCounted
	const ANNS := {"by": 7, "name": "Ann", "center": Vector3i(40, 0, 10)}

	func me() -> int:
		return ME

	func own(claim: Dictionary) -> bool:
		return claim.get("by", 0) == ME

	func name_of(by: int) -> String:
		return "Ann" if by == 7 else ""

	func may_open(e: Dictionary) -> bool:
		return e.get("by", ME) == ME

	func claim_of(sq: Vector2i) -> Dictionary:
		return ANNS if sq.x * 8 >= 32 else {}

	func claim_of_post(_e: Dictionary) -> Dictionary:
		return {}


class TeamStub:
	extends RefCounted
	var mates := []
	var calls := []
	var marks := []
	var sacks := []

	func members() -> Array:
		return [[2, "Bo"]]

	func has_team() -> bool:
		return true

	func stats_of(_id: int) -> Array:
		return []


class GameStub:
	extends RefCounted
	var world
	var placed
	var land = LandStub.new()
	var team = TeamStub.new()
	var gathering = self
	var others = null
	var boats = null
	var gen = null
	var hud = null
	var settings = null
	var place_names = null

	func act_of(_target: Dictionary) -> Array:
		return ["", "[open]", true]


func run() -> void:
	_test_things()
	_test_names()
	_test_people()
	_test_pick()


func _map() -> MapView:
	var screen := Control.new()
	screen.size = Vector2(400, 820)
	var map := MapView.new()
	map.minimap = Minimap.new()
	map.touch = true
	map.markers = Markers.new()
	screen.add_child(map)
	map._ready()
	map.visible = true
	map.fit()
	map.well.size = Vector2(320, 700)
	var game := GameStub.new()
	game.world = _flat()
	game.placed = _placed(game.world)
	map.game = game
	map.minimap.team = game.team
	map.zoom_index = MapView.ZOOMS.size() - 1
	map.centre = Vector2(20, 20)
	return map


func _free(map: MapView) -> void:
	map.minimap.free()
	map.get_parent().free()


## Sets `item` of player `by` down at (x, z) of the flat land and marks it on the map.
func _stand(map: MapView, item: String, x: int, z: int, by := ME) -> Dictionary:
	var e: Dictionary = map.game.placed.put(item, Vector3i(x, map.game.world.surface_y(x, z), z), {"by": by})
	map.minimap.set_marks(map.game.placed.things)
	return e


func _tap(map: MapView, cell: Vector2i) -> void:
	map._hide_popup()
	map.tap(map.point_of(Vector2(cell)))


func _test_things() -> void:
	var map := _map()
	var mine := _stand(map, CHEST, 10, 10)
	mine.items.add("resources:clay", 3)
	_tap(map, Vector2i(11, 11))
	_check(map.editing == -8 and map._name.text == Lang.t(MapView.Items.title(CHEST)) and map._facts.visible, "a chest's mark opens its window")
	_check(map._facts.text == "%s\n%s" % [Lang.t("[set_by_you]"), Lang.f("[taken_n_of_n]", [1, mine.items.slots.size()])],
		"which says whose it is and how full: " + map._facts.text)
	_check(map._act.visible and map._act.get_meta("does")[0] == "tap" and map._apply.disabled and map._mark_here.visible, "and what can be done")
	_stand(map, CHEST, 30, 30, 7)
	_tap(map, Vector2i(31, 31))
	_check(map._facts.text == Lang.f("[owner_s]", ["Ann"]) and not map._act.visible, "a stranger's says only whose it is: " + map._facts.text)
	var fire := _stand(map, FIRE, 10, 30, 2)
	fire.lit = true
	fire.fuel = 125.0
	_tap(map, Vector2i(11, 31))
	_check(map._facts.text == "%s\n%s" % [Lang.f("[owner_s]", ["Bo"]), Lang.f("[burns_on_for]", [2, 5])], "a teammate's fire, how long it burns: " + map._facts.text)
	map.minimap.hidden_kinds = {Minimap.kind_of_mark([Vector2i.ZERO, FIRE]): true}
	_tap(map, Vector2i(11, 31))
	_check(map.editing == -1, "what the map does not show is not tapped")
	map.minimap.hidden_kinds = {}
	map.minimap.marks = [[Vector2i(20, 20), CHEST]]
	_tap(map, Vector2i(20, 20))
	_check(map._facts.text == Lang.t("[seen_when_you_were_here]") and not map._act.visible, "one seen on an earlier visit says so")
	_tap(map, Vector2i(5, 40))
	_check(map.editing == -1 and map._facts.text == Lang.t("[not_explored_yet]"), "the ground not explored tells nothing: " + map._facts.text)
	_check(not map.spots.claim_at(Vector2i(40, 5)).is_empty() and not map.game.land.own(map.spots.claim_at(Vector2i(40, 5))), "a stranger's land")
	_free(map)


func _test_names() -> void:
	var map := _map()
	var e := _stand(map, CHEST, 10, 10)
	_tap(map, Vector2i(11, 11))
	map._on_name("Clay")
	_check(not map._apply.disabled and map.markers.place_edits.is_empty(), "a name given is a draft")
	map.apply()
	_tap(map, Vector2i(11, 11))
	_check(map._name.text == "Clay" and map._remove.visible and map._apply.disabled, "applied it is kept")
	map._toggle_pin()
	var p := MapSpots.pin_of(map._spot_open)
	_check(map.markers.is_pinned_place(p) and MapSpots.pin_at(Markers.place_key(p)) == p, "a thing is pinned on the screen")
	var again := Markers.new()
	again.from_dict(JSON.parse_string(JSON.stringify(map.markers.to_dict())))
	_check(again.is_pinned_place(p) and again.place_name(p) == "Clay", "both are saved with the markers")
	map._remove_marker()
	_check(map.markers.place_name(p) == "" and map._name.text == Lang.t(MapView.Items.title(CHEST)), "the bin gives it its own name back")
	map._on_name("Clay")
	map.apply()
	map.spots.forget_gone()
	_check(map.markers.place_name(p) == "Clay", "a thing that stands keeps them")
	map.game.placed._forget(e)
	map.spots.forget_gone()
	_check(map.markers.place_edits.is_empty() and map.markers.place_pins.is_empty(), "one taken away is forgotten")
	map.markers.rename_place([MapSpots.PIN + CHEST, 900, 900], "Far", "")
	map.spots.forget_gone()
	_check(map.markers.place_edits.size() == 1, "not where the land is not held")
	_free(map)


func _test_people() -> void:
	var map := _map()
	var team: TeamStub = map.game.team
	team.mates = [[2, "Bo", Vector2i(10, 10), 0, 0.0]]
	_tap(map, Vector2i(10, 10))
	_check(map.editing == -8 and map._sign_text.text == "Bo" and map._act.get_meta("does")[0] == "team" and not map._apply.visible and not map._pin.visible,
		"a teammate's window: " + map._sign_text.text)
	team.mates = []
	team.marks = [[2, "Bo", Vector2i(10, 10), 3, "cave", "Den"]]
	map._hide_popup()
	map.tap(map.point_of(Vector2(10, 10)) - Vector2(0, 8))
	_check(map._facts.text == Lang.f("[shown_by_s]", ["Bo"]), "a teammate's marker says whose it is")
	map._do_act()
	_check(map.markers.count() == 1 and map.markers.list[0].name == "Den" and map.markers.list[0].color == 3 and map.editing == 0, "and is kept as one's own")
	team.marks = []
	team.sacks = [[2, "Bo", Vector2i(30, 30), 0.0]]
	_tap(map, Vector2i(30, 30))
	_check(map._sign_text.text == Lang.f("[sack_of_s]", ["Bo"]), "a teammate's sack")
	team.sacks = []
	map.minimap.calls = [[Vector2i(30, 30), 0, Time.get_ticks_msec() / 1000.0]]
	_tap(map, Vector2i(30, 30))
	_check(map._sign_text.text == Lang.t("[bell_rang_here]") and map._facts.visible, "a bell heard")
	_free(map)


func _test_pick() -> void:
	var map := _map()
	_stand(map, CHEST, 10, 10)
	map.markers.add(Vector2i(11, 11), 0, "home", "Home")
	map._hide_popup()
	map.tap(map.point_of(Vector2(11, 11)) - Vector2(0, 2))
	_check(map.pick.visible and map.editing == -2 and map._pick_opens.size() == 2 and map.pick._list.get_child_count() == 3, "two marks under a finger are listed")
	map.pick.picked.emit(1)
	_check(not map.pick.visible and map.editing == -8 and map._spot_open.item == CHEST, "a row opens its window")
	map._hide_popup()
	map.tap(map.point_of(Vector2(11, 11)) - Vector2(0, 2))
	map.pick.picked.emit(-1)
	_check(map.editing == -1 and not map.pick.visible, "the last a new marker's")
	map._hide_popup()
	map.tap(map.point_of(Vector2(11, 11)) - Vector2(0, 2))
	map.tap(Vector2(5, 5))
	_check(not map.pick.visible and map.editing == -2, "a tap aside closes the list")
	_free(map)
