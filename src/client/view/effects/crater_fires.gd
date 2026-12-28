extends Node3D
## The blue fires round a volcano's crater by night, as on Ijen in Java: here and there on the ground round the molten
## rock of a crater open to the sky (LavaVents finds the craters near the view) burning gas comes out of the cracks, a
## flame in the colour of the ground's material (its `rim_flame`: burning sulphur's blue). By day they do not show. A
## fire has its place by the cell it burns on, so it is the same every night and for everyone, and burns where that
## ground lies bare. All of them are the specks of one emitter; a few lights stand at the nearest (GlowLights).

const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const GlowLights := preload("res://src/client/view/light/glow_lights.gd")

const CELL := WorldData.CELL
## A pixel of the world, in world units (Effects.PX).
const PX := 1.0 / 16.0
## The fires stand one at most on a square of GRID by GRID cells, on SHARE of the squares by the edge of the molten rock
## (x) and at the far edge of the ring RING cells wide round it (y).
const GRID := 3
const SHARE := Vector2(1.0, 0.5)
const RING := 7.0
## How many burn at once at most, the specks of a flame's thickest, and the seconds one lives.
const MOST := 28
const SPECKS := 44
const LIFE := 0.55
## How many times a second the specks move: a crater in full flame has a thousand of them, and at 60 frames a second this
## halves their cost, while a speck goes less than a pixel a step.
const STEPS := 30
## How wide a flame's foot is (world units, half of it), and the points it is made of: as many as it is big.
const FOOT := 0.17
const POINTS := Vector2i(5, 8)
## The ground is looked over again this often (seconds), SQUARES of it a frame.
const LOOK_EVERY := 3.0
const SQUARES := 16
## The lights: how far one shines, how bright, how near each other fires share one, how much and how fast it flickers.
## Faint: the few lights go from fire to fire as the view moves, and a bright one would be seen to jump.
const LIGHT_REACH := 2.4
const LIGHT_ENERGY := Vector2(0.35, 0.6)
const LIGHT_APART := 1.6
const FLICKER := Vector2(0.16, 8.0)
## How dark it has to be for them to show (0..1 of the night).
const DARK := 0.02

## The flames of all the fires, and their lights.
var flames: CPUParticles3D
var glow: GlowLights
## Where the fires burn (world units), and the colour of their light.
var spots := PackedVector3Array()
var tint := Color(0.0, 0.0, 0.0, 0.0)
## A place held as a crater's middle whatever lies there, its ring burning on any ground (the benchmark's case), INF for
## none.
var held := Vector3.INF
var _fx
## The squares still to look over, each [x, z, the crater's middle, its radius] in cells; what was found so far of them.
var _squares: Array = []
var _found: Array = []
var _found_tint := Color(0.0, 0.0, 0.0, 0.0)
var _wait := 0.0
## The craters looked round last, and the chunk the lights' spots are noted by.
var _seen: Array = []
var _key := Vector2i.ZERO


## Makes the emitter with `fx` (Effects: _emitter, flame_ramp, _fogged).
func setup(fx) -> void:
	_fx = fx
	flames = fx._emitter(SPECKS, LIFE, Vector2(PX, PX), 1.0)
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	flames.direction = Vector3.UP
	flames.spread = 15.0
	flames.initial_velocity_min = 0.5
	flames.initial_velocity_max = 1.5
	flames.gravity = Vector3(0.0, 0.4, 0.0)
	flames.fixed_fps = STEPS
	fx._fogged(flames)
	glow = GlowLights.new()
	glow.reach = LIGHT_REACH
	glow.energy = LIGHT_ENERGY
	glow.apart = LIGHT_APART
	glow.breath = FLICKER
	glow.under_snow = false
	add_child(glow)


## Burns by the dark of `sky` (sky.gd) round the craters `vents` (LavaVents) found in `world`; `view` is the screen-plane
## middle, `clock` the game's clock.
func update(delta: float, view: Vector2, vents, world, sky, clock) -> void:
	var night := smoothstep(0.6, 0.15, sky.daylight)
	var craters := _craters(vents)
	if night <= DARK or craters.is_empty():
		if flames.emitting or not spots.is_empty():
			_show([], tint)
		_squares.clear()
		_found.clear()
		_wait = 0.0
		_seen = []
		return
	if craters != _seen:
		_seen = craters
		_wait = 0.0
		_squares.clear()
	_look(delta, craters, world)
	flames.color = Color(1.0, 1.0, 1.0, night)
	glow.update(delta, view, sky, clock)


## The craters whose rings may burn, each [its middle (world units), its radius (world units)].
func _craters(vents) -> Array:
	if held != Vector3.INF:
		return [[held, 0.0]]
	var out := []
	for i in vents.places.size():
		if vents.places[i] != Vector3.INF:
			out.append([vents.places[i], vents.rims[i]])
	return out


## Looks over the ground round `craters` a few squares a frame, all of it anew every LOOK_EVERY seconds, and shows the
## fires found once all of it was seen.
func _look(delta: float, craters: Array, world) -> void:
	_wait -= delta
	if _squares.is_empty():
		if _wait > 0.0:
			return
		_wait = LOOK_EVERY
		_found.clear()
		for c: Array in craters:
			_add_squares(c)
	for n in mini(SQUARES, _squares.size()):
		_look_at(_squares.pop_back(), world)
	if _squares.is_empty():
		_found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		_show(_found.slice(0, MOST), _found_tint)


## The squares of the ring round crater `c` ([middle, radius], world units) that a fire may stand on.
func _add_squares(c: Array) -> void:
	var mid := Vector2(c[0].x, c[0].z) / CELL
	var rim: float = c[1] / CELL
	var out := rim + RING
	for sz in range(floori((mid.y - out) / GRID), floori((mid.y + out) / GRID) + 1):
		for sx in range(floori((mid.x - out) / GRID), floori((mid.x + out) / GRID) + 1):
			var h := hash(Vector2i(sx, sz))
			var at := Vector2i(sx * GRID + h % GRID, sz * GRID + (h >> 8) % GRID)
			var far := (Vector2(at) + Vector2(0.5, 0.5)).distance_to(mid) - rim
			var share := lerpf(SHARE.x, SHARE.y, clampf(far / RING, 0.0, 1.0))
			if far > 0.5 and far <= RING and float((h >> 16) & 0xFF) / 255.0 < share:
				_squares.append([h, at.x, at.y])


## Notes the fire on square `s` ([its hash, the cell's x, z]) where the ground of `world` there burns: open to the sky,
## nothing on it.
func _look_at(s: Array, world) -> void:
	var y: int = world.roof_level(s[1], s[2])
	if y < 0 or world.get_cell(s[1], y + 1, s[2]) != Mat.AIR:
		return
	var m: int = world.get_cell(s[1], y, s[2])
	var flame: Variant = Mat.rim_flames[m] if m < Mat.rim_flames.size() else null
	if held != Vector3.INF and flame == null:
		flame = Mat.rim_flames.filter(func(c: Variant) -> bool: return c != null).front()
	if not flame is Color:
		return
	_found_tint = flame
	var h: int = s[0]
	_found.append([h, (Vector3(s[1], y + 1, s[2]) + Vector3(0.2 + 0.6 * float((h >> 4) & 0xF) / 15.0, 0.1,
		0.2 + 0.6 * float((h >> 12) & 0xF) / 15.0)) * CELL])


## The fires `fires` ([hash, place]) burn from now on in the light of `color`, none when it is empty.
func _show(fires: Array, color: Color) -> void:
	var at := PackedVector3Array()
	for f: Array in fires:
		at.append(f[1])
	if at == spots and color == tint:
		return
	spots = at
	if color != tint:
		tint = color
		flames.color_ramp = _fx.flame_ramp(color)
		glow.tint(color)
	# Noted by the chunk of the first of them (GlowLights passes over the chunks far off the view).
	glow.set_spots(_key, PackedVector3Array())
	if not at.is_empty():
		_key = Vector2i((Vector2(at[0].x, at[0].z) / (WorldData.CHUNK * CELL)).floor())
		glow.set_spots(_key, at)
	flames.emitting = not at.is_empty()
	if at.is_empty():
		return
	# Each flame a handful of points of its foot, the bigger the more: a speck starts at any of them.
	var points := PackedVector3Array()
	for f: Array in fires:
		var h: int = f[0]
		for i in range(POINTS.x + (h >> 20) % (POINTS.y - POINTS.x + 1)):
			var turn := float(hash(h + i) % 628) / 100.0
			points.append(f[1] - at[0] + Vector3(cos(turn), 0.0, sin(turn)) * FOOT * sqrt(float(i) / POINTS.y))
	flames.position = at[0]
	flames.emission_points = points
	flames.amount = maxi(points.size() * SPECKS / POINTS.y, 1)
