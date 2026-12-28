extends "res://src/client/world/streamer_jobs.gd"
## The chunk streamer's edits (see chunk_streamer.gd): a changed cell, a blueprint's holes or
## a regrown cell mark the chunks around for rebuilding, the columns around the change only.

## Where the earth that hides the player was last worked out: Vector3i(x, level, z).
var hidden_at := Vector3i(0, -1000, 0)
## The game day the wear of the built cells was last drawn for (age_built), -1 not yet.
var _wear_day := -1
## The look for chunks with a built cell gone a wear step further between two days:
## {from, to, keys (left to look at), days (of the chunk looked at), at}; empty for none.
var _wear_look := {}
## The days of built cells looked at in a frame for a wear step gone by.
const WEAR_LOOKS := 512


## Queues the chunks a changed cell touches for a rebuild, the chunk of the cell
## first, and tells the roof map and the props.
func on_cell_changed(cell: Vector3i) -> void:
	game.roof.touch(world, cell)
	solid.touch(world, cell)
	# The ground around the player may have risen or gone: look again.
	hidden_at.y = -1000
	touched.emit(world, cell)
	# Slopes and corners look at the neighbours, edges of a top at theirs, and the
	# surface of a slope at the slopes beside it (three columns in all). The chunk of
	# the cell goes first in the queue, then the chunks of the earlier changes not
	# rebuilt yet (the other columns of a felled tree), the neighbours after (see
	# run_jobs): a tree near a chunk's corner goes as soon as its own chunks are drawn,
	# not after the three around too.
	# A cell up in the air (a crown's) changes only the columns beside it, unless its
	# column lost its last leaf or got its first (ChunkMesher.reach).
	_remesh_around(cell)
	cell_changed.emit(cell)


## Much of chunk `key` changed at once (WorldActions.chunk_changed: a wood went down, a crater was struck): it is built again
## whole and painted into the roof map and the minimap anew, instead of column by column.
func on_chunk_changed(key: Vector2i) -> void:
	hidden_at.y = -1000
	for z in CHUNK:
		for x in CHUNK:
			solid.touch(world, Vector3i(key.x * CHUNK + x, 0, key.y * CHUNK + z))
	remesh_chunk(key)
	edited[key] = true
	for part in 2:
		_queue_paint(Vector3i(key.x, key.y, part))


## Draws the cells of `cells` (cell -> true) as air in the build mode though they are
## solid (ChunkMesher.holes): the openings of the doors and windows to be cut into walls
## (PlanThings). The columns round the ones that changed are built again.
func set_holes(cells: Dictionary) -> void:
	if cells == ChunkMesher.holes:
		return
	var changed := {}
	for c: Vector3i in ChunkMesher.holes:
		if not cells.has(c):
			changed[c] = true
	for c: Vector3i in cells:
		if not ChunkMesher.holes.has(c):
			changed[c] = true
	ChunkMesher.holes = cells.duplicate()
	for c: Vector3i in changed:
		_remesh_around(c)


## Whether no cell is drawn cut (set_holes).
func holes_empty() -> bool:
	return ChunkMesher.holes.is_empty()


## Builds the columns round cell `cell` again, its chunk first (see on_cell_changed).
func _remesh_around(cell: Vector3i) -> void:
	var home := WorldData.chunk_key(cell.x, cell.z)
	# Within each chunk only those columns are built again (see run_jobs), if it was kept.
	var around := ChunkMesher.around(world, cell, kept[home][0] if kept.has(home) else null)
	var keys := {}
	var last := WorldData.chunk_key(around.end.x - 1, around.end.y - 1)
	for z in range(WorldData.chunk_key(0, around.position.y).y, last.y + 1):
		for x in range(WorldData.chunk_key(around.position.x, 0).x, last.x + 1):
			keys[Vector2i(x, z)] = true
	# A block put where water may have been: the plants that grow near water look
	# farther than the columns round it (see wet_rects).
	var m := world.get_cell(cell.x, cell.y, cell.z)
	var wet := m != Mat.AIR and m != Mat.WATER and m != Mat.LEAVES and m != Mat.LOG
	for key: Vector2i in keys:
		if chunk_nodes.has(key):
			var part := around.intersection(Rect2i(key * CHUNK, Vector2i(CHUNK, CHUNK)))
			dirty_rects[key] = dirty_rects[key].merge(part) if dirty_rects.has(key) else part
			if wet:
				wet_rects[key] = true
	if job != null and keys.has(job.key):
		if job.edit:
			# The chunk being rebuilt for an edit changed again: the job goes on and
			# shows the earlier edit, and the chunk is rebuilt once more after it. Were
			# it started over, digging faster than a rebuild takes (a phone) would
			# never show the ground changing.
			keys[job.key] = true
		else:
			# A chunk being streamed: start it over as an edit (one built only to keep
			# its jobs is built whole for the edit).
			_drop_job()
	if stashed != null and keys.has(stashed.key):
		_unstash(stashed.key)
	var queue := {}
	if chunk_nodes.has(home):
		queue[home] = true
		edited[home] = true
	for key in dirty_chunks:
		if edited.has(key):
			queue[key] = true
	for key in keys:
		if chunk_nodes.has(key):
			queue[key] = true
	for key in dirty_chunks:
		queue[key] = true
	dirty_chunks = queue


## Draws the grass of cell `cell` again (cut short, a plant picked or crushed): only the
## column of the cell, its chunk first in the queue as an edit (see on_cell_changed), so
## the plant is gone within a frame or two, not after the chunk is rebuilt whole.
## A stone top whose moss was picked also redraws the four tops beside it, which may be
## in the chunks beside: their ragged edge of moss towards it goes (ChunkMesher
## _picked_around). Kept, it drew a grid of moss lines between the tops picked one by one.
func regrow_cell(cell: Vector3i) -> void:
	var key := WorldData.chunk_key(cell.x, cell.z)
	if not chunk_nodes.has(key):
		return
	var parts := {key: Rect2i(cell.x, cell.z, 1, 1)}
	if world.get_cell(cell.x, cell.y, cell.z) == Mat.STONE:
		for o: Vector2i in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
			var k := WorldData.chunk_key(cell.x + o.x, cell.z + o.y)
			if chunk_nodes.has(k):
				var one := Rect2i(cell.x + o.x, cell.z + o.y, 1, 1)
				parts[k] = parts[k].merge(one) if parts.has(k) else one
	var queue := {}
	for k: Vector2i in parts:
		if job != null and job.key == k and not job.edit:
			_drop_job()
		_unstash(k)
		var part: Rect2i = parts[k]
		dirty_rects[k] = dirty_rects[k].merge(part) if dirty_rects.has(k) else part
		edited[k] = true
		queue[k] = true
	for k in dirty_chunks:
		queue[k] = true
	dirty_chunks = queue


## Builds the mesh of chunk `key` again, by itself: what is drawn on it changed (the
## berries of a bush) but no cell did.
func remesh_chunk(key: Vector2i) -> void:
	if not chunk_nodes.has(key):
		return
	if job != null and job.key == key and not job.edit:
		_drop_job()
	_unstash(key)
	if kept.has(key):
		# A trunk a storm laid there came with the chunk sent again: it shades the ground of those beside too.
		for col: Vector2i in world.tree_chunks.get(key, {}):
			if not kept[key][0].lying.has(col) and ChunkMesher.WoodShade.lying_rect(world, col).has_area():
				_remesh_around(Vector3i(col.x, 0, col.y))
	dirty_chunks[key] = true
	dirty_rects[key] = Rect2i(key * CHUNK, Vector2i(CHUNK, CHUNK))
	wet_rects.erase(key)


## The outlines of the ground are drawn by step `step` of the setting (GroundShift.STRENGTHS). Turned on, every chunk
## drawn is built again, the nearest first: level ground built without them lies in long rows, which cannot bend.
func set_outlines(step: int) -> void:
	if not GroundShift.set_strength(step) or chunk_nodes.is_empty():
		return
	if job != null and not job.edit:
		_drop_job()
	if stashed != null:
		_unstash(stashed.key)
	var home := _player_chunk() if game.player != null else kept_home
	var keys := chunk_nodes.keys()
	keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - home).length_squared() < (b - home).length_squared())
	for key: Vector2i in keys:
		remesh_chunk(key)


## The game day is `day`: the client's copy of the world over a socket keeps it for the cells
## set from now on (WorldData.build_day; over the loop the session sets it), and once a day the
## chunks a built cell of which went a wear step further (WorldData.wear_step) are drawn again,
## WEAR_LOOKS cells a frame.
func age_built(day: int) -> void:
	if world == null:
		return
	if game.host == null:
		world.build_day = day
	if _wear_day < 0:
		_wear_day = day
		return
	if _wear_look.is_empty():
		if day == _wear_day:
			return
		var keys: Array[Vector2i] = []
		for key: Vector2i in world.built:
			if chunk_nodes.has(key):
				keys.append(key)
		_wear_look = {"from": _wear_day, "to": day, "keys": keys, "days": PackedInt32Array(), "at": 0, "key": Vector2i.ZERO}
		_wear_day = day
	var look := _wear_look
	var left := WEAR_LOOKS
	while left > 0:
		var days: PackedInt32Array = look.days
		if look.at >= days.size():
			if look.keys.is_empty():
				_wear_look = {}
				return
			look.key = look.keys.pop_back()
			look.days = PackedInt32Array(world.built.get(look.key, {}).values())
			look.at = 0
			continue
		var stop := mini(look.at + left, days.size())
		left -= stop - look.at
		for i in range(look.at, stop):
			if WorldData.wear_step_of(days[i], look.from) != WorldData.wear_step_of(days[i], look.to):
				remesh_chunk(look.key)
				stop = days.size()
				break
		look.at = stop
