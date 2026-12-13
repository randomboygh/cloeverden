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

## Model -> its merged mesh, its caster, its unmerged mesh.
var _merged := {}
var _casters := {}
var _whole := {}
## Whether the things are drawn for the heat now (Props.update follows the shaders' heat).
var hot := false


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
		_whole[model] = model.build_mesh()
	return _whole[model]


## The models read anew (Props.remodel): every mesh made again when asked for.
func clear() -> void:
	_merged = {}
	_casters = {}
	_whole = {}
