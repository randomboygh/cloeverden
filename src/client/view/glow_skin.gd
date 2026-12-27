extends Node3D
## The light that the cells which cast light (lava, crystals: Mat.lights) throw on the ground, the walls and the grass round
## them, however many there are: no lamp is asked for it, as a phone pays for each on every mesh it reaches. Over every
## chunk near the player with such cells about, the faces of its ground that the light comes to are drawn once more, adding
## it (glow_skin.gdshader); the plants look up their column in a picture of the same light (`glow_map`, grass.gdshader).
##
## The light spreads through open cells from the source that lights them best (`Lay.spread`), so none comes through a wall. A chunk is
## worked out a little a frame (BUDGET_US), the nearest to the view first, and anew when its ground, its light or a cell
## near it changes; what was drawn stays until the new one is ready. Owned by Effects (`skin`).

const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const MeshFaces := preload("res://src/client/world/mesh_faces.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const SkinShader := preload("res://shaders/glow_skin.gdshader")

const CHUNK := WorldData.CHUNK
const CELL := WorldData.CELL
## How far (cells) the light of a crystal reaches and how bright it is beside it, and those of a molten material (the user's
## pick 2026-12-26: crystals softer, lava brighter).
const REACH := 6.0
const BRIGHT := 0.88
const REACH_MOLTEN := 9.0
const BRIGHT_MOLTEN := 2.04
## The power of its fall with the distance.
const FALL := 1.5
## The brightness that is a 1 of the vertex colour (GLOW_FULL of the shaders).
const FULL := 2.1
## A wall gets this much of what a floor gets.
const WALL := 0.85
## What is left of it by day under the open sky.
const BY_DAY := 0.5
## How long a frame works at it, in microseconds.
const BUDGET_US := 1500
## The side of `glow_map` in columns, a power of two over the widest view (`& 255` in grass.gdshader).
const MAP := 256
## Room round a mesh's box for the culling (Props.FIT_MARGIN).
const FIT_MARGIN := 1.0

static var _material: ShaderMaterial

## The cells of each chunk that cast light, over their middles in world units, and their materials (Effects.set_lights).
var spots := {}
var mats := {}
var _chunks
var _world
## Chunk -> what is drawn over it.
var _nodes := {}
## Chunks to be worked out anew, and those worked out while a chunk beside was not made yet.
var _stale := {}
var _short := {}
var _lay: Lay
var _picture: Image
var _map: ImageTexture
var _open := -1.0


## Told by Main: the streamer whose ground it lies on, and the world.
func setup(chunks, world) -> void:
	_chunks = chunks
	_world = world
	_picture = Image.create_empty(MAP, MAP, false, Image.FORMAT_RGBA8)
	_map = ImageTexture.create_from_image(_picture)
	RenderingServer.global_shader_parameter_set(&"glow_map", _map)


## The cells of chunk `key` that cast light are now `at`, of materials `of`.
func set_spots(key: Vector2i, at: PackedVector3Array, of: PackedByteArray) -> void:
	if spots.get(key, PackedVector3Array()) == at and mats.get(key, PackedByteArray()) == of:
		return
	if at.is_empty():
		spots.erase(key)
		mats.erase(key)
	else:
		spots[key] = at
		mats[key] = of
	for x in range(-1, 2):
		for z in range(-1, 2):
			_stale[key + Vector2i(x, z)] = true


## The ground of chunk `key` was built (ChunkStreamer.ground_kept).
func on_ground(key: Vector2i) -> void:
	if _near_light(key):
		_stale[key] = true
	for x in range(-1, 2):
		for z in range(-1, 2):
			var beside := key + Vector2i(x, z)
			if _short.has(beside):
				_stale[beside] = true


## A cell changed: the light may come farther or less far in the chunks round it.
func on_cell_changed(cell: Vector3i) -> void:
	var far := ceili(REACH_MOLTEN)
	var lo := WorldData.chunk_key(cell.x - far, cell.z - far)
	var hi := WorldData.chunk_key(cell.x + far, cell.z + far)
	for x in range(lo.x, hi.x + 1):
		for z in range(lo.y, hi.y + 1):
			if _near_light(Vector2i(x, z)):
				_stale[Vector2i(x, z)] = true


## Chunk `key` is drawn no more (ChunkStreamer.chunk_freed).
func on_freed(key: Vector2i) -> void:
	_stale.erase(key)
	_short.erase(key)
	if _lay != null and _lay.key == key:
		_lay = null
	_take_up(key)


## Each frame: a part of the work, and how much of the light is seen by `daylight`; `view` is the middle of the view.
func update(view: Vector2, daylight: float) -> void:
	var until := Time.get_ticks_usec() + BUDGET_US
	while (_lay != null or not _stale.is_empty()) and Time.get_ticks_usec() < until:
		if _lay == null:
			_begin(view)
		elif _lay.step(until):
			_done()
	var open := 0.0 if _nodes.is_empty() else lerpf(1.0, BY_DAY, smoothstep(0.15, 0.6, daylight))
	if absf(open - _open) > 0.004 or (open == 0.0) != (_open == 0.0):
		_open = open
		RenderingServer.global_shader_parameter_set(&"glow_open", open)


## The boxes fitted to the views the camera shows now (ChunkStreamer.boxes_refit).
func refit() -> void:
	for node: MeshInstance3D in _nodes.values():
		_fit(node)


## A face of it, for what builds its shader before any is near (ShaderWarmup).
static func sample() -> MeshInstance3D:
	var out := Faces.new()
	for v in [Vector3.ZERO, Vector3(1, 0, 0), Vector3(1, 0, 1)]:
		out.add(v, Vector3.UP, Color.WHITE, Vector2.ZERO)
	out.index = PackedInt32Array([0, 1, 2])
	return _piece(out.mesh())


## Whether any cell that casts light is in chunk `key` or beside it.
func _near_light(key: Vector2i) -> bool:
	for x in range(-1, 2):
		for z in range(-1, 2):
			if spots.has(key + Vector2i(x, z)):
				return true
	return false


## Starts on the stale chunk nearest `view`, or takes up what is drawn where no light comes or the ground is not kept.
func _begin(view: Vector2) -> void:
	var best := INF
	var key := Vector2i.ZERO
	for k: Vector2i in _stale:
		var d := ((Vector2(k) + Vector2(0.5, 0.5)) * CHUNK * CELL).distance_squared_to(view)
		if d < best:
			best = d
			key = k
	_stale.erase(key)
	if not _near_light(key):
		_take_up(key)
		return
	# Told again once it is kept (on_ground).
	var ground = _chunks.ground_of(key)
	if ground == null:
		return
	var lay := Lay.new(_world, key, ground)
	_short.erase(key)
	for x in range(-1, 2):
		for z in range(-1, 2):
			var beside := key + Vector2i(x, z)
			if spots.has(beside):
				lay.add_sources(spots[beside], mats[beside])
			if _world.chunk_at(beside.x * CHUNK, beside.y * CHUNK) == null:
				_short[key] = true
	if lay.sources.is_empty():
		_take_up(key)
	else:
		_lay = lay


func _done() -> void:
	var lay := _lay
	_lay = null
	_take_up(lay.key)
	if lay.faces.verts.is_empty():
		return
	var node := _piece(lay.faces.mesh())
	_fit(node)
	add_child(node)
	_nodes[lay.key] = node
	for col: Vector2i in lay.floors:
		_picture.set_pixel(posmod(col.x, MAP), posmod(col.y, MAP), lay.floors[col])
	_map.update(_picture)


func _take_up(key: Vector2i) -> void:
	if not _nodes.has(key):
		return
	_nodes[key].queue_free()
	_nodes.erase(key)
	_picture.fill_rect(Rect2i(posmod(key.x * CHUNK, MAP), posmod(key.y * CHUNK, MAP), CHUNK, CHUNK), Color(0, 0, 0, 0))


static func _fit(node: MeshInstance3D) -> void:
	node.custom_aabb = PixelView.sheared_box(node.mesh.get_aabb(), FIT_MARGIN)


static func _piece(mesh: ArrayMesh) -> MeshInstance3D:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SkinShader
		# Before all else that is seen through, after the shade at the feet of things (FloorShadeMesh): it lies on the ground.
		_material.render_priority = -1
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.layers = PixelView.LAYER_UNLIT
	return node


## The faces of a chunk that the light comes to.
class Faces:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uv2s := PackedVector2Array()
	var index := PackedInt32Array()

	## A corner at `v` (cells).
	func add(v: Vector3, n: Vector3, light: Color, what: Vector2) -> void:
		verts.append(v * CELL)
		normals.append(n)
		colors.append(light)
		uv2s.append(what)

	func mesh() -> ArrayMesh:
		var s := []
		s.resize(Mesh.ARRAY_MAX)
		s[Mesh.ARRAY_VERTEX] = verts
		s[Mesh.ARRAY_NORMAL] = normals
		s[Mesh.ARRAY_COLOR] = colors
		s[Mesh.ARRAY_TEX_UV2] = uv2s
		s[Mesh.ARRAY_INDEX] = index
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s)
		return out


## The working out of one chunk's light, a part a call (`step`). The cells about the chunk, SIDE by SIDE columns from `base`, are
## numbered x, then z by SIDE, then the level by LEVEL.
class Lay:
	## Columns round the chunk: as far as light comes from, and one more that is never open.
	const EDGE := 10
	const SIDE := CHUNK + 2 * EDGE
	const LEVEL := SIDE * SIDE
	## To the cells beside a cell: over its number, and x, level and z.
	const WAYS: Array[int] = [1, -1, LEVEL, -LEVEL, SIDE, -SIDE]
	const WAY_X: Array[float] = [1.0, -1.0, 0.0, 0.0, 0.0, 0.0]
	const WAY_Y: Array[float] = [0.0, 0.0, 1.0, -1.0, 0.0, 0.0]
	const WAY_Z: Array[float] = [0.0, 0.0, 0.0, 0.0, 1.0, -1.0]
	## How many cells or faces go between two looks at the clock.
	const PART := 16
	## Steps of the table of the fall, by `away`.
	const FALLS := 256

	var key: Vector2i
	## The chunk's ground (MeshBuffers), in cells.
	var ground
	var base: Vector2i
	var top: int
	## The sources' cells (counted from `base`), 1 / their reaches, how high their light starts beside the brightest's
	## (before the fall, see `away`), and their colours at the brightest.
	var sources := PackedVector3Array()
	var shares := PackedFloat32Array()
	var heights := PackedFloat32Array()
	var lights := PackedColorArray()
	## The levels of each column that light passes, a bit each.
	var open := PackedInt64Array()
	## Cell -> how dark it is by the source that lights it best (0 by the brightest one, 1 where no light comes), and which
	## that is: where two lights of different strength meet neither ends at a line.
	var away := PackedFloat32Array()
	var from := PackedInt32Array()
	var faces := Faces.new()
	## Column -> the light on its brightest floor, its level in alpha.
	var floors := {}
	## The levels of each column that are lit, or beside a lit one: the ground elsewhere is passed over.
	var _lit := PackedInt64Array()
	var _queue := PackedInt32Array()
	var _at := 0
	var _noted := 0
	var _face := 0
	var _corners := {}
	static var _falls := PackedFloat32Array()

	func _init(world, of: Vector2i, buffers) -> void:
		key = of
		ground = buffers
		base = key * CHUNK - Vector2i.ONE * EDGE
		top = world.size_y
		open.resize(LEVEL)
		_lit.resize(LEVEL)
		away.resize(LEVEL * (top + 1))
		away.fill(1.0)
		from.resize(LEVEL * (top + 1))
		var all: int = world.all_bits
		for cz in range(-1, 2):
			for cx in range(-1, 2):
				var chunk = world.chunk_at((key.x + cx) * CHUNK, (key.y + cz) * CHUNK)
				for z in range(maxi(1, EDGE + cz * CHUNK), mini(SIDE - 1, EDGE + (cz + 1) * CHUNK)):
					for x in range(maxi(1, EDGE + cx * CHUNK), mini(SIDE - 1, EDGE + (cx + 1) * CHUNK)):
						if chunk == null:
							open[z * SIDE + x] = all
							continue
						var i := (z - EDGE & WorldData.MASK) << WorldData.SHIFT | (x - EDGE & WorldData.MASK)
						open[z * SIDE + x] = chunk.air[i] | chunk.water[i] | chunk.leaf[i]
		if _falls.is_empty():
			for i in FALLS + 1:
				_falls.append(pow(1.0 - float(i) / FALLS, FALL))

	## The cells over `at` (world units) of materials `of` that reach the chunk.
	func add_sources(at: PackedVector3Array, of: PackedByteArray) -> void:
		for i in at.size():
			var m := of[i]
			var molten: bool = Mat.shader_bits[m] & Mat.MOLTEN != 0
			var reach := REACH_MOLTEN if molten else REACH
			var c := Vector3(floorf(at[i].x / CELL) - base.x, roundf(at[i].y / CELL) - 1.0, floorf(at[i].z / CELL) - base.y)
			if minf(c.x, c.z) < EDGE - reach or maxf(c.x, c.z) >= EDGE + CHUNK + reach:
				continue
			var col := int(c.z) * SIDE + int(c.x)
			open[col] |= 1 << int(c.y)
			var k := int(c.y) * LEVEL + col
			var height := pow((BRIGHT_MOLTEN if molten else BRIGHT) / BRIGHT_MOLTEN, 1.0 / FALL)
			away[k] = 1.0 - height
			heights.append(height)
			from[k] = sources.size()
			_queue.append(k)
			sources.append(c)
			shares.append(1.0 / reach)
			lights.append(Mat.lights[m] * (BRIGHT_MOLTEN / FULL))

	## Goes on until the clock (microseconds) shows `until`; whether all is done.
	func step(until: int) -> bool:
		while _at < _queue.size():
			_spread()
			if Time.get_ticks_usec() >= until:
				return false
		while _noted < _queue.size():
			_note()
			if Time.get_ticks_usec() >= until:
				return false
		while _face < ground.indices.size():
			_take_faces()
			if Time.get_ticks_usec() >= until:
				break
		return _face >= ground.indices.size()

	## The light goes on from the next PART cells to the open ones beside them that are that its source lights better than their own.
	func _spread() -> void:
		var till := mini(_at + PART, _queue.size())
		while _at < till:
			var k := _queue[_at]
			_at += 1
			var s := from[k]
			var share := shares[s]
			var height := heights[s]
			var source := sources[s]
			var col := k % LEVEL
			@warning_ignore("integer_division")
			var y := k / LEVEL
			@warning_ignore("integer_division")
			var z := col / SIDE
			var dx := col - z * SIDE - source.x
			var dy := y - source.y
			var dz := z - source.z
			for i in 6:
				var n := k + WAYS[i]
				if n < 0:
					continue
				var x2 := dx + WAY_X[i]
				var y2 := dy + WAY_Y[i]
				var z2 := dz + WAY_Z[i]
				var far := 1.0 - height * (1.0 - sqrt(x2 * x2 + y2 * y2 + z2 * z2) * share)
				if far < away[n] - 0.001 and open[n % LEVEL] >> (y + int(WAY_Y[i])) & 1:
					away[n] = far
					from[n] = s
					_queue.append(n)

	## Notes where the next PART cells lie: the lit levels of their columns and the floors.
	func _note() -> void:
		var till := mini(_noted + PART, _queue.size())
		while _noted < till:
			var k := _queue[_noted]
			_noted += 1
			var col := k % LEVEL
			@warning_ignore("integer_division")
			var y := k / LEVEL
			var bits := 7 << y >> 1
			_lit[col] |= bits
			_lit[col - 1] |= bits
			_lit[col + 1] |= bits
			_lit[col - SIDE] |= bits
			_lit[col + SIDE] |= bits
			@warning_ignore("integer_division")
			var z := col / SIDE
			var x := col - z * SIDE
			if mini(x, z) < EDGE or maxi(x, z) >= EDGE + CHUNK or (y > 0 and open[col] >> (y - 1) & 1):
				continue
			var light := lights[from[k]] * _falls[int(away[k] * FALLS)]
			var at := Vector2i(x, z) + base
			if not floors.has(at) or floors[at].v < light.v:
				light.a = y / 255.0
				floors[at] = light

	## The light at corner `v` (cells) of a face: the mean of the open cells that meet there.
	func _light_at(v: Vector3) -> Color:
		var x := roundi(v.x) - base.x
		var y := roundi(v.y)
		var z := roundi(v.z) - base.y
		var k := y * LEVEL + z * SIDE + x
		var had: Variant = _corners.get(k)
		if had != null:
			return had
		var sum := Color(0, 0, 0)
		var count := 0
		for i in 4:
			var col := (z - (i >> 1)) * SIDE + x - (i & 1)
			for level in range(maxi(y - 1, 0), mini(y + 1, top)):
				if open[col] >> level & 1:
					count += 1
					var c := level * LEVEL + col
					if away[c] < 1.0:
						sum += lights[from[c]] * _falls[int(away[c] * FALLS)]
		sum /= maxf(count, 1.0)
		_corners[k] = sum
		return sum

	## Whether cell `c` is lit (1), dark but open (0) or lets no light pass (-1).
	func _seen(c: Vector3) -> int:
		var col := (floori(c.z) - base.y) * SIDE + floori(c.x) - base.x
		var y := floori(c.y)
		if y < 0 or y >= top or not open[col] >> y & 1:
			return -1
		return 1 if away[y * LEVEL + col] < 1.0 else 0

	## The next PART faces of the ground (quads, triangles): those the light comes to are taken.
	func _take_faces() -> void:
		var idx: PackedInt32Array = ground.indices
		var verts: PackedVector3Array = ground.verts
		var normals: PackedVector3Array = ground.normals
		var uv2s: PackedVector2Array = ground.uv2s
		var many := idx.size()
		for one in PART:
			if _face >= many:
				return
			var i := _face
			var a := idx[i]
			var c := idx[i + 2]
			var quad := i + 5 < many and idx[i + 3] == a and idx[i + 4] == c and idx[i + 5] == c + 1 and c == a + 2
			_face += 6 if quad else 3
			var p := verts[a]
			var q := verts[c]
			var wide := q.x - p.x > 1.01 or p.x - q.x > 1.01
			# (A face lies on the edge of its cell: the lit levels are noted one round.)
			if not wide and not _lit[(int(p.z) - base.y) * SIDE + int(floorf(p.x)) - base.x] >> clampi(int(p.y), 0, top - 1) & 1:
				continue
			var n := normals[a]
			var word := int(uv2s[a].x + 0.5)
			var m := word & 63
			# Not what is voxels, looks down or shines itself.
			if m == MeshFaces.NO_MATERIAL or n.y < -0.5 or Mat.lit[m] != 0:
				continue
			var color: Color = ground.colors[a]
			var what := Vector2(m * 3 + (word >> 14 & MeshFaces.SIDE_TILE), 1.0 if color.b < 0.3 else 0.0)
			if quad and wide and n.y > 0.99:
				# A row of plain tops (ChunkMesher._plain_rows), cell by cell.
				var x := minf(p.x, q.x)
				var z := minf(p.z, q.z)
				for part in roundi(absf(q.x - p.x)):
					if _seen(Vector3(x + part + 0.5, p.y + 0.3, z + 0.5)) > 0:
						_add(PackedVector3Array([Vector3(x + part, p.y, z), Vector3(x + part + 1.0, p.y, z),
							Vector3(x + part + 1.0, p.y, z + 1.0), Vector3(x + part, p.y, z + 1.0)]), n, color.a, what)
				continue
			var r := verts[idx[i + 1]]
			var seen := _seen((p + q + r) / 3.0 + n * 0.3)
			# (In the cut corner of a wall the ground lies in the wall's own cell.)
			if seen > 0 or seen < 0 and _light_at(p).v + _light_at(q).v > 0.0:
				_add(PackedVector3Array([p, r, q, verts[c + 1]] if quad else [p, r, q]), n, color.a, what)

	func _add(pts: PackedVector3Array, n: Vector3, mark: float, what: Vector2) -> void:
		var start := faces.verts.size()
		for v in pts:
			var light := _light_at(v) * (1.0 if n.y > 0.5 else WALL)
			# (The mark of a stone's top whose moss was picked.)
			light.a = mark
			faces.add(v, n, light, what)
		for k in range(1, pts.size() - 1):
			faces.index.append(start)
			faces.index.append(start + k)
			faces.index.append(start + k + 1)
