extends RefCounted
## The contact shadow on the floor round the things of a chunk (FloorShade) as it is drawn: a mesh of a quad for every cell that
## has any of it, multiplied into the ground by floor_shade.gdshader. The corners of a quad carry the cell's 8 x 8 texels as
## numbers, so there is no picture to keep and nothing for the ground's own shader to do.

const WorldData := preload("res://src/shared/world/world_data.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const VoxelShade := preload("res://src/client/view/models/voxel_shade.gd")
const FloorShader := preload("res://shaders/floor_shade.gdshader")

const CELL := WorldData.CELL
const TEXELS := 8
## As floor_shade.gdshader.
const WILD_UV := 16
## How many of `_corners` are kept.
const CORNERS_KEPT := 4096

## What the meshes are drawn with, one for all.
static var _material: ShaderMaterial
## The corners of the quads made lately, by their planes (`_corners_of`): a chunk laid anew has nearly all of them already.
static var _corners := {}


## The shades `cells` (those of `wild` on natural ground, mesh_of) as they are drawn: on the layer of the unlit, casting nothing.
static func piece(cells: Dictionary, wild := {}) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh_of(cells, wild)
	node.material_override = _look()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.layers = PixelView.LAYER_UNLIT
	return node


## A cell of it, for what builds its shader before anything is set down (ShaderWarmup).
static func sample() -> MeshInstance3D:
	var planes := PackedInt64Array()
	planes.resize(VoxelShade.STEPS)
	planes.fill(-1)
	return piece({Vector3i.ZERO: planes})


## The mesh of the shades `cells`: a quad a cell on its floor, its texels in UV (WILD_UV more along x on the natural ground of
## the cells `wild`, where the snow of the heights lies all year), their steps in CUSTOM0 and CUSTOM1 (`rows_of`).
static func mesh_of(cells: Dictionary, wild := {}) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var first := PackedFloat32Array()
	var second := PackedFloat32Array()
	var index := PackedInt32Array()
	for c: Vector3i in cells:
		var rows := _corners_of(cells[c])
		first.append_array(rows[0])
		second.append_array(rows[1])
		var at := Vector3(c) * CELL
		var i := verts.size()
		verts.append(at)
		verts.append(at + Vector3(CELL, 0.0, 0.0))
		verts.append(at + Vector3(CELL, 0.0, CELL))
		verts.append(at + Vector3(0.0, 0.0, CELL))
		var u := WILD_UV if wild.has(c) else 0
		uvs.append(Vector2(u, 0))
		uvs.append(Vector2(u + TEXELS, 0))
		uvs.append(Vector2(u + TEXELS, TEXELS))
		uvs.append(Vector2(u, TEXELS))
		index.append(i)
		index.append(i + 1)
		index.append(i + 2)
		index.append(i)
		index.append(i + 2)
		index.append(i + 3)
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = verts
	surface[Mesh.ARRAY_TEX_UV] = uvs
	surface[Mesh.ARRAY_CUSTOM0] = first
	surface[Mesh.ARRAY_CUSTOM1] = second
	surface[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface, [], {},
		Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	return mesh


## CUSTOM0 and CUSTOM1 of a quad whose cell has the planes `planes`: its rows, the same at each of its four corners.
static func _corners_of(planes: PackedInt64Array) -> Array:
	var had: Variant = _corners.get(planes)
	if had == null:
		var near := rows_of(planes)
		var far := near.slice(4)
		near.resize(4)
		for twice in 2:
			near.append_array(near)
			far.append_array(far)
		had = [near, far]
		if _corners.size() >= CORNERS_KEPT:
			_corners.clear()
		_corners[planes] = had
	return had


## The steps of planes `planes` (VoxelShade.floor_of) as eight numbers, one a row of texels: the 1s of its eight steps in the
## low byte, the 2s in the next, the 4s in the third (floor_shade.gdshader reads them).
static func rows_of(planes: PackedInt64Array) -> PackedFloat32Array:
	# Deeper than k steps for each k: the bits of the step itself.
	var ones := planes[0] & ~planes[1] | planes[2] & ~planes[3] | planes[4] & ~planes[5] | planes[6]
	var twos := planes[1] & ~planes[3] | planes[5]
	var fours := planes[3]
	var out := PackedFloat32Array()
	for z in TEXELS:
		var by := z * 8
		out.append((ones >> by) & 255 | ((twos >> by) & 255) << 8 | ((fours >> by) & 255) << 16)
	return out


static func _look() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = FloorShader
		# Before all else that is seen through: it lies on the ground.
		_material.render_priority = -2
	return _material
