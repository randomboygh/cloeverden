extends "res://src/client/view/effects_sparks.gd"
## Effects, part 5 (see effects.gd): the forest fire (Wildfire on the server, told by
## ActionsNature.fire_changed), drawn as campfires (their flames, sparks and smoke): over
## the crown of a burning tree, on the burning grass; and one light over the fire; and lightning striking where the server
## says it did (strike_at). Its cost stays bounded on a phone: only the FIRE_EMITTERS
## burning columns nearest the view have flames (looked at again every FIRE_LOOK seconds),
## and the whole fire has one light, which casts no shadow.

## How many burning columns nearest the view draw their flames, and how often they are
## looked for again (seconds).
const FIRE_EMITTERS := 12
const FIRE_LOOK := 0.4
## Columns each way round a burning trunk looked at for its crown's top.
const CROWN_LOOK := 2
## The fire's one light: how bright, how far round its middle it reaches (world units, more
## for a bigger fire), and how fast it flickers.
const WILDFIRE_ENERGY := 2.4
const WILDFIRE_REACH := 7.0
const WILDFIRE_FLICKER := 9.0

## A campfire's pull on its flames, sparks and smoke (add_campfire), leaned by the wind.
const FLAME_RISE := Vector3(0.0, 0.6, 0.0)
const SPARK_DRIFT := Vector3(0.3, 0.2, 0.0)
const SMOKE_DRIFT := Vector3(0.25, 0.05, 0.0)

## The burning columns: Vector2i(x, z) -> {kind, at (world point of the flames' foot), top
## (world height of the crown's top for a tree), struck, parts: its emitters, [] while it is
## not among the nearest}.
var wildfire := {}
var _fire_light: OmniLight3D
## The emitters made and not in use (see _give_parts).
var _flame_pool: Array[CPUParticles3D] = []
var _grass_pool: Array[CPUParticles3D] = []
var _smoke_pool: Array[CPUParticles3D] = []
var _spark_pool: Array[CPUParticles3D] = []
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


## A burning column's fire, drawn as a campfire's (Effects.add_campfire at its fullest:
## the same flames, sparks and smoke): a tree's over the top of its crown, rising above it
## (inside the crown its cards would hide them) and spread across it, grass's on the
## ground.
func _give_parts(f: Dictionary) -> void:
	var tree: bool = f.kind == 0
	var at: Vector3 = f.at
	var foot := Vector3(at.x, f.top - 0.3, at.z) if tree else at + Vector3(0.0, 0.15, 0.0)
	var flames: CPUParticles3D = _take(_flame_pool if tree else _grass_pool, 0, tree)
	flames.position = foot
	var sparks: CPUParticles3D = _take(_spark_pool, 1, tree)
	sparks.position = foot + Vector3(0.0, 0.3, 0.0)
	var smoke: CPUParticles3D = _take(_smoke_pool, 2, tree)
	smoke.position = foot + Vector3(0.0, 0.7, 0.0)
	f.parts = [flames, sparks, smoke]
	for p: CPUParticles3D in f.parts:
		p.emitting = true
		p.visible = true
	_lean(f)


## An emitter from `pool`, made when it has none: `part` 0 the flames (a tree's wide, as
## `tree`), 1 the sparks, 2 the smoke.
func _take(pool: Array[CPUParticles3D], part: int, tree: bool) -> CPUParticles3D:
	if not pool.is_empty():
		return pool.pop_back()
	match part:
		0:
			return _flames(tree)
		1:
			return _sparks()
	return _smoke()


## A burning column's flames as a campfire's at its fullest (add_campfire, fire_strength);
## a tree's three times as many over a box as wide as its crown's top.
func _flames(tree: bool) -> CPUParticles3D:
	var flames := _emitter(108 if tree else 36, 0.7, Vector2(2.0 * PX, 2.0 * PX), 1.3)
	if tree:
		flames.emission_box_extents = Vector3(1.0, 0.25, 1.0)
	else:
		flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		flames.emission_sphere_radius = 0.2
	flames.direction = Vector3.UP
	flames.spread = 12.0
	flames.initial_velocity_min = 0.7
	flames.initial_velocity_max = 1.5
	flames.gravity = FLAME_RISE
	flames.scale_amount_min = 0.6
	flames.scale_amount_max = 1.9
	flames.scale_amount_curve = _curve([1.0, 0.5])
	flames.color_ramp = _ramp([Color(1.0, 0.95, 0.65, 1.0), Color(1.0, 0.7, 0.25, 1.0), Color(0.9, 0.32, 0.1, 1.0), Color(0.5, 0.15, 0.08, 0.0)])
	_fogged(flames)
	return flames


## A burning column's sparks, as a campfire's.
func _sparks() -> CPUParticles3D:
	var sparks := _emitter(12, 1.6, Vector2(PX, PX), 1.6)
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.6
	sparks.direction = Vector3.UP
	sparks.spread = 35.0
	sparks.initial_velocity_min = 0.8
	sparks.initial_velocity_max = 2.0
	sparks.gravity = SPARK_DRIFT
	sparks.color_ramp = _ramp([Color(1.0, 0.9, 0.5, 1.0), Color(1.0, 0.55, 0.2, 1.0), Color(0.8, 0.3, 0.1, 0.0)])
	_fogged(sparks)
	return sparks


## A burning column's smoke, as a campfire's, a little thicker.
func _smoke() -> CPUParticles3D:
	var smoke := _emitter(18, 3.5, Vector2(2.0 * PX, 2.0 * PX), 1.0)
	smoke.emission_box_extents = Vector3(0.4, 0.1, 0.4)
	smoke.direction = Vector3.UP
	smoke.spread = 10.0
	smoke.initial_velocity_min = 0.4
	smoke.initial_velocity_max = 0.6
	smoke.gravity = SMOKE_DRIFT
	smoke.scale_amount_curve = _curve([0.5, 1.0])
	smoke.color_ramp = _ramp([Color(0.5, 0.5, 0.52, 0.0), Color(0.55, 0.55, 0.58, 0.45), Color(0.6, 0.6, 0.62, 0.0)])
	_fogged(smoke, 1.0)
	return smoke


## Leans burning column `f`'s flames, sparks and smoke with the wind last given
## (_fire_blow) as a campfire's (FAN_LEAN).
func _lean(f: Dictionary) -> void:
	if f.parts.is_empty() or not _fire_blow.is_finite():
		return
	var base := [FLAME_RISE, SPARK_DRIFT, SMOKE_DRIFT]
	var lean := [FAN_LEAN.x, FAN_LEAN.y, FAN_LEAN.z]
	for i in f.parts.size():
		(f.parts[i] as CPUParticles3D).gravity = base[i] + Vector3(_fire_blow.x, 0.0, _fire_blow.y) * lean[i] * _fire_blow.z


## Gives burning column `f`'s emitters back to the pools, stopped.
func _free_parts(f: Dictionary) -> void:
	var pools := [_flame_pool if f.kind == 0 else _grass_pool, _spark_pool, _smoke_pool]
	for i in f.parts.size():
		var p: CPUParticles3D = f.parts[i]
		if is_instance_valid(p):
			p.emitting = false
			pools[i].append(p)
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
		_fire_light.light_color = Color(1.0, 0.47, 0.18)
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
