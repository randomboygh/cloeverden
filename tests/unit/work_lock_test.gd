extends "res://tests/unit/test_case.gd"
## What the locked action button works at next (src/client/input/work_search.gd): the ore a player can see and no other,
## a vein level by level with the nearest first, what is laid bare as it is dug, the way out of the pit it leaves; the walk
## between two works (TapWalk) over a stump, up a winding way out of a pit and to the brink of one, between two trunks,
## through a door that opens by itself, round a house, along a way known already; and the chest a full bag is carried to.
## Which work the button is at, and the button pulled down. In the game itself: save_test, _work_lock.

const WorkSearch := preload("res://src/client/input/work_search.gd")
const TapWalk := preload("res://src/client/input/tap_walk.gd")
const FollowWalk := preload("res://src/client/input/follow_walk.gd")
const WorkLock := preload("res://src/client/input/work_lock.gd")
const TouchButton := preload("res://src/client/input/touch_button.gd")
const PlayerScript := preload("res://src/client/view/player.gd")
const TreeLooks := preload("res://src/shared/content/tree_looks.gd")
const CELL := WorldData.CELL
## The level of the feet on the ground of `_stone`.
const TOP := 10


## What the search and the walk ask a game for (work_field_test.gd has one with the real rules).
class LockGame:
	var world: WorldData
	var player := Node3D.new()
	var character = Walker.new()
	var cursor := Cursor.new()
	var placed: Placed = null
	var settings := Likes.new()
	var controls = Hands.new()
	var hud := Words.new()
	var actions = Does.new()
	var view := {"first_person": false}


class Walker:
	var id := 1
	var position := Vector3.ZERO
	var riding := ""
	var vessel := 0
	var body = null
	var inventory := Inventory.new()

	func is_dead() -> bool:
		return false

	func feet() -> Vector3i:
		return Vector3i((position / CELL).floor())


## The settings the pickup and the choice of a chest ask for.
class Likes:
	var liked: Array = []
	var values := {"pickup": 0, "pickup_skip": [], "pickup_heavy": false}

	func bag_liked() -> Array:
		return liked

	func value(key: String, by_default: Variant = null) -> Variant:
		return values.get(key, by_default)


class Hands:
	var tap_walk = null
	var last_works: Array[Dictionary] = []
	var in_hand := "tools:stone_shovel"

	func held() -> String:
		return in_hand

	func tool_record() -> Dictionary:
		return Tools.of(in_hand)


## A body that walks by itself, or does not (a horse, a boat).
class Walks:
	var can := true

	func can_walk() -> bool:
		return can


## What the action button would do now.
class Does:
	var kind := ""
	var territory = null

	func front_kind(_who) -> String:
		return kind

	func front_choice(_who) -> Dictionary:
		return {}


class Words:
	var said: Array = []
	var action_button := {"pull": 0.0}

	func toast(text: String) -> void:
		said.append(text)


## Things of a land whose doors are another's.
class Kept extends Placed:
	func lets(_who, _e: Dictionary, _action: String, _silent := false) -> bool:
		return false


class Cursor:
	func show_cells(_cells: Array, _frame: bool, _tops := false) -> void:
		pass


func run() -> void:
	_test_seen()
	_test_levels()
	_test_way_out()
	_test_walk_over_a_stump()
	_test_winding_way()
	_test_brink()
	_test_between_trunks()
	_test_doorway()
	_test_known_way()
	_test_way_back()
	_test_chest()
	_test_late_fall()
	_test_begun_in_a_jump()
	_test_at_work()
	_test_pulled()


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
		if g.placed != null:
			# (The server opens the door it is told of.)
			g.character.position = body.position
			g.character.body = body.body
			g.placed.walk_open(g.character)
	g.character.body = null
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


## Two trunks stand across a corner with room between them (`_slips`): the body goes through; past the corner of a wall it
## does not. A stand of trees was a cage before, and no way led out of it.
func _test_between_trunks() -> void:
	var g := _stone()
	var walk := TapWalk.new(g)
	walk._probe = TapWalk.Body.new()
	walk._probe.world = g.world
	var a := Vector3(20.5, TOP, 20.5) * CELL
	var b := Vector3(21.5, TOP, 21.5) * CELL
	_check(walk._slips(a, b), "a corner with nothing at its sides is open")
	g.world.set_cell(21, TOP, 20, Mat.STONE)
	g.world.set_cell(21, TOP + 1, 20, Mat.STONE)
	_check(not walk._slips(a, b), "past the corner of a wall there is no room")
	g.world.set_cell(21, TOP, 20, Mat.AIR)
	g.world.set_cell(21, TOP + 1, 20, Mat.AIR)
	# The thinnest trunks there are, one at each side of the corner.
	var species := -1
	var thinnest := INF
	for i in Trees.SPECIES.size():
		var s: Dictionary = Trees.SPECIES[i]
		if not s.pictures.is_empty() and TreeLooks.ring_at(s.pictures.looks[0].rings, 0.0).z < thinnest:
			thinnest = TreeLooks.ring_at(s.pictures.looks[0].rings, 0.0).z
			species = i
	var trunks: Array[Vector2i] = [Vector2i(21, 20), Vector2i(20, 21)]
	for col in trunks:
		Growth.place(g.world, col.x, TOP, col.y, species, 0.6)
	_check(trunks.all(func(col: Vector2i) -> bool: return walk._probe.blocked(Vector3(col.x + 0.5, TOP, col.y + 0.5) * CELL)),
		"the trunks stand in the columns beside")
	_check(walk._slips(a, b) and walk._slips(b, a), "between two trunks the body slips through")
	g.player.free()


## A room of stone in `g` with a shut door in its south wall, one cell wide; `kept`, of a land whose doors are another's.
func _room(g: LockGame, kept: bool) -> Dictionary:
	for z in range(28, 35):
		for x in range(28, 35):
			for y in range(TOP, TOP + 3):
				if x in [28, 34] or z in [28, 34]:
					g.world.set_cell(x, y, z, Mat.STONE)
	g.placed = Kept.new() if kept else Placed.new()
	g.placed.world = g.world
	g.placed.read_footprints()
	for y in range(TOP, TOP + 2):
		g.world.set_cell(31, y, 34, Mat.AIR)
	return g.placed.put("tools:door", Vector3i(31, TOP, 34), {"turn": 0, "open": false})


## The way into a room goes through its shut door, which opens as the body walks into it, and only where the land lets it;
## round the room the body walks away from the goal for longer than it may stand still, and is not taken for stuck.
func _test_doorway() -> void:
	for kept in [false, true]:
		var g := _stone()
		var door := _room(g, kept)
		_check(not door.open and g.world.blockers.has(door.cell), "the door is shut")
		g.player.position = Vector3(31.5, TOP, 26.5) * CELL
		var walk := TapWalk.new(g)
		walk.start(Vector3(31.5, TOP + 1.0, 30.5) * CELL, 1.6 * CELL, Vector3i(31, TOP, 30), Callable(), true)
		_look(walk)
		if kept:
			_check(not walk.walking(), "no way through a door another keeps")
		else:
			_check(walk._way.any(func(p: Vector3) -> bool: return TapWalk._column(p) == door.cell), "the way goes through the door: %s"
				% [walk._way.map(func(p: Vector3) -> Vector3: return p / CELL)])
			_check(_walked(g, walk, 400) and door.open, "the body comes in, the door opened: at %s" % [g.player.position / CELL])
			_check(walk._tries == 0, "with no second look for the way: %d" % walk._tries)
		g.player.free()


## A way walked is known (`trod`): back along it, and on to it from beside, the search ends as soon as it comes to it.
func _test_known_way() -> void:
	var g := _stone()
	_room(g, false)
	var home := Vector3(31.5, TOP, 22.5) * CELL
	var inside := Vector3(31.5, TOP + 1.0, 30.5) * CELL
	g.player.position = home
	var walk := TapWalk.new(g)
	walk.start(inside, 1.6 * CELL, Vector3i(31, TOP, 30), Callable(), true, false, true)
	_look(walk)
	var there: Array[Vector3] = walk.trod
	_check(there.size() > 15 and TapWalk._column(there[0]) == Vector3i(31, TOP, 22), "the way there is known from its first column")
	_check(_walked(g, walk, 400), "and walked")
	var back := there.duplicate()
	back.reverse()
	walk.start(home + Vector3(0.0, 0.5, 0.0), 1.0 * CELL, Vector3i(31, TOP, 22), Callable(), true, false, true, back)
	_look(walk)
	_check(walk.trod.size() > 15 and walk.trod.size() <= there.size() + 1, "back by the same columns: %d of %d" % [walk.trod.size(), there.size()])
	_check(_walked(g, walk, 400) and g.player.position.distance_to(home) < 1.6 * CELL, "the body is back: at %s" % [g.player.position / CELL])
	# From beside the way: a search of a few columns, not of the whole of it.
	g.player.position = Vector3(26.5, TOP, 25.5) * CELL
	walk.start(inside, 1.6 * CELL, Vector3i(31, TOP, 30), Callable(), true)
	_look(walk)
	var anew: int = walk._seen.size()
	walk.start(inside, 1.6 * CELL, Vector3i(31, TOP, 30), Callable(), true, false, false, there)
	_look(walk)
	_check(walk.walking() and _near(walk.trod[-1], inside, 1.6) and walk._seen.size() < anew * 0.8,
		"from beside it the search only comes to it: %d columns, %d without it" % [walk._seen.size(), anew])
	g.player.free()


## Back from a chest by the way walked to it, from its end; not when it began elsewhere (the stick led the body off in the
## middle of it, or the first chest was full): by it the body came to that place and not to its work. Nor down a drop.
func _test_way_back() -> void:
	var g := _stone()
	var lock := WorkLock.new(g)
	lock._left_at = Vector3(20.3, TOP, 20.8) * CELL
	_check(lock._way_back().is_empty(), "nothing walked yet, no way known")
	for x in range(20, 32):
		lock._trail.append(Vector3(x + 0.5, TOP, 20.5) * CELL)
	var back := lock._way_back()
	_check(back.size() == 12 and back[0] == lock._trail[-1] and back[-1].distance_to(lock._left_at) < CELL, "back by the way walked: %s" % [back])
	lock._trail = lock._trail.slice(4)
	_check(lock._way_back().is_empty(), "one begun four cells off the work is none back to it")
	lock._left_at = lock._trail[0]
	lock._trail[-1].y -= 2.0 * CELL
	_check(lock._way_back().is_empty(), "nor is one down a drop of two cells")
	g.player.free()


static func _near(a: Vector3, b: Vector3, cells: float) -> bool:
	return (a + Vector3(0.0, 0.5, 0.0)).distance_to(b) <= cells * CELL


## A full bag goes to the nearest chest with room for what the work brought: not to a full one, one tried in vain, another
## player's on nobody's land, nor a store of another kind; what the work did not bring and the favourites stay in the bag.
func _test_chest() -> void:
	var g := _stone()
	g.placed = Placed.new()
	g.placed.world = g.world
	g.placed.read_footprints()
	g.player.position = Vector3(20.5, TOP, 20.5) * CELL
	var inv: Inventory = g.character.inventory
	inv.add("tools:stone_axe", 1)
	inv.add("resources:branch", 3)
	var lock := WorkLock.new(g)
	lock._had = {"tools:stone_axe": 1, "resources:branch": 3}
	_check(lock._chest().is_empty(), "nothing brought, nothing to carry")
	inv.add("resources:log", 4)
	_check(lock._chest().is_empty(), "no chest near")
	var stands := {}
	for x: int in [24, 28, 32, 36]:
		stands[x] = g.placed.put("tools:chest", Vector3i(x, TOP, 20))
	g.placed.put("tools:travel_box", Vector3i(22, TOP, 16))
	stands[24].items.add("resources:clay", 100000)
	_check(stands[24].items.room_for("resources:log") == 0 and lock._chest() == stands[28], "to the nearest with room, not to a box for travellers")
	lock._skip[stands[28].cell] = true
	_check(lock._chest() == stands[32], "one tried in vain is passed by")
	_check(lock._stays() == ["tools:stone_axe", "resources:branch"], "what the work did not bring stays: %s" % [lock._stays()])
	lock._over = {"resources:branch": true}
	_check(lock._stays() == ["tools:stone_axe"], "but for what lies there with no room for it")
	g.settings.liked = ["resources:log"]
	lock._over = {}
	_check(lock._chest().is_empty(), "favourites stay in the bag")
	g.player.free()


## What the last ore of a vein gave comes to the client a moment after it is dug: with the bag full it is not left lying
## (the lock ended there, one time in three), and goes to a chest.
func _test_late_fall() -> void:
	var g := _stone()
	g.placed = Placed.new()
	g.placed.world = g.world
	g.placed.read_footprints()
	g.controls.tap_walk = FollowWalk.new(g)
	var chest: Dictionary = g.placed.put("tools:chest", Vector3i(28, TOP, 20))
	var inv: Inventory = g.character.inventory
	inv.heavy = true
	inv.add("materials:tin_ore", 2)
	inv.weight_limit = inv.weight() + 0.5
	var lock := WorkLock.new(g)
	lock.on = true
	lock.kind = lock.ORE
	lock._begin_vein(Vector3i(22, TOP - 1, 20))
	g.world.add_drop("materials:tin_ore", Vector3(22.5, TOP, 20.5) * CELL, 0.0)
	lock._next_ore()
	_check(lock.on and lock._job.get("what", "") == "chest" and lock._job.cell == chest.cell,
		"ore lying where the vein was, more than the bag takes: %s, %s" % [lock._job, g.hud.said])
	inv.weight_limit = 100.0
	lock._carrying = false
	lock._next_ore()
	_check(lock._job.get("what", "") == "lying", "with room in the bag it is walked to")
	g.player.free()


## The lock shut in the middle of a jump: the body has to come back to the ground it jumped from, not to the air.
func _test_begun_in_a_jump() -> void:
	var g := _stone()
	var lock := WorkLock.new(g)
	for up: float in [0.0, 1.2]:
		g.player.position = Vector3(20.5, TOP + up, 20.5) * CELL
		g.character.position = g.player.position
		lock._begin_vein(Vector3i(22, TOP - 1, 20))
		_check(lock._top == TOP, "begun %.1f cells over the ground, back to the ground (%d)" % [up, lock._top])
	g.player.free()


## The work the lock goes on with: what the thing in the hand struck a moment ago, not what another did, else what of the
## land is before the body; none with a bow drawn or a rod out, whatever was felled before.
func _test_at_work() -> void:
	var g := _stone()
	var walks := Walks.new()
	g.controls.tap_walk = walks
	# (With their switches on the ground is a quarry, and water a rod's work: work_field_test.gd.)
	g.settings.values.work_quarry = false
	g.settings.values.work_fish = false
	var lock := WorkLock.new(g)
	_check(lock.at_work().is_empty(), "nothing before the body, nothing done: no work")
	g.actions.kind = "dig"
	_check(lock.at_work().get("kind", "") == lock.HOLD, "the ground before a shovel: dug on where the body stands")
	var felled := {"at": Vector3(22.5, TOP + 0.5, 20.5) * CELL, "stuff": Mat.LOG, "by": "tools:stone_axe", "ms": Time.get_ticks_msec()}
	g.controls.last_works = [felled] as Array[Dictionary]
	_check(lock.at_work().get("kind", "") == lock.HOLD, "a tree felled by the axe is not the shovel's work")
	g.controls.in_hand = "tools:stone_axe"
	g.actions.kind = ""
	_check(lock.at_work() == {"kind": lock.TREES, "cell": Vector3i(22, TOP, 20)}, "with the axe still in the hand it is: %s" % [lock.at_work()])
	walks.can = false
	_check(lock.at_work().is_empty(), "but not on a horse")
	walks.can = true
	for kind: String in ["shoot", "hit", "fish", "drink", "take", "board"]:
		g.actions.kind = kind
		_check(lock.at_work().is_empty(), "«%s» is no work to go on with" % kind)
	g.player.free()


## The button pulled down (TouchButton): only one that may be, by a finger going down and not aside; told once a press, at
## once when it was pulled before it was known that it may.
func _test_pulled() -> void:
	var b := TouchButton.new()
	var told := [0]
	b.pulled.connect(func() -> void: told[0] += 1)
	b._press_at(Vector2(20.0, 20.0))
	b._set_held(1)
	b._pull_to(Vector2(21.0, 20.0 + b.PULL * 1.5))
	_check(told[0] == 0 and b.pull == 0.0, "a button that may not be pulled stays as it is")
	b.pulls = true
	_check(told[0] == 1, "pulled already as it is known that it may, it tells so then")
	b._pull_to(Vector2(20.0, 20.0 + b.PULL * 2.0))
	_check(told[0] == 1, "once a press")
	b._set_held(b.NONE)
	b._press_at(Vector2(20.0, 20.0))
	b._set_held(1)
	b._pull_to(Vector2(20.0 + b.PULL, 20.0 + b.PULL * 1.2))
	_check(told[0] == 1 and b.pull < 0.3, "a finger gone aside does not pull it (%.2f)" % b.pull)
	b._pull_to(Vector2(20.0, 20.0 + b.PULL * 0.5))
	_check(is_equal_approx(b.pull, 0.5), "half the way down: %.2f" % b.pull)
	b._pull_to(Vector2(20.0, 20.0 + b.PULL))
	_check(told[0] == 2, "and all of it")
	b.free()
