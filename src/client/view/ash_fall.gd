extends "res://src/client/view/hail_ground.gd"
## Ash falling by a volcano (decision 323, item 14): grey flakes come slowly down out of the crater's smoke and lie as a
## thin grey bloom on the ground, the roofs and the stones, thicker in hollows and at the foot of walls, and are blown away
## place by place after it. Strewn as the hail is (HailGround), a MultiMesh a chunk; `ash` (0..1) says how hard it falls
## and `lying` how much of it lies.

const ASH_SIZE := Vector2i(16, 9)
const ASH_KINDS := 48
const ASH_STEPS := 4
## Patches to a cell of open ground, the share of them under a crown, on a steep place.
const ASH_DENSE := 1.8
const ASH_UNDER_CROWN := 0.4
const ASH_STEEP := 0.7
## The flakes in the air at once: the fine and the large ones.
const FINE := 360
const LARGE := 280
## The pictures of a large flake as it turns over.
const FLAKES := [
	[".....", ".xx..", "xxxo.", ".oo.."],
	[".....", ".....", "xxxxo", ".ooo."],
	["..x..", ".xxo.", ".xoo.", "..o.."],
	["...x.", "..xx.", ".xxo.", ".o..."],
	[".....", ".xxx.", "xooo.", "....."],
	["x....", "xx...", ".xxo.", "...o."],
	[".....", "..x..", ".xxo.", "....."],
	[".....", ".xo..", ".xxo.", "..o.."],
]
const FLAKE_SIZE := Vector2i(5, 4)

var ash := 0.0
var lying := 0.0
var fine: CPUParticles3D
var large: CPUParticles3D
var _last := -1.0
var _going := 0.0


func _init(emitter: CPUParticles3D, small: CPUParticles3D, big: CPUParticles3D) -> void:
	super(emitter)
	fine = small
	large = big
	for p: CPUParticles3D in [fine, large]:
		p.direction = Vector3(0.25, -1.0, 0.0)
		p.spread = 32.0
		p.gravity = Vector3(0.0, -0.05, 0.0)
		p.initial_velocity_min = 0.5
		p.initial_velocity_max = 1.05
		p.emission_box_extents = Vector3(22.0, 5.0, 26.0)
		p.anim_offset_min = 0.0
		p.anim_offset_max = 1.0
		p.preprocess = 9.0
		p.fixed_fps = 30
		((p.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter("brightness", 1.45)
	var tones := Gradient.new()
	tones.offsets = PackedFloat32Array([0.0, 0.3, 0.36, 1.0])
	tones.colors = PackedColorArray([Color(0.08, 0.08, 0.09), Color(0.16, 0.15, 0.16), Color(0.86, 0.85, 0.84), Color(0.98, 0.97, 0.95)])
	fine.color_initial_ramp = tones
	large.color_initial_ramp = tones
	large.anim_speed_min = 0.6
	large.anim_speed_max = 1.4
	var mat := (large.mesh as QuadMesh).material as ShaderMaterial
	mat.set_shader_parameter("shape", _flakes())
	mat.set_shader_parameter("frames", FLAKES.size())
	mat.set_shader_parameter("flips", 26.0)


static func _flakes() -> ImageTexture:
	var img := Image.create_empty(FLAKE_SIZE.x * FLAKES.size(), FLAKE_SIZE.y, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for f in FLAKES.size():
		for y in FLAKE_SIZE.y:
			for x in FLAKE_SIZE.x:
				var c: String = FLAKES[f][y][x]
				if c != ".":
					img.set_pixel(f * FLAKE_SIZE.x + x, y, Color(1, 1, 1) if c == "x" else Color(0.62, 0.61, 0.63))
	return ImageTexture.create_from_image(img)


func _ready() -> void:
	super()
	_lie.frequency = 0.05
	_material.set_shader_parameter("shape", _patches())
	_material.set_shader_parameter("frames", ASH_KINDS * ASH_STEPS)
	_material.set_shader_parameter("brightness", 1.0)
	_quad.size = Vector2(ASH_SIZE) * PX
	_quad.center_offset = Vector3(0.0, ASH_SIZE.y * 0.5 * PX - 0.12, 0.0)


## Ash seen from above at 3/4: a few small flecks strewn over the picture, never one large patch, each of them loose at its
## edge; in ASH_STEPS stages of being blown away.
static func _patches() -> ImageTexture:
	var img := Image.create_empty(ASH_SIZE.x * ASH_KINDS * ASH_STEPS, ASH_SIZE.y, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 14
	for k in ASH_KINDS:
		var flecks := []
		for i in rng.randi_range(6, 11):
			var half := Vector2(rng.randf_range(0.6, 1.5), rng.randf_range(0.55, 0.95))
			flecks.append([Vector2(rng.randf_range(half.x, ASH_SIZE.x - half.x), rng.randf_range(half.y, ASH_SIZE.y - half.y)), half])
		for y in ASH_SIZE.y:
			for x in ASH_SIZE.x:
				var thick := -1.0
				for f: Array in flecks:
					thick = maxf(thick, 1.15 - ((Vector2(x, y) + Vector2(0.5, 0.5) - f[0]) / f[1]).length())
				thick += (rng.randf() - 0.5) * 0.5
				# A speck of its own here and there.
				if rng.randf() < 0.06:
					thick = rng.randf_range(0.2, 0.8)
				var tone := 1.0 if thick > 0.5 else 0.9
				if rng.randf() < 0.1:
					tone -= 0.12
				for s in ASH_STEPS:
					if thick > 0.12 + s * 0.24:
						img.set_pixel((k * ASH_STEPS + s) * ASH_SIZE.x + x, y, Color(tone, tone, tone))
	return ImageTexture.create_from_image(img)


func update(delta: float, view: Vector2, ground: float, _clock, light: float, on: bool, outside: bool) -> void:
	hops.emitting = false
	var size := (get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(640.0, 360.0)) * PX * 0.5
	var half := Vector2(size.x, size.y / maxf(PixelView.squash, 0.3))
	for p: CPUParticles3D in [fine, large]:
		p.position = Vector3(view.x, ground + 7.0, view.y + ground + 7.0)
		p.emission_box_extents = Vector3(half.x + 1.5, 4.0, half.y + 1.0)
		p.emitting = on and outside and ash > 0.03
		var mat := (p.mesh as QuadMesh).material as ShaderMaterial
		mat.set_shader_parameter("share", clampf(ash, 0.0, 1.0))
		mat.set_shader_parameter("light", maxf(light, 0.16))
	if world == null or not on or lying <= 0.0 and ash <= 0.0:
		_show(false)
		return
	_show(lying > 0.0)
	_going = 0.0 if ash > 0.1 else maxf(_going, 1.0 - lying)
	_material.set_shader_parameter("shown", lying if ash > 0.1 else pow(lying, 0.5))
	_material.set_shader_parameter("flips", minf(_going * (ASH_STEPS + 0.4), ASH_STEPS - 0.01))
	# In the clear light after the fall it would glare as snow does.
	_material.set_shader_parameter("light", maxf(light, 0.12) * lerpf(0.74, 1.0, ash))
	_since += delta
	var at := PixelView.world_at(view, ground)
	var mid: Vector2i = world.chunk_key(floori(at.x / CELL), floori(at.z / CELL))
	if mid != _home or _since > LOOK_AGAIN:
		_look(at, mid)
	var until := Time.get_ticks_usec() + budget
	while Time.get_ticks_usec() < until and _next():
		pass


func _strew(x: int, z: int) -> void:
	var y: int = world.surface_y(x, z)
	if y <= 0:
		return
	var h := hash(Vector2i(x, z) + Vector2i(7001, 0))
	var drift := 0.5 + 0.8 * _lie.get_noise_2d(x, z) + 0.6 * _lie.get_noise_2d(x * 3.3 + 500.0, z * 3.3)
	var luck := (h >> 10 & 255) / 255.0
	var want := ASH_DENSE * lerpf(0.45, 1.15, smoothstep(0.1, 1.0, drift)) * lerpf(0.65, 1.35, luck)
	var cube: bool = world.form_at(x, y - 1, z) == WorldData.FORM_CUBE
	if not cube:
		want *= ASH_STEEP
	for d: Vector2i in WorldData.SIDES:
		if world.surface_y(x + d.x, z + d.y) > y:
			want += 0.9
			break
	if world.leaf_col(x, z) != 0:
		want *= ASH_UNDER_CROWN
	var n := floori(want) + (1 if (h & 1023) / 1024.0 < want - floorf(want) else 0)
	if n == 0 or _washed(x, y, z):
		return
	for f: Dictionary in fires:
		if Vector2(x - f.at.x / CELL, z - f.at.z / CELL).length() < 1.5:
			return
	var m: int = world.get_cell(x, y - 1, z)
	if world.log_col(x, z) & (1 << (y - 1)) != 0 or Mat.shader_bits[m] >> Mat.GLOW_SHIFT & 15 != 0 or world.water_col(x, z) != 0:
		return
	var flat: bool = cube and world.slope_mask(x, y - 1, z) == WorldData.FULL
	for i in n:
		h = hash(h + i)
		var fx := x + (h & 255) / 256.0
		var fz := z + (h >> 8 & 255) / 256.0
		var high: float = y * CELL if flat else world.ground_height(fx, fz) * CELL
		if high <= 0.0:
			continue
		if not flat and world.ground_height(fx - PixelView.up.x * 0.4, fz - PixelView.up.y * 0.4) * CELL > high + 0.1:
			continue
		var tone := 0.71 + 0.05 * (h >> 16 & 15) / 15.0
		_buf.append_array([1.0 if h & 1 else -1.0, 0.0, 0.0, fx * CELL, 0.0, 1.0, 0.0, high + 0.02, 0.0, 0.0, 1.0, fz * CELL,
			tone, tone * 0.99, tone * 0.985, 1.0,
			(h >> 20 & 1023) / 1024.0, 0.55 + 0.45 * (hash(h) & 255) / 255.0, ((hash(h + 7) & 0xffff) % ASH_KINDS + 0.02) / ASH_KINDS, 0.0])
