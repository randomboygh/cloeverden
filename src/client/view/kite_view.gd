extends Node3D
## The kite of a figure (Player: its `kite` and `kite_air`), drawn while it holds one: a
## diamond of two coloured cloths on a cross of sticks, a tail of bows under it, flown on a
## cord from the hand. It flies downwind of the figure, the higher the harder the wind
## blows (Clock.storm_wind), and drifts slowly across the wind and up and down, the more the
## harder it blows; now and then a gust tugs it aside or up or down at once and it eases
## back (the stronger the wind, the more often and the harder); in still air or under a roof it
## falls and lies on the ground at the end of its cord. The numbers are the item's `kite`
## (content/tools/kite). A picture of the world's pixels, upright (particle.gdshader), one-pixel
## cords (fishing_line.gdshader), and its shadow drawn on the ground right under it (kite_shadow.gdshader), as dark
## as the sun is bright there and paler the higher it flies.

const PixelView := preload("res://src/client/view/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Items := preload("res://src/shared/content/items.gd")
const ParticleShader := preload("res://shaders/particle.gdshader")
const LineShader := preload("res://shaders/fishing_line.gdshader")
const ShadowShader := preload("res://shaders/kite_shadow.gdshader")

## The kite's picture: its size in pixels, the height of its cross-stick from the top, and
## the frames of its sway (leaning left, upright, leaning right, by pixels its top lies
## over from its bottom).
const WIDE := 11
const TALL := 15
const CROSS := 5
const LEANS := [-1, 0, 1]
## The colours of the sticks, the dark edge round the cloth, and the cord.
const STICK := Color(0.42, 0.29, 0.17)
const EDGE := Color(0.16, 0.11, 0.1)
const CORD := Color(0.93, 0.91, 0.84)
## The pieces the cord is drawn in, and the bows on the tail.
const PIECES := 10
const BOWS := 5
## How fast the kite climbs and falls towards where the wind holds it (shares of the way a
## second), and how long its slow drift takes to sway one way and back, in seconds.
const CLIMB := 0.35
const FALL := 0.45
const SWAY := 7.3
## A gust's tug: seconds to jerk the kite over (gathering speed and slowing at the end), and the shortest and longest seconds it takes
## to ease back; the seconds between tugs in a light breeze (fewer the harder it blows).
const TUG_JERK := 0.8
const TUG_EASE := Vector2(2.0, 4.0)
const TUG_EVERY := Vector2(6.0, 14.0)
## How fast across the screen (units a second) it must move to lean, and to stand up again.
const LEAN_ON := 0.3
const LEAN_OFF := 0.12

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
## The pictures of the kites by their two colours and frame.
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
## How high the kite flies, 0 lying on the ground .. 1 as high as its cord lets it, and
## the way it flies to (x east, y south), moving smoothly.
var _rise := 0.0
var _way := Vector2(0.0, -1.0)
var _cloth: Array = [Color("#c8402e"), Color("#f0c040")]
## Seconds it has flown, on the frames' clock (the shots' fixed frames too).
var _time := 0.0
## The gust's tug now (x across the wind, y up, units): where it set out from, where it
## jerks to, when it began, how long it eases back, and when the next one comes.
var _tug_from := Vector2.ZERO
var _tug_to := Vector2.ZERO
var _tug_at := -100.0
var _tug_ease := 3.0
var _tug_next := 4.0
## Where across the wind it was last frame, its speed that way (smoothed), and its lean frame.
var _last_across := 0.0
var _speed := 0.0
var _frame := 1
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	top_level = true
	visible = false
	_picture = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(WIDE, TALL) / PixelView.PIXELS_PER_UNIT
	_material = ShaderMaterial.new()
	_material.shader = ParticleShader
	_material.set_shader_parameter("sky_only", 0.0)
	quad.material = _material
	_picture.mesh = quad
	# The sun's own shadow of a kite high up falls far from it, and near it would double the drawn one: none.
	_picture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_picture.extra_cull_margin = 16.0
	add_child(_picture)
	_cords = MeshInstance3D.new()
	_cords.mesh = _lines
	var m := ShaderMaterial.new()
	m.shader = LineShader
	_cords.material_override = m
	_cords.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cords.extra_cull_margin = 16.0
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
	_shadow.extra_cull_margin = 16.0
	_shadow.visible = false
	add_child(_shadow)
	_rng.randomize()


## How dark the sun's shadows are, 0..1, in `sun_light` (Sky.sun_light) under `clouds` (Clock.clouds, closing the sky
## as Sky does): under thick clouds the others' shadows all but melt, and this one with them.
static func shadow_sun(sun_light: float, clouds: float) -> float:
	return sun_light * (1.0 - 0.6 * clampf((clouds - 0.3) / 0.6, 0.0, 1.0))


## Finds the height of the ground under the kite in `world` (WorldData), for its shadow: once a frame, before `fly`.
func find_ground(world) -> void:
	if not visible or world == null:
		_ground = NAN
		return
	var p := _picture.global_position
	var h: float = world.ground_height(p.x / WorldData.CELL, p.z / WorldData.CELL)
	_ground = h * WorldData.CELL if h >= 0.0 else NAN


## The wind a kite feels at world point `p` of `world` on `clock`: Clock.storm_wind (a
## desert's sand storm where it blows, Clock.dry_wind), none under a roof.
static func air_at(clock, world, p: Vector3) -> float:
	if clock == null or world == null:
		return 0.0
	var c := (p / WorldData.CELL).floor()
	if world.roof_level(int(c.x), int(c.z)) > int(c.y) + 1:
		return 0.0
	return clock.dry_wind() if clock.dry_in(world.biome_at(int(c.x), int(c.z))) else clock.storm_wind


## Flies the kite `kite` (the item's `kite` numbers and colours, {} none) from the hand at
## `hand` (world units), its figure's feet at `feet`, in wind `air` (Clock.storm_wind as felt
## there, 0 under a roof) blowing to `to` (a unit vector, x east, y south).
func fly(kite: Dictionary, hand: Vector3, feet: Vector3, air: float, to: Vector2) -> void:
	var dt := clampf(get_process_delta_time(), 0.0, 0.1)
	_time += dt
	var now := _time
	if kite.is_empty():
		if visible:
			visible = false
			_rise = 0.0
		return
	if not visible:
		visible = true
		_rise = 0.0
		_way = to if to != Vector2.ZERO else Vector2(0.0, -1.0)
		dt = 0.0
	var own: Array = kite.get("cloth", [])
	var dyed: Array = Items.dye_shades(kite.get("dye", "")) if kite.get("dye", "") != "" else []
	var a: Color = dyed[1] if dyed.size() == 3 else (own[1] if own.size() == 3 else _cloth[0])
	var b: Color = kite.trim if kite.get("trim") is Color else _cloth[1]
	_cloth = [a, b]
	var cloth := _cloth
	var lift: float = kite.get("lift", 0.25)
	var full: float = kite.get("full", 1.6)
	var line: float = kite.get("line", 4.5)
	var wind := clampf((air - lift) / maxf(full - lift, 0.01), 0.0, 1.0)
	var aloft := air >= lift
	var target := (0.35 + 0.65 * wind) if aloft else 0.0
	_rise = move_toward(_rise, target, dt * (CLIMB if target > _rise else FALL))
	if to != Vector2.ZERO:
		_way = _way.slerp(to, 1.0 - exp(-dt * 0.8)).normalized()
	# The angle of its cord over the ground: low in a light breeze, steep in a strong one.
	var low: float = deg_to_rad(kite.get("low", 25.0))
	var high: float = deg_to_rad(kite.get("high", 65.0))
	var angle := lerpf(low, high, wind) * clampf(_rise / 0.35, 0.0, 1.0)
	var reach := line * cos(angle)
	var height := (hand.y - feet.y) + line * sin(angle)
	if _rise <= 0.001:
		height = 0.0
	# It drifts slowly across the wind and up and down its cord, more the harder it blows;
	# a gust now and then tugs it over at once and it eases back.
	var across := Vector2(-_way.y, _way.x)
	var gale := clampf(air - full, 0.0, 1.0)
	var up := minf(_rise / 0.35, 1.0)
	var swing := 0.75 * sin(now * TAU / SWAY) + 0.25 * sin(now * TAU / (SWAY * 1.63) + 1.3)
	var bob := 0.6 * sin(now * TAU / (SWAY * 1.27) + 0.6) + 0.4 * sin(now * TAU / (SWAY * 0.71) + 2.0)
	var tug := _tug(now, wind, gale, up)
	var side := ((0.25 + 0.5 * wind + 0.8 * gale) * swing + tug.x) * up
	var dip := ((0.1 + 0.2 * wind + 0.25 * gale) * bob + tug.y) * up
	var flat := Vector2(feet.x, feet.z) + _way * reach + across * side
	var half := TALL * 0.5 / PixelView.PIXELS_PER_UNIT
	var at := Vector3(flat.x, feet.y + maxf(height + dip, 0.0) + half, flat.y)
	_picture.global_position = at
	# Its lean: the way it moves across the screen now, held until it all but stops.
	var on_screen := side * across.dot(PixelView.right)
	if dt > 0.0:
		_speed = lerpf(_speed, (on_screen - _last_across) / dt, 1.0 - exp(-dt * 8.0))
	_last_across = on_screen
	if _rise <= 0.05 or absf(_speed) < LEAN_OFF:
		_frame = 1
	elif absf(_speed) > LEAN_ON:
		_frame = 0 if _speed < 0.0 else 2
	var frame := _frame
	var shape := _picture_frame(cloth, frame)
	if shape != _material.get_shader_parameter("shape"):
		_material.set_shader_parameter("shape", shape)
	_material.set_shader_parameter("light", clampf(light, 0.12, 1.0))
	var px := 1.0 / PixelView.PIXELS_PER_UNIT
	_cast_shadow(at, feet, line)
	_draw_cords(hand, at + Vector3(0.0, (TALL * 0.5 - CROSS - 0.5) * px, 0.0), at - Vector3(0.0, half - px, 0.0), wind, now)


## The shadow on the ground under the kite at `at` (the middle of its picture), its figure's feet at `feet`, on a
## cord `line` long: on the ground found (find_ground; the feet's height before it is), as dark as the sun is bright
## and paler the higher it flies; none at night or over water.
func _cast_shadow(at: Vector3, feet: Vector3, line: float) -> void:
	var ground := _ground if not is_nan(_ground) else feet.y
	var strength := clampf(sun, 0.0, 1.0)
	if strength <= 0.02 or (is_nan(_ground) and _rise > 0.05):
		_shadow.visible = false
		return
	var half := TALL * 0.5 / PixelView.PIXELS_PER_UNIT
	var high := clampf((at.y - half - ground) / maxf(line, 0.5), 0.0, 1.0)
	strength *= lerpf(SHADOW_LOW, SHADOW_HIGH, high)
	var spot := Vector3(at.x, ground, at.z)
	_shadow.visible = true
	_shadow.global_position = spot
	for m: ShaderMaterial in [_shadow_mat, _shadow_mat.next_pass]:
		m.set_shader_parameter("center", spot)
		m.set_shader_parameter("strength", strength)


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


## The gust's tug at `now` (x across the wind, y up, units) in wind `wind` (0..1 of the
## kite's range) and gale `gale` (0..1 over it), the kite `up` (0..1) high enough to feel it:
## a quick jerk to a random side and height, easing in and out, then a slow ease back.
func _tug(now: float, wind: float, gale: float, up: float) -> Vector2:
	var t := now - _tug_at
	var v := Vector2.ZERO
	if t < TUG_JERK:
		var k := t / TUG_JERK
		# Quick, but speeding up and slowing down smoothly (smootherstep).
		v = _tug_from.lerp(_tug_to, k * k * k * (k * (6.0 * k - 15.0) + 10.0))
	elif t < TUG_JERK + _tug_ease:
		v = _tug_to * (0.5 + 0.5 * cos(PI * (t - TUG_JERK) / _tug_ease))
	if now >= _tug_next:
		var often := 1.0 + 1.5 * wind + 2.0 * gale
		_tug_next = now + _rng.randf_range(TUG_EVERY.x, TUG_EVERY.y) / often
		if up >= 1.0 and wind > 0.0:
			_tug_from = v
			var hard := 0.25 + 0.4 * wind + 0.55 * gale
			var side := _rng.randf_range(0.6, 1.0) * (1.0 if _rng.randf() < 0.5 else -1.0)
			_tug_to = Vector2(side * hard, _rng.randf_range(-0.8, 0.5) * hard)
			_tug_at = now
			_tug_ease = _rng.randf_range(TUG_EASE.x, TUG_EASE.y)
	return v


## The cord from the hand to the kite, slack the weaker the wind, and the tail of bows
## under the kite, waving.
func _draw_cords(hand: Vector3, tie: Vector3, bottom: Vector3, wind: float, now: float) -> void:
	var dim := clampf(light, 0.12, 1.0)
	var cord := Color(CORD.r * dim, CORD.g * dim, CORD.b * dim)
	_lines.clear_surfaces()
	_lines.surface_begin(Mesh.PRIMITIVE_LINES)
	var sag := lerpf(0.6, 0.15, wind) if _rise > 0.05 else 0.0
	var prev := hand
	for i in range(1, PIECES + 1):
		var k := float(i) / PIECES
		var p := hand.lerp(tie, k) - Vector3(0.0, sag * 4.0 * k * (1.0 - k), 0.0)
		p.y = maxf(p.y, minf(hand.y, tie.y) - 0.6)
		var s := p
		_lines.surface_set_color(cord)
		_lines.surface_add_vertex(prev)
		_lines.surface_set_color(cord)
		_lines.surface_add_vertex(s)
		prev = s
	# The tail: hanging back from the kite's foot along the wind, waving across it; lying
	# straight on the ground when it is down.
	var px := 1.0 / PixelView.PIXELS_PER_UNIT
	var across := Vector3(-_way.y, 0.0, _way.x)
	var back := Vector3(_way.x, 0.0, _way.y)
	var aloft := _rise > 0.05
	prev = bottom
	for i in range(1, BOWS * 2 + 1):
		var k := float(i)
		# Aloft it hangs mostly down under the kite, streaming a little downwind; on the ground it lies downwind.
		var p := bottom + back * ((0.03 if aloft else 0.09) * k) - Vector3(0.0, (0.085 if aloft else 0.0) * k, 0.0)
		if aloft:
			p += across * sin(now * (2.2 + 1.8 * wind) - k * 0.7) * 0.02 * k
		p.y = maxf(p.y, bottom.y - 1.2)
		var s := p
		_lines.surface_set_color(cord)
		_lines.surface_add_vertex(prev)
		_lines.surface_set_color(cord)
		_lines.surface_add_vertex(s)
		if i % 2 == 0:
			# A bow: a short stroke across the tail in the kite's colours.
			var c: Color = _cloth[0 if i % 4 == 0 else 1]
			c = Color(c.r * dim, c.g * dim, c.b * dim)
			var side := Vector3(PixelView.right.x, 0.0, PixelView.right.y) * px * 1.5
			_lines.surface_set_color(c)
			_lines.surface_add_vertex(p - side)
			_lines.surface_set_color(c)
			_lines.surface_add_vertex(p + side)
		prev = s
	_lines.surface_end()


## The picture of frame `frame` (LEANS) of a kite of colours `cloth`.
static func _picture_frame(cloth: Array, frame: int) -> ImageTexture:
	var key := str(cloth) + str(frame)
	if not _frames.has(key):
		_frames[key] = ImageTexture.create_from_image(picture(cloth[0], cloth[1], LEANS[frame]))
	return _frames[key]


## The kite drawn: a diamond, its top `lean` pixels over to the right of its foot, of
## cloth `a` (top left and bottom right) and `b` (the others) on a cross of sticks, with a
## dark edge.
static func picture(a: Color, b: Color, lean: int) -> Image:
	var img := Image.create_empty(WIDE, TALL, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var mid := (WIDE - 1) / 2.0
	var inside := func(x: int, y: int) -> bool:
		if x < 0 or y < 0 or x >= WIDE or y >= TALL:
			return false
		# The column of the long stick at this row, leaning.
		var c := mid + lean * (0.5 - float(y) / (TALL - 1))
		var half: float
		if y <= CROSS:
			half = mid * float(y) / CROSS
		else:
			half = mid * float(TALL - 1 - y) / (TALL - 1 - CROSS)
		return absf(x - c) <= half + 0.35
	for y in TALL:
		var c := mid + lean * (0.5 - float(y) / (TALL - 1))
		for x in WIDE:
			if not inside.call(x, y):
				continue
			var edge: bool = not (inside.call(x - 1, y) and inside.call(x + 1, y) and inside.call(x, y - 1) and inside.call(x, y + 1))
			var col: Color
			if edge:
				col = EDGE
			elif roundi(c) == x or y == CROSS:
				col = STICK
			elif (x < c) == (y < CROSS):
				col = a
			else:
				col = b
			img.set_pixel(x, y, col)
	return img
