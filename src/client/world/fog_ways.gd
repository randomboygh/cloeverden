extends RefCounted
## The fog on the ground parted where someone went through it (the player, the other players, the beasts, a boat) and
## blown aside round where one came down from a jump: a map of the fog round the player (fog_parted in
## fog_ways.gdshaderinc), a texel for each half of a world unit, naming when it was parted, how hard, at what level and
## how its slope there faces the light. The fog opens behind the one going through it, from the middle of the way out,
## stays open a while and closes from the sides in, all in the shader by the clock: nothing is worked out here but the
## stamps.
##
## The map lies in the picture of the trodden grass's (Trample.image, under it, from row Trample.MAP on), so no shader
## takes a sampler more, and keeps its clock. It is laid over the fog, not the ground: a way through the fog drifts
## with its banks (`drift`, Sky.fog_drift).

const WorldData := preload("res://src/shared/world/world_data.gd")
const LandingMark := preload("res://src/client/world/landing_mark.gd")

## Texels a world unit, texels of the map each way (WAYS_TEXELS, WAYS_MAP in fog_ways.gdshaderinc).
const TEXELS := 2
const MAP := 128
## Seconds the fog takes to open, stays open and until it has closed again (WAYS_OPEN, WAYS_HOLD, WAYS_LIFE there).
const OPEN := 0.8
const HOLD := 1.0
const LIFE := 9.5
## How far each way the fog parts from the way of a person running through it, in world units: wholly in the middle and
## less and less towards the edge, which is soft (the user's word, 2026-12-25), so the way looks about half as wide.
const RADIUS := 2.1
## How far round the feet a landing blows the fog aside, in world units: of a jump on level ground, of a fall that hurts
## (LandingMark.JUMP, HIGHEST).
const LAND := 4.0
const LAND_HARD := 5.4
## Seconds of OPEN a landing is ahead: the fog bursts open under the feet at once.
const BURST := 0.5
## The way is parted to its whole width this far back along it from the one going, in world units, and narrows from there
## to their feet: it begins softly behind them, and where they stop or jump nobody stands in a clear ring.
const BEHIND := 1.8
## World units a second a person runs: the way is as old as the run back to it, whatever the pace...
const PACE := 4.0
## ...and this many seconds more, so that it opens right behind the back.
const LEAD := 0.25
## How far off the player one `held` runs round them, in world units.
const ROUND := 5.0
## A texel of the map where the fog is whole.
const WHOLE := Color(0.0, 0.0, 0.0, 128.0 / 255.0)

## The trodden grass, whose picture and clock this takes (Trample).
var _trample
## The row of the picture the map begins at (Trample.MAP).
var _row := 0
## How thick the fog is (Sky.ground_fog) and how far its banks have drifted (Sky.fog_drift), kept up to date by the sky.
var fog := 0.0
var drift := Vector2.ZERO
## The side the light comes from (the shaders' `light_side`), kept up to date by the sky.
var side := Vector2.ZERO
## Someone runs round the player without end, for the benchmark.
var held := false
## The map's texel (over the fog) at the north-west corner of what it covers now.
var _window := Vector2i.ZERO
## The stamps not yet closed, oldest first: [when it has closed (Trample.elapsed), its texels (packed)].
var _living: Array = []
## The shader's `fog_ways` as last sent.
var _sent := 0.0


func _init(trample, row: int) -> void:
	_trample = trample
	_row = row
	_trample.image.fill_rect(Rect2i(0, _row, MAP, MAP), WHOLE)
	RenderingServer.global_shader_parameter_set("fog_ways", 0.0)


## The map's texel over the fog at the world point `at`.
func _texel(at: Vector2) -> Vector2i:
	return Vector2i(((at + drift) * TEXELS).floor())


## Moves the map along with the player at `focus` and clears what has closed.
func step(focus: Vector3) -> void:
	if held:
		var turn := Vector3(ROUND, 0.0, 0.0).rotated(Vector3.UP, _trample.elapsed * PACE / ROUND)
		part(focus + turn, focus + turn.rotated(Vector3.UP, -BEHIND / ROUND), BEHIND, 1.0)
	if not _living.is_empty():
		var now := _texel(Vector2(focus.x, focus.z)) - Vector2i(MAP / 2, MAP / 2)
		if now != _window:
			_clear_left(now)
			_trample._dirty = true
		while not _living.is_empty() and _living[0][0] <= _trample.elapsed:
			var gone: Array = _living.pop_front()
			for packed: int in gone[1]:
				var at := Vector2i(packed % MAP, packed / MAP + _row)
				var was: Color = _trample.image.get_pixelv(at)
				if was.g > 0.0 and _trample._age(was) >= LIFE:
					_trample.image.set_pixelv(at, WHOLE)
					_trample._dirty = true
	var some := 1.0 if fog > 0.0 and not _living.is_empty() else 0.0
	if some != _sent:
		_sent = some
		RenderingServer.global_shader_parameter_set("fog_ways", some)


## Clears the rows and columns the map leaves behind as it moves to `now`.
func _clear_left(now: Vector2i) -> void:
	var d := now - _window
	if absi(d.x) >= MAP or absi(d.y) >= MAP:
		_trample.image.fill_rect(Rect2i(0, _row, MAP, MAP), WHOLE)
	else:
		for k in absi(d.x):
			var x := posmod((_window.x if d.x > 0 else now.x) + k, MAP)
			_trample.image.fill_rect(Rect2i(x, _row, 1, MAP), WHOLE)
		for k in absi(d.y):
			var z := posmod((_window.y if d.y > 0 else now.y) + k, MAP)
			_trample.image.fill_rect(Rect2i(0, _row + z, MAP, 1), WHOLE)
	_window = now


## Parts the fog behind someone at `at` (their feet) who was at `back` a way of `gone` world units ago, `scale` a person's
## size: the more the longer that way, wholly from BEHIND on.
func part(at: Vector3, back: Vector3, gone: float, scale: float) -> bool:
	return fog > 0.0 and _stamp(back, at, RADIUS * scale, minf(gone / (BEHIND * scale), 1.0), LEAD, gone / PACE)


## Parts it behind a beast of the size `scale` that strode to `at` along `dir` (x east, y south), told of a stride at a time.
func stride(at: Vector3, dir: Vector2, scale: float) -> bool:
	var gone := BEHIND * scale
	var way := dir.normalized() * gone
	return dir != Vector2.ZERO and part(at, at - Vector3(way.x, 0.0, way.y), gone, scale)


## Blows the fog aside round the feet `at` of someone who has just come down from `fall` cells up.
func blow(at: Vector3, fall: float) -> bool:
	var hard := clampf((fall - LandingMark.JUMP) / (LandingMark.HIGHEST - LandingMark.JUMP), 0.0, 1.0)
	return fog > 0.0 and _stamp(at, at, lerpf(LAND, LAND_HARD, hard), 1.0, BURST, 0.0)


## Marks the fog parted round `middle`, `full` (0..1) there and less and less out to `radius`, on the side of `tip` out to
## it: as if `age` seconds ago at the tip and `run` more in the middle.
func _stamp(middle: Vector3, tip: Vector3, radius: float, full: float, age: float, run: float) -> bool:
	if _living.is_empty():
		_window = _texel(Vector2(_trample.focus.x, _trample.focus.z)) - Vector2i(MAP / 2, MAP / 2)
	var from := Vector2(middle.x, middle.z) + drift
	var way := Vector2(tip.x - middle.x, tip.z - middle.z)
	var long := way.length()
	var reach := Vector2(radius, radius)
	var low := Vector2i(((from.min(from + way) - reach) * TEXELS).floor()).max(_window)
	var high := Vector2i(((from.max(from + way) + reach) * TEXELS).floor()).min(_window + Vector2i(MAP - 1, MAP - 1))
	way = way.normalized()
	var level := clampi(roundi(tip.y / WorldData.CELL), 0, 255)
	var clock: float = _trample.elapsed * _trample.TICKS
	var texels := PackedInt32Array()
	for z in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			# How far out of the middle, towards the tip as if it were no farther than the edge aside.
			var out := (Vector2(x, z) + Vector2(0.5, 0.5)) / TEXELS - from
			var ahead := maxf(out.dot(way), 0.0) / long if long > 0.0 else 0.0
			out += way * ahead * (radius - long)
			var s := full - out.length() / radius
			if s <= 0.0:
				continue
			var t := Vector2i(posmod(x, MAP), posmod(z, MAP) + _row)
			var was: Color = _trample.image.get_pixelv(t)
			var since := age + run * maxf(1.0 - ahead, 0.0)
			if was.g > 0.0:
				var old: float = _trample._age(was)
				var open := was.g - shut(old)
				if (was.g if old < OPEN + HOLD else open) >= s - 0.01:
					# As open already, or about to be.
					continue
				# It goes on from where it is.
				since = maxf(since, OPEN * clampf(1.0 - s + open, 0.0, 1.0))
			var stamp := int(fposmod(floorf(clock - since * _trample.TICKS), _trample.WRAP))
			_trample.image.set_pixelv(t, Color8(stamp, ceili(s * 255.0), level, roundi(127.5 * (1.0 - out.dot(side) / radius))))
			texels.append((t.y - _row) * MAP + t.x)
	if texels.is_empty():
		return false
	_living.append([_trample.elapsed + LIFE + 1.0, texels])
	# Sent at once, as a print is (Trample.SOON).
	_trample._dirty = true
	_trample._fresh = true
	return true


## How far the fog parted `age` seconds ago is shut: where it was parted harder than this it is open (fog_parted in
## fog_ways.gdshaderinc). Opening, 1 to 0, then open, then closing again to 1.
static func shut(age: float) -> float:
	return clampf(maxf(1.0 - age / OPEN, (age - OPEN - HOLD) / (LIFE - OPEN - HOLD)), 0.0, 1.0)
