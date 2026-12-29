extends Node3D
## The kite of a figure (Player: its `kite` and `kite_air`): a diamond of two coloured cloths on a cross of sticks, a
## tail of bows under it, on a cord from the reel in the hand. It is a thing of its own in the world, not a part of the
## figure (the user's ask of 2026-12-23): a light body with its own place and speed that the wind carries, that the cord
## only keeps from going farther (`_step`). Held against the wind by a taut cord it flies, the steeper the harder
## the wind blows (Clock.storm_wind); walked towards, its cord goes slack and it sinks and drifts on till the cord is
## taut again; pulled along by one running it flies behind them in still air too. In a gale it is pressed low and
## thrashes at the end of its cord. With too little wind, or under a roof, it falls and lies where it fell, however its
## flyer walks about, until the cord drags it. Launched, it takes the cord off the reel as it goes; reeled in, it is
## pulled back to the hand. The numbers are the item's `kite` (content/tools/kite). A picture of the world's pixels
## drawn at the angle it leans at (particle.gdshader), one-pixel cords (fishing_line.gdshader), and its shadow drawn on
## the ground right under it (kite_shadow.gdshader), as dark as the sun is bright there and paler the higher it flies.

const PixelView := preload("res://src/client/common/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Items := preload("res://src/shared/content/items.gd")
const ParticleShader := preload("res://shaders/particle.gdshader")
const LineShader := preload("res://shaders/fishing_line.gdshader")
const ShadowShader := preload("res://shaders/kite_shadow.gdshader")

## The kite's picture: its size in pixels and the height of its cross-stick from the top; it is drawn in a square of
## SIDE pixels, turned by one of TURNS angles round and as narrow as one of FOLDS (its cloth caught edge on).
const WIDE := 11
const TALL := 15
const CROSS := 5
const SIDE := 17
const TURNS := 24
const FOLDS := [1.0, 0.75, 0.5]
## The colours of the sticks, the dark edge round the cloth, and the cord.
const STICK := Color(0.42, 0.29, 0.17)
const EDGE := Color(0.16, 0.11, 0.1)
const CORD := Color(0.93, 0.91, 0.84)
## The pieces the cord is drawn in, and the bows on the tail, each after two pieces of it this long (world units).
const PIECES := 14
const BOWS := 5
const TAIL_PIECE := 0.085
## How near the hand (world units) the cord goes over its figure.
const BY_FIGURE := 2.0
## How fast the air goes in a wind of 1 (Clock.storm_wind), world units a second: one running (4 a second) feels as much.
const WIND_SPEED := 4.0
## How soon the air carries the kite and its tail along (shares of the difference a second), what they weigh, and how much
## of the wind there is by the ground.
const DRAG := 3.0
const WEIGHT := 4.5
const TAIL_DRAG := 3.0
const TAIL_WEIGHT := 5.0
const LOW_WIND := 0.5
## The longest step of its movement, in seconds (a slow frame is walked in a few), and how many a frame at most.
const STEP := 1.0 / 30.0
const STEPS := 4
## The cord let out at the launch and how hard it is thrown, away and up (units a second); how fast the kite takes it off the reel, how fast the slack over SLACK is wound back,
## and how fast it is reeled in (units a second); it is in the hand at IN_HAND.
const LAUNCHED := 2.4
const THROWN := Vector2(5.5, 2.0)
const PAY_OUT := 3.0
const WIND_UP := 1.2
const SLACK := 0.6
const REEL_IN := 6.0
const IN_HAND := 0.35
## How high a step on the ground it is dragged over, and how far over its cord's length it is held by a wall before it is
## pulled over it all the same.
const OVER := 0.3
const CAUGHT := 1.3
## The veer of the wind round it, to a side and up and down (radians): in a light breeze, in a strong wind, in a gale; and
## how fast it goes about them.
const VEER := [0.12, 0.3, 0.75]
const PITCH := [0.05, 0.12, 0.4]
const PACE := [0.8, 1.3, 4.2]
## How far it leans to a side as it flutters (radians) by the same three.
const FLUTTER := [0.08, 0.2, 1.0]
## A gust's tug: how long it pulls, how hard at most (units a second each second), and the seconds between tugs in a
## light breeze (fewer the harder it blows).
const TUG_TIME := 0.7
const TUG_PULL := 9.0
const TUG_EVERY := Vector2(5.0, 11.0)
## The angle it lies at on the ground (radians off upright).
const LYING := 1.25

## How bright the open sky is (Sky.sky_light), set by Main each frame: the kite dims at night.
static var light := 1.0
## How much the sun casts shadows now (shadow_sun), set with `light`: the shadow on the ground goes with it.
static var sun := 1.0
## How dark the shadow under the kite is lying on the ground, and flown as high as its cord lets it (the sun full).
const SHADOW_LOW := 1.0
const SHADOW_HIGH := 0.85
## How high over the ground the shadow is taken in depth over the grass (FireShadows.GRASS_OVER).
const GRASS_OVER := 0.3
## The shader of the shadow's pass over the low things (_over_low), made once.
static var _low_shader: Shader
## The pictures of the kites by their two colours, turn and fold.
static var _frames := {}

var _picture: MeshInstance3D
var _material: ShaderMaterial
var _lines := ImmediateMesh.new()
var _cords: MeshInstance3D
## Its shadow on the ground (kite_shadow.gdshader), and the height of the ground under the kite (world units; NAN
## when it is not known or is water: no shadow), found by `find_ground`.
var _shadow: MeshInstance3D
var _shadow_mat: ShaderMaterial
var _ground := NAN
## Where the middle of the kite is, where its picture is drawn (`fly`), how fast it goes (world units), and the cord off the reel.
var _at := Vector3.ZERO
var _shown := Vector3.ZERO
var _speed := Vector3.ZERO
var _line := LAUNCHED
## The way it went from the hand last, and the world it is in (find_ground; null: the ground is at the feet).
var _way := Vector2(0.0, -1.0)
var _world = null
## How much the air holds it up now, 0..1, and how far it is down on the ground, 0 flying .. 1 lying.
var _held := 0.0
var _down := 0.0
## The wind it has felt of late: it climbs and sinks by this, not by each swing of its own.
var _strength := 0.0
## How it leans on the screen (radians, to the right) and how fast that changes; the picture's turn and fold shown.
var _roll := 0.0
var _roll_speed := 0.0
var _turn := 0
var _fold := 0
## The tail: where each end of its pieces is, and how fast it goes.
var _tail: PackedVector3Array = []
var _tail_speed: PackedVector3Array = []
## The ground's height under the points of the cord (NAN not looked at yet), a few looked at each frame, `_look` the next.
var _under: PackedFloat32Array = []
var _look := 0
var _cloth: Array = [Color("#c8402e"), Color("#f0c040")]
## How far the wind's veer has gone (it goes faster in a harder wind).
var _phase := 0.0
## The gust's tug now: its pull (units a second each second), the seconds it has left, and those till the next one.
var _tug := Vector3.ZERO
var _tug_left := 0.0
var _tug_next := 3.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	top_level = true
	visible = false
	_picture = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * SIDE / PixelView.PIXELS_PER_UNIT
	_material = ShaderMaterial.new()
	_material.shader = ParticleShader
	_material.set_shader_parameter("sky_only", 0.0)
	quad.material = _material
	_picture.mesh = quad
	# The sun's own shadow of a kite high up falls far from it, and near it would double the drawn one: none.
	_picture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_picture.extra_cull_margin = PixelView.CULL_ANYWHERE
	add_child(_picture)
	_cords = MeshInstance3D.new()
	_cords.mesh = _lines
	var m := ShaderMaterial.new()
	m.shader = LineShader
	_cords.material_override = m
	_cords.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cords.extra_cull_margin = PixelView.CULL_ANYWHERE
	add_child(_cords)
	_shadow = MeshInstance3D.new()
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE * 1.5 * float(TALL) / PixelView.PIXELS_PER_UNIT
	_shadow_mat = ShaderMaterial.new()
	_shadow_mat.shader = ShadowShader
	_shadow_mat.set_shader_parameter("size", Vector3(WIDE, TALL, CROSS))
	_shadow_mat.next_pass = _over_low()
	flat.material = _shadow_mat
	_shadow.mesh = flat
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow.extra_cull_margin = PixelView.CULL_ANYWHERE
	_shadow.visible = false
	add_child(_shadow)
	_under.resize(PIECES + 1)
	_rng.randomize()
	_phase = _rng.randf() * 100.0


## How dark the sun's shadows are, 0..1, in `sun_light` (Sky.sun_light) under `clouds` (Clock.clouds, closing the sky
## as Sky does): under thick clouds the others' shadows all but melt, and this one with them.
static func shadow_sun(sun_light: float, clouds: float) -> float:
	return sun_light * (1.0 - 0.6 * clampf((clouds - 0.3) / 0.6, 0.0, 1.0))


## Gives it the world it flies in (WorldData), for the ground, the walls and the roofs round it: before `fly`.
func find_ground(world) -> void:
	_world = world


## The height of the ground (or the water) at world point `p`, not above it by more than a cell; `feet` where there is
## no world to ask. `_ground` is it for the shadow, NAN over water.
func _ground_at(p: Vector3, feet: float) -> float:
	_ground = feet
	if _world == null:
		return feet
	var x := p.x / WorldData.CELL
	var z := p.z / WorldData.CELL
	if _world.chunk_at(floori(x), floori(z)) == null:
		return feet
	var h: float = _world.ground_height(x, z, maxi(floori(p.y / WorldData.CELL) + 1, 0))
	if h >= 0.0:
		_ground = h * WorldData.CELL
		return _ground
	_ground = NAN
	var top := WorldData.top_level(_world.water_col(floori(x), floori(z)))
	return (top + _world.water_top(top)) * WorldData.CELL if top >= 0 else feet


## Whether something keeps the wind off world point `p`.
func _roofed(p: Vector3) -> bool:
	if _world == null:
		return false
	var c := (p / WorldData.CELL).floor()
	return _world.roof_level(int(c.x), int(c.z)) > int(c.y) + 1


## The wind a kite feels at world point `p` of `world` on `clock`: Clock.storm_wind (a
## desert's sand storm where it blows, Clock.dry_wind), none under a roof.
static func air_at(clock, world, p: Vector3) -> float:
	if clock == null or world == null:
		return 0.0
	var c := (p / WorldData.CELL).floor()
	if world.roof_level(int(c.x), int(c.z)) > int(c.y) + 1:
		return 0.0
	return clock.dry_wind() if clock.dry_in(world.biome_at(int(c.x), int(c.z))) else clock.storm_wind


## Flies the kite `kite` (the item's `kite` numbers and colours, {} none in the hand) on a cord from the reel at `hand`
## (world units), its figure's feet at `feet`, in wind `air` (Clock.storm_wind as felt there, 0 under a roof) blowing to
## `to` (a unit vector, x east, y south); not `up`, it is reeled in.
func fly(kite: Dictionary, hand: Vector3, feet: Vector3, air: float, to: Vector2, up := true) -> void:
	if kite.is_empty() or not up and not visible:
		visible = false
		return
	var line: float = kite.get("line", 4.5)
	# Let go, or its flyer all at once somewhere else (a respawn, a teleport).
	if not visible or hand.distance_to(_at) > line * 3.0:
		_launch(hand, to)
	_take_cloth(kite)
	var left := clampf(get_process_delta_time(), 0.0, STEP * STEPS)
	while left > 0.0001:
		var dt := minf(left, STEP)
		left -= dt
		_step(kite, hand, feet, air, to, up, dt)
	if not up and _line <= IN_HAND:
		visible = false
		return
	var turn := roundi(_roll / TAU * TURNS)
	# Its turn changes once it leans well past the half way to the next, so it does not tremble between two.
	if absf(_roll / TAU * TURNS - _turn) > 0.65:
		_turn = turn
	var shape := _picture_frame(_cloth, posmod(_turn, TURNS), _fold)
	if shape != _material.get_shader_parameter("shape"):
		_material.set_shader_parameter("shape", shape)
	PixelView.give(_material, &"light", clampf(light, 0.12, 1.0))
	# Lying, its picture is upright all the same, so it is drawn nearer the viewer and as much higher: the same place
	# on the screen, its lower half before the ground and not in it.
	var near := _down * SIDE * 0.4 / PixelView.PIXELS_PER_UNIT
	_shown = _at + _nearer(near)
	_picture.global_position = _shown
	_cast_shadow(_at, line)
	_draw_cords(hand, _on_kite(CROSS), clampf(air, 0.0, 1.5))


## The way to the viewer by `by` units on the ground and as much up as keeps the place on the screen.
static func _nearer(by: float) -> Vector3:
	return Vector3(-PixelView.up.x * by, by * PixelView.squash / maxf(PixelView.slope, 0.2), -PixelView.up.y * by)


## Lets it go from `hand`, thrown to where the wind blows (`to`).
func _launch(hand: Vector3, to: Vector2) -> void:
	visible = true
	_way = to if to != Vector2.ZERO else Vector2(0.0, -1.0)
	var way := Vector3(_way.x, 0.0, _way.y)
	_at = hand + way * 0.3
	_shown = _at
	_speed = way * THROWN.x + Vector3(0.0, THROWN.y, 0.0)
	_line = LAUNCHED
	_held = 0.0
	_strength = 0.0
	_down = 0.0
	_roll = 0.0
	_roll_speed = 0.0
	_tail.resize(BOWS * 2 + 1)
	_tail_speed.resize(BOWS * 2 + 1)
	for i in _tail.size():
		_tail[i] = _at - Vector3(0.0, TAIL_PIECE * i, 0.0)
		_tail_speed[i] = Vector3.ZERO
	_under.fill(NAN)


## The colours of its cloth: the item's own or the dye's.
func _take_cloth(kite: Dictionary) -> void:
	var own: Array = kite.get("cloth", [])
	var dyed: Array = Items.dye_shades(kite.get("dye", "")) if kite.get("dye", "") != "" else []
	var a: Color = dyed[1] if dyed.size() == 3 else (own[1] if own.size() == 3 else _cloth[0])
	var b: Color = kite.trim if kite.get("trim") is Color else _cloth[1]
	_cloth = [a, b]


## The value of `three` (in a light breeze, a strong wind, a gale) in wind `wind` (0..1 of the kite's range) and gale
## `gale` (0..1 over it).
static func _by_wind(three: Array, wind: float, gale: float) -> float:
	return lerpf(lerpf(three[0], three[1], wind), three[2], gale)


## The angle of its cord over the ground (radians) in wind `air`: low in a light breeze, steep in a strong wind, pressed
## down again by a gale.
static func cord_angle(kite: Dictionary, air: float) -> float:
	var lift: float = kite.get("lift", 0.25)
	var full: float = kite.get("full", 1.6)
	var steep := lerpf(kite.get("low", 25.0), kite.get("high", 65.0), clampf((air - lift) / maxf(full - lift, 0.01), 0.0, 1.0))
	return deg_to_rad(lerpf(steep, kite.get("gale", 24.0), gale_of(kite, air)))


## How much of a gale wind `air` is for the kite, 0..1: none up to its `full`.
static func gale_of(kite: Dictionary, air: float) -> float:
	return smoothstep(0.1, 1.0, air - float(kite.get("full", 1.6)))


## Moves it by `dt` seconds (see `fly`): the air carries it along, the cord holds it, and held against the wind it rises.
func _step(kite: Dictionary, hand: Vector3, feet: Vector3, air: float, to: Vector2, up: bool, dt: float) -> void:
	var full: float = kite.get("line", 4.5)
	var lift: float = kite.get("lift", 0.25)
	var strong: float = kite.get("full", 1.6)
	var roofed := _roofed(_at)
	var blows := 0.0 if roofed else air
	var way := to if to != Vector2.ZERO else _way
	# The wind it feels: what blows, less how fast it goes itself (dragged after one who runs, it feels theirs).
	var felt := Vector2(way.x, way.y) * blows - Vector2(_speed.x, _speed.z) / WIND_SPEED
	var strength := felt.length()
	_strength = lerpf(_strength, strength, 1.0 - exp(-dt * 1.5))
	var wind := clampf((_strength - lift) / maxf(strong - lift, 0.01), 0.0, 1.0)
	var gale := gale_of(kite, _strength)
	_phase += dt * _by_wind(PACE, wind, gale)
	var veer := _by_wind(VEER, wind, gale) * (0.65 * sin(_phase) + 0.35 * sin(_phase * 2.3 + 1.3))
	var pitch := _by_wind(PITCH, wind, gale) * (0.6 * sin(_phase * 0.79 + 0.6) + 0.4 * sin(_phase * 1.7 + 2.0))
	# Held up while there is wind enough (a little less keeps it than lifts it) and the cord is taut.
	var apart := _at - hand
	var far := apart.length()
	var enough := smoothstep(lift * 0.75, lift, strength) if not roofed else 0.0
	_held = lerpf(_held, enough * smoothstep(0.85, 0.98, far / maxf(_line, 0.01)), 1.0 - exp(-dt * 8.0))
	var blown := felt.rotated(veer) * WIND_SPEED * lerpf(LOW_WIND, 1.0, 1.0 - _down)
	var push := Vector3(blown.x, 0.0, blown.y) * DRAG
	var rise := tan(clampf(cord_angle(kite, _strength) + pitch, 0.1, 1.35))
	push.y = lerpf(-WEIGHT - DRAG * _speed.y, strength * WIND_SPEED * DRAG * rise - DRAG * _speed.y, _held)
	_step_tug(wind, gale, way, dt)
	push += _tug * _held
	_speed += push * dt
	var lies := _down > 0.5 and enough < 0.5
	if lies:
		# The ground holds it: only its cord moves it.
		_speed.x = 0.0
		_speed.z = 0.0
	var from := _at
	_at += _speed * dt
	# The cord: taken off the reel by the pull, the slack wound back, or all of it reeled in.
	apart = _at - hand
	far = apart.length()
	if not up:
		_line = maxf(minf(_line, far) - REEL_IN * dt, 0.0)
	elif far > _line:
		_line = minf(full, minf(far, _line + PAY_OUT * dt))
	elif _line - far > SLACK:
		_line -= minf(WIND_UP * dt, _line - far - SLACK)
	if far > _line:
		_at = hand + apart * (_line / far)
	_land(from, hand, feet.y, enough, dt)
	_speed = (_at - from) / dt
	# A pull of the cord is not a throw: it never goes much faster than the wind or its flyer.
	_speed = _speed.limit_length(WIND_SPEED * maxf(blows, 1.2) * 1.3 + THROWN.x * 0.2)
	var flat := Vector2(_at.x - hand.x, _at.z - hand.z)
	if flat.length() > 0.3:
		_way = flat.normalized()
	_lean(hand, wind, gale, strength, dt)
	_step_tail(Vector3(way.x, 0.0, way.y) * blows * WIND_SPEED, feet.y, dt)


## Keeps it over the ground and out of the walls, moved from `from`: it slides along a wall till its cord pulls it over.
func _land(from: Vector3, hand: Vector3, feet: float, enough: float, dt: float) -> void:
	var under := _ground_at(_at, feet)
	if under > _at.y + OVER and _at.distance_to(hand) <= _line * CAUGHT:
		for way: Vector3 in [Vector3(_at.x, _at.y, from.z), Vector3(from.x, _at.y, _at.z), Vector3(from.x, _at.y, from.z)]:
			under = _ground_at(way, feet)
			if under <= way.y + OVER:
				_at = way
				break
	var half := TALL * 0.5 / PixelView.PIXELS_PER_UNIT
	var clear := lerpf(half, 0.03, _down)
	var touches := _at.y <= under + half + 0.05
	_at.y = maxf(_at.y, under + clear)
	_down = move_toward(_down, 1.0 if touches and enough < 0.5 else 0.0, dt * 4.0)


## The gust's tug: now and then it pulls it aside, up or down (the harder the wind, the more often and the harder).
func _step_tug(wind: float, gale: float, way: Vector2, dt: float) -> void:
	_tug_left -= dt
	_tug_next -= dt * (1.0 + 1.5 * wind + 4.0 * gale)
	if _tug_left <= 0.0:
		_tug = Vector3.ZERO
	if _tug_next <= 0.0:
		_tug_next = _rng.randf_range(TUG_EVERY.x, TUG_EVERY.y)
		_tug_left = TUG_TIME
		var side := _rng.randf_range(0.5, 1.0) * (1.0 if _rng.randf() < 0.5 else -1.0)
		_tug = Vector3(-way.y * side, _rng.randf_range(-0.8, 0.5), way.x * side) * TUG_PULL * (0.2 + 0.5 * wind + 0.6 * gale)


## How it leans on the screen: its top away from the hand, over to where it goes, fluttering the more the harder it
## blows; down, over on its side, its cloth stirred by a breeze too weak to lift it.
func _lean(hand: Vector3, wind: float, gale: float, strength: float, dt: float) -> void:
	var apart := _at - hand
	var aside := Vector2(apart.x, apart.z).dot(PixelView.right)
	var over := 0.5 * clampf(atan2(aside, maxf(apart.y, 0.6)), -1.3, 1.3)
	over += clampf(0.16 * Vector2(_speed.x, _speed.z).dot(PixelView.right), -0.5, 0.5)
	over += _by_wind(FLUTTER, wind, gale) * (0.6 * sin(_phase * 3.1) + 0.4 * sin(_phase * 5.3 + 0.7))
	var stir := clampf(strength, 0.0, 0.4) * sin(_phase * 5.0)
	var lying := (LYING if _roll >= 0.0 else -LYING) + stir * 0.6
	var goal := lerpf(over, lying, _down)
	var stiff := lerpf(40.0, 160.0, gale)
	_roll_speed += ((goal - _roll) * stiff - _roll_speed * sqrt(stiff) * 1.3) * dt
	_roll += _roll_speed * dt
	# Its cloth caught edge on for a moment as it thrashes.
	var edge := maxf(gale, 0.35 * _down * clampf(strength / 0.25, 0.0, 1.0)) * absf(sin(_phase * 2.6 + 0.4))
	_fold = 2 if edge > 0.8 else 1 if edge > 0.45 else 0


## The point of the kite `row` rows of its picture under its top, on its long stick, as it leans.
func _on_kite(row: float) -> Vector3:
	var out := (TALL * 0.5 - row - 0.5) / PixelView.PIXELS_PER_UNIT
	var side := sin(_roll) * out
	return _shown + Vector3(PixelView.right.x * side, cos(_roll) * out / maxf(PixelView.slope, 0.2), PixelView.right.y * side)


## Moves the tail by `dt`: each piece hangs from the one before, blown along by `wind` (units a second), and lies on the
## ground where it comes to it.
func _step_tail(wind: Vector3, feet: float, dt: float) -> void:
	var under := _ground if not is_nan(_ground) else feet
	_tail[0] = _on_kite(TALL - 1)
	var across := Vector3(-wind.z, 0.0, wind.x)
	for i in range(1, _tail.size()):
		var from := _tail[i]
		var v := _tail_speed[i]
		var air := wind * lerpf(1.0, LOW_WIND, _down) + across * (0.45 * sin(_phase * 4.0 - i * 0.8))
		v += ((air - v) * TAIL_DRAG - Vector3(0.0, TAIL_WEIGHT, 0.0)) * dt
		var p := from + v * dt
		var on_ground := p.y <= under + 0.03
		if on_ground:
			p = Vector3(lerpf(p.x, from.x, _down), under + 0.03, lerpf(p.z, from.z, _down))
		var d := p - _tail[i - 1]
		var long := d.length()
		p = _tail[i - 1] + (d * (TAIL_PIECE / long) if long > 0.0001 else Vector3(0.0, -TAIL_PIECE, 0.0))
		_tail[i] = p
		_tail_speed[i] = ((p - from) / dt).limit_length(12.0)


## The shadow on the ground under the kite at `at` (its middle), on a
## cord `line` long: on the ground found (_ground_at), as dark as the sun is bright
## and paler the higher it flies; none at night or over water.
func _cast_shadow(at: Vector3, line: float) -> void:
	var ground := _ground
	var strength := clampf(sun, 0.0, 1.0)
	if strength <= 0.02 or is_nan(_ground):
		_shadow.visible = false
		return
	var px := 1.0 / PixelView.PIXELS_PER_UNIT
	var high := clampf((at.y - TALL * 0.5 * px - ground) / maxf(line, 0.5), 0.0, 1.0)
	strength *= lerpf(SHADOW_LOW, SHADOW_HIGH, high)
	# Lying on it the kite hides it but for a pixel to the right and below.
	var off := (PixelView.right - PixelView.up) * px * _down
	var spot := Vector3(at.x + off.x, ground, at.z + off.y)
	var angle := TAU * _turn / TURNS
	_shadow.visible = true
	_shadow.global_position = spot
	for m: ShaderMaterial in [_shadow_mat, _shadow_mat.next_pass]:
		m.set_shader_parameter("center", spot)
		m.set_shader_parameter("strength", strength)
		m.set_shader_parameter("lean", Vector3(cos(angle), sin(angle), FOLDS[_fold]))


## The pass of the shadow over what is drawn low (stencil 2: the grass, the snowdrifts, the boats), as high over
## the ground in depth as FireShadows' wedges over the grass (GRASS_OVER): the first pass, on the ground, leaves them
## out, and drawn on the ground alone the grass hid it in a meadow.
static func _over_low() -> ShaderMaterial:
	if _low_shader == null:
		_low_shader = Shader.new()
		_low_shader.code = ShadowShader.code.replace("stencil_mode read, compare_not_equal, 2;",
			"stencil_mode read, compare_equal, 2;")
	var mat := ShaderMaterial.new()
	mat.shader = _low_shader
	mat.set_shader_parameter("size", Vector3(WIDE, TALL, CROSS))
	mat.set_shader_parameter("lift", GRASS_OVER)
	return mat


## The cord from the reel in `hand` to the cross of the kite (`tie`), slack by what is off the reel over the way between
## them and lying on the ground where it comes to it, a little tighter the harder the wind (`air`) blows; and the tail
## with its bows.
func _draw_cords(hand: Vector3, tie: Vector3, air: float) -> void:
	PixelView.give(_cords.material_override, &"sky", Vector3.ONE * clampf(light, 0.12, 1.0))
	var far := hand.distance_to(tie)
	var loose := maxf(_line - far, 0.0)
	# A hanging cord this much longer than the way hangs so deep at its middle.
	var sag := maxf(sqrt(0.375 * far * loose), lerpf(0.09, 0.02, clampf(air, 0.0, 1.0)) * far)
	var aside := Vector3(-_way.y, 0.0, _way.x)
	var points: PackedVector3Array = [hand]
	for i in range(1, PIECES + 1):
		var k := float(i) / PIECES
		var p := hand.lerp(tie, k) - Vector3(0.0, sag * 4.0 * k * (1.0 - k), 0.0)
		var under := _under[i]
		if not is_nan(under) and p.y < under + 0.03 and i < PIECES:
			# On the ground the rest of the slack lies in bends.
			p += aside * sin(k * TAU * 1.5) * minf(loose, 1.5) * 0.25
			p.y = under + 0.03
		points.append(p)
	for i in 3:
		_look = _look % PIECES + 1
		_under[_look] = _under_cord(points[_look], hand.y)
	_lines.clear_surfaces()
	_lines.surface_begin(Mesh.PRIMITIVE_LINES)
	# Near the hand it is drawn before the figure, whichever hand and side it is on: hidden behind the body and seen again
	# over the hair, it looked tied to the head.
	for i in PIECES + 1:
		var by := points[i] - hand
		if by.length() < BY_FIGURE:
			points[i] += _nearer(maxf(Vector2(by.x, by.z).dot(PixelView.up), 0.0) + 0.15)
	for i in PIECES:
		_draw_piece(points[i], points[i + 1], CORD)
	# The tail, a bow after every second piece: a short stroke across it in the kite's colours.
	var side := Vector3(PixelView.right.x, 0.0, PixelView.right.y) * 1.5 / PixelView.PIXELS_PER_UNIT
	var foot := _on_kite(TALL - 1)
	var shift := foot - _tail[0] if not _tail.is_empty() else Vector3.ZERO
	for i in range(1, _tail.size()):
		# Drawn from the foot as it is drawn.
		var p := _tail[i] + shift
		_draw_piece(_tail[i - 1] + shift, p, CORD)
		if i % 2 == 0:
			_draw_piece(p - side, p + side, _cloth[0 if i % 4 == 0 else 1])
	_lines.surface_end()


func _draw_piece(a: Vector3, b: Vector3, c: Color) -> void:
	_lines.surface_set_color(c)
	_lines.surface_add_vertex(a)
	_lines.surface_set_color(c)
	_lines.surface_add_vertex(b)


## The height of the ground under point `p` of the cord, looked for from the level of the hand (`from`) down; NAN where
## there is no world, or over water.
func _under_cord(p: Vector3, from: float) -> float:
	if _world == null:
		return NAN
	var h: float = _world.ground_height(p.x / WorldData.CELL, p.z / WorldData.CELL, maxi(floori(maxf(p.y, from) / WorldData.CELL), 0))
	return h * WorldData.CELL if h >= 0.0 else NAN


## The picture of a kite of colours `cloth` at turn `turn` (of TURNS) and fold `fold` (FOLDS).
static func _picture_frame(cloth: Array, turn: int, fold: int) -> ImageTexture:
	var key := [cloth[0], cloth[1], turn, fold]
	if not _frames.has(key):
		_frames[key] = ImageTexture.create_from_image(picture(cloth[0], cloth[1], TAU * turn / TURNS, FOLDS[fold]))
	return _frames[key]


## The kite drawn in a square of SIDE pixels: a diamond, its top leaning `angle` radians to the right, `narrow` of its
## width, of cloth `a` (top left and bottom right) and `b` (the others) on a cross of sticks, with a dark edge.
static func picture(a: Color, b: Color, angle := 0.0, narrow := 1.0) -> Image:
	var img := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var mid := (WIDE - 1) / 2.0
	var centre := (SIDE - 1) / 2.0
	var c := cos(angle)
	var s := sin(angle)
	# Each pixel in the upright kite: x from its long stick, y from its cross-stick down, and whether it is on it.
	var spots: PackedVector2Array = []
	var inside: PackedByteArray = []
	for y in SIDE:
		for x in SIDE:
			var dx := x - centre
			var dy := y - centre
			var p := Vector2((dx * c + dy * s) / narrow, dy * c - dx * s + (TALL - 1) / 2.0)
			var half := mid * (p.y / CROSS if p.y <= CROSS else (TALL - 1 - p.y) / (TALL - 1 - CROSS))
			spots.append(Vector2(p.x, p.y - CROSS))
			inside.append(1 if p.y > -0.4 and p.y < TALL - 0.6 and absf(p.x) <= half + 0.35 / narrow else 0)
	for y in SIDE:
		for x in SIDE:
			var i := y * SIDE + x
			if inside[i] == 0:
				continue
			var p := spots[i]
			var edge := x == 0 or y == 0 or x == SIDE - 1 or y == SIDE - 1 \
				or inside[i - 1] + inside[i + 1] + inside[i - SIDE] + inside[i + SIDE] < 4
			var col := b
			if edge:
				col = EDGE
			elif absf(p.x) * narrow < 0.5 or absf(p.y) < 0.5:
				col = STICK
			elif (p.x < 0.0) == (p.y < 0.0):
				col = a
			img.set_pixel(x, y, col)
	return img
