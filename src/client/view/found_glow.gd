extends Node3D
## The line round the storages the search in the bag found (ChestMarks, backlog 2у item 6), drawn by found_line.gdshader
## over the contour every thing has.

const LineShader := preload("res://shaders/found_line.gdshader")
const PixelView := preload("res://src/client/view/pixel_view.gd")
const VoxelContour := preload("res://src/client/view/voxel_contour.gd")
const MeshBuffers := preload("res://src/client/world/mesh_buffers.gd")

## The twins by the storage's cell: [its MeshInstance3D, the model].
var _twins := {}
var _meshes := {}
var _material := ShaderMaterial.new()
## The same for a storage that something hides from the eye: drawn through it, paler.
var _hidden := ShaderMaterial.new()
## PROTOTYPE: how it looks.
var look := {"color": Color("#ffd76a"), "inner": 1.0, "outer": 2.0, "fall": 1.0}


func _init() -> void:
	for m: ShaderMaterial in [_material, _hidden]:
		m.shader = LineShader
		# Over the cursor's frame.
		m.render_priority = 2
	_hidden.set_shader_parameter(&"through", 24.0)


## The mesh of the line round `model`: the strips of its contour, and at each end where the outline may turn a corner the
## half of the corner that is the strip's.
func _mesh_of(model) -> Mesh:
	if not _meshes.has(model):
		var was: bool = VoxelContour.on
		VoxelContour.on = true
		var strips := MeshBuffers.new()
		VoxelContour.add(model, strips)
		VoxelContour.on = was
		var buf := MeshBuffers.new()
		for i in range(0, strips.verts.size(), 4):
			var n: Vector3 = strips.normals[i]
			var word: Vector2 = strips.uv2s[i]
			var p := []
			var uv := []
			for k in 4:
				p.append(strips.verts[i + k])
				uv.append(strips.uvs[i + k])
			buf.quad(p, n, uv, Color(0, 0, 0, 1), word)
			# The two ends: the corners at the edge are 0 and 1, the outer ones 3 and 2.
			for k in 2:
				if uv[k].y != 0.0:
					buf.tri([p[k], p[k], p[k]], n, [uv[k], uv[3 - k], uv[3 - k]], Color(0, 1, 0, 1), word,
						[Color(0, 1, 0, 1), Color(0, 1, 0, 1), Color(1, 1, 0, 1)])
		_meshes[model] = buf.to_mesh()
	return _meshes[model]


## Draws the line round `things` (cell -> [the thing's MeshInstance3D, its model, whether something hides it]), as strong
## as `strength`, and round nothing else.
func show_round(things: Dictionary, strength: float) -> void:
	for cell: Vector3i in _twins.keys():
		if not things.has(cell):
			_twins[cell].queue_free()
			_twins.erase(cell)
	visible = strength > 0.0
	for cell: Vector3i in things:
		var node: MeshInstance3D = things[cell][0]
		if not _twins.has(cell):
			var twin := MeshInstance3D.new()
			twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			twin.top_level = true
			add_child(twin)
			_twins[cell] = twin
		var t: MeshInstance3D = _twins[cell]
		var mesh := _mesh_of(things[cell][1])
		t.material_override = _hidden if things[cell][2] else _material
		if t.mesh != mesh:
			t.mesh = mesh
		t.custom_aabb = node.custom_aabb
		t.global_transform = node.global_transform
	var c: Color = look.color
	PixelView.give(_material, &"color", Color(c, c.a * strength))
	PixelView.give(_hidden, &"color", Color(c, c.a * strength * look.get("hidden", 0.65)))
	for what: String in ["inner", "outer", "fall"]:
		PixelView.give(_material, what, look[what])
		PixelView.give(_hidden, what, look[what])
