extends Node3D
## Sparks and black smoke over the lava of a crater: the chunks that show enough molten
## rock (Mat.MOLTEN) to the open sky are gathered into craters, each with its vent at the
## molten cell nearest their middle; the VENTS nearest the view throw up sparks that fall
## back and a wide plume of black smoke that rises and drifts, and their middles steer the
## melt in the world's shader (it flows out from them). A lava cave's pools give none.
## Effects hands over the cells that cast light chunk by chunk (set_spots, as GlowLights
## `lit`) and makes the emitters (its _emitter), so they draw and veil as a fire's do.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")

const CELL := WorldData.CELL
## A pixel of the world, in world units (Effects.PX).
const PX := 1.0 / 16.0
## How many vents burn at once: the nearest to the view.
const VENTS := 2
## A chunk with fewer molten cells showing is no vent (a trickle, a puddle).
const VENT_MIN := 8
## Chunks of molten rock whose middles lie within this of each other (world units) are one crater.
const CRATER := 24.0
## The world shader's globals the craters' middles go to (world.gdshader lava_flow_a, _b).
const FLOW: Array[StringName] = [&"lava_flow_a", &"lava_flow_b"]
## Vents farther than this from the middle of the view (world units) burn none.
const NEAR := 26.0
## How often the vents are handed to the nearest chunks, in seconds.
const PICK_EVERY := 0.5
## How high over the lava the sparks start, and the smoke (world units).
const SPARK_LIFT := 0.2
const SMOKE_LIFT := 0.8

## A puff of smoke is a round blot this many pixels across, lit on its upper left (_puff).
const PUFF := 10

## The molten cells of each chunk showing at least VENT_MIN of them (world units).
var pools := {}
## The sparks and the smoke of each vent burning (VENTS pairs), and where each burns
## (INF while unused).
var sparks: Array[CPUParticles3D] = []
var smoke: Array[CPUParticles3D] = []
var places: Array[Vector3] = []
## How far the molten rock of each crater reaches from there (world units; CraterFires burn round it).
var rims: Array[float] = []
var _wait := 0.0
## The craters found last (_craters: [middle, rim]), and whether the pools changed since, and the view's
## place then in steps of 4 units.
var _found: Array = []
var _changed := false
var _seen_at := Vector2i(1 << 30, 0)


## Makes the emitters with `fx` (Effects: _emitter, _ramp, _curve, _fogged).
func setup(fx) -> void:
	for i in VENTS:
		# Sparks spat up out of the melt, falling back yellow to red.
		var s: CPUParticles3D = fx._emitter(56, 2.2, Vector2(3.0 * PX, 3.0 * PX), 1.0)
		s.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		s.emission_sphere_radius = 1.2
		s.direction = Vector3.UP
		s.spread = 40.0
		s.initial_velocity_min = 2.6
		s.initial_velocity_max = 4.6
		s.gravity = Vector3(0.0, -3.2, 0.0)
		s.explosiveness = 0.35
		s.color_ramp = fx._ramp([Color(1.0, 1.0, 0.8, 1.0), Color(1.0, 0.85, 0.3, 1.0), Color(1.0, 0.5, 0.1, 1.0), Color(0.9, 0.25, 0.08, 0.0)])
		fx._fogged(s)
		sparks.append(s)
		# Thick black smoke rising in a plume, swelling and drifting off as it goes.
		var k: CPUParticles3D = fx._emitter(48, 7.0, Vector2(PUFF * PX, PUFF * PX), 1.0)
		((k.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter(&"shape", _puff())
		k.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		k.emission_sphere_radius = 1.4
		k.direction = Vector3.UP
		k.spread = 8.0
		k.initial_velocity_min = 0.7
		k.initial_velocity_max = 1.0
		k.gravity = Vector3(0.18, 0.05, 0.08)
		k.scale_amount_min = 1.0
		k.scale_amount_max = 1.6
		k.scale_amount_curve = fx._curve([0.6, 1.0, 1.7])
		k.color_ramp = fx._ramp([Color(0.16, 0.14, 0.13, 0.0), Color(0.15, 0.13, 0.13, 0.95), Color(0.2, 0.19, 0.19, 0.85),
			Color(0.3, 0.29, 0.29, 0.0)])
		fx._fogged(k, 1.0)
		smoke.append(k)
		places.append(Vector3.INF)
		rims.append(0.0)


## Notes the cells of chunk `key` that cast light, of materials `mats` (none when it goes).
func set_spots(key: Vector2i, at: PackedVector3Array, mats: PackedByteArray) -> void:
	var molten := PackedVector3Array()
	for j in mini(at.size(), mats.size()):
		if Mat.shader_bits[mats[j]] & Mat.MOLTEN:
			molten.append(at[j])
	if molten.size() < VENT_MIN:
		if pools.erase(key):
			_changed = true
			_wait = 0.0
		return
	pools[key] = molten
	_changed = true
	_wait = minf(_wait, 0.1)


## Hands the emitters to the craters open to the sky nearest the screen-plane point `view`
## of world `world`, and tells the world's shader where their middles are (lava_flow_a, _b:
## the melt flows out from there).
func update(delta: float, view: Vector2, world) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = PICK_EVERY
	# Gathered again only when the pools change or the view moves on a few units.
	var at := Vector2i((view / 4.0).floor())
	if _changed or at != _seen_at:
		_changed = false
		_seen_at = at
		_found = _craters(view, world)
	var craters := _found
	for i in VENTS:
		var p: Vector3 = craters[i][0] if i < craters.size() else Vector3.INF
		rims[i] = craters[i][1] if i < craters.size() else 0.0
		RenderingServer.global_shader_parameter_set(FLOW[i], Vector4(p.x, p.y, p.z, 1.0) if p != Vector3.INF else Vector4.ZERO)
		if p == places[i]:
			continue
		places[i] = p
		var on := p != Vector3.INF
		sparks[i].emitting = on
		smoke[i].emitting = on
		if on:
			sparks[i].position = p + Vector3(0.0, SPARK_LIFT, 0.0)
			smoke[i].position = p + Vector3(0.0, SMOKE_LIFT, 0.0)
			sparks[i].restart()
			smoke[i].restart()


## The middles of the craters nearest `view` (up to VENTS, nearest first): the chunks of
## molten rock near it gathered into craters (chunks whose middles lie within CRATER of the
## first one's), each [its molten cell nearest the middle of all their cells, how far from there the farthest of them
## lies]. A pool under a ceiling (a lava cave) is none.
func _craters(view: Vector2, world) -> Array:
	var near: Array = []
	for key: Vector2i in pools:
		var at: PackedVector3Array = pools[key]
		var mid := Vector3.ZERO
		for p in at:
			mid += p
		mid /= at.size()
		var d := PixelView.screen_plane(mid).distance_squared_to(view)
		if d < NEAR * NEAR:
			near.append([d, mid, at])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var out: Array = []
	var used := {}
	for i in near.size():
		if out.size() >= VENTS:
			break
		if used.has(i):
			continue
		var first: Vector3 = near[i][1]
		var sum := Vector3.ZERO
		var n := 0
		var cells: Array = []
		for j in range(i, near.size()):
			if used.has(j) or Vector2(near[j][1].x - first.x, near[j][1].z - first.z).length() > CRATER:
				continue
			used[j] = true
			var at: PackedVector3Array = near[j][2]
			sum += near[j][1] * at.size()
			n += at.size()
			cells.append(at)
		var mid := sum / n
		var best := Vector3.INF
		for at: PackedVector3Array in cells:
			for p in at:
				if Vector2(p.x - mid.x, p.z - mid.z).length_squared() < Vector2(best.x - mid.x, best.z - mid.z).length_squared():
					best = p
		if world.roof_level(floori(best.x / CELL), floori(best.z / CELL)) < floori(best.y / CELL):
			var rim := 0.0
			for at: PackedVector3Array in cells:
				for p in at:
					rim = maxf(rim, Vector2(p.x - best.x, p.z - best.z).length())
			out.append([best, rim])
	return out


## The picture of a puff of smoke: a round blot PUFF pixels across, its upper left lighter
## and its lower right darker, so the plume has some body; the ramp's colour tints it.
static func _puff() -> ImageTexture:
	var img := Image.create_empty(PUFF, PUFF, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var mid := (PUFF - 1) * 0.5
	for y in PUFF:
		for x in PUFF:
			var d := Vector2(x - mid, y - mid)
			if d.length() > mid + 0.3:
				continue
			# Upper left towards the light; the picture's y runs down.
			var lit := -(d.x + d.y) / (2.0 * mid)
			var shade := 1.0 if lit > 0.35 else (0.8 if lit > -0.3 else 0.62)
			img.set_pixel(x, y, Color(shade, shade, shade, 1.0))
	return ImageTexture.create_from_image(img)
