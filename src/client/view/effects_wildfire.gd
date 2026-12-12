extends "res://src/client/view/effects_sparks.gd"
## Effects, part 5 (see effects.gd): the forest fire (Wildfire on the server, told by
## ActionsNature.fire_changed): flames up a burning tree with its smoke, low flames running
## through the grass, and one light over the fire; and lightning striking where the server
## says it did (strike_at). Its cost stays bounded on a phone: only the FIRE_EMITTERS
## burning columns nearest the view have flames (looked at again every FIRE_LOOK seconds),
## and the whole fire has one light, which casts no shadow.

## How many burning columns nearest the view draw their flames, and how often they are
## looked for again (seconds).
const FIRE_EMITTERS := 14
const FIRE_LOOK := 0.4
## Columns each way round a burning trunk looked at for its crown's top.
const CROWN_LOOK := 2
## The fire's one light: how bright, how far round its middle it reaches (world units, more
## for a bigger fire), and how fast it flickers.
const WILDFIRE_ENERGY := 2.4
const WILDFIRE_REACH := 7.0
const WILDFIRE_FLICKER := 9.0
## How far a full wind bends the fire's flames and smoke downwind (their gravity sideways).
const WILDFIRE_LEAN := Vector2(3.0, 1.6)

## A tongue of flame, three ways it flickers (see _tongues).
const FLAME_SHAPES := [
	["...o...", "...o...", "..oo...", "..ooo..", ".oooo..", ".ooxoo.", ".oxxxo.", "ooxxxoo", "ooxxxoo", ".ooxoo.", "..ooo.."],
	["....o..", "...oo..", "...oo..", "..ooo..", "..oooo.", ".ooxoo.", ".oxxxoo", "ooxxxoo", "ooxxxoo", ".ooxxo.", "..ooo.."],
	["..o....", "..oo...", "..oo...", ".ooo...", ".oooo..", ".ooxoo.", "ooxxxo.", "ooxxxoo", "ooxxxoo", ".oxxoo.", "..ooo.."],
]

## The burning columns: Vector2i(x, z) -> {kind, at (world point of the flames' foot), top
## (world height of the crown's top for a tree), struck, parts: its emitters, [] while it is
## not among the nearest}.
var wildfire := {}
var _fire_light: OmniLight3D
## The emitters made and not in use (see _give_parts).
var _flame_pool: Array[CPUParticles3D] = []
var _grass_pool: Array[CPUParticles3D] = []
var _smoke_pool: Array[CPUParticles3D] = []
var _tongue_shape: ImageTexture
var _fire_wait := 0.0
var _fire_clock := 0.0
## The wind the fire's emitters lean with ([dir, strength] as last given).
var _fire_blow := Vector3.INF


## A column of the forest fire caught (`fire` [kind, level, struck], Wildfire) or went out
## (`fire` empty).
func fire_at(col: Vector2i, fire: Array) -> void:
	if fire.is_empty():
		if wildfire.has(col):
			_free_parts(wildfire[col])
			wildfire.erase(col)
		return
	if wildfire.has(col):
		return
	var y: int = fire[1]
	var top := float(y + 1)
	if fire[0] == 0 and world != null:
		# The crown's top: the highest of its trunk and of the leaves round it.
		var bits: int = world.log_col(col.x, col.y)
		for dz in range(-CROWN_LOOK, CROWN_LOOK + 1):
			for dx in range(-CROWN_LOOK, CROWN_LOOK + 1):
				bits |= world.leaf_col(col.x + dx, col.y + dz)
		if bits != 0:
			top = float(WorldData.top_level(bits) + 1)
	wildfire[col] = {"kind": fire[0], "at": Vector3(col.x + 0.5, y, col.y + 0.5) * WorldData.CELL,
		"top": top * WorldData.CELL, "struck": fire[2], "parts": [], "near": INF}
	_fire_wait = 0.0


## Every frame: the nearest burning columns keep their flames (FIRE_EMITTERS), the fire's
## light stands over them and flickers, the flames lean with the wind.
func step_wildfire(delta: float, view: Vector2, clock) -> void:
	if wildfire.is_empty():
		if _fire_light != null and _fire_light.visible:
			_fire_light.visible = false
		return
	_fire_wait -= delta
	if _fire_wait <= 0.0:
		_fire_wait = FIRE_LOOK
		_pick_flames(view)
	var dir: Vector2 = clock.wind_dir()
	var wind := clampf(clock.storm_wind / 1.5, 0.0, 1.0)
	var blow := Vector3(dir.x, dir.y, wind)
	if blow != _fire_blow:
		_fire_blow = blow
		for f: Dictionary in wildfire.values():
			_lean(f)
	_light_fire(delta)


## Gives the FIRE_EMITTERS burning columns nearest `view` (screen plane) their flames and
## takes them from the rest. The emitters are made once and handed round (a new one is a
## new material for the renderer).
func _pick_flames(view: Vector2) -> void:
	var order := []
	for col: Vector2i in wildfire:
		var at: Vector3 = wildfire[col].at
		order.append([Vector2(at.x - view.x, at.z - at.y - view.y).length_squared(), col])
	order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in order.size():
		var f: Dictionary = wildfire[order[i][1]]
		f.near = order[i][0]
		if i >= FIRE_EMITTERS and not f.parts.is_empty():
			_free_parts(f)
	for i in mini(order.size(), FIRE_EMITTERS):
		var f: Dictionary = wildfire[order[i][1]]
		if f.parts.is_empty():
			_give_parts(f)


## The flames of a tree: over the top of its crown, rising above it (inside the crown its
## cards would hide them), and its smoke higher up; of grass: low and small.
func _give_parts(f: Dictionary) -> void:
	var tree: bool = f.kind == 0
	var pool: Array[CPUParticles3D] = _flame_pool if tree else _grass_pool
	if pool.is_empty():
		pool.append(_flames(tree))
	var flames: CPUParticles3D = pool.pop_back()
	var at: Vector3 = f.at
	var top: float = f.top if tree else at.y
	if tree:
		flames.position = Vector3(at.x, top - 0.35, at.z)
	else:
		flames.position = at + Vector3(0.0, 0.1, 0.0)
	flames.emitting = true
	flames.visible = true
	f.parts = [flames]
	if tree:
		if _smoke_pool.is_empty():
			_smoke_pool.append(_smoke())
		var smoke: CPUParticles3D = _smoke_pool.pop_back()
		smoke.position = Vector3(at.x, top + 0.4, at.z)
		smoke.emitting = true
		smoke.visible = true
		f.parts.append(smoke)
	_lean(f)


## A burning tree's flames or burning grass's (see _give_parts), made once for its pool.
func _flames(tree: bool) -> CPUParticles3D:
	var flames := _emitter(18 if tree else 6, 0.7 if tree else 0.5, Vector2(7.0 * PX, 11.0 * PX), 1.25)
	flames.emission_box_extents = Vector3(1.1, 0.3, 1.1) if tree else Vector3(0.3, 0.05, 0.3)
	flames.direction = Vector3.UP
	flames.spread = 10.0
	flames.initial_velocity_min = 0.6
	flames.initial_velocity_max = 1.4 if tree else 0.7
	flames.gravity = Vector3(0.0, 0.8, 0.0)
	flames.scale_amount_min = 0.7 if tree else 0.45
	flames.scale_amount_max = 1.25 if tree else 0.7
	flames.scale_amount_curve = _curve([0.7, 1.0, 0.5])
	flames.color_ramp = _ramp([Color(1.0, 0.9, 0.5, 1.0), Color(1.0, 0.62, 0.16, 1.0), Color(0.93, 0.32, 0.07, 1.0),
		Color(0.6, 0.14, 0.05, 0.0)])
	var mat := (flames.mesh as QuadMesh).material as ShaderMaterial
	mat.set_shader_parameter("shape", _tongues())
	mat.set_shader_parameter("frames", FLAME_SHAPES.size())
	mat.set_shader_parameter("flips", 4.0)
	_fogged(flames)
	return flames


## The tongues of flame each particle of a fire is drawn as, flickering through them
## (FLAME_SHAPES side by side: o a darker edge, x the bright core), made once.
func _tongues() -> ImageTexture:
	if _tongue_shape != null:
		return _tongue_shape
	var w: int = (FLAME_SHAPES[0][0] as String).length()
	var h: int = FLAME_SHAPES[0].size()
	var img := Image.create_empty(w * FLAME_SHAPES.size(), h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for f in FLAME_SHAPES.size():
		for y in h:
			var row: String = FLAME_SHAPES[f][y]
			for x in w:
				if row[x] == "o":
					img.set_pixel(f * w + x, y, Color(0.7, 0.7, 0.7, 1.0))
				elif row[x] == "x":
					img.set_pixel(f * w + x, y, Color(1, 1, 1, 1))
	_tongue_shape = ImageTexture.create_from_image(img)
	return _tongue_shape


## A burning tree's smoke (see _give_parts), made once for the pool.
func _smoke() -> CPUParticles3D:
	var smoke := _emitter(26, 5.0, Vector2(4.0 * PX, 4.0 * PX), 1.0)
	smoke.emission_box_extents = Vector3(0.8, 0.3, 0.8)
	smoke.direction = Vector3.UP
	smoke.spread = 10.0
	smoke.initial_velocity_min = 0.9
	smoke.initial_velocity_max = 1.4
	smoke.gravity = Vector3(0.0, 0.1, 0.0)
	smoke.scale_amount_min = 1.0
	smoke.scale_amount_max = 1.6
	smoke.scale_amount_curve = _curve([0.6, 1.2, 1.6])
	smoke.color_ramp = _ramp([Color(0.2, 0.18, 0.17, 0.0), Color(0.24, 0.22, 0.21, 0.75), Color(0.36, 0.35, 0.35, 0.55), Color(0.5, 0.5, 0.5, 0.0)])
	_fogged(smoke, 1.0)
	return smoke


## Leans burning column `f`'s emitters with the wind last given (_fire_blow).
func _lean(f: Dictionary) -> void:
	if f.parts.is_empty() or not _fire_blow.is_finite():
		return
	for i in f.parts.size():
		var base := Vector3(0.0, 0.8, 0.0) if i == 0 else Vector3(0.0, 0.1, 0.0)
		var k := WILDFIRE_LEAN.x if i == 0 else WILDFIRE_LEAN.y
		(f.parts[i] as CPUParticles3D).gravity = base + Vector3(_fire_blow.x, 0.0, _fire_blow.y) * k * _fire_blow.z


## Gives burning column `f`'s emitters back to the pools, stopped.
func _free_parts(f: Dictionary) -> void:
	for i in f.parts.size():
		var p: CPUParticles3D = f.parts[i]
		if not is_instance_valid(p):
			continue
		p.emitting = false
		if i > 0:
			_smoke_pool.append(p)
		elif f.kind == 0:
			_flame_pool.append(p)
		else:
			_grass_pool.append(p)
	f.parts = []


## The fire's one light (no shadow): in the crown of the burning tree nearest the view
## (over the grass burning there when no tree burns), reaching farther the more columns
## burn, flickering.
func _light_fire(delta: float) -> void:
	var best: Variant = null
	var n := 0
	for f: Dictionary in wildfire.values():
		if f.parts.is_empty():
			continue
		n += 1
		if best == null or f.kind == 0 and (best.kind != 0 or f.near < best.near) or f.kind == best.kind and f.near < best.near:
			best = f
	if best == null:
		if _fire_light != null:
			_fire_light.visible = false
		return
	var at: Vector3 = best.at + Vector3(0.0, (best.top - best.at.y) * 0.6 if best.kind == 0 else 1.0, 0.0)
	if _fire_light == null:
		_fire_light = OmniLight3D.new()
		_fire_light.light_color = Color(1.0, 0.5, 0.2)
		_fire_light.shadow_enabled = false
		_fire_light.omni_range = WILDFIRE_REACH
		add_child(_fire_light)
		anchor(_fire_light, at)
	_fire_light.visible = true
	move_anchor(_fire_light, at)
	set_reach(_fire_light, WILDFIRE_REACH + 1.5 * sqrt(float(n)))
	_fire_clock += delta * WILDFIRE_FLICKER
	_fire_light.light_energy = WILDFIRE_ENERGY * (0.85 + 0.1 * sin(_fire_clock) + 0.05 * sin(_fire_clock * 2.7))


## Lightning strikes world point `at` (Wildfire, the server's): its bolt from the sky down
## to there, lighting round it, `power` 0..1.
func strike_at(at: Vector3, power: float) -> void:
	bolt_down(at, power)
