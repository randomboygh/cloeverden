extends "res://tests/unit/test_case.gd"
## Diving: a swimmer goes down to the bed, follows it, rises along a wall under the water and comes up; not where it is
## shallow, in a swimming vest or under the ice; the breath goes and comes back, and with none left the diver is hurt; the
## server's body dives where the client's is told; what lies on the bed is taken by a diver alone; a fish is struck deep down;
## the bubbles let out stay where they were and melt at the surface.

const Fishing := preload("res://src/shared/game/hands/fishing.gd")
const ServerPlayer := preload("res://src/server/player.gd")
const DiveBubbles := preload("res://src/client/view/camera/dive_bubbles.gd")
const CELL := WorldData.CELL
## The water's top level and the levels of its bed: a pool from x 4 on, a shallow end and a step up in the deep.
const TOP := 9
const DEEP := 2
const SHALLOW := 8
const STEP := 5
const MID := Vector3(16.5, 9.1, 16.5)
const FRAME := 1.0 / 60.0


class Diver extends Who:
	var body
	var skills := preload("res://src/shared/game/player/skill_set.gd").new()


func run() -> void:
	_test_down_and_up()
	_test_hanging()
	_test_buttons()
	_test_over_a_step()
	_test_no_dive()
	_test_breath()
	_test_server()
	_test_bed()
	_test_fish()
	_test_bubbles()


## A pool: 7 cells deep to x 24, there a ledge 4 cells deep, a shallow end one cell deep from x 32; `sea` its water the sea's.
func _pool(sea := false) -> WorldData:
	var w := WorldData.new(24, Vector2i(48, 32))
	w.sea_level = TOP if sea else 0
	for z in 32:
		for x in 48:
			var bed := TOP if x < 4 else DEEP if x < 24 else STEP if x < 32 else SHALLOW
			for y in bed + 1:
				w.set_cell(x, y, z, Mat.BEACH if y > 0 else Mat.STONE)
			for y in range(bed + 1, TOP + 1):
				w.set_cell(x, y, z, Mat.WATER)
				if sea:
					var c: WorldData.Chunk = w.chunk_at(x, z)
					c.natural[y * WorldData.LAYER + WorldData.col_of(x, z)] |= WorldData.SEA_WATER
	return w


func _body(w: WorldData) -> Body:
	var b := Body.new()
	b.world = w
	return b


## `b` stepped from `at` (cells) for `secs` seconds; where it is then, in cells.
func _go(b: Body, at: Vector3, secs: float) -> Vector3:
	var p := at * CELL
	for i in roundi(secs / FRAME):
		p = b.step(p, FRAME, false)
	return p / CELL


func _test_down_and_up() -> void:
	var b := _body(_pool())
	var p := _go(b, MID, 1.0)
	_check(b.swimming and not b.under() and b.can_dive(p * CELL), "a swimmer floats and may dive (%s)" % p)
	b.dives = true
	p = _go(b, p, 1.0)
	_check(b.under() and p.y < MID.y - 1.5, "it goes down at once (%s)" % p)
	p = _go(b, p, 4.0)
	_check(absf(p.y - (DEEP + 1.0 + Body.HOVER)) < 0.05 and b.dives, "it keeps right over the bed (%s)" % p)
	b.move_input = Vector2(0.0, 1.0)
	var q := _go(b, p, 1.0)
	_check(q.z > p.z + 1.0 and absf(q.y - p.y) < 0.1, "it swims along the bed (%s)" % q)
	b.move_input = Vector2.ZERO
	b.dives = false
	p = _go(b, q, 3.0)
	_check(b.swimming and not b.under() and p.y > TOP - 0.5, "it comes up again (%s)" % p)


## Going down no more (`sinks` 0) it hangs at that depth, and goes up over a wall it swims against there too.
func _test_hanging() -> void:
	var b := _body(_pool())
	var p := _go(b, MID, 1.0)
	b.dives = true
	p = _go(b, p, 1.0)
	b.sinks = 0.0
	var q := _go(b, p, 2.0)
	_check(b.under() and b.dives and is_equal_approx(p.y, q.y), "let go, it hangs where it is (%s, %s)" % [p, q])
	b.move_input = Vector2(-1.0, 0.0)
	q = _go(b, q, 8.0)
	b.move_input = Vector2.ZERO
	q = _go(b, q, 1.0)
	_check(not b.dives and not b.under(), "come up along a bank, it dives no more (%s)" % q)


## The swimmer's buttons as Controls.dive takes them, without the keys of the machine.
func _test_buttons() -> void:
	var c := _Buttons.new(_Swim.new())
	var b := _body(_pool())
	c.game.player.body = b
	var me: Dictionary = {"at": _go(b, MID, 1.0)}
	var hold := func(secs: float) -> void:
		for i in roundi(secs / FRAME):
			c.game.player.position = me.at * CELL
			var leaps: bool = c.dive(c.jump_held, true)
			me.at = b.step(me.at * CELL, FRAME, leaps) / CELL
			me.leapt = me.get("leapt", false) or b.jumped
	var top: float = me.at.y
	c.jump_held = true
	hold.call(0.5)
	_check(is_equal_approx(me.at.y, top) and not b.dives, "at the surface the jump does nothing")
	c.jump_held = false
	c.down_held = true
	hold.call(1.0)
	c.down_held = false
	var low: float = me.at.y
	hold.call(1.0)
	_check(low < top - 1.5 and is_equal_approx(me.at.y, low), "held, down; let go, it hangs there (%s, %s)" % [low, me.at.y])
	c.jump_held = true
	hold.call(0.2)
	c.jump_held = false
	var mid: float = me.at.y
	hold.call(1.0)
	_check(mid > low + 0.4 and b.under() and is_equal_approx(me.at.y, mid), "up a little, and it hangs again (%s, %s)" % [mid, me.at.y])
	b.air_jumps = true
	c.jump_held = true
	hold.call(2.0)
	_check(is_equal_approx(me.at.y, top) and not me.leapt, "the press that brought it up does not leap (%s)" % me.at.y)
	c.jump_held = false
	hold.call(0.1)
	for i in 3:
		c.jump_held = true
		hold.call(0.1)
		c.jump_held = false
		hold.call(0.05)
	_check(me.leapt and me.at.y > top + 1.5, "with jumps in the air it leaps out of the water, press after press (%s)" % me.at.y)


class _Swim:
	var player := {"body": null, "position": Vector3.ZERO}
	var character := {"riding": "", "steed": 0}


class _Buttons extends "res://src/client/input/controls_acts.gd":
	func _init(g) -> void:
		game = g

	func swims() -> bool:
		return game.player.body.swimming

	func _typing() -> bool:
		return true


func _test_over_a_step() -> void:
	var b := _body(_pool())
	var p := _go(b, MID, 1.0)
	b.dives = true
	p = _go(b, p, 4.0)
	b.move_input = Vector2(1.0, 0.0)
	p = _go(b, p, 3.8)
	_check(p.x > 25.0 and p.y > STEP + 0.9 and b.under(), "it rises along a wall under the water and goes on over it (%s)" % p)
	p = _go(b, p, 9.0)
	_check(p.x > 32.0 and not b.dives and not b.under(), "in the shallow end it dives no more (%s)" % p)
	b.dives = true
	b.move_input = Vector2(-1.0, 0.0)
	p = _go(b, Vector3(6.0, 6.0, 16.5), 4.0)
	_check(p.x > 4.0 and p.y < TOP + 1.0, "a bank is not climbed from under the water (%s)" % p)


func _test_no_dive() -> void:
	var w := _pool()
	var b := _body(w)
	var p := _go(b, Vector3(36.5, 9.1, 16.5), 1.0)
	_check(not b.can_dive(p * CELL), "no dive where it is a cell deep")
	b = _body(w)
	b.floats_up = Body.BUOYED
	p = _go(b, MID, 1.0)
	_check(not b.can_dive(p * CELL), "a swimming vest holds one up")
	b.dives = true
	p = _go(b, p, 2.0)
	_check(not b.under() and not b.dives, "asked all the same, it does not go down")


func _test_breath() -> void:
	var v := Vitals.new()
	v.step(10.0, 0.0, true, 0.0, 0.0, true)
	_check(is_equal_approx(v.air, Vitals.AIR - 10.0) and v.stamina == Vitals.MAX, "under the water the breath goes, not the strength")
	v.step(2.0, 0.0, true)
	_check(v.air > Vitals.AIR - 10.0 and v.stamina < Vitals.MAX, "with the head out it comes back")
	v.air = 0.5
	v.step(1.0, 0.0, true, 0.0, 0.0, true)
	var hurt := v.health
	_check(v.air == 0.0 and hurt < Vitals.MAX and v.hurt_by == "water", "with none left the diver is hurt")
	v.fatigue = false
	v.step(1.0, 0.0, true, 0.0, 0.0, true)
	_check(v.health >= hurt, "nobody drowns with tiring switched off")


func _test_server() -> void:
	var w := _pool()
	var p := ServerPlayer.new()
	p.body.world = w
	p.check_moves = true
	var mine := _body(w)
	var at := _go(mine, MID, 1.0) * CELL
	p.at = at
	mine.dives = true
	mine.move_input = Vector2(0.0, 0.5)
	var hung := 0.0
	for i in 400:
		mine.sinks = 0.0 if i > 60 and i < 120 else 1.0
		if i == 270:
			mine.dives = false
		at = mine.step(at, FRAME, false)
		p._claim_at = Time.get_ticks_msec() / 1000.0 - FRAME
		p.take_input([at, Vector3i((at / CELL).floor()), Vector2i(0, 1), ["", ""], 0, 0, true, mine.swimming, false, false,
			Vector3.INF, Vector2(1.0, 0.0), Vector2(8.0, 5.0), false, "", 0.0, 0, Vector3.INF, 0.5])
		if i == 119:
			hung = p.at.distance_to(at)
			_check(at.y / CELL > DEEP + 2.0 and hung < 0.1 and absf(p._sim.y - at.y) < 0.1, "the server's body hangs where the client's does (%s, %s)" % [p._sim / CELL, at / CELL])
		if i == 260:
			_check(p.body.under() and p.at.distance_to(at) < 0.3, "the server's body is down where the client's is (%s, %s)" % [p.at, at])
	_check(p.refused_moves == 0 and not p.body.under(), "every claim of a dive is taken, and it is up again after (%d, %s, %s)" % [p.refused_moves, p.at / CELL, p._sim / CELL])


func _test_bed() -> void:
	var w := _pool(true)
	var actions := WorldActions.new(w, {"season": 2, "day": 0}, Rules.new())
	var found := {}
	var spot := Vector3i.ZERO
	for z in range(4, 28):
		for x in range(6, 22):
			for id: String in WorldActions.Grass.on_bed(w, x, TOP, z):
				found[id] = true
				spot = Vector3i(x, TOP, z)
	_check(not found.is_empty(), "things lie on the bed of the sea (%s)" % [found.keys()])
	if found.is_empty():
		return
	_check(WorldActions.Grass.floating(w, spot.x, TOP, spot.z).is_empty(), "they are not reached from the surface")
	var who := Diver.new()
	who.body = _body(w)
	who.position = (Vector3(spot) + Vector3(0.5, 0.0, 0.5)) * CELL
	for i in 240:
		who.body.dives = i > 20
		who.position = who.body.step(who.position, FRAME, false)
	_check(actions.front_kind(who) == "gather", "a diver over them is offered to gather")
	var had := who.inventory.carried()
	actions.act_in_front(who, 60)
	_check(who.inventory.carried() > had, "the bag is heavier")
	# Lakes have their own, and none of the sea's.
	var lake := _pool()
	var kinds := {}
	for z in range(4, 28):
		for x in range(6, 22):
			for id: String in WorldActions.Grass.on_bed(lake, x, TOP, z):
				kinds[id] = true
	_check(kinds.keys() == ["animals:mussel_bed"], "a lake has mussels on its bed (%s)" % [kinds.keys()])


func _test_fish() -> void:
	var w := _pool()
	var life := Wildlife.new()
	life.world = w
	var a := life._add("animals:roach", Vector3(16.5, 6.0, 16.5) * CELL)
	a.lift = 0.0
	_check(not Fishing.leister_takes(a, w, (TOP + 0.1) * CELL), "a fish in deep water is out of a swimmer's reach")
	_check(Fishing.leister_takes(a, w, 4.0 * CELL), "one who dived strikes it")


## A diver lets bubbles out and swims away: they go up over the place they were let out at, no higher than the surface, and
## are all gone a while after the diver came up; none come without air.
func _test_bubbles() -> void:
	var bubbles := DiveBubbles.new()
	var mouth := Vector3(8.0, 1.0, 8.0)
	var top := 4.0
	for i in 90:
		bubbles.step(FRAME, true, mouth, top, 1.0)
	_check(bubbles.all.size() > 0, "a breath lets bubbles out")
	var first: Dictionary = bubbles.all[0]
	var was: Vector3 = first.at
	for i in 60:
		bubbles.step(FRAME, true, mouth + Vector3(5.0, 0.0, 0.0), top, 1.0)
	_check(first.at.y > was.y and first.at.x == was.x and first.at.z == was.z, "a bubble goes up from where it was let out")
	_check(absf(bubbles.spot(first).x - was.x) <= 2.0 * DiveBubbles.SWAY, "it only sways a little aside")
	var high := -INF
	for i in 900:
		bubbles.step(FRAME, false, mouth, top, 1.0)
		for b in bubbles.all:
			high = maxf(high, b.at.y)
	_check(high <= top, "no bubble rises over the surface")
	_check(bubbles.all.is_empty(), "the bubbles left behind melt away")
	for i in 300:
		bubbles.step(FRAME, true, mouth, top, 0.0)
	_check(bubbles.all.is_empty(), "no bubbles without air")
	bubbles.free()
