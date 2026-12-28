extends "res://tests/unit/test_case.gd"
## What feet leave on the ground: a boot's print a stride, both ends of a jump, a fall by its height, nothing in the air,
## in the water and after a move at once (Footfalls); the mark both feet leave where one comes down (LandingMark) and
## what it is on each ground (Tracks.land).

const Footfalls := preload("res://src/client/world/footfalls.gd")
const LandingMark := preload("res://src/client/world/landing_mark.gd")
const Tracks := preload("res://src/client/world/tracks.gd")
const Trample := preload("res://src/client/world/trample.gd")
const Others := preload("res://src/client/view/figures/others.gd")

const CELL := WorldData.CELL
const FRAME := 1.0 / 60.0
## The parts of a mark that are not under a sole, by the b of a texel of the prints' map (Tracks.LAND).
const LAND_CODES := {LandingMark.WALL: Tracks.LAND, LandingMark.LIP: Tracks.LAND + 1, LandingMark.EDGE: Tracks.LAND + 2, LandingMark.BOWL: Tracks.LAND + 3}


## The map of the prints as the feet see it: what they leave is told in a list.
class Told:
	var got := []

	func leave(feet: Vector3, _heading: Vector2, left: bool, _boot: bool, _scale: float) -> void:
		got.append(["step", feet, left])

	func land(feet: Vector3, _way: Vector2, fall: float, running: bool, _left: bool) -> void:
		got.append(["land", feet, fall, running])

	func skate(a: Vector3, b: Vector3, _pushing: bool, _gait: Array) -> void:
		got.append(["skate", a, b])


func run() -> void:
	_test_walk_and_jump()
	_test_falls()
	_test_unseen_touch()
	_test_nothing_left()
	_test_skates()
	_test_told_ground()
	_test_shape()
	_test_land()
	_test_land_flat()
	_test_land_beside()


## A body of the game standing at the west end of stone ground `top.call(x)` cells high in column x, and its feet.
func _walker(top: Callable) -> Dictionary:
	var w := WorldData.new(16, Vector2i(64, 16))
	for z in 16:
		for x in 64:
			for y in int(top.call(x)):
				w.set_cell(x, y, z, Mat.STONE)
	var body := Body.new()
	body.world = w
	return {"body": body, "feet": Footfalls.new(Told.new()), "at": Vector3(4.5, top.call(4), 8.5) * CELL}


## Moves `one` on for `frames`, steered `way`, jumping in the first of them if `jump`: what the feet left meanwhile.
func _go(one: Dictionary, frames: int, way: Vector2, jump := false) -> Array:
	var told: Told = one.feet.tracks
	var was := told.got.size()
	one.body.move_input = way
	for i in frames:
		one.at = one.body.step(one.at, FRAME, jump and i == 0)
		one.feet.go(one.at, one.body.on_ground, false, true, FRAME)
	return told.got.slice(was)


func _kinds(got: Array) -> Array:
	return got.map(func(g: Array) -> String: return g[0])


## Walking leaves a boot's print a stride, the feet in turn; a jump a mark where it began and one where it came down.
func _test_walk_and_jump() -> void:
	var one := _walker(func(_x: int) -> int: return 2)
	var got := _go(one, 70, Vector2(1, 0))
	var even := got.size() >= 3 and got.all(func(g: Array) -> bool: return g[0] == "step")
	for i in range(1, got.size() if even else 0):
		even = even and got[i][2] != got[i - 1][2] and absf(got[i][1].x - got[i - 1][1].x - Footfalls.STRIDE) < 0.06
	_check(even, "walking leaves a print a stride, left and right in turn (%s)" % [got])
	# Off the ground at any point of the stride: one foot pushes off, no second print beside the last one.
	var begun := 0
	for wait in range(1, 14, 3):
		_go(one, wait, Vector2(1, 0))
		var from: Vector3 = one.at
		var last: Vector3 = one.feet.at
		got = _go(one, 31, Vector2(1, 0), true)
		var pushed: bool = got.size() == 2 and got[0][0] == "step" and got[0][1] == from and from.x - last.x >= Footfalls.NEAR
		begun += int(pushed)
		_check(got.size() >= 1 and got[-1][0] == "land" and got[-1][3] and absf(got[-1][2] - 1.45) < 0.12 and is_equal_approx(got[-1][1].y, 2.0 * CELL)
			and (pushed or (got.size() == 1 and from.x - last.x < Footfalls.NEAR)),
			"a jump on the run: off one foot, down on both, one ahead (%.2f from the last print: %s)" % [from.x - last.x, got])
	_check(begun > 0, "a runner's foot shows where it pushed off")
	_check(_go(one, 20, Vector2.ZERO).is_empty(), "one who stands leaves nothing more")
	got = _go(one, 45, Vector2.ZERO, true)
	_check(_kinds(got) == ["land", "land"] and got[0][2] == 0.0 and absf(got[1][2] - 1.45) < 0.12 and not got[0][3] and not got[1][3] and got[0][1] == got[1][1],
		"a jump on the spot: both feet push off and come down there (%s)" % [got])
	got = _go(one, 30, Vector2(1, 0))
	_check(not got.is_empty() and got[0][0] == "step" and absf(got[0][1].x - one.feet.tracks.got[-got.size() - 1][1].x - Footfalls.STRIDE) < 0.06,
		"walking on from there, the next print is a stride away")


## Down a ledge of a cell the walker comes on one foot, from higher on both; a step lower than half a cell is none.
func _test_falls() -> void:
	var one := _walker(func(x: int) -> int: return 9 if x < 10 else 8 if x < 18 else 5)
	var got := _go(one, 240, Vector2(1, 0))
	var lands := got.filter(func(g: Array) -> bool: return g[0] == "land")
	_check(lands.size() == 1 and absf(lands[0][2] - 3.0) < 0.05 and lands[0][3] and is_equal_approx(lands[0][1].y, 5.0 * CELL),
		"off a ledge three cells high one comes down on both feet (%s)" % [lands])
	var down := got.filter(func(g: Array) -> bool: return g[0] == "step" and is_equal_approx(g[1].y, 8.0 * CELL))
	_check(not down.is_empty() and down[0][1].x > 10.0 * CELL and down[0][1].x < 12.5 * CELL and got.all(func(g: Array) -> bool:
			return is_equal_approx(fmod(g[1].y / CELL, 1.0), 0.0)),
		"off one a cell high on one foot, nothing is left in the air (%s)" % [down])
	var feet := Footfalls.new(Told.new())
	feet.rest(Vector3(1.0, 1.0, 1.0))
	for p: Array in [[1.1, 1.0, true], [1.2, 0.93, false], [1.3, 0.85, true], [1.4, 0.85, true], [1.5, 0.85, true]]:
		feet.go(Vector3(p[0], p[1], 1.0), p[2], false, true, FRAME)
	_check(feet.tracks.got.is_empty(), "a small step down leaves nothing of its own")
	feet.go(Vector3(1.6, 0.85, 1.0), true, false, true, FRAME)
	_check(_kinds(feet.tracks.got) == ["step"], "and the stride goes on over it")


## Another player hopping on: of twenty places told a second none need be on the ground, and each landing shows still.
func _test_unseen_touch() -> void:
	var hop := 2.0 * Body.JUMP_SPEED / Body.GRAVITY
	var high := func(t: float) -> float:
		var u := fmod(t, hop)
		return Body.JUMP_SPEED * u - 0.5 * Body.GRAVITY * u * u if t < hop * 3.0 else 0.0
	for off in 5:
		var feet := Footfalls.new(Told.new())
		var told := []
		for i in 40:
			var t := i * 0.05 - 0.1 + off * 0.01
			told.append(Vector3(2.0 + t, (3.0 + (high.call(t) if t > 0.0 else 0.0)) * CELL, 2.0))
		for i in 39 * 3:
			var a: Vector3 = told[i / 3]
			var b: Vector3 = told[i / 3 + 1]
			var at := a.lerp(b, (i % 3) / 3.0)
			var both := is_equal_approx(a.y, 3.0 * CELL) and is_equal_approx(b.y, 3.0 * CELL)
			feet.go(at, both, false, true, FRAME)
		var lands: Array = feet.tracks.got.filter(func(g: Array) -> bool: return g[0] == "land")
		_check(lands.size() >= 3 and lands.all(func(g: Array) -> bool: return is_equal_approx(g[1].y, 3.0 * CELL) and (g[2] > 1.0 or g[2] == 0.0)),
			"three hops told in the air leave three marks on the ground (%s)" % [lands])


## Swimming, wading, carried or moved at once they leave nothing; out of the water only the landing shows.
func _test_nothing_left() -> void:
	var feet := Footfalls.new(Told.new())
	var told: Told = feet.tracks
	_check(not feet.go(Vector3(1.0, 1.0, 1.0), true, false, true, FRAME) and feet.go(Vector3(1.1, 1.0, 1.0), true, false, true, FRAME) and told.got.is_empty(),
		"the first place they are seen at is no stride")
	for i in 20:
		feet.rest(Vector3(1.0 + i * 0.1, 0.8, 1.0))
	feet.go(Vector3(2.95, 1.0, 1.0), false, false, true, FRAME)
	feet.go(Vector3(3.0, 1.4, 1.0), false, false, true, FRAME)
	_check(told.got.is_empty(), "nothing in the water, nor where they jumped out of it")
	feet.go(Vector3(3.2, 1.2, 1.0), false, false, true, FRAME)
	feet.go(Vector3(3.3, 1.0, 1.0), true, false, true, FRAME)
	_check(_kinds(told.got) == ["land"], "they come down on the shore (%s)" % [told.got])
	feet.go(Vector3(3.4, 2.0, 1.0), false, false, true, FRAME)
	_check(_kinds(told.got).slice(1) == [] and not feet.go(Vector3(9.0, 1.0, 1.0), true, false, true, FRAME), "moved at once, nothing is walked")
	feet.go(Vector3(9.1, 1.0, 1.0), true, false, true, FRAME)
	_check(told.got.size() == 1, "nor left where they went from or came to (%s)" % [told.got])


## On skates a jump leaves no mark where it began and a short line of the blades where it came down.
func _test_skates() -> void:
	var feet := Footfalls.new(Told.new())
	var told: Told = feet.tracks
	feet.rest(Vector3(1.0, 1.0, 1.0))
	for i in 6:
		feet.go(Vector3(1.05 + i * 0.05, 1.0, 1.0), true, true, true, FRAME)
	_check(told.got.size() == 2 and told.got.all(func(g: Array) -> bool: return g[0] == "skate"), "the blades' lines (%s)" % [told.got])
	for y: float in [1.2, 1.5, 1.6, 1.3]:
		feet.go(Vector3(1.0 + y * 0.3, y, 1.0), false, true, true, FRAME)
	_check(told.got.size() == 2, "nothing in the air")
	feet.go(Vector3(1.6, 1.0, 1.0), true, true, false, FRAME)
	_check(told.got.size() == 3 and told.got[2][0] == "skate" and is_equal_approx(told.got[2][1].distance_to(told.got[2][2]), 2.0 * Footfalls.CUT),
		"down on the ice the blades cut in (%s)" % [told.got[-1]])


## Another player drawn between two places told (Others._down): in the air until they are down at the second.
func _test_told_ground() -> void:
	var entry := func(y: float, ground: bool) -> Array: return [2, "", Vector3(1.0, y, 1.0), Vector2i(1, 0), ["", ""], 0, false, false, ground]
	var up: Array = entry.call(1.5, false)
	var on: Array = entry.call(1.0, true)
	_check(not Others._down(up, on, Vector3(1.0, 1.3, 1.0)) and Others._down(up, on, Vector3(1.0, 1.02, 1.0)), "coming down they are on the ground once they are there")
	_check(not Others._down(on, up, Vector3(1.0, 1.0, 1.0)) and Others._down(on, entry.call(1.5, true), Vector3(1.0, 1.2, 1.0)),
		"jumping they are off it at once, climbing a step they stay on it")


## How many texels of `shape` are the part `part`.
func _count(shape: Dictionary, part: int) -> int:
	return shape.values().count(part)


## How far the bowl of `shape` reaches, in texels: its floor's and its edge's east and west.
func _width(shape: Dictionary) -> int:
	var xs := shape.keys().filter(func(t: Vector2i) -> bool: return shape[t] == LandingMark.BOWL).map(func(t: Vector2i) -> int: return t.x)
	return xs.max() - xs.min() + 1 if not xs.is_empty() else 0


## The mark of both feet: hollows with relief, a bowl the wider the higher the fall and clods round it, each by its place.
func _test_shape() -> void:
	var here := Vector2i(100, 40)
	var soft := LandingMark.shape(0.0, LandingMark.LOOSE, 0, false, false, here)
	_check(_count(soft, LandingMark.BOWL) == 0 and _count(soft, LandingMark.WALL) == 4 and _count(soft, LandingMark.LIP) == 4 and _count(soft, LandingMark.SOLE) >= 8,
		"pushing off, two feet: each a dark far wall and a lit near lip, no bowl (%s)" % [soft])
	for t: Vector2i in soft:
		if soft[t] == LandingMark.WALL:
			_check(soft.get(t + Vector2i.DOWN) == LandingMark.SOLE and not soft.has(t + Vector2i.UP), "the dark wall is the north edge of a hollow (%s)" % t)
	var wide := []
	for fall: float in [1.45, 3.0, 4.5, 6.0]:
		wide.append(_width(LandingMark.shape(fall, LandingMark.LOOSE, 0, false, false, here)))
	_check(wide[0] >= 10 and wide[0] < wide[1] and wide[1] < wide[2] and wide[2] <= wide[3] and wide[3] <= 21
		and _width(LandingMark.shape(20.0, LandingMark.LOOSE, 0, false, false, here)) == wide[3], "the higher the fall the wider the bowl, up to one that hurts (%s)" % [wide])
	var jump := LandingMark.shape(1.45, LandingMark.LOOSE, 2, false, false, here)
	_check(jump == LandingMark.shape(1.45, LandingMark.LOOSE, 2, false, false, here) and jump != LandingMark.shape(1.45, LandingMark.LOOSE, 2, false, false, here + Vector2i(3, 1)),
		"the mark is its place's: the same again there, another beside it")
	# The clods: lit texels off the bowl, each with the dark under it.
	var least := 100
	var most := 0
	for i in 40:
		for fall: float in [1.45, 6.0]:
			var s := LandingMark.shape(fall, LandingMark.LOOSE, i % 8, i % 3 == 0, i % 2 == 0, here + Vector2i(i, i * 7))
			var clods := s.keys().filter(func(t: Vector2i) -> bool:
				return s[t] == LandingMark.LIP and s.get(t + Vector2i.DOWN) == LandingMark.EDGE and not s.has(t + Vector2i.UP))
			least = mini(least, clods.size())
			most = maxi(most, clods.size())
	_check(least >= 2 and most <= 2 * LandingMark.CLODS.y and most > least, "clods lie round it (%d to %d texels)" % [least, most])
	var turf := LandingMark.shape(1.45, LandingMark.TURF, 0, false, false, here)
	_check(_count(turf, LandingMark.WALL) == 0 and _count(turf, LandingMark.LIP) == 0 and _count(turf, LandingMark.BOWL) > 60, "turf has a soft bowl, no wall nor lip")
	var snow := LandingMark.shape(0.0, LandingMark.SNOW, 0, false, false, here)
	_check(_count(snow, LandingMark.EDGE) >= 8, "in snow a line goes round the feet")
	for turn in 8:
		for running: bool in [false, true]:
			var left := LandingMark.shape(6.0, LandingMark.HARD, turn, running, true, here)
			_check(left.size() >= 11 and left.size() <= 17 and _count(left, LandingMark.SOLE) == left.size() and _apart(left) == 2,
				"on hard ground the two soles alone, turned to %d (%d texels, %d feet)" % [turn, left.size(), _apart(left)])
	var ahead := LandingMark.shape(0.0, LandingMark.HARD, 0, true, true, here)
	var other := LandingMark.shape(0.0, LandingMark.HARD, 0, true, false, here)
	# Facing south, the left foot is to the east.
	var south := func(s: Dictionary) -> Vector2i: return s.keys().reduce(func(a: Vector2i, b: Vector2i) -> Vector2i: return b if b.y > a.y else a)
	_check(south.call(ahead).x >= 0 and south.call(other).x < 0, "running, the foot told is ahead (%s, %s)" % [south.call(ahead), south.call(other)])


## How many pieces the texels of `shape` lie in, those that touch by a side or a corner being one.
func _apart(shape: Dictionary) -> int:
	var left := shape.duplicate()
	var pieces := 0
	while not left.is_empty():
		pieces += 1
		var near: Array[Vector2i] = [left.keys()[0]]
		while not near.is_empty():
			var t: Vector2i = near.pop_back()
			if not left.erase(t):
				continue
			for z in range(-1, 2):
				for x in range(-1, 2):
					near.append(t + Vector2i(x, z))
	return pieces


## A map of prints over ground of `m`, one cell of stone under it.
func _map(m: int) -> Tracks:
	var w := WorldData.new(8, Vector2i(48, 16))
	for z in 16:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, m)
	var t := Tracks.new()
	t.world = w
	t._ready()
	return t


## b of the map's texels of the last print of `living`: b -> how many.
func _codes(t: Tracks, living: Array) -> Dictionary:
	var out := {}
	for packed: int in (living[-1][2] if not living.is_empty() else PackedInt32Array()):
		var b := roundi(t.image.get_pixel(packed % Tracks.MAP, packed / Tracks.MAP).b * 255.0)
		out[b] = out.get(b, 0) + 1
	return out


## Down on soft ground, turf and snow: the mark in the map, the grass laid aside all round, gone in its time.
func _test_land() -> void:
	var t := _map(Mat.DIRT)
	var at := Vector3(4.03, 2.0 * CELL, 4.03)
	var strides := []
	t.strode.connect(func(feet: Vector3, _way: Vector2, _scale: float) -> void: strides.append(feet))
	t.land(at, Vector2(1, 0), 1.45, false, false)
	var codes := _codes(t, t._living)
	_check(t._living.size() == 1 and codes.get(0, 0) >= 6 and LAND_CODES.values().all(func(b: int) -> bool: return codes.get(b, 0) > 0),
		"on soft ground: soles, walls, lips, the edge and the floor of the bowl (%s)" % codes)
	var first: int = t._living[0][2][0] if not t._living.is_empty() else 0
	var r := roundi(t.image.get_pixel(first % Tracks.MAP, first / Tracks.MAP).r * 255.0)
	_check(r >> 5 == Tracks.SOIL_DRY and r & 31 == 2, "of the ground's kind and level (%d)" % r)
	_check(strides == [at], "what stands there is brushed as by a stride")
	# The way the grass is pushed `x` east and `z` south of the feet.
	var pushed := func(x: float, z: float) -> Vector2:
		var c: Color = t.trample.image.get_pixel(posmod(floori((at.x + x) * Trample.TEXELS), Trample.MAP), posmod(floori((at.z + z) * Trample.TEXELS), Trample.MAP))
		return Vector2.from_angle(roundi(c.g * 255.0) % Trample.DIRS * TAU / Trample.DIRS) if c.a > 0.5 else Vector2.ZERO
	_check(pushed.call(0.4, 0.0).x > 0.9 and pushed.call(-0.4, 0.0).x < -0.9 and pushed.call(0.0, 0.4).y > 0.9 and pushed.call(0.0, -0.4).y < -0.9,
		"the grass lies away from the feet all round (%s east, %s south)" % [pushed.call(0.4, 0.0), pushed.call(0.0, 0.4)])
	# Another foot beside it later: the map keeps the later one, and at its time the first goes.
	t.elapsed += Tracks.LIFE[Tracks.SOIL_DRY] + 1.0
	t._expire()
	_check(t._living.is_empty() and t.image.get_pixel(first % Tracks.MAP, first / Tracks.MAP).r == 0.0, "the mark is cleared when its time is over")
	t.land(at + Vector3(Tracks.REACH * 2.0, 0.0, 0.0), Vector2(1, 0), 1.45, false, false)
	_check(t._living.is_empty(), "far off none is kept")
	# In snow: the edges are a rim's, and a foot that steps into the bowl has a rim of its own.
	t.snow = 1.0
	t.land(at, Vector2(1, 0), 1.45, false, false)
	codes = _codes(t, t._living_snow)
	_check(codes.get(0, 0) >= 6 and codes.get(LAND_CODES[LandingMark.WALL], 0) > 0 and codes.get(LAND_CODES[LandingMark.BOWL], 0) > 25
		and codes.get(Tracks.RIM_LIT, 0) > 0 and codes.get(Tracks.RIM_SHADE, 0) > 0 and not codes.has(LAND_CODES[LandingMark.LIP]) and not codes.has(LAND_CODES[LandingMark.EDGE]),
		"in snow its edges are a rim's (%s)" % codes)
	t.leave(at + Vector3(0.0, 0.0, 0.25), Vector2(1, 0), true, true, 1.0)
	codes = _codes(t, t._living_snow)
	_check(codes.get(Tracks.RIM_LIT, 0) > 0 and codes.get(Tracks.RIM_SHADE, 0) > 3, "a foot in the bowl has its rim (%s)" % codes)
	t.free()
	t = _map(Mat.GRASS)
	t.land(at, Vector2(1, 0), 1.45, false, false)
	codes = _codes(t, t._living)
	_check(codes.keys().all(func(b: int) -> bool: return b in [0, LAND_CODES[LandingMark.BOWL], LAND_CODES[LandingMark.EDGE]]) and codes.get(LAND_CODES[LandingMark.BOWL], 0) > 40,
		"turf only darkens (%s)" % codes)
	# A chip and a trail's print stay where they lie.
	t.chips(at, 6, 0.4)
	var chips := {}
	for z in Tracks.MAP:
		for x in Tracks.MAP:
			if Tracks._is_chip(t.image.get_pixel(x, z)):
				chips[Vector2i(x, z)] = t.image.get_pixel(x, z)
	t.land(at, Vector2(0, 1), 3.0, false, false)
	_check(not chips.is_empty() and chips.keys().all(func(c: Vector2i) -> bool: return t.image.get_pixelv(c) == chips[c]), "wood chips stay lying (%d texels)" % chips.size())
	t.free()


## On ice, on a house's floor and where the surf runs nothing gives: the soles alone, as an ordinary print there.
func _test_land_flat() -> void:
	var t := _map(Mat.WATER)
	t.world.water_frozen = true
	var at := Vector3(4.03, (1.0 + t.world.ice_top(8, 1, 8)) * CELL, 4.03)
	t.land(at, Vector2(1, 0), 3.0, false, false)
	_check(_codes(t, t._living_snow).keys() == [0], "on ice the soles alone (%s)" % _codes(t, t._living_snow))
	t.world.water_frozen = false
	var laid: int = t._living.size() + t._living_snow.size()
	t.land(Vector3(4.03, 1.0 * CELL, 4.03), Vector2(1, 0), 3.0, false, false)
	_check(t._living.size() + t._living_snow.size() == laid, "the bed under open water takes none")
	t.free()
	t = _map(Mat.DIRT)
	for z in 16:
		for x in 16:
			t.world.set_cell(x, 5, z, Mat.STONE)
	t.land(Vector3(4.03, 2.0 * CELL, 4.03), Vector2(1, 0), 3.0, false, false)
	var codes := _codes(t, t._living)
	if t._indoors(Vector3(4.03, 2.0 * CELL, 4.03)):
		_check(codes.keys() == [Tracks.SHORT] and t._living[-1][0] - t.elapsed <= Tracks.SHORT_LIFE, "on a house's floor the soles, gone in a moment (%s)" % codes)
	else:
		_check(false, "stone laid over the head makes a room")
	t.free()
	var w := WorldData.new(8, Vector2i(48, 16))
	w.sea_level = 2
	for z in 16:
		for x in 48:
			w.set_cell(x, 1, z, Mat.STONE)
			w.set_cell(x, 2, z, Mat.DIRT if x < 24 else Mat.WATER)
			if x >= 24:
				w.chunk_at(x, z).natural[(2 << 8) | ((z & WorldData.MASK) << WorldData.SHIFT) | (x & WorldData.MASK)] |= WorldData.SEA_WATER
	t = Tracks.new()
	t.world = w
	t._ready()
	t.land(Vector3(22.5, 3.0, 8.5) * CELL, Vector2(1, 0), 3.0, false, false)
	codes = _codes(t, t._living)
	_check(codes.size() == 1 and codes.keys()[0] >= Tracks.WASH, "in the surf's sand the soles, to be washed off (%s)" % codes)
	t.free()


## The mark stops where the ground does: at stone, at water, where the snow does.
func _test_land_beside() -> void:
	for beside: int in [Mat.STONE, Mat.WATER]:
		var t := _map(Mat.DIRT)
		for z in 16:
			for x in range(9, 48):
				t.world.set_cell(x, 1, z, beside)
		t.land(Vector3(4.3, 2.0 * CELL, 4.03), Vector2(0, 1), 6.0, false, false)
		var east := 0
		for packed: int in (t._living[-1][2] if not t._living.is_empty() else PackedInt32Array()):
			east = maxi(east, packed % Tracks.MAP)
		_check(east == 9 * Tracks.TEXELS / 2 - 1, "the bowl ends at the edge of the stone and of the water (material %d: texel %d)" % [beside, east])
		t.land(Vector3(6.0, 2.0 * CELL, 4.03), Vector2(0, 1), 6.0, false, false)
		_check(t._living.size() == 1 and t.trample._living.size() == 2, "down on it there is none, the grass by it is pressed still")
		t.free()
