extends Node3D
## What a whale does to the water: its blow, which goes along with it, the water that runs off its flukes, the splash of a leap
## and the foam it leaves. All of it in flat puffs that break up into bits, and drops.
const PX := 1.0 / 16.0
const FOAM := [Color(0.93, 0.98, 1.0, 0.95), Color(0.84, 0.93, 0.96, 0.8), Color(0.75, 0.88, 0.92, 0.45), Color(0.7, 0.85, 0.9, 0.0)]
const MIST := [Color(1.0, 1.0, 1.0, 0.95), Color(0.97, 0.99, 1.0, 0.9), Color(0.92, 0.97, 1.0, 0.75), Color(0.88, 0.95, 0.98, 0.5)]
const DROPS := [Color(0.97, 1.0, 1.0), Color(0.88, 0.96, 0.99), Color(0.74, 0.88, 0.95, 0.9)]
## A puff of spray, a patch of foam that lies on the water: each in FRAMES pictures, from whole to its last bits (_sheet).
enum {PUFF, LIES}
const FRAMES := 5
## The blow of a whale of size 1: how high it goes (units) and in how many seconds.
const BLOW_HIGH := 1.25
## A picture that lies on the water is set half its height up, else the water hides its foot.
const LIES_UP := 5.0 * PX
const BLOW_TIME := 0.42
static var _drawn := {}
var fx
var size := 1.0
var mist: CPUParticles3D
var haze: CPUParticles3D
var drops: CPUParticles3D
var burst: CPUParticles3D
var spray: CPUParticles3D
var foam: CPUParticles3D
var lace: CPUParticles3D
var run: CPUParticles3D
var _hole := Vector3.ZERO
var _lag := Vector3.ZERO


func _init(f, s := 1.0) -> void:
	fx = f
	size = s


func _ready() -> void:
	var k := sqrt(size)
	var great := size > 3.0
	# The blow is its whale's own: it goes on with it, a little behind.
	mist = _made(90, 1.5, 12, MIST, PUFF, 3)
	haze = _made(50, 1.5, 20 if great else 12, MIST, PUFF, 5)
	for p: CPUParticles3D in [mist, haze]:
		p.local_coords = true
		p.explosiveness = 0.66
		p.lifetime_randomness = 0.35
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.05 * size
		p.spread = 9.0
	drops = _made(170, 1.3, 1, DROPS)
	drops.local_coords = true
	drops.explosiveness = 0.6
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	drops.emission_sphere_radius = 0.06 * size
	drops.spread = 20.0
	drops.gravity = Vector3(0, -7.0, 0)
	drops.initial_velocity_min = 1.6 * k
	drops.initial_velocity_max = 4.4 * k
	burst = _made(170, 1.3, 26 if great else 12, MIST, PUFF, 9)
	burst.explosiveness = 0.85
	burst.lifetime_randomness = 0.4
	burst.spread = 38.0
	burst.gravity = Vector3(0, -7.5, 0)
	spray = _made(420, 1.5, 2, DROPS)
	spray.explosiveness = 0.85
	spray.spread = 42.0
	spray.gravity = Vector3(0, -7.5, 0)
	foam = _made(260, 5.0, 40 if great else 14, FOAM, LIES, 2)
	foam.explosiveness = 0.9
	foam.lifetime_randomness = 0.4
	foam.direction = Vector3.RIGHT
	foam.spread = 180.0
	foam.flatness = 1.0
	foam.gravity = Vector3.ZERO
	foam.damping_min = 0.45 * k
	foam.damping_max = 0.75 * k
	# The small foam all along a back that comes through the surface.
	lace = _made(130, 1.5, 18 if great else 14, FOAM, LIES, 4)
	lace.one_shot = false
	lace.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	lace.direction = Vector3.RIGHT
	lace.spread = 180.0
	lace.flatness = 1.0
	lace.gravity = Vector3.ZERO
	lace.initial_velocity_min = 0.05 * k
	lace.initial_velocity_max = 0.3 * k
	# Water running off the flukes, the flippers and the jaw in the air.
	run = _made(150, 0.8, 2, DROPS)
	run.one_shot = false
	run.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	run.direction = Vector3.DOWN
	run.spread = 25.0
	run.initial_velocity_max = 0.5 * k
	run.gravity = Vector3(0, -6.0, 0)


## The pictures of a `what` `n` pixels wide side by side, white with a shaded foot; every `seed` is another.
static func _sheet(what: int, n: int, seed: int) -> ImageTexture:
	var key := Vector3i(what, n, seed)
	if _drawn.has(key):
		return _drawn[key]
	var big := FastNoiseLite.new()
	big.seed = seed
	big.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	big.frequency = 0.9 / sqrt(float(n) * 3.0)
	var fine := FastNoiseLite.new()
	fine.seed = seed + 7
	fine.noise_type = FastNoiseLite.TYPE_SIMPLEX
	fine.frequency = 0.24
	var high := 0.5 if what == PUFF else 0.3
	var field := PackedFloat32Array()
	field.resize(n * n)
	for y in n:
		for x in n:
			var d := Vector2((x + 0.5) / n - 0.5, ((y + 0.5) / n - 0.5) * 0.5 / high).length() * 2.0
			field[y * n + x] = 1.0 - d + big.get_noise_2d(x, y) * 0.75 + fine.get_noise_2d(x, y) * 0.28 if d < 1.0 else -1.0
	var img := Image.create_empty(n * FRAMES, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	var foot := maxi(n / 9, 1)
	for f in FRAMES:
		var least := 0.16 + 0.15 * f
		for y in n:
			for x in n:
				if field[y * n + x] > least:
					# A puff has its shade beneath, a patch of foam all round where it thins out.
					var lit := y + foot < n and field[(y + foot) * n + x] > least if what == PUFF else field[y * n + x] > least + 0.12
					img.set_pixel(f * n + x, y, Color(1, 1, 1) if lit else Color(0.71, 0.85, 0.93))
	_drawn[key] = ImageTexture.create_from_image(img)
	return _drawn[key]


## `n` of them living `life` seconds, `px` pixels wide; `what`: PUFF, LIES or a plain drop (-1), `seed` which of them.
func _made(n: int, life: float, px: int, ramp: Array, what := -1, seed := 0) -> CPUParticles3D:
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
		mat.set_shader_parameter("shape", _sheet(what, px, seed))
		mat.set_shader_parameter("frames", FRAMES)
		mat.set_shader_parameter("flips", FRAMES - 0.01)
	return p


func blow(at: Vector3, lean := Vector3.ZERO) -> void:
	_lag = Vector3.ZERO
	carry(at, Vector3.ZERO, 0.0)
	var time := BLOW_TIME * sqrt(size)
	var fast := 2.0 * BLOW_HIGH * size / time
	for p: CPUParticles3D in [mist, haze]:
		p.initial_velocity_min = fast * 0.3
		p.initial_velocity_max = fast
		p.damping_min = fast / time
		p.damping_max = fast / time * 1.15
	for p: CPUParticles3D in [mist, haze, drops]:
		p.direction = (Vector3.UP + lean).normalized()
		p.restart()


## Each frame: the blow goes along with the blowholes at `at`, hanging back from a whale that swims `pace` (units a second).
func carry(at: Vector3, pace: Vector3, delta: float) -> void:
	_lag -= pace * 0.12 * delta
	_hole = at
	mist.position = _hole + _lag
	haze.position = mist.position
	drops.position = _hole


## A great splash on the water at `at`, `wide` (half its size along x and z).
func crash(at: Vector3, wide: Vector2, power := 1.0) -> void:
	var k := sqrt(size)
	for p: CPUParticles3D in [burst, spray, foam]:
		p.position = at + (Vector3(0, LIES_UP, 0) if p == foam else Vector3.ZERO)
		p.emission_box_extents = Vector3(wide.x, 0.0 if p == foam else 0.02, wide.y)
		p.initial_velocity_min = (0.1 if p == foam else 1.0) * k
		p.initial_velocity_max = (1.9 if p == foam else 5.0 if p == burst else 6.4) * power * k
		p.restart()


## Each frame: where of its body cuts the surface, and where of it is high over it (world points).
func follow(cut: PackedVector3Array, wet: PackedVector3Array) -> void:
	lace.emitting = not cut.is_empty()
	lace.position.y = LIES_UP
	if lace.emitting:
		lace.emission_points = cut
	run.emitting = not wet.is_empty()
	if run.emitting:
		run.emission_points = wet
