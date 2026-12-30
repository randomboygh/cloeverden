extends "res://tests/unit/test_case.gd"
## Grape vines on trellises (backlog 2ад item 12, Vines, VinesView): a cutting planted at a trellis on soil, grown and ripe by the
## clock alone, picked and ripe again, bare in winter; a cutting of one's own; taken down, saved and read back; the models drawn.

const Vines := preload("res://src/shared/game/placed/vines.gd")
const VinesView := preload("res://src/client/game/vines_view.gd")
const Props := preload("res://src/client/game/props.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")
const Gathering := preload("res://src/client/game/gathering.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const TRELLIS := "plants:grape_trellis"
const LATTICE := "plants:grape_lattice"
const ARBOUR := "plants:grape_arbour"
const CUTTING := "plants:grape_cutting"
const WHITE := "plants:white_grape"
const AT := Vector3i(8, 1, 8)


## Who is told of a changed look (VinesView's Props).
class Told:
	var changed := []

	func look_changed(e: Dictionary) -> void:
		changed.append(e.key)


class Hand:
	var item := ""

	func held() -> String:
		return item


class Net:
	var asked := []

	func request(kind: String, args: Array) -> Dictionary:
		asked.append([kind, args])
		return {"done": true, "value": true}


class Game:
	var clock
	var character := Hand.new()
	var net := Net.new()


func run() -> void:
	_test_planting()
	_test_stages()
	_test_picking()
	_test_text()
	_test_taken_down()
	_test_forms()
	_test_looks()
	_test_view()
	_test_taps()


func _who(placed) -> Builder:
	var who := Builder.new()
	who.placed = placed
	who.position = Vector3(10.5, 1.0, 10.5) * WorldData.CELL
	return who


## Flat ground of dirt.
func _ground() -> WorldData:
	var w := _flat()
	for x in range(0, 30):
		for z in range(0, 30):
			w.set_cell(x, 0, z, Mat.DIRT)
			w.set_natural(x, 0, z, true)
	for key in w.chunks:
		w.chunks[key].final = true
	return w


## The clock on day `day`, `part` of season `season` gone.
func _clock(day: int, season: int, part: float) -> Clock:
	var c := Clock.new()
	c.day = day
	c.season = season
	c.season_clock = part * c.season_days
	return c


func _e(text: String, id := TRELLIS) -> Dictionary:
	return {"item": id, "text": text}


func _test_planting() -> void:
	var w := _ground()
	var placed = _placed(w)
	var who := _who(placed)
	var e: Dictionary = placed.put(TRELLIS, AT)
	var summer := _clock(50, Vines.SUMMER, 0.2)
	_check(not Vines.tap(placed, who, e, summer), "nothing is planted with empty hands")
	who.inventory.add(CUTTING, 2)
	who.item = CUTTING
	_check(not Vines.tap(placed, who, e, _clock(50, Vines.WINTER, 0.5)) and who.inventory.count(CUTTING) == 2, "not in winter")
	_check(Vines.tap(placed, who, e, summer) and who.inventory.count(CUTTING) == 1, "a cutting is planted")
	e = placed.at(AT)
	_check(e.text == "plants:grape|50|-1", "the record says what and when: %s" % e.text)
	_check(not Vines.tap(placed, who, e, summer) and who.inventory.count(CUTTING) == 1, "no second one at the same trellis")
	for x in range(14, 17):
		w.set_cell(x, 0, 8, Mat.STONE)
	var on_stone: Dictionary = placed.put(TRELLIS, Vector3i(14, 1, 8))
	_check(not Vines.tap(placed, who, on_stone, summer) and who.inventory.count(CUTTING) == 1, "not on stone")
	var chest: Dictionary = placed.put("tools:chest", Vector3i(20, 1, 8))
	_check(not Vines.tap(placed, who, chest, summer), "only a trellis takes a vine")


func _test_stages() -> void:
	var stage := func(text: String, day: int, season: int, part: float) -> int: return Vines.stage(_e(text), day, season, part)
	_check(stage.call("", 5, Vines.SUMMER, 0.9) == Vines.BARE, "no vine, no stage")
	var young := WHITE + "|50|-1"
	_check(stage.call(young, 51, Vines.SUMMER, 0.9) == Vines.PLANTED and stage.call(young, 55, Vines.SUMMER, 0.9) == Vines.YOUNG
		and stage.call(young, 55, Vines.WINTER, 0.1) == Vines.YOUNG_WINTER, "it grows up")
	_check(stage.call(young, 60, Vines.SUMMER, 0.9) == Vines.RIPE, "grown in ten days, it bears the same year")
	_check(stage.call(young, 70, Vines.WINTER, 0.0) == Vines.SLEEPS and stage.call(young, 90, Vines.SPRING, 0.9) == Vines.LEAVES
		and stage.call(young, 100, Vines.SUMMER, 0.4) == Vines.GREEN and stage.call(young, 105, Vines.SUMMER, 0.5) == Vines.RIPE
		and stage.call(young, 120, Vines.AUTUMN, 0.2) == Vines.RIPE and stage.call(young, 125, Vines.AUTUMN, 0.9) == Vines.RIPE_GOLD, "and lives on through the years")
	var picked := WHITE + "|50|105"
	_check(stage.call(picked, 109, Vines.SUMMER, 0.8) == Vines.GREEN and stage.call(picked, 110, Vines.SUMMER, 0.9) == Vines.RIPE
		and stage.call(picked, 107, Vines.AUTUMN, 0.8) == Vines.GOLD, "picked, it ripens again in five days")
	_check(stage.call(WHITE + "|500|600", 20, Vines.SUMMER, 0.9) == Vines.RIPE, "days yet to come are long gone ones")


func _test_picking() -> void:
	var w := _ground()
	var placed = _placed(w)
	var who := _who(placed)
	var ripe := _clock(80, Vines.AUTUMN, 0.2)
	placed.put(TRELLIS, AT, {"text": WHITE + "|50|-1"})
	_check(not Vines.tap(placed, who, placed.at(AT), _clock(80, Vines.SPRING, 0.2)) and who.inventory.count(WHITE) == 0, "nothing to pick in spring")
	_check(Vines.tap(placed, who, placed.at(AT), ripe), "ripe, it is picked")
	var n: int = who.inventory.count(WHITE)
	_check(n >= 4 and n <= 7 and who.inventory.count("plants:white_grape_cutting") == 0, "four to six bunches: %d" % n)
	_check(placed.at(AT).text == WHITE + "|50|80" and not Vines.tap(placed, who, placed.at(AT), ripe) and who.inventory.count(WHITE) == n, "once")
	who.item = "tools:flint_knife"
	_check(Vines.tap(placed, who, placed.at(AT), _clock(85, Vines.AUTUMN, 0.6)) and who.inventory.count("plants:white_grape_cutting") == 1,
		"new ones in five days, a cutting too with a knife in the hand")
	who.item = ""
	who.inventory.remove(WHITE, 99)
	var arbour := Vector3i(18, 1, 18)
	placed.put(ARBOUR, arbour, {"text": WHITE + "|50|-1"})
	_check(Vines.tap(placed, who, placed.at(arbour), ripe) and who.inventory.count(WHITE) >= 8, "an arbour bears twice as many: %d" % who.inventory.count(WHITE))


func _test_text() -> void:
	_check(Vines.clean(WHITE + "|50|-1") == WHITE + "|50|-1" and Vines.clean(WHITE + "|-9|-9") == WHITE + "|-1|-1", "a vine's text is kept")
	for bad: String in ["", "x", "|1|2", "plants:apple|1|2", CUTTING + "|1|2", WHITE + "|a|2", WHITE + "|1", WHITE + "|1|2|3"]:
		_check(Vines.clean(bad) == "", "no vine: %s" % bad)
	var w := _ground()
	var placed = _placed(w)
	placed.put(TRELLIS, AT, {"text": WHITE + "|50|60"})
	var other := Placed.new()
	other.world = w
	other.from_list(JSON.parse_string(JSON.stringify(placed.to_list())))
	_check(other.at(AT).text == WHITE + "|50|60", "saved and read back")


func _test_taken_down() -> void:
	var w := _ground()
	var placed = _placed(w)
	var who := _who(placed)
	placed.put(TRELLIS, AT, {"text": WHITE + "|50|-1"})
	_check(not Placed.movable(placed.at(AT)) and Placed.movable(_e("")), "with a vine at it, it is not moved, bare it is")
	_check(placed.take_up(who, placed.at(AT)) and who.inventory.count(TRELLIS) == 1 and who.inventory.count("plants:white_grape_cutting") == 1,
		"taken down, the vine is a cutting again")
	_check(not "|50|" in JSON.stringify(who.inventory.to_dict()), "and the trellis is bare")


## The arbour is walked under, the trellis is not walked through; the lattice hangs on a wall by the soil.
func _test_forms() -> void:
	var w := _ground()
	var placed = _placed(w)
	placed.put(ARBOUR, Vector3i(10, 1, 10))
	_check(not w.blockers.has(Vector3i(11, 1, 11)) and not w.blockers.has(Vector3i(12, 1, 11)), "walked under")
	placed.put(TRELLIS, Vector3i(4, 1, 4))
	_check(w.blockers.has(Vector3i(4, 1, 4)) and w.blockers.has(Vector3i(5, 1, 4)), "a trellis stands in the way")
	for x in range(18, 26):
		for y in range(1, 6):
			w.set_cell(x, y, 4, Mat.STONE)
	var who := _who(placed)
	who.position = Vector3(21.0, 1.0, 7.5) * WorldData.CELL
	who.inventory.add(LATTICE, 1)
	who.inventory.add(CUTTING, 1)
	_check(placed.put_at(who, LATTICE, Vector3i(20, 1, 5), w.size_y), "the lattice hangs on a wall")
	var e: Dictionary = placed.things.filter(func(p: Dictionary) -> bool: return p.item == LATTICE)[0]
	who.item = CUTTING
	_check(Vines.tap(placed, who, e, _clock(50, Vines.SPRING, 0.2)), "and a vine is planted at its foot")


func _test_looks() -> void:
	for id: String in [TRELLIS, LATTICE, ARBOUR]:
		var prop: String = Items.get_item(id).prop
		for end: String in Vines.looks():
			_check(VoxelProps.of_item(Items.get_item(id), false, end) != null and Props._other_of(prop + end) == end, "drawn: %s%s" % [prop, end])
	_check(Vines.look(_e(WHITE + "|1|2"), Vines.RIPE) == "_ripe_white_grape" and Vines.looks().size() == 14, "the ripe ones in the grape's colour")


func _test_view() -> void:
	var game := Game.new()
	game.clock = _clock(80, Vines.SUMMER, 0.1)
	var told := Told.new()
	var view := VinesView.new(game, told)
	var e := _e(WHITE + "|50|-1")
	e.key = AT
	view.add(e)
	view.add({"item": TRELLIS, "text": "", "key": Vector3i.ONE})
	view.update(5.0)
	_check(told.changed.is_empty(), "nothing is drawn anew while it looks the same")
	game.clock = _clock(85, Vines.SUMMER, 0.8)
	view.update(5.0)
	view.update(5.0)
	_check(told.changed == [AT], "drawn anew once as it ripens")
	view.remove(AT)
	game.clock = _clock(100, Vines.WINTER, 0.8)
	view.update(5.0)
	_check(told.changed == [AT], "one taken down is let go")


## What a tap on a trellis says it does, and that it asks the server for it (a trellis is furniture: no part of a house).
func _test_taps() -> void:
	var game := Game.new()
	var hands := Gathering.new(game)
	var word := func(text: String, season: int, part: float) -> Array:
		game.clock = _clock(80, season, part)
		var e := _e(text)
		e.items = null
		e.key = AT
		return hands.act_of({"prop": e}).slice(1)
	_check(word.call("", Vines.SUMMER, 0.1) == ["[needs_a_cutting_n2]", false], "a bare one wants a cutting")
	game.character.item = CUTTING
	_check(word.call("", Vines.SUMMER, 0.1) == ["[plant_the_vine_n2]", true], "in the hand, it is planted")
	_check(word.call(WHITE + "|50|-1", Vines.AUTUMN, 0.1) == ["[pick]", true] and word.call(WHITE + "|50|-1", Vines.WINTER, 0.1) == ["[the_vine_sleeps_n2]", false]
		and word.call(WHITE + "|50|78", Vines.AUTUMN, 0.1) == ["[the_grapes_ripen_n2]", false] and word.call(WHITE + "|75|-1", Vines.SUMMER, 0.1) == ["[the_vine_grows_n2]", false]
		and word.call(WHITE + "|50|78", Vines.AUTUMN, 0.8) == ["[the_vine_is_picked_n2]", false], "a vine says how it is")
	var ripe := _e(WHITE + "|50|-1")
	ripe.items = null
	ripe.key = AT
	_check(hands.gather({"prop": ripe}) and game.net.asked == [[Protocol.PROP_PLUCK, [AT]]], "a tap asks the server: %s" % [game.net.asked])
