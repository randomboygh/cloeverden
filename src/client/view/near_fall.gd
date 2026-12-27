extends MultiMeshInstance3D
## The rain, the hail, the sand and the ash that fall between the player and the viewer, in depth as the snow does (Snowfall;
## the user's word, 2026-12-26: «а потом и другие явления»): the nearer the lens, the bigger, the softer and the faster by.
## One of these for each kind (KINDS), over the small sharp ones round the player that Effects and AshFall keep. All of it is
## worked out by near_fall.gdshader; the CPU only tells how far they have come. Held by Effects (`near_falls`).

const PixelView := preload("res://src/client/common/pixel_view.gd")
const NearFallShader := preload("res://shaders/near_fall.gdshader")
const Pictures := preload("res://assets/near_fall.png")

## Each kind: how many at most, and its look (the uniforms of near_fall.gdshader); those with a `blur` are drawn by a picture.
const KINDS := {
	"rain": {"most": 90, "size": Vector4(1.6, 5.5, 9.0, 74.0), "solid": Vector2(0.55, 0.3), "paces": Vector2(9.0, 22.0), "bright": 1.2,
		"tones": [Color(0.75, 0.85, 1.0), Color(0.7, 0.8, 0.95), Color(0.82, 0.9, 1.0)]},
	"hail": {"most": 60, "size": Vector4(3.5, 20.0, 3.5, 20.0), "solid": Vector2(1.0, 0.9), "paces": Vector2(8.0, 17.0), "bright": 1.5, "blur": 1.7,
		"tones": [Color(0.9, 0.95, 1.0), Color(0.82, 0.9, 1.0), Color(0.95, 0.98, 1.0)]},
	"sand": {"most": 260, "size": Vector4(1.5, 7.0, 3.0, 30.0), "solid": Vector2(1.0, 0.7), "paces": Vector2(9.0, 24.0), "bright": 1.0,
		"sways": Vector2(0.3, 0.9), "tones": [Color(0.42, 0.26, 0.13), Color(0.56, 0.37, 0.2), Color(0.98, 0.85, 0.6)]},
	"ash": {"most": 90, "size": Vector4(7.0, 40.0, 7.0, 40.0), "solid": Vector2(1.0, 0.85), "paces": Vector2(8.0, 22.0), "bright": 1.3, "blur": 2.4,
		"sways": Vector2(0.35, 0.9), "tones": [Color(0.13, 0.12, 0.13), Color(0.66, 0.65, 0.66), Color(0.9, 0.88, 0.86)]},
}
## How far past the picture's edges they go (world units).
const PAST := 3.5
## Seconds they take to come and to go.
const COMES := 0.6
## `gone` starts anew after so many boxes: ROUNDS of the shader times the eighths a pace is counted in.
const WRAP := 32 * 8

## Falling whatever the weather (the benchmark's novelties).
var held := false
var kind := ""
var _amount := 0.0
var _now := 0.0
var _gone := Vector2.ZERO
var _middle := Vector2.INF
var _mat := ShaderMaterial.new()


func _init(what: String) -> void:
	kind = what
	var k: Dictionary = KINDS[kind]
	_mat.shader = NearFallShader
	# After the trees, drawn among the transparent things too (Snowfall).
	_mat.render_priority = 1
	if k.has("blur"):
		# Drawn far smaller than it is, the picture needs its mipmaps.
		var img := Pictures.get_image()
		img.generate_mipmaps()
		_mat.set_shader_parameter("pictures", ImageTexture.create_from_image(img))
	_mat.set_shader_parameter("kind", KINDS.keys().find(kind))
	for key: String in ["size", "solid", "paces", "sways"]:
		_mat.set_shader_parameter(key, k.get(key, Vector2.ZERO))
	_mat.set_shader_parameter("blur_most", k.get("blur", 3.0))
	for i in 3:
		var c: Color = k.tones[i] * k.bright
		_mat.set_shader_parameter(["tone_a", "tone_b", "tone_c"][i], Vector3(c.r, c.g, c.b))
	var quad := QuadMesh.new()
	quad.material = _mat
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = quad
	many.instance_count = k.most
	many.buffer = _strewn(k.most)
	multimesh = many
	# Placed by the shader, everywhere in the view.
	custom_aabb = AABB(Vector3(-1e6, -1e3, -1e6), Vector3(2e6, 2e3, 2e6))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## What the shader reads of each: no turn nor place (a transform's 12 numbers), three randoms and its number as a share of all.
static func _strewn(most: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	var out := PackedFloat32Array()
	for i in most:
		out.append_array([1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0,
			rng.randf(), rng.randf(), rng.randf(), float(i) / most])
	return out


## The sides of the box along `way` and across it that hold a picture `seen` world units wide and high.
static func box_of(seen: Vector2, way: Vector2) -> Vector2:
	var w := way.abs()
	return Vector2(w.x * seen.x + w.y * seen.y, w.y * seen.x + w.x * seen.y) + Vector2(PAST, PAST)


## Moves them on by `delta`: `hard` how hard they fall (0..1), `screen` the middle of the picture (PixelView.screen_plane),
## `fall` how those round the player go over the picture (across it, down it; world units a second), `light` of the open sky,
## `rig` the view (CameraRig), `front` the line of a downpour coming over ground of the height `ground` (RainWall._tell).
func update(delta: float, hard: float, screen: Vector2, fall: Vector2, light: float, rig, front := Vector3(0.0, 0.0, 1.0), ground := 0.0) -> void:
	_amount = move_toward(_amount, 1.0 if held else clampf(hard, 0.0, 1.0), delta / COMES)
	visible = _amount > 0.0 and fall.length_squared() > 0.0001
	if not visible:
		return
	_now += delta
	var view := PixelView.world_dir(screen)
	var went := view - _middle if _middle.is_finite() and view.distance_to(_middle) < 2.0 else Vector2.ZERO
	_middle = view
	var way := fall.normalized()
	var seen := Vector2(rig.image_size) / PixelView.PIXELS_PER_UNIT
	var box := box_of(seen, way)
	var moved := fall * delta - Vector2(went.dot(PixelView.right), -went.dot(PixelView.up))
	_gone += Vector2(moved.dot(way), moved.dot(Vector2(-way.y, way.x)))
	_gone = Vector2(fposmod(_gone.x, box.x * WRAP), fposmod(_gone.y, box.y * WRAP))
	# The line over the ground as the picture shows it (PixelView.world_at undone).
	var ahead := Vector2(front.x, front.y)
	var up_it := ahead.dot(PixelView.up) / PixelView.squash
	ahead = PixelView.right * ahead.dot(PixelView.right) + PixelView.up * up_it
	front = Vector3(ahead.x, ahead.y, front.z + up_it * PixelView.slope * ground)
	_mat.set_shader_parameter("rain_front", front)
	_mat.set_shader_parameter("now", _now)
	_mat.set_shader_parameter("way", way)
	_mat.set_shader_parameter("box", box)
	_mat.set_shader_parameter("gone", _gone)
	_mat.set_shader_parameter("screen_middle", view)
	_mat.set_shader_parameter("share", _amount)
	_mat.set_shader_parameter("light", light)
