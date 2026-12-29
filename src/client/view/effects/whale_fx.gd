extends Node3D
## What a whale does to the water: its blow, which goes along with it, the water that runs off its flukes, the splash of a leap
## and the foam it leaves. All of it in flat puffs that break up into bits, and drops.
const PX := 1.0 / 16.0
const FOAM := [Color(0.93, 0.98, 1.0, 0.95), Color(0.84, 0.93, 0.96, 0.8), Color(0.75, 0.88, 0.92, 0.45), Color(0.7, 0.85, 0.9, 0.0)]
const MIST := [Color(1.0, 1.0, 1.0, 0.95), Color(0.97, 0.99, 1.0, 0.9), Color(0.92, 0.97, 1.0, 0.75), Color(0.88, 0.95, 0.98, 0.5)]
const DROPS := [Color(0.97, 1.0, 1.0), Color(0.88, 0.96, 0.99), Color(0.74, 0.88, 0.95, 0.9)]
## A drop drawn out as it flies, a lens of foam that lies on the water: each in FRAMES pictures, from whole to its last bit (_sheet).
enum {JET, LENS}
const FRAMES := 4
## The blow of a whale of size 1: how high it goes (units) and in how many seconds.
const BLOW_HIGH := 1.25
## A picture that lies on the water is set half its height up, else the water hides its foot.
const LIES_UP := 5.0 * PX
const BLOW_TIME := 0.42
static var _drawn := {}
var fx
var size := 1.0
var mist: CPUParticles3D
var drops: CPUParticles3D
var burst: CPUParticles3D
var spray: CPUParticles3D
var foam: CPUParticles3D
var ring: CPUParticles3D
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
	# A leap throws up a crown of drops and a ring of foam that runs outward from it, and leaves lenses of foam where it fell.
	burst = _made(300, 1.5, 8, DROPS, JET)
	burst.explosiveness = 0.9
	spray = _made(260, 1.7, 1, DROPS)
	spray.explosiveness = 0.85
	for p: CPUParticles3D in [burst, spray]:
		p.spread = 9.0
		p.gravity = Vector3(0, -7.5, 0)
	ring = _made(190, 3.4, 18 if great else 12, FOAM, LENS)
	ring.explosiveness = 1.0
	ring.spread = 2.0
	ring.gravity = Vector3.ZERO
	foam = _made(150, 4.2, 26 if great else 14, FOAM, LENS)
	foam.explosiveness = 0.95
	foam.lifetime_randomness = 0.3
	foam.direction = Vector3.RIGHT
	foam.spread = 180.0
	foam.flatness = 1.0
	foam.gravity = Vector3.ZERO
	# The thin foam all along a back that comes through the surface.
	lace = _made(150, 0.75, 12 if great else 8, FOAM, LENS)
	lace.one_shot = false
	lace.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	lace.spread = 0.0
	lace.gravity = Vector3.ZERO
	lace.initial_velocity_max = 0.0
	# Water running off the flukes, the flippers and the jaw in the air.
	run = _made(150, 0.8, 8, DROPS, JET)
	run.one_shot = false
	run.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	run.direction = Vector3.DOWN
	run.spread = 4.0
	run.initial_velocity_max = 0.3 * k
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
		var wide := n * 0.5 * (1.0 - f * 0.17)
		var deep := maxf(wide * 0.3, 1.0)
		var inside := func(x: int, y: int) -> bool:
			return pow((x + 0.5 - n * 0.5) / wide, 2.0) + pow((y + 0.5 - n * 0.5) / deep, 2.0) <= 1.0
		for y in n:
			for x in n:
				# It opens in its middle as it goes, till a thin rim is left.
				var hole := f > 0 and pow((x + 0.5 - n * 0.5) / wide, 2.0) + pow((y + 0.5 - n * 0.5) / deep, 2.0) < f * 0.2
				if inside.call(x, y) and not hole:
					img.set_pixel(f * n + x, y, Color(1, 1, 1) if inside.call(x, y + 1) and f < 2 else pale)
	_drawn[key] = ImageTexture.create_from_image(img)
	return _drawn[key]


## `n` of them living `life` seconds, `px` pixels wide; `what`: JET, LENS or a plain drop (-1).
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
	var out := PackedVector3Array()
	var up := PackedVector3Array()
	for i in 72:
		var d := Vector2.from_angle(TAU * i / 72.0)
		var way := Vector3(d.x / wide.x, 0.0, d.y / wide.y).normalized()
		rim.append(Vector3(d.x * wide.x, 0.0, d.y * wide.y))
		out.append(way)
		up.append((way * 0.55 + Vector3.UP).normalized())
	for p: CPUParticles3D in [burst, spray, ring]:
		p.position = at
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_DIRECTED_POINTS
		p.emission_points = rim
		p.emission_normals = out if p == ring else up
		p.initial_velocity_min = (1.5 if p == ring else 2.2) * power * k
		p.initial_velocity_max = (1.7 if p == ring else 5.2) * power * k
	ring.position.y += LIES_UP
	ring.damping_min = 0.4 * power
	ring.damping_max = 0.4 * power
	foam.position = at + Vector3(0, LIES_UP, 0)
	foam.emission_box_extents = Vector3(wide.x, 0.0, wide.y) * 0.8
	foam.initial_velocity_max = 0.15 * k
	for p: CPUParticles3D in [burst, spray, ring, foam]:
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
