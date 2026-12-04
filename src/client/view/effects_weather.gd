extends "res://src/client/view/effects_base.gd"
## Effects, part 2 (see effects.gd): the weather's particles (rain, downpours, hail,
## snow, blizzards, blowing sand), the wind's leaves (falling, an autumn gale, leaves
## torn off the crowns), fireflies and pollen, and lightning.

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
## How far in front of its trunk (toward the camera) a crown's leaves start, as much higher
## as keeps them where the crown is on the screen (world units), so the trees' pictures in
## front of it do not hide them (see _place_torn).
const TORN_FRONT := 5.0

var rain: CPUParticles3D
## More rain on top of `rain` in a downpour or a storm.
var downpour: CPUParticles3D
var hail: CPUParticles3D
var snowfall: CPUParticles3D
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
var leaves: CPUParticles3D
## Leaves an autumn gale tears off the trees, flying low and fast.
var gale: CPUParticles3D
## Leaves a strong wind tears off the crowns round the view (TORN_WIND), and where it took
## them from last (the view's place, the season's tint).
var torn: CPUParticles3D
var _torn_home := Vector2.INF
var _torn_tint := Vector3.ZERO
var _torn_up := Vector2.ZERO
## The row of columns the search for crowns has come to (past TORN_REACH.y: done), and the
## trees found so far.
var _torn_row := 1 << 20
var _torn_found := []
var pollen: CPUParticles3D


## How far sideways rain falls in a wind of `wind` (Clock.storm_wind), in world units
## along the wind for each one it falls: a little in a breeze, half again as far as it
## falls in a storm, no farther than RAIN_LEAN_MAX.
static func rain_lean(wind: float) -> float:
	return minf(RAIN_LEAN_MAX, 0.1 + 0.08 * wind + 0.3 * wind * wind)


const RAIN_LEAN_MAX := 1.4


## Points emitter `p` `down` (negative falls) and `side` along the wind `dir` (x east,
## y south).
func _blow(p: CPUParticles3D, dir: Vector2, side: float, down: float) -> void:
	p.direction = Vector3(dir.x * side, down, dir.y * side)


## A lightning bolt somewhere around the screen-plane point `view`: a jagged line
## from high above down to the ground, lit for a moment.
func strike(view: Vector2, ground: float, power: float) -> void:
	if not enabled:
		return
	var x := view.x + rng.randf_range(-10.0, 10.0)
	var z := view.y + ground + rng.randf_range(-4.0, 6.0)
	var p := Vector3(x, ground, z)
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


func _bolt_line(a: Vector3, b: Vector3) -> void:
	bolt_mesh.surface_set_color(Color(0.92, 0.95, 1.0))
	bolt_mesh.surface_add_vertex(a)
	bolt_mesh.surface_set_color(Color(0.92, 0.95, 1.0))
	bolt_mesh.surface_add_vertex(b)


## Picks where the fireflies come out around screen-plane point `view` (see update)
## once it has moved: over grass, a bush or under a crown, a little above the ground.
func _place_fireflies(view: Vector2, ground: float) -> void:
	if world == null:
		fireflies.position = Vector3(view.x, ground + 1.0, view.y + ground + 1.0)
		return
	if _firefly_home.distance_to(view) < FIREFLY_MOVE:
		return
	_firefly_home = view
	var at := Vector3(view.x, ground + 1.0, view.y + ground + 1.0)
	fireflies.position = at
	var spots := PackedVector3Array()
	var ext := fireflies.emission_box_extents
	for i in FIREFLY_TRIES:
		var x := floori((at.x + rng.randf_range(-ext.x, ext.x)) / CELL)
		var z := floori((at.z + rng.randf_range(-ext.z, ext.z)) / CELL)
		var y: int = world.surface_y(x, z)
		if y <= 0:
			continue
		var top: int = world.get_cell(x, y - 1, z)
		if top != Mat.GRASS and not world.bushes.has(Vector3i(x, y, z)) and world.leaf_col(x, z) == 0:
			continue
		var p := Vector3((x + rng.randf()) * CELL, (y + rng.randf_range(0.5, 2.5)) * CELL, (z + rng.randf()) * CELL)
		spots.append(p - at)
	fireflies.emission_points = spots


## The crowns the wind tears leaves off (torn): up to TORN_TREES trees in leaf near the view,
## two points on each crown's front and its leaves' colour. They are looked for again when
## the view has moved TORN_MOVE world units, the camera has turned or the season's tint has
## changed, TORN_ROWS rows of columns a frame (the phone is slow), the old points kept meanwhile.
func _place_torn(view: Vector2, sky) -> void:
	if world == null:
		return
	var tint: Vector3 = sky.foliage
	if _torn_row > TORN_REACH.y:
		if _torn_home.distance_to(view) < TORN_MOVE and tint.distance_to(_torn_tint) < 0.05 \
				and PixelView.up == _torn_up:
			return
		_torn_home = view
		_torn_tint = tint
		_torn_up = PixelView.up
		_torn_row = -TORN_REACH.y
		_torn_found = []
	var c := Vector2i(floori(_torn_home.x / CELL), floori(_torn_home.y / CELL))
	var last := mini(_torn_row + TORN_ROWS, TORN_REACH.y + 1)
	for dz in range(_torn_row, last):
		for dx in range(-TORN_REACH.x, TORN_REACH.x + 1):
			var col := Vector2i(c.x + dx, c.y + dz)
			if world.trees.has(col):
				_torn_found.append(col)
	_torn_row = last
	if _torn_row <= TORN_REACH.y:
		return
	_torn_found.shuffle()
	var points := PackedVector3Array()
	var colours := PackedColorArray()
	var at := Vector3(_torn_home.x, 0.0, _torn_home.y)
	torn.position = at
	var toward: Vector2 = _torn_up * TORN_FRONT
	var rise := TORN_FRONT * PixelView.squash / maxf(PixelView.slope, 0.1)
	for col: Vector2i in _torn_found:
		# Felled or gone since it was found (the search runs over several frames).
		var sp: int = world.trees.get(col, -1)
		if sp < 0 or sp >= Trees.SPECIES.size() or Trees.SPECIES[sp].dead:
			continue
		# The crown's cells round the trunk (a grown tree's crown may leave its own column).
		var bits := 0
		for dz in range(-2, 3, 2):
			for dx in range(-2, 3, 2):
				bits |= world.leaf_col(col.x + dx, col.y + dz)
		if bits == 0:
			continue
		var low := WorldData.level_of(bits & -bits)
		var high := low
		for k in range(low + 1, 63):
			if bits & (1 << k) != 0:
				high = k
		var leaf: Color = _leaf_colour(sp, col)
		for i in 2:
			# Where the crown shows on the screen, but nearer the camera, as high over the crowns
			# in front of it as the shear lifts that (toward the camera by TORN_FRONT, up by
			# `rise`): the depth test takes the trees' upright pictures as standing at their
			# trunks, so leaves at the crown's own place would be hidden by the trees in front.
			var side: Vector2 = PixelView.right * rng.randf_range(-2.0, 2.0) - toward
			var p := Vector3((col.x + 0.5) * CELL + side.x,
				(low + rng.randf_range(0.3, 1.0) * (high + 1 - low)) * CELL + rise, (col.y + 0.5) * CELL + side.y)
			points.append(p - at)
			colours.append(Color(leaf.r * tint.x, leaf.g * tint.y, leaf.b * tint.z).lightened(rng.randf_range(0.0, 0.2)))
		if points.size() >= 2 * TORN_TREES:
			break
	_torn_found = []
	torn.emission_points = points
	torn.emission_colors = colours


## A leaf's colour of a tree of species `sp` at column `col`: a light step of its drawn
## leaves (TreeLooks pictures), else one of its tints.
func _leaf_colour(sp: int, col: Vector2i) -> Color:
	var looks: Dictionary = Trees.SPECIES[sp]
	var steps: Array = looks.get("pictures", {}).get("leaves", [])
	if not steps.is_empty():
		return steps[clampi(3 + rng.randi() % 3, 0, steps.size() - 1)]
	var tints: Array = looks.tints
	return tints[hash(col) % tints.size()] if not tints.is_empty() else Color(0.35, 0.5, 0.2)
