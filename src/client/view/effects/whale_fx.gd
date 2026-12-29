extends Node3D
## What a whale does to the water: its blow, which goes along with it, the water that runs off its flukes, the splash of a leap
## and the froth it leaves: one sheet over the water (whale_foam.gdshader), told where froth lies. The rest is puffs and drops.
const PX := 1.0 / 16.0
const MIST := [Color(1.0, 1.0, 1.0, 0.95), Color(0.97, 0.99, 1.0, 0.9), Color(0.92, 0.97, 1.0, 0.75), Color(0.88, 0.95, 0.98, 0.5)]
const DROPS := [Color(0.97, 1.0, 1.0), Color(0.88, 0.96, 0.99), Color(0.74, 0.88, 0.95, 0.9)]
## A drop drawn out as it flies, a puff of spray: each in FRAMES pictures, from whole to its last bit (_sheet).
enum {JET, PUFF}
const FRAMES := 4
## The blow of a whale of size 1: how high it goes (units) and in how many seconds.
const BLOW_HIGH := 1.25
const FoamShader := preload("res://shaders/whale_foam.gdshader")
const Froth := preload("res://assets/whale_foam.png")
## The sheet of froth: its side by the whale's size (units) and in how many parts it is cut; the most spots of froth on it.
const SHEET := 9.0
const PARTS := 60
const SPOTS := 48
## Seconds between two spots of the wake.
const WAKE := 0.35
static var _sheet_mesh: PlaneMesh
const BLOW_TIME := 0.42
static var _drawn := {}
var fx
var size := 1.0
var mist: CPUParticles3D
var drops: CPUParticles3D
var burst: CPUParticles3D
var spray: CPUParticles3D
var puffs: CPUParticles3D
## Its froth on the water; each spot of it: {at, go (units a second), wide, grows, thick, age, life}.
var foam: MeshInstance3D
var spots: Array[Dictionary] = []
var _wake := 0.0
var run: CPUParticles3D
var _hole := Vector3.ZERO
var _lag := Vector3.ZERO


func _init(f, s := 1.0) -> void:
	fx = f
	size = s


func _ready() -> void:
	var k := sqrt(size)
	var great := size > 3.0
	# The blow is its whale's own: it goes on with it, a little behind. A close jet, and a fine mist about its top.
	mist = _made(260, 1.35, 8, MIST, JET)
	drops = _made(150, 1.7, 1, MIST)
	for p: CPUParticles3D in [mist, drops]:
		p.local_coords = true
		p.explosiveness = 0.45
		p.lifetime_randomness = 0.25
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.035 * size
	mist.spread = 5.0
	drops.spread = 8.0
	# A leap throws up a crown of puffs of spray and of drops.
	burst = _made(300, 1.5, 8, DROPS, JET)
	burst.explosiveness = 0.9
	spray = _made(260, 1.7, 1, DROPS)
	spray.explosiveness = 0.85
	for p: CPUParticles3D in [burst, spray]:
		p.spread = 9.0
		p.gravity = Vector3(0, -7.5, 0)
	puffs = _made(260, 0.8, 7 if great else 5, MIST, PUFF)
	puffs.explosiveness = 0.9
	puffs.spread = 14.0
	puffs.gravity = Vector3(0, -5.0, 0)
	puffs.lifetime_randomness = 0.4
	if _sheet_mesh == null:
		_sheet_mesh = PlaneMesh.new()
		_sheet_mesh.size = Vector2.ONE
		_sheet_mesh.subdivide_width = PARTS
		_sheet_mesh.subdivide_depth = PARTS
	foam = MeshInstance3D.new()
	foam.mesh = _sheet_mesh
	foam.scale = Vector3(SHEET * size, 1.0, SHEET * size)
	foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	foam.extra_cull_margin = 20.0
	var mat := ShaderMaterial.new()
	mat.shader = FoamShader
	mat.render_priority = 4
	mat.set_shader_parameter("froth", Froth)
	mat.set_shader_parameter("reach", 0.26 * size)
	foam.material_override = mat
	foam.visible = false
	add_child(foam)
	# Water running off the flukes, the flippers and the jaw in the air.
	run = _made(260, 0.5, 5, DROPS, JET)
	run.one_shot = false
	run.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	run.direction = Vector3.DOWN
	run.spread = 4.0
	run.initial_velocity_max = 0.1 * k
	run.gravity = Vector3(0, -6.0, 0)


## The pictures of a `what` `n` pixels wide side by side, white with a pale foot.
static func _sheet(what: int, n: int) -> ImageTexture:
	var key := Vector2i(what, n)
	if _drawn.has(key):
		return _drawn[key]
	var pale := Color(0.71, 0.85, 0.93)
	var img := Image.create_empty(n * FRAMES, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	for f in FRAMES:
		if what == JET:
			var high := n - f * 2
			for y in high:
				for x in (2 if y > 0 and y < high - 1 or f == 0 else 1):
					img.set_pixel(f * n + n / 2 - 1 + x, y + f, Color(1, 1, 1) if y < high * 2 / 3 else pale)
			continue
		# Two round lumps together, lit from above; as it goes they shrink apart and open.
		for y in n:
			for x in n:
				var at := (Vector2(x, y) + Vector2(0.5, 0.5)) / n
				for l: Vector3 in [Vector3(0.36, 0.56, 0.3), Vector3(0.64, 0.4, 0.33)]:
					var off := (at - Vector2(l.x, l.y)) / (l.z * (1.0 - f * 0.22))
					if off.length() <= 1.0 and not (f > 0 and (x * 3 + y * 5 + x * y) % 7 < f):
						img.set_pixel(f * n + x, y, Color(1, 1, 1) if off.y < 0.35 else pale)
	_drawn[key] = ImageTexture.create_from_image(img)
	return _drawn[key]


## `n` of them living `life` seconds, `px` pixels wide; `what`: JET, PUFF or a plain drop (-1).
func _made(n: int, life: float, px: int, ramp: Array, what := -1) -> CPUParticles3D:
	var k := sqrt(size)
	var p: CPUParticles3D = fx._emitter(int(n * clampf(k / 2.0, 0.5, 1.6)), life * k, Vector2(PX, PX) * px, 1.0)
	fx.remove_child(p)
	add_child(p)
	p.one_shot = true
	p.direction = Vector3.UP
	p.color_ramp = fx._ramp(ramp)
	var mat: ShaderMaterial = (p.mesh as QuadMesh).material
	mat.set_shader_parameter("sky_only", 0.0)
	mat.render_priority = 5
	if what >= 0:
		mat.set_shader_parameter("shape", _sheet(what, px))
		mat.set_shader_parameter("frames", FRAMES)
		mat.set_shader_parameter("flips", FRAMES - 0.01)
	return p


func blow(at: Vector3, lean := Vector3.ZERO) -> void:
	_lag = Vector3.ZERO
	carry(at, Vector3.ZERO, 0.0)
	var time := BLOW_TIME * sqrt(size)
	var fast := 2.0 * BLOW_HIGH * size / time
	for p: CPUParticles3D in [mist, drops]:
		p.initial_velocity_min = fast * 0.55
		p.initial_velocity_max = fast
		# It rises, hangs and falls back by its own weight.
		p.gravity = Vector3(0, -fast / time, 0)
		p.direction = (Vector3.UP + lean).normalized()
		p.restart()


## Each frame: the blow goes along with the blowholes at `at`, hanging back from a whale that swims `pace` (units a second).
func carry(at: Vector3, pace: Vector3, delta: float) -> void:
	_lag -= pace * 0.12 * delta
	_hole = at
	mist.position = _hole + _lag
	drops.position = _hole


## A great splash on the water at `at`, `wide` (half its size along x and z).
func crash(at: Vector3, wide: Vector2, power := 1.0) -> void:
	var k := sqrt(size)
	var rim := PackedVector3Array()
	var up := PackedVector3Array()
	for i in 72:
		var d := Vector2.from_angle(TAU * i / 72.0)
		var way := Vector3(d.x / wide.x, 0.0, d.y / wide.y).normalized()
		rim.append(Vector3(d.x * wide.x, 0.0, d.y * wide.y))
		up.append((way * 0.55 + Vector3.UP).normalized())
	for p: CPUParticles3D in [burst, spray, puffs]:
		p.position = at
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_DIRECTED_POINTS
		p.emission_points = rim
		p.emission_normals = up
		p.initial_velocity_min = (0.8 if p == puffs else 2.2) * power * k
		p.initial_velocity_max = (3.4 if p == puffs else 5.2) * power * k
		(p.mesh as QuadMesh).material.set_shader_parameter("ends_at", at.y - 0.1)
		p.restart()
	# Its froth: a ring that runs outward and thins, and what stays in its middle, fizzing away.
	var here := Vector2(at.x, at.z)
	for i in 16:
		var d := Vector2.from_angle(TAU * (i + randf_range(-0.3, 0.3)) / 16.0)
		lay(here + d * wide, (d * wide).normalized() * 0.55 * power * k, 0.36 * size, 0.06 * size, 0.6 * power, randf_range(3.0, 4.2))
	for i in 9:
		var d := Vector2.from_angle(i * 2.4) * sqrt(i / 9.0) * 0.7
		lay(here + d * wide, d * 0.15 * k, 0.55 * size, 0.03 * size, 0.6 * power, randf_range(4.5, 6.5))


## A spot of froth at `at` going `go` a second, `wide` and `grows` a second wider, `thick` at first, gone after `life` seconds.
func lay(at: Vector2, go: Vector2, wide: float, grows: float, thick: float, life: float) -> void:
	if spots.size() >= SPOTS:
		spots.pop_front()
	spots.append({"at": at, "go": go, "wide": wide, "grows": grows, "thick": thick, "age": 0.0, "life": life})


## Each frame: where its body cuts the surface at `level` (`cut`, a node of its spine each: x, z, half its width there, how thick the froth is),
## and where water runs off it (`wet`, world points).
func follow(cut: PackedVector4Array, wet: PackedVector3Array, level: float, delta: float) -> void:
	run.emitting = not wet.is_empty()
	if run.emitting:
		run.emission_points = wet
		(run.mesh as QuadMesh).material.set_shader_parameter("ends_at", level)
	var last := -1
	var middle := Vector2.ZERO
	for i in cut.size():
		if cut[i].z > 0.0:
			last = i
	_wake -= delta
	if last > 0 and _wake <= 0.0:
		# Where its back goes under again it leaves some behind.
		_wake = WAKE
		var end := Vector2(cut[last].x, cut[last].y)
		var side := (Vector2(cut[last - 1].x, cut[last - 1].y) - end).normalized().orthogonal()
		for e: float in [-1.0, 1.0]:
			lay(end + side * e * cut[last].z, side * e * 0.03 * size, 0.13 * size, 0.02 * size, 0.42, 3.2)
	for i in range(spots.size() - 1, -1, -1):
		var s := spots[i]
		s.age += delta
		s.at += s.go * delta
		s.go *= exp(-0.5 * delta)
		s.wide += s.grows * delta
		if s.age >= s.life:
			spots.remove_at(i)
	foam.visible = last >= 0 or not spots.is_empty()
	if not foam.visible:
		return
	var told := PackedVector4Array()
	told.resize(SPOTS)
	for i in spots.size():
		var s := spots[i]
		var left: float = 1.0 - s.age / s.life
		told[i] = Vector4(s.at.x, s.at.y, s.wide, s.thick * minf(s.age * 5.0, 1.0) * left)
	middle = Vector2(cut[cut.size() / 2].x, cut[cut.size() / 2].y)
	foam.position = Vector3(middle.x, level + 0.02, middle.y)
	var mat: ShaderMaterial = foam.material_override
	mat.set_shader_parameter("spots", told)
	mat.set_shader_parameter("count", spots.size())
	mat.set_shader_parameter("body", cut)
