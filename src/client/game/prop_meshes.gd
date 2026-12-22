extends RefCounted
## The meshes of the placed things' models (Props), one of each per model, however many
## things stand with it (optimization row 16, DRAW-6B: a town of 1,447 things has 126
## models): the model with its equal faces merged (VoxelModel.build_merged_mesh, DRAW-6A),
## the shape alone for the sun's shadow (DRAW-6C), and the unmerged mesh for the heat.
##
## In the heat over sand and the sea (AirEffects, the shaders' heat_ground) the world shader
## sways a thing's corners each by its own row of the picture, so a merged face would lean
## as one where the voxels' faces waver row by row: while it is hot, things are drawn with
## the unmerged mesh and cast with it (`hot`), the picture as before row 16.
##
## A thing that comes with its land while playing is asked for ahead (`ready`): its two meshes take a phone some 30 ms,
## so where the game has threads (TableLock.threads) a worker lays out their faces, and the main one only makes the
## meshes of them; in the browser they are made one a frame.

const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const MeshBuffers := preload("res://src/client/world/mesh_buffers.gd")
const TableLock := preload("res://src/shared/content/table_lock.gd")
const VoxelContour := preload("res://src/client/view/voxel_contour.gd")

## Model -> its merged mesh, its caster, its unmerged mesh.
var _merged := {}
var _casters := {}
var _whole := {}
## The models whose faces a worker lays out: model -> Making.
var _making := {}
## Whether the things are drawn for the heat now (Props.update follows the shaders' heat).
var hot := false


## The faces of one model for `merged` and `caster`, laid out in a worker thread.
class Making extends RefCounted:
	var model
	var drawn: MeshBuffers
	var cast: MeshBuffers
	var id := -1

	func _init(m) -> void:
		model = m

	func run() -> void:
		drawn = model.merged_faces()
		cast = model.merged_faces(true)


## The mesh things of model `model` are drawn with now.
func of(model) -> Mesh:
	return whole(model) if hot else merged(model)


func merged(model) -> Mesh:
	if not _merged.has(model):
		_merged[model] = model.build_merged_mesh()
	return _merged[model]


## Model `model`'s caster of the sun's shadow: every open face merged, colour aside.
func caster(model) -> Mesh:
	if not _casters.has(model):
		_casters[model] = model.build_merged_mesh(true)
	return _casters[model]


func whole(model) -> Mesh:
	if not _whole.has(model):
		_whole[model] = model.build_mesh(null, VoxelContour.EACH)
	return _whole[model]


## Whether what a thing of model `model` is drawn with (`of`, and with `casts` its `caster`) is made by now, a part of it
## made meanwhile: asked again each frame till true. `till` is when the frame's time for it is over (usec, -1 no end).
func ready(model, casts: bool, till: int) -> bool:
	if not hot and till >= 0 and TableLock.threads():
		if _merged.has(model) and (_casters.has(model) or not casts):
			return true
		if not _making.has(model):
			# Made on first use, by one thread.
			ChunkMesher.face_table()
			var m := Making.new(model)
			m.id = WorkerThreadPool.add_task(m.run, false, "a thing's meshes")
			_making[model] = m
			return false
		return WorkerThreadPool.is_task_completed(_making[model].id) and _take(model)
	for part: Callable in [of, caster] if casts else [of]:
		if till >= 0 and Time.get_ticks_usec() > till:
			return false
		part.call(model)
	return true


## Makes the meshes of the faces the worker laid out for model `model`.
func _take(model) -> bool:
	var m: Making = _making[model]
	WorkerThreadPool.wait_for_task_completion(m.id)
	_making.erase(model)
	_merged[model] = m.drawn.to_mesh()
	_casters[model] = m.cast.to_mesh()
	return true


## The models read anew (Props.remodel): every mesh made again when asked for.
func clear() -> void:
	recontour()
	_casters = {}


## The contour switched (VoxelContour.on, Props.recontour): the meshes drawn are made again when asked for; the casters
## have none of it.
func recontour() -> void:
	for m: Making in _making.values():
		WorkerThreadPool.wait_for_task_completion(m.id)
	_making = {}
	_merged = {}
	_whole = {}
