extends "res://tests/unit/test_case.gd"
## What cooks at a fire as it is drawn there (CookingModel): which piece hangs where, how brown it is, and that a step
## browner makes no more than its own part anew; and where the fire's light shines from meanwhile (Effects.light_before).

const CookingModel := preload("res://src/client/view/models/cooking_model.gd")
const Cooking := preload("res://src/client/game/cooking.gd")
const EffectsBase := preload("res://src/client/view/effects/effects_base.gd")
const Effects := preload("res://src/client/view/effects/effects.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")

const FIRE := "core:campfire"
const HEARTH := "tools:fireplace"
const MEAT := "animals:raw_meat"
const ROAST := "animals:roasted_meat"
const STEW := "animals:meat_stew"
const LAST := CookingModel.STEPS


func run() -> void:
	_test_foods()
	_test_places()
	_test_kept()
	_test_hearth()
	_test_dragged()
	_test_light()
	_test_hearth_light()


## Fire `item` with meat laid in slot 0 that is `done` of recipe `recipe`.
func _fire(item: String, recipe: String, done: float) -> Dictionary:
	var e := _placed(_flat(48)).put(item, Vector3i(20, 1, 20), {"fuel": 100.0})
	var r := Crafting.get_recipe(recipe)
	e.items.lay_work(0, Inventory.stack(MEAT, 2), {"days": 1.0, "recipe": r.id, "times": 1, "gives": [[r.makes, int(r.count), 1.0]], "with": [],
		"was": 0, "q": 50, "text": "", "by": 1}, done)
	return e


## The names of the parts of foods `what` (foods) at a campfire or in a hearth, made anew.
func _parts(what: Array, hearth := false, turn := 0) -> Array:
	CookingModel._parts.clear()
	CookingModel.mesh(what, hearth, turn)
	return CookingModel._parts.keys()


func _test_foods() -> void:
	var e := _fire(FIRE, ROAST, 0.0)
	_check(Cooking.shows(e) and CookingModel.foods(e) == [[0, MEAT, ROAST, 0, false]], "meat just laid on is raw: %s" % [CookingModel.foods(e)])
	_check(CookingModel.foods(_fire(FIRE, ROAST, 0.6)) == [[0, MEAT, ROAST, 2, false]], "past the half it is at the second step")
	_check(CookingModel.foods(_fire(FIRE, ROAST, 0.99))[0][3] == LAST - 1, "the last step is left for what is ready")
	_check(CookingModel.foods(_fire(HEARTH, STEW, 0.3)) == [[0, MEAT, STEW, 1, true]], "a stew is boiled in a pot")
	e = _fire(FIRE, STEW, 0.5)
	e.items.work(5.0)
	_check(CookingModel.foods(e) == [[0, STEW, STEW, LAST, true]], "ready it is in its pot still: %s" % [CookingModel.foods(e)])
	var kiln := _placed(_flat(48)).put("tools:kiln", Vector3i(20, 1, 20), {"fuel": 100.0})
	_check(not Cooking.shows(kiln) and not Cooking.shows(_placed(_flat(48)).put("tools:chest", Vector3i(20, 1, 20))), "nothing is drawn at a kiln or a chest")


## A pot over the flames, the pieces beside it; a second pot and a piece from behind find a place.
func _test_places() -> void:
	var meat := [0, MEAT, ROAST, 0, false]
	var parts := _parts([meat, [1, MEAT, ROAST, 1, false], [2, MEAT, ROAST, 2, false]])
	_check(parts.size() == 3 and parts.all(func(k: String) -> bool: return k.begins_with("on a stick")), "three pieces, a stick each: %s" % [parts])
	parts = _parts([meat, [1, MEAT, STEW, 1, true], [2, MEAT, ROAST, 2, false]])
	_check(parts.any(func(k: String) -> bool: return k.begins_with("in pot")) and parts.any(func(k: String) -> bool: return k.begins_with("on a stick 1"))
		and not parts.any(func(k: String) -> bool: return k.begins_with("on a stick 2")), "the piece held from behind goes where the pot's place is: %s" % [parts])
	parts = _parts([[0, MEAT, STEW, 1, true], [1, MEAT, STEW, 1, true]])
	_check(parts.any(func(k: String) -> bool: return k.begins_with("by the fire 1")), "a second pot stands by the stones: %s" % [parts])
	parts = _parts([meat, [1, MEAT, ROAST, 0, false], [2, MEAT, ROAST, 0, false], [3, MEAT, ROAST, 0, false], [4, MEAT, ROAST, 0, false]])
	_check(parts.size() == 3, "a mod's fire of five slots shows three: %s" % [parts])


## A step browner makes the one part anew (the phone's frame has no room for more), the same foods none.
func _test_kept() -> void:
	var what := [[0, MEAT, ROAST, 0, false], [1, MEAT, STEW, 1, true], [2, "animals:perch", "animals:roasted_fish", LAST, false]]
	var had := _parts(what).size()
	CookingModel.mesh(what, false)
	_check(CookingModel._parts.size() == had, "the same foods take the parts kept: %d" % had)
	what[0][3] = 1
	CookingModel.mesh(what, false)
	_check(CookingModel._parts.size() == had + 1, "a step browner is one part more: %d of %d" % [CookingModel._parts.size(), had])
	for k in 2 * CookingModel.MOST_PARTS:
		CookingModel._part(CookingModel.MeshBuffers.new(), "test %d" % k, CookingModel._rack)
	_check(CookingModel._parts.size() <= CookingModel.MOST_PARTS, "no more are kept than MOST_PARTS")
	CookingModel._parts.clear()


## In a hearth the food keeps to its model however it is turned: nothing sticks out of its back or its sides.
func _test_hearth() -> void:
	var what := [[0, MEAT, ROAST, 1, false], [1, MEAT, STEW, 2, true], [2, ROAST, ROAST, LAST, false], [3, STEW, STEW, LAST, true]]
	var parts := _parts(what, true)
	_check(parts.any(func(k: String) -> bool: return k.begins_with("on the shelf")) and parts.any(func(k: String) -> bool: return k.begins_with("in the hearth")),
		"what is ready stands on the shelf, the rest hangs over the coals: %s" % [parts])
	for turn in 4:
		var box := CookingModel.mesh(what, true, turn).get_aabb()
		var side := Vector2(16, 8) if turn % 2 == 0 else Vector2(8, 16)
		# Its back is to the north, the east, the south or the west: against the edge of the thing's square there.
		var from := [Vector2(0, 0), Vector2(8, 0), Vector2(0, 8), Vector2(0, 0)][turn] as Vector2
		_check(Rect2(from, side).grow(1.1).encloses(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)),
			"turned %d the food is in the hearth: %s in %s" % [turn, box, Rect2(from, side)])


## What Cooking asks the game: where to draw, and the flames of a fire (none here).
class Scene:
	var world_mat = null
	var world_root := Node3D.new()
	var props = self

	func fire_at(_cell: Vector3i) -> Dictionary:
		return {}


## A fireplace dragged about in the build mode takes what cooks in it along, turned as it is; let go, it stands as before.
func _test_dragged() -> void:
	var game := Scene.new()
	var cooking := Cooking.new(game)
	var e := _fire(HEARTH, ROAST, 0.0)
	cooking.add(e)
	var node: MeshInstance3D = game.world_root.get_child(0)
	var stood := node.position
	var box := node.mesh.get_aabb()
	cooking.shift(e.cell, Vector3(1.0, 0.25, 0.0), 1)
	_check(node.position == stood + Vector3(1.0, 0.25, 0.0) and node.mesh.get_aabb() == CookingModel.mesh(CookingModel.foods(e), true, 1).get_aabb()
		and node.mesh.get_aabb() != box, "the food goes with the hearth and turns with it: %s, it was %s" % [node.mesh.get_aabb(), box])
	cooking.shift(e.cell, Vector3.ZERO, 0)
	_check(node.position == stood and node.mesh.get_aabb() == box, "let go it is where it was: %s" % node.mesh.get_aabb())
	game.world_root.free()
	game.props = null


## The lamp of a fire with food round it stands on the eye's side of its place whichever way the view is turned, over the
## fire's own stones, and in a room two cells high under its ceiling.
func _test_light() -> void:
	var was := PixelView.up
	var at := Vector3(10.0, 2.0, 10.0)
	for up: Vector2 in [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1)]:
		PixelView.up = up
		var plain := EffectsBase._seat([null, at, 8.0, Vector2.ZERO])
		var before := EffectsBase._seat([null, at, 8.0, Cooking.BEFORE])
		_check(plain == PixelView.shear(at), "with no food it is over the flames")
		var towards := before - PixelView.shear(at + Vector3(0.0, Cooking.BEFORE.y, 0.0))
		_check(Vector2(towards.x, towards.z).normalized().is_equal_approx(-up), "with some it shines from the eye's side: %s for up %s" % [towards, up])
	PixelView.up = was
	var w := _flat(48)
	var fire := Vector3i(20, 1, 20)
	_check(Cooking.before(w, fire) == Cooking.BEFORE, "under the sky it is high")
	w.set_cell(21, 3, 21, Mat.STONE)
	_check(Cooking.before(w, fire) == Cooking.BEFORE_LOW, "under a ceiling two cells up it is low")
	var e = Effects.new()
	var at_fire: Vector3 = e.add_campfire(Vector3.ZERO, null).fire.light.position
	_check(maxf(Cooking.BEFORE.x, Cooking.BEFORE_LOW.x) < 0.5 and PixelView.shear(Vector3(0.5, 0.95, 0.5)).y > at_fire.y + Cooking.BEFORE_LOW.y,
		"over the fire's own stones, and in the low room under its ceiling")
	e.free()


## A fireplace's light comes out of its hearth: over the flames and under the mantel, before the front, so the coals and what
## roasts there are seen at night, and nearer the hearth than anyone can stand: from behind them it threw their shadow on
## the wall.
func _test_hearth_light() -> void:
	var item := Items.get_item(HEARTH)
	var out: float = item.flame.z + item.light_out - 8.0
	var high: float = item.flame.y + item.light_lift
	_check(high > item.flame.y and high < 8.0, "it is over the flames and under the top of the mantel, a cell high: %s" % high)
	_check(out > 0.0 and out < Body.HALF_DEPTH * 8.0, "it is %s voxels before the front, one standing there at least %s" % [out, Body.HALF_DEPTH * 8.0])
