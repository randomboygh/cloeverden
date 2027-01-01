extends "res://tests/unit/test_case.gd"
## The body on the cells: raycast, walking, water and bogs, slopes, steps, the test ground, pits.


const TreeLooks := preload("res://src/shared/content/tree_looks.gd")
const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const PlayerScript := preload("res://src/client/view/figures/player.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")
const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")
const Drifts := preload("res://src/shared/world/drifts.gd")
const TapWalk := preload("res://src/client/input/pilot/tap_walk.gd")
const MarkerWalk := preload("res://src/client/input/pilot/marker_walk.gd")


func run() -> void:
	_test_raycast()
	_test_walking_rules()
	_test_peak_snow_built()
	_test_water()
	_test_skates()
	_test_skate_carve()
	_test_bog()
	_test_slopes()
	_test_deep_shore()
	_test_sloping_bed()
	_test_slope_waters()
	_test_water_over_feet()
	_test_far_walk_water()
	_test_steps()
	_test_corner_slide()
	_test_long_step()
	_test_seat()
	_test_off_bed()
	_test_wide_trunk()
	_test_round_trunk()
	_test_piece_holds()
	_test_cactus()
	_test_ground()
	_test_people()
	_test_drifts()
	_test_noclip()
	_test_way_in_steps()
	_test_way_from_a_wall()
	_test_walk_up()


## A walk to a tap (TapWalk) that tries the straight lines of its way a step a call, as a frame whose time is up does.
class StepWalk extends TapWalk:
	var most := 0

	func _open_line(l: Dictionary, _until: int) -> int:
		var before: int = l.walked + l.place
		var open: int = super(l, 0)
		most = maxi(most, l.walked + l.place - before)
		return open


## What TapWalk asks a game for while it looks for a way.
class WalkGame:
	var world: WorldData
	var player := Node3D.new()
	var character := Walker.new()
	var cursor := Cursor.new()


class Walker:
	func is_dead() -> bool:
		return false


class Cursor:
	func show_cells(_cells: Array, _frame: bool, _tops := false) -> void:
		pass


func _test_raycast() -> void:
	var w := WorldData.new(8, Vector2i(8, 8))
	for z in 8:
		for x in 8:
			w.set_cell(x, 0, z, Mat.STONE)
	w.set_cell(4, 5, 4, Mat.DIRT)
	var hit := VoxelRaycast.cast(w, Vector3(4.5, 7.5, 4.5), Vector3.DOWN, 20.0, 7)
	_check(not hit.is_empty() and hit.cell == Vector3i(4, 5, 4), "ray hits the first block")
	_check(not hit.is_empty() and hit.normal == Vector3i(0, 1, 0), "hit normal points up")
	hit = VoxelRaycast.cast(w, Vector3(4.5, 7.5, 4.5), Vector3.DOWN, 20.0, 3)
	_check(not hit.is_empty() and hit.cell == Vector3i(4, 0, 4), "cells above the cut are ignored")
	hit = VoxelRaycast.cast(w, Vector3(4.5, 7.5, 4.5), Vector3.UP, 20.0, 7)
	_check(hit.is_empty(), "ray into the sky hits nothing")
	w.set_cell(2, 1, 2, Mat.WATER)
	w.set_cell(2, 2, 2, Mat.WATER)
	hit = VoxelRaycast.cast(w, Vector3(2.5, 7.5, 2.5), Vector3.DOWN, 20.0, 7)
	_check(not hit.is_empty() and hit.cell == Vector3i(2, 0, 2), "a ray goes through water to its bed")
	hit = VoxelRaycast.cast(w, Vector3(2.5, 7.5, 2.5), Vector3.DOWN, 20.0, 7, Callable(), true)
	_check(not hit.is_empty() and hit.cell == Vector3i(2, 2, 2) and hit.normal == Vector3i.UP, "or stops at its surface when asked to")


func _test_walking_rules() -> void:
	var w := WorldData.new(4, Vector2i(4, 4))
	w.set_cell(1, 0, 1, Mat.WATER)
	_check(not w.blocks_body(1, 0, 1), "open water can be entered")
	_check(not w.blocks_body(1, 1, 1), "no invisible floor over the water")
	_check(w.surface_y(1, 1) == -1, "open water has no surface to stand on")
	w.water_frozen = true
	_check(w.blocks_body(1, 0, 1), "ice cannot be entered")
	_check(w.surface_y(1, 1) == 1, "ice is a surface")
	_check(w.blocks_body(-1, 1, 1), "nothing walks where no chunk is kept")
	if Mat.LEAVES >= 0:
		w.set_cell(2, 1, 2, Mat.LEAVES)
		_check(not w.blocks_body(2, 1, 2) and not w.blocks_part(2, 1, 2, 0.2, 0.6, 0.2, 0.6),
			"a crown's leaves are walked through")
		_check(not w.ground_part(2, 1, 2, 0.0, 1.0, 0.0, 1.0), "nothing stands on a crown's leaves")


## A pool along x on a stone floor: water in levels 3..4 (open surface at 4.5) over
## x 3..8, shallow (level 4 only) at x = 3; a bank one level above the water (top 6)
## at x >= 9 and one two levels above it (top 7) at x <= 2. The sea lies lower, so the pool
## keeps its water half a level under its top (WorldData.water_top).
func _pool_world() -> WorldData:
	var w := WorldData.new(10, Vector2i(16, 6))
	w.sea_level = 1
	for z in 16:
		for x in 16:
			var top := 6 if x <= 2 else (5 if x >= 9 else (3 if x == 3 else 2))
			for y in top + 1:
				w.set_cell(x, y, z, Mat.STONE)
			for y in range(top + 1, 5):
				w.set_cell(x, y, z, Mat.WATER)
	return w


## Snow lies all year over the snow line on natural ground only (WorldCells.peak_snow): on a
## block built up there (set_cell clears its natural flag) only the season's snow lies, so in
## summer it does not slow the body, take prints or give snow to the hands.
func _test_peak_snow_built() -> void:
	var w := WorldData.new(48, Vector2i(16, 16))
	var top := w.sea_level + WorldData.SNOW_LINE + 3
	for y in top:
		for x in [2, 4]:
			w.set_cell(x, y, x, Mat.STONE)
			w.set_natural(x, y, x, true)
	w.set_cell(4, top, 4, Mat.STONE)
	_check(w.peak_snow(top, 2, 2) == 1.0 and w.peak_snow(top + 0.4, 2, 2) == 1.0,
		"snow lies all year on the natural ground over the snow line")
	_check(w.peak_snow(top + 1, 4, 4) == 0.0 and w.peak_snow(top + 1.4, 4, 4) == 0.0,
		"none all year on a block built there")
	_check(w.peak_snow(w.sea_level + 10, 2, 2) == 0.0, "none under the snow line")


func _test_water() -> void:
	var w := _pool_world()
	var player = PlayerScript.new()
	player.body.world = w
	player.position = Vector3(3.5, 4.0, 2.5) * WorldData.CELL
	player.body.on_ground = true
	player.step(1.0 / 60.0, false)
	_check(player.body.on_ground and not player.body.swimming and is_equal_approx(player.body.water_depth, 0.5),
		"water one cell deep is waded on the bottom")
	player.body.move_input = Vector2(1, 0)
	var swam := false
	for i in 40:
		player.step(1.0 / 60.0, false)
		var p: Vector3 = player.position / WorldData.CELL
		swam = swam or player.body.swimming and absf(p.y - (4.5 - Body.SWIM_DEPTH)) < 0.05 and p.x > 4.5
	_check(swam, "deeper water is swum with the head above the surface")
	for i in 240:
		player.step(1.0 / 60.0, false)
	var out: Vector3 = player.position / WorldData.CELL
	_check(out.x > 9.0 and is_equal_approx(out.y, 6.0) and player.body.on_ground,
		"a swimmer pulls out onto a bank one level above the water")
	player.body.move_input = Vector2(-1, 0)
	for i in 360:
		player.step(1.0 / 60.0, false)
	_check(player.position.x / WorldData.CELL > 2.4, "a bank two levels above the water cannot be climbed")
	_check(player.body.swimming or player.body.water_depth > 0.0, "the swimmer stays in the water below a high bank")
	w.water_frozen = true
	player.step(1.0 / 60.0, false)
	player.step(1.0 / 60.0, false)
	_check(is_equal_approx(player.position.y / WorldData.CELL, 4.5) and player.body.on_ground,
		"a swimmer caught by the frost stands on the ice, at the water's surface")
	player.body.move_input = Vector2(1, 0)
	for i in 120:
		player.step(1.0 / 60.0, false)
	_check(is_equal_approx(player.position.y / WorldData.CELL, 4.5) and player.position.x / WorldData.CELL > 7.0,
		"ice is walked on")
	player.free()


## Skates (Body.skate, skate_land): on ice the body goes faster and coasts farther when the
## stick is let go; on the ground it walks slower on the blades.
func _test_skates() -> void:
	var w := _pool_world()
	w.water_frozen = true
	var went := []
	for skate: float in [0.0, 1.8]:
		var player = PlayerScript.new()
		player.body.world = w
		player.body.skate = skate
		player.body.skate_land = 0.6
		player.position = Vector3(3.5, 4.5, 2.5) * WorldData.CELL
		player.body.on_ground = true
		player.step(1.0 / 60.0, false)
		var x0: float = player.position.x
		player.body.move_input = Vector2(1, 0)
		for i in 30:
			player.step(1.0 / 60.0, false)
		var pushed: float = player.position.x - x0
		var x1: float = player.position.x
		player.body.move_input = Vector2.ZERO
		for i in 15:
			player.step(1.0 / 60.0, false)
		var coast: float = player.position.x - x1
		# On the bank's ground, along it.
		player.position = Vector3(1.5, 7.0, 1.5) * WorldData.CELL
		player.body.glide = Vector2.ZERO
		player.step(1.0 / 60.0, false)
		var z0: float = player.position.z
		player.body.move_input = Vector2(0, 1)
		for i in 30:
			player.step(1.0 / 60.0, false)
		went.append([pushed, coast, player.position.z - z0])
		player.free()
	_check(went[1][0] > went[0][0] * 1.4, "skates go faster on ice: %s" % [went])
	_check(went[1][1] > went[0][1] * 1.5, "skates coast farther when the stick is let go: %s" % [went])
	_check(absf(went[1][2] / went[0][2] - 0.6) < 0.08, "on the ground skates walk at skate_land of the pace: %s" % [went])


## Skating fast, a push to the side carves an arc (Body._carve): the glide keeps its speed and swings
## round along an arc instead of cutting the corner slowed; slowly it turns at once.
func _test_skate_carve() -> void:
	var w := _pool_world()
	w.water_frozen = true
	var player = PlayerScript.new()
	player.body.world = w
	player.body.skate = 1.8
	player.position = Vector3(5.5, 4.5, 2.5) * WorldData.CELL
	player.body.on_ground = true
	player.step(1.0 / 60.0, false)
	player.body.glide = Vector2(0, 12.0)
	player.body.move_input = Vector2(1, 0)
	player.step(1.0 / 60.0, false)
	var g: Vector2 = player.body.glide
	_check(g.length() > 11.5, "a carving skater keeps its speed: %s" % g)
	_check(g.angle_to(Vector2(0, 1)) > 0.0 and absf(g.angle_to(Vector2(0, 1))) < 0.1, "a frame's carve turns only a little: %s" % g)
	for i in 15:
		player.step(1.0 / 60.0, false)
	g = player.body.glide
	_check(g.x > 1.0 and g.y > 1.0 and g.length() > 11.5, "a quarter second on, the carve is still round the bend at speed: %s" % g)
	player.body.glide = Vector2(0, 2.0)
	player.step(1.0 / 60.0, false)
	_check(player.body.glide.x > 0.2, "a slow skater turns at once: %s" % player.body.glide)
	player.body.glide = Vector2(0, 12.0)
	player.body.move_input = Vector2(0, -1)
	player.step(1.0 / 60.0, false)
	g = player.body.glide
	_check(g.y > 11.0 and g.y < 12.0, "a push back brakes the glide without flipping it: %s" % g)
	# A jump in the glide: in the air the speed and the way stay what they were, whatever the stick says.
	player.position = Vector3(5.5, 4.5, 2.5) * WorldData.CELL
	player.body.on_ground = true
	player.body.velocity_y = 0.0
	player.body.glide = Vector2(0, 12.0)
	player.body.move_input = Vector2(0, 1)
	player.step(1.0 / 60.0, true)
	var left: Vector2 = player.body.glide
	player.body.move_input = Vector2(1, 0)
	var flew := []
	for i in 12:
		player.step(1.0 / 60.0, false)
		if not player.body.on_ground:
			flew.append(player.body.glide)
	_check(flew.size() > 5 and left.length() > 11.5 and flew.all(func(v: Vector2) -> bool: return v.is_equal_approx(left)),
		"a skater's jump keeps its speed in the air: %s" % [flew])
	player.free()


## The pool of _pool_world made a cell deep and a bog: the body walks in and wades it
## like shallow water, only slower, and steps out onto the bank.
func _test_bog() -> void:
	var w := _pool_world()
	for z in 16:
		for x in range(3, 9):
			w.set_cell(x, 3, z, Mat.STONE)
			var c: WorldData.Chunk = w.chunk_at(x, z)
			c.natural[(4 << 8) | ((z & WorldData.MASK) << WorldData.SHIFT) | (x & WorldData.MASK)] |= WorldData.BOG
	_check(w.murk(5, 4, 5) == 2 and w.is_bog(5, 4, 5) and w.murk(5, 5, 5) == 0, "bog water is the murkiest")
	var player = PlayerScript.new()
	player.body.world = w
	player.position = Vector3(6.5, 5.0, 2.5) * WorldData.CELL
	for i in 60:
		player.step(1.0 / 60.0, false)
	var p: Vector3 = player.position / WorldData.CELL
	_check(player.body.in_bog and player.body.on_ground and not player.body.swimming
		and is_equal_approx(p.y, 4.0), "a body wades a bog on its bottom, as shallow water")
	var bog_pace: float = player.body.speed_at(player.position)
	_check(bog_pace < Body.SPEED * Body.WADE and bog_pace > Body.SPEED * Body.SWIM * 0.9,
		"a bog is waded a little slower than water")
	player.body.move_input = Vector2(1, 0)
	for i in 300:
		player.step(1.0 / 60.0, false)
	var out: Vector3 = player.position / WorldData.CELL
	_check(out.x > 9.0 and is_equal_approx(out.y, 6.0) and not player.body.in_bog, "a body climbs out of a bog onto the bank")
	player.free()


## Natural dirt one level higher for x >= 4 (a step facing west) and two levels higher
## for x >= 6 (a cliff), on a dirt floor.
func _slope_world() -> WorldData:
	var w := WorldData.new(6, Vector2i(10, 10))
	for z in 10:
		for x in 10:
			for y in range(0, 1 + int(x >= 4) + 2 * int(x >= 6)):
				w.set_cell(x, y, z, Mat.DIRT)
				w.set_natural(x, y, z, true)
	return w


func _test_slopes() -> void:
	var w := _slope_world()
	_check(w.slope_mask(4, 1, 5) == WorldData.NE | WorldData.SE, "a one-level step of loose ground is a ramp")
	_check(w.slope_mask(5, 3, 5) == WorldData.FULL and w.slope_mask(5, 1, 5) == WorldData.FULL,
		"a drop of two levels stays a cliff")
	_check(is_equal_approx(w.ground_height(4.5, 5.5), 1.5), "ground halfway up a ramp is half a cell higher")
	_check(w.slope_mask(4, 1, 0) == WorldData.NE | WorldData.SE, "a ramp at the map edge still slopes")
	w.set_cell(4, 1, 7, Mat.STONE)
	_check(w.slope_mask(4, 1, 7) == WorldData.FULL, "stone and built blocks never slope")
	w.set_cell(4, 2, 3, Mat.index("materials:planks"))
	_check(w.slope_mask(4, 1, 3) == WorldData.FULL, "ground under a block does not slope")
	var meshes: Array = ChunkMesher.build_chunk(w, 0, 0, 16)
	var normals: PackedVector3Array = (meshes[0] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
	var tilted := false
	for n in normals:
		tilted = tilted or (n.y > 0.6 and n.y < 0.8 and n.x < -0.6)
	_check(tilted, "ramps are drawn tilted toward the low side")
	# Walk east up the ramp without jumping, and stop at the cliff.
	var player = PlayerScript.new()
	player.body.world = w
	player.position = Vector3(2.5, 1.0, 5.5) * WorldData.CELL
	player.body.on_ground = true
	player.body.move_input = Vector2(1, 0)
	var climbed := true
	var flat := 0.0
	var steep := 0.0
	var prev: Vector3 = player.position / WorldData.CELL
	for i in 60:
		player.step(1.0 / 60.0, false)
		var p: Vector3 = player.position / WorldData.CELL
		if p.x < 3.2:
			flat = maxf(flat, p.distance_to(prev))
		if p.x > 4.2 and p.x < 4.8:
			steep = maxf(steep, p.distance_to(prev))
		prev = p
		if p.x > 4.2 and p.x < 4.45:
			# On the ramp the feet stand on it, not over it (the user's report of 2026-11-29: on a
			# roof the player hung over it, Body.FEET).
			climbed = climbed and absf(p.y - w.ground_height(p.x, p.z)) < 0.1 and p.y < 1.995
	_check(climbed and is_equal_approx(player.position.y / WorldData.CELL, 2.0), "walking up a ramp needs no jump")
	_check(flat > 0.0 and steep <= flat * 1.1, "up a ramp the body goes no faster along the ground than on the flat")
	_check(player.position.x / WorldData.CELL < 5.6, "a two-cell cliff stops the walker")
	player.body.move_input = Vector2(-1, 0)
	var smooth := true
	var last_y: float = player.position.y / WorldData.CELL
	for i in 60:
		player.step(1.0 / 60.0, false)
		smooth = smooth and last_y - player.position.y / WorldData.CELL < 0.2
		last_y = player.position.y / WorldData.CELL
	_check(smooth and is_equal_approx(player.position.y / WorldData.CELL, 1.0), "walking down a ramp keeps the feet on it")
	player.free()


## A shore's slope going on down a level under the water (WorldData._update_deep: two levels over one cell): the body
## walks out of the water up it, and along the water's edge on its low part, without catching on the land above (the
## user's report, 2026-12-15: at the cut corners of a shore the player caught).
func _test_deep_shore() -> void:
	var w := WorldData.new(6, Vector2i(16, 16))
	w.sea_level = 1
	for z in 16:
		for x in 16:
			for y in (3 if z < 8 else 1):
				w.set_cell(x, y, z, Mat.DIRT)
				w.set_natural(x, y, z, true)
			if z >= 8:
				w.set_cell(x, 1, z, Mat.WATER)
	w.refresh_shapes()
	var h := w.corner_heights(5, 2, 7)
	_check(h[0] == 1 and h[1] == 1 and h[2] == -1 and h[3] == -1, "a shore's slope goes on down under the water: %s" % h)
	var player = PlayerScript.new()
	player.body.world = w
	player.position = Vector3(5.5, 1.0, 9.5) * WorldData.CELL
	player.body.on_ground = true
	player.body.move_input = Vector2(0, -1)
	for i in 60:
		player.step(1.0 / 60.0, false)
	var p: Vector3 = player.position / WorldData.CELL
	_check(p.z < 6.0 and is_equal_approx(p.y, 3.0), "the body walks out of the water up a shore's steep slope: %s" % p)
	player.position = Vector3(2.5, 2.0, 7.6) * WorldData.CELL
	player.body.on_ground = true
	player.body.move_input = Vector2.ZERO
	for i in 20:
		player.step(1.0 / 60.0, false)
	var start: Vector3 = player.position / WorldData.CELL
	player.body.move_input = Vector2(1, 0)
	for i in 40:
		player.step(1.0 / 60.0, false)
	p = player.position / WorldData.CELL
	_check(p.x - start.x > 3.0, "the body walks along the water's edge on a shore's steep slope: %s to %s" % [start, p])
	player.free()


## A pool in natural dirt, its water's top cell 4 (its surface at 4.5), whose bed goes down a level every two columns
## east, by a slope each time: the bank's down to the water at x 3, one from half a cell deep to a cell and a half at x 5.
func _sloping_pool() -> WorldData:
	var w := WorldData.new(10, Vector2i(16, 8))
	w.sea_level = 1
	for z in 8:
		for x in 16:
			var top := clampi(5 - x / 2, 1, 4)
			for y in 5:
				w.set_cell(x, y, z, Mat.DIRT if y <= top else Mat.WATER)
				w.set_natural(x, y, z, true)
	w.refresh_shapes()
	return w


## Down a sloping bed the body wades till the water is at its chin and swims from there; out again it walks up the slope
## without a hop. Its feet in the slope's own cell were taken for dry ground: it walked on along the bottom, the water
## over its head (the user's report, 2026-12-23).
func _test_sloping_bed() -> void:
	var w := _sloping_pool()
	for vest: float in [0.0, Body.BUOYED]:
		var of := " in a swimming vest" if vest > 0.0 else ""
		var player = PlayerScript.new()
		var body: Body = player.body
		body.world = w
		body.floats_up = vest
		body.on_ground = true
		body.move_input = Vector2(1, 0)
		player.position = Vector3(1.5, 5.0, 4.5) * WorldData.CELL
		var deepest := 0.0
		var stood := 0.0
		var known := true
		var turns := 0
		var was := false
		for i in 200:
			player.step(1.0 / 60.0, false)
			var depth: float = 4.5 - player.position.y / WorldData.CELL
			deepest = maxf(deepest, depth)
			stood = maxf(stood, depth if body.on_ground else 0.0)
			known = known and absf(body.depth_at(player.position) - maxf(0.0, depth)) < 0.002
			turns += int(body.swimming != was)
			was = body.swimming
		_check(deepest < Body.SWIM_DEPTH + 0.05 and stood < Body.STAND_DEPTH + 0.05 and body.swimming and turns == 1,
			"down a sloping bed%s the body wades to its chin, then swims (%.2f deep at most, %.2f standing, %d turns)"
			% [of, deepest, stood, turns])
		_check(is_equal_approx(4.5 - player.position.y / WorldData.CELL, Body.SWIM_DEPTH - vest), "and floats as high as over any deep water" + of)
		_check(known, "on a slope the body knows how deep it stands" + of)
		body.move_input = Vector2(-1, 0)
		var hop := 0.0
		for i in 400:
			player.step(1.0 / 60.0, false)
			hop = maxf(hop, body.velocity_y)
			turns += int(body.swimming != was)
			was = body.swimming
		var out: Vector3 = player.position / WorldData.CELL
		_check(out.x < 3.0 and is_equal_approx(out.y, 5.0) and hop <= 0.0 and turns == 2,
			"and walks out up the slope without a hop%s (at %s, hop %.1f, %d turns)" % [of, out, hop, turns])
		player.free()


## What the water does to a body in it does it on its slopes too: a bog slows, the current carries (not one with only its
## ankles in the water), ice lifts, a fall into it hurts less.
func _test_slope_waters() -> void:
	var w := _sloping_pool()
	var player = PlayerScript.new()
	var body: Body = player.body
	body.world = w
	# Walks a body east from `x`, the feet at `y`, till the water is `deep` over them, and lets it stand there.
	var wade := func(x: float, y: float, deep: float) -> void:
		player.position = Vector3(x, y, 4.5) * WorldData.CELL
		body.on_ground = true
		body.velocity_y = 0.0
		body.move_input = Vector2(0.4, 0.0)
		for i in 120:
			player.step(1.0 / 60.0, false)
			if body.water_depth > deep:
				break
		body.move_input = Vector2.ZERO
		player.step(1.0 / 60.0, false)
	wade.call(4.5, 4.0, 0.55)
	_check(body.on_ground and body.water_depth > 0.55 and body.water_depth < Body.STAND_DEPTH and body.water_level == 4.5,
		"a body stands on a slope under the water (%.2f deep)" % body.water_depth)
	_check(is_equal_approx(body.speed_at(player.position), Body.SPEED * Body.WADE), "and wades there")
	_check(body.water_under(player.position) == 1 and body.water_under(Vector3(1.5, 5.0, 4.5) * WorldData.CELL) == 0,
		"a fall onto it is a fall into water")
	body.flow = Vector2(0.0, 2.0)
	for i in 30:
		player.step(1.0 / 60.0, false)
	_check(player.position.z / WorldData.CELL > 4.8, "a river's current carries it there")
	wade.call(2.5, 5.0, 0.15)
	var ankles := body.water_depth
	for i in 30:
		player.step(1.0 / 60.0, false)
	_check(ankles > 0.1 and ankles < Body.ANKLES and is_equal_approx(player.position.z / WorldData.CELL, 4.5),
		"but not one with its ankles in the water on the bank's slope (%.2f deep)" % ankles)
	body.flow = Vector2.ZERO
	for z in 8:
		for x in 16:
			for y in range(2, 5):
				if w.get_cell(x, y, z) == Mat.WATER:
					var c: WorldData.Chunk = w.chunk_at(x, z)
					c.natural[(y << WorldData.LAYER_SHIFT) | ((z & WorldData.MASK) << WorldData.SHIFT) | (x & WorldData.MASK)] |= WorldData.BOG
	for from: Vector3 in [Vector3(2.5, 5.0, 0.15), Vector3(4.5, 4.0, 0.55)]:
		wade.call(from.x, from.y, from.z)
		_check(body.in_bog and body.speed_at(player.position) < Body.SPEED * Body.WADE,
			"a bog's slopes are its mire too (%.2f deep)" % body.water_depth)
	w.water_frozen = true
	_check(w.water_over(3, 4, 4).y == -1, "ice beside a bank's slope is no water over it")
	# (The body itself: a player at rest looks at the world only now and then, Player._resting.)
	var up: Vector3 = body.step(body.step(player.position, 1.0 / 60.0, false), 1.0 / 60.0, false)
	_check(is_equal_approx(up.y / WorldData.CELL, 4.5) and body.on_ground and body.water_depth == 0.0,
		"a body on a slope under the water stands on the ice as it freezes (at %.2f)" % (up.y / WorldData.CELL))
	player.free()


## Wherever a body stands on shores of every form, over a lake, water flush with the land and the sea, the water it knows
## of (Body.depth_at) is the water drawn there (WaterMesher.shore, deep_shore and the surf over a beach's slope).
func _test_water_over_feet() -> void:
	const SIDE := 22
	const TOP := 4
	for kind: String in ["lake", "flush", "sea"]:
		var w := WorldData.new(12, Vector2i(SIDE, SIDE))
		w.sea_level = 1 if kind == "lake" else TOP
		var noise := FastNoiseLite.new()
		noise.seed = kind.length()
		noise.frequency = 0.14
		for z in SIDE:
			for x in SIDE:
				var h := clampi(roundi(TOP - 0.4 + noise.get_noise_2d(x, z) * 7.0), 1, 8)
				for y in maxi(h, TOP) + 1:
					w.set_cell(x, y, z, Mat.DIRT if y <= h else Mat.WATER)
					w.set_natural(x, y, z, true)
					if y > h and kind == "sea":
						var c: WorldData.Chunk = w.chunk_at(x, z)
						c.natural[(y << WorldData.LAYER_SHIFT) | ((z & WorldData.MASK) << WorldData.SHIFT) | (x & WorldData.MASK)] |= WorldData.SEA_WATER
		w.refresh_shapes()
		var drawn := _water_drawn(ChunkMesher.build_chunk(w, 0, 0, 16)[1])
		var body := Body.new()
		body.world = w
		var wet := 0
		var on_slopes := 0
		var apart := []
		for z in range(3, 16):
			for x in range(3, 16):
				for q: Vector2 in [Vector2(0.2, 0.2), Vector2(0.8, 0.2), Vector2(0.2, 0.8), Vector2(0.8, 0.8), Vector2(0.55, 0.55)]:
					var at := Vector3(x + q.x, 0.0, z + q.y)
					at.y = body._ground_top(Vector3(at.x, 11.0, at.z), 0.0, 11.0)
					if at.y == -INF or body._collides(at):
						continue
					var depth := maxf(0.0, drawn.get(Vector2i(floori(at.x * DRAWN_IN), floori(at.z * DRAWN_IN)), -INF) - at.y)
					wet += int(depth > 0.0)
					on_slopes += int(depth > 0.0 and w.get_cell(x, floori(at.y + 0.001), z) == Mat.DIRT)
					# The surf's sheet lies a hair over the water.
					if absf(depth - body.depth_at(at * WorldData.CELL)) > 0.05:
						apart.append(at)
		_check(on_slopes > 60 and wet > on_slopes and apart.is_empty(),
			"a body knows the water drawn over its feet, %s: %d places in it, %d on slopes, apart at %s" % [kind, wet, on_slopes, apart.slice(0, 3)])


## In how many parts a side _water_drawn looks at a cell.
const DRAWN_IN := 8


## How high (cells) the level water of mesh `m` is drawn over each DRAWN_IN-th of a cell.
func _water_drawn(m: ArrayMesh) -> Dictionary:
	var out := {}
	var arrays := m.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var uv2: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	for t in range(0, indices.size(), 3):
		# A bank's strip of foam is sunk down to the water by the shader (WaterMesher.bank_faces).
		if uv2[indices[t]].y < 0.0 or uv2[indices[t + 1]].y < 0.0 or uv2[indices[t + 2]].y < 0.0:
			continue
		var a := verts[indices[t]] / WorldData.CELL
		var b := verts[indices[t + 1]] / WorldData.CELL
		var c := verts[indices[t + 2]] / WorldData.CELL
		if absf(a.y - b.y) > 0.001 or absf(a.y - c.y) > 0.001:
			continue
		for z in range(floori(minf(a.z, minf(b.z, c.z)) * DRAWN_IN), ceili(maxf(a.z, maxf(b.z, c.z)) * DRAWN_IN)):
			for x in range(floori(minf(a.x, minf(b.x, c.x)) * DRAWN_IN), ceili(maxf(a.x, maxf(b.x, c.x)) * DRAWN_IN)):
				var p := Vector2(x + 0.5, z + 0.5) / DRAWN_IN
				var u := Vector2(b.x - a.x, b.z - a.z).cross(p - Vector2(a.x, a.z))
				var v := Vector2(c.x - b.x, c.z - b.z).cross(p - Vector2(b.x, b.z))
				var s := Vector2(a.x - c.x, a.z - c.z).cross(p - Vector2(c.x, c.z))
				if minf(u, minf(v, s)) >= 0.0 or maxf(u, maxf(v, s)) <= 0.0:
					out[Vector2i(x, z)] = maxf(out.get(Vector2i(x, z), -INF), a.y)
	return out


## A far walk («walk here» on the map) keeps out of deep water over a sloping bed too, and says that water stopped it.
func _test_far_walk_water() -> void:
	var game := WalkGame.new()
	game.world = _sloping_pool()
	game.player.position = Vector3(2.5, 5.0, 4.5) * WorldData.CELL
	var walk := MarkerWalk.new(game)
	walk.far = Vector3(14.5, 5.0, 4.5) * WorldData.CELL
	walk.goal = walk.far
	walk._probe = Body.new()
	walk._probe.world = game.world
	var stands := {}
	for x in range(2, 9):
		stands[x] = walk._stand(Vector3(2.5, 5.0 if x < 4 else 4.0, 4.5) * WorldData.CELL, x, 4) > -INF
	_check(stands[3] and stands[4] and stands[5] and not stands[6] and not stands[7] and not stands[8],
		"a far walk wades the shallows and keeps out of the deep, its slopes too: %s" % stands)
	_check(walk._what_blocks() == "[walk_stopped_water]", "and says that it is water that stops it: %s" % walk._what_blocks())
	game.player.free()


## Walks east from x = 2 toward a sheer step of `height` cells of stone at x >= 5,
## jumping if `jump`; returns where the feet end, in cells.
func _walk_to_step(height: int, jump: bool) -> Vector3:
	var w := WorldData.new(6, Vector2i(16, 16))
	for z in 16:
		for x in 16:
			for y in 1 + (height if x >= 5 else 0):
				w.set_cell(x, y, z, Mat.STONE)
	var player = PlayerScript.new()
	player.body.world = w
	player.position = Vector3(2.5, 1.0, 5.5) * WorldData.CELL
	player.body.on_ground = true
	player.body.move_input = Vector2(1, 0)
	for i in 90:
		player.step(1.0 / 60.0, jump and i == 20)
	var p: Vector3 = player.position / WorldData.CELL
	player.free()
	return p


## A body walking on a slant from each side into the corner of a block two high (aimed through the block's middle and
## off it by up to a cell either way) slides round it: lined up with its column it undid the step across and stood still.
func _test_corner_slide() -> void:
	var w := WorldData.new(6, Vector2i(24, 24))
	for z in 24:
		for x in 24:
			w.set_cell(x, 0, z, Mat.STONE)
	for y in [1, 2]:
		w.set_cell(12, y, 12, Mat.STONE)
	var stuck: Array = []
	for dir: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
		dir = dir.normalized()
		for o in range(-10, 11, 2):
			var start := Vector2(12.5, 12.5) - dir * 6.0 + Vector2(-dir.y, dir.x) * (o / 10.0)
			var player = PlayerScript.new()
			player.body.world = w
			player.position = Vector3(start.x, 1.0, start.y) * WorldData.CELL
			player.body.on_ground = true
			player.body.move_input = dir
			for i in 90:
				player.step(1.0 / 60.0, false)
			var p: Vector3 = player.position / WorldData.CELL
			player.free()
			if (Vector2(p.x, p.z) - start).length() < 8.0:
				stuck.append([dir, o])
	_check(stuck.is_empty(), "walking on a slant into a block's corner slides round it: %s" % [stuck])


func _test_steps() -> void:
	_check(_walk_to_step(1, false).x < 4.6, "a sheer step of one cell is not walked up")
	var up := _walk_to_step(1, true)
	_check(up.x > 6.0 and is_equal_approx(up.y, 2.0), "a jump gets up onto a step of one cell")
	_check(_walk_to_step(2, true).x < 4.6, "a step of two cells cannot be jumped up")
	_check(_climb_pit(false) < 3.0, "jumping cannot get out of a pit four cells deep")
	_check(_climb_pit(true) > 4.9, "air jumps get out of a pit four cells deep")
	_test_shaft()
	# Models are PNG slices in the item's mod and come back the same from their image.
	var drawn := VoxelProps.drop(Items.get_item("resources:branch"))
	var again = VoxelModel.from_image(drawn.to_image(true), true)
	_check(drawn != null and drawn.voxels.size() > 20 and again.voxels.keys() == drawn.voxels.keys() and again.foliage == drawn.foliage
		and not drawn.foliage.is_empty() and VoxelProps.drop({"model": "nothing", "mod": "core"}) == null,
		"a model read from its mod's PNG survives a round trip through the image, leaves and all")
	var chest := Placed.footprint(VoxelProps.prop("chest").voxels)
	_check(is_equal_approx(chest[0].position.x, 0.125) and is_equal_approx(chest[3].end.x, 0.875)
		and is_equal_approx(chest[0].position.z, 0.375) and is_equal_approx(chest[3].end.z, 0.75)
		and is_equal_approx(chest[0].end.y, 1.25), "a chest's boxes are the model's, not its whole cells")
	var bench := Placed.footprint(VoxelProps.prop("workbench").voxels)
	_check(is_equal_approx(bench[0].end.y, 1.0) and is_equal_approx(bench[3].end.y, 1.0)
		and is_equal_approx(Placed.footprint(VoxelProps.prop("kiln").voxels)[0].end.y, 1.75),
		"a workbench is stood on at its planks, not on what lies on them; the kiln's dome counts")
	var read := Placed.new()
	read.read_footprints()
	_check(read.footprints.get("chest") == chest and read.footprints.get("workbench") == bench
		and read.footprints.get("campfire") == Placed.FIRE_BOXES,
		"the things' boxes read from the mods' models are the models', and a fire's only its logs in the middle")
	var steps := Placed.footprint(VoxelProps.prop("stairs").voxels, 1, true)
	_check(steps.size() == 1 and steps[0] is Array and steps[0].size() == 4 and read.sizes.get("stairs") == 1
		and is_equal_approx(steps[0][0].end.y, 1.0) and is_equal_approx(steps[0][3].end.y, 0.5),
		"stairs take one cell, solid by their steps: the back half whole, the front half half a cell")
	var turned_steps: Array = read.turned.get("stairs", [])
	_check(turned_steps.size() == 4 and is_equal_approx(turned_steps[1][0][0].end.y, 0.5) and is_equal_approx(turned_steps[1][0][1].end.y, 1.0)
		and Placed.turn_facing(Vector2i(0, -1)) == 0 and Placed.turn_facing(Vector2i(1, 0)) == 1 and Placed.turn_facing(Vector2i(0, 1)) == 2
		and Placed.turn_facing(Vector2i(-1, 1)) == 2 and Placed.turn_facing(Vector2i(-1, 0)) == 3,
		"a thing turned a quarter faces west: the stairs' low step to the west, and set down to face who put it")
	for form in [WorldData.FORM_STAIRS, WorldData.FORM_RAMP]:
		var built := _climb_forms(form)
		_check(built.y > 3.9 and built.z < 2.6, "a flight of built %s facing north is walked up: %s"
			% ["stairs" if form == WorldData.FORM_STAIRS else "ramps", built])
	var flight := _climb_stairs()
	_check(flight.y > 3.9 and flight.z < 1.6, "a flight of stairs is walked up without a jump, a level a cell: %s" % [flight])
	_check(_walk_to_thing(false, 5.9).x < 4.7, "a chest is not walked through")
	_check(_walk_to_thing(false, 7.3).x > 6.0, "the strip south of a chest's lock is walked along")
	_check(_walk_to_thing(false, 4.85).x > 6.0, "the strip north of a chest's back is walked along")
	var on_top := _walk_to_thing(true, 5.9)
	_check(is_equal_approx(on_top.y, 2.25), "a jump gets up onto a chest")
	_check(is_equal_approx(_walk_to_thing(true, 7.3).y, 1.0), "a jump by the chest's front does not stand on air")
	_check(is_equal_approx(_walk_to_thing(true, 4.85).y, 1.0), "a jump by the chest's back does not stand on air")
	_check(is_equal_approx(_walk_to_thing(true, 5.5).y, 2.25), "a jump just inside the chest's back edge stands on its lid")
	_check(is_equal_approx(_drop_by_block(4.5), 1.0) and is_equal_approx(_drop_by_block(4.6), 2.0),
		"the feet stand on a block while the body overlaps its north edge, not beyond it")
	_check(_walk_to_gap(5.5) < 3.0 and _walk_to_gap(5.2) < 3.0 and _walk_to_gap(5.8) < 3.0,
		"a gap of one cell in a wall is walked through, lined up with it when off its middle")
	_check(_walk_to_gap(4.6) > 5.0, "a wall beside the gap stops the walker")


## Walks north at `x` toward a wall two high along z = 5 with a gap of one cell at x = 5;
## returns where the feet end up after 1.5 s (z, in cells). Also checks how near the wall
## beside the gap the body comes: the sprite, a cell wide, stays out of it.
func _walk_to_gap(x: float) -> float:
	var w := WorldData.new(6, Vector2i(16, 16))
	for cz in 16:
		for cx in 16:
			w.set_cell(cx, 0, cz, Mat.STONE)
	for cx in 16:
		if cx != 5:
			w.set_cell(cx, 1, 5, Mat.STONE)
			w.set_cell(cx, 2, 5, Mat.STONE)
	var player = PlayerScript.new()
	player.body.world = w
	player.position = Vector3(x, 1.0, 8.5) * WorldData.CELL
	player.body.on_ground = true
	player.body.move_input = Vector2(0, -1)
	for i in 90:
		player.step(1.0 / 60.0, false)
	var z: float = player.position.z / WorldData.CELL
	if z < 4.0:
		# Through the gap: east along the wall's north face, up against a block.
		w.set_cell(7, 1, 4, Mat.STONE)
		player.position = Vector3(5.5, 1.0, 4.5) * WorldData.CELL
		player.body.move_input = Vector2(1, 0)
		for i in 60:
			player.step(1.0 / 60.0, false)
		var x_at: float = player.position.x / WorldData.CELL
		_check(x_at + Body.HALF_WIDTH <= 7.0 and x_at + 0.5 > 6.85, "a wall stops the body with its sprite just short of it")
	player.free()
	return z


## Drops the player at `z` from above a stone block on cell (5, 1, 5) of a stone floor;
## returns the height the feet come to rest at, in cells.
func _drop_by_block(z: float) -> float:
	var w := WorldData.new(6, Vector2i(16, 16))
	for cz in 16:
		for cx in 16:
			w.set_cell(cx, 0, cz, Mat.STONE)
	w.set_cell(5, 1, 5, Mat.STONE)
	var player = PlayerScript.new()
	player.body.world = w
	player.position = Vector3(5.5, 2.5, z) * WorldData.CELL
	for i in 60:
		player.step(1.0 / 60.0, false)
	var y: float = player.position.y / WorldData.CELL
	player.free()
	return y


## Walks north up a flight of four stairs (each a level higher and a cell further north,
## from z 6 to 3) from the ground at z 8; returns where the feet end up after 2 s, in
## cells.
func _climb_stairs() -> Vector3:
	var w := WorldData.new(8, Vector2i(16, 16))
	for cz in 16:
		for cx in 16:
			w.set_cell(cx, 0, cz, Mat.STONE)
	var steps := Placed.footprint(VoxelProps.prop("stairs").voxels, 1, true)
	for i in 4:
		for x in range(3, 6):
			w.blockers[Vector3i(x, 1 + i, 6 - i)] = steps[0]
		# A landing at the top.
		for x in range(3, 6):
			for z in range(0, 3):
				w.set_cell(x, 4, z, Mat.STONE)
	var player = PlayerScript.new()
	player.body.world = w
	player.position = Vector3(4.5, 1.0, 8.5) * WorldData.CELL
	player.body.on_ground = true
	player.body.move_input = Vector2(0, -1)
	for i in 120:
		player.step(1.0 / 60.0, false)
	var p: Vector3 = player.position / WorldData.CELL
	player.free()
	return p


## Walks north up a flight of built blocks of `form` rising north (WorldData.forms), a
## level a cell on stone under them, onto a landing; where the feet end up, in cells.
func _climb_forms(form: int) -> Vector3:
	var w := WorldData.new(8, Vector2i(16, 16))
	for cz in 16:
		for cx in 16:
			w.set_cell(cx, 0, cz, Mat.STONE)
	for i in 4:
		for x in range(3, 6):
			for y in range(1, 1 + i):
				w.set_cell(x, y, 6 - i, Mat.STONE)
			w.set_cell(x, 1 + i, 6 - i, Mat.STONE)
			w.set_form(x, 1 + i, 6 - i, form)
	for x in range(3, 6):
		for z in range(0, 3):
			for y in range(1, 4):
				w.set_cell(x, y, z, Mat.STONE)
	var player = PlayerScript.new()
	player.body.world = w
	player.position = Vector3(4.5, 1.0, 8.5) * WorldData.CELL
	player.body.on_ground = true
	player.body.move_input = Vector2(0, -1)
	for i in 120:
		player.step(1.0 / 60.0, false)
	var p: Vector3 = player.position / WorldData.CELL
	player.free()
	return p


## Walks east at `z` past a chest standing on cells x 5..6, z 5..6 (see
## WorldData.blockers), jumping at the start when `jump`; returns where the feet end
## up after 0.4 s, in cells.
func _walk_to_thing(jump: bool, z: float) -> Vector3:
	var w := WorldData.new(6, Vector2i(16, 16))
	for cz in 16:
		for cx in 16:
			w.set_cell(cx, 0, cz, Mat.STONE)
	var boxes := Placed.footprint(VoxelProps.prop("chest").voxels)
	for i in 4:
		w.blockers[Vector3i(5 + (i & 1), 1, 5 + (i >> 1))] = boxes[i]
	_check(w.blocks_body(5, 1, 5) and w.blocks_body(5, 2, 5) and not w.blocks_body(5, 3, 5) and w.blocker_top(5, 2, 5) == 0.25,
		"a thing 1.25 cells high fills its cell and a quarter of the one above")
	var player = PlayerScript.new()
	player.body.world = w
	player.position = Vector3(3.0, 1.0, z) * WorldData.CELL
	player.body.on_ground = true
	player.body.move_input = Vector2(1, 0)
	for i in 24:
		player.step(1.0 / 60.0, jump and i == 0)
	player.body.move_input = Vector2.ZERO
	for i in 60:
		player.step(1.0 / 60.0, false)
	var p: Vector3 = player.position / WorldData.CELL
	player.free()
	return p


## The one put on a seat (Placed.sit_spot: a stool, solid as high as its seat) sits on its
## top and stays there, and walks off it down onto the floor.
func _test_seat() -> void:
	var w := WorldData.new(6, Vector2i(16, 16))
	for cz in 16:
		for cx in 16:
			w.set_cell(cx, 0, cz, Mat.STONE)
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	var stool := placed.put("tools:stool", Vector3i(5, 1, 5))
	var player = PlayerScript.new()
	player.body.world = w
	player.body.on_ground = true
	player.position = placed.sit_spot(stool, Vector3(5.5, 1.0, 7.5) * WorldData.CELL)
	for i in 30:
		player.step(1.0 / 60.0, false)
	var p: Vector3 = player.position / WorldData.CELL
	_check(is_equal_approx(p.y, 1.5) and is_equal_approx(p.x, 5.5) and is_equal_approx(p.z, 5.5) and not player.body.blocked(player.position),
		"the one put on a stool sits on its top, half a cell up, and stays there: %s" % p)
	player.body.move_input = Vector2(1, 0)
	for i in 60:
		player.step(1.0 / 60.0, false)
	p = player.position / WorldData.CELL
	_check(p.x > 6.5 and is_equal_approx(p.y, 1.0), "and walks off it down onto the floor: %s" % p)
	player.free()


## A bed or a seat in a room two cells high: the one put on it has their head in the ceiling. They stay while nothing pushes
## them, and pushed get off it onto the floor the way they are pushed, or another way where a wall is; never through a
## door beside it. Held there by the ceiling no stick and no jump moved them (the user's report, 2026-12-31).
func _test_off_bed() -> void:
	for id: String in ["tools:grass_mat", "tools:wooden_bed", "tools:iron_bed", "tools:canopy_bed", "tools:tent", "tools:stool"]:
		var w := WorldData.new(8, Vector2i(24, 24))
		for z in 24:
			for x in 24:
				w.set_cell(x, 0, z, Mat.STONE)
				w.set_cell(x, 3, z, Mat.STONE)
		var placed := Placed.new()
		placed.world = w
		placed.read_footprints()
		var bed := placed.put(id, Vector3i(10, 1, 10))
		var body := Body.new()
		body.world = w
		var spot := placed.lying_spot(bed) / WorldData.CELL
		_check(spot.y < 2.0 and body.blocked(spot * WorldData.CELL), "%s: no room to stand on it: %s" % [id, spot])
		_check(_push(body, spot, Vector2.ZERO, 0.5) == spot, "%s: the one lying there stays" % id)
		for way: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(0.7, 0.7), Vector2(0.0, 0.3)]:
			var p := _push(body, spot, way, 1.0)
			_check(is_equal_approx(p.y, 1.0) and Vector2(p.x - spot.x, p.z - spot.z).normalized().dot(way.normalized()) > 0.99
				and not body.blocked(p * WorldData.CELL), "%s: pushed %s one gets off it that way: %s" % [id, way, p])
		# A wall all along the east side with a shut door in it, and the stick to the door.
		var n := Placed.size_of(id)
		for z in 24:
			for y in [1, 2]:
				if z != 10:
					w.set_cell(10 + n, y, z, Mat.STONE)
		placed.put("tools:door", Vector3i(10 + n, 1, 10), {"turn": 1})
		var q := _push(body, spot, Vector2(1, 0), 1.0)
		_check(is_equal_approx(q.y, 1.0) and q.x < 10.0 + n and not body.blocked(q * WorldData.CELL),
			"%s: by a wall one gets off it on another side, not through the door: %s" % [id, q])
	# A walk by a tap from the bed, to either side of it.
	var g := WalkGame.new()
	g.world = WorldData.new(8, Vector2i(24, 24))
	for z in 24:
		for x in 24:
			g.world.set_cell(x, 0, z, Mat.STONE)
			g.world.set_cell(x, 3, z, Mat.STONE)
	var beds := Placed.new()
	beds.world = g.world
	beds.read_footprints()
	var from := beds.lying_spot(beds.put("tools:wooden_bed", Vector3i(10, 1, 10)))
	var walker := Body.new()
	walker.world = g.world
	for to: float in [5.5, 16.5]:
		var walk := StepWalk.new(g)
		var done := []
		g.player.position = from
		walk.start(Vector3(to, 1.0, 11.5) * WorldData.CELL, 0.6, Vector3i(int(to), 0, 11), func() -> void: done.append("there"), true)
		for i in 1200:
			if not walk.walking():
				break
			walker.move_input = walk.move(1.0 / 60.0)
			g.player.position = walker.step(g.player.position, 1.0 / 60.0, false)
		_check(done == ["there"], "a walk by a tap gets off the bed too: %s" % (g.player.position / WorldData.CELL))
	g.player.free()


## A long step (the server catching up with a game that was away) does not fall through
## a floor of one cell over a cave.
func _test_long_step() -> void:
	var w := WorldData.new(24, Vector2i(8, 8))
	for z in 8:
		for x in 8:
			for y in 2:
				w.set_cell(x, y, z, Mat.STONE)
			w.set_cell(x, 15, z, Mat.STONE)
	var body := Body.new()
	body.world = w
	body.on_ground = true
	var at := body.step(Vector3(4.5, 16.0, 4.5) * WorldData.CELL, 0.5, false)
	_check(is_equal_approx(at.y / WorldData.CELL, 16.0) and body.on_ground,
		"half a second in one step keeps the body on a floor of one cell over a cave")
	body.velocity_y = -Body.MAX_FALL
	body.on_ground = false
	at = body.step(Vector3(4.5, 18.0, 4.5) * WorldData.CELL, 0.5, false)
	_check(is_equal_approx(at.y / WorldData.CELL, 16.0), "a fast fall in a long step lands on that floor")


## The thickest trunk stops a body in the cells round its own, those across its corners
## too, but not two cells off.
func _test_wide_trunk() -> void:
	var species := -1
	for i in Trees.SPECIES.size():
		if species < 0 or Trees.SPECIES[i].girth[0] > Trees.SPECIES[species].girth[0]:
			species = i
	var col := Vector2i(-1, -1)
	for i in 40:
		var c := Vector2i(5 + 2 * (i % 5), 5 + 2 * (i / 5))
		if Growth.trunk_box(species, c, 1).position.x <= -7:
			col = c
			break
	if col.x < 0:
		_check(false, "a tree species with a trunk three cells thick")
		return
	var w := WorldData.new(10, Vector2i(24, 24))
	for z in 24:
		for x in 24:
			w.set_cell(x, 0, z, Mat.STONE)
	for y in range(1, 6):
		w.set_cell(col.x, y, col.y, Mat.LOG)
	w.add_tree(col.x, col.y, species)
	var body := Body.new()
	body.world = w
	var corner := Vector3(col.x - 0.5, 2.0, col.y - 0.5) * WorldData.CELL
	_check(body.blocked(corner), "a body cannot stand inside a thick trunk across its corner")
	_check(not body.blocked(Vector3(col.x - 1.5, 2.0, col.y - 1.5) * WorldData.CELL),
		"a body stands two cells off a thick trunk")


## The trunk of a tree drawn in 3D holds a body's feet TreeLooks.FEET off its bark (WorldData.trunk_look: its look's
## rings, round its axis whichever way the camera looks; Body.trunk_of: turned as the tree stands, grown its own height)
## at the height of the feet or of the head, from its foot up to its crown; its cells stop nothing; a body in it walks
## out of it and goes no deeper; one walking past it slides round it (Body._round_trunk). The stump it leaves holds a
## body off its own rings, and one coming down on it stands on its cut, as high as drawn, grown with the tree.
func _test_round_trunk() -> void:
	var species := -1
	var look := -1
	var thickest := 0.0
	for i in Trees.SPECIES.size():
		var s: Dictionary = Trees.SPECIES[i]
		if s.pictures.is_empty() or s.pictures.get("stumps", []).is_empty():
			continue
		# (Not a great one: no column grows it by itself.)
		for j in mini(s.pictures.looks.size(), Growth.GREAT_SIZE * int(s.pictures.variants)):
			var r := TreeLooks.ring_at(s.pictures.looks[j].rings, 0.0).z
			if r > thickest:
				thickest = r
				species = i
				look = j
	if species < 0:
		_check(false, "a tree species with looks")
		return
	var s: Dictionary = Trees.SPECIES[species]
	# A column of that look whose tree grows taller than its look, turned off the drawing's own frame (and off every
	# eighth: an odd TreeLooks.TURNS-th).
	var col := Vector2i(-1, -1)
	for i in 400:
		var c := Vector2i(31 + 2 * (i % 20), 31 + 2 * (i / 20))
		if Growth.look_index(s, c, 1.0) == look and Growth.own_step(c) > Growth.OWN_LOOK and Growth.turn_of(c) % 2 == 1:
			col = c
			break
	if col.x < 0:
		_check(false, "a column of the thickest look, grown taller, turned")
		return
	var w := WorldData.new(48, Vector2i(col.x + 32, col.y + 32))
	for z in range(col.y - 14, col.y + 15):
		for x in range(col.x - 14, col.x + 15):
			w.set_cell(x, 0, z, Mat.STONE)
	Growth.place(w, col.x, 1, col.y, species, 1.0)
	var tree: Dictionary = s.pictures.looks[look]
	var foot := [0]
	_check(w.trunk_look(col, foot) == tree and foot[0] == 1 and w.trunk_hold(col) == tree.hold,
		"a grown tree holds a body off its look's rings")
	var grown := Growth.own_scale(col)
	var turn := Growth.turn_of(col)
	var trunk := Body.trunk_of(tree, col, 1.0)
	var rings: PackedFloat32Array = trunk[6]
	var mid := Vector2(col.x + 0.5, col.y + 0.5)
	var wrong := 0
	for i in range(0, rings.size(), 4):
		var own := Vector3(tree.rings[i + 1], tree.rings[i + 2], tree.rings[i + 3])
		var at := mid + TreeLooks.to_world(Vector2(own.x, own.y), turn) * grown
		if not is_equal_approx(rings[i], 1.0 + tree.rings[i] * grown) or not is_equal_approx(rings[i + 3], own.z * grown) \
				or Vector2(rings[i + 1], rings[i + 2]).distance_to(at) > 0.0001:
			wrong += 1
	_check(grown > 1.0 and wrong == 0 and trunk[3] == 1.0 + tree.trunk and trunk[5] <= tree.hold + 0.0001,
		"its rings are its look's turned as it stands and grown its own height, up to its cells of log (%d wrong)" % wrong)
	var cell := WorldData.CELL
	var gap: float = TreeLooks.FEET / TreeLooks.TEXELS_CELL
	var body := Body.new()
	body.world = w
	# Feet on the ground: held off the deeper of the rings at the feet and at the head, all round, not by its cells.
	var ring := TreeLooks.ring_at(rings, 1.0)
	var c := Vector2(ring.x, ring.y)
	_check(_ring_wrong(body, rings, c, 1.0, trunk[3], 64, [0.1, 0.3, 0.6, 0.9, 1.2, 1.6, 2.2, 3.0]) == 0,
		"feet are held FEET off the trunk's bark at the feet or the head, no nearer, no farther")
	# Up the trunk (a body on a floor beside it) the rings there hold it.
	var up: float = maxf(1.0, trunk[3] - Body.HEIGHT - 0.5)
	var high := TreeLooks.ring_at(rings, up)
	_check(_ring_wrong(body, rings, Vector2(high.x, high.y), up, trunk[3], 32,
		[0.2, 0.6, 1.0, 1.5, 2.2]) == 0, "up the trunk the rings there hold the feet")
	_check(not body.blocked(Vector3(c.x, trunk[3] + 0.01, c.y) * cell),
		"over its cells of log (in the crown) the trunk holds nothing")
	# A body put in the ring walks out of it and goes no deeper.
	var reach := ring.z + gap
	body.on_ground = true
	var inside := Vector3(c.x, 1.0, c.y + reach * 0.5) * cell
	body.move_input = Vector2(0.0, -1.0)
	var deeper := body.step(inside, 1.0 / 60.0, false)
	_check(deeper.z >= inside.z - 0.0001, "a body in the ring does not go deeper in")
	body.move_input = Vector2(0.0, 1.0)
	var out := inside
	for i in 30:
		out = body.step(out, 1.0 / 60.0, false)
	_check(out.z > inside.z + 0.5 * cell, "a body in the ring walks out of it")
	# Walking east past it, a little into the ring's reach: slid round it, not caught on it.
	var walker := Vector3(c.x - 4.0, 1.0, c.y + reach - 0.15) * cell
	body.move_input = Vector2(1.0, 0.0)
	for i in 90:
		walker = body.step(walker, 1.0 / 60.0, false)
	_check(walker.x > (c.x + 2.0) * cell, "a body walking past the trunk slides round it: %s" % (walker / cell))
	body.move_input = Vector2.ZERO
	# Felled: the stump of its look holds a body off its own rings, grown with the tree, and is stood on from above.
	Felling.fell(w, Vector3i(col.x, 2, col.y), Vector2(1.0, 0.0))
	var stump_i := TreeLooks.stump_of(s.pictures, Growth.stump_look(w, col), Growth.variant_of(col, s.pictures.variants))
	_check(stump_i == look, "the felled tree left the stump of its look")
	var stump: Dictionary = s.pictures.stumps[maxi(stump_i, 0)]
	var st := Body.trunk_of(stump, col, 1.0)
	_check(w.trunk_look(col) == stump and w.trunk_hold(col) == stump.hold and is_equal_approx(st[3], 1.0 + stump.top * grown),
		"the stump holds a body off its rings, its cut as high as drawn, grown with the tree")
	var cut := TreeLooks.ring_at(st[6], 1.0)
	_check(_ring_wrong(body, st[6], Vector2(cut.x, cut.y), 1.0, st[3], 32, [0.1, 0.4, 0.8, 1.2, 1.6, 2.2, 2.8]) == 0,
		"the stump stops a body by its drawn bark, not its square cell")
	var top := Vector3(cut.x, st[3] + 1.0, cut.y) * cell
	body.on_ground = false
	body.velocity_y = 0.0
	for i in 60:
		top = body.step(top, 1.0 / 60.0, false)
	_check(absf(top.y - st[3] * cell) < 0.01 and body.on_ground and body.on_trunk(top),
		"a body come down on the stump stands on its cut as drawn (%s cells): %s" % [st[3], top / cell])
	# A stump lower than a step up is walked up onto; a higher one stops the walker.
	var low: float = st[3] - 1.0
	var walker2 := Vector3(cut.x - 2.5, 1.0, cut.y) * cell
	body.on_ground = true
	body.move_input = Vector2(1.0, 0.0)
	for i in 40:
		walker2 = body.step(walker2, 1.0 / 60.0, false)
	body.move_input = Vector2.ZERO
	if low <= Body.STEP_UP:
		_check(absf(walker2.y - st[3] * cell) < 0.01 or walker2.x > (cut.x + 1.0) * cell,
			"a stump lower than a step is walked up onto")
	else:
		_check(walker2.y < 1.01 * cell, "a stump higher than a step stops the walker: %s" % (walker2 / cell))


## How many of the points round `c` (cells, x and z: `n` ways, at the distances `far`) a body with its feet at height
## `y` is blocked at otherwise than the rings `rings` (Body.trunk_of's, up to `top`) say: within TreeLooks.FEET of the
## deeper of the rings at its feet and at its head (points on that edge not counted).
func _ring_wrong(body: Body, rings: PackedFloat32Array, c: Vector2, y: float, top: float, n: int, far: Array) -> int:
	var gap: float = TreeLooks.FEET / TreeLooks.TEXELS_CELL
	var wrong := 0
	for k in n:
		var d := Vector2.from_angle(TAU * k / n)
		for t: float in far:
			var q := c + d * t
			var depth := INF
			for h: float in [y, y + Body.HEIGHT]:
				var ring := TreeLooks.ring_at(rings, clampf(h, rings[0], top))
				depth = minf(depth, q.distance_to(Vector2(ring.x, ring.y)) / (ring.z + gap))
			if absf(depth - 1.0) < 0.02:
				continue
			if body.blocked(Vector3(q.x, y, q.y) * WorldData.CELL) != (depth < 1.0):
				wrong += 1
	return wrong


## A log and a fallen trunk lying in the woods (Growth.place_piece) hold a body's feet TreeLooks.FEET off their bark
## along the line it lies along as it is drawn in 3D (TreeLooks `axis`, turned as the tree would stand: its whole
## trunk, not only its one log cell, which stops nothing as a cell), not beside it nor past its cut ends; one walks
## round it, and one coming down on it stands on its bark; chopped up, it stops nothing (the user's pick 2Б). A broken
## trunk standing holds a body off its rings as a stump does, not grown.
func _test_piece_holds() -> void:
	var oak := Trees.index("plants:oak")
	if oak < 0 or not Trees.SPECIES[oak].pictures.get("pieces", {}).has("fallen"):
		return
	var pieces: Dictionary = Trees.SPECIES[oak].pictures.pieces
	var cell := WorldData.CELL
	var gap: float = TreeLooks.FEET / TreeLooks.TEXELS_CELL
	for kind: int in [Growth.PIECE_LOG, Growth.PIECE_FALLEN]:
		var what: String = TreeLooks.PIECES[kind]
		var axis: PackedFloat32Array = pieces[what].axis
		if axis.size() < 8:
			_check(false, "the oak's %s lies along an axis" % what)
			continue
		# A column whose piece lies turned across the cells (an odd TreeLooks.TURNS-th: off every eighth).
		var col := Vector2i(31, 31)
		while Growth.turn_of(col) % 2 == 0:
			col.x += 2
		var w := WorldData.new(48, Vector2i(col.x + 32, col.y + 32))
		for z in range(col.y - 16, col.y + 17):
			for x in range(col.x - 16, col.x + 17):
				w.set_cell(x, 0, z, Mat.STONE)
		Growth.place_piece(w, col.x, 1, col.y, oak, kind)
		_check(not w.blocks_part(col.x, 1, col.y, 0.0, 1.0, 0.0, 1.0) and not w.ground_part(col.x, 1, col.y, 0.0, 1.0, 0.0, 1.0),
			"the %s's log cell stops nothing as a cell" % what)
		var turn := Growth.turn_of(col)
		var mid := Vector2(col) + Vector2(0.5, 0.5)
		var world_of := func(own: Vector2) -> Vector3:
			var at := mid + TreeLooks.to_world(own, turn)
			return Vector3(at.x, 1.0, at.y) * cell
		var body := Body.new()
		body.world = w
		# Halfway along each stretch, beside it: stopped within its radius and FEET, not past them.
		var wrong := 0
		var n := axis.size() / 4
		for i in range(1, n):
			var a := Vector2(axis[i * 4 - 4], axis[i * 4 - 2])
			var b := Vector2(axis[i * 4], axis[i * 4 + 2])
			if a.distance_to(b) < 0.25:
				continue
			var m := (a + b) * 0.5
			var side := (b - a).normalized().orthogonal()
			var r := (axis[i * 4 - 1] + axis[i * 4 + 3]) * 0.5
			for way: float in [-1.0, 1.0]:
				if not body.blocked(world_of.call(m + side * way * (r + gap - 0.08))) \
						or body.blocked(world_of.call(m + side * way * (r + gap + 0.08))):
					wrong += 1
		_check(wrong == 0, "the %s stops a body beside its bark along its whole line, not farther (%d wrong)" % [what, wrong])
		# Past its ends, along its line: its bark ends flat where it is cut.
		var first := Vector2(axis[0], axis[2])
		var last := Vector2(axis[n * 4 - 4], axis[n * 4 - 2])
		var way0 := (first - Vector2(axis[4], axis[6])).normalized()
		var way1 := (last - Vector2(axis[n * 4 - 8], axis[n * 4 - 6])).normalized()
		_check(body.blocked(world_of.call(first + way0 * (gap - 0.08))) and body.blocked(world_of.call(last + way1 * (gap - 0.08)))
			and not body.blocked(world_of.call(first + way0 * (gap + 0.08)))
			and not body.blocked(world_of.call(last + way1 * (gap + 0.08))),
			"past the %s's cut ends a body is held FEET off them, no farther" % what)
		# Walking at it from the side: it is walked round, not stepped over (its bark is higher than a step).
		var i_mid := n / 2
		var a0 := Vector2(axis[i_mid * 4 - 4], axis[i_mid * 4 - 2])
		var b0 := Vector2(axis[i_mid * 4], axis[i_mid * 4 + 2])
		var at := (a0 + b0) * 0.5
		var height := (axis[i_mid * 4 - 3] + axis[i_mid * 4 - 1] + axis[i_mid * 4 + 1] + axis[i_mid * 4 + 3]) * 0.5
		var walker: Vector3 = world_of.call(at - (b0 - a0).normalized().orthogonal() * 2.5)
		var to: Vector3 = (world_of.call(at) - walker).normalized()
		body.on_ground = true
		body.move_input = Vector2(to.x, to.z)
		for k in 40:
			walker = body.step(walker, 1.0 / 60.0, false)
		body.move_input = Vector2.ZERO
		if height > Body.STEP_UP:
			_check(walker.y < 1.01 * cell, "a %s higher than a step stops the walker: %s" % [what, walker / cell])
		# Come down on it: it stands on its bark, as high as it lies there.
		var top: Vector3 = world_of.call(at) + Vector3(0.0, 3.0 * cell, 0.0)
		body.on_ground = false
		body.velocity_y = 0.0
		for k in 60:
			top = body.step(top, 1.0 / 60.0, false)
		var lowest := INF
		var highest := -INF
		for k in n:
			lowest = minf(lowest, axis[k * 4 + 1] + axis[k * 4 + 3])
			highest = maxf(highest, axis[k * 4 + 1] + axis[k * 4 + 3])
		_check(body.on_ground and top.y >= (1.0 + lowest - 0.01) * cell and top.y <= (1.0 + highest + 0.01) * cell
			and body.on_trunk(top), "a body come down on the %s stands on its bark: %s cells" % [what, top.y / cell - 1.0])
		Felling.fell(w, Vector3i(col.x, 1, col.y), Vector2(1, 0))
		_check(not body.blocked(world_of.call(m_of(axis))), "chopped up, the %s stops nothing" % what)
	# A broken trunk: its rings, not grown.
	if not pieces.has("broken"):
		return
	var col := Vector2i(33, 33)
	var w := WorldData.new(48, Vector2i(64, 64))
	for z in range(col.y - 8, col.y + 9):
		for x in range(col.x - 8, col.x + 9):
			w.set_cell(x, 0, z, Mat.STONE)
	Growth.place_piece(w, col.x, 1, col.y, oak, Growth.PIECE_BROKEN)
	var broken: Dictionary = pieces.broken
	_check(w.trunk_look(col) == broken and w.drawn_wood(col), "a broken trunk standing holds a body off its rings")
	var t := Body.trunk_of(broken, col, 1.0)
	var foot_ring := TreeLooks.ring_at(t[6], 1.0)
	var body := Body.new()
	body.world = w
	_check(is_equal_approx(t[3], 1.0 + broken.top) and is_equal_approx(foot_ring.z, TreeLooks.ring_at(broken.rings, 0.0).z)
		and _ring_wrong(body, t[6], Vector2(foot_ring.x, foot_ring.y), 1.0, t[3], 32, [0.1, 0.4, 0.8, 1.2, 1.8, 2.4]) == 0,
		"a broken trunk stops a body by its drawn bark, as high as it is broken, not grown")


## The middle of the line `axis` (TreeLooks.axis_of) lies along, in its own frame (x, z).
static func m_of(axis: PackedFloat32Array) -> Vector2:
	var i := (axis.size() / 8) * 4
	return Vector2(axis[i], axis[i + 2])


## A cactus (a plant with `solid` and `pricks`) on the desert's sand stops a body round
## its root where it is drawn, lets out one standing in it, and pricks one who touches it:
## a little health, a push back, the cause on death.
func _test_cactus() -> void:
	var cactus := ""
	for id: String in Plants.SOLID:
		if Plants.SOLID[id].get("pricks", 0.0) > 0.0:
			cactus = id
	if cactus == "":
		_check(false, "a loaded plant that is solid and pricks (plants:cactus)")
		return
	var desert := Biomes.IDS.find("biomes:desert")
	var n := 64
	var w := WorldData.new(8, Vector2i(n, n))
	for z in n:
		for x in n:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.BEACH)
	for ch: WorldData.Chunk in w.chunks.values():
		ch.biome.fill(desert)
	var root := Vector3.INF
	var many := 0
	for z in range(3, n - 3):
		for x in range(3, n - 3):
			var plant := Grass.solid_plant(w, x, 1, z)
			if plant.is_empty():
				continue
			many += 1
			if not root.is_finite():
				root = Vector3(x + plant[1], 2.0, z + plant[2])
	_check(many > 0 and many < n * n / 20, "cacti stand alone and far apart on the desert's sand (%d)" % many)
	if not root.is_finite():
		return
	_check(Grass.solid_plant(w, floori(root.x), 1, floori(root.z))[0] == cactus, "the plant found is the cactus")
	var body := Body.new()
	body.world = w
	_check(body.blocked(root * WorldData.CELL), "a body cannot stand in a cactus")
	_check(body.blocked((root + Vector3(0.0, 1.5, 0.0)) * WorldData.CELL), "nor jump over it: it stands two levels high")
	_check(not body.blocked((root + Vector3(2.0, 0.0, 0.0)) * WorldData.CELL), "a body stands two cells off a cactus")
	# Walking at it from the west stops short of it.
	var at := (root + Vector3(-3.0, 0.0, 0.0)) * WorldData.CELL
	body.on_ground = true
	body.move_input = Vector2(1, 0)
	for i in 60:
		at = body.step(at, 1.0 / 60.0, false)
	var gap := root.x - at.x / WorldData.CELL
	_check(gap > Body.HALF_WIDTH and gap < Body.HALF_WIDTH + 0.5 and body.bumped.is_finite(),
		"walking into a cactus stops by it (%.2f cells off its root)" % gap)
	# One standing in it (it grew there) walks out.
	at = root * WorldData.CELL
	for i in 60:
		at = body.step(at, 1.0 / 60.0, false)
	_check(at.x / WorldData.CELL - root.x > 0.5, "one standing in a cactus walks out of it")
	# Touching it pricks.
	var who := Survivor.new()
	who.world = w
	who.clock = Clock.new()
	who.body = Body.new()
	who.body.world = w
	who.at = (root + Vector3(-Body.HALF_WIDTH - 0.25, 0.0, 0.0)) * WorldData.CELL
	who.update(0.05)
	var lost := Vitals.MAX - who.vitals.health
	_check(lost > 0.0 and lost <= 5.0 and who.vitals.hurt_by == "plant:" + cactus, "touching a cactus pricks a little (%.1f)" % lost)
	_check(who.body.shove.x < 0.0, "and throws the body back from it")
	var after: float = who.vitals.health
	who.update(0.05)
	_check(who.vitals.health > after - 0.5, "it pricks again only after a pause (%.2f, %.2f)" % [after, who.vitals.health])
	who.vitals.health = Vitals.MAX
	who.at = (root + Vector3(-3.0, 0.0, 0.0)) * WorldData.CELL
	who.update(1.0)
	_check(who.vitals.health == Vitals.MAX, "a cactus three cells off does not prick")


## What the parts of _test_ground() share, set as they run.
var gen: TestGround
var w: WorldData
var g: int


## The test world: its grounds are where the plan says, made the same in any order.
func _test_ground() -> void:
	_test_ground_manor()
	_test_ground_plant_garden()
	_test_ground_bush_garden()
	_test_ground_stream()
	_test_ground_camp()
	_test_ground_star_cave()
	_test_ground_relief()
	_test_ground_combinations()
	_test_ground_biome_plots()
	# The parts' state let go, as a local would be (lambdas on signals hold this file).
	gen = null
	w = null


func _test_ground_manor() -> void:
	gen = TestGround.new()
	gen.generate_area(Vector2i(-4, -4), Vector2i(4, 3))
	w = gen.world
	g = gen.ground
	_check(gen.spawn_guess == Vector3i(0, g + 1, 0) and w.get_cell(0, g, 0) == Mat.GRASS
		and w.get_cell(0, g + 1, 0) == Mat.AIR, "the test world starts on the meadow")
	_check(w.surface_y(3, -39) == g - 11 and w.get_cell(-5, g - 4, -39) == Mat.DIRT,
		"the test world has a pit 4 deep and a shaft 12 deep")
	_check(w.get_cell(27, g + 1, -30) == Mat.AIR and w.get_cell(27, g + 3, -30) == Mat.STONE
		and w.get_cell(27, g, -30) == Mat.DIRT and w.get_cell(27, g + 4, -38) == Mat.AIR,
		"the hill of the test world has a tunnel into a hall")
	_check(w.get_cell(-40, g, 20) == Mat.WATER and w.get_cell(-40, g - 1, 20) == Mat.BEACH
		and w.get_cell(-15, g - 4, 20) == Mat.WATER, "the pond goes from wading to swimming")
	_check(w.get_cell(21, g - 3, 0) == Mat.DIRT and w.get_cell(37, g - 3, 0) == Mat.ORE,
		"the material strips are 4 cells deep")
	_check(w.get_cell(50, g + 2, 0) == Mat.index("materials:planks") and w.get_cell(53, g + 1, 3) == Mat.AIR
		and w.get_cell(54, g + 4, 0) == Mat.STONE, "the hut has walls, a door and a roof")
	# The chunks of the area and the ring round it, which is planted for the area's shapes.
	_check(w.trees.size() == gen.plan_trees().filter(func(t: Array) -> bool: return t[0] >= -64 and t[0] < 80 and t[1] >= -64 and t[1] < 64).size(),
		"every tree of the plan grows")


func _test_ground_plant_garden() -> void:
	# The plant garden (east of the field of ears): every species, bush type and ground
	# plant in a walled pen of its own, the ground plant alone in its pen.
	var rows: Array = TestGround.garden_rows()
	var last: Array = rows[rows.size() - 1]
	gen.generate_area(WorldData.chunk_key(TestGround.GARDEN_X, TestGround.GARDEN_Z),
		WorldData.chunk_key(TestGround.GARDEN_EAST, last[2] + last[0] + 1) + Vector2i.ONE)
	var garden := true
	for i in Trees.SPECIES.size():
		var m: Vector2i = TestGround.garden_middle(0, i)
		garden = garden and w.trees.get(m, -1) == i
	var ids: Array = Plants.BY_ID.keys()
	for i in ids.size():
		var m: Vector2i = TestGround.garden_middle(2, i)
		for p in [m, m + Vector2i(1, 1)]:
			var grown: Array = Grass.plants_on(w, p.x, g, p.y)
			garden = garden and not grown.is_empty() and grown.all(func(id: String) -> bool: return id == ids[i])
		garden = garden and w.get_cell(m.x - 2, g + 1, m.y) == Mat.index("materials:brick")
	_check(garden, "the plant garden of the test world has every plant alone in its pen")
	var bushes_penned := true
	for i in Bushes.TYPES.size():
		var m: Vector2i = TestGround.garden_middle(1, i)
		bushes_penned = bushes_penned and w.bushes.get(Vector3i(m.x, g + 1, m.y), -1) == i
	_check(bushes_penned, "every type of bush grows in its pen of the plant garden")
	# No two trees of the garden are closer than a pen.
	var apart := true
	for i in Trees.SPECIES.size() - 1:
		var a: Vector2i = TestGround.garden_middle(0, i)
		var b: Vector2i = TestGround.garden_middle(0, i + 1)
		apart = apart and maxi(absi(a.x - b.x), absi(a.y - b.y)) > TestGround.GARDEN_TREE
	_check(apart, "the trees of the plant garden stand a pen apart")


func _test_ground_bush_garden() -> void:
	# The bush garden lies east, beyond the area above.
	gen.generate_area(Vector2i(3, -1), Vector2i(8, 2))
	# (The manor's bushes lie north, out of these chunks.)
	var stood := {}
	for b: Vector3i in w.bushes:
		stood[Vector2i(b.x, b.z)] = true
	var missing: Array = gen.plan_bushes().filter(func(b: Array) -> bool:
		return not TestGround.MANOR.has_point(Vector2i(b[0], b[1])) and not stood.has(Vector2i(b[0], b[1])))
	_check(missing.is_empty(), "every bush of the plan grows, but %s" % [missing])


func _test_ground_stream() -> void:
	# The stream falls from terrace to terrace into its pool (it lies east of the grove);
	# the field and the grove grow what the plan sets, whatever the noises say.
	gen.generate_area(Vector2i(8, 1), Vector2i(11, 2))
	_check(w.get_cell(145, g + 10, 24) == Mat.WATER and w.get_cell(146, g + 10, 24) == Mat.AIR
		and w.get_cell(146, g + 6, 24) == Mat.WATER and w.get_cell(137, g + 10, 24) == Mat.STONE
		and w.get_cell(174, g, 24) == Mat.WATER, "the stream of the test world comes down in falls")
	_check(Grass.plants_on(w, 110, g, 0).has(Plants.EARS) and Grass.plants_on(w, 105, g, 25).has(Plants.MOSS),
		"the test world has its field of ears and the moss of its grove")
	var grove := {}
	for z in range(14, 38):
		for x in range(100, 132):
			for id in Grass.plants_on(w, x, g, z):
				grove[id] = true
	_check(grove.has(Plants.MUSHROOMS) and grove.has(Plants.GLOW), "the grove has mushrooms and glowing ones")
	gen.generate_area(Vector2i(-5, 3), Vector2i(1, 6))
	gen.generate_area(Vector2i(6, 2), Vector2i(8, 5))


func _test_ground_camp() -> void:
	# The camp: everything of the plan lies on the ground with its chunks, sacks too.
	gen.generate_area(Vector2i(3, -2), Vector2i(6, -1))
	var lying := 0
	var sacks := 0
	for key: Vector2i in w.drops:
		for d: Array in w.drops[key]:
			if gen.CAMP.has_point(Vector2i(floori(d[1].x / WorldData.CELL), floori(d[1].z / WorldData.CELL))):
				lying += 1
				sacks += 1 if d[0] == Items.SACK else 0
	_check(lying == gen.plan_drops().filter(func(d: Array) -> bool: return gen.CAMP.has_point(Vector2i(d[1], d[2]))).size() and sacks >= 10 and gen.plan_things().size() >= 15,
		"the camp of the test world has its things on the ground (%d), sacks (%d) and placed things" % [lying, sacks])
	_check(w.surface_y(TestGround.PEAK.x, TestGround.PEAK.y) == g + TestGround.PEAK_RISE + 1
		and w.peak_snow(g + TestGround.PEAK_RISE + 1, TestGround.PEAK.x, TestGround.PEAK.y) == 1.0, "the mountain of the test world rises into the snow")


func _test_ground_star_cave() -> void:
	# The star cave: hollow round its middle and down to its lower point, open from the
	# top of its mound down through its upper point, walled with brick where the upward
	# tetrahedron bounds it and with stone under the downward one's upper face.
	var star: Vector2i = TestGround.STAR
	var mid: int = gen.star_mid
	var r := int(gen.star_r)
	gen.generate_area(Vector2i((star.x - 26) >> 4, (star.y - 26) >> 4), Vector2i((star.x + 26) >> 4, (star.y + 26) >> 4))
	var open_shaft := true
	for y in range(mid - r, gen.size_y):
		open_shaft = open_shaft and w.get_cell(star.x, y, star.y) == Mat.AIR
	_check(r >= 20 and open_shaft and w.get_cell(star.x, mid - r - 1, star.y) == Mat.STONE,
		"the star cave is as high as the world and hollow from the top of its mound down to its lower point")
	_check(w.surface_y(star.x + 4, star.y) == mid + r - 2 and w.get_cell(star.x - 9, mid, star.y) == Mat.STONE
		and w.get_cell(star.x - 8, mid, star.y) == Mat.AIR and w.get_cell(star.x - 10, mid - 8, star.y) == Mat.DIRT
		and w.get_cell(star.x - 5, mid - 8, star.y) == Mat.AIR and w.get_cell(star.x - 6, mid - 8, star.y) == Mat.STONE,
		"the star cave has its points, walls of dirt and stone and a mound over it")


func _test_ground_relief() -> void:
	# The relief ground: the lone cell of grass rises a cell, the ring's hollow does not,
	# the cliff steps one cell then two; the row of stone is stone.
	var rx: int = TestGround.RELIEF_X
	var rz: int = TestGround.RELIEF_Z
	var plot: int = TestGround.RELIEF_STRIDE
	_check(w.get_cell(rx + 4, g + 1, rz + 4) == Mat.GRASS and w.get_cell(rx + 3, g + 1, rz + 4) == Mat.AIR
		and w.get_cell(rx + 3 * plot + 4, g + 1, rz + 4) == Mat.AIR and w.get_cell(rx + 3 * plot + 2, g + 1, rz + 2) == Mat.GRASS
		and w.get_cell(rx + 7 * plot + 4, g + 1, rz + 4) == Mat.GRASS and w.get_cell(rx + 7 * plot + 7, g + 2, rz + 4) == Mat.GRASS
		and w.get_cell(rx + 4, g + 1, rz + 3 * plot + 4) == Mat.STONE, "the relief ground has its shapes")
	_check(w.slope_mask(rx + plot + 4, g + 1, rz + 3) != WorldData.FULL, "the grass square of the relief ground slopes down at its edge")


func _test_ground_combinations() -> void:
	# The combinations ground: the bands on the meadow, in water and in the snow, a
	# square that slopes where loose and stays whole where the row is sheer, the hollow
	# under the overhang, the tunnel through the mound filled up to the water.
	var cxo: int = TestGround.COMBO_X
	var czo: int = TestGround.COMBO_Z
	var band: int = TestGround.COMBO_BAND
	var st: int = TestGround.RELIEF_STRIDE
	var dry := czo + 2 * band
	var wet := czo + band
	gen.generate_area(Vector2i(-7, (dry >> 4) - 1), Vector2i(-5, ((dry + 9 * st) >> 4) + 1))
	gen.generate_area(Vector2i((cxo + 16 * st) >> 4, dry >> 4), Vector2i((cxo + 18 * st) >> 4, (dry >> 4) + 1))
	gen.generate_area(Vector2i(-7, (wet >> 4) - 1), Vector2i(-3, (wet >> 4) + 1))
	gen.generate_area(Vector2i((cxo + 17 * st) >> 4, wet >> 4), Vector2i(((cxo + 18 * st) >> 4) + 1, (wet >> 4) + 1))
	gen.generate_area(Vector2i(-8, (czo >> 4) - 1), Vector2i(-6, ((czo + 60) >> 4) + 1))
	_check(w.get_cell(cxo + 4, g + 1, dry + 4) == Mat.GRASS and w.get_cell(cxo + 4, g + 1, dry + st + 4) == Mat.DIRT
		and w.get_cell(cxo + 4, g + 1, dry + 5 * st + 4) == Mat.STONE, "the combinations ground has a row for each top")
	_check(w.slope_mask(cxo + st + 4, g + 1, dry + st + 3) != WorldData.FULL
		and w.slope_mask(cxo + st + 4, g + 1, dry + 9 * st + 3) == WorldData.FULL,
		"a square of the combinations ground slopes where loose, stays whole where the row is sheer")
	_check(w.get_cell(cxo + 16 * st + 4, g + 1, dry + 6) == Mat.AIR and w.get_cell(cxo + 16 * st + 4, g + 2, dry + 6) == Mat.AIR
		and w.get_cell(cxo + 16 * st + 4, g + 3, dry + 6) != Mat.AIR and w.surface_y(cxo + 16 * st + 4, dry + 6) == g + 5,
		"the overhang of the combinations ground has a hollow under it")
	_check(w.get_cell(cxo + 4 * st + 4, g, wet + 4) == Mat.WATER and w.get_cell(cxo + 4 * st + 4, g - 2, wet + 4) == Mat.GRASS
		and w.get_cell(cxo + 17 * st + 4, g, wet + 4) == Mat.WATER and w.get_cell(cxo + 17 * st + 4, g + 1, wet + 4) == Mat.AIR
		and w.get_cell(cxo + 17 * st + 4, g + 2, wet + 4) == Mat.GRASS, "the water band of the combinations ground floods its shapes")
	gen.generate_area(Vector2i((cxo + 20 * st) >> 4, dry >> 4), Vector2i(((cxo + 26 * st) >> 4) + 1, (dry >> 4) + 1))
	_check(w.surface_y(cxo + 20 * st + 4, dry + 4) == g + 4 and w.surface_y(cxo + 24 * st + 5, dry + 4) == g + 2
		and w.surface_y(cxo + 24 * st + 7, dry + 4) == g + 3 and w.slope_mask(cxo + 24 * st + 5, g + 1, dry + 4) != WorldData.FULL,
		"the combinations ground has a cone three high and a ramp up two levels a cell each")
	var snowy: int = gen.snow_base
	_check(w.get_cell(cxo + 4, snowy + 1, czo + 4) == Mat.GRASS and w.peak_snow(snowy, cxo + 4, czo + 4) == 1.0
		and w.surface_y(cxo - 3, czo + TestGround.COMBO_RAMP.x) == snowy and w.surface_y(cxo - 10, czo + TestGround.COMBO_RAMP.x) == snowy - 7,
		"the snow band of the combinations ground lies in the snow, a ramp up to it")


func _test_ground_biome_plots() -> void:
	# The biome plots: the forest plot grows the forest's trees as thick as a forest, the
	# steppe's none, the swamp's has pools and a pond running into a bog, every other
	# plot a pool in its corner.
	var forest := Biomes.index("biomes:forest")
	var fo: Vector2i = gen.plot_origin(gen.plot_biomes.find(forest))
	var so: Vector2i = gen.plot_origin(gen.plot_biomes.find(Biomes.index("biomes:steppe")))
	var wo: Vector2i = gen.plot_origin(gen.plot_biomes.find(Biomes.SWAMP))
	# The plots' chunks, however many biomes the mods bring (a row of plots each five).
	var plots_end: Vector2i = gen.plot_origin(gen.plot_biomes.size() - 1) + Vector2i(TestGround.BIOME_PLOT, TestGround.BIOME_PLOT)
	var stride: int = TestGround.BIOME_PLOT + TestGround.BIOME_GAP
	gen.generate_area(WorldData.chunk_key(TestGround.BIOME_X, TestGround.BIOME_Z),
		WorldData.chunk_key(TestGround.BIOME_X + TestGround.BIOME_PER_ROW * stride, plots_end.y) + Vector2i.ONE)
	var in_forest := 0
	var in_steppe := 0
	var of_forest := true
	var side: int = TestGround.BIOME_PLOT
	for t: Vector2i in w.trees:
		if Rect2i(fo, Vector2i(side, side)).has_point(t):
			in_forest += 1
			of_forest = of_forest and Biomes.of(forest).tree_shares.any(func(sh: Array) -> bool: return sh[0] == w.trees[t])
		elif Rect2i(so, Vector2i(side, side)).has_point(t):
			in_steppe += 1
	_check(in_forest >= 8 and of_forest and in_steppe == 0,
		"the forest plot of the test world grows the forest's trees (%d), the steppe's none (%d)" % [in_forest, in_steppe])
	_check(w.is_bog(wo.x + 10, g, wo.y + 19) and w.get_cell(wo.x + 10, g - 1, wo.y + 19) == Mat.BANK and w.murk(wo.x + 10, g, wo.y + 14) == 1
		and w.get_cell(wo.x + 4, g, wo.y + 4) == Mat.WATER and w.murk(wo.x + 4, g, wo.y + 4) == 1 and w.get_cell(wo.x + 8, g - 1, wo.y + 14) == Mat.WATER,
		"the swamp plot has pools and a pond running into a bog, all at one level")
	_check(w.get_cell(fo.x + 17, g, fo.y + 17) == Mat.WATER and w.get_cell(fo.x + 17, g - 1, fo.y + 17) == Mat.BANK
		and w.get_cell(fo.x + 15, g, fo.y + 17) == Mat.GRASS, "a biome plot has a pool in its corner")
	_test_ground_sites(gen)
	var other := TestGround.new()
	var keys: Array[Vector2i] = []
	for cz in range(-4, 3):
		for cx in range(-4, 4):
			keys.append(Vector2i(cx, cz))
	for i in range(keys.size() - 1, -1, -1):
		_ensure_stage(other, keys[i], WorldGen.SHAPED)
	var near := {}
	for t: Vector2i in w.trees:
		if t.x < 80 and t.y >= -64 and t.y < 64:
			near[t] = w.trees[t]
	_check(_same(other.world, w, keys) and other.world.trees == near,
		"the test world is the same made in another order")
	_check(WorldStore.world_dir(TestGround.SEED, {}).ends_with("/test"), "the test world is saved apart")


## The house, the descents and the beach of the test world.
func _test_ground_sites(gen) -> void:
	var w: WorldData = gen.world
	var g: int = gen.ground
	var brick := Mat.index("materials:brick")
	var planks := Mat.index("materials:planks")
	var h: Rect2i = TestGround.HOUSE
	gen.generate_area(WorldData.chunk_key(h.position.x - 1, h.position.y - 1), WorldData.chunk_key(h.end.x, h.end.y) + Vector2i.ONE)
	var door: Vector2i = TestGround.HOUSE_DOOR
	var storey: int = TestGround.HOUSE_STOREY
	_check(w.get_cell(h.position.x, g + 1, -54 + 1) == brick and w.get_cell(h.position.x, g + 2 + storey, -54 + 1) == brick
		and w.get_cell(70, g, -54) == planks and w.get_cell(70, g + storey, -54) == planks
		and w.get_cell(door.x, g + 1, door.y) == Mat.AIR and w.get_cell(door.x, g + 2, door.y) == Mat.AIR
		and w.get_cell(door.x, g + 3, door.y) == Mat.AIR and w.get_cell(door.x + 1, g + 3, door.y) == Mat.AIR
		and w.get_cell(door.x + 2, g + 1, door.y) == brick and w.get_cell(66, g + 2, -49) == Mat.AIR
		and w.get_cell(66, g + 3, -49) == brick
		and w.get_cell(TestGround.HOUSE_STAIRS.x, g + storey, TestGround.HOUSE_STAIRS.y) == Mat.AIR
		and w.get_cell(70, g + 2 * storey, -54) == planks and w.get_cell(70, g + 2 * storey + 5, -54) == planks
		and w.get_cell(70, g + 2 * storey + 5, -56) == Mat.AIR,
		"the house of the test world has walls, two floors, a door, windows, a stair hole and a roof")
	var things: Array = gen.plan_things().filter(func(t: Array) -> bool:
		return h.grow(1).has_point(Vector2i(t[1].x, t[1].z))).map(func(t: Array) -> String: return t[0])
	_check(things.count("tools:window") == TestGround.HOUSE_WINDOWS.size()
		and things.has("tools:door") and things.has("tools:door_2x3") and things.count("tools:window_1x2") == 2
		and things.has("tools:window_3x2") and things.has("tools:fireplace") and things.has("tools:wide_cupboard")
		and things.has("tools:wooden_bed") and things.count("tools:lantern") == 4,
		"the house of the test world has its windows and doors of every size, a fireplace, furniture and lanterns")
	# The manor: its rooms dressed, its stores filled, its gate and its signpost.
	var manor: Array = gen.plan_things().filter(func(t: Array) -> bool:
		return TestGround.MANOR.has_point(Vector2i(t[1].x, t[1].z)))
	var held := manor.filter(func(t: Array) -> bool: return t.size() > 4 and t[4] is Dictionary and not t[4].get("items", []).is_empty())
	var kinds: Array = manor.map(func(t: Array) -> String: return t[0])
	_check(kinds.has("tools:iron_bed") and kinds.has("tools:gate") and kinds.has("tools:brick_stove") and held.size() >= 10,
		"the manor of the test world has its rooms dressed (%d things), its stores filled (%d)" % [manor.size(), held.size()])
	# The stairs of both houses are blocks, walked up past what stands and hangs there.
	var yard: Rect2i = TestGround.MANOR
	gen.generate_area(WorldData.chunk_key(yard.position.x, yard.position.y), WorldData.chunk_key(yard.end.x, yard.end.y) + Vector2i.ONE)
	var placed := _placed(w)
	for t: Array in gen.plan_things():
		if h.has_point(Vector2i(t[1].x, t[1].z)) or yard.has_point(Vector2i(t[1].x, t[1].z)):
			placed.put_plan(t)
	var steps := {}
	for c: Vector3i in w.forms:
		if WorldData.form_kind(w.forms[c]) == WorldData.FORM_STAIRS and (h.has_point(Vector2i(c.x, c.z)) or yard.has_point(Vector2i(c.x, c.z))):
			steps[c] = w.forms[c] >> 2 & 3
	var barred := _unclimbed(w, steps)
	_check(steps.size() == storey + TestGround.MANOR_STOREY and barred.is_empty(),
		"the stairs of the test world's house and manor (%d steps) are walked up: %s" % [steps.size(), barred])
	# The straight descent: the entrance on the meadow's level, ten high, under its
	# mound; a level lower each five cells; the bottom level at its end.
	var d: Vector2 = TestGround.DESCENT
	var x0 := int(d.x) - 1
	var z := int(d.y)
	gen.generate_area(WorldData.chunk_key(x0 - 20, z - 20), WorldData.chunk_key(x0, z + 20) + Vector2i.ONE)
	_check(w.get_cell(x0 - 5, g, z) == Mat.STONE and w.get_cell(x0 - 5, g + 1, z) == Mat.AIR
		and w.get_cell(x0 - 5, g + 10, z) == Mat.AIR and w.get_cell(x0 - 5, g + 11, z) == Mat.GRASS
		and w.get_cell(x0 - 5, g + 1, z - 5) == Mat.AIR and w.get_cell(x0 - 5, g + 1, z - 6) != Mat.AIR
		and w.get_cell(x0 - 12, g - 1, z) == Mat.STONE and w.get_cell(x0 - 12, g, z) == Mat.AIR
		and w.get_cell(x0 - 17, g - 2, z) == Mat.STONE and w.get_cell(x0 - 17, g - 1, z) == Mat.AIR,
		"the straight descent has its entrance and steps of 5 by 1")
	var end := x0 - TestGround.DESCENT_MOUTH - g * TestGround.DESCENT_STEP - 3
	gen.generate_area(WorldData.chunk_key(end - 1, z), WorldData.chunk_key(end + 1, z) + Vector2i.ONE)
	_check(w.get_cell(end, 0, z) == Mat.STONE and w.get_cell(end, 1, z) == Mat.AIR and w.get_cell(end, 10, z) == Mat.AIR
		and w.get_cell(end, 11, z) != Mat.AIR, "the straight descent goes down to the bottom of the world")
	# The beach: dry sand down to the water's line, then deeper to the bottom.
	var b: Vector3i = TestGround.BEACH
	var bz := b.y + b.z / 2
	gen.generate_area(WorldData.chunk_key(b.x - 40, bz), WorldData.chunk_key(b.x, bz) + Vector2i.ONE)
	gen.generate_area(WorldData.chunk_key(b.x - 60, bz), WorldData.chunk_key(b.x - 40, bz) + Vector2i.ONE)
	gen.generate_area(WorldData.chunk_key(b.x - 130, bz), WorldData.chunk_key(b.x - 115, bz) + Vector2i.ONE)
	var sea: int = w.sea_level
	var flat := (g - sea) * TestGround.BEACH_DRY
	_check(w.get_cell(b.x - 2, g, bz) == Mat.BEACH and w.get_cell(b.x - flat, sea, bz) == Mat.BEACH
		and w.get_cell(b.x - flat, sea + 1, bz) == Mat.AIR
		and w.get_cell(b.x - flat - TestGround.BEACH_LEVEL + 1, sea, bz) == Mat.BEACH
		and w.get_cell(b.x - flat - TestGround.BEACH_LEVEL - 1, sea, bz) == Mat.WATER
		and w.get_cell(b.x - flat - TestGround.BEACH_LEVEL - 5, sea - 1, bz) == Mat.WATER
		and w.get_cell(b.x - 126, 1, bz) == Mat.WATER and w.get_cell(b.x - 126, 0, bz) == Mat.BEACH,
		"the beach of the test world runs gently into water as deep as the world")
	var shore := b.x - flat - TestGround.BEACH_LEVEL - 1
	_check(w.sea(shore, sea, bz) and is_equal_approx(w.water_top(sea), 1.0)
		and is_equal_approx(w.water_top(sea - 1), WorldData.WATER_TOP),
		"the beach's water is the sea's and stands flush with the sand at the sea's level")


## Presses jump again and again for 5 s at the bottom of a pit four cells deep and one
## cell wide, walking east; returns the highest the feet got, in cells.
func _climb_pit(air_jumps: bool) -> float:
	var w := WorldData.new(10, Vector2i(16, 16))
	for z in 16:
		for x in 16:
			for y in (1 if x == 5 and z == 5 else 5):
				w.set_cell(x, y, z, Mat.STONE)
	var player = PlayerScript.new()
	player.body.world = w
	player.body.air_jumps = air_jumps
	player.position = Vector3(5.5, 1.0, 5.5) * WorldData.CELL
	player.body.on_ground = true
	player.body.move_input = Vector2(1, 0)
	var top := 0.0
	for i in 300:
		player.step(1.0 / 60.0, i % 20 < 3)
		top = maxf(top, player.position.y / WorldData.CELL)
	player.free()
	return top


## A shaft one cell wide in wild stone, open from level 2 to 4 under a roof at 5, with a
## ledge east of it a level up open to the sky (the user's report, 2026-12-05: stuck in a
## cave). Walled round, its corners got fills that left no room for the body, and a body
## stopped short of the ledge stood under the roof by a hair and bumped its head jumping.
func _test_shaft() -> void:
	var w := WorldData.new(10, Vector2i(16, 16))
	var c: WorldData.Chunk = w.chunks[Vector2i.ZERO]
	c.natural.fill(WorldData.WILD)
	for z in 16:
		for x in 16:
			var open := []
			if x == 5 and z == 5:
				open = [2, 3, 4]
			elif x >= 6 and z == 5:
				open = range(3, 10)
			for y in 10:
				if y < 8 and not y in open:
					c.cells[(y * 16 + z) * 16 + x] = Mat.STONE
	w.rebuild_columns()
	_check(w.corner_fills(5, 2, 5) == 0 and w.corner_fills(5, 3, 5) == 0,
		"a shaft one cell wide gets no filled corners")
	var body := Body.new()
	body.world = w
	var p := Vector3(5.5, 2.0, 5.5) * WorldData.CELL
	body.on_ground = true
	body.move_input = Vector2(1, 0)
	for i in 120:
		p = body.step(p, 1.0 / 60.0, i % 40 < 3)
	p /= WorldData.CELL
	_check(p.x > 7.0 and is_equal_approx(p.y, 3.0), "a body jumps out of a narrow shaft onto the ledge beside: %s" % [p])
	w = WorldData.new(6, Vector2i(16, 16))
	for z in 16:
		for x in 16:
			for y in (3 if x < 5 else 1):
				w.set_cell(x, y, z, Mat.STONE)
	body = Body.new()
	body.world = w
	body.on_ground = true
	body.move_input = Vector2(-1, 0)
	p = Vector3(5.55, 1.0, 5.5) * WorldData.CELL
	for i in 10:
		p = body.step(p, 1.0 / 60.0, false)
	_check(absf(p.x / WorldData.CELL - 5.0 - Body.HALF_WIDTH) < 0.01, "a body walking into a wall stops at it, not a step short: %s" % [p / WorldData.CELL])
	# A trench a cell wide under a low roof, the body a hair in its wall: no room over the wall nor a quarter of a cell aside.
	w = WorldData.new(6, Vector2i(16, 16))
	for z in 16:
		for x in 16:
			for y in 6:
				if x != 5 or y < 2 or y > 3:
					w.set_cell(x, y, z, Mat.STONE)
	body = Body.new()
	body.world = w
	p = _push(body, Vector3(5.41, 2.0, 7.4), Vector2.ZERO, 0.1)
	_check(not body._collides(p) and is_equal_approx(p.x, 5.5), "a body caught in the wall of a low trench is put in its middle: %s" % p)


## People do not walk through each other (Body.parting): two in one place step apart each
## their own way, one walking into another standing is held off them, and none is pushed
## into a wall.
func _test_people() -> void:
	var w := WorldData.new(8, Vector2i(8, 8))
	for z in 8:
		for x in 8:
			w.set_cell(x, 0, z, Mat.STONE)
	w.set_cell(5, 1, 4, Mat.STONE)
	var cell := WorldData.CELL
	var a := Body.new()
	a.world = w
	a.on_ground = true
	var b := Body.new()
	b.world = w
	b.on_ground = true
	var pa := Vector3(3.5, 1.0, 4.5) * cell
	var pb := pa
	for i in 60:
		var na := Body.parting(pa, [[pb, 2]], 1.0 / 60.0)
		var nb := Body.parting(pb, [[pa, 1]], 1.0 / 60.0)
		a.nudge += na
		b.nudge += nb
		pa = a.step(pa, 1.0 / 60.0, false)
		pb = b.step(pb, 1.0 / 60.0, false)
	var apart := Vector2(pa.x - pb.x, pa.z - pb.z).length() / cell
	_check(apart >= 2.0 * Body.PERSON_RADIUS - 0.05, "two in one place step apart (%.2f cells)" % apart)
	var c := Body.new()
	c.world = w
	c.on_ground = true
	var stands := Vector3(3.5, 1.0, 2.5) * cell
	var at := Vector3(1.5, 1.0, 2.5) * cell
	c.move_input = Vector2.RIGHT
	for i in 60:
		c.nudge += Body.parting(at, [[stands, 7]], 1.0 / 60.0)
		at = c.step(at, 1.0 / 60.0, false)
	_check(at.x < stands.x - 0.2 * cell, "walking into one standing does not pass through them")
	var d := Body.new()
	d.world = w
	d.on_ground = true
	at = Vector3(4.5, 1.0, 4.5) * cell
	for i in 60:
		d.nudge += Body.parting(at, [[Vector3(4.2, 1.0, 4.5) * cell, 3]], 1.0 / 60.0)
		at = d.step(at, 1.0 / 60.0, false)
	_check(at.x / cell <= 5.0 - Body.HALF_WIDTH + 0.01, "nobody is pushed into a wall")
	_check(Body.parting(at, [[at + Vector3(0.0, 2.0 * cell, 0.0), 3]], 0.1) == Vector2.ZERO,
		"one over the head is not stood in")


## Snowdrifts hold the body up while the snow lies: it lands on their tops and walks up
## over them; with no snow it walks through. An edit near them makes their mounds stale,
## the old grid serving till the new one is made.
func _test_drifts() -> void:
	var w := WorldData.new(12, Vector2i(80, 80))
	var ground := 7
	for z in 80:
		for x in 80:
			for y in ground:
				w.set_cell(x, y, z, Mat.DIRT)
	for c in w.chunks.values():
		c.final = true
	var at := Vector3(40.5, ground, 40.5)
	_check(Drifts.top_at(w, at.x, at.z, 1.0) == Vector2.INF, "no drifts before a body needs them")
	for i in 200:
		Drifts.prepare(w, at)
		w.drift_state.next = 0
	_check(w.drift_state.grids.keys() == [Vector2i(2, 2)] and w.drift_state.mounds.size() == 9 and not w.drift_state.mounds.has(Vector2i(0, 0)),
		"the grid of the chunk the body is in is made from the mounds round it; those of a chunk on the edge of the world made are not")
	# The drawing takes the same mounds band by band once the bodies' are made: all of
	# them, not only the first band's (the user's report: a drift walked on, not drawn).
	var drawn := PackedFloat32Array()
	for b in Drifts.BANDS:
		drawn.append_array(Drifts.shared_band(w, Vector2i(2, 2), b)[1])
	_check(drawn == Drifts.build(w, 32, 32)[1] and not drawn.is_empty(),
		"the drawing's bands of a chunk whose mounds are made are all its mounds")
	# The highest sample of the middle chunk.
	var g: PackedFloat32Array = w.drift_state.grids[Vector2i(2, 2)]
	var best := -1
	for j in range(0, g.size(), Drifts.STRIDE):
		if not is_nan(g[j]) and (best < 0 or g[j + 1] > g[best + 1]):
			best = j
	_check(best >= 0 and g[best + 1] > 0.2 and is_equal_approx(g[best], ground), "drifts lie on the level ground (%s)" % [g[best + 1] if best >= 0 else -1.0])
	if best < 0:
		return
	var k := best / Drifts.STRIDE
	var spot := Vector3(32 + (k % Drifts.SIDE + 0.5) / Drifts.SAMPLES, ground, 32 + (k / Drifts.SIDE + 0.5) / Drifts.SAMPLES)
	var top := Drifts.top_at(w, spot.x, spot.z, 1.0)
	var b := Body.new()
	b.world = w
	b.clock = Clock.new()
	b.clock.snow = 1.0
	var p := (spot + Vector3(0.0, 2.0, 0.0)) * WorldData.CELL
	for i in 120:
		p = b.step(p, 1.0 / 60.0, false)
	_check(b.on_ground and absf(p.y / WorldData.CELL - top.y) < 0.02, "a body falling onto a drift lands on its top (%.3f, %.3f)" % [p.y / WorldData.CELL, top.y])
	_check(b.standing(p), "it stands there")
	# Half melted, it is half as high.
	b.clock.snow = 0.55
	var half := Drifts.top_at(w, spot.x, spot.z, Drifts.size_for(0.55))
	for i in 60:
		p = b.step(p, 1.0 / 60.0, false)
	_check(absf(p.y / WorldData.CELL - half.y) < 0.02 and half.y < top.y, "as the snow melts the drift sinks under it (%.3f, %.3f)" % [p.y / WorldData.CELL, half.y])
	# Walked toward from the side, the body goes up over it, never into it.
	b.clock.snow = 1.0
	p = Vector3(spot.x - 4.0, ground, spot.z) * WorldData.CELL
	b.velocity_y = 0.0
	b.on_ground = true
	b.move_input = Vector2(1, 0)
	var highest := 0.0
	var inside := false
	for i in 240:
		p = b.step(p, 1.0 / 60.0, false)
		var q := p / WorldData.CELL
		var d := Drifts.top_at(w, q.x, q.z, 1.0)
		if d != Vector2.INF and q.y < d.y - 0.05:
			inside = true
		highest = maxf(highest, q.y)
	_check(highest > ground + 0.2 and not inside and p.x / WorldData.CELL > spot.x + 1.0,
		"walking into a drift the body goes up over it (%.2f) and on" % highest)
	# With no snow the body walks through where the drift was.
	b.clock.snow = 0.0
	p = (spot + Vector3(0.0, 0.0, 0.0)) * WorldData.CELL
	b.move_input = Vector2.ZERO
	for i in 30:
		p = b.step(p, 1.0 / 60.0, false)
	_check(absf(p.y / WorldData.CELL - ground) < 0.01, "with no snow there is no drift")
	# Digging beside the drifts marks their mounds stale; the old grid still serves.
	w.set_cell(34, ground - 1, 34, Mat.AIR)
	_check(w.drift_state.stale.has(Vector2i(2, 2)) and Drifts.top_at(w, spot.x, spot.z, 1.0) == top,
		"an edit marks the drifts round it stale, the old ones serving till they are made again")
	# The block dug from under a drift takes it along at once: a body on it hung over the hole till the new grid was made,
	# for seconds at rest (the user's report, 2026-12-23: stuck in the middle block, the one dug last).
	b.clock.snow = 1.0
	var over := Vector3i(floori(spot.x), ground - 1, floori(spot.z))
	var stood := _push(b, Vector3(over) + Vector3(0.5, 2.0, 0.5), Vector2.ZERO, 1.0)
	w.set_cell(over.x, over.y, over.z, Mat.AIR)
	var fell := _push(b, stood, Vector2.ZERO, 0.5)
	_check(stood.y > ground + 0.1 and is_equal_approx(fell.y, ground - 1.0),
		"the block under a drift dug, the body on it falls (%.2f, then %.2f)" % [stood.y, fell.y])
	w.remove_chunk(Vector2i(2, 2))
	_check(not w.drift_state.grids.has(Vector2i(2, 2)) and not w.drift_state.mounds.has(Vector2i(2, 2)),
		"a chunk forgotten takes its drifts along")


## The playtest's walk through everything (Body.noclip, Cheats «noclip»): at the walking pace whatever the water, over
## the pool on its surface, up onto the high bank a swimmer cannot climb, over a wall and down behind it, never held
## (blocked) nor falling; land not made yet stops it.
func _test_noclip() -> void:
	var w := _pool_world()
	for z in 6:
		for y in range(6, 9):
			w.set_cell(12, y, z, Mat.STONE)
	var body := Body.new()
	body.world = w
	body.noclip = true
	body.speed_scale = 2.0
	var at := Vector3(10.5, 6.0, 2.5) * WorldData.CELL
	_check(not body.blocked(Vector3(12.5, 6.0, 2.5) * WorldData.CELL) and is_equal_approx(body.speed_at(at), Body.SPEED * 2.0)
		and is_equal_approx(body.speed_at(Vector3(6.5, 3.0, 2.5) * WorldData.CELL), Body.SPEED * 2.0),
		"nothing holds the walk through everything, and the water does not slow it")
	body.speed_scale = 1.0
	body.move_input = Vector2(-1, 0)
	var on_water := false
	var dry := true
	for i in 90:
		at = body.step(at, 1.0 / 60.0, false)
		var q: Vector3 = at / WorldData.CELL
		on_water = on_water or q.x > 4.5 and q.x < 7.5 and is_equal_approx(q.y, 4.5)
		dry = dry and body.on_ground and not body.swimming and body.water_depth == 0.0
	var p: Vector3 = at / WorldData.CELL
	_check(on_water and dry and p.x < 1.5 and is_equal_approx(p.y, 7.0),
		"over the pool on its surface, never in it, and up onto the high bank: %s" % p)
	at = Vector3(10.5, 6.0, 2.5) * WorldData.CELL
	body.move_input = Vector2(1, 0)
	var top := 0.0
	for i in 30:
		at = body.step(at, 1.0 / 60.0, false)
		top = maxf(top, at.y / WorldData.CELL)
	p = at / WorldData.CELL
	_check(is_equal_approx(top, 9.0) and p.x > 13.5 and is_equal_approx(p.y, 6.0), "over the wall and down behind it: %s, top %.1f" % [p, top])
	for i in 120:
		at = body.step(at, 1.0 / 60.0, false)
	p = at / WorldData.CELL
	_check(p.x > 15.0 and p.x + Body.HALF_WIDTH < 16.0, "land not made yet stops it: %s" % p)


## The way round a wall and up a step, with straight lines over the columns where the body walks across (TapWalk): looked
## for a step a frame, as on a phone out of time, it comes out the same as all at once. The whole of it in one frame
## stopped a phone for 0.1 s (2026-12-23).
func _test_way_in_steps() -> void:
	var g := WalkGame.new()
	g.world = WorldData.new(24, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			g.world.set_cell(x, 0, z, Mat.STONE)
			g.world.set_cell(x, 1, z, Mat.STONE)
			# A wall across but for its south end, and a step up all along the east.
			if x == 20 and z < 24 or x >= 34:
				g.world.set_cell(x, 2, z, Mat.STONE)
			if x == 20 and z < 24:
				g.world.set_cell(x, 3, z, Mat.STONE)
	g.player.position = Vector3(10.5, 2.0, 20.5) * WorldData.CELL
	var goal := Vector3(38.5, 3.0, 18.5) * WorldData.CELL
	var ways := []
	for walk: TapWalk in [TapWalk.new(g), StepWalk.new(g)]:
		walk.start(goal, 0.6, Vector3i(38, 2, 18), Callable(), true)
		var frames := 0
		while (not walk._search.is_empty() or walk._straight < walk._way.size() - 1) and frames < 5000:
			walk.move(0.0)
			frames += 1
		_check(walk.walking() and walk._way.size() > 2 and walk._way.size() < 20,
			"a way round the wall of a few straight lines: %s" % [walk._way])
		ways.append(walk._way.duplicate())
		if walk is StepWalk:
			_check(walk.most == 1 and frames > 100, "a step of a line at a time: %d at most, %d frames" % [walk.most, frames])
			var probe := Body.new()
			probe.world = g.world
			var at: Vector3 = walk._way[0]
			for to: Vector3 in walk._way:
				for i in 20:
					var q := at.lerp(to, i / 20.0)
					q.y = maxf(at.y, to.y) + TapWalk.STEP_UP * WorldData.CELL
					_check(not probe.blocked(q), "the body walks along its lines: %s to %s" % [at, to])
				at = to
	_check(ways[0] == ways[1], "the same way as all at once: %s and %s" % [ways[0], ways[1]])
	g.player.free()


## The body walks on toward the goal while the way is looked for (a slow phone takes a second over it) and stands at a wall by
## then: it goes round it as the way does. Set out from the point of the way nearest it, it pushed at the wall, whose other
## side the way led to, looked for the way three times and gave up (2026-12-25).
func _test_way_from_a_wall() -> void:
	var g := WalkGame.new()
	g.world = WorldData.new(24, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			g.world.set_cell(x, 0, z, Mat.STONE)
			g.world.set_cell(x, 1, z, Mat.STONE)
			if x == 20 and z > 13 and z < 23:
				g.world.set_cell(x, 2, z, Mat.STONE)
				g.world.set_cell(x, 3, z, Mat.STONE)
	var body := Body.new()
	body.world = g.world
	for from: float in [14.5, 19.1]:
		var walk := StepWalk.new(g)
		var done := []
		g.player.position = Vector3(from, 2.0, 18.5) * WorldData.CELL
		walk.start(Vector3(22.5, 2.0, 18.5) * WorldData.CELL, 0.6, Vector3i(22, 1, 18), func() -> void: done.append("there"), true)
		var met := 0.0
		var frames := 0
		while walk.walking() and frames < 3000:
			body.move_input = walk.move(1.0 / 60.0)
			g.player.position = body.step(g.player.position, 1.0 / 60.0, false)
			if not walk._search.is_empty():
				met = maxf(met, g.player.position.x / WorldData.CELL)
			frames += 1
		_check(met > 19.0, "the body came to the wall before the way was known: %.2f" % met)
		_check(done == ["there"] and walk._tries == 0, "and goes round it at once: %s, looked for %d times, %d frames, at %s" % [done, walk._tries + 1, frames,
			g.player.position / WorldData.CELL])
	g.player.free()


## A walk up to what is not stood on (TapWalk.walk_up): it ends beside the wall, and does there what it came for; with deep
## water between it goes as near as the shore and says so there. While the way is looked for the body goes no farther than
## the straight line is known to be open: it walked off the ledge toward the goal.
func _test_walk_up() -> void:
	var g := WalkGame.new()
	g.world = WorldData.new(24, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			var lake := x >= 22 and x < 30
			g.world.set_cell(x, 0, z, Mat.STONE)
			for y in range(1, 4):
				g.world.set_cell(x, y, z, Mat.WATER if lake else Mat.STONE)
			if x == 16 or x == 40:
				g.world.set_cell(x, 4, z, Mat.STONE)
				g.world.set_cell(x, 5, z, Mat.STONE)
	var done := []
	for wall: int in [16, 40]:
		g.player.position = Vector3(8.5, 4.0, 20.5) * WorldData.CELL
		if wall == 40:
			g.player.position.x = 18.5 * WorldData.CELL
		var walk := MarkerWalk.new(g)
		done.clear()
		var goal := Vector3(wall + 0.5, 5.5, 20.5) * WorldData.CELL
		walk.walk_up(goal, Vector3i(wall, 5, 20), func(p: Vector3) -> bool: return absf(p.x - goal.x) <= 2.0 * WorldData.CELL,
			func() -> void: done.append("there"), func() -> void: done.append("near"))
		var frames := 0
		while walk.walking() and frames < 3000:
			var dir := walk.move(1.0 / 60.0)
			g.player.position += Vector3(dir.x, 0.0, dir.y) * 3.0 / 60.0
			frames += 1
		var x: float = g.player.position.x / WorldData.CELL
		if wall == 16:
			_check(done == ["there"] and x > 14.0 and x < 15.5, "the walk ends beside the wall: %s at %.2f" % [done, x])
		else:
			_check(done == ["near"] and x > 20.5 and x < 22.0, "deep water stops it at the shore: %s at %.2f" % [done, x])
	# A gorge deeper than one drops into, the way not known yet: straight on only to its edge.
	for x in range(12, 15):
		for z in 48:
			for y in range(0, 4):
				g.world.set_cell(x, y, z, Mat.AIR)
	g.player.position = Vector3(8.5, 4.0, 20.5) * WorldData.CELL
	var walk := MarkerWalk.new(g)
	walk.walk_up(Vector3(16.5, 5.5, 20.5) * WorldData.CELL, Vector3i(16, 5, 20), func(_p: Vector3) -> bool: return false, Callable(),
		func() -> void: done.append("edge"))
	var most := 0.0
	for i in 600:
		if not walk.walking():
			break
		var dir := walk.move(1.0 / 60.0)
		g.player.position += Vector3(dir.x, 0.0, dir.y) * 3.0 / 60.0
		most = maxf(most, g.player.position.x / WorldData.CELL)
	_check(most > 10.5 and most < 12.0 and done[-1] == "edge", "the body stops at the edge of a gorge: %.2f, %s" % [most, done])
	g.player.free()
