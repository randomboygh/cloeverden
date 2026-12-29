extends "res://tests/unit/test_case.gd"
## Ivy on walls (backlog 2аг item 4, Ivy, IvyModel): planted in soil at the foot of a wall, grown by the day, cut off cell by
## cell, gone with its root or its wall, come up by itself at an old wall; what is drawn of it; saved and read back.

const Ivy := preload("res://src/shared/game/placed/ivy.gd")
const IvyModel := preload("res://src/client/view/models/ivy_model.gd")
const IVY := "plants:ivy"
const ROOT := Vector3i(12, 1, 11)


func run() -> void:
	_test_planting()
	_test_text()
	_test_cutting()
	_test_roots()
	_test_sprouting()
	_test_drawing()


## A wall six high of stone at z 10, x 4..20, a hole in it at x 14, 15, y 3; the ground at 0, of dirt.
func _walled() -> WorldData:
	var w := _flat()
	for x in range(4, 21):
		for y in range(1, 7):
			w.set_cell(x, y, 10, Mat.AIR if x in [14, 15] and y == 3 else Mat.STONE)
	for x in range(0, 30):
		w.set_cell(x, 0, 11, Mat.DIRT)
		w.set_natural(x, 0, 11, true)
	for key in w.chunks:
		w.chunks[key].final = true
	return w


func _rules(w: WorldData) -> Ivy:
	var ivy := Ivy.new()
	ivy.placed = _placed(w)
	ivy.placed.ivy = ivy
	ivy.clock = Clock.new()
	ivy.clock.day = 40
	ivy.clock.season = 1
	return ivy


func _test_planting() -> void:
	var w := _walled()
	var placed = _placed(w)
	var who := _who(placed)
	who.position = Vector3(12.5, 1.0, 13.5) * WorldData.CELL
	who.inventory.add(IVY, 3)
	_check(placed.put_at(who, IVY, ROOT, w.size_y) and placed.ivies.size() == 1, "planted in soil at the foot of a wall")
	var e: Dictionary = placed.ivies[0]
	_check(e.cell == ROOT and e.turn == 0 and who.inventory.count(IVY) == 2, "its back to the wall, a cutting less: %s" % [e])
	_check(not w.blockers.has(ROOT + Vector3i.UP) and Placed.is_soft(Items.get_item(IVY)) and not Placed.movable(e), "it stops nobody and is not moved")
	_check(not placed.put_at(who, IVY, Vector3i(12, 1, 15), w.size_y), "not in the open")
	w.set_cell(9, 0, 11, Mat.STONE)
	_check(not placed._rests(Vector3i(9, 1, 11), Placed.AT_FOOT) and placed._rests(Vector3i(8, 1, 11), Placed.AT_FOOT), "not on stone")


func _test_text() -> void:
	var text := Ivy.with_cut(Ivy.with_cut("", -Ivy.WIDE, 0), Ivy.WIDE, Ivy.HIGH - 1)
	_check(Ivy.is_cut(text, -Ivy.WIDE, 0) and Ivy.is_cut(text, Ivy.WIDE, Ivy.HIGH - 1) and not Ivy.is_cut(text, 0, 3), "the cells cut are kept as text")
	_check(Ivy.clean(text) == text and Ivy.clean("x".repeat(Ivy.LETTERS)) == "" and Ivy.clean("ff") == "" and Ivy.clean("0".repeat(Ivy.LETTERS)) == "",
		"what is no such text is dropped")
	var last := Ivy.age({"item": IVY, "set_day": 30}, 35)
	_check(is_equal_approx(last, 0.5) and Ivy.age({"item": IVY, "set_day": 30}, 60) == 1.0 and Ivy.age({"item": IVY, "set_day": 30}, 30) == 0.0, "grown in ten days")


func _test_cutting() -> void:
	var w := _walled()
	var ivy := _rules(w)
	var who := _who(ivy.placed)
	var e: Dictionary = ivy.placed.put(IVY, ROOT, {"turn": 0, "set_day": 20})
	_check(not ivy.cut(who, e, 1, 1), "not with bare hands")
	who.item = "tools:flint_knife"
	_check(ivy.cut(who, e, 1, 1) and who.inventory.count(IVY) == 1, "a cell cut off gives a cutting")
	e = ivy.placed.ivies[0]
	_check(Ivy.is_cut(e.text, 1, 1) and e.set_day == 20 and not ivy.cut(who, e, 1, 1), "it stays bare, the ivy as old as it was")
	_check(not ivy.cut(who, e, 2, 2) and not ivy.cut(who, e, 0, 7), "nothing to cut in a hole or over the wall")
	var other := Placed.new()
	other.world = w
	other.from_list(ivy.placed.to_list())
	_check(other.ivies.size() == 1 and other.ivies[0].text == e.text, "saved and read back")
	_check(ivy.cut(who, e, 0, 0) and ivy.placed.ivies.is_empty() and ivy.cleared == [ROOT], "the root cut, it is all gone and the place remembered")
	var again := Ivy.new()
	again.from_saved(JSON.parse_string(JSON.stringify(ivy.to_saved())))
	_check(again.cleared == [ROOT], "that is saved too")
	again.from_saved(["x", null])
	_check(again.cleared.is_empty(), "nonsense is not read")
	var young: Dictionary = ivy.placed.put(IVY, ROOT, {"turn": 0, "set_day": 40})
	_check(not ivy.cut(who, young, 5, 4), "a young one is not up there yet")


func _test_roots() -> void:
	var w := _walled()
	var ivy := _rules(w)
	ivy.placed.put(IVY, ROOT, {"turn": 0})
	ivy.step(Ivy.EVERY)
	_check(ivy.placed.ivies.size() == 1, "it stays while its wall stands")
	w.set_cell(ROOT.x, ROOT.y, ROOT.z - 1, Mat.AIR)
	ivy.step(Ivy.EVERY)
	_check(ivy.placed.ivies.is_empty() and ivy.cleared.is_empty(), "its wall gone, so is it")


func _test_sprouting() -> void:
	var w := _walled()
	var ivy := _rules(w)
	_check(ivy.fits(ROOT, 0) and not ivy.fits(Vector3i(14, 1, 11), 0) and not ivy.fits(Vector3i(12, 1, 13), 0), "by a whole wall under the open sky")
	var days := {}
	for x in range(4, 21):
		days[Vector3i(x, 1, 10)] = 20
	w.built[Vector2i.ZERO] = days
	_check(_tries(ivy).is_empty(), "none at a wall twenty days old")
	for c in days:
		days[c] = 5
	var e := _tries(ivy)
	_check(not e.is_empty() and e.cell.z == 11 and e.cell.y == 1 and e.turn == 0, "one comes up at an old one: %s" % [e])
	_check(_tries(ivy).is_empty(), "and no other near it")
	if not e.is_empty():
		ivy.take_root(e)
	_check(_tries(ivy).is_empty(), "nor by the place it was cleared from")


func _tries(ivy: Ivy) -> Dictionary:
	for i in 400:
		var e := ivy.sprout(Vector2i(8, 8))
		if not e.is_empty():
			return e
	return {}


func _model(placed, e: Dictionary, age: float, look := [0.0, 0.0, false]) -> IvyModel:
	var m := IvyModel.new(placed, e, age, look)
	while not m.step(1000000):
		pass
	return m


func _has(m: IvyModel, a: int, y: int) -> bool:
	return m.covered[y * IvyModel.SPAN + a + Ivy.WIDE + 1] != 0


func _test_drawing() -> void:
	var w := _walled()
	var placed = _placed(w)
	var e: Dictionary = placed.put(IVY, ROOT, {"turn": 0})
	placed.put("plants:spruce_wreath", ROOT + Vector3i(-2, 2, 0), {"turn": 0})
	var full := _model(placed, e, 1.0)
	var young := _model(placed, e, 0.2)
	_check(young.buffers.verts.size() < full.buffers.verts.size() / 3 and full.buffers.verts.size() < 40000, "it grows: %d, %d corners" % [young.buffers.verts.size(), full.buffers.verts.size()])
	_check(_has(_model(placed, e, 0.0), 0, 0), "one just planted is seen")
	_check(_has(full, 0, 0) and _has(full, 1, 1) and not _has(full, -2, 2), "over the wall, not over what hangs on it")
	_check(full.buffers.verts == _model(placed, e, 1.0).buffers.verts, "the same each time")
	e.text = Ivy.with_cut("", 1, 1)
	_check(not _has(_model(placed, e, 1.0), 1, 1), "bare where it was cut")
	var bare := _model(placed, e, 1.0, IvyModel.year(Clock.WINTER, 0.5))
	_check(bare.buffers.verts.size() < full.buffers.verts.size() / 2 and _has(bare, 0, 0), "its leaves fall for the winter, the stems stay")
	_check(IvyModel.year(Clock.SPRING, 0.9) == [0.0, 0.0, false] and IvyModel.year(Clock.AUTUMN, 0.5)[0] > 0.5, "green again in spring, red in autumn")
	# The root's cell is before the wall at each turn.
	for turn in 4:
		var at := IvyModel.transform({"cell": Vector3i(3, 1, 5), "turn": turn}) * Vector3(IvyModel.ROOT, 4, 1)
		_check(Vector3i((at / WorldData.CELL).floor()) == Vector3i(3, 1, 5) and at.distance_to((Vector3(3.5, 1.5, 5.5) + Vector3(Ivy.SIDES[turn]) * 0.375) * WorldData.CELL) < 0.01,
			"it lies on the wall at its back, turned %d: %s" % [turn, at])


func _who(placed) -> Builder:
	var who := Builder.new()
	who.placed = placed
	who.position = Vector3(12.5, 1.0, 12.5) * WorldData.CELL
	return who
