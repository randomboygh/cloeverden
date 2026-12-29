extends Node3D
## What a whale does to the water: its blow, the water that runs off its flukes, the splash of a leap and the foam it leaves.
const PX := 1.0 / 16.0
const FOAM := [Color(0.93, 0.98, 1.0, 0.95), Color(0.84, 0.93, 0.96, 0.8), Color(0.75, 0.88, 0.92, 0.45), Color(0.7, 0.85, 0.9, 0.0)]
const MIST := [Color(0.97, 0.99, 1.0, 0.85), Color(0.92, 0.96, 0.98, 0.6), Color(0.88, 0.94, 0.97, 0.3), Color(0.85, 0.92, 0.96, 0.0)]
var fx
var size := 1.0
var mist: CPUParticles3D
var drops: CPUParticles3D
var burst: CPUParticles3D
var foam: CPUParticles3D
var lace: CPUParticles3D
var run: CPUParticles3D


func _init(f, s := 1.0) -> void:
	fx = f
	size = s


func _ready() -> void:
	mist = _made(420, 2.1, 2, MIST)
	mist.scale_amount_min = 0.5
	mist.scale_amount_max = 1.0
	mist.explosiveness = 0.72
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	mist.emission_sphere_radius = 0.07
	mist.direction = Vector3.UP
	mist.spread = 15.0
	mist.initial_velocity_min = 1.2
	mist.initial_velocity_max = 6.6
	mist.damping_min = 2.6
	mist.damping_max = 3.6
	mist.gravity = Vector3(0.35, -0.25, 0.1)
	burst = _made(900, 1.5, 3, [Color(0.95, 0.99, 1.0), Color(0.9, 0.96, 0.98), Color(0.8, 0.91, 0.95, 0.9), Color(0.74, 0.88, 0.93, 0.5)])
	burst.scale_amount_min = 0.34
	burst.explosiveness = 0.85
	burst.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	burst.direction = Vector3.UP
	burst.spread = 42.0
	burst.initial_velocity_min = 1.0
	burst.initial_velocity_max = 6.4
	burst.gravity = Vector3(0, -7.5, 0)
	foam = _made(1100, 5.0, 3, FOAM)
	foam.scale_amount_min = 0.34
	foam.explosiveness = 0.9
	foam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	foam.direction = Vector3.RIGHT
	foam.spread = 180.0
	foam.flatness = 1.0
	foam.gravity = Vector3.ZERO
	foam.initial_velocity_min = 0.1
	foam.initial_velocity_max = 1.9
	foam.damping_min = 0.45
	foam.damping_max = 0.75
	# The small foam all along a back that comes through the surface.
	lace = _made(120, 1.7, 1, FOAM)
	lace.one_shot = false
	lace.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	lace.direction = Vector3.RIGHT
	lace.spread = 180.0
	lace.flatness = 1.0
	lace.gravity = Vector3.ZERO
	lace.initial_velocity_min = 0.05
	lace.initial_velocity_max = 0.3
	# Water running off the flukes, the flippers and the jaw in the air.
	run = _made(130, 0.8, 1, [Color(0.95, 0.99, 1.0), Color(0.8, 0.91, 0.96)])
	run.one_shot = false
	run.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	run.direction = Vector3.DOWN
	run.spread = 25.0
	run.initial_velocity_max = 0.5
	run.gravity = Vector3(0, -6.0, 0)
	_scaled()


func _made(n: int, life: float, px: int, ramp: Array) -> CPUParticles3D:
	var k := sqrt(size)
	var p: CPUParticles3D = fx._emitter(int(n * minf(k, 2.0)), life * k, Vector2(PX, PX) * minf(roundf(px * maxf(1.0, pow(size, 0.4))), 3.0), 1.0)
	fx.remove_child(p)
	add_child(p)
	p.one_shot = true
	p.color_ramp = fx._ramp(ramp)
	(p.mesh as QuadMesh).material.set_shader_parameter("sky_only", 0.0)
	(p.mesh as QuadMesh).material.render_priority = 5
	return p


func _scaled() -> void:
	var k := sqrt(size)
	for p: CPUParticles3D in [mist, burst, foam, lace, run]:
		p.initial_velocity_min *= k
		p.initial_velocity_max *= k
	mist.emission_sphere_radius *= size


func blow(at: Vector3, lean := Vector3.ZERO) -> void:
	mist.position = at
	mist.direction = (Vector3.UP + lean).normalized()
	mist.initial_velocity_max = 6.6 * sqrt(size)
	mist.restart()


## A great splash on the water at `at`, `wide` (half its size along x and z).
func crash(at: Vector3, wide: Vector2, power := 1.0) -> void:
	burst.position = at
	burst.emission_box_extents = Vector3(wide.x, 0.02, wide.y)
	burst.initial_velocity_max = 6.4 * power * sqrt(size)
	burst.restart()
	foam.position = at + Vector3(0, 0.03, 0)
	foam.emission_box_extents = Vector3(wide.x, 0.0, wide.y)
	foam.initial_velocity_max = 1.9 * power * sqrt(size)
	foam.restart()


## Each frame: where of its body cuts the surface, and where of it is high over it (world points).
func follow(cut: PackedVector3Array, wet: PackedVector3Array) -> void:
	lace.emitting = not cut.is_empty()
	if lace.emitting:
		lace.emission_points = cut
	run.emitting = not wet.is_empty()
	if run.emitting:
		run.emission_points = wet
