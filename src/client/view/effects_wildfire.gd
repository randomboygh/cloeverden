extends "res://src/client/view/effects_sparks.gd"
## Effects, part 5 (see effects.gd): the forest fire (Wildfire on the server, told by
## ActionsNature.fire_changed), drawn with a campfire's own flames, sparks and smoke
## (add_campfire, fire_strength; the user's ask 2026-12-13: as like the campfire as can be):
## each burning cell of grass is a campfire just lit without its stones and logs
## (GRASS_STRENGTH), a burning tree the flames of one fed in full in TREE_FLAMES tongues over
## its crown (TREE_STRENGTH); one light
## over the fire; and lightning striking where the server says it did (strike_at).
## Its cost stays bounded on a phone: only the TREE_EMITTERS burning trees and the
## GRASS_GROUP * GRASS_GROUPS burning cells of grass nearest the view have flames (looked at
## again every FIRE_LOOK seconds); a tree's tongues are one emitter and four cells of grass
## share one (their particles start at the points of each, CPUParticles3D emission points: a
## cell let go has its points out of sight, so the others keep their density), and the
## whole fire has one light, which casts no shadow.

## How many burning trees nearest the view draw their flames; how many cells of grass share
## one emitter and how many such groups there are; how often they are looked for again (s).
const TREE_EMITTERS := 5
const GRASS_GROUP := 4
const GRASS_GROUPS := 6
const FIRE_LOOK := 0.4
## Columns each way round a burning trunk looked at for its crown.
const CROWN_LOOK := 2
## The tongues of flame over a burning crown, each a campfire's flames.
const TREE_FLAMES := 12
## Points each tongue's (or cell's) particles start at, spread as the campfire's start in
## its sphere (or its smoke in its box).
const FLAME_POINTS := 24
const SPARK_POINTS := 8
const SMOKE_POINTS := 12
## World units a tree's flames and sparks are drawn nearer the camera than they are, their
## place on the screen kept (particle.gdshader `behind`, negative): the cards of the crown
## they burn on would hide them otherwise.
const FLAME_AHEAD := 2.5
## Where the points of a cell of grass no longer burning go: far under the world, off the
## screen.
const HIDDEN := Vector3(0.0, -4096.0, 0.0)

## A campfire's particles, sizes, speeds, pulls and colours (add_campfire, fire_strength),
## so the forest fire burns with the same flames.
const CAMP_FLAMES := 36
const CAMP_SPARKS := 8
const CAMP_SMOKE := 14
const CAMP_SMOKE_BOX := Vector3(1.0, 1.0, 1.0)
## How strongly (fire_strength's k) a cell of grass burns: as a campfire just lit burns
## (its item's fuel_start, a quarter of its fuel_max: k = lerp(FIRE_LOW, 1, sqrt(0.25)), the
## campfire one mostly sees); a tree as one fed in full.
const GRASS_STRENGTH := 0.6
const TREE_STRENGTH := 1.0
const FLAME_RISE := Vector3(0.0, 0.6, 0.0)
const SPARK_DRIFT := Vector3(0.3, 0.2, 0.0)
const SMOKE_DRIFT := Vector3(0.25, 0.05, 0.0)
## How high over its flames' foot a campfire's sparks and smoke start (add_campfire).
const SPARK_LIFT := 0.3
const SMOKE_LIFT := 0.7

## The fire's one light: how bright (against a campfire's FIRE_ENERGY, dimmed by day as
## its is: Sky.lamp_gain) and how far round its middle it reaches (world units, more for a
## bigger fire); it flickers as a campfire's (Effects.update: a new brightness every
## FLICKER_EVERY seconds).
const WILDFIRE_ENERGY := 2.4
const WILDFIRE_REACH := 7.0
const FLICKER_EVERY := 0.09

## The burning columns: Vector2i(x, z) -> {kind, at (world point of the flames' foot: the
## ground's top for grass), spots (a tree's tongues' feet over its crown, world points),
## struck, near (squared distance on the screen plane), set (a tree's emitters, or null),
## group (the grass group it burns in, or null)}.
var wildfire := {}
var _fire_light: OmniLight3D
## A tree's emitters: {flames, sparks, smoke, col (the tree's column, null while free)}.
var _tree_sets: Array[Dictionary] = []
## Groups of grass cells sharing emitters: {flames, sparks, smoke, cols (GRASS_GROUP
## columns, null where free)}.
var _grass_groups: Array[Dictionary] = []
var _fire_wait := 0.0
var _fire_clock := 0.0
## The wind the fire's emitters lean with ([dir, strength] as last given).
var _fire_blow := Vector3.INF


## A column of the forest fire caught (`fire` [kind, level, struck], Wildfire) or went out
## (`fire` empty).
func fire_at(col: Vector2i, fire: Array) -> void:
	if fire.is_empty():
		if wildfire.has(col):
			_let_go(col, wildfire[col])
			wildfire.erase(col)
		return
	if wildfire.has(col):
		return
	var y: int = fire[1]
	var f := {"kind": fire[0], "at": Vector3(col.x + 0.5, y, col.y + 0.5) * WorldData.CELL, "spots": [],
		"struck": fire[2], "near": INF, "set": null, "group": null}
	if f.kind == 0:
		f.spots = _crown_spots(col, y)
	wildfire[col] = f
	_fire_wait = 0.0


## The feet of the tongues of flame over the crown of the tree in column `col` standing on
## level `y`: TREE_FLAMES cells of its leaves open to the air on a side or on top, spread as
## far apart as they go from the highest (each the one farthest from those chosen), on the
## top of each; the top of its trunk when it has no leaves.
func _crown_spots(col: Vector2i, y: int) -> Array:
	var cells: Array[Vector3i] = []
	if world != null:
		for dz in range(-CROWN_LOOK, CROWN_LOOK + 1):
			for dx in range(-CROWN_LOOK, CROWN_LOOK + 1):
				var bits: int = world.leaf_col(col.x + dx, col.y + dz)
				while bits != 0:
					var bit := bits & -bits
					bits ^= bit
					var l := WorldData.level_of(bit)
					var c := Vector3i(col.x + dx, l, col.y + dz)
					if _leaf_open(c):
						cells.append(c)
	if cells.is_empty():
		var top := y + 1
		if world != null and world.log_col(col.x, col.y) != 0:
			top = WorldData.top_level(world.log_col(col.x, col.y)) + 1
		return [Vector3(col.x + 0.5, top, col.y + 0.5) * WorldData.CELL]
	var first := 0
	for i in cells.size():
		if cells[i].y > cells[first].y:
			first = i
	var chosen: Array[Vector3i] = [cells[first]]
	var far := PackedFloat32Array()
	far.resize(cells.size())
	far.fill(INF)
	while chosen.size() < mini(TREE_FLAMES, cells.size()):
		var last: Vector3i = chosen[-1]
		var best := -1
		for i in cells.size():
			far[i] = minf(far[i], Vector3(cells[i] - last).length_squared())
			if best < 0 or far[i] > far[best]:
				best = i
		chosen.append(cells[best])
	var out := []
	for c: Vector3i in chosen:
		out.append(Vector3(c.x + 0.5, c.y + 1.0, c.z + 0.5) * WorldData.CELL)
	return out


## Whether leaf cell `c` has air (no leaves) above it or on a side.
func _leaf_open(c: Vector3i) -> bool:
	if world.get_cell(c.x, c.y + 1, c.z) != Mat.LEAVES:
		return true
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if world.get_cell(c.x + d.x, c.y, c.z + d.y) != Mat.LEAVES:
			return true
	return false


## Every frame: the nearest burning columns keep their flames, the fire's light stands over
## them and flickers, the flames lean with the wind.
func step_wildfire(delta: float, view: Vector2, clock, sky) -> void:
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
		for s: Dictionary in _tree_sets + _grass_groups:
			_lean(s)
	_light_fire(delta, sky)


## Gives the burning trees and cells of grass nearest `view` (screen plane) their flames
## (TREE_EMITTERS, GRASS_GROUP * GRASS_GROUPS) and takes them from the rest. The emitters are
## made once and handed round (a new one is a new material for the renderer).
func _pick_flames(view: Vector2) -> void:
	var trees := []
	var grass := []
	for col: Vector2i in wildfire:
		var f: Dictionary = wildfire[col]
		var at: Vector3 = f.at
		f.near = Vector2(at.x - view.x, at.z - at.y - view.y).length_squared()
		(trees if f.kind == 0 else grass).append([f.near, col])
	trees.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	grass.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var keep := {}
	for i in mini(trees.size(), TREE_EMITTERS):
		keep[trees[i][1]] = true
	for i in mini(grass.size(), GRASS_GROUP * GRASS_GROUPS):
		keep[grass[i][1]] = true
	# Those no longer among the nearest let go first, so the new ones find room.
	for col: Vector2i in wildfire:
		if not keep.has(col):
			_let_go(col, wildfire[col])
	for col: Vector2i in keep:
		var f: Dictionary = wildfire[col]
		if f.kind == 0 and f.set == null:
			_give_tree(col, f)
		elif f.kind != 0 and f.group == null:
			_give_grass(col, f)


## Takes burning column `col`'s (`f`) flames from it: a tree's emitters stop and go back to
## be handed round; a cell of grass leaves its group (its points out of sight).
func _let_go(col: Vector2i, f: Dictionary) -> void:
	if f.set != null:
		var s: Dictionary = f.set
		s.col = null
		for p: CPUParticles3D in [s.flames, s.sparks, s.smoke]:
			p.emitting = false
		f.set = null
	if f.group != null:
		var g: Dictionary = f.group
		g.cols[g.cols.find(col)] = null
		_group_points(g)
		f.group = null


## Burning tree `f` in column `col` gets a set of emitters (made when all are in use): the
## campfire's flames at each of its tongues' feet, its sparks there, its smoke over the crown.
func _give_tree(col: Vector2i, f: Dictionary) -> void:
	var s: Variant = null
	for t: Dictionary in _tree_sets:
		if t.col == null:
			s = t
			break
	if s == null:
		s = {"flames": _flames(CAMP_FLAMES * TREE_FLAMES, -FLAME_AHEAD, TREE_STRENGTH),
			"sparks": _sparks(CAMP_SPARKS * TREE_FLAMES / 2, -FLAME_AHEAD, TREE_STRENGTH), "smoke": _smoke(CAMP_SMOKE * 2, TREE_STRENGTH), "col": null}
		(s.smoke as CPUParticles3D).emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		(s.smoke as CPUParticles3D).emission_box_extents = CAMP_SMOKE_BOX
		_tree_sets.append(s)
	s.col = col
	f.set = s
	var spread := RandomNumberGenerator.new()
	spread.seed = hash(col)
	var flames := PackedVector3Array()
	var sparks := PackedVector3Array()
	var top := -INF
	var mid := Vector3.ZERO
	# As many points for each tongue, however many it has, so each burns as thick as a campfire.
	var spots: Array = f.spots
	for i in TREE_FLAMES:
		var at: Vector3 = spots[i % spots.size()]
		top = maxf(top, at.y)
		mid += at / TREE_FLAMES
		_sphere_points(flames, at, _flame_radius(TREE_STRENGTH), FLAME_POINTS, spread)
		if i % 2 == 0:
			_sphere_points(sparks, at + Vector3(0.0, SPARK_LIFT, 0.0), SPARK_START, SPARK_POINTS, spread)
	(s.flames as CPUParticles3D).emission_points = flames
	(s.sparks as CPUParticles3D).emission_points = sparks
	(s.smoke as CPUParticles3D).position = Vector3(mid.x, top + SMOKE_LIFT, mid.z)
	for p: CPUParticles3D in [s.flames, s.sparks, s.smoke]:
		p.restart()
		p.emitting = true
	_lean(s)


## Burning cell of grass `f` in column `col` takes a free place in a group of grass
## emitters (a new group when all are full).
func _give_grass(col: Vector2i, f: Dictionary) -> void:
	var g: Variant = null
	for h: Dictionary in _grass_groups:
		if h.cols.has(null):
			g = h
			break
	if g == null:
		var cols := []
		cols.resize(GRASS_GROUP)
		g = {"flames": _flames(CAMP_FLAMES * GRASS_GROUP, 0.0, GRASS_STRENGTH), "sparks": _sparks(CAMP_SPARKS * GRASS_GROUP, 0.0, GRASS_STRENGTH),
			"smoke": _smoke(CAMP_SMOKE / 2 * GRASS_GROUP, GRASS_STRENGTH), "cols": cols}
		_grass_groups.append(g)
	g.cols[g.cols.find(null)] = col
	f.group = g
	_group_points(g)
	_lean(g)


## The points grass group `g`'s particles start at: for each cell burning in it, the
## campfire's flames on the ground's top, its sparks and smoke over them (half a campfire's
## smoke a cell: the cells stand close); as many out of sight for each place free. It burns
## while any cell does.
func _group_points(g: Dictionary) -> void:
	var flames := PackedVector3Array()
	var sparks := PackedVector3Array()
	var smoke := PackedVector3Array()
	var any := false
	for col: Variant in g.cols:
		if col == null or not wildfire.has(col):
			for i in FLAME_POINTS:
				flames.append(HIDDEN)
			for i in SPARK_POINTS:
				sparks.append(HIDDEN)
			for i in SMOKE_POINTS:
				smoke.append(HIDDEN)
			continue
		any = true
		var spread := RandomNumberGenerator.new()
		spread.seed = hash(col)
		# As add_campfire: the flames 0.15 over the ground, sparks and smoke higher.
		var foot: Vector3 = wildfire[col].at + Vector3(0.0, 0.15, 0.0)
		_sphere_points(flames, foot, _flame_radius(GRASS_STRENGTH), FLAME_POINTS, spread)
		_sphere_points(sparks, foot + Vector3(0.0, SPARK_LIFT, 0.0), SPARK_START, SPARK_POINTS, spread)
		for i in SMOKE_POINTS:
			smoke.append(foot + Vector3(0.0, SMOKE_LIFT, 0.0) + Vector3(spread.randf_range(-1.0, 1.0) * CAMP_SMOKE_BOX.x,
				spread.randf_range(-1.0, 1.0) * CAMP_SMOKE_BOX.y, spread.randf_range(-1.0, 1.0) * CAMP_SMOKE_BOX.z))
	(g.flames as CPUParticles3D).emission_points = flames
	(g.sparks as CPUParticles3D).emission_points = sparks
	(g.smoke as CPUParticles3D).emission_points = smoke
	for p: CPUParticles3D in [g.flames, g.sparks, g.smoke]:
		if p.emitting != any:
			p.emitting = any


## Adds `n` points spread through the sphere of radius `r` round `at` to `out`, as a
## campfire's particles start (CPUParticles3D's sphere: evenly through its volume).
static func _sphere_points(out: PackedVector3Array, at: Vector3, r: float, n: int, pick: RandomNumberGenerator) -> void:
	for i in n:
		var d := Vector3(pick.randfn(), pick.randfn(), pick.randfn()).normalized()
		out.append(at + d * r * pow(pick.randf(), 1.0 / 3.0))


## How wide a campfire's flames start burning as strongly as `k` (fire_strength): the
## radius of their sphere.
static func _flame_radius(k: float) -> float:
	return lerpf(0.05, 0.2, k)


## Flames as a campfire's burning as strongly as `k` (add_campfire, fire_strength), `amount`
## particles, starting at emission points; drawn `behind` world units farther from the camera
## (negative: nearer).
func _flames(amount: int, behind: float, k: float) -> CPUParticles3D:
	var flames := _emitter(amount, 0.7, Vector2(2.0 * PX, 2.0 * PX), lerpf(0.6, 1.3, k))
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	flames.emission_points = PackedVector3Array([HIDDEN])
	flames.direction = Vector3.UP
	flames.spread = 12.0
	flames.initial_velocity_min = 0.7 * k
	flames.initial_velocity_max = 1.5 * k
	flames.gravity = FLAME_RISE
	flames.scale_amount_min = 0.6 * k
	flames.scale_amount_max = lerpf(0.55, 1.9, k)
	flames.scale_amount_curve = _curve([1.0, 0.5])
	flames.color_ramp = _ramp([Color(1.0, 0.95, 0.65, 1.0), Color(1.0, 0.7, 0.25, 1.0), Color(0.9, 0.32, 0.1, 1.0), Color(0.5, 0.15, 0.08, 0.0)])
	_fogged(flames)
	_behind(flames, behind)
	return flames


## Sparks as a campfire's burning as strongly as `k`, `amount` of them, from emission points.
func _sparks(amount: int, behind: float, k: float) -> CPUParticles3D:
	var sparks := _emitter(amount, 1.6, Vector2(PX, PX), lerpf(1.0, 1.6, k))
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	sparks.emission_points = PackedVector3Array([HIDDEN])
	sparks.direction = Vector3.UP
	sparks.spread = 35.0
	sparks.initial_velocity_min = 0.8
	sparks.initial_velocity_max = lerpf(1.0, 2.0, k)
	sparks.gravity = SPARK_DRIFT
	sparks.color_ramp = _ramp([Color(1.0, 0.9, 0.5, 1.0), Color(1.0, 0.55, 0.2, 1.0), Color(0.8, 0.3, 0.1, 0.0)])
	_fogged(sparks)
	_behind(sparks, behind)
	return sparks


## Smoke as a campfire's burning as strongly as `k`, `amount` particles, from emission points.
func _smoke(amount: int, k: float) -> CPUParticles3D:
	var smoke := _emitter(amount, 3.5, Vector2(2.0 * PX, 2.0 * PX), 1.0)
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	smoke.emission_points = PackedVector3Array([HIDDEN])
	smoke.direction = Vector3.UP
	smoke.spread = 10.0
	smoke.initial_velocity_min = 0.4
	smoke.initial_velocity_max = 0.6
	smoke.gravity = SMOKE_DRIFT
	smoke.scale_amount_max = k
	smoke.scale_amount_curve = _curve([0.5, 1.0])
	smoke.color_ramp = _ramp([Color(0.5, 0.5, 0.52, 0.0), Color(0.55, 0.55, 0.58, 0.45), Color(0.6, 0.6, 0.62, 0.0)])
	_fogged(smoke, 1.0)
	return smoke


## Draws emitter `p` (made by _emitter) `by` world units farther from the camera, its place
## on the screen kept (particle.gdshader `behind`).
static func _behind(p: CPUParticles3D, by: float) -> void:
	((p.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter("behind", by)


## Leans the flames, sparks and smoke of set or group `s` with the wind last given
## (_fire_blow) as a campfire's (FAN_LEAN).
func _lean(s: Dictionary) -> void:
	if not _fire_blow.is_finite():
		return
	var way := Vector3(_fire_blow.x, 0.0, _fire_blow.y) * _fire_blow.z
	(s.flames as CPUParticles3D).gravity = FLAME_RISE + way * FAN_LEAN.x
	(s.sparks as CPUParticles3D).gravity = SPARK_DRIFT + way * FAN_LEAN.y
	(s.smoke as CPUParticles3D).gravity = SMOKE_DRIFT + way * FAN_LEAN.z


## The fire's one light (no shadow): in the crown of the burning tree nearest the view
## (over the grass burning there when no tree burns), reaching farther the more columns
## burn, flickering.
func _light_fire(delta: float, sky) -> void:
	var best: Variant = null
	var n := 0
	for f: Dictionary in wildfire.values():
		if f.set == null and f.group == null:
			continue
		n += 1
		if best == null or f.kind == 0 and (best.kind != 0 or f.near < best.near) or f.kind == best.kind and f.near < best.near:
			best = f
	if best == null:
		if _fire_light != null:
			_fire_light.visible = false
		return
	var at: Vector3 = best.at + Vector3(0.0, 1.0, 0.0)
	if best.kind == 0:
		var top: float = best.at.y
		for s: Vector3 in best.spots:
			top = maxf(top, s.y)
		at = best.at + Vector3(0.0, (top - best.at.y) * 0.6, 0.0)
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
	_fire_clock += delta
	if _fire_clock >= FLICKER_EVERY:
		_fire_clock = 0.0
		_fire_light.light_energy = WILDFIRE_ENERGY * sky.lamp_gain(at.y, false, DAY_LAMP) * rng.randf_range(0.8, 1.1)


## Lightning strikes world point `at` (Wildfire, the server's): its bolt from the sky down
## to there, lighting round it, `power` 0..1.
func strike_at(at: Vector3, power: float) -> void:
	bolt_down(at, power)
