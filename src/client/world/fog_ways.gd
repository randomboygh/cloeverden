extends RefCounted
## The fog on the ground parted where someone went through it (the player, the other players, the beasts, a boat) and
## blown aside round where they came down from a jump: a map of the fog round the player (fog_parted in
## fog_ways.gdshaderinc), a texel for each half of a world unit, naming when it was parted, how hard and at what level.
## The fog opens behind the one going through it, from the middle of the way out, stays open a while and closes from
## the sides in, all in the shader by the clock: nothing is worked out here but the stamps.
##
## The map lies in the picture of the trodden grass's (Trample.image, under it, from row Trample.MAP on), so no shader
## takes a sampler more, and keeps its clock. It is laid over the fog, not the ground: a way through the fog drifts
## with its banks (`drift`, Sky.fog_drift).

const WorldData := preload("res://src/shared/world/world_data.gd")

## Texels a world unit, texels of the map each way (WAYS_TEXELS, WAYS_MAP in fog_ways.gdshaderinc).
const TEXELS := 3
const MAP := 128
## Seconds the fog takes to open, stays open and until it has closed again (WAYS_OPEN, WAYS_HOLD, WAYS_LIFE there).
const OPEN := 0.55
const HOLD := 1.0
const LIFE := 8.0
## How far each way the fog parts from the way of a person running through it, in world units.
const RADIUS := 1.5
## One moved farther than this between two steps was taken there (a respawn), they did not go through the fog.
const LEAP := 3.0
## How far round the feet a landing blows the fog aside, in world units: of a jump on level ground, of the hardest fall.
const LAND := 2.8
const LAND_HARD := 4.2
## Seconds of OPEN a landing is ahead: the fog bursts open under the feet at once.
const BURST := 0.18

## How far behind the one going through the fog its parted way ends, in world units: round there, not cut off, where a
## jump or a stop breaks it off.
const BEHIND := 0.8

## The trodden grass, whose picture and clock this takes (Trample).
var _trample
## The row of the picture the map begins at (Trample.MAP).
var _row := 0
## How thick the fog is (Sky.ground_fog) and how far its banks have drifted (Sky.fog_drift), kept up to date by the sky.
var fog := 0.0
var drift := Vector2.ZERO
## The map's texel (over the fog) at the north-west corner of what it covers now.
var _window := Vector2i.ZERO
## The stamps not yet closed, oldest first: [when it has closed (Trample.elapsed), its texels (packed)].
var _living: Array = []
## The shader's `fog_ways` as last sent.
var _sent := 0.0


func _init(trample, row: int) -> void:
	_trample = trample
	_row = row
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
				if was.a > 0.5 and _trample._age(was) >= LIFE and _trample._age(was) < 14.0:
					_trample.image.set_pixelv(at, Color(0, 0, 0, 0))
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
		_trample.image.fill_rect(Rect2i(0, _row, MAP, MAP), Color(0, 0, 0, 0))
	else:
		for k in absi(d.x):
			var x := posmod((_window.x if d.x > 0 else now.x) + k, MAP)
			_trample.image.fill_rect(Rect2i(x, _row, 1, MAP), Color(0, 0, 0, 0))
		for k in absi(d.y):
			var z := posmod((_window.y if d.y > 0 else now.y) + k, MAP)
			_trample.image.fill_rect(Rect2i(0, _row + z, MAP, 1), Color(0, 0, 0, 0))
	_window = now


## Parts the fog behind someone at `at` (their feet) who has just gone `moved` (x east, y south), `scale` a person's size.
func part(at: Vector3, moved: Vector2, scale: float) -> bool:
	var long := moved.length()
	if fog <= 0.0 or long < 0.001 or long > LEAP:
		return false
	return _stamp(at, moved / long, long, RADIUS * scale, 1.0)


## Blows the fog aside round the feet `at` of someone who has just come down, the farther the harder (`hard` 0..1).
func blow(at: Vector3, hard: float) -> bool:
	return fog > 0.0 and _stamp(at, Vector2.ZERO, 0.0, lerpf(LAND, LAND_HARD, hard), 1.0, BURST)


## Marks the fog parted from now on round the way that ends at `at`, `long` world units along `way` (none: round the
## point), none of it ahead of its end.
func _stamp(at: Vector3, way: Vector2, long: float, radius: float, hard: float, ahead := 0.0) -> bool:
	if _living.is_empty():
		_window = _texel(Vector2(_trample.focus.x, _trample.focus.z)) - Vector2i(MAP / 2, MAP / 2)
	var end := Vector2(at.x, at.z) + drift
	var start := end - way * long
	var low := Vector2i(((start.min(end) - Vector2(radius, radius)) * TEXELS).floor())
	var high := Vector2i(((start.max(end) + Vector2(radius, radius)) * TEXELS).floor())
	low = low.max(_window)
	high = high.min(_window + Vector2i(MAP - 1, MAP - 1))
	var level := posmod(roundi(at.y / WorldData.CELL), 256)
	var behind := BEHIND if long > 0.0 else 0.0
	var clock: float = _trample.elapsed * _trample.TICKS
	var texels := PackedInt32Array()
	for z in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			var off := (Vector2(x, z) + Vector2(0.5, 0.5)) / TEXELS - start
			var along := off.dot(way)
			# The way is parted to BEHIND short of the one going, round at both ends.
			var from := off - way * clampf(along, minf(long - behind, 0.0), long - behind)
			var s := hard * (1.0 - from.length() / radius)
			if s <= 0.0:
				continue
			var t := Vector2i(posmod(x, MAP), posmod(z, MAP) + _row)
			var was: Color = _trample.image.get_pixelv(t)
			# The way nearest the walker opens last (at a run's pace, 4 world units a second).
			var age := ahead - clampf(along, 0.0, long) / 4.0
			if was.a > 0.5:
				var old: float = _trample._age(was)
				if old > 14.0:
					old = 0.0
				if was.g >= s and old < OPEN + HOLD:
					# Opening or open already, and wider.
					continue
				# It goes on from where it is, open or not yet, no narrower than it was.
				var open := was.g - shut(old)
				s = maxf(s, was.g)
				age = maxf(age, OPEN * _undone(1.0 - s + open))
			var stamp := int(fposmod(floorf(clock - age * _trample.TICKS), _trample.WRAP))
			_trample.image.set_pixelv(t, Color8(stamp, roundi(s * 255.0), level, 255))
			texels.append((t.y - _row) * MAP + t.x)
	if texels.is_empty():
		return false
	_living.append([_trample.elapsed + LIFE + 1.0, texels])
	return true


## How far the fog parted `age` seconds ago is shut: where it was parted harder than this it is open (fog_parted in
## fog_ways.gdshaderinc). Opening, 1 to 0, then open, then closing again to 1.
static func shut(age: float) -> float:
	return maxf(1.0 - smoothstep(0.0, OPEN, age), smoothstep(OPEN + HOLD, LIFE, age))


## The share of OPEN at which smoothstep has come to `k`.
static func _undone(k: float) -> float:
	return 0.5 - sin(asin(1.0 - 2.0 * clampf(k, 0.0, 1.0)) / 3.0)
