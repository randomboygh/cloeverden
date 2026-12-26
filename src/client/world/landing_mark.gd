extends RefCounted
## The mark both feet leave where someone comes down out of a jump or a fall (Tracks.land), in texels of the ground: the
## two feet side by side or, on the run, one ahead, each a hollow; round them a shallow bowl, the wider the higher the
## fall, its edge uneven; clods flung out round it (the user's pick, 2026-12-25). A hollow reads as the prints of a trail
## do (Trails): its far wall in the dark, its near lip in the light, a soft line all round it in snow only. Turf gives no
## more than a softer tone round flat prints. No two are the same: the edge and the clods go by the place.

## What gives under the feet: nothing (ice, dust, a floor: the soles alone show), loose ground, turf, snow.
enum { HARD, LOOSE, TURF, SNOW }
## What a texel of the mark is: under a sole, a hollow's far wall in the dark, its near lip in the light, the line round it
## or the dark under a clod, the floor of the bowl.
enum { SOLE, WALL, LIP, EDGE, BOWL }

## The feet from the toes back, a texel a letter, six across the way they are turned.
const BOTH := ["X....X", "XX..XX", "XX..XX", "XX..XX"]
## On the run, the left foot ahead.
const RUN := ["X.....", "XX....", "XX...X", "XX..XX", "....XX", "....XX"]
## From a fall of this many cells there is a bowl; softer, the feet alone.
const BOWL_FROM := 0.6
## Half the bowl across the way, in texels, for a jump on level ground (its height, in cells) and for the highest fall
## told apart, the one from which a landing hurts (Vitals.FALL_SAFE); along the way it is BOWL_DEEP as long.
const BOWL_LEAST := 6.3
const BOWL_MOST := 9.2
const JUMP := 1.5
const HIGHEST := 6.0
const BOWL_DEEP := 0.74
## How far its edge strays, as a share of that half.
const BOWL_STRAY := 0.13
## How many clods fly, for the lightest and the hardest landing.
const CLODS := Vector2i(4, 12)

## The texels of the feet turned each way (_feet), kept once worked out.
static var _turned := {}


## The mark of a fall of `fall` cells on `ground` (HARD…), turned to `turn` (eighths of a circle from south, over east),
## `running` with one foot ahead, the `left` or the right: texel off the middle of the body (x east, y south) -> what it
## is (SOLE…). `place`: the texel the middle is over, by which marks differ.
static func shape(fall: float, ground: int, turn: int, running: bool, left: bool, place: Vector2i) -> Dictionary:
	var out := {}
	var feet := _feet(turn, running, left)
	if ground != HARD and fall >= BOWL_FROM:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(place)
		var wide := lerpf(BOWL_LEAST, BOWL_MOST, clampf((fall - JUMP) / (HIGHEST - JUMP), 0.0, 1.0))
		_bowl(out, wide, turn, rng, ground == TURF)
		_clods(out, wide, minf(fall, HIGHEST), rng, EDGE if ground == TURF else LIP)
	if ground == HARD or ground == TURF:
		for t: Vector2i in feet:
			out[t] = SOLE
		return out
	for t: Vector2i in feet:
		out[t] = SOLE if feet.has(t + Vector2i.UP) else WALL
		if ground == SNOW:
			for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]:
				if not feet.has(t + side) and not feet.has(t + side + Vector2i.UP):
					out[t + side] = EDGE
		if not feet.has(t + Vector2i.DOWN):
			out[t + Vector2i.DOWN] = LIP
	return out


## The texels under both soles, turned to `turn`: Vector2i -> true.
static func _feet(turn: int, running: bool, left: bool) -> Dictionary:
	var key := turn << 2 | int(running) << 1 | int(left)
	if not _turned.has(key):
		var rows: Array = RUN if running else BOTH
		var way := Vector2.from_angle(PI / 2.0 - turn * PI / 4.0)
		var feet := {}
		for z in range(-5, 5):
			for x in range(-5, 5):
				var o := Vector2(x + 0.5, z + 0.5)
				var row := floori(rows.size() / 2.0 - o.dot(way))
				# From the left foot to the right: the left is to the east of one facing south.
				var column := floori(3.0 - o.dot(Vector2(way.y, -way.x)))
				if running and not left:
					column = 5 - column
				if row >= 0 and row < rows.size() and column >= 0 and column < 6 and rows[row][column] == "X":
					feet[Vector2i(x, z)] = true
		_turned[key] = feet
	return _turned[key]


## Lays the bowl into `out`: an oval `wide` texels each way across the way `turn` and BOWL_DEEP of that along it, a row
## of texels at a time from its first column to its last, each end straying. Its far edge is in the dark, the near one in
## the light; `soft`, it has neither.
static func _bowl(out: Dictionary, wide: float, turn: int, rng: RandomNumberGenerator, soft: bool) -> void:
	var c := cos(turn * PI / 4.0)
	var s := sin(turn * PI / 4.0)
	# The oval: xx * x * x + 2 * xz * x * z + zz * z * z = 1.
	var across := 1.0 / (wide * wide)
	var along := across / (BOWL_DEEP * BOWL_DEEP)
	var xx := c * c * across + s * s * along
	var xz := s * c * (along - across)
	var zz := s * s * across + c * c * along
	var size := xx * zz - xz * xz
	var high := ceili(sqrt(xx / size)) + 2
	var lift := rng.randf_range(-0.6, 0.6)
	var sway := Vector2(rng.randf(), rng.randf()) * TAU
	var stray := wide * BOWL_STRAY
	var rows := []
	for z in range(-high, high + 1):
		var y := z + 0.5 + lift
		var inside := xx - size * y * y
		if inside <= 0.0:
			rows.append(Vector2i(1, 0))
			continue
		var half := sqrt(inside) / xx
		var middle := -xz * y / xx
		rows.append(Vector2i(roundi(middle - half + stray * sin(y * 0.75 + sway.x)), roundi(middle + half + stray * sin(y * 0.75 + sway.y)) - 1))
	for i in range(1, rows.size() - 1):
		var far: Vector2i = rows[i - 1]
		var row: Vector2i = rows[i]
		var near: Vector2i = rows[i + 1]
		for x in range(row.x, row.y + 1):
			var part := BOWL
			if not soft:
				if x < far.x or x > far.y:
					part = EDGE
				elif x < near.x or x > near.y:
					part = LIP
			out[Vector2i(x, i - high)] = part


## Strews clods round the bowl `wide` texels each way: one or two texels each, `top` on them, the ground under them in the
## dark; the harder the landing the more of them and the farther.
static func _clods(out: Dictionary, wide: float, fall: float, rng: RandomNumberGenerator, top: int) -> void:
	var count := clampi(roundi(2.0 + fall * 1.6), CLODS.x, CLODS.y)
	var far := 2.0 + fall * 0.6
	for i in count:
		var way := Vector2.from_angle((i + rng.randf_range(-0.4, 0.4)) * TAU / count)
		var o := way * (wide * 1.1 + rng.randf_range(0.5, far))
		var t := Vector2i(roundi(o.x), roundi(o.y * 0.85))
		for k in 2 if rng.randf() < 0.45 else 1:
			var clod := t + Vector2i(k, 0)
			if out.has(clod) or out.has(clod + Vector2i.DOWN):
				continue
			out[clod] = top
			out[clod + Vector2i.DOWN] = EDGE
