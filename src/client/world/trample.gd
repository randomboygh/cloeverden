extends Node
## Grass trodden down where someone walked (the player, the other players, the beasts):
## a map of the ground round the player (trample_map in trample.gdshaderinc), a texel for
## each quarter of a world unit, naming when it was trodden, which way its tufts were
## pushed and how hard, and its level. The grass shader lays the tufts over that way and
## lower, and they stand up again over LIFE seconds. Tracks.leave stamps it at every
## stride, so whoever leaves prints treads the grass too.
##
## The lane of a trail a hunter reads (Trails) lies in the same map (`lay`), on no clock: whoever steps
## there leaves it as it is, and once the trail is gone its grass stands up as after a step (`lift`).
##
## The map repeats every MAP texels each way, like the prints' (tracks.gd): the texel
## of world texel (x, z) is (x, z) modulo MAP; as the player moves on, the rows and
## columns left behind are cleared for the ground ahead.

const PixelTextures := preload("res://src/client/view/pixel_textures.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const FogWays := preload("res://src/client/world/fog_ways.gd")

## Texels per world unit (TRAMPLE_TEXELS in trample.gdshaderinc).
const TEXELS := 4
## Texels of the map each way: twice Tracks.REACH (TRAMPLE_MAP in trample.gdshaderinc).
const MAP := 192
## How far round the feet a person treads the grass, in world units, at scale 1.
const RADIUS := 0.6
## Seconds until trodden grass stands up again (TRAMPLE_LIFE in trample.gdshaderinc).
const LIFE := 9.0
## Directions a push is kept in (TRAMPLE_DIRS in trample.gdshaderinc).
const DIRS := 16
## The map is sent to the renderer at most this often, in seconds, for what nobody
## waits to see (the window moving on, grass standing up again).
const FLUSH := 0.15
## Grass newly trodden is sent at once, unless the map went less than this long ago
## (seconds; as Tracks.SOON), so it bends under the foot, not after it.
const SOON := 0.05
## The clock the stamps are made with counts this many ticks a second (TRAMPLE_TICKS in
## grass.gdshader), so a parted pad's glide starts where it is to the 16th of a second...
const TICKS := 16.0
## ...and wraps here (a byte of the map): 16 seconds, longer than LIFE + 1.
const WRAP := 256.0
## Seconds a parted pad takes to glide aside (PART_IN in trample.gdshaderinc); it stays out
## HOLD and glides back until LIFE, easing at both ends (`parted`).
const PART_IN := 0.8
## Seconds trodden grass and a parted pad stay out (TRAMPLE_HOLD in trample.gdshaderinc).
const HOLD := 1.0
## The alpha (a byte, under a half) of the texels of a trail's lane.
const LANE := 100

## Where the player is, kept up to date by Tracks.
var focus := Vector3.ZERO
## The map, and under it the fog's parted ways (FogWays).
var image: Image
## The ways parted through the fog on the ground.
var fog: FogWays
var texture: ImageTexture
## Seconds since the start, not wrapped (trample_now is this modulo WRAP).
var elapsed := 0.0
## The world texel at the north-west corner of the window the map covers now.
var _window := Vector2i.ZERO
var _dirty := false
## Grass was trodden since the map was last sent (it goes within SOON).
var _fresh := false
var _since := 0.0
## Seconds since the map was last sent.
var _sent := 0.0
## The stamps not yet expired, oldest first: [when it expires (elapsed), the clock's
## byte when it was laid, its texels (x, z in the map, packed)].
var _living: Array = []
## The lanes' texels, kept (_pattern).
var _patterns := {}


func _init() -> void:
	image = Image.create_empty(MAP, MAP + FogWays.MAP, false, Image.FORMAT_RGBA8)
	fog = FogWays.new(self, MAP)
	texture = ImageTexture.create_from_image(image)
	PixelTextures.set_global("trample_map", texture)
	RenderingServer.global_shader_parameter_set("trample_now", 0.0)


func _process(delta: float) -> void:
	step(delta)


## Moves the clock and the window on by `delta` seconds, clears what has stood up and
## sends the map to the renderer when it changed.
func step(delta: float) -> void:
	elapsed += delta
	RenderingServer.global_shader_parameter_set("trample_now", fmod(elapsed * TICKS, WRAP))
	_follow()
	_since += delta
	_sent += delta
	if _since >= FLUSH:
		_since = 0.0
		_expire()
		if fog.step(focus):
			_dirty = true
	if _dirty and (_sent >= FLUSH or (_fresh and _sent >= SOON)):
		_dirty = false
		_fresh = false
		_sent = 0.0
		texture.update(image)


## The window's north-west world texel for a player at `at`.
static func corner(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x * TEXELS), floori(at.z * TEXELS)) - Vector2i(MAP / 2, MAP / 2)


## Moves the window with the player, clearing the rows and columns it leaves behind.
func _follow() -> void:
	var now := corner(focus)
	var d := now - _window
	if d == Vector2i.ZERO:
		return
	if absi(d.x) >= MAP or absi(d.y) >= MAP:
		image.fill_rect(Rect2i(0, 0, MAP, MAP), Color(0, 0, 0, 0))
	else:
		if d.x != 0:
			_clear_band(mini(_window.x, now.x) + (MAP if d.x > 0 else 0), absi(d.x), true)
		if d.y != 0:
			_clear_band(mini(_window.y, now.y) + (MAP if d.y > 0 else 0), absi(d.y), false)
	_window = now
	_dirty = true


func _clear_band(start: int, count: int, columns: bool) -> void:
	var from := posmod(start, MAP)
	var first := mini(count, MAP - from)
	for part: Vector2i in [Vector2i(from, first), Vector2i(0, count - first)]:
		if part.y <= 0:
			continue
		var rect := Rect2i(part.x, 0, part.y, MAP) if columns else Rect2i(0, part.x, MAP, part.y)
		image.fill_rect(rect, Color(0, 0, 0, 0))


## Clears the stamps whose time is over, the texels of each that are LIFE old (a later
## stamp laid on one keeps it; a parted pad's stamp may be set back): the clock the map
## keeps wraps, and an old stamp would come back.
func _expire() -> void:
	while not _living.is_empty() and _living[0][0] <= elapsed:
		var gone: Array = _living.pop_front()
		for packed: int in gone[2]:
			var x := packed % MAP
			var z := packed / MAP
			var was := image.get_pixel(x, z)
			if was.a > 0.5 and _age(was) >= LIFE:
				image.set_pixel(x, z, Color(0, 0, 0, 0))
				_dirty = true


## The clock's byte now (the stamp a texel trodden now gets).
func _stamp() -> int:
	return int(fmod(elapsed * TICKS, WRAP))


## Seconds since the texel `was` (of the map) was stamped.
func _age(was: Color) -> float:
	return fmod(elapsed * TICKS - roundi(was.r * 255.0) + WRAP * 2.0, WRAP) / TICKS


## Treads the grass round `feet` (the middle of the body on the ground), walking toward
## `heading` (x east, y south), over a disc `scale` times a person's: the tufts in the
## middle are laid forward, those at its edge aside, away from the path, and less.
func tread(feet: Vector3, heading: Vector2, scale: float) -> void:
	if heading.length_squared() < 0.0001:
		return
	var f := heading.normalized()
	var radius := RADIUS * scale
	var reach := ceili(radius * TEXELS)
	var centre := Vector2i(floori(feet.x * TEXELS), floori(feet.z * TEXELS))
	var stamp := _stamp()
	var level := posmod(roundi(feet.y / WorldData.CELL), 256)
	var texels := PackedInt32Array()
	for dz in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var t := centre + Vector2i(dx, dz)
			if t.x < _window.x or t.y < _window.y or t.x >= _window.x + MAP or t.y >= _window.y + MAP:
				continue
			var o := Vector2((t.x + 0.5) / TEXELS - feet.x, (t.y + 0.5) / TEXELS - feet.z)
			var d := o.length() / radius
			if d > 1.0:
				continue
			var side := o - f * o.dot(f)
			var push := f + side / radius * 1.6
			var dir := posmod(roundi(atan2(push.y, push.x) / (TAU / DIRS)), DIRS)
			# Three strengths: full in the middle, less toward the edge.
			var strength := clampi(3 - floori(d * 2.0), 1, 3)
			var at := Vector2i(posmod(t.x, MAP), posmod(t.y, MAP))
			# In the lane of a trail it lies already.
			if _in_lane(image.get_pixelv(at)):
				continue
			image.set_pixelv(at, Color8(stamp, dir + DIRS * strength, level, 255))
			texels.append(at.y * MAP + at.x)
	if texels.is_empty():
		return
	_living.append([elapsed + LIFE + 1.0, stamp, texels])
	_dirty = true
	_fresh = true


## Whether texel `was` of the map is of a trail's lane.
static func _in_lane(was: Color) -> bool:
	return was.a > 0.0 and was.a < 0.5


## Lays the grass over in the lane of a trail round `at` (on the ground), along `way` (x east, y south) and aside at its
## edges, `radius` world units each way, `low` (0..1) how far down: till `lift`, whoever steps there.
func lay(at: Vector3, way: Vector2, radius: float, low: float) -> void:
	var centre := Vector2i(floori(at.x * TEXELS), floori(at.z * TEXELS))
	var mark := Color8(roundi(low * 255.0), 0, posmod(roundi(at.y / WorldData.CELL), 256), LANE)
	for p: Vector3i in _pattern(radius, posmod(roundi(way.angle() / (TAU / DIRS)), DIRS)):
		mark.g8 = p.z
		image.set_pixel(posmod(centre.x + p.x, MAP), posmod(centre.y + p.y, MAP), mark)
	_dirty = true


## The lane laid round `at` is gone: the grass there stands up again as after a step, or (`at_once`) is up already.
func lift(at: Vector3, radius: float, at_once: bool) -> void:
	var centre := Vector2i(floori(at.x * TEXELS), floori(at.z * TEXELS))
	var stamp := _stamp()
	var texels := PackedInt32Array()
	for p: Vector3i in _pattern(radius, 0):
		var t := Vector2i(posmod(centre.x + p.x, MAP), posmod(centre.y + p.y, MAP))
		var was := image.get_pixelv(t)
		if not _in_lane(was):
			continue
		if at_once:
			was = Color(0, 0, 0, 0)
		else:
			was.r8 = stamp
			was.a = 1.0
			texels.append(t.y * MAP + t.x)
		image.set_pixelv(t, was)
	if not texels.is_empty():
		_living.append([elapsed + LIFE + 1.0, stamp, texels])
	_dirty = true


## The texels of a lane `radius` wide each way going the way `dir` (of DIRS): [x, z off its middle, their g: the way the
## grass is pushed there and DIRS times how hard].
func _pattern(radius: float, dir: int) -> Array:
	var key := Vector2(radius, dir)
	if _patterns.has(key):
		return _patterns[key]
	var out: Array[Vector3i] = []
	var f := Vector2.from_angle(dir * TAU / DIRS)
	var reach := ceili(radius * TEXELS)
	for z in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			var o := Vector2(x, z) / TEXELS
			var off := o.length() / radius
			if off > 1.0:
				continue
			var push := f + (o - f * o.dot(f)) / radius * 1.6
			out.append(Vector3i(x, z, posmod(roundi(push.angle() / (TAU / DIRS)), DIRS) + DIRS * (3 if off < 1.0 else 2)))
	_patterns[key] = out
	return out


## Parts what floats on the water (water lilies, grass.gdshader) round `at` (on the
## surface), moving toward `heading` (x east, y south), over a lane `radius` world units
## wide each way: every texel is pushed straight aside, away from the path, the harder
## the nearer the path it is, so the pads glide apart in front of a swimmer or a boat
## and close again behind it as the stamps age. A pad still out when it is passed again
## keeps its way and goes on from where it is: its strength is the larger of the two
## and its stamp is set back so that `parted` names the same push now, still gliding
## out (it never jumps nor slides back while passed).
func part(at: Vector3, heading: Vector2, radius: float) -> void:
	if heading.length_squared() < 0.0001:
		return
	var f := heading.normalized()
	var reach := ceili(radius * TEXELS)
	var centre := Vector2i(floori(at.x * TEXELS), floori(at.z * TEXELS))
	var level := posmod(roundi(at.y / WorldData.CELL), 256)
	var texels := PackedInt32Array()
	for dz in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var t := centre + Vector2i(dx, dz)
			if t.x < _window.x or t.y < _window.y or t.x >= _window.x + MAP or t.y >= _window.y + MAP:
				continue
			var o := Vector2((t.x + 0.5) / TEXELS - at.x, (t.y + 0.5) / TEXELS - at.z)
			if o.length() > radius:
				continue
			var side := o - f * o.dot(f)
			var off := side.length()
			var away := side / off if off > 0.001 else Vector2(f.y, -f.x)
			var dir := posmod(roundi(atan2(away.y, away.x) / (TAU / DIRS)), DIRS)
			# Three strengths: full on the path, less toward the lane's edge.
			var strength := clampi(ceili((1.0 - off / radius) * 3.0), 1, 3)
			var at_map := Vector2i(posmod(t.x, MAP), posmod(t.y, MAP))
			var was := image.get_pixelv(at_map)
			var age := 0.0
			if was.a > 0.5 and _age(was) < LIFE:
				var g := roundi(was.g * 255.0)
				var push := parted(_age(was)) * float(g / DIRS)
				dir = g % DIRS
				strength = maxi(strength, g / DIRS)
				age = gliding(push / strength)
			var stamp := int(fposmod(floorf(elapsed * TICKS - age * TICKS), WRAP))
			image.set_pixelv(at_map, Color8(stamp, dir + DIRS * strength, level, 255))
			texels.append(at_map.y * MAP + at_map.x)
	if texels.is_empty():
		return
	_living.append([elapsed + LIFE + 1.0, _stamp(), texels])
	_dirty = true
	_fresh = true


## Which way and how far (0..1 of the full drift) what floats at `at` (on the surface) is parted now: the
## twin of trodden(p, true) in trample.gdshaderinc, for a floating thing drawn apart from the grass (a floating
## lantern, GardenDecor) to glide aside with the water lilies round it. Zero off the map or at another level.
func parted_at(at: Vector3) -> Vector2:
	var t := Vector2i(floori(at.x * TEXELS), floori(at.z * TEXELS))
	if t.x < _window.x or t.y < _window.y or t.x >= _window.x + MAP or t.y >= _window.y + MAP:
		return Vector2.ZERO
	var was := image.get_pixelv(Vector2i(posmod(t.x, MAP), posmod(t.y, MAP)))
	if was.a < 0.5:
		return Vector2.ZERO
	var d := fposmod(at.y / WorldData.CELL - roundf(was.b * 255.0) + 128.0, 256.0) - 128.0
	var age := _age(was)
	if absf(d) > 0.6 or age >= LIFE:
		return Vector2.ZERO
	var g := roundi(was.g * 255.0)
	var angle := float(g % DIRS) * TAU / DIRS
	return Vector2(cos(angle), sin(angle)) * float(g / DIRS) / 3.0 * parted(age)


## How far out (0..1) a pad parted `age` seconds ago is: gliding aside over PART_IN,
## out for HOLD, gliding back until LIFE, easing at both ends (trodden in trample.gdshaderinc).
static func parted(age: float) -> float:
	return smoothstep(0.0, PART_IN, age) * (1.0 - smoothstep(PART_IN + HOLD, LIFE, age))


## The age at which a pad gliding aside is `out` (0..1) of the way: `parted` undone.
static func gliding(out: float) -> float:
	if out >= 1.0:
		return PART_IN
	if out <= 0.0:
		return 0.0
	return (0.5 - sin(asin(1.0 - 2.0 * out) / 3.0)) * PART_IN


## The fog parts behind someone at `at` who has just gone `moved` (FogWays.part), sent at once.
func part_fog(at: Vector3, moved: Vector2, scale: float) -> void:
	if fog.part(at, moved, scale):
		_dirty = true
		_fresh = true


## The fog is blown aside round a landing at `at` (FogWays.blow), sent at once.
func blow_fog(at: Vector3, hard: float) -> void:
	if fog.blow(at, hard):
		_dirty = true
		_fresh = true


## Starts the map round `at` (Tracks makes it).
func start(at: Vector3) -> void:
	focus = at
	_window = corner(at)
