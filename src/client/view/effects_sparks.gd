extends "res://src/client/view/effects_fires.gd"
## Effects, part 4 (see effects.gd): the effects of a moment: bits off worked material,
## a puffball's spores, dust round a thing set down, the glow over a death's sack and
## the stars of a skill's new level.

## Bits flying off worked material (see burst): emitters used in turn and bits in each;
## their colour is the material's tint (PixelTextures.tint).
const BURSTS := 4
const BURST_BITS := 8
## Stars of a skill's new level (see level_sparks).
const LEVEL_STARS := 14
## Specks of dust a thing set down raises per cell it stands on (dust).
const DUST_BITS := 6

## Bits flying off what the hands work (see burst): the emitters, used in turn, and the
## bursts waiting for the strike, [seconds left, where, material] each.
var _bursts: Array[CPUParticles3D] = []
var _burst_next := 0
var _burst_wait := []
## The spores of a puffball picked (puff), made on first use.
var _puff: CPUParticles3D


## A few bits of material `m` (Mat) flying off world point `at` in `delay` seconds, when
## the tool strikes: chips of a trunk, crumbs of earth and stone, leaves off a bush.
func burst(at: Vector3, m: int, delay := 0.0) -> void:
	if not enabled:
		return
	_burst_wait.append([delay, at, m])


func _burst_now(at: Vector3, m: int) -> void:
	if _bursts.size() < BURSTS:
		var e := _emitter(BURST_BITS, 0.55, Vector2(PX, PX), 1.0)
		e.one_shot = true
		e.explosiveness = 0.9
		e.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		e.emission_sphere_radius = 0.12
		e.direction = Vector3.UP
		e.spread = 70.0
		e.initial_velocity_min = 1.2
		e.initial_velocity_max = 2.4
		e.gravity = Vector3(0.0, -9.0, 0.0)
		e.scale_amount_min = 1.0
		e.scale_amount_max = 2.0
		(e.mesh as QuadMesh).material.set_shader_parameter("sky_only", 0.0)
		_bursts.append(e)
	var p := _bursts[_burst_next]
	_burst_next = (_burst_next + 1) % BURSTS
	# The bits are the colour of the material's texture, a little lighter.
	var c: Color = PixelTextures.tint(m).lightened(0.12)
	p.color_ramp = _ramp([c.lightened(0.15), c, c.darkened(0.25)])
	p.position = at
	p.restart()


## A puff of brown spores breathed out of a puffball picked at `at`, `delay` seconds on
## (as the hand reaches it): a soft cloud that rises a little and drifts off.
func puff(at: Vector3, delay := 0.0) -> void:
	if not enabled or not is_inside_tree():
		return
	get_tree().create_timer(delay).timeout.connect(_puff_now.bind(at))


func _puff_now(at: Vector3) -> void:
	if _puff == null:
		_puff = _emitter(18, 2.2, Vector2(2.0 * PX, 2.0 * PX), 1.0)
		_puff.one_shot = true
		_puff.explosiveness = 0.85
		_puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		_puff.emission_sphere_radius = 0.1
		_puff.direction = Vector3.UP
		_puff.spread = 60.0
		_puff.initial_velocity_min = 0.3
		_puff.initial_velocity_max = 0.8
		_puff.gravity = Vector3(0.15, 0.1, 0.0)
		_puff.damping_min = 0.6
		_puff.damping_max = 1.0
		_puff.scale_amount_min = 1.0
		_puff.scale_amount_max = 2.0
		_puff.scale_amount_curve = _curve([0.5, 1.0])
		_puff.color_ramp = _ramp([Color(0.55, 0.42, 0.28, 0.0), Color(0.6, 0.47, 0.3, 0.7), Color(0.66, 0.55, 0.4, 0.0)])
		(_puff.mesh as QuadMesh).material.set_shader_parameter("sky_only", 0.0)
	_puff.position = at
	_puff.restart()


## Dust thrown out low round a thing just set down on ground of material `m` (Mat, -1
## for none known): from the edges of its square `size` cells across, its north-west
## corner at world point `corner`, settling at once (Props, a thing dropping in place).
func dust(corner: Vector3, size: float, m: int) -> void:
	if not enabled:
		return
	var p := _emitter(DUST_BITS * int(maxf(1.0, size * size)), 0.5, Vector2(PX, PX), 1.0)
	var half := size * CELL * 0.5
	p.position = corner + Vector3(half, 0.06, half)
	p.one_shot = true
	p.explosiveness = 0.95
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(half, 0.02, half)
	p.direction = Vector3.UP
	p.spread = 85.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.3
	p.gravity = Vector3(0.0, -4.0, 0.0)
	p.damping_min = 1.5
	p.damping_max = 2.5
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	var c: Color = PixelTextures.tint(m).lightened(0.2) if m >= 0 else Color(0.62, 0.56, 0.48)
	p.color_ramp = _ramp([c.lightened(0.15), c, Color(c.r, c.g, c.b, 0.0)])
	(p.mesh as QuadMesh).material.set_shader_parameter("sky_only", 0.0)
	p.finished.connect(p.queue_free)
	p.emitting = true


## A glow over a sack left by a death, so it is found from afar: a few amber star
## sparkles drifting slowly out of it every way and twinkling out, and a small warm
## light on the ground at night.
func sack_glow(at: Vector3) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var p := _emitter(10, 2.4, Vector2(STAR.size(), STAR.size()) * PX, 2.2)
	remove_child(p)
	root.add_child(p)
	p.position = at + Vector3(0.0, 0.25, 0.0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.2
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.12
	p.initial_velocity_max = 0.3
	p.gravity = Vector3(0.0, 0.05, 0.0)
	p.color_ramp = _ramp([Color(1.0, 0.85, 0.4, 0.0), Color(1.0, 0.92, 0.55, 1.0), Color(1.0, 0.8, 0.35, 0.3),
		Color(1.0, 0.85, 0.45, 1.0), Color(1.0, 0.65, 0.2, 0.0)])
	var mat: ShaderMaterial = (p.mesh as QuadMesh).material
	mat.set_shader_parameter("sky_only", 0.0)
	mat.set_shader_parameter("shape", _star())
	p.emitting = true
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.75, 0.3)
	light.light_energy = 2.5
	# The reach in the world, made the drawn range by anchor.
	light.omni_range = 3.0
	light.shadow_enabled = false
	root.add_child(light)
	anchor(light, at + Vector3(0.0, 0.5, 0.0))
	return root


## Gold stars rising round the feet `at` (world units) of one whose skill rose to a new
## level (LevelUp): a burst of them, slow, gone in a couple of seconds.
func level_sparks(at: Vector3) -> void:
	if not enabled:
		return
	var p := _emitter(LEVEL_STARS, 1.8, Vector2(STAR.size(), STAR.size()) * PX, 1.5)
	p.position = at + Vector3(0.0, 0.4, 0.0)
	p.one_shot = true
	p.explosiveness = 0.75
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.45
	p.direction = Vector3.UP
	p.spread = 25.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 1.6
	p.gravity = Vector3(0.0, -0.3, 0.0)
	p.color_ramp = _ramp([Color(1.0, 0.92, 0.55, 1.0), Color(1.0, 0.82, 0.35, 1.0), Color(1.0, 0.7, 0.25, 0.0)])
	var mat: ShaderMaterial = (p.mesh as QuadMesh).material
	mat.set_shader_parameter("sky_only", 0.0)
	mat.set_shader_parameter("shape", _star())
	p.finished.connect(p.queue_free)
	p.emitting = true
