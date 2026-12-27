extends MultiMeshInstance3D
## The falling snow (the user's picks, 2026-12-26), in depth: small sharp flakes round the player, swaying down and lying
## a moment where they settle, and nearer the viewer snowflakes with their arms, the nearer the bigger, the softer and
## the faster by. Every flake is worked out by the shader (snowfall.gdshader) from the snow's own clocks and how far the
## wind has carried it, so the CPU moves none, and the air is full of them at once. How many fall and how fast goes by
## how hard it snows (Clock.snowing): a light snow, a snowfall, a blizzard (whose driven flakes are Effects.blizzard's).
## Held by Effects (`snowfall`).

const PixelView := preload("res://src/client/common/pixel_view.gd")
const SnowfallShader := preload("res://shaders/snowfall.gdshader")
const NearFlakes := preload("res://assets/snowflakes.png")

## Flakes round the player at most, and how many fall over a unit of the ground in a snowfall.
const MOST := 3600
const THICK := 1.6
## Flakes near the viewer at most.
const NEAR := 60
## How high over the player's feet they come from, and how far past the view's edges they fall (world units).
const HIGH := 10.0
const PAST := 3.0
## The snow falls from this much of it (Clock.snowing) on.
const FALLS_FROM := 0.02
## The strength of a light snow and of a snowfall (Clock.WEATHERS), the share of the flakes in each and their pace.
const STRONG := Vector2(0.3, 0.6)
const SHARE := Vector2(0.6, 1.0)
const PACE := Vector2(1.0, 1.6)
## The snow is carried this fast by a still air and by a wind of 1, world units a second.
const CARRIED := Vector2(0.1, 0.55)
## Fires and lamps that light the flakes at most, how far round and how brightly on a dark night.
const LAMPS := 4
const LAMP_REACH := 6.0
const LAMP_POWER := 2.2

## Falling as in a snowfall whatever the weather (the benchmark's novelties).
var held := false
## The near flakes fall too (Effects.set_deep).
var deep := true
var _now := 0.0
var _fallen := 0.0
var _carried := Vector2.ZERO
var _near_gone := Vector2.ZERO
var _middle := Vector2.INF
var _mat := ShaderMaterial.new()


func _init() -> void:
	_mat.shader = SnowfallShader
	# After the trees, which are drawn among the transparent things too and would cover the flakes before them.
	_mat.render_priority = 1
	# Drawn far smaller than it is, the picture needs its mipmaps.
	var flakes := NearFlakes.get_image()
	flakes.generate_mipmaps()
	_mat.set_shader_parameter("near_flakes", ImageTexture.create_from_image(flakes))
	var quad := QuadMesh.new()
	quad.material = _mat
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = quad
	many.instance_count = NEAR + MOST
	many.buffer = _strewn()
	many.visible_instance_count = 0
	multimesh = many
	# Placed by the shader, everywhere in the view.
	custom_aabb = AABB(Vector3(-1e6, -1e3, -1e6), Vector3(2e6, 2e3, 2e6))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## What the shader reads of each flake, the near ones first: no turn nor place (a transform's 12 numbers), four randoms (the
## last of a near one its number as a share of them all), its place in its box and whether it is a near one.
static func _strewn() -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var out := PackedFloat32Array()
	for i in NEAR + MOST:
		var near := i < NEAR
		out.append_array([1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0,
			rng.randf(), rng.randf(), rng.randf(), float(i) / NEAR if near else 1.0,
			rng.randf(), rng.randf(), float(near), 0.0])
	return out


## The share of the flakes that fall as hard as `snowing`, and their pace.
static func look_of(snowing: float) -> Vector2:
	if snowing < FALLS_FROM:
		return Vector2(0.0, PACE.x)
	var k := clampf((snowing - STRONG.x) / (STRONG.y - STRONG.x), 0.0, 1.0)
	return Vector2(SHARE.x * minf(snowing / STRONG.x, 1.0) if snowing < STRONG.x else lerpf(SHARE.x, SHARE.y, k), lerpf(PACE.x, PACE.y, k))


## The sides (x, z) of the box round the view, `seen` world units wide and high, that the flakes fill; `up` is the way up
## the picture at the step the camera rests at, so the box stays as it is while the camera turns between two.
static func box_of(seen: Vector2, up: Vector2) -> Vector2:
	var u := up.abs()
	return Vector2(u.y * seen.x + u.x * seen.y, u.x * seen.x + u.y * seen.y) + u * HIGH + Vector2(PAST, PAST)


## Moves the snow on by `delta`: `snowing` how hard it snows (0..1), `screen` the middle of the picture (PixelView.screen_plane), `ground` the height
## the player stands on, `wind` its way times its strength, `rig` the view (CameraRig).
func update(delta: float, snowing: float, screen: Vector2, ground: float, wind: Vector2, rig) -> void:
	var look := look_of(maxf(snowing, STRONG.y) if held else snowing)
	visible = look.x > 0.0
	if not visible:
		return
	_now += delta
	_fallen += delta * look.y
	var drift := wind.normalized() * CARRIED.x + wind * CARRIED.y
	_carried += drift * delta
	# The wind and the camera's way as the picture shows them, across it and down it.
	# (The drawn point there, x and z in the world: it stays as the camera turns.)
	var view := PixelView.world_dir(screen)
	var went := view - _middle if _middle.is_finite() and view.distance_to(_middle) < 2.0 else Vector2.ZERO
	_middle = view
	var moved := drift * delta - went
	_near_gone += Vector2(moved.dot(PixelView.right), -moved.dot(PixelView.up))
	var seen := Vector2(rig.image_size) / PixelView.PIXELS_PER_UNIT
	var rest := PixelView.rest_of(rig.turn, rig.tilt)
	var box := box_of(seen, Vector2(rest.x, rest.y))
	multimesh.visible_instance_count = NEAR + mini(roundi(box.x * box.y * THICK * look.x), MOST)
	# A point `h` over the ground shows that much up the picture: the box lies so that its middle height is over the view's.
	var middle := view - PixelView.up * PixelView.slope * (ground + HIGH * 0.4)
	_mat.set_shader_parameter("now", _now)
	_mat.set_shader_parameter("fallen", _fallen)
	_mat.set_shader_parameter("pace_now", look.y)
	_mat.set_shader_parameter("carried", _carried)
	_mat.set_shader_parameter("drift", drift)
	_mat.set_shader_parameter("middle", Vector3(middle.x, ground + HIGH, middle.y))
	_mat.set_shader_parameter("box", box)
	_mat.set_shader_parameter("near_gone", _near_gone)
	_mat.set_shader_parameter("near_box", seen + Vector2(PAST, PAST))
	_mat.set_shader_parameter("screen_middle", view)
	_mat.set_shader_parameter("near_share", 1.0 if held else (clampf(snowing / STRONG.y, 0.0, 1.0) if deep else 0.0))


## Lights the snow (Effects, now and then): `light` of the open sky, `lamps` the places of the burning fires and lights near
## with how bright each is ([Vector3, 0..1]); they tell only on a dark night.
func light_up(light: float, lamps: Array) -> void:
	_mat.set_shader_parameter("light", light)
	var dark := clampf(1.0 - light * 1.4, 0.0, 1.0)
	var at := PackedVector4Array()
	var power := Vector4.ZERO
	for i in LAMPS:
		var p: Vector3 = lamps[i][0] if i < lamps.size() else Vector3.ZERO
		at.append(Vector4(p.x, p.y, p.z, LAMP_REACH))
		power[i] = LAMP_POWER * dark * lamps[i][1] if i < lamps.size() else 0.0
	_mat.set_shader_parameter("lamps", at)
	_mat.set_shader_parameter("lamp_power", power)
