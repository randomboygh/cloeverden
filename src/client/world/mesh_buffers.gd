extends RefCounted
## Growing vertex buffers for one mesh surface.

var verts := PackedVector3Array()
var normals := PackedVector3Array()
var uvs := PackedVector2Array()
var uv2s := PackedVector2Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()


## `p` and `uv` hold 4 corners in clockwise order (Godot front faces). `packed` goes to
## UV2 and is decoded by the shader (see world.gdshader). `cols`, when given, is a
## colour per corner in place of `color`.
func quad(p: Array, n: Vector3, uv: Array, color: Color, packed: Vector2, cols := []) -> void:
	var start := verts.size()
	for i in 4:
		verts.append(p[i])
		normals.append(n)
		uvs.append(uv[i])
		uv2s.append(packed)
		colors.append(cols[i] if cols else color)
	# One append per index: a literal Array turned packed costs twice as much.
	indices.append(start)
	indices.append(start + 1)
	indices.append(start + 2)
	indices.append(start)
	indices.append(start + 2)
	indices.append(start + 3)


## `quad` without the Arrays: corners `a`..`d` clockwise, their UVs `ua`..`ud` (the
## meshers' commonest faces, a cell's and a box's, REND-12).
func quad4(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, ua: Vector2, ub: Vector2, uc: Vector2,
		ud: Vector2, color: Color, packed: Vector2) -> void:
	var start := verts.size()
	verts.append(a)
	verts.append(b)
	verts.append(c)
	verts.append(d)
	for i in 4:
		normals.append(n)
		uv2s.append(packed)
		colors.append(color)
	uvs.append(ua)
	uvs.append(ub)
	uvs.append(uc)
	uvs.append(ud)
	indices.append(start)
	indices.append(start + 1)
	indices.append(start + 2)
	indices.append(start)
	indices.append(start + 2)
	indices.append(start + 3)


## One triangle, corners clockwise like `quad`.
func tri(p: Array, n: Vector3, uv: Array, color: Color, packed: Vector2, cols := []) -> void:
	var start := verts.size()
	for i in 3:
		verts.append(p[i])
		normals.append(n)
		uvs.append(uv[i])
		uv2s.append(packed)
		colors.append(cols[i] if cols else color)
	indices.append(start)
	indices.append(start + 1)
	indices.append(start + 2)


## One triangle with a normal per corner (a curved surface), corners clockwise.
func tri_n(p: Array, n: Array, uv: Array, color: Color, packed: Vector2) -> void:
	var start := verts.size()
	for i in 3:
		verts.append(p[i])
		normals.append(n[i])
		uvs.append(uv[i])
		uv2s.append(packed)
		colors.append(color)
	indices.append(start)
	indices.append(start + 1)
	indices.append(start + 2)


## Adds a shape ([verts, normals, uvs, indices], made at the origin) at `base`, all of it
## with `color` and `packed`.
func shape(base: Vector3, s: Array, color: Color, packed: Vector2) -> void:
	var p: PackedVector3Array = s[0]
	var start := verts.size()
	var count := p.size()
	verts.append_array(Transform3D(Basis.IDENTITY, base) * p)
	normals.append_array(s[1])
	uvs.append_array(s[2])
	uv2s.resize(start + count)
	colors.resize(start + count)
	for k in range(start, start + count):
		uv2s[k] = packed
		colors[k] = color
	for k: int in s[3]:
		indices.append(start + k)


## Adds all of `more` (made at the origin) at `base`: the same vertices as made there.
func append(base: Vector3, more) -> void:
	uv2s.append_array(more.uv2s)
	colors.append_array(more.colors)
	_append_shape(base, more)


## Adds the vertices and the triangles of `more` (made at the origin) at `base`, all of them with `packed` and `color`.
func append_as(base: Vector3, more, packed: Vector2, color: Color) -> void:
	var count: int = more.verts.size()
	var words := PackedVector2Array()
	words.resize(count)
	words.fill(packed)
	uv2s.append_array(words)
	var tints := PackedColorArray()
	tints.resize(count)
	tints.fill(color)
	colors.append_array(tints)
	_append_shape(base, more)


## `append` of `more` turned by `turn` first, `its_uvs` in place of its own (ModelCells.ways).
func append_turned(base: Vector3, more, turn: Transform3D, its_uvs: PackedVector2Array) -> void:
	var more_verts: PackedVector3Array = more.verts
	var more_normals: PackedVector3Array = more.normals
	uv2s.append_array(more.uv2s)
	colors.append_array(more.colors)
	_append_triangles(more.indices)
	verts.append_array(turn.translated(base) * more_verts)
	normals.append_array(Transform3D(turn.basis) * more_normals)
	uvs.append_array(its_uvs)


func _append_shape(base: Vector3, more) -> void:
	var more_verts: PackedVector3Array = more.verts
	_append_triangles(more.indices)
	verts.append_array(Transform3D(Basis.IDENTITY, base) * more_verts)
	normals.append_array(more.normals)
	uvs.append_array(more.uvs)


## Adds the triangles of a shape whose vertices come next.
func _append_triangles(add: PackedInt32Array) -> void:
	var start := verts.size()
	var at := indices.size()
	indices.resize(at + add.size())
	for k in add.size():
		indices[at + k] = add[k] + start


## Marks the colours from vertex `from` on as a built cell's faces': their blue, the contact shadow's code, counted up from
## 0 instead of down from 255 (MeshFaces.shaded; not `coded`: a bark's tone, no code), their alpha `alpha`
## (ChunkMesher.mark_built).
func mark_built(from: int, alpha := 1.0, coded := true) -> void:
	for k in range(from, colors.size()):
		var c := colors[k]
		c.b = (1.0 - c.b if coded else 0.0) + 0.5 / 255.0
		c.a = alpha
		colors[k] = c


## Adds `by` to the UV of the vertices from `from` on that face up (WoodShade's marks).
func shift_tops(from: int, by: Vector2) -> void:
	for v in range(from, uvs.size()):
		if normals[v].y > 0.1:
			uvs[v] += by


func is_empty() -> bool:
	return verts.is_empty()


## The mesh, its vertices scaled by `scale` (cells to world units for the world).
func to_mesh(scale := 1.0) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts if scale == 1.0 else Transform3D.IDENTITY.scaled(Vector3.ONE * scale) * verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	# Of a thing that hangs nothing is left under the build mode's cut, and the engine takes an empty surface for an error.
	if not indices.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
