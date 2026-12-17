extends Node3D
## The kite of a figure (Player: its `kite` and `kite_air`), drawn while it holds one: a
## diamond of two coloured cloths on a cross of sticks, a tail of bows under it, flown on a
## cord from the hand. It flies downwind of the figure, the higher the harder the wind
## blows (Clock.storm_wind), and sways and tugs the more; in still air or under a roof it
## falls and lies on the ground at the end of its cord. The numbers are the item's `kite`
## (content/tools/kite). A picture of the world's pixels, upright (particle.gdshader), and
## one-pixel cords (fishing_line.gdshader).

const PixelView := preload("res://src/client/view/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Items := preload("res://src/shared/content/items.gd")
const ParticleShader := preload("res://shaders/particle.gdshader")
const LineShader := preload("res://shaders/fishing_line.gdshader")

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
## second), and how long it sways one way and back, in seconds.
const CLIMB := 0.35
const FALL := 0.45
const SWAY := 2.6

## How bright the open sky is (Sky.sky_light), set by Main each frame: the kite dims at night.
static var light := 1.0
## The pictures of the kites by their two colours and frame.
static var _frames := {}

var _picture: MeshInstance3D
var _material: ShaderMaterial
var _lines := ImmediateMesh.new()
var _cords: MeshInstance3D
## How high the kite flies, 0 lying on the ground .. 1 as high as its cord lets it, and
## the way it flies to (x east, y south), moving smoothly.
var _rise := 0.0
var _way := Vector2(0.0, -1.0)
var _cloth: Array = [Color("#c8402e"), Color("#f0c040")]
## Seconds it has flown, on the frames' clock (the shots' fixed frames too).
var _time := 0.0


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
	_picture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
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
	# It sways across the wind and dips along its cord, more the harder it blows; in a gale
	# it darts.
	var across := Vector2(-_way.y, _way.x)
	var swing := sin(now * TAU / SWAY) + 0.4 * sin(now * TAU / (SWAY * 0.37) + 1.3)
	var gale := clampf(air - full, 0.0, 1.0)
	var sway := (0.25 + 0.5 * wind + 0.8 * gale) * swing * minf(_rise / 0.35, 1.0)
	var dip := (0.1 + 0.25 * gale) * sin(now * 1.7 + 0.6) * minf(_rise / 0.35, 1.0)
	var flat := Vector2(feet.x, feet.z) + _way * reach + across * sway
	var half := TALL * 0.5 / PixelView.PIXELS_PER_UNIT
	var at := Vector3(flat.x, feet.y + maxf(height + dip, 0.0) + half, flat.y)
	_picture.global_position = at
	# Its lean: the way it sways to now, seen on the screen.
	var swaying := cos(now * TAU / SWAY) * across.dot(PixelView.right)
	var frame := 1
	if _rise > 0.05 and absf(swaying) > 0.45:
		frame = 0 if swaying < 0.0 else 2
	var shape := _picture_frame(cloth, frame)
	if shape != _material.get_shader_parameter("shape"):
		_material.set_shader_parameter("shape", shape)
	_material.set_shader_parameter("light", clampf(light, 0.12, 1.0))
	var px := 1.0 / PixelView.PIXELS_PER_UNIT
	_draw_cords(hand, at + Vector3(0.0, (TALL * 0.5 - CROSS - 0.5) * px, 0.0), at - Vector3(0.0, half - px, 0.0), wind, now)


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
			p += across * sin(now * (4.0 + 3.0 * wind) - k * 0.9) * 0.02 * k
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
