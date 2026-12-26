extends "res://src/client/view/hail_ground.gd"
## Ash falling by a volcano (decision 323, item 14; Ashfall says when, where and how hard): grey flakes come slowly down
## through the air, and what fell lies as fine grey dust on the ground, the roofs and the stones, thicker in some places and
## at the foot of steps, and is blown away place by place after it. Strewn as the hail is (HailGround): a MultiMesh a chunk,
## the farther from the volcanic land the thinner. Held and stepped by Effects (`ash_fall`); Sky dims the day by `ash`.

const Ashfall := preload("res://src/shared/game/ashfall.gd")

## The pictures of the dust, ASH_SIZE pixels: ASH_KINDS of them, made by numbers (_patches), each in ASH_STEPS stages of
## being blown away.
const ASH_SIZE := Vector2i(16, 9)
const ASH_KINDS := 40
const ASH_STEPS := 4
## Pictures to a cell of open ground, the share of them under a crown and on a steep place, how many more at the foot of a
## step; and how near a burning fire none lies (cells).
const ASH_DENSE := 1.8
const ASH_UNDER_CROWN := 0.4
const ASH_STEEP := 0.7
const ASH_FOOT := 0.9
const ASH_WARM := 1.5
## The flakes in the air at once, the fine and the large ones, their size in pixels and the seconds they live.
const FINE := 360
const FINE_SIZE := Vector2i(2, 1)
const FINE_LIFE := 9.0
const LARGE := 280
const LARGE_LIFE := 9.5
## How high over the ground the middle of the air they start in is (world units).
const HIGH := 7.0
## The pictures of a large flake as it turns over (x its light side, o its dark one).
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
## How fast what is seen follows the rule, a second: the world's clock may be moved.
const FOLLOWS := 0.25

## How hard it falls where the view is, and how much lies on the volcanic land, 0..1.
var ash := 0.0
var lying := 0.0
## It falls and lies at its fullest on any land (the benchmark's novelty, a shot).
var held := false
var fine: CPUParticles3D
var large: CPUParticles3D
## How near the volcanic land the view is (Ashfall.near), found again with the chunks; and the same of the chunks' corners.
var _near := 0.0
var _near_wait := 0.0
var _corners := {}
var _going := 0.0
var _air_given := Vector3(-1.0, -1.0, -1.0)


## `small` and `big`: the emitters of the flakes (Effects._make_petals).
func _init(small: CPUParticles3D, big: CPUParticles3D) -> void:
	super(null)
	fine = small
	large = big
	for p: CPUParticles3D in [fine, large]:
		p.direction = Vector3(0.25, -1.0, 0.0)
		p.spread = 32.0
		p.gravity = Vector3(0.0, -0.05, 0.0)
		p.initial_velocity_min = 0.5
		p.initial_velocity_max = 1.05
		p.anim_offset_min = 0.0
		p.anim_offset_max = 1.0
		p.fixed_fps = 30
	# A few dark ones among the light: over grey ground one kind alone is lost.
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


func _ready() -> void:
	_lie.frequency = 0.05
	_draw_with(_patches(), ASH_KINDS * ASH_STEPS, ASH_SIZE, 1.0)
	_quad.center_offset.y -= 2.0 * PX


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


## Ash seen from above at 3/4: small flecks strewn over the picture, each loose at its edge, and specks of their own among
## them; never one large patch (the user's word, 2026-12-26).
static func _patches() -> ImageTexture:
	var img := Image.create_empty(ASH_SIZE.x * ASH_KINDS * ASH_STEPS, ASH_SIZE.y, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 14
	for k in ASH_KINDS:
		# How thick it lies on a pixel, and the tint of the fleck it is of: no two flecks quite alike.
		var thick := {}
		var tints := {}
		for i in rng.randi_range(6, 11):
			var tint := _tint(rng.randf_range(0.76, 1.0), rng.randf())
			var half := Vector2(rng.randf_range(0.6, 1.5), rng.randf_range(0.55, 0.95))
			var at := Vector2(rng.randf_range(half.x, ASH_SIZE.x - half.x), rng.randf_range(half.y, ASH_SIZE.y - half.y))
			for y in range(maxi(0, floori(at.y - 2.0)), mini(ASH_SIZE.y, ceili(at.y + 2.0))):
				for x in range(maxi(0, floori(at.x - 2.0)), mini(ASH_SIZE.x, ceili(at.x + 2.0))):
					var d := ((Vector2(x, y) + Vector2(0.5, 0.5) - at) / half).length()
					var p := Vector2i(x, y)
					var here := 1.15 - d + (rng.randf() - 0.5) * 0.5
					if here > thick.get(p, -1.0):
						thick[p] = here
						tints[p] = tint
		for i in 9:
			var p := Vector2i(rng.randi() % ASH_SIZE.x, rng.randi() % ASH_SIZE.y)
			thick[p] = rng.randf_range(0.2, 0.8)
			tints[p] = _tint(rng.randf_range(0.68, 1.0), rng.randf())
		for p: Vector2i in thick:
			# Lighter where it lies thick, a dark speck here and there.
			var tone := (1.0 if thick[p] > 0.5 else 0.88) - (0.16 if rng.randf() < 0.12 else 0.0)
			var tint: Color = tints[p]
			for s in ASH_STEPS:
				if thick[p] > 0.12 + s * 0.24:
					img.set_pixel((k * ASH_STEPS + s) * ASH_SIZE.x + p.x, p.y, Color(tint.r * tone, tint.g * tone, tint.b * tone))
	return ImageTexture.create_from_image(img)


## Grey ash of lightness `tone`, from a cool grey (`warm` 0) to a brownish one (1).
static func _tint(tone: float, warm: float) -> Color:
	return Color(tone * lerpf(0.955, 1.03, warm), tone * lerpf(0.985, 0.99, warm), tone * lerpf(1.04, 0.92, warm))


## As HailGround.update: the flakes fall for one `outside`, the dust is seen from a house too.
func update(delta: float, view: Vector2, ground: float, clock, light: float, on: bool, outside: bool) -> void:
	var falls := 1.0 if held else Ashfall.falling(clock)
	var lies := 1.0 if held else Ashfall.lying(clock)
	if world == null or not on or falls <= 0.0 and lies <= 0.0 and ash <= 0.0 and lying <= 0.0:
		if _home != Vector2i.MAX or ash > 0.0:
			ash = 0.0
			lying = 0.0
			_going = 0.0
			_clear()
			_fall(false, view, ground)
		_show(false)
		return
	var at := PixelView.world_at(view, ground)
	_near_wait -= delta
	if _near_wait <= 0.0:
		_near_wait = 1.0
		_near = 1.0 if held else Ashfall.near(world, floori(at.x / CELL), floori(at.z / CELL))
	ash = move_toward(ash, falls * _near, delta * FOLLOWS)
	lying = move_toward(lying, lies, delta * FOLLOWS)
	_fall(outside and ash > 0.03, view, ground)
	_show(lying > 0.0)
	# It goes by its flecks growing smaller first; what falls anew is whole.
	_going = move_toward(_going, 0.0, delta * 0.5) if falls > 0.1 else maxf(_going, 1.0 - lying)
	# In the clear light after the fall it would glare as snow does: dimmed there.
	var now := Vector3(snappedf(lying if falls > 0.1 else pow(lying, 0.5), 0.01), snappedf(_going * (ASH_STEPS + 0.4), 0.05),
		snappedf(maxf(light, 0.12) * lerpf(0.74, 1.0, ash), 0.01))
	if now != _given:
		_given = now
		_material.set_shader_parameter("shown", now.x)
		_material.set_shader_parameter("flips", minf(now.y, ASH_STEPS - 0.01))
		_material.set_shader_parameter("light", now.z)
	_since += delta
	var mid: Vector2i = world.chunk_key(floori(at.x / CELL), floori(at.z / CELL))
	if mid != _home or _since > LOOK_AGAIN:
		_corners.clear()
		_look(at, mid)
	var until := Time.get_ticks_usec() + budget
	while Time.get_ticks_usec() < until and _next():
		pass


## How much lies on the trees of the view: a wind blows it off them sooner than off the ground.
func on_trees() -> float:
	return snappedf(smoothstep(0.1, 1.0, lying) * _near, 0.01)


## The flakes over the view, as many as it falls hard.
func _fall(on: bool, view: Vector2, ground: float) -> void:
	if on:
		# (A test's is in no tree.)
		var size := (get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(640.0, 360.0)) * PX * 0.5
		var now := Vector3(size.x + 1.5, size.y / maxf(PixelView.squash, 0.3) + 1.0, snappedf(ash, 0.02))
		for p: CPUParticles3D in [fine, large]:
			# Placed before it emits: the first flakes come out where it stood.
			p.position = Vector3(view.x, ground + HIGH, view.y + ground + HIGH)
			if now != _air_given:
				p.emission_box_extents = Vector3(now.x, 4.0, now.y)
				((p.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter("share", now.z)
		_air_given = now
	fine.emitting = on
	large.emitting = on


## How thick it lies at column (`x`, `z`) by how near the volcanic land is: between the corners of its chunk.
func _nearness(x: int, z: int) -> float:
	if held:
		return 1.0
	var key: Vector2i = world.chunk_key(x, z)
	var f := Vector2(x - key.x * WorldData.CHUNK, z - key.y * WorldData.CHUNK) / WorldData.CHUNK
	return lerpf(lerpf(_corner(key), _corner(key + Vector2i(1, 0)), f.x), lerpf(_corner(key + Vector2i(0, 1)), _corner(key + Vector2i.ONE), f.x), f.y)


func _corner(key: Vector2i) -> float:
	if not _corners.has(key):
		_corners[key] = Ashfall.near(world, key.x * WorldData.CHUNK, key.y * WorldData.CHUNK)
	return _corners[key]


## (Strewn anew too as the land beside it comes in and shows itself volcanic.)
func _cells_of(key: Vector2i) -> int:
	return hash([super(key), held, _nearness(key.x * WorldData.CHUNK, key.y * WorldData.CHUNK),
		_nearness(key.x * WorldData.CHUNK + WorldData.CHUNK - 1, key.y * WorldData.CHUNK + WorldData.CHUNK - 1)])


## The dust on column (`x`, `z`).
func _strew(x: int, z: int) -> void:
	var y: int = world.surface_y(x, z)
	if y <= 0:
		return
	var h := hash(Vector2i(x, z) + Vector2i(7001, 0))
	var drift := 0.5 + 0.8 * _lie.get_noise_2d(x, z) + 0.6 * _lie.get_noise_2d(x * 3.3 + 500.0, z * 3.3)
	var luck := (h >> 10 & 255) / 255.0
	var want := ASH_DENSE * lerpf(0.45, 1.15, smoothstep(0.1, 1.0, drift)) * lerpf(0.65, 1.35, luck)
	want *= _nearness(x, z)
	if want <= 0.0:
		return
	var cube: bool = world.form_at(x, y - 1, z) == WorldData.FORM_CUBE
	if not cube:
		want *= ASH_STEEP
	for d: Vector2i in WorldData.SIDES:
		if world.surface_y(x + d.x, z + d.y) > y:
			want += ASH_FOOT
			break
	if world.leaf_col(x, z) != 0:
		want *= ASH_UNDER_CROWN
	var n := floori(want) + (1 if (h & 1023) / 1024.0 < want - floorf(want) else 0)
	if n == 0 or _washed(x, y, z):
		return
	for f: Dictionary in fires:
		if Vector2(x - f.at.x / CELL, z - f.at.z / CELL).length() < ASH_WARM:
			return
	var m: int = world.get_cell(x, y - 1, z)
	if world.log_col(x, z) & (1 << (y - 1)) != 0 or Mat.shader_bits[m] >> Mat.GLOW_SHIFT & 15 != 0 or world.water_col(x, z) != 0:
		return
	var flat: bool = cube and world.slope_mask(x, y - 1, z) == WorldData.FULL
	var place := _lie.get_noise_2d(x * 1.6 - 900.0, z * 1.6)
	var hue := _lie.get_noise_2d(x * 1.3, z * 1.3 + 700.0)
	for i in n:
		h = hash(h + i)
		var fx := x + (h & 255) / 256.0
		var fz := z + (h >> 8 & 255) / 256.0
		var high: float = y * CELL if flat else world.ground_height(fx, fz) * CELL
		if high <= 0.0:
			continue
		if not flat and world.ground_height(fx - PixelView.up.x * 0.4, fz - PixelView.up.y * 0.4) * CELL > high + 0.1:
			continue
		# Darker and lighter, cooler and warmer: by places some cells across, and each picture by itself.
		var tint := _tint(0.8 + 0.13 * place + 0.16 * ((h >> 16 & 15) / 15.0 - 0.5), clampf(0.5 + 1.1 * hue + 0.7 * ((h >> 4 & 15) / 15.0 - 0.5), 0.0, 1.0))
		_buf.append_array([1.0 if h & 1 else -1.0, 0.0, 0.0, fx * CELL, 0.0, 1.0, 0.0, high + 0.02, 0.0, 0.0, 1.0, fz * CELL,
			tint.r, tint.g, tint.b, 1.0,
			(h >> 20 & 1023) / 1024.0, 0.55 + 0.45 * (hash(h) & 255) / 255.0, ((hash(h + 7) & 0xffff) % ASH_KINDS + 0.02) / ASH_KINDS, 0.0])
