extends "res://tests/unit/test_case.gd"
## The names of mountains, lakes and islands: the forms the generator lays (Landforms: the same whichever point is asked), who
## may name them, mend a name and how often (PlaceNames), the save, and what the client says and lets be asked.

const Protocol := preload("res://src/shared/net/protocol.gd")
const Landforms := preload("res://src/shared/world/landforms.gd")
const Names := preload("res://src/shared/game/people/place_names.gd")
const ClientNames := preload("res://src/client/game/place_names.gd")
const Markers := preload("res://src/client/game/markers.gd")
const SEED := 20261018


class Who:
	extends RefCounted
	var id := 1
	var player_name := "Anya"
	var position := Vector3.ZERO
	var nags: Array = []

	func is_dead() -> bool:
		return false

	func nag(_kind: String, text: String) -> void:
		nags.append(text)


## What the client's module reads of Main.
class Game:
	extends RefCounted
	var bot = null
	var hud = self
	var net = self
	var link = self
	var clock = self
	var markers := Markers.new()
	var toasts: Array = []
	var asked: Array = []
	var day := 5.0

	func toast(text: String) -> void:
		toasts.append(text)

	func request(kind: String, args: Array) -> void:
		asked.append([kind, args])

	func my_id(_none: int) -> int:
		return 1

	func now() -> float:
		return day


func run() -> void:
	_test_forms()
	_test_named()
	_test_saved()
	_test_client()


func _form(kind := "mountain", cell := Vector2i(8, 8)) -> Landforms.Form:
	var f := Landforms.Form.new()
	f.kind = kind
	f.cell = cell
	f.from = (cell - Vector2i(8, 8)) / Landforms.STEP
	f.across = 4
	f.bits = PackedByteArray([255, 255])
	f.wide = 16
	return f


func _find(l: Landforms, kind: int, cell: Vector2i) -> Variant:
	for i in 4000:
		var f: Variant = l.find(kind, cell)
		if f == null or f is Landforms.Form:
			return f
		l.step(2000)
	return false


func _test_forms() -> void:
	var l := Landforms.new(WorldGen.new(SEED, 48, {}))
	var one: Variant = _find(l, 0, Vector2i(66, -30))
	var other: Variant = _find(Landforms.new(WorldGen.new(SEED, 48, {})), 0, Vector2i(40, 0))
	_check(one is Landforms.Form and other is Landforms.Form and one.cell == other.cell and one.bits == other.bits and one.top == other.top,
		"a mountain is the same from whichever point it is found")
	_check(one.has(one.cell) and one.has(Vector2i(40, 0)) and not one.has(one.cell + Vector2i(400, 0)), "its middle lies in it")
	_check(_find(l, 1, Vector2i(-194, -78)) is Landforms.Form and _find(l, 1, Vector2i(-180, -60)) == null, "a lake is found, dry land is none")
	_check(_find(l, 2, Vector2i(-116, 104)) is Landforms.Form and _find(l, 2, Vector2i(80, -80)) == null, "an island is found, the mainland is none")


func _test_named() -> void:
	var names := Names.new()
	var a := Who.new()
	var b := Who.new()
	b.id = 2
	var f := _form()
	_check(not names.name_it(a, "mountain", f.cell, "High", 5.0), "a place one is not at is not named")
	names.here[a] = [[f, false]]
	_check(not names.name_it(a, "mountain", f.cell, "High", 5.0) and a.nags == ["[climb_to_the_top_first]"], "a mountain is named from its top")
	names.here[a] = [[f, true]]
	names.here[b] = [[f, true]]
	_check(names.name_it(a, "mountain", f.cell, "  High ", 5.0) and names.of_form(f).name == "High" and names.of_form(f).author == "Anya", "and gets the name")
	_check(not names.name_it(b, "mountain", f.cell, "Mine", 5.1) and names.of_form(f).name == "High" and b.nags == ["[place_has_a_name]"],
		"the first one keeps it")
	names.here.erase(a)
	_check(names.name_it(a, "mountain", f.cell, "Higher", 5.9) and names.of_form(f).name == "Higher" and names.of_form(f).at == 5.0,
		"who gave it mends it for a game day, from anywhere")
	_check(not names.name_it(a, "mountain", f.cell, "Late", 6.0), "and no longer")
	# The middle moved by a mended generator: the same form still.
	var moved := _form()
	moved.cell = Vector2i(4, 4)
	names.here[b] = [[moved, true]]
	_check(names.of_form(moved).name == "Higher" and not names.name_it(b, "mountain", moved.cell, "Mine", 7.0), "a form whose middle moved keeps its name")
	for i in 4:
		var next := _form("lake", Vector2i(100 + 40 * i, 8))
		names.here[a] = [[next, true]]
		_check(names.name_it(a, "lake", next.cell, "Lake %d" % i, 7.0 + i * 0.1) == (i < Names.A_DAY), "name %d of the day" % (i + 1))
	_check(a.nags[-1] == "[named_enough_today]" and names.name_it(a, "lake", Vector2i(220, 8), "Next", 8.0), "the next ones wait for the next day")
	_check(names.take_off("mountain", f.cell) and names.of_form(f).is_empty() and names.told("mountain", f.cell)[3] == "", "a name taken off is told so")


func _test_saved() -> void:
	var names := Names.new()
	var a := Who.new()
	names.here[a] = [[_form(), true]]
	names.name_it(a, "mountain", Vector2i(8, 8), "High", 5.25)
	var kept: Variant = JSON.parse_string(JSON.stringify(names.to_saved()))
	var again := Names.new()
	again.from_saved(kept)
	_check(again.given == names.given, "the names come back with the world: %s" % again.given)
	again.from_saved([["sea", 1, 1, 1, "x", 1, "y", 1.0], ["lake", "1", 1, 1, "x", 1, "y", 1.0], ["lake", 1, 1, 1, "", 1, "y", 1.0], 7, ["lake"]])
	_check(again.given.is_empty(), "what is none of them is left out")
	again.from_saved(null)
	_check(again.given.is_empty(), "a save from before has none")


func _test_client() -> void:
	var g := Game.new()
	var c := ClientNames.new(g)
	var f := _form()
	var told := ["mountain", f.cell, 16, "High", 1, "Anya", 5.0]
	_check(c.why_not(f.cell, "High") == "[name_only_where_you_are]", "nothing is named from afar")
	c.take_here([["mountain", f.cell, false, f.from, f.across, f.bits], ["mountain", 7]], false)
	_check(c.here.size() == 1 and c.why_not(f.cell, "High") == "[climb_to_the_top_first]" and g.toasts.is_empty(), "from the foot neither")
	c.take_here([["mountain", f.cell, true, f.from, f.across, f.bits]], true)
	_check(g.toasts == ["[mountain_unnamed]"] and c.hosts, "on the top it says there is no name")
	_check(c.why_not(f.cell, " ") == "[write_a_name]" and c.why_not(f.cell, "High") == "" and c.why_not(Vector2i(90, 90), "High") != "", "it may be named")
	g.markers.add(Vector2i(6, 6), 0, "", "High")
	c.ask(Vector2i(6, 6), "High", true)
	_check(g.asked == [[Protocol.NAME_PLACE, ["mountain", f.cell, "High"]]] and g.markers.count() == 1, "the marker stays till the server has named it")
	c.take([told], false)
	_check(g.markers.count() == 0 and g.markers.pinned().size() == 1 and c.why_not(f.cell, "Other") == "[place_has_a_name]", "then it is the name, pinned as it was")
	_check(ClientNames.title(c.of_pin(g.markers.pinned()[0][1])) == "Mount High", "its mark has its name")
	_check(c.may_mend(c.of_form(f)), "it may be mended")
	g.day = 6.5
	_check(not c.may_mend(c.of_form(f)), "but not the next day")
	c.take([["mountain", f.cell, 0, "", 0, "", 0.0]], false)
	_check(c.given.is_empty() and g.markers.pinned().is_empty(), "a name taken off takes its mark")
	c.take([told, 5, ["sea"], ["lake", Vector2i.ZERO, 1, "x", 1, "y", "z"]], true)
	_check(c.given.size() == 1, "what is no name is left out")
	var n := g.toasts.size()
	c.take_here([], false)
	c.take_here([["mountain", f.cell, false, f.from, f.across, f.bits]], false)
	_check(g.toasts.size() == n, "a name is said once")
