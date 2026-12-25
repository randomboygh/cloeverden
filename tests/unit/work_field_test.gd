extends "res://tests/unit/work_lock_test.gd"
## The lock on the action button at the ground, at what grows on it and at water (src/client/input/work_dig.gd,
## work_field.gd), played with the game's own rules (WorldActions) and a body that walks: a quarry dug layer by layer with
## its way out left, what stands on it or lies by it left whole, a slope taken down, a hall under rock; plants picked one
## after another, a seed by the stump, a line cast again while there is bait; a switch of its own for each.

const Protocol := preload("res://src/shared/net/protocol.gd")

## The levels of earth over the stone of `_field`.
const EARTH := 3
const MEADOW := 28


## A game with the rules of the real one: the hands do at once what these let them.
class FieldGame extends LockGame:
	var clock := Clock.new()
	var wildlife = null
	var net := Asks.new()

	func _init() -> void:
		player.free()
		player = Figure.new()


## The player's figure: its swings are not drawn.
class Figure extends Node3D:
	func work(_what: String, _time: float, _at: Vector3) -> void:
		pass

	func think(_light: float) -> void:
		pass


## The player's character: what is given goes into the bag.
class Digger extends Who:
	var id := 1
	var body = null

	func line_cast() -> bool:
		return line.is_finite()


## Whether the dark is seen to (SelfCare).
class Care:
	var lights := false

	func lights_up() -> bool:
		return lights


## The choice of the tool by itself, off: what the hand holds is what there is.
class Taken:
	func on() -> bool:
		return false

	func for_cell(_cell: Vector3i, _normal := Vector3i.ZERO) -> void:
		pass


class Works extends Hands:
	var game
	var cooldown := 0.0
	var works := 0
	var work_lock = null
	var self_care := Care.new()
	var auto_tool := Taken.new()
	## The cells dug out, and those what grew on was cut, in order.
	var struck: Array[Vector3i] = []
	var cut: Array[Vector3i] = []

	func held() -> String:
		return game.character.item

	func tool_record() -> Dictionary:
		return Tools.of(held())

	func acts() -> bool:
		return true

	func steered() -> bool:
		return false

	func mode() -> Dictionary:
		return {"on": false}

	func dig_at(cell: Vector3i, normal: Vector3i) -> bool:
		var done: Dictionary = game.actions.dig_at(game.character, cell, normal)
		if done.is_empty():
			return false
		works += 1
		if game.world.get_cell(cell.x, cell.y, cell.z) == Mat.AIR:
			struck.append(cell)
		elif game.world.turf_at(cell) != null:
			cut.append(cell)
		return true


## The server: it plants what it is asked to, and answers nothing.
class Asks:
	var game
	var planted: Array = []

	func request(kind: String, args: Array) -> Asks:
		if kind == Protocol.PLANT_AT and game.actions.plant_at(game.character, args[0], args[1]):
			planted.append(args)
		return self

	func then(_done: Callable) -> void:
		pass


func run() -> void:
	_test_quarry()
	_test_left_whole()
	_test_slope()
	_test_hall()
	_test_marks()
	_test_plants()
	_test_plant_kinds()
	_test_seeds()
	_test_fishing()
	_test_switches()
	_test_nightfall()


## A flat field of earth, EARTH levels deep over stone, under the feet of TOP, with the game's own rules; `item` in the
## hand, `under` what the earth is of.
func _field(item: String, under := Mat.DIRT, side := 48) -> FieldGame:
	var g := FieldGame.new()
	g.world = WorldData.new(24, Vector2i(side, side))
	for z in side:
		for x in side:
			for y in TOP:
				g.world.set_cell(x, y, z, Mat.STONE if y < TOP - EARTH else under)
				g.world.set_natural(x, y, z, true)
	g.placed = _placed(g.world)
	g.clock.season = 1
	g.actions = WorldActions.new(g.world, g.clock, Rules.new())
	g.actions.placed = g.placed
	g.character = Digger.new()
	g.character.item = item
	g.controls = Works.new()
	g.controls.game = g
	g.net.game = g
	g.controls.tap_walk = FollowWalk.new(g)
	_stand(g, Vector3(20.5, TOP, 20.5))
	return g


## The body stands at `at`, in cells.
func _stand(g: FieldGame, at: Vector3) -> void:
	g.player.position = at * CELL
	g.character.position = g.player.position


## Plays the lock and the body it leads for `frames` of a phone (30 a second), till it opens. What the work leaves near the
## body is taken, as by the pickup.
func _play(g: FieldGame, lock: WorkLock, frames: int) -> void:
	var walk = g.controls.tap_walk
	var body = PlayerScript.new()
	body.body.world = g.world
	body.body.on_ground = true
	body.position = g.player.position
	for i in frames:
		if not lock.on:
			break
		g.player.position = body.position
		g.character.position = body.position
		_take_near(g)
		lock.step(true, 1.0 / 30.0)
		body.body.move_input = walk.move(1.0 / 30.0)
		body.step(1.0 / 30.0, walk.jump())
	g.player.position = body.position
	body.free()


func _take_near(g: FieldGame) -> void:
	var at: Vector3 = g.player.position
	var home := WorldData.chunk_key(floori(at.x / CELL), floori(at.z / CELL))
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var key := home + Vector2i(dx, dz)
			for i in range(g.world.drops_at(key).size() - 1, -1, -1):
				if g.world.drops_at(key)[i][1].distance_to(at) < 1.2:
					g.world.take_drop(key, i)


## The levels of cells `dug` as they went, [level, cells] each.
static func _levels(dug: Array[Vector3i]) -> Array:
	var out := []
	for c in dug:
		if out.is_empty() or out[-1][0] != c.y:
			out.append([c.y, 0])
		out[-1][1] += 1
	return out


## A quarry in a flat field: every layer whole before the next is begun, down to the rock a shovel does not dig, and the
## body climbs out of the pit by the steps left in it.
func _test_quarry() -> void:
	var g := _field("tools:stone_shovel")
	var lock := WorkLock.new(g)
	_check(lock.shut() and lock.kind == lock.QUARRY, "earth before a shovel: a quarry (%s)" % lock.kind)
	var side: int = 2 * lock.HALF + 1
	_check(lock.site == Rect2i(20 - lock.HALF, 19 - lock.HALF, side, side), "round the cell before the body: %s" % lock.site)
	_play(g, lock, 6000)
	var dug := _levels(g.controls.struck)
	_check(dug.size() == EARTH and dug[0] == [TOP - 1, side * side] and dug[1][0] == TOP - 2 and dug[2][0] == TOP - 3,
		"each layer whole before the next, down to the rock a shovel does not dig: %s" % [dug])
	_check(g.hud.said == ["[lock_quarry_done]"] and lock.count == g.controls.struck.size(), "then it is done: %s" % [g.hud.said])
	var left := 0
	for i in dug.size():
		left += side * side - dug[i][1]
		_check(side * side - dug[i][1] == i, "with a step more left in each layer: %d in the one %d down" % [side * side - dug[i][1], i + 1])
	var at: Vector3 = g.player.position / CELL
	_check(at.y > TOP - 1.0 and not Rect2(lock.site).has_point(Vector2(at.x, at.z)) or at.y > TOP - 0.95, "by them the body came out of the pit: at %s" % at)
	g.player.free()


## What stands on the ground of a quarry is not dug under, no water is let into it, no cave opened, no built cell taken and
## nothing of another's land.
func _test_left_whole() -> void:
	var g := _field("tools:stone_shovel")
	var w := g.world
	g.placed.put("tools:chest", Vector3i(23, TOP, 22))
	w.add_bush(Vector3i(18, TOP, 22), Bushes.first(false))
	for z in range(17, 20):
		w.set_cell(26, TOP - 1, z, Mat.WATER)
	w.set_cell(17, TOP - 2, 17, Mat.AIR)
	w.set_natural(16, TOP - 1, 21, false)
	g.actions.territory = _held(2, Vector2i(18, 14), Vector2i(19, 15))
	_check(not g.actions.territory.claim_at(Vector3i(18, TOP - 1, 15)).is_empty(), "a corner of it is another's")
	var lock := WorkLock.new(g)
	_check(lock.at_work().kind == lock.HOLD, "a bush in reach is what the button is at")
	g.controls.last_works = [{"at": Vector3(20.5, TOP - 0.5, 19.5) * CELL, "stuff": Mat.DIRT, "by": g.character.item, "ms": Time.get_ticks_msec()}] as Array[Dictionary]
	_check(lock.shut() and lock.kind == lock.QUARRY, "but for the earth dug a moment ago: a quarry among all that")
	_play(g, lock, 6000)
	var dug: Array[Vector3i] = g.controls.struck
	_check(not lock.on and dug.size() > 250, "it is dug to the end: %d cells" % dug.size())
	var top := dug.filter(func(c: Vector3i) -> bool: return c.y == TOP - 1)
	for left: Array in [["a chest", Vector3i(23, TOP - 1, 22)], ["a bush", Vector3i(18, TOP - 1, 22)], ["water beside it", Vector3i(25, TOP - 1, 18)],
			["a hollow", Vector3i(17, TOP - 1, 17)], ["a built cell", Vector3i(16, TOP - 1, 21)], ["another's land", Vector3i(18, TOP - 1, 15)]]:
		_check(not top.has(left[1]), "%s: its ground stays" % left[0])
	_check(w.get_cell(24, TOP - 1, 18) == Mat.AIR and w.get_cell(26, TOP - 1, 18) == Mat.WATER, "the pond stays in its bed")
	g.player.free()


## Begun in a slope before the feet, all that stands over their level is taken off, from the top down, and nothing under it.
func _test_slope() -> void:
	var g := _field("tools:stone_shovel")
	var w := g.world
	for z in 48:
		for x in range(21, 48):
			for y in range(TOP, TOP + mini(x - 20, 4)):
				w.set_cell(x, y, z, Mat.DIRT)
				w.set_natural(x, y, z, true)
	g.character.facing = Vector2i(1, 0)
	var lock := WorkLock.new(g)
	_check(lock.shut() and lock.kind == lock.QUARRY, "a slope before a shovel: a quarry")
	var site := lock.site
	_play(g, lock, 6000)
	var dug := _levels(g.controls.struck)
	_check(dug.size() == 4 and dug[0][0] == TOP + 3 and dug[-1][0] == TOP, "from its top down to the feet: %s" % [dug])
	var level := true
	for x in range(site.position.x, site.end.x):
		for z in range(site.position.y, site.end.y):
			level = level and w.surface_y(x, z) == TOP
	_check(level and not lock.on, "the ground is even there: %s" % [g.hud.said])
	g.player.free()


## Begun in a rock face, under what stands over it, a hall as high as a body needs is dug into the rock.
func _test_hall() -> void:
	var g := _field("tools:stone_pickaxe", Mat.STONE)
	var w := g.world
	for z in 48:
		for x in range(21, 48):
			for y in range(TOP, TOP + 12):
				w.set_cell(x, y, z, Mat.STONE)
				w.set_natural(x, y, z, true)
	g.character.facing = Vector2i(1, 0)
	var lock := WorkLock.new(g)
	_check(lock.shut() and lock.kind == lock.QUARRY and lock._hall, "a rock before a pickaxe: a hall")
	var site := lock.site
	_play(g, lock, 9000)
	var open := 0
	var whole := true
	for x in range(21, site.end.x):
		for z in range(site.position.y, site.end.y):
			for y in lock.HALL:
				open += int(w.get_cell(x, TOP + y, z) == Mat.AIR)
			whole = whole and w.get_cell(x, TOP + lock.HALL, z) == Mat.STONE and w.get_cell(x, TOP - 1, z) == Mat.STONE
	_check(open == (site.end.x - 21) * site.size.y * lock.HALL and whole, "%d cells of rock, its floor and its roof whole" % open)
	g.player.free()


## The edge of the quarry is marked while the finger pulls the lock down on it and while the lock digs it, not before.
func _test_marks() -> void:
	var g := _field("tools:stone_shovel")
	var lock := WorkLock.new(g)
	_check(lock.offers() and lock.marks().is_empty(), "the button held marks nothing yet")
	g.hud.action_button.pull = 0.4
	var marks := lock.marks()
	var side: int = 2 * lock.HALF + 1
	_check(marks.size() == 4 * side and marks.all(func(m: Array) -> bool: return m[0].y == TOP - 1 and not lock.site.has_point(Vector2i(m[0].x, m[0].z))),
		"pulled, the ground round it is marked: %d" % marks.size())
	_check(marks.all(func(m: Array) -> bool: return lock.site.has_point(Vector2i(m[0].x, m[0].z) + m[1])), "each mark is turned to it")
	var site := lock.site
	# (The body dug one cell more before the finger came all the way down.)
	g.world.set_cell(20, TOP - 1, 19, Mat.AIR)
	_check(lock.shut() and lock.site == site, "it is laid where it was seen: %s" % lock.site)
	g.hud.action_button.pull = 0.0
	_check(lock.marks().size() == 4 * side, "and marked while it is dug")
	lock.open()
	lock.let_go()
	_check(lock.marks().is_empty(), "the lock opened, no more")
	lock.hold_rim(true)
	_check(lock.marks().size() == 4 * side and not lock.site.has_area(), "held for the benchmark, it shows with no quarry dug")
	lock.hold_rim(false)
	_check(lock.marks().is_empty(), "and goes")
	g.player.free()


## A meadow of MEADOW cells a side under the feet of TOP, the season's flowers and grass on it.
func _meadow(item: String) -> FieldGame:
	var g := _field(item, Mat.DIRT, MEADOW)
	for z in MEADOW:
		for x in MEADOW:
			g.world.set_cell(x, TOP - 1, z, Mat.GRASS)
	for key: Vector2i in g.world.chunks:
		g.world.chunks[key].biome.fill(Biomes.index("biomes:meadow"))
	return g


## The ground of `g` plant `id` stands on now, in its season.
func _growing(g: FieldGame, id: String) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for z in MEADOW:
		for x in MEADOW:
			var c := Vector3i(x, TOP - 1, z)
			if g.world.turf_at(c) == null and g.actions.in_season(Grass.plants_on(g.world, x, c.y, z), c).has(id):
				out.append(c)
	return out


## A plant picked, the nearest like it is next, till none is left near; low grass and other plants are left.
func _test_plants() -> void:
	var g := _meadow("")
	var flowers := _growing(g, Plants.FLOWERS)
	_check(flowers.size() > 8, "flowers grow in the meadow: %d" % flowers.size())
	var first := flowers[flowers.size() / 2]
	_stand(g, Vector3(first) + Vector3(0.5, 1.0, 1.5))
	g.controls.dig_at(first, Vector3i.UP)
	g.controls.last_works = [_cut_at(first, "")] as Array[Dictionary]
	var lock := WorkLock.new(g)
	_check(lock.shut() and lock.kind == lock.PLANTS and lock._plant == Plants.FLOWERS, "flowers are picked on: %s, %s" % [lock.kind, lock._plant])
	_play(g, lock, 6000)
	var cut: Array[Vector3i] = g.controls.cut
	var way := 0.0
	for i in range(1, cut.size()):
		way += Vector3(cut[i]).distance_to(cut[i - 1])
	_check(_growing(g, Plants.FLOWERS).is_empty() and g.hud.said == ["[lock_no_plants]"], "to the last one: %s" % [g.hud.said])
	_check(cut.all(func(c: Vector3i) -> bool: return flowers.has(c)), "and nothing else is cut")
	_check(way / cut.size() < 4.0, "the nearest next: %.1f cells from one to another" % (way / cut.size()))
	g.player.free()


## What the hands told of as thing `by` cut what grew on ground `c` (Controls.last_works).
func _cut_at(c: Vector3i, by: String) -> Dictionary:
	return {"at": (Vector3(c) + Vector3(0.5, 1.0, 0.5)) * CELL, "stuff": Mat.GRASS, "by": by, "ms": Time.get_ticks_msec()}


## Which of the plants of a cell is the one gathered: for the hand what is picked, for a scythe the tall grass; what is
## like it gives the same; and the rings round the body come to every column once.
func _test_plant_kinds() -> void:
	var g := _meadow("")
	var lock := WorkLock.new(g)
	var c := Vector3i(8, TOP - 1, 8)
	var both := [Plants.TALL, Plants.FLOWERS]
	_check(lock._plant_of(c, both) == Plants.FLOWERS and lock._plant_of(c, [Plants.TUFT]) == "", "a hand is at the flowers, never at low grass")
	g.character.item = "tools:stone_scythe"
	_check(lock._plant_of(c, both) == Plants.TALL, "a scythe at the tall grass: %s" % lock._plant_of(c, both))
	lock._begin_plants("plants:porcini")
	_check(lock._like_it("plants:porcini") and not lock._like_it(Plants.FLOWERS) and not lock._like_it(Plants.TUFT), "like a mushroom is that mushroom")
	var seen := {}
	for ring in 4:
		for at in maxi(1, 8 * ring):
			seen[lock.ring_col(ring, at)] = true
	_check(seen.size() == 49, "the rings are whole: %d columns of 49" % seen.size())
	g.player.free()


## A tree felled, a seed of the bag is planted by its stump, one of its own kind before another, and never one of the
## favourites; with the switch off none.
func _test_seeds() -> void:
	var oak := Trees.index("plants:oak")
	for case: Array in [["its own seed", ["plants:pine_cone", "plants:acorn"], [], true, "plants:acorn"], ["another's", ["plants:pine_cone"], [], true, "plants:pine_cone"],
			["a favourite", ["plants:acorn"], ["plants:acorn"], true, ""], ["the switch off", ["plants:acorn"], [], false, ""]]:
		var g := _field("tools:stone_axe")
		for id: String in case[1]:
			g.character.inventory.add(id, 2)
		g.settings.liked = case[2]
		g.settings.values.work_seeds = case[3]
		Growth.place(g.world, 25, TOP, 21, oak, 0.7)
		_stand(g, Vector3(23.5, TOP, 21.5))
		g.character.facing = Vector2i(1, 0)
		var lock := WorkLock.new(g)
		_check(lock.shut() and lock.kind == lock.TREES, "%s: a tree before an axe: %s" % [case[0], lock.kind])
		_play(g, lock, 1500)
		_check(lock.count == 1 and g.hud.said == ["[lock_no_trees]"], "it is felled, and there is no other: %s" % [g.hud.said])
		_check(g.net.planted.map(func(p: Array) -> String: return p[0]) == ([] if case[4] == "" else [case[4]]), "%s: planted %s" % [case[0], g.net.planted])
		_check(g.net.planted.all(func(p: Array) -> bool: return Vector2(p[1].x - 25, p[1].z - 21).length() <= lock.SEED_FAR), "by the stump")
		g.player.free()


## Hands with a rod: a line lies where it is cast, a pull brings out what bites, and the bait goes with it.
class Angling extends Works:
	const FISH := "animals:perch"
	const BAIT := "tools:bait"
	var casts: Array[Vector3] = []

	func act_in_front() -> void:
		var who = game.character
		if not who.line_cast():
			_cast(who.position + Vector3(0.0, 0.0, -4.0) * CELL)
			return
		who.line = Vector3.INF
		if who.bite:
			who.bite = false
			who.inventory.remove(BAIT, 1)
			who.inventory.add(FISH, 1)
			work_lock.caught(FISH)

	func dig_at(cell: Vector3i, _normal: Vector3i) -> bool:
		_cast((Vector3(cell) + Vector3(0.5, 0.9, 0.5)) * CELL)
		return true

	func _cast(at: Vector3) -> void:
		casts.append(at)
		game.character.line = at


## A pond before the body, the rod in its hand and `bait` of bait in its bag.
func _pond(bait: int) -> FieldGame:
	var g := _field("tools:fishing_rod", Mat.DIRT, 32)
	for z in range(10, 18):
		for x in range(12, 28):
			g.world.set_cell(x, TOP - 1, z, Mat.WATER)
	var hands := Angling.new()
	hands.game = g
	hands.tap_walk = g.controls.tap_walk
	g.controls = hands
	g.character.inventory.add(Angling.BAIT, bait)
	hands.work_lock = WorkLock.new(g)
	return g


## The line is cast again to where it was after each fish, a bite felt first, while there is bait.
func _test_fishing() -> void:
	var g := _pond(3)
	var lock: WorkLock = g.controls.work_lock
	_check(lock.shut() and lock.kind == lock.FISH, "a rod before water: fishing (%s)" % lock.kind)
	for i in 400:
		if not lock.on:
			break
		lock.step(true, 0.05)
		# (The first cast by hand lay a cell aside: the next ones go there.)
		if g.controls.casts.size() == 1 and g.character.line_cast():
			g.character.line = Vector3(18.5, TOP, 15.5) * CELL
		if i % 10 == 9:
			g.character.bite = g.character.line_cast()
	var casts: Array[Vector3] = g.controls.casts
	_check(lock.count == 3 and g.character.inventory.count(Angling.FISH) == 3, "three baits, three fish: %d" % lock.count)
	_check(casts.size() == 3 and casts.slice(1).all(func(at: Vector3) -> bool: return Vector3i((at / CELL).floor()) == Vector3i(18, TOP, 15)),
		"cast again to where the float lay: %s" % [casts.map(func(at: Vector3) -> Vector3: return at / CELL)])
	_check(g.hud.said == ["[lock_no_bait]"], "with no bait left it ends: %s" % [g.hud.said])
	g.player.free()
	# With nothing that bites it is given up; with a full bag the fish go to a chest, or it ends.
	g = _pond(1)
	lock = g.controls.work_lock
	lock.shut()
	for i in 400:
		lock.step(true, 1.0)
	_check(not lock.on and g.controls.casts.size() == lock.CASTS and g.hud.said == ["[lock_no_bites]"], "no bites: %d casts, %s" % [g.controls.casts.size(), g.hud.said])
	g.player.free()
	g = _pond(9)
	lock = g.controls.work_lock
	lock.shut()
	g.character.inventory.weight_limit = g.character.inventory.weight() + Items.get_item(Angling.FISH).weight * 0.5
	g.character.inventory.heavy = true
	for i in 100:
		lock.step(true, 0.05)
		g.character.bite = g.character.line_cast()
	_check(not lock.on and lock.count == 1 and g.hud.said == ["[lock_bag_full]"], "a bag that takes no more: %s, %d" % [g.hud.said, lock.count])
	g.player.free()


## Each work has a switch of its own: off, the lock holds the button down where the body stands, and one turned off
## meanwhile opens it.
func _test_switches() -> void:
	var g := _field("tools:stone_shovel", Mat.DIRT, 32)
	var lock := WorkLock.new(g)
	_check(lock.at_work().kind == lock.QUARRY, "earth before a shovel: a quarry")
	g.settings.values.work_quarry = false
	_check(lock.at_work().kind == lock.HOLD and lock.shut() and lock.kind == lock.HOLD, "its switch off: dug on in place")
	lock.open()
	g.settings.values.work_quarry = true
	_check(lock.shut() and lock.kind == lock.QUARRY, "on again")
	lock.step(true, 0.05)
	g.settings.values.work_quarry = false
	lock.step(true, 0.05)
	_check(not lock.on, "turned off meanwhile, it opens")
	g.settings.values.work_lock = false
	_check(not lock.shut(), "and with the lock's own off there is none")
	g.player.free()
	g = _pond(1)
	g.settings.values.work_fish = false
	_check(g.controls.work_lock.at_work().is_empty(), "nor for a rod with its switch off")
	g.player.free()


## Nightfall ends the work, but for a body that sees to a light of its own.
func _test_nightfall() -> void:
	for lights: bool in [false, true]:
		var g := _field("tools:stone_shovel", Mat.DIRT, 32)
		g.controls.self_care.lights = lights
		g.clock.time_of_day = 0.5
		var lock := WorkLock.new(g)
		_check(lock.shut() and g.clock.daylight() > 0.9, "begun by day")
		lock.step(true, 0.5)
		g.clock.time_of_day = 0.99
		lock.step(true, 0.5)
		_check(g.clock.daylight() < 0.1 and lock.on == lights and g.hud.said == ([] if lights else ["[walk_stopped_night]"]),
			"night falls, %s: %s" % ["with a light to take it goes on" if lights else "with none it ends", g.hud.said])
		g.player.free()
