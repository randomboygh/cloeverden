extends "res://src/client/view/effects/effects_fires.gd"
## Effects, part 4 (see effects.gd): the effects of a moment: bits off worked material, a glint on glass,
## tufts of fur and feathers off a beast struck, a puffball's spores, dust round a thing set down, the glow over a death's sack and
## the stars of a skill's new level.

## Bits flying off worked material (see burst): emitters used in turn and bits in each;
## their colour is the material's tint (PixelTextures.tint).
const BURSTS := 4
const BURST_BITS := 8
## What a snowball breaks up into (splat): the clumps flung about and the fine snow hanging after them, each [bits,
## seconds they last, their speed, their fall, how wide they fly (degrees), the largest (px)].
const SPLAT := [[32, 0.55, 2.6, 8.0, 85.0, 2.0], [20, 0.8, 0.9, 1.2, 180.0, 1.0]]
## A shaded bit of it beside a light one.
const SPLAT_SHADE := Color(0.86, 0.91, 0.97)
var _splats: Array[CPUParticles3D] = []
## Tufts of fur and feathers off a beast struck (see tufts, the user's pick 31 of the new
## effects, 2026-12-05: no blood): emitters used in turn; how many come off a blow of
## each coat, how long they fly and how fast they fall (world units a second squared;
## the air holds feathers up, they flutter down slowly, curving their own ways by
## TUFT_CURVE), FUR_PUSH / FEATHER_PUSH the speeds they fly off at.
const TUFTS := 3
const FUR_BITS := 5
const FEATHER_BITS := 4
## Of a shell or of scales chips fly off, harder and soon down; a blow at its strongest (`power` 1) knocks off
## TUFTS_MORE times as many of anything (the user's pick 2027-01-02).
const SHELL_BITS := 5
const SHELL_TIME := 0.9
const SHELL_FALL := 6.0
const SHELL_PUSH := Vector2(1.6, 2.8)
const TUFTS_MORE := 2.4
const FUR_TIME := 1.8
const FEATHER_TIME := 3.0
const FUR_FALL := 2.2
const FEATHER_FALL := 0.7
const FUR_PUSH := Vector2(0.8, 1.8)
const FEATHER_PUSH := Vector2(0.8, 1.6)
const TUFT_CURVE := 0.9
## A tuft is drawn TUFT_PX pixels across in the beast's own colours (Creatures.coat_colors,
## a colour each), turning as it flies: a frame of TUFT_SHAPES each (row 0 fur, row 1 a
## feather, row 2 a chip of a shell or a scale; `#` its body, `v` its shaded side, `o` its light edge or a feather's quill),
## TUFT_FLIPS frames over its flight.
const TUFT_PX := 5
const TUFT_FLIPS := Vector2(4.0, 8.0)
const TUFT_SHAPES := [
	[
		[".....", ".o#..", ".##v.", "..v..", "....."],
		[".....", "..o..", ".#o#.", "..vv.", "....."],
		[".....", ".....", ".o##.", ".#vv.", "....."],
		[".....", "..#..", ".o#v.", ".v...", "....."],
	],
	[
		[".....", "...o#", "..o#v", ".o#v.", "o...."],
		[".....", ".....", "#ooo.", ".vvvo", "....."],
		["...o.", "..o#.", ".o#v.", ".ov..", "....."],
		["....o", "..#o.", ".#o..", "o#v..", "....."],
	],
	[
		[".....", ".oo..", ".##v.", "..v..", "....."],
		[".....", "..o..", ".o#v.", "..v..", "....."],
		[".....", ".....", ".o#..", ".#v..", "....."],
		[".....", "..oo.", "..#v.", ".....", "....."],
	],
]
const TUFT_TONES := {"#": 0.85, "v": 0.62, "o": 1.0}
## The least light tufts are drawn in at night (unshaded, they dim with the sky; the beast
## they come off is mostly struck by torchlight).
const TUFT_DARK := 0.4
## Stars of a skill's new level (see level_sparks).
const LEVEL_STARS := 14
## Specks of dust a thing set down raises per cell it stands on (dust).
const DUST_BITS := 6
## How long a glint on glass shines (seconds, see glint).
const GLINT_TIME := 0.55
## How many times as long a big glint shines (ore through stone).
const BIG_GLINT := 1.6
## World units a big glint is drawn nearer the camera in depth alone (particle.gdshader `behind`).
const BIG_NEAR := 2.5

## Bits flying off what the hands work (see burst): the emitters, used in turn, and the
## bursts waiting for the strike, [seconds left, where, material] each.
var _bursts: Array[CPUParticles3D] = []
var _burst_next := 0
var _burst_wait := []
## The spores of a puffball picked (puff), made on first use.
var _puff: CPUParticles3D
## Tufts off a beast struck (see tufts): the emitters, used in turn, and the tufts waiting
## for the blow, [seconds left, where, feathers, colours, from] each.
var _tufts: Array[CPUParticles3D] = []
var _tuft_next := 0
var _tuft_wait := []
static var _tuft_picture: ImageTexture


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


## A snowball breaks up at world point `at` into bits of material `m`: more of them than a tool's blow strikes (burst),
## flung every way and falling soon, with a puff of the finest hanging a moment.
func splat(at: Vector3, m: int) -> void:
	if not enabled:
		return
	if _splats.is_empty():
		for one: Array in SPLAT:
			var e := _emitter(one[0], one[1], Vector2(PX, PX), 1.0)
			e.one_shot = true
			e.explosiveness = 1.0
			e.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			e.emission_sphere_radius = 0.08
			e.direction = Vector3.UP
			e.spread = one[4]
			e.initial_velocity_min = one[2] * 0.4
			e.initial_velocity_max = one[2]
			e.gravity = Vector3(0.0, -one[3], 0.0)
			e.scale_amount_min = 1.0
			e.scale_amount_max = one[5]
			(e.mesh as QuadMesh).material.set_shader_parameter("sky_only", 0.0)
			_splats.append(e)
	# Light bits and shaded ones among them: on white snow only the shaded are seen, on anything dark the light.
	var c: Color = PixelTextures.tint(m).lightened(0.35)
	var shades := Gradient.new()
	shades.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	shades.offsets = PackedFloat32Array([0.0, 0.4, 0.75])
	shades.colors = PackedColorArray([c.lightened(0.5), c * SPLAT_SHADE, c * SPLAT_SHADE * SPLAT_SHADE])
	for e in _splats:
		e.color_initial_ramp = shades
		e.position = at
		e.restart()


## Tufts of its `coat` (fur, feathers, chips of a shell or scales), more by the `power` of the blow, coming off a beast's body at world point `at`
## in `delay` seconds, as the blow meets it, struck by one standing at `from`: they fly off
## away from the blow and drift down, each one of `colors` (its own picture's, see
## Creatures.coat_colors). No blood: a meditative game (the user's pick, 2026-12-05).
func tufts(at: Vector3, coat: String, colors: PackedColorArray, from: Vector3, delay := 0.0, power := 0.0) -> void:
	if not enabled or colors.is_empty():
		return
	if delay <= 0.0:
		_tufts_now(at, coat, colors, from, power)
	else:
		_tuft_wait.append([delay, at, coat, colors, from, power])


## The tufts waiting for their blow, `delta` seconds on (Effects.update).
func _tufts_step(delta: float) -> void:
	for i in range(_tuft_wait.size() - 1, -1, -1):
		var t: Array = _tuft_wait[i]
		t[0] -= delta
		if t[0] <= 0.0:
			_tuft_wait.remove_at(i)
			_tufts_now(t[1], t[2], t[3], t[4], t[5])


func _tufts_now(at: Vector3, coat: String, colors: PackedColorArray, from: Vector3, power: float) -> void:
	var feathers := coat == "feathers"
	var shell := coat in ["shell", "scales"]
	if _tufts.size() < TUFTS:
		var e := _emitter(maxi(FUR_BITS, FEATHER_BITS), FEATHER_TIME, Vector2(TUFT_PX * PX, TUFT_PX * PX), 1.0)
		e.one_shot = true
		e.explosiveness = 0.9
		e.randomness = 0.4
		e.lifetime_randomness = 0.3
		e.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		e.emission_sphere_radius = 0.12
		e.spread = 65.0
		e.anim_offset_min = 0.0
		e.anim_offset_max = 1.0
		e.tangential_accel_min = -TUFT_CURVE
		e.tangential_accel_max = TUFT_CURVE
		# Each tuft a colour of the beast's own, not blended (color_initial_ramp).
		e.color_initial_ramp = Gradient.new()
		e.color_initial_ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		# Whole while they fly, fading out at the end.
		e.color_ramp = _ramp([Color.WHITE, Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
		var mat := (e.mesh as QuadMesh).material as ShaderMaterial
		mat.set_shader_parameter("sky_only", 0.0)
		mat.set_shader_parameter("shape", _tuft_shapes())
		mat.set_shader_parameter("frames", TUFT_SHAPES[0].size())
		mat.set_shader_parameter("rows", TUFT_SHAPES.size())
		_tufts.append(e)
	var p := _tufts[_tuft_next]
	_tuft_next = (_tuft_next + 1) % TUFTS
	p.amount = roundi((FEATHER_BITS if feathers else SHELL_BITS if shell else FUR_BITS) * lerpf(1.0, TUFTS_MORE, clampf(power, 0.0, 1.0)))
	p.lifetime = FEATHER_TIME if feathers else SHELL_TIME if shell else FUR_TIME
	p.gravity = Vector3(0.0, -(FEATHER_FALL if feathers else SHELL_FALL if shell else FUR_FALL), 0.0)
	p.damping_min = 1.2 if feathers else 0.4
	p.damping_max = 2.0 if feathers else 0.9
	var push := (FEATHER_PUSH if feathers else SHELL_PUSH if shell else FUR_PUSH) * lerpf(1.0, 1.35, power)
	p.initial_velocity_min = push.x
	p.initial_velocity_max = push.y
	# Off the far side of the body from the blow, and up.
	var away := Vector2(at.x - from.x, at.z - from.z).normalized()
	p.direction = Vector3(away.x * 0.8, 1.0, away.y * 0.8)
	var g := p.color_initial_ramp
	var offsets := PackedFloat32Array()
	for i in colors.size():
		offsets.append(float(i) / colors.size())
	g.offsets = offsets
	g.colors = colors
	var mat := (p.mesh as QuadMesh).material as ShaderMaterial
	mat.set_shader_parameter("row", 1 if feathers else 2 if shell else 0)
	mat.set_shader_parameter("flips", TUFT_FLIPS.y if feathers else TUFT_FLIPS.x)
	mat.set_shader_parameter("light", clampf(_light_given, TUFT_DARK, 1.0) if _light_given >= 0.0 else 1.0)
	p.position = at
	p.restart()


## The picture of TUFT_SHAPES: a row a coat, its frames side by side, grey by TUFT_TONES.
static func _tuft_shapes() -> ImageTexture:
	if _tuft_picture != null:
		return _tuft_picture
	var frames: int = TUFT_SHAPES[0].size()
	var img := Image.create_empty(frames * TUFT_PX, TUFT_SHAPES.size() * TUFT_PX, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for r in TUFT_SHAPES.size():
		for f in frames:
			var rows: Array = TUFT_SHAPES[r][f]
			for y in TUFT_PX:
				for x in TUFT_PX:
					var mark := str(rows[y])[x]
					if TUFT_TONES.has(mark):
						var t: float = TUFT_TONES[mark]
						img.set_pixel(f * TUFT_PX + x, r * TUFT_PX + y, Color(t, t, t, 1.0))
	_tuft_picture = ImageTexture.create_from_image(img)
	return _tuft_picture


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


## The sparks that lead one come back from a death to their sack (WayBack): LEAD_STARS stars as those over the sack
## and LEAD_DOTS specks, drawn LEAD_PULL world units a second squared towards it. They stay in the world where they were
## lit, not on the player (the user's word 2026-12-23): in a ring LEAD_RING wide round one who stands, LEAD_BACK behind
## the back of one who walks (LEAD_WALK units a second and over), who leaves them behind as a tail, drawn on towards the
## sack. The tail is longer than the ring: LEAD_STILL of the sparks are enough for one who stands, and a walker's are drawn
## twice as hard, else it would be off the screen before one sees where it bends. How many there are tells how near the sack
## is (the user's word 2026-12-29: few by it, very few far off): LEAD_MOST of them LEAD_CLOSE world units from it, only
## LEAD_FEW LEAD_FAR off and on.
const LEAD_STARS := 12
const LEAD_DOTS := 48
const LEAD_STILL := 0.5
const LEAD_WALK := 3.0
const LEAD_TIME := 2.4
const LEAD_PULL := 0.8
const LEAD_RING := 1.1
const LEAD_BACK := 0.5
const LEAD_MOST := 0.35
const LEAD_FEW := 0.06
const LEAD_CLOSE := 8.0
const LEAD_FAR := 40.0
var _lead: Array[CPUParticles3D] = []
var _lead_from := Vector3.INF
## Which way the player walks, 0 long for one who stands to 1 for one at LEAD_WALK, smoothed.
var _lead_walk := Vector3.ZERO


## Leads the player at `from` to `to` (world units, INF: nowhere, the last sparks fly out), `share` 0..1 of the sparks,
## `delta` seconds after the last time.
func lead(from: Vector3, to: Vector3, share: float, delta: float) -> void:
	var on := enabled and to.is_finite() and share > 0.0
	if _lead.is_empty():
		if not on:
			return
		_lead = [_lead_made(LEAD_STARS, true), _lead_made(LEAD_DOTS, false)]
	if delta > 0.0 and _lead_from.is_finite():
		var walk := Vector3(from.x - _lead_from.x, 0.0, from.z - _lead_from.z) / (delta * LEAD_WALK)
		_lead_walk = _lead_walk.lerp(walk.limit_length(1.0), 1.0 - exp(-8.0 * delta))
	_lead_from = from
	var way := Vector3(to.x - from.x, 0.0, to.z - from.z).normalized() if on else Vector3.ZERO
	var walks := _lead_walk.length()
	var near := lerpf(LEAD_MOST, LEAD_FEW, clampf(inverse_lerp(LEAD_CLOSE, LEAD_FAR, from.distance_to(to)), 0.0, 1.0)) if on else 0.0
	for p in _lead:
		if p.emitting != on:
			p.emitting = on
		if on:
			p.gravity = way * LEAD_PULL * (1.0 + walks) + Vector3(0.0, 0.04, 0.0)
			p.color.a = share
			p.emission_sphere_radius = lerpf(LEAD_RING, LEAD_BACK, walks)
			p.position = from + Vector3(0.0, 0.7, 0.0) + way * 0.4 * (1.0 - walks) - _lead_walk * LEAD_BACK
			_show_share(p, lerpf(LEAD_STILL, 1.0, walks) * near)


func _lead_made(count: int, star: bool) -> CPUParticles3D:
	var p := _emitter(count, LEAD_TIME, (Vector2(STAR.size(), STAR.size()) if star else Vector2.ONE) * PX, 1.5)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.3
	p.color_ramp = _ramp([Color(1.0, 0.62, 0.2, 0.0), Color(1.0, 0.74, 0.3, 1.0), Color(1.0, 0.6, 0.2, 0.4),
		Color(1.0, 0.7, 0.28, 1.0), Color(1.0, 0.5, 0.15, 0.0)])
	# Lit quickly: a tail starts at the back.
	p.color_ramp.offsets = PackedFloat32Array([0.0, 0.06, 0.45, 0.75, 1.0])
	var mat: ShaderMaterial = (p.mesh as QuadMesh).material
	mat.set_shader_parameter("sky_only", 0.0)
	if star:
		mat.set_shader_parameter("shape", _star())
	return p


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


## A glint on glass lying at world point `at` (DropGlints, a washed-up bottle as someone
## walks near): one white star that flashes up, swells and is gone in a moment. With `tint`
## the star is of that colour; a `big` one (ore through stone, OreSense) has longer arms, shines
## BIG_GLINT times as long, at the point itself, and is drawn BIG_NEAR nearer in depth alone: through
## the stone round a tunnel dug into a hill, as the sense would see it.
func glint(at: Vector3, tint := Color.WHITE, big := false) -> void:
	if not enabled:
		return
	var shape: Array = BIG_STAR if big else STAR
	# A coloured one less bright, or its colour is lost in the white.
	var p := _emitter(1, GLINT_TIME * (BIG_GLINT if big else 1.0), Vector2(shape.size(), shape.size()) * PX,
		2.4 if tint == Color.WHITE else 1.3)
	# Its middle on the glass, raised by half the star so the ground does not cut its lower arm.
	p.position = at + (Vector3.ZERO if big else Vector3(0.0, STAR.size() * 0.5 * PX, 0.0))
	p.one_shot = true
	p.explosiveness = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINT
	p.direction = Vector3.UP
	p.initial_velocity_min = 0.0
	p.initial_velocity_max = 0.0
	p.gravity = Vector3.ZERO
	p.scale_amount_curve = _curve([0.6, 1.0, 1.0, 0.6])
	p.color_ramp = _ramp([Color(1.0, 1.0, 1.0, 0.0), Color(1.0, 1.0, 0.95, 1.0) * tint, Color(0.9, 0.97, 1.0, 0.8) * tint,
		Color(0.8, 0.92, 1.0, 0.0) * tint])
	var mat: ShaderMaterial = (p.mesh as QuadMesh).material
	mat.set_shader_parameter("sky_only", 0.0)
	mat.set_shader_parameter("shape", _star(shape))
	if big:
		mat.set_shader_parameter("behind", -BIG_NEAR)
	p.finished.connect(p.queue_free)
	p.emitting = true
