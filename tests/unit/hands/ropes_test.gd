extends "res://tests/unit/test_case.gd"
## A rope with a grappling hook (backlog 2к item 10, Ropes): thrown up a cliff from its foot and down it from the
## top, it hangs as a ladder of its cells; a body climbs it; it is taken back by its thrower; it falls when the
## edge under its hook is dug away; it is saved and read back.

const Ropes := preload("res://src/shared/game/placed/ropes.gd")
const ROPE := "tools:grapple"


func run() -> void:
	_test_spot()
	_test_throw_and_climb()
	_test_take_and_fall()


## A cliff four high (its top at level 4, the ground at 0) north of z 10, x 4..20; `high` changes its height.
func _cliff(high := 4) -> WorldData:
	var w := _flat()
	for x in range(4, 21):
		for z in range(2, 11):
			for y in range(1, high + 1):
				w.set_cell(x, y, z, Mat.STONE)
	return w


func _test_spot() -> void:
	var w := _cliff()
	var foot := Vector3(10.5, 1.0, 12.5) * WorldData.CELL
	var up := Ropes.spot(w, foot, Vector3i(10, 2, 10), ROPE)
	_check(up.get("cell") == Vector3i(10, 1, 11) and up.get("rope") == 4 and up.get("turn") == 0 and up.get("hook") == Vector3i(10, 5, 10),
		"up: the hook on the cliff's top, the rope down its face to the ground before it, its back to the cliff: %s" % [up])
	_check(Ropes.spot(w, foot, Vector3i(10, 4, 10), ROPE).get("cell") == up.cell, "the same from a tap on the cliff's top row")
	_check(Ropes.spot(_cliff(6), foot, Vector3i(10, 2, 10), ROPE).get("why") == "[rope_too_high]",
		"not up a cliff higher than the rope is long")
	_check(Ropes.spot(w, foot, Vector3i(10, 0, 12), ROPE).get("why") == "[rope_no_edge]", "not at the flat ground one stands on")
	_check(Ropes.spot(w, Vector3(10.5, 1.0, 17.5) * WorldData.CELL, Vector3i(10, 2, 10), ROPE).has("why"),
		"not from farther than its reach")
	_check(Ropes.spot(w, foot, Vector3i(10, 2, 10), "resources:stone").has("why"), "nothing else is thrown")
	# Down: from the top, a tap on the edge or on the ground below it.
	var top := Vector3(10.5, 5.0, 8.5) * WorldData.CELL
	var down := Ropes.spot(w, top, Vector3i(10, 4, 10), ROPE)
	_check(down.get("cell") == Vector3i(10, 1, 11) and down.get("rope") == 4 and down.get("hook") == Vector3i(10, 5, 10),
		"down: the edge tapped, the rope on its far side: %s" % [down])
	_check(Ropes.spot(w, top, Vector3i(10, 0, 11), ROPE).get("cell") == Vector3i(10, 1, 11), "the ground below tapped, the same")
	# Deeper than the rope: it hangs its length, its end over the ground.
	var deep := _cliff(6)
	var hung := Ropes.spot(deep, Vector3(10.5, 7.0, 8.5) * WorldData.CELL, Vector3i(10, 6, 10), ROPE)
	_check(hung.get("rope") == 4 and hung.get("cell") == Vector3i(10, 3, 11), "down a deeper cliff it hangs its length: %s" % [hung])
	# Something in the way under the edge shortens it; a thing on the hook's cell stops it.
	w.blockers[Vector3i(10, 2, 11)] = AABB(Vector3.ZERO, Vector3.ONE)
	_check(Ropes.spot(w, top, Vector3i(10, 4, 10), ROPE).get("rope") == 2, "it hangs down to what stands under it")
	w.blockers.erase(Vector3i(10, 2, 11))
	w.blockers[Vector3i(10, 5, 10)] = AABB(Vector3.ZERO, Vector3.ONE)
	_check(Ropes.spot(w, top, Vector3i(10, 4, 10), ROPE).get("why") == "[rope_no_edge]", "no hook where a thing stands")


func _test_throw_and_climb() -> void:
	var w := _cliff()
	var placed := _placed(w)
	var who := _who(placed)
	who.position = Vector3(10.5, 1.0, 12.5) * WorldData.CELL
	_check(not Ropes.throw(placed, who, Vector3i(10, 2, 10)), "nothing thrown from an empty hand")
	who.item = ROPE
	_check(not Ropes.throw(placed, who, Vector3i(10, 2, 10)), "nor a rope the bag has not")
	who.inventory.add(ROPE, 1)
	_check(Ropes.throw(placed, who, Vector3i(10, 2, 10)), "thrown up the cliff")
	_check(who.inventory.count(ROPE) == 0 and placed.things.size() == 1 and Placed.is_rope(placed.things[0]),
		"it leaves the bag and hangs there")
	for y in range(1, 5):
		_check(w.ladders.get(Vector3i(10, y, 11)) == 0, "its cell at level %d is climbed, its back to the cliff" % y)
	_check(not w.ladders.has(Vector3i(10, 5, 11)), "and no cell over the edge")
	_check(placed.at(Vector3i(10, 1, 11)) == placed.things[0], "it is named by its lowest cell")
	# Up it and onto the top, as up a ladder.
	var body := Body.new()
	body.world = w
	body.on_ground = true
	body.move_input = Vector2(0.0, -1.0)
	var at := Vector3(10.5, 1.0, 11.5) * WorldData.CELL
	var over := false
	for i in 300:
		at = body.step(at, 1.0 / 60.0, false)
		over = over or at.y / WorldData.CELL > 4.99 and at.z / WorldData.CELL < 10.5 and body.on_ground
	_check(over, "the stick toward the cliff climbs it and steps off onto the top: %s" % [at / WorldData.CELL])
	# And down from the top: off the edge onto the rope, held, down to the ground.
	at = Vector3(10.5, 5.0, 10.5) * WorldData.CELL
	body.move_input = Vector2(0.0, 1.0)
	var fell := false
	for i in 300:
		at = body.step(at, 1.0 / 60.0, false)
		fell = fell or body.velocity_y < -3.0
	_check(at.y / WorldData.CELL < 1.01 and not fell, "walked off the edge it holds on and climbs down: %s" % [at / WorldData.CELL])
	# Saved and read back.
	var copy := _placed(_cliff())
	copy.from_list(placed.to_list())
	_check(copy.things.size() == 1 and int(copy.things[0].get("rope", 0)) == 4 and copy.world.ladders.size() == 4,
		"saved and read back, it hangs as it did: %s" % [copy.to_list()])


func _test_take_and_fall() -> void:
	var w := _cliff()
	var placed := _placed(w)
	var who := Thrower.new()
	who.placed = placed
	who.facing = Vector2i(0, -1)
	who.item = ROPE
	who.inventory.add(ROPE, 2)
	who.position = Vector3(10.5, 1.0, 12.5) * WorldData.CELL
	_check(Ropes.throw(placed, who, Vector3i(10, 2, 10)), "thrown")
	var e: Dictionary = placed.things[0]
	_check(int(e.get("by", 0)) == 7, "its thrower is kept")
	_check(placed.take_up(who, e) and who.inventory.count(ROPE) == 2 and w.ladders.is_empty() and placed.things.is_empty(),
		"a tap takes it back into the bag, its cells free")
	_check(Ropes.throw(placed, who, Vector3i(12, 2, 10)), "thrown again")
	e = placed.things[0]
	placed.step(0.1)
	_check(placed.things.size() == 1, "it holds while its edge stands")
	w.chunk_at(12, 10).final = true
	w.set_cell(12, 4, 10, Mat.AIR)
	var told := []
	placed.drops_changed.connect(func(key: Vector2i) -> void: told.append(key))
	placed.step(0.1)
	_check(placed.things.is_empty() and w.ladders.is_empty(), "the edge under its hook dug away, it falls")
	var drops: Array = w.drops.get(WorldData.chunk_key(12, 11), [])
	_check(drops.any(func(d: Array) -> bool: return d[0] == ROPE), "and lies on the ground to pick up: %s" % [w.drops])
	_check(told == [WorldData.chunk_key(12, 11)], "which is told, so it is seen there at once")


func _who(placed: Placed) -> Builder:
	var who := Builder.new()
	who.placed = placed
	who.facing = Vector2i(0, -1)
	return who


## One acting with an id: a player's (the thrower kept on a rope).
class Thrower extends Builder:
	var id := 7
