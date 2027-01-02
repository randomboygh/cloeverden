extends "res://src/client/world/streamer_order.gd"
## The chunk streamer's nodes (see chunk_streamer.gd): the nodes a chunk is drawn with,
## their meshes, plants and lights applied, their culling boxes fitted to the view, the
## edge haze, and the queue that paints chunks into the roof map and the minimap.

## World units the shaders may move what a chunk draws past its mesh (leaves and grass
## swaying, ice raised): the margin of its culling box (see PixelView.sheared_box).
const SWAY := 1.0
## The parts of a chunk's meshes, in the order of chunk_nodes' arrays.
const PARTS := ["solid", "water", "grass", "clumps", "shadows", "bushes", "drifts"]

## Counts the changes of chunk_nodes (a chunk built or let go), so the haze knows when the
## set is the same (EdgeHaze.update).
var nodes_changes := 0
## One cap over the cut per chunk (see update_caps): nodes, the level each was built
## for, and the chunks within reach of the player, nearest first.
var cap_nodes := {}
var cap_levels := {}
## The caps built lately, by chunk and then by level (at most CAP_KEPT levels a chunk):
## a cut that comes back to a level (the player stepping in and out behind a big
## object) shows its caps at once instead of building them again chunk by chunk, which
## left holes flickering over the cut. A chunk's go when it is meshed again or freed.
var cap_cache := {}
## The level every chunk in range has its cap built for, -1 while some are still to
## build: update_caps does nothing more until a chunk or the cut changes.
var _caps_ready := -1
## The haze over the edge of what is built (the «Туман на краю» setting), null when off.
var haze: EdgeHaze
var haze_on := false
## Chunks just made whose columns the roof map (part 0) and the minimap (part 1, its new
## crowns only: 2) still have to take, and whose trees are still to be drawn in 3D (3: or
## again, refresh_trees), one a frame, nearest to the player first (see _next_paint):
## Vector3i(key.x, key.y, part).
var paint_queue: Array[Vector3i] = []
## Time spent in the budgeted loops (chunk steps, caps, and the session's generation
## given to run_jobs), for tests/frame_test.gd to tell it from what a frame does
## outside a budget.
var budget_us := 0
## Painting into the roof map and the minimap goes at once while a chunk is built whole
## (see build_chunk), else one a frame (see paint_queue).
var _whole := false
## Whether chunks are built with their snowdrifts (REND-101): only while snow lies or
## falls (_drifts_wanted), as they show only on a cover of snow; a chunk built without
## them is in `_no_drifts`, and when snow comes they are built a band a paint (item.z 4,
## _paint_drifts), nearest the player first, the bands done so far in `_drift_work`
## ([next band, count, buffer]). Snow lays a cover deep enough to show them in a couple
## of game minutes at the most, a chunk's bands take 4 frames.
var drifts_on := true
## Every plant's own shadow (the «realistic» shadows, Settings `shadows_all`): the bushes and the leaf clumps cast
## theirs into the sun's map, each by a shadows-only twin (_caster_twin), from «высокое».
var shadows_all := false
## The tall grass's and the ears' own shadows in the fires', the torch's and the lamps' maps (their twins on
## PixelView.LAYER_PLANT_CASTER), from «очень высокое» only (user 2026-12-11: on «высокое» the torch's shadow redrawn
## with every blade near cost a third of its draw calls).
var grass_shadows := false
var _no_drifts := {}
var _drift_work := {}
## A chunk's 3D trees are drawn a step of VOLUME_STEP_US a paint (REND-103: a chunk of a
## thick wood took 3-9 ms on a PC in one call), then their meshes made at the next one:
## the jobs begun by chunk (TreeVolumes.PairJob). A chunk asked to be drawn again starts over.
const VOLUME_STEP_US := 1500
var _volume_jobs := {}


## A chunk reached a stage (WorldGen.made): once it is SHAPED its columns are final,
## so the roof map and the minimap take them, at once while a chunk is built whole
## (the loading screen and tools, see build_chunk), else one a frame (see run_jobs).
## The minimap paints a chunk already at PLANTED, a chunk ahead of the meshes, so the
## world is not seen being made at its edge, with its trees (user 2026-11-21: painted
## bare at TERRAIN, two rings at the map's edge had no trees until they were SHAPED);
## the crowns a chunk planted later grows into a painted neighbour are added to it
## (part 2, Minimap.paint_chunk `leaves_only`). A chunk the map already shows (from the
## save, or made again after it was forgotten) is not painted at PLANTED: the crowns of
## its neighbours not planted again would go from the map until it is SHAPED.
func _on_generated(key: Vector2i, stage: int) -> void:
	waiting.clear()
	var parts: Array
	if stage == WorldGen.SHAPED:
		parts = [0, 1]
	elif stage == WorldGen.PLANTED and game.hud != null and game.hud.minimap != null:
		var mm = game.hud.minimap
		if not mm.has_chunk(key):
			parts = [1]
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var n := key + Vector2i(dx, dz)
				if (dx != 0 or dz != 0) and mm.has_chunk(n) and gen.stage_of(n) < WorldGen.SHAPED:
					_queue_paint(Vector3i(n.x, n.y, 2))
	for part: int in parts:
		_queue_paint(Vector3i(key.x, key.y, part))


## Paints `item` at once while a chunk is built whole, else queues it (once).
func _queue_paint(item: Vector3i) -> void:
	if item.z == 3:
		_volume_jobs.erase(Vector2i(item.x, item.y))
	if _whole:
		_paint(item)
	elif not item in paint_queue:
		paint_queue.append(item)


## The queued paint nearest to the player first, so the map fills from the player
## outwards (user 2026-11-21).
func _next_paint() -> Vector3i:
	var home := _player_chunk()
	var best := 0
	var best_d := 1 << 30
	for i in paint_queue.size():
		var it := paint_queue[i]
		var d := maxi(absi(it.x - home.x), absi(it.y - home.y))
		if d < best_d:
			best_d = d
			best = i
	var item := paint_queue[best]
	paint_queue.remove_at(best)
	return item


## Paints chunk (item.x, item.y) into the roof map (item.z 0) or the minimap (1), or
## adds to the minimap the crowns grown into it since it was painted (2); or draws its
## trees in 3D (3, _apply_volumes; again: refresh_trees), or a band of its snowdrifts (4).
func _paint(item: Vector3i) -> void:
	var key := Vector2i(item.x, item.y)
	if not world.has_chunk(key):
		return
	if item.z == 0:
		game.roof.fill_chunk(world, key)
	elif item.z == 3:
		if not _apply_volumes(key, 1 << 30 if _whole else VOLUME_STEP_US):
			paint_queue.append(item)
	elif item.z == 4:
		_paint_drifts(key)
	else:
		painted.emit(world, key, item.z == 2)


## Turns the haze over the edge of what is built on or off («Туман на краю»); it is
## made with the first frame of play.
func set_haze(on: bool) -> void:
	haze_on = on
	if not on and haze != null:
		haze.free_node()
		haze = null


## The fog's material (made with the fog when it is on), null when off: its shader is
## built ahead (ShaderWarmup).
func haze_material() -> ShaderMaterial:
	if not haze_on or game.world_root == null:
		return null
	if haze == null:
		haze = EdgeHaze.new(game)
	return haze.material


## Lays the haze over the chunks on the screen with no ground yet.
func _update_haze() -> void:
	if not haze_on or game.player == null or not game.ready_to_play:
		return
	if haze == null:
		haze = EdgeHaze.new(game)
	var tp := Time.get_ticks_usec()
	haze.update(chunk_nodes, _at(), _screen_half(), game.player.position.y, nodes_changes)
	budget_us += Time.get_ticks_usec() - tp


func _apply_chunk(key: Vector2i, meshes: Array, plants: Dictionary) -> void:
	_chunk_nodes(key)
	_roof_of(key)
	_apply_ground(key, meshes)
	_apply_plants(key, plants)


## The snowdrifts among a chunk's nodes (make_parts): under a parent of their own (Main.drifts_root).
const DRIFTS := 6


## Makes the nodes of chunk `key` if it has none yet.
func _chunk_nodes(key: Vector2i) -> void:
	if not chunk_nodes.has(key):
		var parts := make_parts()
		for i in parts.size():
			if i == DRIFTS:
				game.drifts_root.add_child(parts[i])
			else:
				game.world_root.add_child(parts[i])
		chunk_nodes[key] = parts
		nodes_changes += 1
		# What lies on the ground of a chunk from the save (a beast's body lay there before).
		if world.drops.has(key) and not game.props.drops_shown(key):
			game.props.show_drops(key, false, true)
		chunk_shown.emit(key)


## A chunk's nodes with nothing to draw yet, in no scene.
func make_parts() -> Array:
	var solid := MeshInstance3D.new()
	solid.material_override = game.world_mat
	# A fire's real shadow falls on the ground and the walls alone (PixelView.LAYER_GROUND).
	solid.layers = PixelView.LAYER_GROUND
	var water := MeshInstance3D.new()
	water.material_override = game.water_mat
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tufts := Foliage.multimesh(game.grass_mesh, game.grass_mat, false, true)
	tufts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The player's shadow from a fire lies over the grass too.
	tufts.layers = PixelView.LAYER_GROUND
	var crowns := Foliage.multimesh(game.clump_mesh, game.leaves_mat, true, true)
	crowns.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shade := Foliage.multimesh(game.disc_mesh, game.leaf_shadow_mat, false, true)
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shade.layers = PixelView.LAYER_SUN_CASTER
	var bushes := Foliage.multimesh(game.bush_mesh, game.bush_mat, true, true)
	bushes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var drifts := MeshInstance3D.new()
	drifts.material_override = game.low_mat
	# A fire's or a lamp's real shadow falls on the drifts as on the ground under them (lit by its shadowless twin,
	# a drift showed lit over a tree's shadow on the ground).
	drifts.layers = PixelView.LAYER_GROUND | PixelView.LAYER_DRIFTS
	# The trees drawn in 3D (TreeVolumes) and their shadows, after the parts of PARTS.
	# Its surfaces' own materials (TreeVolumes.build: the crowns', the wood's).
	var volumes := MeshInstance3D.new()
	volumes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	volumes.set_meta("volume", true)
	# Their shadow from the sun and the moon, and from the lights with a real one (the fires, the torch, the lamps)
	# its low part alone (TreeVolumes.LOW_CUT), the same CASTER material.
	var volume_shade := MeshInstance3D.new()
	volume_shade.material_override = game.volume_caster_mat
	volume_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	volume_shade.layers = PixelView.LAYER_SUN_CASTER
	volume_shade.set_meta("volume", true)
	var volume_low := MeshInstance3D.new()
	volume_low.material_override = game.volume_caster_mat
	volume_low.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	volume_low.layers = PixelView.LAYER_TREE_CASTER
	volume_low.set_meta("volume", true)
	_caster_twin(tufts, PixelView.LAYER_PLANT_CASTER)
	_caster_twin(crowns, PixelView.LAYER_SUN_CASTER)
	_caster_twin(bushes, PixelView.LAYER_SUN_CASTER)
	return [solid, water, tufts, crowns, shade, bushes, drifts, volumes, volume_shade, volume_low]


## Gives plant part `n` a twin of the same instances that only casts shadows, on layer `layer`: the grass's
## (LAYER_PLANT_CASTER, shown with grass_shadows) casts only from the fires, the torch and the lamps with a real shadow,
## and only the tall grass's and the ears' (user 2026-12-10: no meadow in its own shade by day; grass.gdshader turns and
## caps a plant to the fire, folds the rest), the crowns' and bushes' (LAYER_SUN_CASTER, shown with shadows_all) only
## from the sun and the moon (from a fire below, a crown threw its shadow upward).
func _caster_twin(n: MultiMeshInstance3D, layer: int) -> void:
	var twin := MultiMeshInstance3D.new()
	twin.name = "Caster"
	twin.multimesh = n.multimesh
	twin.material_override = n.material_override
	twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	twin.layers = layer
	twin.visible = grass_shadows if layer == PixelView.LAYER_PLANT_CASTER else shadows_all
	n.add_child(twin)


## Turns the plants' own sun shadows (shadows_all, `on`) and the grass's in the lights' (grass_shadows, `grass`) on or
## off in every chunk drawn.
func set_shadows_all(on: bool, grass: bool) -> void:
	if on == shadows_all and grass == grass_shadows:
		return
	shadows_all = on
	grass_shadows = grass
	PixelView.plant_casters = PixelView.LAYER_PLANT_CASTER if grass else 0
	for key: Vector2i in chunk_nodes:
		for n: Node in chunk_nodes[key]:
			var twin := n.get_node_or_null(^"Caster") as GeometryInstance3D
			if twin != null:
				twin.visible = grass if twin.layers == PixelView.LAYER_PLANT_CASTER else on


## Shows the ground and the water of chunk `key`.
func _apply_ground(key: Vector2i, meshes: Array) -> void:
	cap_levels.erase(key)
	cap_cache.erase(key)
	_caps_ready = -1
	var nodes: Array = chunk_nodes[key]
	game.perf.mark("mesh")
	nodes[0].mesh = meshes[0]
	nodes[1].mesh = meshes[1]
	_fit_box(nodes[0])
	_fit_box(nodes[1])


## Shows the plants of chunk `key` (grass, crowns, their shadows, bushes, drifts).
func _apply_plants(key: Vector2i, plants: Dictionary) -> void:
	var nodes: Array = chunk_nodes[key]
	for i in range(2, PARTS.size()):
		var part: Array = plants[PARTS[i]]
		if i == DRIFTS:
			nodes[i].mesh = Foliage.Drifts.mesh_of(part[0], part[1])
			continue
		var mm: MultiMesh = nodes[i].multimesh
		mm.instance_count = part[0]
		if part[0] > 0:
			mm.buffer = part[1]
	_drift_work.erase(key)
	if plants.get("no_drifts", false):
		_no_drifts[key] = true
		if drifts_on:
			_queue_paint(Vector3i(key.x, key.y, 4))
	else:
		_no_drifts.erase(key)
	_apply_trees(key)
	for i in range(2, nodes.size()):
		_fit_box(nodes[i])
	glows_found.emit(key, plants.get("glows", PackedVector3Array()))
	# The heaps of fertiliser on its fertilised beds, which change with its plants.
	var props = game.get("props")
	if props != null and (world.fields.has(key) or props.fed_shown(key)):
		props.show_fed(key)


## Whether snow lies or falls, so the chunks need their snowdrifts (see drifts_on);
## always without a clock (tests, tools).
func _drifts_wanted() -> bool:
	var clock = game.get("clock")
	return clock == null or clock.snow > 0.0 or clock.snowing > 0.0


## Turns the snowdrifts on when snow comes: the chunks built without them get them, a
## band a paint (see drifts_on). Once a frame (run_jobs).
func _check_drifts() -> void:
	var on := _drifts_wanted()
	if on and not drifts_on:
		for key: Vector2i in _no_drifts:
			_queue_paint(Vector3i(key.x, key.y, 4))
	drifts_on = on


## The player's chunk when the roof map was last checked (_check_roof).
var _roof_home := Vector2i(1 << 30, 0)


## Fills the roof map anew for the chunks shown whose slot holds another place's columns
## (RoofMap.owns): a chunk kept while the player went SLOTS chunks away and back is
## not made again, so it is not painted on its own. Once the player is in another chunk
## (run_jobs), and when a chunk is shown (_apply_chunk); a paint a frame, nearest first.
func _check_roof() -> void:
	var roof = game.get("roof")
	if roof == null or game.player == null:
		return
	var home := _player_chunk()
	if home == _roof_home:
		return
	_roof_home = home
	for key: Vector2i in chunk_nodes:
		_roof_of(key)


## Queues chunk `key` for the roof map when its slot holds another place's columns (a
## chunk built again where it was kept, as after a respawn at the base far away).
func _roof_of(key: Vector2i) -> void:
	var roof = game.get("roof")
	if roof != null and not roof.owns(key) and world.has_chunk(key):
		_queue_paint(Vector3i(key.x, key.y, 0))


## Builds the next band of chunk `key`'s snowdrifts (Drifts.BANDS), queued again until
## the last, which shows them all.
func _paint_drifts(key: Vector2i) -> void:
	if not _no_drifts.has(key) or not chunk_nodes.has(key):
		return
	var work: Array = _drift_work.get(key, [0, 0, PackedFloat32Array()])
	var band: Array = Foliage.Drifts.build_band(world, key.x * CHUNK, key.y * CHUNK, CHUNK, work[0])
	var buf: PackedFloat32Array = work[2]
	buf.append_array(band[1])
	work = [work[0] + 1, work[1] + band[0], buf]
	if work[0] < Foliage.Drifts.BANDS:
		_drift_work[key] = work
		if not Vector3i(key.x, key.y, 4) in paint_queue:
			paint_queue.append(Vector3i(key.x, key.y, 4))
		return
	_drift_work.erase(key)
	_no_drifts.erase(key)
	var node: MeshInstance3D = chunk_nodes[key][DRIFTS]
	node.mesh = Foliage.Drifts.mesh_of(work[1], work[2])
	_fit_box(node)


## The standing trees of each chunk shown, as TreeVolumes.standing gives them.
var _standing := {}


## Shows the trees of chunk `key` in 3D (TreeVolumes): a step of their own, as the next paint
## (_apply_volumes), their mesh taking some 1–2 ms a chunk of a wood on a PC. A standing tree
## gone to a stump was felled: it falls now (TreeHits.fall).
func _apply_trees(key: Vector2i) -> void:
	var now := TreeVolumes.standing(world, key.x * CHUNK, key.y * CHUNK)
	var had := _standing.has(key)
	var was: Dictionary = _standing.get(key, {})
	for col: Vector2i in was:
		if not now.has(col) and Growth.stump_look(world, col) >= 0:
			tree_felled.emit(col, was[col][0], was[col][1])
	_standing[key] = now
	_queue_paint(Vector3i(key.x, key.y, 3))
	if not had or now.size() == was.size() and now.has_all(was.keys()):
		return
	# A crown that came or went gives its neighbours less or more room (TreeVolumes.limits_at): those of the chunks beside
	# it are drawn again too. A chunk built for the first time has its neighbours' trees planted already (WorldGen.needed).
	var beside := {}
	for cols: Array in [[was, now], [now, was]]:
		for col: Vector2i in cols[0]:
			if not cols[1].has(col):
				for dz in [-CrownRoom.REACH, 0, CrownRoom.REACH]:
					for dx in [-CrownRoom.REACH, 0, CrownRoom.REACH]:
						beside[WorldData.chunk_key(col.x + dx, col.y + dz)] = true
	beside.erase(key)
	for n: Vector2i in beside:
		repaint_trees(n)


## Draws the trees of chunk `key` in 3D (TreeVolumes): lays them for `budget_us`, or
## makes their meshes once all are laid (a step each, see VOLUME_STEP_US); true when done.
func _apply_volumes(key: Vector2i, budget_us := 1 << 30) -> bool:
	if not chunk_nodes.has(key):
		_volume_jobs.erase(key)
		return true
	var job: TreeVolumes.PairJob = _volume_jobs.get(key)
	if job == null:
		job = TreeVolumes.start_pair(world, key.x * CHUNK, key.y * CHUNK)
		_volume_jobs[key] = job
	if job.list < 3:
		if not TreeVolumes.step_pair(job, budget_us) or budget_us < 1 << 30:
			return false
	_volume_jobs.erase(key)
	var nodes: Array = chunk_nodes[key]
	# The trees, and their shadow from their looks' lighter copies (TreeVolumes.build_pair).
	var vol := TreeVolumes.finish_pair(job)
	for i in 3:
		nodes[PARTS.size() + i].mesh = vol[i]
		_fit_box(nodes[PARTS.size() + i])
	trees_drawn.emit(key)
	return true


## Draws the trees of chunk `key` again (a fallen trunk waited for its tree to land: TreeHits).
func repaint_trees(key: Vector2i) -> void:
	if chunk_nodes.has(key):
		_queue_paint(Vector3i(key.x, key.y, 3))


## How far under the picture's bottom a tree may stand whose crown is still on it (world units).
const CROWNS := 6.0


## Whether something of chunk `key` or of its trees is on the picture.
func in_view(key: Vector2i) -> bool:
	return _in_view(key, _at(), _screen_half() + Vector2(0.0, CROWNS))


## A meteor's blow goes over chunk `key` (MeteorView): its trees that went down since the last time fall now, long before the
## chunk itself is built again. True if any did. On the picture the others are drawn without them at once: TreeHits lets only so
## many fall at a time, and one that fell would stand there again till its chunk's turn in the queue comes.
func fell_trees(key: Vector2i) -> bool:
	if not chunk_nodes.has(key) or not _standing.has(key) \
			or TreeVolumes.standing(world, key.x * CHUNK, key.y * CHUNK).size() == _standing[key].size():
		return false
	_apply_trees(key)
	if in_view(key):
		paint_queue.erase(Vector3i(key.x, key.y, 3))
		_apply_volumes(key)
	return true


## How many paints wait (paint_queue): the benchmark lets them end before it times a case.
func paints_left() -> int:
	return paint_queue.size()


## Draws the trees of every chunk shown again (shots), or with `which` only those it
## names (`leaves`: what goes bare, TreeVolumes.changes_with_leaves; `fruit`: a tree picked,
## has_picked_fruit; REND-103): a chunk a paint, nearest the player first (paint_queue,
## item.z 3), not all in one frame.
func refresh_trees(which := "") -> void:
	for key: Vector2i in chunk_nodes:
		if which == "leaves" and not TreeVolumes.changes_with_leaves(world, key.x * CHUNK, key.y * CHUNK):
			continue
		if which == "fruit" and not TreeVolumes.has_picked_fruit(world, key.x * CHUNK, key.y * CHUNK):
			continue
		_queue_paint(Vector3i(key.x, key.y, 3))


## Hands the cells of chunk `key` that cast light (lava, crystals), as mesh job `jm`
## found them, to their lights (Effects.lit), and how far its corners are drawn aside to the map of that.
func _apply_lit(key: Vector2i, jm: ChunkMesher.Job) -> void:
	lights_found.emit(key, jm.glows, jm.glow_mats)
	GroundShift.set_chunk(key, jm.shift)


## The chunks whose culling boxes still hold the views of a turn just ended (refit_boxes
## `gradual`), nearest the player first, fitted again a few a frame (tighten_boxes).
var _loose_boxes: Array[Vector2i] = []
## How long tighten_boxes may take a frame (microseconds; a phone runs it ~10× slower).
const TIGHTEN_BUDGET_US := 300


## Fits the culling boxes of every chunk shown to the views the camera may show next
## (PixelView.box_views), when it turns or tilts. `gradual` when the views only narrow
## (a turn has ended): the boxes held all the views on the way, so they are only loose,
## never too small, and the chunks follow a few a frame, nearest first (tighten_boxes),
## instead of all ~120 at once (~1.6 ms on a PC, REND-13).
func refit_boxes(gradual := false) -> void:
	if gradual:
		var home := _player_chunk()
		_loose_boxes.assign(chunk_nodes.keys())
		_loose_boxes.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			return maxi(absi(a.x - home.x), absi(a.y - home.y)) > maxi(absi(b.x - home.x), absi(b.y - home.y)))
	else:
		_loose_boxes.clear()
		for parts: Array in chunk_nodes.values():
			for n: GeometryInstance3D in parts:
				_refit_box(n)
	for n: GeometryInstance3D in cap_nodes.values():
		_refit_box(n)
	boxes_refit.emit()


## Fits the boxes of the chunks left loose by a gradual refit_boxes, nearest first, for
## up to TIGHTEN_BUDGET_US; a chunk built or freed meanwhile has its own boxes already.
func tighten_boxes() -> void:
	if _loose_boxes.is_empty():
		return
	var t0 := Time.get_ticks_usec()
	while not _loose_boxes.is_empty() and Time.get_ticks_usec() - t0 < TIGHTEN_BUDGET_US:
		var parts: Array = chunk_nodes.get(_loose_boxes.pop_back(), [])
		for n: GeometryInstance3D in parts:
			_refit_box(n)
	budget_us += Time.get_ticks_usec() - t0


## Whether chunks are still waiting for tighten_boxes (tests).
func boxes_loose() -> bool:
	return not _loose_boxes.is_empty()


## Culls a part of a chunk by what it draws, moved north as the shaders draw it, instead
## of a margin of a level's height all round, which kept nearly every chunk loaded drawn
## (636 draw calls against 301 at the spawn by day, 2026-10-21).
func _fit_box(n: GeometryInstance3D) -> void:
	# The mesh's or the multimesh's own box (VisualInstance3D.get_aabb, which leaves
	# custom_aabb out); none when it has nothing to draw.
	var box := n.get_aabb()
	if box.size == Vector3.ZERO:
		_bases.erase(n.get_instance_id())
		return
	if n.has_meta("volume"):
		# The 3D trees' cards reach past their places (TreeVolumes.CARD_ROOM), their shadows from the sun and the moon
		# sink behind their crowns (tree_volume.gdshader CASTER), as far down as the crowns are tall.
		box = box.grow(TreeVolumes.CARD_ROOM)
		if n.layers & PixelView.LAYER_SUN_CASTER != 0:
			box = box.merge(AABB(box.position - Vector3(0.0, box.size.y, 0.0), box.size))
	_bases[n.get_instance_id()] = box
	_set_box(n, PixelView.sheared_box(box, SWAY))
	if n.layers & PixelView.REACHABLE != 0:
		part_fitted.emit(n, box)
		var twin := n.get_node_or_null(^"Caster") as GeometryInstance3D
		if twin != null:
			part_fitted.emit(twin, box)


## The parts of the chunks in the rectangle of the world from `lo` to `hi` (x and z) that a light with a real shadow
## lights or casts from (PixelView.REACHABLE), each with the box of what it draws there: [[GeometryInstance3D, AABB], …].
func standing_in(lo: Vector2, hi: Vector2) -> Array:
	var out := []
	var from := Vector2i((lo / (CHUNK * CELL)).floor())
	var to := Vector2i((hi / (CHUNK * CELL)).floor())
	for z in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var parts: Array = chunk_nodes.get(Vector2i(x, z), []).duplicate()
			if cap_nodes.has(Vector2i(x, z)):
				parts.append(cap_nodes[Vector2i(x, z)])
			for n: GeometryInstance3D in parts:
				var box = _bases.get(n.get_instance_id()) if n.layers & PixelView.REACHABLE != 0 else null
				if box == null:
					continue
				out.append([n, box])
				var twin := n.get_node_or_null(^"Caster") as GeometryInstance3D
				if twin != null:
					out.append([twin, box])
	return out


## The box of what each node draws (by its instance id), as _fit_box found it when it was
## last given its mesh: a new view only shears it again (_refit_box; REND-104, half the
## cost of a turn's start was asking every node for its box again).
var _bases := {}


## Fits node `n`'s culling box to the views of now from its box kept (_bases).
func _refit_box(n: GeometryInstance3D) -> void:
	var box = _bases.get(n.get_instance_id())
	if box != null:
		_set_box(n, PixelView.sheared_box(box, SWAY))


## Node `n`'s culling box, and its shadow twin's (_caster_twin).
func _set_box(n: GeometryInstance3D, box: AABB) -> void:
	n.custom_aabb = box
	var twin := n.get_node_or_null(^"Caster") as GeometryInstance3D
	if twin != null:
		twin.custom_aabb = box


## Forgets the boxes of nodes let go.
func _forget_boxes(nodes: Array) -> void:
	for n: Node in nodes:
		_bases.erase(n.get_instance_id())
