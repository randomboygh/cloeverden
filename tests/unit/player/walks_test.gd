extends "res://tests/unit/test_case.gd"
## The ways the body walks by itself (WayFinder, TapWalk, MarkerWalk), walked by a real body: at any slant and not from
## column to column, over a ditch by a leap, farther round where no way is near, out of the water where there is none.

const TapWalk := preload("res://src/client/input/pilot/tap_walk.gd")
const MarkerWalk := preload("res://src/client/input/pilot/marker_walk.gd")

const CELL := WorldData.CELL
## The level the feet stand at on the test's ground.
const TOP := 6


class Who extends Node3D:
	var body

	func think(_light: float) -> void:
		pass


class Walker:
	var vessel := 0
	var riding := ""
	var breath := true
	var vitals := {"health": 100.0}

	func is_dead() -> bool:
		return false

	func can_jump() -> bool:
		return breath


class Cursor:
	func show_cells(_cells: Array, _frame: bool, _tops := false) -> void:
		pass


class Hud:
	var said := []

	func toast(text: String) -> void:
		said.append(text)


class View:
	var first_person := false


class Net:
	func request(_what: String, _values: Array) -> void:
		pass


class Game:
	var world: WorldData
	var player := Who.new()
	var character := Walker.new()
	var cursor := Cursor.new()
	var hud := Hud.new()
	var view := View.new()
	var net := Net.new()
	var wildlife = null


func run() -> void:
	_test_slant()
	_test_leaps()
	_test_no_leap()
	_test_wider()
	_test_safety()
	_test_from_water()
	_test_out_first()
	_test_legs()


## The time of a frame for the search, µs: enough for the ways here whatever else the machine does; and a slow phone's.
const FAST := 60000
const SLOW := 300


## Level ground of `size` columns a side with the player at column (`x`, `z`).
func _game(size: int, x: float, z: float) -> Game:
	var g := Game.new()
	g.world = WorldData.new(24, Vector2i(size, size))
	for cz in size:
		for cx in size:
			for y in TOP:
				g.world.set_cell(cx, y, cz, Mat.STONE)
	g.player.body = Body.new()
	g.player.body.world = g.world
	g.player.body.on_ground = true
	g.player.position = Vector3(x, TOP, z) * CELL
	return g


## Lets `walk` walk the body to its end, `most` seconds at most: {"at": where it ends (cells), "way": how far it went, "turn":
## how much it turned in all (degrees), "jumps", "high" and "low": how high and low its feet came, "secs"}.
func _walk(g: Game, walk, most := 60.0, frame := 1.0 / 60.0, search := FAST) -> Dictionary:
	walk.frame_usec = search
	var body: Body = g.player.body
	var out := {"way": 0.0, "turn": 0.0, "jumps": 0, "high": -INF, "low": INF, "secs": 0.0}
	var last := Vector2.ZERO
	while (walk.walking() or walk.has_method("walking_far") and walk.walking_far()) and out.secs < most:
		var dir: Vector2 = walk.move(frame)
		var jump: bool = walk.jump()
		out.jumps += int(jump and body.on_ground)
		body.move_input = dir
		var was: Vector3 = g.player.position
		g.player.position = body.step(was, frame, jump)
		out.way += TapWalk._flat(was, g.player.position) / CELL
		out.high = maxf(out.high, g.player.position.y / CELL)
		out.low = minf(out.low, g.player.position.y / CELL)
		out.secs += frame
		if dir.length() > 0.2:
			out.turn += absf(rad_to_deg(last.angle_to(dir))) if last != Vector2.ZERO else 0.0
			last = dir
	out["at"] = g.player.position / CELL
	return out


func _dig(g: Game, from: Vector3i, to: Vector3i, m := Mat.AIR) -> void:
	for z in range(from.z, to.z + 1):
		for y in range(from.y, to.y + 1):
			for x in range(from.x, to.x + 1):
				g.world.set_cell(x, y, z, m)


func _start(g: Game, walk, x: int, z: int) -> Array:
	var done := []
	walk.start(Vector3(x + 0.5, TOP, z + 0.5) * CELL, 0.6, Vector3i(x, TOP - 1, z), func() -> void: done.append("there"))
	return done


## Over open ground the body walks one straight line, whatever way it goes, while the way is still looked for too (a slow
## phone walked a stair of columns till then); round a wall, a few.
func _test_slant() -> void:
	for case in [[Vector2i(40, 20), FAST], [Vector2i(36, 33), FAST], [Vector2i(17, 41), FAST], [Vector2i(40, 20), SLOW], [Vector2i(17, 41), SLOW]]:
		var to: Vector2i = case[0]
		var g := _game(48, 6.5, 6.5)
		var walk := TapWalk.new(g)
		walk.frame_usec = case[1]
		var done := _start(g, walk, to.x, to.y)
		var w := _walk(g, walk, 60.0, 1.0 / 60.0, case[1])
		var straight := Vector2(6.5, 6.5).distance_to(Vector2(to) + Vector2(0.5, 0.5))
		_check(done == ["there"] and w.turn < 70.0 and w.way < straight * 1.01, "over open ground to %s straight on: turned %.0f°, %.1f cells of %.1f, %s"
			% [to, w.turn, w.way, straight, done])
		g.player.free()
	var g := _game(48, 6.5, 24.5)
	_dig(g, Vector3i(20, TOP, 12), Vector3i(20, TOP + 2, 30), Mat.STONE)
	var walk := TapWalk.new(g)
	var done := _start(g, walk, 36, 22)
	var w := _walk(g, walk)
	_check(done == ["there"] and w.turn < 140.0 and w.way < 35.0, "round a wall in a few lines: turned %.0f°, %.1f cells, %s" % [w.turn, w.way, done])
	g.player.free()


## A ditch too deep to climb out of, all across the way: leapt over, one cell wide and two, on a slow phone's frames too, and
## a stream as well.
func _test_leaps() -> void:
	for wide in [1, 2]:
		for frame: float in [1.0 / 60.0, 1.0 / 15.0]:
			for m: int in [Mat.AIR, Mat.WATER]:
				for z in [20, 27]:
					var g := _game(40, 8.5, 20.5)
					_dig(g, Vector3i(18, TOP - 4, 0), Vector3i(17 + wide, TOP - 1, 39), m)
					var walk := TapWalk.new(g)
					var done := _start(g, walk, 30, z)
					var w := _walk(g, walk, 30.0, frame)
					_check(done == ["there"] and w.jumps == 1 and w.low > TOP - 0.7, "a ditch %d wide of %s is leapt over (to z %d, %.3f s a frame): %s"
						% [wide, "water" if m == Mat.WATER else "air", z, frame, w])
					g.player.free()


## Not leapt: a gap of three, a deep one of two, lava, and any while out of breath.
func _test_no_leap() -> void:
	for case: Array in [["three wide", 3, TOP - 4, -1, true], ["a chasm", 2, 0, -1, true], ["out of breath", 1, TOP - 4, -1, false], ["lava", 1, TOP - 4, 1, true]]:
		var g := _game(40, 8.5, 20.5)
		_dig(g, Vector3i(18, case[2], 0), Vector3i(17 + case[1], TOP - 1, 39))
		if case[3] > 0:
			var hot := -1
			for m in Mat.burns.size():
				if Mat.burns[m] > 0.0 and Mat.is_solid(m):
					hot = m
			_check(hot >= 0, "there is ground that burns")
			_dig(g, Vector3i(18, TOP - 4, 0), Vector3i(18, TOP - 1, 39), hot)
		g.character.breath = case[4]
		var walk := TapWalk.new(g)
		var done := _start(g, walk, 30, 20)
		var w := _walk(g, walk)
		_check(done.is_empty() and w.at.x < 18.5 and w.low > TOP - 0.1 and g.hud.said == ["[cant_get_there]"],
			"%s is not leapt over: %s, %s" % [case[0], w, g.hud.said])
		g.player.free()


## A wall far longer than the room looked at first: the way is found round its end.
func _test_wider() -> void:
	var g := _game(96, 40.5, 50.5)
	_dig(g, Vector3i(46, TOP, 32), Vector3i(46, TOP + 2, 95), Mat.STONE)
	var walk := TapWalk.new(g)
	var done := _start(g, walk, 54, 50)
	var w := _walk(g, walk)
	_check(done == ["there"] and w.way < 50.0, "round a wall 18 cells aside: %s, %s" % [done, w])
	# And none where there is none: the body is walled in.
	_dig(g, Vector3i(50, TOP, 46), Vector3i(50, TOP + 2, 54), Mat.STONE)
	_dig(g, Vector3i(58, TOP, 46), Vector3i(58, TOP + 2, 54), Mat.STONE)
	_dig(g, Vector3i(50, TOP, 46), Vector3i(58, TOP + 2, 46), Mat.STONE)
	_dig(g, Vector3i(50, TOP, 54), Vector3i(58, TOP + 2, 54), Mat.STONE)
	var out := TapWalk.new(g)
	done = _start(g, out, 70, 50)
	w = _walk(g, out)
	_check(done.is_empty() and g.hud.said == ["[cant_get_there]"] and w.secs < 5.0, "walled in, it soon says so: %s, %s" % [g.hud.said, w])
	g.player.free()


## No way to the goal while the body is in the water: it is not left there.
func _test_safety() -> void:
	for far in [false, true]:
		var g := _game(64, 24.5, 30.5)
		_dig(g, Vector3i(16, TOP - 5, 16), Vector3i(44, TOP - 1, 46), Mat.WATER)
		# The goal, walled in on the far side.
		for y in range(TOP, TOP + 3):
			for i in range(48, 57):
				for c: Vector2i in [Vector2i(i, 26), Vector2i(i, 34), Vector2i(48, i - 22), Vector2i(56, i - 22)]:
					g.world.set_cell(c.x, y, c.y, Mat.STONE)
		for i in 60:
			g.player.position = g.player.body.step(g.player.position, 1.0 / 60.0, false)
		_check(g.player.body.swimming, "the body swims in the lake")
		var walk := MarkerWalk.new(g)
		if far:
			walk.go_to(Vector2i(52, 30), "")
		else:
			_start(g, walk, 52, 30)
		var w := _walk(g, walk)
		_check(g.player.body.depth_at(g.player.position) == 0.0 and g.player.body.on_ground, "%s with no way there, it ends on dry ground: %s, %s"
			% ["a far walk" if far else "a tap's walk", w, g.hud.said])
		g.player.free()


## «Идти сюда» from the middle of a lake: ashore and there; and no farther than the shore of one across the way.
func _test_from_water() -> void:
	var g := _game(64, 20.5, 30.5)
	_dig(g, Vector3i(12, TOP - 5, 20), Vector3i(30, TOP - 1, 40), Mat.WATER)
	for i in 60:
		g.player.position = g.player.body.step(g.player.position, 1.0 / 60.0, false)
	var walk := MarkerWalk.new(g)
	walk.go_to(Vector2i(44, 30), "")
	var w := _walk(g, walk)
	_check(g.hud.said == ["[walk_arrived_here]"] and absf(w.at.x - 44.5) < 2.0, "out of a lake to a marker: %s, %s" % [w, g.hud.said])
	walk.go_to(Vector2i(6, 30), "")
	w = _walk(g, walk)
	_check(absf(w.at.x - 6.5) < 2.0 and w.low > TOP - 0.6, "and back round it, not through it: %s, %s" % [w, g.hud.said])
	g.player.free()


## A body in the water is not left there while a long search goes on: a far walk gets out first and goes on from the shore.
func _test_out_first() -> void:
	var g := _game(64, 20.5, 30.5)
	_dig(g, Vector3i(12, TOP - 5, 20), Vector3i(30, TOP - 1, 40), Mat.WATER)
	for i in 60:
		g.player.position = g.player.body.step(g.player.position, 1.0 / 60.0, false)
	var walk := MarkerWalk.new(g)
	walk.go_to(Vector2i(44, 30), "")
	walk._out_first()
	_check(walk._refuge and g.hud.said == ["[walk_to_safe_ground]"], "out of the water first: %s" % [g.hud.said])
	var w := _walk(g, walk)
	_check(g.hud.said.back() == "[walk_arrived_here]" and absf(w.at.x - 44.5) < 2.0, "then there: %s, %s" % [w, g.hud.said])
	g.player.free()


## A far walk goes on into its next leg without stopping, on one line.
func _test_legs() -> void:
	var g := _game(128, 6.5, 6.5)
	var walk := MarkerWalk.new(g)
	walk.go_to(Vector2i(118, 60), "")
	var w := _walk(g, walk)
	var straight := Vector2(112, 54).length()
	_check(g.hud.said == ["[walk_arrived_here]"] and w.turn < 100.0 and w.secs < straight / Body.SPEED + 1.0,
		"legs without a stop: %.0f cells in %.1f s, turned %.0f°, %s" % [w.way, w.secs, w.turn, g.hud.said])
	g.player.free()
