extends RefCounted
## The fog on the ground parted where someone went through it (the player, the other players, the beasts, a boat) and
## blown aside round where the player came down from a jump: a map of the fog round the player (fog_parted in
## fog_ways.gdshaderinc), a texel for each half of a world unit, naming when it was parted, how hard, at what level and
## which side of the way it lies on.
## The fog opens behind the one going through it, from the middle of the way out, stays open a while and closes from
## the sides in, all in the shader by the clock: nothing is worked out here but the stamps.
##
## The map lies in the picture of the trodden grass's (Trample.image, under it, from row Trample.MAP on), so no shader
## takes a sampler more, and keeps its clock. It is laid over the fog, not the ground: a way through the fog drifts
## with its banks (`drift`, Sky.fog_drift).

const WorldData := preload("res://src/shared/world/world_data.gd")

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
## One moved farther than this between two steps was taken there (a respawn), they did not go through the fog.
const LEAP := 3.0
## How far round the feet a landing blows the fog aside, in world units: of a jump on level ground, of the hardest fall.
const LAND := 4.0
const LAND_HARD := 5.4
## Seconds of OPEN a landing is ahead: the fog bursts open under the feet at once.
const BURST := 0.5
## The way is parted to its whole width this far behind the one going, in world units, and narrows from there to their
## feet: it begins softly behind them, and where they stop or jump nobody stands in a clear ring.
const BEHIND := 1.8
## World units a second a person runs: the way is as old as the run back to it, whatever the pace...
const PACE := 4.0
## ...and this many seconds more, so that it opens right behind the back.
const LEAD := 0.25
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


## Moves the map along with the player at `focus` and clears what has closed. Whether the picture changed.
func step(focus: Vector3) -> bool:
	var changed := false
	if not _living.is_empty():
		var now := _texel(Vector2(focus.x, focus.z)) - Vector2i(MAP / 2, MAP / 2)
		if now != _window:
			_clear_left(now)
			changed = true
		while not _living.is_empty() and _living[0][0] <= _trample.elapsed:
			var gone: Array = _living.pop_front()
			for packed: int in gone[1]:
				var at := Vector2i(packed % MAP, packed / MAP + _row)
				var was: Color = _trample.image.get_pixelv(at)
				if was.g > 0.0 and _trample._age(was) >= LIFE:
					_trample.image.set_pixelv(at, WHOLE)
					changed = true
	var some := 1.0 if fog > 0.0 and not _living.is_empty() else 0.0
	if some != _sent:
		_sent = some
		RenderingServer.global_shader_parameter_set("fog_ways", some)
	return changed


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


## Parts the fog behind someone at `at` (their feet) who has just gone `moved` (x east, y south), `scale` a person's size.
func part(at: Vector3, moved: Vector2, scale: float) -> bool:
	var long := moved.length()
	if fog <= 0.0 or long < 0.001 or long > LEAP:
		return false
	return _stamp(at, moved / long, long, RADIUS * scale, LEAD)


## Blows the fog aside round the feet `at` of someone who has just come down, the farther the harder (`hard` 0..1).
func blow(at: Vector3, hard: float) -> bool:
	return fog > 0.0 and _stamp(at, Vector2.ZERO, 0.0, lerpf(LAND, LAND_HARD, hard), BURST)


## Marks the fog parted round the way that ends at `at`, `long` world units along `way` (none: round the point), as if
## `age` seconds ago at its end.
func _stamp(at: Vector3, way: Vector2, long: float, radius: float, age: float) -> bool:
	if _living.is_empty():
		_window = _texel(Vector2(_trample.focus.x, _trample.focus.z)) - Vector2i(MAP / 2, MAP / 2)
	var end := Vector2(at.x, at.z) + drift
	var start := end - way * long
	var low := Vector2i(((start.min(end) - Vector2(radius, radius)) * TEXELS).floor())
	var high := Vector2i(((start.max(end) + Vector2(radius, radius)) * TEXELS).floor())
	low = low.max(_window)
	high = high.min(_window + Vector2i(MAP - 1, MAP - 1))
	var level := clampi(roundi(at.y / WorldData.CELL), 0, 255)
	# How far back the way has its whole width, and how much of it lies behind that.
	var behind := BEHIND * radius / RADIUS
	var whole := long - behind if long > 0.0 else 0.0
	var clock: float = _trample.elapsed * _trample.TICKS
	var texels := PackedInt32Array()
	for z in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			# How far out of the way's middle, the tip drawn out so that it is parted as far ahead as aside.
			var off := (Vector2(x, z) + Vector2(0.5, 0.5)) / TEXELS - start
			var along := off.dot(way)
			var past := along - clampf(along, minf(whole, 0.0), whole)
			var out := off - way * (along - past * (RADIUS / BEHIND if past > 0.0 else 1.0))
			var s := 1.0 - out.length() / radius
			if s <= 0.0:
				continue
			var t := Vector2i(posmod(x, MAP), posmod(z, MAP) + _row)
			var was: Color = _trample.image.get_pixelv(t)
			var since := age + (long - maxf(along, -behind)) / PACE if long > 0.0 else age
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
	return true


## How far the fog parted `age` seconds ago is shut: where it was parted harder than this it is open (fog_parted in
## fog_ways.gdshaderinc). Opening, 1 to 0, then open, then closing again to 1.
static func shut(age: float) -> float:
	return clampf(maxf(1.0 - age / OPEN, (age - OPEN - HOLD) / (LIFE - OPEN - HOLD)), 0.0, 1.0)
