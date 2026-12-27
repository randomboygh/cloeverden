extends RefCounted
## Snowdrifts drawn: low mounds on open level ground, banks along the foot of walls and
## collars round the trees' trunks, that show up with the snow cover and sink and shrink
## as it melts (drift_size in the terrain shader). Where they lie is the shared
## src/shared/world/drifts.gd's, which the bodies also stand on; this script makes the
## mound, snaps the mounds to the pixel grid and joins a chunk's into one mesh. They are drawn
## with the terrain shader, so they take the snow colour and the stepped light.

const Mesher := preload("res://src/client/world/chunk_mesher.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Placing := preload("res://src/shared/world/drifts.gd")

## The mound's own colour where the snow pattern leaves a texel bare: a snow tone.
const SHADE := Color(0.68, 0.71, 0.79)
## A mound is lit like the flat ground around it (its normals point up, so the toon
## light gives it no hard band); its relief is a soft shade baked into COLOR.a, the cap
## brighter than the field. The side turned from the sun or the moon is shaded by the
## terrain shader (DRIFT_UNLIT in world.gdshader), wherever the light is now; the mound
## also casts its own thin shadow.
## The body has to be visibly lighter than the field: a shadow crescent alone, with
## no body to belong to, reads as a hollow.
const RELIEF := 0.16


## The mound's arrays (_make_mound), made at the first chunk drawn with drifts (on the main thread).
static var _mound: Array = []


## The mounds of `buffer` (`count` of them, as build gives them) in one mesh, null for none. Not a MultiMesh: copies
## of a mesh are drawn by programs of their own, and the mounds were all that needed the terrain shader's, 8 of the
## game's longest, built as the first snow came: a phone's browser stood for 4 s then (2026-12-24). A chunk has some
## ten mounds, 27 at most: 50 KB, 0.1 ms on a PC.
static func mesh_of(count: int, buffer: PackedFloat32Array) -> ArrayMesh:
	if count == 0:
		return null
	if _mound.is_empty():
		_mound = _make_mound()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var verts := PackedVector3Array()
	for i in range(0, count * 12, 12):
		# The rows of its transform, as MultiMesh.buffer has them.
		verts.append_array(Transform3D(Vector3(buffer[i], buffer[i + 4], buffer[i + 8]),
			Vector3(buffer[i + 1], buffer[i + 5], buffer[i + 9]), Vector3(buffer[i + 2], buffer[i + 6], buffer[i + 10]),
			Vector3(buffer[i + 3], buffer[i + 7], buffer[i + 11])) * (_mound[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	arrays[Mesh.ARRAY_VERTEX] = verts
	for kind: int in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]:
		# The same for every mound (its normals too, straight up: see RELIEF).
		var all = _mound[kind].duplicate()
		for n in count - 1:
			all.append_array(_mound[kind])
		arrays[kind] = all
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## A faceted low dome one unit across and one high, flat shaded, with the vertex data
## the terrain shader expects: a surface's arrays.
static func _make_mound() -> Array:
	var sides := 8
	# Rings from the base up: radius and height as fractions.
	var rings := [Vector2(0.5, 0.0), Vector2(0.4, 0.5), Vector2(0.22, 0.85)]
	var verts := PackedVector3Array()
	# The outward normal of each vertex's facet, with the shade of that facet in w.
	var normals := PackedVector4Array()
	for i in rings.size():
		var lower: Vector2 = rings[i]
		var upper: Vector2 = rings[i + 1] if i + 1 < rings.size() else Vector2(0.0, 1.0)
		for k in sides:
			var a0 := TAU * k / sides
			var a1 := TAU * (k + 1) / sides
			var p00 := Vector3(cos(a0) * lower.x, lower.y, sin(a0) * lower.x)
			var p01 := Vector3(cos(a1) * lower.x, lower.y, sin(a1) * lower.x)
			var p10 := Vector3(cos(a0) * upper.x, upper.y, sin(a0) * upper.x)
			var p11 := Vector3(cos(a1) * upper.x, upper.y, sin(a1) * upper.x)
			_triangle(verts, normals, p00, p10, p01)
			if upper.x > 0.0:
				_triangle(verts, normals, p01, p10, p11)
	var n := verts.size()
	# UV marks a drift for the terrain shader, which shrinks it as the snow melts:
	# 4 plus the vertex's place on the round base.
	var uvs := PackedVector2Array()
	uvs.resize(n)
	for i in n:
		uvs[i] = Vector2(4.0, 4.0) + Vector2(verts[i].x, verts[i].z)
	var uv2 := PackedVector2Array()
	uv2.resize(n)
	# No tile (see Mesher.pack): colour from COLOR only, shaded by COLOR.a.
	uv2.fill(Vector2(Mesher.pack(Mesher.NO_TILE, 0, 0), 0.0))
	var colors := PackedColorArray()
	colors.resize(n)
	for i in n:
		var c := SHADE
		# Vertex colours are stored in 8 bits, so a shade above 1 would be clamped:
		# it travels halved and the shader doubles it.
		c.a = normals[i].w * 0.5
		colors[i] = c
	var flat := PackedVector3Array()
	flat.resize(n)
	flat.fill(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = flat
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_COLOR] = colors
	return arrays


static func _triangle(verts: PackedVector3Array, normals: PackedVector4Array, a: Vector3, b: Vector3, c: Vector3) -> void:
	var nrm := (b - a).cross(c - a).normalized()
	# Godot's front faces wind clockwise, which puts the right-hand cross product on
	# the inside: a triangle whose cross product points outward is turned around, and
	# `nrm` is kept as the outward normal either way.
	if nrm.dot(a + b + c) > 0.0:
		var t := b
		b = c
		c = t
	else:
		nrm = -nrm
	var shade := 1.0 + RELIEF * 0.6 * nrm.y
	var v := Vector4(nrm.x, nrm.y, nrm.z, shade)
	verts.append_array([a, b, c])
	normals.append_array([v, v, v])


## The drifts of the chunk of `size` at x0, z0 (a chunk from the origin by default):
## [count, MultiMesh buffer] (Placing.build), snapped to the pixel grid.
static func build(w, x0 := 0, z0 := 0, size := WorldData.CHUNK) -> Array:
	return _snapped(Placing.build(w, x0, z0, size))


## Band `b` of Placing.BANDS of those drifts (REND-101: built a band of rows at a time).
## A whole chunk's are the world's (Placing.shared_band), built once for the bodies that
## stand on them and the drawing.
const BANDS := Placing.BANDS


static func build_band(w, x0: int, z0: int, size: int, b: int) -> Array:
	if size == WorldData.CHUNK and x0 % size == 0 and z0 % size == 0:
		var band: Array = Placing.shared_band(w, Vector2i(x0 / size, z0 / size), b)
		return _snapped([band[0], band[1].duplicate()])
	return _snapped(Placing.build_band(w, x0, z0, size, b))


## [count, buffer] with each mound's middle snapped to the pixel grid.
static func _snapped(out: Array) -> Array:
	var buf: PackedFloat32Array = out[1]
	for i in range(0, buf.size(), 12):
		var p := PixelView.snap(Vector3(buf[i + 3], buf[i + 7], buf[i + 11]))
		buf[i + 3] = p.x
		buf[i + 7] = p.y
		buf[i + 11] = p.z
	return out
