extends "res://src/client/view/effects/effects_base.gd"
## Effects, part 2 (see effects.gd): the weather's particles (rain, downpours, hail,
## snow, blizzards, blowing sand), the wind's leaves (falling, an autumn gale, leaves
## torn off the crowns), the spring's petals falling off the blossoming crowns and lying
## under them, fireflies and pollen, and lightning.

const Dew := preload("res://src/client/view/effects/dew.gd")
const Clock := preload("res://src/shared/game/nature/clock.gd")
const TreeVolumes := preload("res://src/client/world/tree_volumes.gd")
const TreeHits := preload("res://src/client/view/effects/tree_hits.gd")
const LeafFall := preload("res://src/client/view/effects/leaf_fall.gd")
const Snowfall := preload("res://src/client/view/effects/snowfall.gd")

## A leaf's picture in the wind (TreeHits.LEAF_SHAPES).
const LEAF_QUAD := Vector2(TreeHits.LEAF_PX, TreeHits.LEAF_PX) / 16.0

## How far round it a lightning bolt lights, world units.
const BOLT_RANGE := 10.0

## See _place_fireflies.
const FIREFLY_MOVE := 4.0
const FIREFLY_TRIES := 120
## A strong wind tears leaves off the trees round the view (the user's ask, 2026-11-26), in
## any season the trees are in leaf: from a wind of TORN_WIND (Clock.storm_wind), the more the
## stronger up to TORN_FULL. They fly from the crowns of up to TORN_TREES trees near the view
## (from columns TORN_REACH cells round it, see _place_torn), off the crowns' front, each
## tree's leaves in its own colours.
const TORN_WIND := 0.8
const TORN_FULL := 2.0
const TORN_TREES := 40
const TORN_MOVE := 4.0
const TORN_REACH := Vector2i(40, 56)
const TORN_ROWS := 8
## How much nearer the camera than they are a crown's leaves are drawn, in depth alone (world units; particle.gdshader
## `behind`), so the crown does not hide them: they fall by their own tree. (Moved there and as much higher, they fell
## past the trunk's foot and landed that far before the tree: the player's report, 2026-12-26.)
const TORN_FRONT := 5.0
## How far before its trunk they come off it (world units): out of the trunk's own column, whose top is the trunk's.
const TRUNK_CLEAR := 0.5
## How far sideways of its trunk (world units, along the screen) and how high in its crown (share
## of its levels, from the lowest to the top of the highest) a crown's leaves start.
const TORN_SIDE := 1.0
const TORN_HIGH := Vector2(0.25, 0.85)
## The blossoming trees whose petals fall and lie round the view: up to PETAL_TREES of them,
## the nearest, from columns PETAL_REACH cells round it, looked for again when the view has moved
## PETAL_MOVE (see _place_petals). Each drops its petals from PETALS_FALLING points on its crown's
## front (drawn PETAL_FRONT nearer the camera, as TORN_FRONT)
## and has PETALS_LYING lying under it, within PETAL_SPREAD world units of a spot PETAL_AHEAD
## nearer the camera than its trunk.
const PETAL_TREES := 24
const PETAL_REACH := Vector2i(40, 56)
const PETAL_ROWS := 8
const PETAL_MOVE := 4.0
const PETAL_FRONT := 4.0
const PETAL_SPREAD := 2.6
const PETAL_AHEAD := 0.8
const PETALS_FALLING := 3
const PETALS_LYING := 80
## Trees whose lying petals are strewn a frame (_strew_petals), and the floats of a lying petal
## in the MultiMesh's buffer (12 of the transform, 4 of the colour, 4 of the custom data).
const PETAL_STREW := 1
const PETAL_FLOATS := 20
## How long into spring, past the blossom's end (Sky.BLOSSOM_END), the fallen petals lie.
const PETALS_LIE := 0.12
## The falling petals: a few while the trees blossom, more as the blossom goes (set as the
## emitter's amount, which starts it anew, so only when the stage changes), of them the wind's
## share (wind_share, PETALS_WIND) shown.
const PETALS_FEW := 30
const PETALS_MANY := 110
## How many of the leaves, petals and torn leaves fly is the wind's (the user's ask, 2026-12-15:
## «пропорционально скорости ветра», then half as many at every wind): each emitter is made for the strongest wind and shows
## the share wind_share gives (particle.gdshader `share`; its amount is never changed, which
## would start it anew). [the wind where its share starts to grow (Clock.storm_wind), where it
## is all of them, the share in a calm].
## The autumn's falling leaves: a few in a calm, a flurry in a storm.
const LEAVES_WIND := [0.0, 2.0, 0.08]
## A crown that goes bare has none left to drop under this (Sky.leaf_amount).
const BARE := 0.57
## The autumn gale's leaves (from a wind of 0.8).
const GALE_WIND := [0.8, 2.5, 0.3]
## The leaves torn off the crowns (from TORN_WIND).
const TORN_SHARE := [TORN_WIND, 2.5, 0.25]
## The petals falling off the blossoming crowns.
const PETALS_WIND := [0.0, 2.0, 0.12]

var rain: CPUParticles3D
## More rain on top of `rain` in a downpour or a storm.
var downpour: CPUParticles3D
var hail: CPUParticles3D
## The falling snow, in depth (Snowfall).
var snowfall: Snowfall
## Snow driven sideways by the wind of a blizzard.
var blizzard: CPUParticles3D
var sand: CPUParticles3D
## Weather emitters, dimmed with the light of the sky (particles are unshaded).
var weather_emitters: Array[CPUParticles3D] = []
## The lightning bolt: a jagged line from the clouds, shown for a moment.
var bolt: MeshInstance3D
var bolt_mesh: ImmediateMesh
var bolt_light: OmniLight3D
var bolt_time := 0.0
var fireflies: CPUParticles3D
## The world the fireflies fly over (WorldData): only over grass, bushes and under the
## crowns, not over water, sand or stone. Their spots are picked around the view when it
## has moved FIREFLY_MOVE world units, from FIREFLY_TRIES columns.
var world
var _firefly_home := Vector2.INF
var leaves: LeafFall
## Leaves an autumn gale tears off the trees, flying low and fast.
var gale: CPUParticles3D
## Leaves a strong wind tears off the crowns round the view (TORN_WIND), and where it took
## them from last (the view's place, the season's tint).
var torn: CPUParticles3D
var _torn_tint := Vector3.ZERO
var _torn_up := Vector2.ZERO
var _torn_search := CrownSearch.new()
var pollen: CPUParticles3D
## Diamond dust: tiny ice crystals drifting in the sunny air of a hard frost (Sky.diamond_dust),
## each twinkling on and off in a colour of its own (DUST_COLORS) as it turns in the sun.
var diamond: CPUParticles3D
## The dew's webs between the bushes and the glints over the grass (Sky.dew).
var dew: Dew
## Its glints over the grass, shown in share by how much of it lies.
var _dew_glints: CPUParticles3D
const DUST_COLORS := [Color(1.0, 1.0, 1.0), Color(0.75, 0.92, 1.0), Color(1.0, 0.93, 0.72), Color(0.9, 0.82, 1.0)]
## How many of its specks there are at most, and how long each drifts (seconds).
const DUST_SPECKS := 260
const DUST_LIFE := 8.0
## The petals falling off the blossoming crowns round the view in spring (the user's pick 28,
## 2026-12-05), and the petals lying under those crowns (a MultiMesh of upright pixels on the
## ground, shown in their own random order: as many as Effects.petals_lying says have fallen).
var petals: CPUParticles3D
var petals_lying: MultiMeshInstance3D
var _petal_search := CrownSearch.new()
var _petal_up := Vector2.ZERO
## The trees found still to strew (_strew_petals), and the lying petals strewn under each tree
## (by column: a MultiMesh buffer's part), the next set while it is being strewn.
var _petal_todo := []
var _petal_strewn := {}
var _petal_next := {}
## The share of the lying petals shown last (set again only when it changes by a step).
var _petals_shown := -1.0
## The wind's share each emitter shows (wind_share), as given last: emitter -> share.
var _shares := {}


## How far sideways rain falls in a wind of `wind` (Clock.storm_wind), in world units
## along the wind for each one it falls: a little in a breeze, half again as far as it
## falls in a storm, no farther than RAIN_LEAN_MAX.
static func rain_lean(wind: float) -> float:
	return minf(RAIN_LEAN_MAX, 0.1 + 0.08 * wind + 0.3 * wind * wind)


const RAIN_LEAN_MAX := 1.4


## The share of an emitter's particles the wind `wind` (Clock.storm_wind) shows, by `curve`
## [from, full, least] (LEAVES_WIND...): `least` up to `from`, growing in a line to all of them at
## `full`.
static func wind_share(wind: float, curve: Array) -> float:
	var k := clampf((wind - float(curve[0])) / (float(curve[1]) - float(curve[0])), 0.0, 1.0)
	return lerpf(float(curve[2]), 1.0, k)


## Shows `share` of emitter `p`'s particles (particle.gdshader `share`, by each particle's own
## random: its animation offset, so `p` gets anim_offset 0..1 and must not draw frames), set
## only when it changes by a step.
func _show_share(p: CPUParticles3D, share: float) -> void:
	share = snappedf(share, 0.02)
	if _shares.get(p, -1.0) == share:
		return
	_shares[p] = share
	p.anim_offset_min = 0.0
	p.anim_offset_max = 1.0
	((p.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter("share", share)


## Points emitter `p` `down` (negative falls) and `side` along the wind `dir` (x east,
## y south).
func _blow(p: CPUParticles3D, dir: Vector2, side: float, down: float) -> void:
	p.direction = Vector3(dir.x * side, down, dir.y * side)


## A lightning bolt somewhere around the screen-plane point `view`: a jagged line
## from high above down to the ground, lit for a moment.
func strike(view: Vector2, ground: float, power: float) -> void:
	if not enabled:
		return
	bolt_down(PixelView.world_at(view + Vector2(rng.randf_range(-10.0, 10.0), rng.randf_range(-4.0, 6.0)), ground), power)


## A lightning bolt from the sky down to world point `p`, lighting round it, `power` 0..1.
func bolt_down(p: Vector3, power: float) -> void:
	if not enabled:
		return
	var ground := p.y
	bolt_mesh.clear_surfaces()
	bolt_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	var top := ground + 22.0
	var a := p
	var forks := 0
	while a.y < top:
		var b := a + Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(0.6, 1.4), rng.randf_range(-0.2, 0.2))
		_bolt_line(a, b)
		if forks < 3 and rng.randf() < 0.18:
			forks += 1
			var c := a + Vector3(rng.randf_range(-1.5, 1.5), rng.randf_range(0.4, 1.0), 0.0)
			_bolt_line(a, c)
			_bolt_line(c, c + Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(0.4, 1.0), 0.0))
		a = b
	bolt_mesh.surface_end()
	bolt.visible = true
	bolt_time = 0.12 + 0.1 * power
	bolt_light.position = PixelView.shear(p + Vector3(0.0, 1.0, 0.0))
	PixelView.set_light_range(bolt_light, PixelView.light_range(BOLT_RANGE))
	bolt_light.light_energy = 3.0 * power
	bolt_light.visible = true


func _bolt_line(a: Vector3, b: Vector3) -> void:
	bolt_mesh.surface_set_color(Color(0.92, 0.95, 1.0))
	bolt_mesh.surface_add_vertex(a)
	bolt_mesh.surface_set_color(Color(0.92, 0.95, 1.0))
	bolt_mesh.surface_add_vertex(b)


## Picks where the fireflies come out around screen-plane point `view` (see update)
## once it has moved: over grass, a bush or under a crown, a little above the ground.
func _place_fireflies(view: Vector2, ground: float) -> void:
	if world == null:
		fireflies.position = PixelView.world_at(view, ground + 1.0)
		return
	if _firefly_home.distance_to(view) < FIREFLY_MOVE:
		return
	_firefly_home = view
	var at := PixelView.world_at(view, ground + 1.0)
	fireflies.position = at
	var spots := PackedVector3Array()
	var ext := fireflies.emission_box_extents
	for i in FIREFLY_TRIES:
		var x := floori((at.x + rng.randf_range(-ext.x, ext.x)) / CELL)
		var z := floori((at.z + rng.randf_range(-ext.z, ext.z)) / CELL)
		if not world.firefly_ground(x, z):
			continue
		var y: int = world.surface_y(x, z)
		var p := Vector3((x + rng.randf()) * CELL, (y + rng.randf_range(0.5, 2.5)) * CELL, (z + rng.randf()) * CELL)
		spots.append(p - at)
		# By the water they gather thicker.
		if _by_water(x, z):
			for k in FIREFLY_WATER_MORE:
				spots.append(Vector3((x + rng.randf()) * CELL, (y + rng.randf_range(0.5, 2.5)) * CELL, (z + rng.randf()) * CELL) - at)
	fireflies.emission_points = spots


## Spots by the water (_by_water) count this many times more among the fireflies' spots.
const FIREFLY_WATER_MORE := 2
## How far from a column water still counts as by it (_by_water), cells.
const FIREFLY_WATER_NEAR := 3


## Whether there is water within FIREFLY_WATER_NEAR cells of column (x, z), by a look at eight columns round it.
func _by_water(x: int, z: int) -> bool:
	var r := FIREFLY_WATER_NEAR
	for d: Vector2i in [Vector2i(r, 0), Vector2i(-r, 0), Vector2i(0, r), Vector2i(0, -r), Vector2i(2, 2), Vector2i(-2, 2), Vector2i(2, -2), Vector2i(-2, -2)]:
		if world.water_col(x + d.x, z + d.y) != 0:
			return true
	return false


## Fireflies let go at world point `at`: the jar they glowed in has burned down (Items.blinks), and a dozen of
## them fly up and off out of it, blinking, over a few seconds.
func release_fireflies(at: Vector3) -> void:
	var p := _emitter(12, 4.0, Vector2(PX, PX), 1.6)
	p.position = at
	p.one_shot = true
	p.explosiveness = 0.6
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.15
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 70.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.7
	p.gravity = Vector3(0.0, 0.08, 0.0)
	p.damping_min = 0.05
	p.damping_max = 0.15
	p.color_ramp = _ramp([Color(0.86, 1.0, 0.5, 0.0), Color(0.86, 1.0, 0.5, 1.0), Color(0.8, 1.0, 0.45, 0.2),
		Color(0.86, 1.0, 0.5, 1.0), Color(0.8, 1.0, 0.45, 0.0)])
	p.emitting = true
	p.finished.connect(p.queue_free)


## The crowns the wind tears leaves off (torn): up to TORN_TREES trees in leaf near the view,
## two points on each crown's front and its leaves' colour; the autumn's falling leaves (`leaves`, LeafFall)
## come off those of them that lose their leaves (YEAR_BARE, YEAR_DRY). They are looked for again when
## the view has moved TORN_MOVE world units, the camera has turned or the season's tint has
## changed, TORN_ROWS rows of columns a frame (the phone is slow), the old points kept meanwhile.
func _place_torn(view: Vector2, sky) -> void:
	if world == null:
		return
	var tint: Vector3 = sky.foliage
	if not _torn_search.busy():
		if _torn_search.home.distance_to(view) < TORN_MOVE and tint.distance_to(_torn_tint) < 0.05 \
				and PixelView.up == _torn_up:
			return
		_torn_tint = tint
		_torn_up = PixelView.up
		_torn_search.start(view)
	if not _torn_search.step(world, TORN_REACH, TORN_ROWS, Callable()):
		return
	var found := _torn_search.found
	found.shuffle()
	var points := PackedVector3Array()
	var colours := PackedColorArray()
	var sheds := []
	var at := Vector3(_torn_search.home.x, 0.0, _torn_search.home.y)
	torn.position = at
	for col: Vector2i in found:
		# Felled or gone since it was found (the search runs over several frames).
		var sp: int = world.trees.get(col, -1)
		if sp < 0 or sp >= Trees.SPECIES.size() or Trees.SPECIES[sp].dead:
			continue
		var span := _crown_span(col)
		if span.y < 0:
			continue
		var leaf: Color = Trees.leaf_now(sp, _leaf_colour(sp, col), tint)
		var year: int = TreeVolumes.year_of(sp, col)
		if year == TreeVolumes.YEAR_DRY or year == TreeVolumes.YEAR_BARE and sky.leaf_amount > BARE:
			var rings: PackedFloat32Array = TreeVolumes.crown_rings(world, col)
			var logs: int = world.log_col(col.x, col.y)
			if rings.size() > 2 and logs != 0:
				sheds.append([col, WorldData.level_of(logs & -logs) * CELL, rings, leaf])
		for i in 2:
			# Inside the crown's outline on the screen (TORN_SIDE, TORN_HIGH), never over its top.
			var side: Vector2 = PixelView.right * rng.randf_range(-TORN_SIDE, TORN_SIDE) - PixelView.up * TRUNK_CLEAR
			var p := Vector3((col.x + 0.5) * CELL + side.x,
				(span.x + rng.randf_range(TORN_HIGH.x, TORN_HIGH.y) * (span.y + 1 - span.x)) * CELL, (col.y + 0.5) * CELL + side.y)
			var c := leaf.lightened(rng.randf_range(0.0, 0.2))
			points.append(p - at)
			colours.append(c)
		if points.size() >= 2 * TORN_TREES:
			break
	_torn_search.found = []
	torn.emission_points = points
	torn.emission_colors = colours
	leaves.trees = sheds


## The lowest and highest level of the crown round the trunk at column `col` (a grown tree's
## crown may leave its own column), y -1 for no crown.
func _crown_span(col: Vector2i) -> Vector2i:
	var bits := 0
	for dz in range(-2, 3, 2):
		for dx in range(-2, 3, 2):
			bits |= world.leaf_col(col.x + dx, col.y + dz)
	if bits == 0:
		return Vector2i(0, -1)
	var low := WorldData.level_of(bits & -bits)
	var high := low
	for k in range(low + 1, 63):
		if bits & (1 << k) != 0:
			high = k
	return Vector2i(low, high)


## The share of the spring's fallen petals lying under the blossoming crowns at `part` of
## `season` (Clock), the blossom going by `blossom_end` of spring (Sky.BLOSSOM_END): a few as
## the trees blossom, all of them as the blossom goes, gone PETALS_LIE later.
static func petals_lying_at(season: int, part: float, blossom_end: float) -> float:
	if season != Clock.SPRING:
		return 0.0
	var fallen := 0.3 * smoothstep(0.02, blossom_end - 0.15, part) + 0.7 * smoothstep(blossom_end - 0.15, blossom_end, part)
	return fallen * (1.0 - smoothstep(blossom_end + PETALS_LIE * 0.3, blossom_end + PETALS_LIE, part))


## The blossoming trees round the view (PETAL_REACH), looked for again when the view has moved
## PETAL_MOVE world units or the camera has turned, PETAL_ROWS rows of columns a frame: the falling
## petals start on their crowns' fronts, the lying ones are strewn under them (each tree its own
## blossom's colour), PETAL_STREW trees a frame, a tree strewn before kept as it was (the phone is
## slow). Called only while the trees blossom or their petals lie.
func _place_petals(view: Vector2) -> void:
	if world == null:
		return
	if not _petal_todo.is_empty():
		_strew_petals()
		return
	if not _petal_search.busy():
		if _petal_search.home.distance_to(view) < PETAL_MOVE and PixelView.up == _petal_up:
			return
		if PixelView.up != _petal_up:
			# The petals lie strewn toward the camera.
			_petal_strewn = {}
		_petal_up = PixelView.up
		_petal_search.start(view)
	if not _petal_search.step(world, PETAL_REACH, PETAL_ROWS, _blossoms):
		return
	var found := _petal_search.found
	_petal_search.found = []
	# Nearest first, so the trees cut off by PETAL_TREES are the far ones.
	var c := _petal_search.home / CELL
	found.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return c.distance_squared_to(Vector2(a)) < c.distance_squared_to(Vector2(b)))
	found = found.slice(0, PETAL_TREES)
	var points := PackedVector3Array()
	var colours := PackedColorArray()
	var at := Vector3(_petal_search.home.x, 0.0, _petal_search.home.y)
	petals.position = at
	for col: Vector2i in found:
		var span := _crown_span(col)
		if span.y < 0:
			continue
		var bloom: Color = Trees.SPECIES[world.trees[col]].blossom
		for i in PETALS_FALLING:
			# Inside the crown's outline on the screen, as the torn leaves (TORN_SIDE, TORN_HIGH).
			var side: Vector2 = PixelView.right * rng.randf_range(-TORN_SIDE, TORN_SIDE) - PixelView.up * TRUNK_CLEAR
			var p := Vector3((col.x + 0.5) * CELL + side.x,
				(span.x + rng.randf_range(0.2, TORN_HIGH.y) * (span.y + 1 - span.x)) * CELL, (col.y + 0.5) * CELL + side.y)
			points.append(p - at)
			colours.append(bloom.lightened(rng.randf_range(0.0, 0.25)))
	petals.emission_points = points
	petals.emission_colors = colours
	_petal_todo = found
	_petal_next = {}
	_strew_petals()


## The columns of the blossoming trees round the view whose petals lie under them (_place_petals): the water takes some
## of them too (WaterLeaves).
func blossoming() -> Array:
	return _petal_strewn.keys()


## Strews the lying petals of the next PETAL_STREW trees found (_place_petals), and once all are
## strewn, shows them: one MultiMesh buffer of every tree's petals.
func _strew_petals() -> void:
	var n := 0
	while not _petal_todo.is_empty() and n < PETAL_STREW:
		var col: Vector2i = _petal_todo.pop_back()
		if _petal_strewn.has(col):
			_petal_next[col] = _petal_strewn[col]
		elif _blossoms(col):
			_petal_next[col] = _strew(col)
			n += 1
	if not _petal_todo.is_empty():
		return
	_petal_strewn = _petal_next
	_petal_next = {}
	var buf := PackedFloat32Array()
	for one: PackedFloat32Array in _petal_strewn.values():
		buf.append_array(one)
	var mm := petals_lying.multimesh
	mm.instance_count = buf.size() / PETAL_FLOATS
	if not buf.is_empty():
		mm.buffer = buf


## The petals lying under the crown of the tree at column `col`, as a MultiMesh buffer's
## PETAL_FLOATS floats each (the transform, the colour, and in the custom data's first its share
## of the fallen petals to be shown from, see _show_petals): strewn round a spot PETAL_AHEAD nearer
## the camera than the trunk (the crown hides what lies right under it), thicker near it, not on
## water nor on the trunk. A cell dug or built under them later keeps them where they were
## until the tree is out of the search.
func _strew(col: Vector2i) -> PackedFloat32Array:
	var bloom: Color = Trees.SPECIES[world.trees[col]].blossom
	# An upright pixel stands on its middle: lifted by half its drawn height, so the ground
	# does not hide its lower half.
	var lift := PX / maxf(PixelView.slope, 0.1) + 0.01
	var mid := Vector2((col.x + 0.5) * CELL, (col.y + 0.5) * CELL) - _petal_up * PETAL_AHEAD
	var buf := PackedFloat32Array()
	buf.resize(PETAL_FLOATS * PETALS_LYING)
	var k := 0
	for i in PETALS_LYING:
		var r := PETAL_SPREAD * sqrt(rng.randf()) * rng.randf_range(0.5, 1.0)
		var a := rng.randf() * TAU
		var x := mid.x + r * cos(a)
		var z := mid.y + r * sin(a)
		var cx := floori(x / CELL)
		var cz := floori(z / CELL)
		# Its column's top is the trunk's on the trunk.
		var y: int = world.surface_y(cx, cz)
		if y <= 0 or world.log_col(cx, cz) != 0:
			continue
		var size := rng.randf_range(0.5, 1.0)
		var shade := rng.randf_range(-0.15, 0.1)
		var tone := bloom.lightened(shade) if shade > 0.0 else bloom.darkened(-shade)
		buf[k] = size
		buf[k + 3] = x
		buf[k + 5] = size
		buf[k + 7] = y * CELL + lift
		buf[k + 10] = size
		buf[k + 11] = z
		buf[k + 12] = tone.r
		buf[k + 13] = tone.g
		buf[k + 14] = tone.b
		buf[k + 15] = 1.0
		buf[k + 16] = rng.randf()
		k += PETAL_FLOATS
	buf.resize(k)
	return buf


## Whether the tree at column `col` blossoms (a living species with a blossom colour).
func _blossoms(col: Vector2i) -> bool:
	var sp: int = world.trees.get(col, -1)
	return sp >= 0 and sp < Trees.SPECIES.size() and not Trees.SPECIES[sp].dead and Trees.SPECIES[sp].blossom != null


## Shows `share` of the petals lying under the blossoming crowns (petals_lying_at): each petal
## from its own share on (its custom data), set again only when it changes by a step (a slow
## ease over the days).
func _show_petals(share: float) -> void:
	share = snappedf(share, 0.02)
	if share == _petals_shown:
		return
	_petals_shown = share
	(petals_lying.multimesh.mesh as QuadMesh).material.set_shader_parameter("shown", share)
	petals_lying.visible = share > 0.0


## A leaf's colour of a tree of species `sp` at column `col`: a light step of its drawn
## leaves (TreeLooks pictures), else one of its tints.
func _leaf_colour(sp: int, col: Vector2i) -> Color:
	var looks: Dictionary = Trees.SPECIES[sp]
	var steps: Array = looks.get("pictures", {}).get("leaves", [])
	if not steps.is_empty():
		return steps[clampi(3 + rng.randi() % 3, 0, steps.size() - 1)]
	var tints: Array = looks.tints
	return tints[hash(col) % tints.size()] if not tints.is_empty() else Color(0.35, 0.5, 0.2)


## A search over several frames for the trees round a spot (the phone is slow): the columns
## `reach` cells round `home`, `rows` rows of them a step.
class CrownSearch:
	var home := Vector2.INF
	## The row of columns the search has come to (past reach.y: done), and the trees found so far.
	var row := 1 << 20
	var reach_y := 0
	var found := []

	func busy() -> bool:
		return row <= reach_y

	func start(view: Vector2) -> void:
		home = view
		row = -(1 << 20)
		found = []

	## Looks over the next `rows` rows of columns for trees (`want` true for them, if given);
	## true once the search is done.
	func step(world, reach: Vector2i, rows: int, want: Callable) -> bool:
		if row == -(1 << 20):
			row = -reach.y
			reach_y = reach.y
		var c := Vector2i(floori(home.x / WorldData.CELL), floori(home.y / WorldData.CELL))
		var last := mini(row + rows, reach.y + 1)
		for dz in range(row, last):
			for dx in range(-reach.x, reach.x + 1):
				var col := Vector2i(c.x + dx, c.y + dz)
				if world.trees.has(col) and (not want.is_valid() or want.call(col)):
					found.append(col)
		row = last
		return row > reach.y
