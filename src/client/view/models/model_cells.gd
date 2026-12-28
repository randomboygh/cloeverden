extends RefCounted
## The cells drawn as voxel models in place of their cubes (a material's `models`: the rock
## crystal's druses in a crystal cave): each model read once from its mod's
## `models/<name>.png` (centred, VoxelModel.from_image), its equal faces merged
## (merged_faces) and put in cell units, with the eight ways ChunkMesher lays one down:
## four quarter turns standing on a floor, four hanging upside down from a roof. Built on the
## main thread into MeshFaces.model_cells, which the meshers' workers only read
## (Caches.forget_materials, forget_files). Part of the rock, they have no contour (VoxelContour).

const Content := preload("res://src/shared/content/content.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const MeshFaces := preload("res://src/client/world/mesh_faces.gd")
const MeshBuffers := preload("res://src/client/world/mesh_buffers.gd")
const VoxelContour := preload("res://src/client/view/models/voxel_contour.gd")
const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")

## Voxels a cell (16 a world unit, a cell half of one).
const PER_CELL := 8.0


## The ways prepare made last, and the load of the mods' data (Content.generation) they were made of.
static var _table := {}
static var _made_of := -1


## Fills MeshFaces.model_cells: material -> its models, eight ways each (see `ways`). Made once a load of the mods'
## data: every start of the scene asks for them (Caches.forget_materials).
static func prepare() -> void:
	if _made_of == Content.generation:
		MeshFaces.model_cells = _table
		return
	var table := {}
	for m in range(Mat.TILED, Mat.COUNT):
		var rec: Dictionary = Mat.RECORDS[m]
		var meshes: Array = []
		for name: String in rec.models:
			var img := Content.picture(Content.asset(rec, "models/%s.png" % name))
			if img == null:
				continue
			var model = VoxelModel.from_image(img, true)
			model.glints = true
			model.marks = MeshFaces.ROOM_VOXEL | MeshFaces.LIGHT_VOXEL
			if not model.voxels.is_empty():
				meshes.append_array(ways(model.merged_faces(false, VoxelContour.NONE)))
		# No picture of it can be read: a bundle, as of a thing without one, for the atlas has no tile of it.
		table[m] = meshes if not meshes.is_empty() else ways(VoxelProps.bundle().merged_faces(false, VoxelContour.NONE))
	MeshFaces.model_cells = table
	_table = table
	_made_of = Content.generation


## The eight ways the faces of a centred model (voxels, the floor at 0) are laid into a cell: the
## quarter turns 0..3 standing on its floor, then 4..7 hanging from its roof (turned half round
## the z axis: upside down, the faces' winding kept). Each is [the faces in cell units, the same
## ones for all eight, how they are turned, their UV], for MeshBuffers.append_turned: with the
## faces kept eight times over the druses took 17 MB (2026-12-25). UV is where in the
## cell a vertex lies: x from its middle, and z from there with the height over its floor times 64,
## for the view in layers, which draws a druse whole or leaves it to its cells (world.gdshader).
static func ways(faces: MeshBuffers) -> Array:
	faces.verts = Transform3D(Basis.from_scale(Vector3.ONE / PER_CELL)) * faces.verts
	faces.uvs = PackedVector2Array()
	var out := []
	for hang in 2:
		for turn in 4:
			var basis := Basis(Vector3.UP, turn * PI / 2.0)
			if hang == 1:
				basis = Basis(Vector3.FORWARD, PI) * basis
			var from_middle := Transform3D(basis, Vector3(0.0, hang, 0.0)) * faces.verts
			var uvs := PackedVector2Array()
			uvs.resize(from_middle.size())
			for k in uvs.size():
				var v := from_middle[k]
				uvs[k] = Vector2(v.x, v.z + v.y * 64.0)
			out.append([faces, Transform3D(basis, Vector3(0.5, hang, 0.5)), uvs])
	return out
