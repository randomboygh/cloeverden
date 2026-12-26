extends Node3D
## The light that lava and crystals (Mat.lights) cast round them without a lamp: over the ground and the walls near them
## the same faces are drawn once more, adding the light that comes there (glow_skin.gdshader).

const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const PixelView := preload("res://src/client/view/pixel_view.gd")
const Shade := preload("res://shaders/glow_skin.gdshader")
const CHUNK := WorldData.CHUNK
const CELL := WorldData.CELL
## How far (cells) the light of a cell reaches, a molten one's farther, and how bright it is beside it.
const REACH := 6.0
const REACH_MOLTEN := 9.0
const BRIGHT := 0.55
const BRIGHT_MOLTEN := 0.85
const FALL := 1.5
const STEPS: Array[Vector3i] = [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]

var game
var spots := {}
var mats := {}
var _nodes := {}
var _stale := {}
var _look: ShaderMaterial
var _picture := Image.create_empty(256, 256, false, Image.FORMAT_RGBA8)
var _map := ImageTexture.create_from_image(_picture)
var gain := 1.6
var spent := [0, 0, 0]


func _init() -> void:
	_look = ShaderMaterial.new()
	_look.shader = Shade
	_look.render_priority = -2
	RenderingServer.global_shader_parameter_set("glow_map", _map)


func set_spots(key: Vector2i, at: PackedVector3Array, of: PackedByteArray) -> void:
	var had := spots.has(key)
	if at.is_empty():
		spots.erase(key)
		mats.erase(key)
	else:
		spots[key] = at
		mats[key] = of
	_stale[key] = true
	if had or not at.is_empty():
		for x in range(-1, 2):
			for z in range(-1, 2):
				_stale[key + Vector2i(x, z)] = true


func update() -> void:
	if _stale.is_empty():
		return
	for key: Vector2i in _stale.keys():
		_stale.erase(key)
		_lay(key)
	_map.update(_picture)
	RenderingServer.global_shader_parameter_set("glow_lands", 0.0 if spots.is_empty() else gain)


func refit() -> void:
	for n: MeshInstance3D in _nodes.values():
		game.props.fit(n)


func _lay(key: Vector2i) -> void:
	if _nodes.has(key):
		_nodes[key].queue_free()
		_nodes.erase(key)
	if not game.chunks.chunk_nodes.has(key):
		return
	_picture.fill_rect(Rect2i(posmod(key.x * CHUNK, 256), posmod(key.y * CHUNK, 256), CHUNK, CHUNK), Color(0, 0, 0, 0))
	var sources := []
	for x in range(-1, 2):
		for z in range(-1, 2):
			var k := key + Vector2i(x, z)
			if spots.has(k):
				for i in spots[k].size():
					var p: Vector3 = spots[k][i] / CELL
					var c := Vector3i(floori(p.x), roundi(p.y) - 1, floori(p.z))
					var m: int = mats[k][i]
					var far := ceili(REACH_MOLTEN if Mat.shader_bits[m] & Mat.MOLTEN else REACH)
					if c.x >= key.x * CHUNK - far and c.x < (key.x + 1) * CHUNK + far and c.z >= key.y * CHUNK - far and c.z < (key.y + 1) * CHUNK + far:
						sources.append([c, m])
	if sources.is_empty():
		return
	var t0 := Time.get_ticks_usec()
	var field := _flood(sources, key)
	spent[0] += Time.get_ticks_usec() - t0
	for c: Vector3i in field:
		var at := Vector2i(c.x, c.z)
		if at.x < key.x * CHUNK or at.y < key.y * CHUNK or at.x >= (key.x + 1) * CHUNK or at.y >= (key.y + 1) * CHUNK or _open(c - Vector3i(0, 1, 0)):
			continue
		at = Vector2i(posmod(at.x, 256), posmod(at.y, 256))
		if _picture.get_pixelv(at).v < field[c].v:
			var got: Color = field[c]
			got.a = c.y / 255.0
			_picture.set_pixelv(at, got)
	var mesh := _skin(key, field)
	spent[1] += Time.get_ticks_usec() - t0
	spent[2] += 1
	if mesh == null:
		return
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.layers = PixelView.LAYER_UNLIT
	game.props.fit(node)
	add_child(node)
	_nodes[key] = node


func _open(c: Vector3i) -> bool:
	var m: int = game.world.get_cell(c.x, c.y, c.z)
	return not Mat.is_solid(m) or Mat.lit[m] != 0


## Open cell -> the light there: spread from cell to cell, so not through a wall, by the distance to the nearest source.
func _flood(sources: Array, key: Vector2i) -> Dictionary:
	var best := {}
	var queue: Array = []
	var lo := key * CHUNK - Vector2i.ONE
	var hi := lo + Vector2i.ONE * (CHUNK + 1)
	for s: Array in sources:
		best[s[0]] = [0.0, s]
		queue.append(s[0])
	var i := 0
	while i < queue.size():
		var c: Vector3i = queue[i]
		i += 1
		var s: Array = best[c][1]
		var far: float = REACH_MOLTEN if Mat.shader_bits[s[1]] & Mat.MOLTEN else REACH
		for d in STEPS:
			var n := c + d
			var away := Vector3(n - s[0]).length() / far
			if away >= 1.0 or best.has(n) and best[n][0] <= away + 0.001:
				continue
			if n.y < 0 or n.y >= game.world.size_y or not _open(n):
				continue
			best[n] = [away, s]
			queue.append(n)
	var out := {}
	for c: Vector3i in best:
		if c.x < lo.x or c.x > hi.x or c.z < lo.y or c.z > hi.y:
			continue
		var m: int = best[c][1][1]
		var k: float = pow(1.0 - best[c][0], FALL) * (BRIGHT_MOLTEN if Mat.shader_bits[m] & Mat.MOLTEN else BRIGHT)
		out[c] = Mat.lights[m] * k
	return out


## The light at point `p` (cells) of a face with normal `n`: the mean of the open cells that meet there.
func _at(p: Vector3, n: Vector3, field: Dictionary, corners: Dictionary) -> Color:
	var q := Vector3i((p + n * 0.02).round())
	if corners.has(q):
		return corners[q]
	var sum := Color(0, 0, 0)
	var count := 0
	for k in 8:
		var c := q - Vector3i(k & 1, k >> 1 & 1, k >> 2)
		if field.has(c):
			sum += field[c]
			count += 1
		elif _open(c):
			count += 1
	var got := sum / maxf(count, 1.0)
	got.a = 1.0
	corners[q] = got
	return got


func _skin(key: Vector2i, field: Dictionary) -> ArrayMesh:
	var verts: PackedVector3Array
	var normals: PackedVector3Array
	var uv2s: PackedVector2Array
	var index: PackedInt32Array
	var cols: PackedColorArray
	if game.chunks.kept.has(key):
		var b = game.chunks.kept[key][0].solid
		verts = b.verts
		normals = b.normals
		uv2s = b.uv2s
		cols = b.colors
		index = b.indices
		if b.verts.is_empty():
			return null
	else:
		return null
	var cells: bool = verts[0].distance_to(Vector3(key.x * CHUNK, verts[0].y, key.y * CHUNK)) < CHUNK * 2.0
	var out_v := PackedVector3Array()
	var out_n := PackedVector3Array()
	var out_c := PackedColorArray()
	var out_u := PackedVector2Array()
	var corners := {}
	if not cells:
		push_error("units")
	var i := 0
	while i < index.size():
		var a := index[i]
		var quad := i + 5 < index.size() and index[i + 3] == a and index[i + 4] == a + 2 and index[i + 5] == a + 3
		var step := 6 if quad else 3
		var from := i
		i += step
		var word := int(uv2s[a].x + 0.5)
		var m := word % 64
		var n := normals[a]
		if m == 63 or n.y < -0.5 or Mat.lit[m] != 0:
			continue
		var p := verts[a]
		var wide := quad and n.y > 0.99 and absf(verts[a + 1].x - p.x) + absf(verts[a + 2].x - p.x) > 2.01
		if not wide:
			var mid := (p + verts[index[from + 1]] + verts[index[from + 2]]) / 3.0 + n * 0.3
			var into := Vector3i(mid.floor())
			if not field.has(into) and (_open(into) or _at(p, n, field, corners).v + _at(verts[index[from + 1]], n, field, corners).v <= 0.0):
				continue
		var tile := m * 3 + (1 if word / 16384 & 1 else 0)
		var parts := 1
		var x0 := 0.0
		if wide:
			x0 = minf(p.x, verts[a + 2].x)
			parts = roundi(absf(verts[a + 2].x - p.x))
			if parts == 0:
				parts = roundi(absf(verts[a + 1].x - p.x))
		for part in parts:
			if wide and not field.has(Vector3i(floori(x0 + part + 0.5), floori(p.y + 0.3), floori((p.z + verts[a + 2].z) * 0.5))):
				continue
			for j in step:
				var v := verts[index[from + j]]
				if wide:
					v.x = x0 + part + (1.0 if v.x > x0 + 0.5 else 0.0)
				out_v.append(v * CELL)
				out_n.append(n)
				var got := _at(v, n, field, corners) * (1.0 if n.y > 0.5 else 0.85)
				got.a = cols[a].a
				out_c.append(got)
				out_u.append(Vector2(tile, 0))
	if out_v.is_empty():
		return null
	var s := []
	s.resize(Mesh.ARRAY_MAX)
	s[Mesh.ARRAY_VERTEX] = out_v
	s[Mesh.ARRAY_NORMAL] = out_n
	s[Mesh.ARRAY_COLOR] = out_c
	s[Mesh.ARRAY_TEX_UV2] = out_u
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s)
	return mesh
