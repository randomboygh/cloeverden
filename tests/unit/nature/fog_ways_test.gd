extends "res://tests/unit/test_case.gd"
## The fog on the ground (FogWays): it parts behind whoever goes through it, stays open a while and closes again, and is
## blown aside round where one comes down; who goes how is told by the feet (Footfalls).

const FogWays := preload("res://src/client/world/fog_ways.gd")
const Trample := preload("res://src/client/world/trample.gd")
const Tracks := preload("res://src/client/world/tracks.gd")
const Footfalls := preload("res://src/client/world/footfalls.gd")
const LandingMark := preload("res://src/client/world/landing_mark.gd")

const FRAME := 1.0 / 60.0
## How far one going through the fog comes in a second, in world units.
const PACE := 4.0


func run() -> void:
	_test_way()
	_test_feet()


## The texel of the map of `t` at a point of the ground: when the fog there was parted, how hard, how its slope is lit.
func _texel(t: Trample, x: float, z: float) -> Color:
	var at := Vector2i(((Vector2(x, z) + t.fog.drift) * FogWays.TEXELS).floor())
	return t.image.get_pixel(posmod(at.x, FogWays.MAP), Trample.MAP + posmod(at.y, FogWays.MAP))


## How far open the fog is there by now, 0..1, as the shader reckons it.
func _open(t: Trample, x: float, z: float) -> float:
	var c := _texel(t, x, z)
	return FogWays.open(c.g, t._age(c)) if c.g > 0.0 else 0.0


## Wholly parted in the middle of the way, less and less to its sides and towards the walker, not at their feet nor ahead of
## them; it opens and closes little by little all over, and whoever comes by again finds it as it is, neither shut nor
## thrown open at once.
func _test_way() -> void:
	var t := Trample.new()
	var fog: FogWays = t.fog
	# Runs `count` steps of a quarter unit east from `x`, a person's pace, along z = 0.25; the most the fog at a place of
	# that way opened or shut in one of them.
	var run := func(x: float, count: int) -> float:
		var most := 0.0
		for i in count:
			var was := Vector2(_open(t, 4.25, 0.25), _open(t, 4.25, 1.25))
			t.elapsed += 0.25 / PACE
			fog.stride(Vector3(x + (i + 1) * 0.25, 1.0, 0.25), Vector2(0.25, 0.0), 1.0)
			var by := (Vector2(_open(t, 4.25, 0.25), _open(t, 4.25, 1.25)) - was).abs()
			most = maxf(most, maxf(by.x, by.y))
		return most
	var wait := func(seconds: float) -> void:
		for i in ceili(seconds * 4.0):
			t.elapsed += 0.25
			fog.step(Vector3.ZERO)
	run.call(-5.0, 4)
	_check(fog._living.is_empty() and _open(t, -4.5, 0.25) == 0.0, "nothing is parted where there is no fog")
	fog.fog = 0.95
	fog.side = Vector2(0.0, 1.0)
	var most: float = run.call(-10.0, 80)
	_check(_open(t, 5.25, 0.25) > 0.85, "the fog is parted behind a runner (%.2f)" % _open(t, 5.25, 0.25))
	_check(most > 0.0 and most < 0.15, "it opens little by little (%.2f in a step)" % most)
	var aside: float = _open(t, 5.25, 1.75)
	_check(aside > 0.3 and aside < 0.7 and _open(t, 5.25, 0.75 + FogWays.RADIUS) == 0.0,
		"less so aside of the way, not far from it (%.2f)" % aside)
	_check(_open(t, 10.25, 0.25) < 0.05 and _open(t, 10.75, 0.25) == 0.0, "not at their feet, nor ahead (%.2f)" % _open(t, 10.25, 0.25))
	# Its edge is soft all round (the user's word): no two neighbouring texels are far apart.
	var steep := 0.0
	for z in range(-12, 12):
		for x in range(-8, 24):
			var here := _open(t, x * 0.5 + 0.25, z * 0.5 + 0.25)
			steep = maxf(steep, maxf(absf(_open(t, x * 0.5 + 0.75, z * 0.5 + 0.25) - here), absf(_open(t, x * 0.5 + 0.25, z * 0.5 + 0.75) - here)))
	_check(steep < 0.25, "no hard edge anywhere (%.2f from one texel to the next)" % steep)
	_check(_texel(t, 5.25, -1.0).a > 0.6 and _texel(t, 5.25, 1.5).a < 0.4, "the side of the way across from the light is lit")
	# It closes; run through again half shut, it goes on from there.
	wait.call(FogWays.HOLD + 3.0)
	_check(_open(t, 5.25, 0.25) > 0.3 and _open(t, 5.25, 0.25) < 0.7 and _open(t, 5.25, 1.75) < aside * 0.7,
		"the way closes (%.2f)" % _open(t, 5.25, 0.25))
	most = run.call(2.0, 28)
	_check(most > 0.0 and most < 0.15, "run through again it opens on from where it was (%.2f in a step)" % most)
	wait.call(FogWays.HOLD)
	_check(_open(t, 4.25, 0.25) > 0.85 and _open(t, 4.25, 1.25) > 0.3, "and is open again")
	wait.call(FogWays.LIFE + 1.5)
	var left := 0
	for z in FogWays.MAP:
		for x in FogWays.MAP:
			left += int(t.image.get_pixel(x, Trample.MAP + z) != FogWays.WHOLE)
	_check(fog._living.is_empty() and left == 0, "it closes for good and the map is clean (%d texels left)" % left)
	# A landing blows it aside round the feet at once, a hard fall farther (here in a fog that has drifted far).
	fog.drift = Vector2(-137.5, 12.0)
	fog.blow(Vector3(0.25, 1.0, 0.25), LandingMark.JUMP)
	t.elapsed += FogWays.OPEN - FogWays.BURST
	_check(_open(t, 0.25, 0.25) > 0.9 and _open(t, 2.25, 0.25) > 0.4 and _open(t, 0.25, -1.75) > 0.4
		and _open(t, 0.75 + FogWays.LAND, 0.25) == 0.0,
		"a landing opens a circle round the feet (%.2f)" % _open(t, 2.25, 0.25))
	fog.blow(Vector3(0.25, 1.0, 0.25), LandingMark.HIGHEST)
	t.elapsed += FogWays.OPEN
	_check(_open(t, 0.75 + FogWays.LAND, 0.25) > 0.0, "the harder the fall the wider")
	# The map goes with the player: what is left far behind does not come up again ahead.
	fog.step(Vector3(FogWays.MAP, 0.0, 0.0))
	_check(_open(t, 0.25, 0.25) == 0.0, "the map is cleared where the player has gone far from")
	t.free()


## The feet of a runner part the fog behind them, also round a corner; in a jump nothing does, and where they come down it
## is blown aside, on skates too; a vessel parts more of it, and one put elsewhere none.
func _test_feet() -> void:
	var w := WorldData.new(8, Vector2i(64, 24))
	for z in 24:
		for x in 64:
			w.set_cell(x, 0, z, Mat.STONE)
	for skates: bool in [false, true]:
		var t := Tracks.new()
		t.world = w
		t._ready()
		t.trample.fog.fog = 0.95
		var feet := Footfalls.new(t)
		feet.rest(Vector3(4.25, WorldData.CELL, 6.25))
		# Runs on east for so many frames, `high` over the ground at the top of a jump: where they are then.
		var go := func(frames: int, high: float) -> float:
			var at: Vector3 = feet._was
			for i in frames:
				var up := float(i + 1) / frames
				at = Vector3(at.x + PACE * FRAME, WorldData.CELL + high * 4.0 * up * (1.0 - up), at.z)
				t.trample.elapsed += FRAME
				feet.go(at, high == 0.0, skates, true, FRAME)
			return at.x
		var x: float = go.call(120, 0.0)
		_check(_open(t.trample, x - 5.0, 6.25) > 0.8, "feet part the fog (%.2f)" % _open(t.trample, x - 5.0, 6.25))
		go.call(30, 0.7)
		_check(_open(t.trample, x + 1.25, 6.25) == 0.0, "nobody parts it in the air")
		x = go.call(1, 0.0)
		t.trample.elapsed += FogWays.OPEN - FogWays.BURST
		_check(_open(t.trample, x, 4.25) > 0.4 and _open(t.trample, x + 2.0, 6.25) > 0.4,
			"coming down out of a jump blows it aside (skates: %s, %.2f)" % [skates, _open(t.trample, x, 4.25)])
		t.free()
	var t := Tracks.new()
	t.world = w
	t._ready()
	t.trample.fog.fog = 0.95
	# West, then south: the way is open all along but at its two ends.
	var turner := Footfalls.new(t)
	var at := Vector3(12.25, WorldData.CELL, 4.25)
	turner.rest(at)
	var been := PackedVector3Array()
	for i in 180:
		at += (Vector3.LEFT if i < 70 else Vector3.BACK) * PACE * FRAME
		t.trample.elapsed += FRAME
		turner.go(at, true, false, true, FRAME)
		been.append(at)
	var least := 1.0
	for place: Vector3 in been.slice(50, 90):
		least = minf(least, _open(t.trample, place.x, place.z))
	_check(least > 0.75, "the way runs on round a corner (%.2f)" % least)
	var aboard := Footfalls.new(t)
	for i in 24:
		aboard.rest(Vector3(4.25 + i * 0.3, WorldData.CELL, 20.25), true)
	t.trample.elapsed += FogWays.OPEN
	var beside := 20.25 + FogWays.RADIUS
	_check(_open(t.trample, 7.25, beside) > 0.1, "a vessel parts a wider way (%.2f)" % _open(t.trample, 7.25, beside))
	aboard.rest(Vector3(20.25, WorldData.CELL, 20.25), true)
	_check(_open(t.trample, 18.25, 20.25) == 0.0, "one put somewhere else did not go through the fog")
	t.free()
