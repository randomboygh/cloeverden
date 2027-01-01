extends "res://src/client/view/effects/effects_sparks.gd"
## Effects, part 5 (see effects.gd): the forest fire (Wildfire on the server, told by
## ActionsNature.fire_changed), drawn with a campfire's own flames, sparks and smoke
## (add_campfire, fire_strength; the user's asks 2026-12-13: as like the campfire as can be,
## and neighbouring tongues joined into one): the burning cells of grass in a square
## GRASS_JOIN cells wide burn as one flame, a campfire just lit (GRASS_STRENGTH) grown by how
## many burn there; a burning tree with the flames of TREE_FLAMES campfires fed in full
## (TREE_STRENGTH) joined into TREE_TONGUES tongues over its crown; one light over the fire;
## and lightning striking where the server says it did (strike_at).
## A flame of m campfires' worth is a campfire's grown sqrt(m) times, as much wider as
## taller, with m times its particles, so it burns as thick (_add_flame).
## Its cost stays bounded on a phone: only the TREE_EMITTERS burning trees and the
## GRASS_HOLDS * GRASS_SETS burning cells of grass nearest the view have flames (looked at
## again every FIRE_LOOK seconds and when a cell of grass catches or goes out). A tree's
## tongues are one set of emitters, the squares of grass share GRASS_SETS sets: their
## particles start at the points of each flame (CPUParticles3D directed emission points, the
## normal's length how much faster than a campfire's a flame rises), a set's room not burning
## has its points out of sight so the rest keep their density, and the whole fire has one
## light, which casts no shadow.

const Wildfire := preload("res://src/shared/game/nature/wildfire.gd")

## How many burning trees nearest the view draw their flames; how many cells of grass one
## set of grass emitters draws (a whole square at least: GRASS_JOIN * GRASS_JOIN) and how
## many such sets there are; how often they are looked for again (s).
const TREE_EMITTERS := 5
const GRASS_HOLDS := 12
const GRASS_SETS := 2
const FIRE_LOOK := 0.4
## Columns each way round a burning trunk looked at for its crown.
const CROWN_LOOK := 2
## A burning crown burns with the flames of TREE_FLAMES campfires, one at each of as many
## spots over it spread far apart, joined into TREE_TONGUES tongues: each spot joins the
## nearest of the first TREE_TONGUES (the farthest apart, the highest first).
const TREE_FLAMES := 12
const TREE_TONGUES := 4
## The burning cells of grass in a square this many cells wide burn as one flame.
const GRASS_JOIN := 3
## Points a campfire's worth of flames, sparks and smoke start at, spread as the campfire's
## start in its sphere (its smoke in its box).
const FLAME_POINTS := 24
const SPARK_POINTS := 8
const SMOKE_POINTS := 12
## World units a tree's flames and sparks are drawn nearer the camera than they are, their
## place on the screen kept (particle.gdshader `behind`, negative): the cards of the crown
## they burn on would hide them otherwise.
const FLAME_AHEAD := 2.5
## Where the points of room not burning go: far under the world, off the screen.
const HIDDEN := Vector3(0.0, -4096.0, 0.0)

## A campfire's particles, sizes, speeds, pulls and colours (add_campfire, fire_strength),
## so the forest fire burns with the same flames.
const CAMP_FLAMES := 36
const CAMP_SPARKS := 8
const CAMP_SMOKE := 14
const CAMP_SMOKE_BOX := Vector3(1.0, 1.0, 1.0)
## How strongly (fire_strength's k) a cell of grass burns: as a campfire just lit burns
## (its item's fire.start, a quarter of its fire.most: Placed.fire_strength(0.25), the
## campfire one mostly sees); a tree as one fed in full.
const GRASS_STRENGTH := 0.6
const TREE_STRENGTH := 1.0
const FLAME_RISE := Vector3(0.0, 0.6, 0.0)
const SPARK_DRIFT := Vector3(0.3, 0.2, 0.0)
const SMOKE_DRIFT := Vector3(0.25, 0.05, 0.0)
## How high over its flames' foot a campfire's sparks and smoke start (add_campfire), and its
## flames' foot over the ground.
const SPARK_LIFT := 0.3
const SMOKE_LIFT := 0.7
const FLAME_LIFT := 0.15

## The fire's one light: how bright (against a campfire's FIRE_ENERGY, dimmed by day as
## its is: Sky.lamp_gain) and how far round its middle it reaches (world units, more for a
## bigger fire); it flickers as a campfire's (Effects.update: a new brightness every
## FLICKER_EVERY seconds).
const WILDFIRE_ENERGY := 2.4
const WILDFIRE_REACH := Wildfire.LIGHT
const FLICKER_EVERY := 0.09

## The burning columns: Vector2i(x, z) -> {kind, at (world point of the flames' foot: the
## ground's top for grass), spots (a tree's flames' feet over its crown, world points),
## struck, near (squared distance on the screen plane), set (a tree's emitters, or null),
## lit (a cell of grass: whether its square has flames)}.
var wildfire := {}
var _fire_light: OmniLight3D
## A tree's emitters: {flames, sparks, smoke, col (the tree's column, null while free)}.
var _tree_sets: Array[Dictionary] = []
## Sets of emitters the squares of grass burn in: {flames, sparks, smoke, made (the squares
## its points were made of, _square's)}.
var _grass_sets: Array[Dictionary] = []
## The squares of grass with flames: Vector2i (the square) -> _square's points of its flame.
var _squares := {}
var _fire_wait := 0.0
var _fire_clock := 0.0
## The wind the fire's emitters lean with ([dir, strength] as last given).
var _fire_blow := Vector3.INF
## Points spread evenly through a ball of radius 1 and a box 2 wide (made once): a flame's,
## its sparks' and its smoke's points are taken from them, moved and grown to its own.
static var _ball := PackedVector3Array()
static var _box := PackedVector3Array()


## A column of the forest fire caught (`fire` [kind, level, struck], Wildfire) or went out
## (`fire` empty).
func fire_at(col: Vector2i, fire: Array) -> void:
	if fire.is_empty():
		if wildfire.has(col):
			var f: Dictionary = wildfire[col]
			if f.set != null:
				_let_go(f)
			elif f.lit:
				_fire_wait = 0.0
			wildfire.erase(col)
		return
	if wildfire.has(col):
		return
	var y: int = fire[1]
	var f := {"kind": fire[0], "at": Vector3(col.x + 0.5, y, col.y + 0.5) * WorldData.CELL, "spots": [],
		"struck": fire[2], "near": INF, "set": null, "lit": false}
	if f.kind == 0:
		f.spots = _crown_spots(col, y)
	wildfire[col] = f
	_fire_wait = 0.0


## The client let go of chunk `key` (Protocol.FORGET): what burns there is told again when the chunk comes back.
func forget_fire(key: Vector2i) -> void:
	for col: Vector2i in wildfire.keys():
		if WorldData.chunk_key(col.x, col.y) == key:
			fire_at(col, [])


## The feet of the flames over the crown of the tree in column `col` standing on level `y`:
## TREE_FLAMES cells of its leaves open to the air on a side or on top, spread as far apart
## as they go from the highest (each the one farthest from those chosen), on the top of
## each; the top of its trunk when it has no leaves.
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


## The tongues the flames at a crown's spots (_crown_spots, in their order) join into:
## [foot, m] each, `m` how many spots joined it and its foot their middle. Each spot joins
## the nearest of the first TREE_TONGUES, which are spread farthest apart.
static func _tongues(spots: Array) -> Array:
	var seeds := mini(TREE_TONGUES, spots.size())
	var sums: Array[Vector3] = []
	sums.resize(seeds)
	var counts := PackedInt32Array()
	counts.resize(seeds)
	for s: Vector3 in spots:
		var best := 0
		for i in seeds:
			if s.distance_squared_to(spots[i]) < s.distance_squared_to(spots[best]):
				best = i
		sums[best] += s
		counts[best] += 1
	var out := []
	for i in seeds:
		out.append([sums[i] / counts[i], counts[i]])
	return out


## Every frame: the nearest burning columns keep their flames, the fire's light stands over
## them and flickers, the flames lean with the wind.
func step_wildfire(delta: float, view: Vector2, clock, sky) -> void:
	if wildfire.is_empty():
		if _fire_light != null and _fire_light.visible:
			_fire_light.visible = false
		if not _squares.is_empty():
			_pick_grass({}, {})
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
		for s: Dictionary in _tree_sets + _grass_sets:
			_lean(s)
	_light_fire(delta, sky)


## Gives the burning trees and squares of grass nearest `view` (screen plane) their flames
## (TREE_EMITTERS trees, GRASS_HOLDS * GRASS_SETS cells of grass) and takes them from the
## rest. The emitters are made once and handed round (a new one is a new material for the
## renderer).
func _pick_flames(view: Vector2) -> void:
	var trees := []
	var near := {}
	var cells := {}
	for col: Vector2i in wildfire:
		var f: Dictionary = wildfire[col]
		var at: Vector3 = f.at
		f.near = PixelView.screen_plane(at).distance_squared_to(view)
		if f.kind == 0:
			trees.append([f.near, col])
			continue
		f.lit = false
		var square := Vector2i(floori(float(col.x) / GRASS_JOIN), floori(float(col.y) / GRASS_JOIN))
		if near.has(square):
			near[square] = minf(near[square], f.near)
			(cells[square] as Array).append(col)
		else:
			near[square] = f.near
			cells[square] = [col]
	trees.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var keep := {}
	for i in mini(trees.size(), TREE_EMITTERS):
		keep[trees[i][1]] = true
	# Those no longer among the nearest let go first, so the new ones find room.
	for t: Array in trees:
		var f: Dictionary = wildfire[t[1]]
		if f.set != null and not keep.has(t[1]):
			_let_go(f)
	for col: Vector2i in keep:
		if wildfire[col].set == null:
			_give_tree(col, wildfire[col])
	_pick_grass(near, cells)


## Takes burning tree `f`'s flames from it: its emitters stop and go back to be handed round.
func _let_go(f: Dictionary) -> void:
	var s: Dictionary = f.set
	s.col = null
	for p: CPUParticles3D in [s.flames, s.sparks, s.smoke]:
		p.emitting = false
	f.set = null


## Burning tree `f` in column `col` gets a set of emitters (made when all are in use): its
## tongues' flames and sparks, its smoke over the crown.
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
	var flames := PackedVector3Array()
	var ways := PackedVector3Array()
	var sparks := PackedVector3Array()
	var spark_ways := PackedVector3Array()
	var from := hash(col)
	for t: Array in _tongues(f.spots):
		var m: int = t[1]
		_add_flame(flames, ways, sparks, spark_ways, t[0], m, TREE_STRENGTH, m * SPARK_POINTS / 2, from)
		from += m * FLAME_POINTS
	# A small crown burns with fewer campfires' worth, each as thick.
	_aim(s.flames, flames, ways, TREE_FLAMES * FLAME_POINTS)
	_aim(s.sparks, sparks, spark_ways, TREE_FLAMES * SPARK_POINTS / 2)
	var top := -INF
	var mid := Vector3.ZERO
	for at: Vector3 in f.spots:
		top = maxf(top, at.y)
		mid += at / f.spots.size()
	(s.smoke as CPUParticles3D).position = Vector3(mid.x, top + SMOKE_LIFT, mid.z)
	for p: CPUParticles3D in [s.flames, s.sparks, s.smoke]:
		p.restart()
		p.emitting = true
	_lean(s)


## Gives the squares of grass burning nearest the view (`near`: square -> its nearest cell's
## distance; `cells`: square -> its burning columns) flames, as many as hold their cells in
## all the sets: each stays in the set it burned in while it fits there, else goes to the
## first with room (a square fitting none goes without till the next look). A square's
## points are made again only when its cells change, a set's only when its squares do.
func _pick_grass(near: Dictionary, cells: Dictionary) -> void:
	var order := near.keys()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return near[a] < near[b])
	var room := GRASS_HOLDS * GRASS_SETS
	var squares := {}
	for square: Vector2i in order:
		var those: Array = cells[square]
		if those.size() > room:
			continue
		room -= those.size()
		those.sort()
		var was: Variant = _squares.get(square)
		squares[square] = was if was != null and was.cells == those else _square(square, those)
	_squares = squares
	var in_set := {}
	var lists := []
	var used := PackedInt32Array()
	for i in _grass_sets.size():
		for q: Dictionary in _grass_sets[i].made:
			in_set[q.square] = i
		lists.append([])
		used.append(0)
	var homeless := []
	for square: Vector2i in squares:
		var q: Dictionary = squares[square]
		var n: int = q.cells.size()
		var i: int = in_set.get(square, -1)
		if i >= 0 and used[i] + n <= GRASS_HOLDS:
			lists[i].append(q)
			used[i] += n
		else:
			homeless.append(q)
	for q: Dictionary in homeless:
		var n: int = q.cells.size()
		var i := 0
		while i < lists.size() and used[i] + n > GRASS_HOLDS:
			i += 1
		if i == lists.size():
			if i == GRASS_SETS:
				continue
			var s := {"flames": _flames(CAMP_FLAMES * GRASS_HOLDS, 0.0, GRASS_STRENGTH),
				"sparks": _sparks(CAMP_SPARKS * GRASS_HOLDS, 0.0, GRASS_STRENGTH),
				"smoke": _smoke(CAMP_SMOKE / 2 * GRASS_HOLDS, GRASS_STRENGTH), "made": []}
			_lean(s)
			_grass_sets.append(s)
			lists.append([])
			used.append(0)
		lists[i].append(q)
		used[i] += n
	for i in _grass_sets.size():
		for q: Dictionary in lists[i]:
			for col: Vector2i in q.cells:
				wildfire[col].lit = true
		if not _same(lists[i], _grass_sets[i].made):
			_set_points(_grass_sets[i], lists[i])


## The flame the burning cells of grass `cells` (in order) of square `square` burn as one:
## its foot amid them on the highest ground's top (FLAME_LIFT over, as add_campfire's), as
## many campfires' worth as cells, their sparks and smoke over it (half a campfire's smoke a
## cell: the cells stand close). {square, cells, flames, ways, sparks, spark_ways, smoke
## (points)}.
func _square(square: Vector2i, cells: Array) -> Dictionary:
	var foot := Vector3(0.0, -INF, 0.0)
	var mid := Vector2.ZERO
	for col: Vector2i in cells:
		var at: Vector3 = wildfire[col].at
		foot.y = maxf(foot.y, at.y)
		mid += Vector2(at.x, at.z) / cells.size()
	foot = Vector3(mid.x, foot.y + FLAME_LIFT, mid.y)
	var m := cells.size()
	var flames := PackedVector3Array()
	var ways := PackedVector3Array()
	var sparks := PackedVector3Array()
	var spark_ways := PackedVector3Array()
	var from := hash(square) + cells.size() * FLAME_POINTS
	_add_flame(flames, ways, sparks, spark_ways, foot, m, GRASS_STRENGTH, m * SPARK_POINTS, from)
	var smoke := PackedVector3Array()
	smoke.resize(m * SMOKE_POINTS)
	var box := _box_points()
	var over := foot + Vector3(0.0, SMOKE_LIFT * sqrt(float(m)), 0.0)
	for i in smoke.size():
		smoke[i] = over + box[(from + i) % box.size()] * CAMP_SMOKE_BOX
	return {"square": square, "cells": cells, "flames": flames, "ways": ways, "sparks": sparks, "spark_ways": spark_ways, "smoke": smoke}


## Makes again the points grass set `s` starts its particles at: those of `squares`, then
## as many out of sight as its room left. It burns while any square is in it.
func _set_points(s: Dictionary, squares: Array) -> void:
	var flames := PackedVector3Array()
	var ways := PackedVector3Array()
	var sparks := PackedVector3Array()
	var spark_ways := PackedVector3Array()
	var smoke := PackedVector3Array()
	for q: Dictionary in squares:
		flames.append_array(q.flames)
		ways.append_array(q.ways)
		sparks.append_array(q.sparks)
		spark_ways.append_array(q.spark_ways)
		smoke.append_array(q.smoke)
	_aim(s.flames, flames, ways, GRASS_HOLDS * FLAME_POINTS)
	_aim(s.sparks, sparks, spark_ways, GRASS_HOLDS * SPARK_POINTS)
	var smoke_p: CPUParticles3D = s.smoke
	smoke_p.emission_points = _filled(smoke, GRASS_HOLDS * SMOKE_POINTS, HIDDEN)
	s.made = squares
	var any := not squares.is_empty()
	for p: CPUParticles3D in [s.flames, s.sparks, smoke_p]:
		if p.emitting != any:
			p.emitting = any


## Whether `a` and `b` hold the very same things in the same order.
static func _same(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if not is_same(a[i], b[i]):
			return false
	return true


## Adds a flame of `m` campfires' worth burning as strongly as `k` with its foot at `foot`:
## a campfire's flames grown sqrt(m) times, as much wider (the ball they start in) as taller
## (they rise so much faster: their ways up as long), from m times the points, so m times the
## particles burn as thick; and its sparks (`n` points, in the campfire's sparks' ball grown
## alike). `from` picks where in the ball (_ball_points) the points are taken.
static func _add_flame(flames: PackedVector3Array, ways: PackedVector3Array, sparks: PackedVector3Array,
		spark_ways: PackedVector3Array, foot: Vector3, m: int, k: float, n: int, from: int) -> void:
	var grow := sqrt(float(m))
	var up := Vector3(0.0, grow, 0.0)
	_add_ball(flames, ways, foot, _flame_radius(k) * grow, m * FLAME_POINTS, up, from)
	_add_ball(sparks, spark_ways, foot + Vector3(0.0, SPARK_LIFT * grow, 0.0), SPARK_START * grow, n, up, from)


## Adds `n` points of the ball template grown to radius `r` round `at` to `points`, and as
## many `way`s to `ways`, from the template's point `from` on.
static func _add_ball(points: PackedVector3Array, ways: PackedVector3Array, at: Vector3, r: float, n: int,
		way: Vector3, from: int) -> void:
	var ball := _ball_points()
	var start := points.size()
	points.resize(start + n)
	for i in n:
		points[start + i] = at + ball[(from + i) % ball.size()] * r
	ways.append_array(_filled(PackedVector3Array(), n, way))


## `points` with `with` added till it holds `size`.
static func _filled(points: PackedVector3Array, size: int, with: Vector3) -> PackedVector3Array:
	if points.size() < size:
		var more := PackedVector3Array()
		more.resize(size - points.size())
		more.fill(with)
		points.append_array(more)
	return points


## Emitter `p` starts its particles at `points`, each going its `ways` (as fast as it is long),
## and at points out of sight going up for the room up to `size` not burning.
static func _aim(p: CPUParticles3D, points: PackedVector3Array, ways: PackedVector3Array, size: int) -> void:
	p.emission_points = _filled(points, size, HIDDEN)
	p.emission_normals = _filled(ways, size, Vector3.UP)


## The ball template: TREE_FLAMES * FLAME_POINTS points spread evenly through a ball of
## radius 1 (made once, the same every time).
static func _ball_points() -> PackedVector3Array:
	if _ball.is_empty():
		var pick := RandomNumberGenerator.new()
		pick.seed = 7
		var ball := PackedVector3Array()
		_sphere_points(ball, Vector3.ZERO, 1.0, TREE_FLAMES * FLAME_POINTS, pick)
		_ball = ball
	return _ball


## The box template: GRASS_JOIN * GRASS_JOIN * SMOKE_POINTS points spread evenly through a
## box from -1 to 1 each way (made once, the same every time).
static func _box_points() -> PackedVector3Array:
	if _box.is_empty():
		var pick := RandomNumberGenerator.new()
		pick.seed = 11
		var box := PackedVector3Array()
		for i in GRASS_JOIN * GRASS_JOIN * SMOKE_POINTS:
			box.append(Vector3(pick.randf_range(-1.0, 1.0), pick.randf_range(-1.0, 1.0), pick.randf_range(-1.0, 1.0)))
		_box = box
	return _box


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


## Lets emitter `p` start its particles at emission points, each going the way of its point's
## normal and as much faster as that is longer (CPUParticles3D's directed points turn the
## speed's part along `direction` to the normal, its spread kept); none yet.
static func _directed(p: CPUParticles3D) -> void:
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_DIRECTED_POINTS
	p.direction = Vector3(0.0, 0.0, 1.0)
	p.emission_points = PackedVector3Array([HIDDEN])
	p.emission_normals = PackedVector3Array([Vector3.UP])


## Flames as a campfire's burning as strongly as `k` (add_campfire, fire_strength), `amount`
## particles, starting at directed emission points; drawn `behind` world units farther from
## the camera (negative: nearer).
func _flames(amount: int, behind: float, k: float) -> CPUParticles3D:
	var flames := _emitter(amount, 0.7, Vector2(2.0 * PX, 2.0 * PX), lerpf(0.6, 1.3, k))
	_directed(flames)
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


## Sparks as a campfire's burning as strongly as `k`, `amount` of them, from directed
## emission points.
func _sparks(amount: int, behind: float, k: float) -> CPUParticles3D:
	var sparks := _emitter(amount, 1.6, Vector2(PX, PX), lerpf(1.0, 1.6, k))
	_directed(sparks)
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


## Leans the flames, sparks and smoke of set `s` with the wind last given (_fire_blow) as a
## campfire's (FAN_LEAN).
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
		if f.set == null and not f.lit:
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
