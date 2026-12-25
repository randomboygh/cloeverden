extends "res://tests/unit/test_case.gd"
## What the locked action button works at next (src/client/input/work_search.gd): the ore a player can see and no other,
## a vein level by level with the nearest first, what is laid bare as it is dug, the way out of the pit it leaves; and the
## walk between two works (TapWalk) over a stump, up a winding way out of a pit and to the brink of one. In the game
## itself: save_test, _work_lock.

const WorkSearch := preload("res://src/client/input/work_search.gd")
const TapWalk := preload("res://src/client/input/tap_walk.gd")
const PlayerScript := preload("res://src/client/view/player.gd")
const CELL := WorldData.CELL
## The level of the feet on the ground of `_stone`.
const TOP := 10


## What the search and the walk ask a game for.
class LockGame:
	var world: WorldData
	var player := Node3D.new()
	var character := Walker.new()
	var cursor := Cursor.new()


class Walker:
	func is_dead() -> bool:
		return false


class Cursor:
	func show_cells(_cells: Array, _frame: bool) -> void:
		pass


func run() -> void:
	_test_seen()
	_test_levels()
	_test_way_out()
	_test_walk_over_a_stump()
	_test_winding_way()
	_test_brink()


## A flat piece of stone, its top level under the feet of TOP.
func _stone() -> LockGame:
	var g := LockGame.new()
	g.world = WorldData.new(24, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			for y in TOP:
				g.world.set_cell(x, y, z, Mat.STONE)
	g.player.position = Vector3(20.5, TOP, 20.5) * CELL
	return g


func _ore() -> int:
	return Mat.RECORDS.find_custom(func(m: Dictionary) -> bool: return m.get("role", "none") == "ore")


## Ore is known when a side of it lies open under the sky, or in plain sight of the eyes: not what the ground hides,
## though the client's copy of the world holds it.
func _test_seen() -> void:
	var g := _stone()
	var w := g.world
	var ore := _ore()
	var eyes := Vector3(20.5, TOP + 1.5, 20.5)
	w.set_cell(23, TOP - 1, 20, ore)
	w.set_cell(26, TOP - 3, 20, ore)
	_check(WorkSearch.seen(w, Vector3i(23, TOP - 1, 20), eyes), "ore bare under the sky is seen")
	_check(not WorkSearch.seen(w, Vector3i(26, TOP - 3, 20), eyes), "ore under the ground is not")
	# A room in the rock with ore in its wall.
	for y in range(3, 6):
		for z in range(10, 14):
			for x in range(10, 14):
				w.set_cell(x, y, z, Mat.AIR)
	w.set_cell(14, 4, 12, ore)
	_check(not WorkSearch.seen(w, Vector3i(14, 4, 12), eyes), "nor what lies bare in a cave below")
	_check(WorkSearch.seen(w, Vector3i(14, 4, 12), Vector3(11.5, 4.5, 11.5)), "seen by who stands in that cave")
	w.set_cell(12, 4, 12, Mat.STONE)
	w.set_cell(12, 4, 11, Mat.STONE)
	w.set_cell(12, 5, 12, Mat.STONE)
	_check(not WorkSearch.seen(w, Vector3i(14, 4, 12), Vector3(10.6, 4.5, 12.5)), "but not from behind a rock in it")
	# All of it looked for in the chunks' cells.
	var s := WorkSearch.new(g)
	s.look_for_ore()
	var steps := 0
	while s.looking() and steps < 1000:
		s.step()
		steps += 1
	_check(s.ore.keys() == [Vector3i(23, TOP - 1, 20)], "the look round finds what shows: %s" % [s.ore.keys()])
	_check(s.ore_beside(4.0, func(_c: Vector3i) -> bool: return true) == Vector3i(23, TOP - 1, 20), "and what is beside the body")
	g.player.free()


## A vein is dug level by level: the level begun first, the nearest first, then the level over it before the one under;
## the ore left as steps after the rest, what is under the feet last; what the digging lays bare is known at once.
func _test_levels() -> void:
	var g := _stone()
	var w := g.world
	var ore := _ore()
	var s := WorkSearch.new(g)
	var first := Vector3i(22, TOP - 1, 20)
	var all: Array[Vector3i] = [first, Vector3i(24, TOP - 1, 20), Vector3i(20, TOP - 1, 20), Vector3i(25, TOP, 20), Vector3i(22, TOP - 2, 20)]
	for c in all:
		w.set_cell(c.x, c.y, c.z, ore)
		if c.y >= TOP - 1:
			s.ore[c] = true
	var steps := {Vector3i(22, TOP - 1, 20): true}
	_check(s.next_ore(first, TOP - 1, {}, steps) == Vector3i(24, TOP - 1, 20), "ore left as a step waits for the rest of its level")
	var dug: Array[Vector3i] = []
	for i in all.size():
		var c: Variant = s.next_ore(first, TOP - 1 if dug.is_empty() else dug[-1].y, {}, {})
		if c == null:
			break
		dug.append(c)
		w.set_cell(c.x, c.y, c.z, Mat.AIR)
		s.dug_out(c)
	_check(dug == [Vector3i(22, TOP - 1, 20), Vector3i(24, TOP - 1, 20), Vector3i(20, TOP - 1, 20), Vector3i(25, TOP, 20), Vector3i(22, TOP - 2, 20)],
		"level by level, the nearest first, under the feet last: %s" % [dug])
	_check(s.next_ore(first, TOP - 1, {}, {}) == null and s.nearest_ore({}) == null, "till none is left")
	s.ore[Vector3i(40, TOP - 1, 20)] = true
	_check(s.next_ore(first, TOP - 1, {}, {}) == null and s.nearest_ore({}) == Vector3i(40, TOP - 1, 20), "one far off is another vein")
	g.player.free()


## A pit of 3 levels in `g`, two cells by two, with steps winding up round it: a level each.
func _winding_pit(g: LockGame) -> void:
	for y in range(TOP - 3, TOP):
		for z in [20, 21]:
			for x in [20, 21]:
				g.world.set_cell(x, y, z, Mat.AIR)
	for step: Array in [[Vector2i(21, 20), 1], [Vector2i(21, 21), 2]]:
		for y in int(step[1]):
			g.world.set_cell(step[0].x, TOP - 3 + y, step[0].y, Mat.STONE)
	g.player.position = Vector3(20.5, TOP - 3, 20.5) * CELL


func _test_way_out() -> void:
	var g := _stone()
	_winding_pit(g)
	var w := g.world
	var feet := Vector3i(20, TOP - 3, 20)
	var out := WorkSearch.climbs_to(w, feet, TOP, [])
	_check(out.y == TOP and absi(out.x - 21) + absi(out.z - 21) <= 2, "steps lead out of the pit, to the nearest edge: %s" % out)
	_check(WorkSearch.climbs_to(w, feet, TOP, [Vector3i(21, TOP - 3, 20)]).y == TOP - 3, "none with the lowest step dug out")
	_check(WorkSearch.climbs_to(w, feet, TOP, [Vector3i(21, TOP - 2, 21)]).y == TOP - 2, "or as high as the steps left go")
	_check(WorkSearch.climbs_to(w, Vector3i(30, TOP, 30), TOP, []) == Vector3i(30, TOP, 30), "who stands at the edge is out")
	g.player.free()


## The way over what is a cell high keeps a point on it: the body jumps as it comes to one a step higher, and stood
## before a stump in the middle of a straight line.
func _test_walk_over_a_stump() -> void:
	var g := _stone()
	for z in 48:
		g.world.set_cell(27, TOP, z, Mat.STONE)
		if z < 24:
			g.world.set_cell(23, TOP, z, Mat.STONE)
			g.world.set_cell(23, TOP + 1, z, Mat.STONE)
	var walk := TapWalk.new(g)
	walk.start(Vector3(32.5, TOP + 1.0, 20.5) * CELL, 0.6, Vector3i(32, TOP, 20), Callable(), true)
	_look(walk)
	_check(walk._way.any(func(p: Vector3) -> bool: return absf(p.y / CELL - TOP - 1.0) < 0.01),
		"the way has a point on the wall it goes over: %s" % [walk._way.map(func(p: Vector3) -> Vector3: return p / CELL)])
	_check(_walked(g, walk, 300), "and the body walks it: at %s" % [g.player.position / CELL])
	g.player.free()


## Looks for the way of `walk` to the end, without a step.
func _look(walk: TapWalk) -> void:
	for i in 5000:
		if walk._search.is_empty() and walk._straight >= walk._way.size() - 1:
			break
		walk.move(0.0)


## Walks the body along `walk` for `frames` of a phone (30 a second); true when it came to the goal.
func _walked(g: LockGame, walk: TapWalk, frames: int) -> bool:
	var body = PlayerScript.new()
	body.body.world = g.world
	body.body.on_ground = true
	body.position = g.player.position
	var there := false
	walk._then = func() -> void: there = true
	for i in frames:
		g.player.position = body.position
		body.body.move_input = walk.move(1.0 / 30.0)
		if not walk.walking():
			break
		body.step(1.0 / 30.0, walk.jump())
	body.free()
	return not walk.walking()


## A way winding up out of a pit goes over the head of the body: it is begun at its foot, not at the point right above.
func _test_winding_way() -> void:
	var g := _stone()
	_winding_pit(g)
	var out := WorkSearch.climbs_to(g.world, Vector3i(20, TOP - 3, 20), TOP, [])
	var walk := TapWalk.new(g)
	walk.start((Vector3(out) + Vector3(0.5, 1.0, 0.5)) * CELL, CELL, out, Callable(), true, true)
	_look(walk)
	_check(walk.walking() and walk._way[walk._next].y / CELL - (TOP - 3) < 1.1,
		"the way out begins with its lowest step: %s, from %d" % [walk._way.map(func(p: Vector3) -> Vector3: return p / CELL), walk._next])
	_check(_walked(g, walk, 300) and g.player.position.y / CELL > TOP - 0.1, "the body climbs out: at %s" % [g.player.position / CELL])
	g.player.free()


## A body led down into a pit falls in at its brink: with a whole frame's step on a phone it went past the last point and
## back, held up by one side of the pit and then the other.
func _test_brink() -> void:
	var g := _stone()
	for y in [TOP - 1, TOP - 2]:
		g.world.set_cell(23, y, 20, Mat.AIR)
	g.world.set_cell(22, TOP - 1, 20, Mat.AIR)
	for from: float in [18.5, 18.6, 18.7, 18.8]:
		g.player.position = Vector3(from, TOP, 20.5) * CELL
		var walk := TapWalk.new(g)
		walk.start(Vector3(23.5, TOP - 1.0, 20.5) * CELL, 0.5 * CELL, Vector3i(23, TOP - 2, 20), Callable(), true, true)
		_look(walk)
		_check(_walked(g, walk, 90), "led from %.1f the body falls into the pit: at %s" % [from, g.player.position / CELL])
	g.player.free()
