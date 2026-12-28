extends RefCounted
## The contact shadow the things set down throw on the floor round them and under them (VoxelShade.floor_of), multiplied into
## what is drawn there: one mesh a chunk (FloorShadeMesh), over every cell of floor that has any of it. Where the shades of
## two things meet the deeper one stays: a row of chests has one even strip before it. Owned by Props, which says when a thing
## is drawn or gone (`changed`); a chunk is laid anew a frame.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const VoxelShade := preload("res://src/client/view/models/voxel_shade.gd")
const FloorShadeMesh := preload("res://src/client/view/light/floor_shade_mesh.gd")

const CHUNK := WorldData.CHUNK
## How far (cells) from a changed cell the shape of the ground may change with it (WorldData.shapes).
const SLOPES := 2

## The things are asked through it (`game.props`).
var game
## Chunk -> its mesh's node, null where things throw a shade but on no floor.
var _nodes := {}
## Chunks to be laid anew.
var _stale := {}
## The first frame of play has gone by (`update`).
var _begun := false


func _init(g) -> void:
	game = g


## Thing `e` was put up, changed its look or is gone: the chunks it throws a shade in are laid anew. Those not drawn wait for
## `on_shown`: things are known all over the world, their land only round the player.
func changed(e: Dictionary) -> void:
	var size: int = game.placed.size_of(e.item)
	for x: int in [e.cell.x - 1, e.cell.x + size]:
		for z: int in [e.cell.z - 1, e.cell.z + size]:
			on_shown(WorldData.chunk_key(x, z))


## Chunk `key` is drawn from now on (ChunkStreamer.chunk_shown): so is the shade on it.
func on_shown(key: Vector2i) -> void:
	if game.chunks.is_shown(key):
		_stale[key] = true


## Chunk `key` is drawn no more (ChunkStreamer.chunk_freed).
func on_freed(key: Vector2i) -> void:
	_stale.erase(key)
	_take_up(key)


## The ground changed at `cell`: a floor may have come or gone there or beside it, where the land now slopes down to it.
func on_cell_changed(cell: Vector3i) -> void:
	for x: int in [cell.x - SLOPES, cell.x + SLOPES]:
		for z: int in [cell.z - SLOPES, cell.z + SLOPES]:
			var key := WorldData.chunk_key(x, z)
			if _nodes.has(key):
				_stale[key] = true


## Each frame of play: a chunk that has any things laid anew; in the first, behind the loading screen yet, all of them.
func update() -> void:
	for key: Vector2i in _stale.keys():
		_stale.erase(key)
		if _lay(key) and _begun:
			return
	_begun = true


## The boxes fitted to the views the camera shows now (Props.refit_boxes).
func refit() -> void:
	for node: MeshInstance3D in _nodes.values():
		if node != null:
			game.props.fit(node)


func _take_up(key: Vector2i) -> void:
	if _nodes.get(key) != null:
		_nodes[key].queue_free()
	_nodes.erase(key)


## Lays the shade over chunk `key` anew; whether any thing throws one there.
func _lay(key: Vector2i) -> bool:
	_take_up(key)
	var lo := key * CHUNK
	var cells := cells_of(lo, lo + Vector2i.ONE * (CHUNK - 1))
	if cells.is_empty():
		return false
	_nodes[key] = null
	game.world.refresh_shapes()
	var wild := _keep_floors(cells, game.world.chunk_at(lo.x, lo.y))
	if not cells.is_empty():
		var node := FloorShadeMesh.piece(cells, wild)
		game.props.fit(node)
		game.world_root.add_child(node)
		_nodes[key] = node
	return true


## The shade of the things drawn now over the columns `lo` to `hi`: cell -> its planes (VoxelShade.floor_of).
func cells_of(lo: Vector2i, hi: Vector2i) -> Dictionary:
	var out := {}
	for e: Dictionary in game.placed.near(lo - Vector2i.ONE, hi + Vector2i.ONE):
		var tiles: Dictionary = game.props.shade_of(e)
		for t: Vector2i in tiles:
			var c := Vector3i(e.cell.x + t.x, e.cell.y, e.cell.z + t.y)
			if c.x < lo.x or c.x > hi.x or c.z < lo.y or c.z > hi.y:
				continue
			var had: Variant = out.get(c)
			if had == null:
				out[c] = tiles[t]
				continue
			var both := PackedInt64Array()
			both.resize(VoxelShade.STEPS)
			for k in VoxelShade.STEPS:
				both[k] = had[k] | tiles[t][k]
			out[c] = both
	return out


## Takes out of `cells`, all of them in `chunk`, those without a flat whole floor under them or with more than air in them;
## the ones left on natural ground come back.
func _keep_floors(cells: Dictionary, chunk: WorldData.Chunk) -> Dictionary:
	var wild := {}
	for c: Vector3i in cells.keys():
		if chunk == null or c.y < 1 or c.y >= game.world.size_y:
			cells.erase(c)
			continue
		var i := (c.y << WorldData.LAYER_SHIFT) | ((c.z & WorldData.MASK) << WorldData.SHIFT) | (c.x & WorldData.MASK)
		var under := i - (1 << WorldData.LAYER_SHIFT)
		var m := chunk.cells[i]
		if not Mat.is_solid(chunk.cells[under]) or chunk.shapes[under] != 0 or Mat.is_solid(m) or m == Mat.WATER:
			cells.erase(c)
		elif chunk.natural[under] & WorldData.WILD != 0:
			wild[c] = true
	return wild
