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
##
## What lies on the ground takes the same faces, merged or for the heat (`lying`): Props lays those of all the things of
## a chunk into one mesh (`mesh_of`).

const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const MeshBuffers := preload("res://src/client/world/mesh_buffers.gd")
const TableLock := preload("res://src/shared/content/table_lock.gd")
const VoxelContour := preload("res://src/client/view/models/voxel_contour.gd")
const VoxelShade := preload("res://src/client/view/models/voxel_shade.gd")

## Model -> its merged mesh, its caster, its unmerged mesh.
var _merged := {}
var _casters := {}
var _whole := {}
## Model -> the shade it throws on the floor it stands on (VoxelShade.floor_of).
var _floors := {}
## Model -> its faces for a thing lying (`lying`), and those for the heat; [model, eighths of a turn, hot] -> their UV2s
## for one lying turned (`lying_turned`).
var _lying := {}
var _lying_hot := {}
var _turned := {}
## The triangles of a mesh's faces by their corners, for as many faces as one had yet (`mesh_of`).
var _corners := PackedInt32Array()
## The models whose faces a worker lays out: model -> Making.
var _making := {}
## Whether the things are drawn for the heat now (Props.update follows the shaders' heat).
var hot := false


## The faces of one model for `merged` and `caster`, laid out in a worker thread.
class Making extends RefCounted:
	var model
	var drawn: MeshBuffers
	var cast: MeshBuffers
	var floor_shade := {}
	var id := -1

	func _init(m) -> void:
		model = m

	func run() -> void:
		drawn = model.merged_faces()
		cast = model.merged_faces(true)
		if model.creases == VoxelShade.STANDS:
			floor_shade = VoxelShade.floor_of(model)


## The mesh things of model `model` are drawn with now.
func of(model) -> Mesh:
	return whole(model) if hot else merged(model)


func merged(model) -> Mesh:
	if not _merged.has(model):
		_merged[model] = mesh_of(_lying[model]) if _lying.has(model) else model.build_merged_mesh()
	return _merged[model]


## Model `model`'s caster of the sun's shadow: every open face merged, colour aside.
func caster(model) -> Mesh:
	if not _casters.has(model):
		_casters[model] = model.build_merged_mesh(true)
	return _casters[model]


## The contact shadow model `model` throws on the floor it stands on, by cells (VoxelShade.floor_of).
func floor_of(model) -> Dictionary:
	if not _floors.has(model):
		_floors[model] = VoxelShade.floor_of(model)
	return _floors[model]


func whole(model) -> Mesh:
	if not _whole.has(model):
		_whole[model] = mesh_of(_lying_hot[model]) if _lying_hot.has(model) else model.build_mesh(null, VoxelContour.EACH)
	return _whole[model]


## The faces of `model` as a thing lying on the ground is drawn with now, to be laid into one mesh with others'
## (`mesh_of`): [vertices, normals, UVs, UV2s, colours], four corners a face as MeshBuffers.quad lays them.
func lying(model) -> Array:
	var made := _lying_hot if hot else _lying
	if not made.has(model):
		made[model] = parts_of(model.whole_faces(null, VoxelContour.EACH) if hot else model.merged_faces())
	return made[model]


## The UV2s of `lying` for a thing turned `eighths` of a turn (VoxelContour.turned).
func lying_turned(model, eighths: int) -> PackedVector2Array:
	var key := [model, eighths, hot]
	if not _turned.has(key):
		_turned[key] = VoxelContour.turned(lying(model)[3], eighths)
	return _turned[key]


## The faces of `buf` as `lying` gives them.
static func parts_of(buf: MeshBuffers) -> Array:
	return [buf.verts, buf.normals, buf.uvs, buf.uv2s, buf.colors]


## The mesh of the faces `parts` (as `lying` gives them, many things' one after another): four corners a face and the
## triangles by their numbers. The sixty branches a storm leaves are 80 thousand vertices so, of faces unmerged and six
## corners a face they were 143 thousand (2026-12-22).
func mesh_of(parts: Array) -> ArrayMesh:
	var faces: int = parts[0].size() / 4
	var known := _corners.size() / 6
	if known < faces:
		known = nearest_po2(maxi(faces, 512))
		var i := _corners.size()
		_corners.resize(known * 6)
		for face in range(i / 6, known):
			var c := face * 4
			_corners[i] = c
			_corners[i + 1] = c + 1
			_corners[i + 2] = c + 2
			_corners[i + 3] = c
			_corners[i + 4] = c + 2
			_corners[i + 5] = c + 3
			i += 6
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = parts[0]
	surface[Mesh.ARRAY_NORMAL] = parts[1]
	surface[Mesh.ARRAY_TEX_UV] = parts[2]
	surface[Mesh.ARRAY_TEX_UV2] = parts[3]
	surface[Mesh.ARRAY_COLOR] = parts[4]
	surface[Mesh.ARRAY_INDEX] = _corners.slice(0, faces * 6)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	return mesh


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
	for part: Callable in [of] + ([caster] if casts else []) + ([floor_of] if model.creases == VoxelShade.STANDS else []):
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
	if model.creases == VoxelShade.STANDS:
		_floors[model] = m.floor_shade
	return true


## Model `model` is drawn no more: what was made for it goes with it.
func forget(model) -> void:
	if _making.has(model):
		WorkerThreadPool.wait_for_task_completion(_making[model].id)
		_making.erase(model)
	for made: Dictionary in [_merged, _casters, _whole, _floors, _lying, _lying_hot]:
		made.erase(model)


## The models read anew (Props.remodel): every mesh made again when asked for.
func clear() -> void:
	recontour()
	_casters = {}
	_floors = {}


## The contour switched (VoxelContour.on, Props.recontour): the meshes drawn are made again when asked for; the casters
## have none of it.
func recontour() -> void:
	for m: Making in _making.values():
		WorkerThreadPool.wait_for_task_completion(m.id)
	_making = {}
	_merged = {}
	_whole = {}
	_lying = {}
	_lying_hot = {}
	_turned = {}
