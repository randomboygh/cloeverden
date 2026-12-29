extends Node3D
## The sky lanterns let go near (SkyLanterns, Protocol.LANTERN_FLEW), each on the way every client works out alike: a square
## of one MultiMesh each (sky_lantern.gdshader), and on the ground under those that are low a pool of their light
## (lantern_pool.gdshader): the faces of the columns there drawn once more, no lamp, so that it is steady and as cheap for
## many as for few (the user's ask, 2026-12-30). Owned by Effects (`lanterns`).

const PixelView := preload("res://src/client/common/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const SkyLanterns := preload("res://src/shared/game/placed/sky_lanterns.gd")
const Items := preload("res://src/shared/content/items.gd")
const LanternShader := preload("res://shaders/sky_lantern.gdshader")
const PoolShader := preload("res://shaders/lantern_pool.gdshader")

const CELL := WorldData.CELL
## The side of a picture with its glow (pixels), and the ways a lantern leans, middle one upright.
const SIDE := 63
const LEANS := 5
## Half the width of each row of the lanterns, by shape (SkyLanterns.FORMS), from the top.
const ROWS := [[3, 5, 6, 6, 6, 6, 6, 6, 6, 5, 5, 5, 5, 4, 4], [2, 4, 5, 6, 6, 6, 6, 5, 5, 4, 3, 2], [5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5]]
## How far the glow goes round one (pixels) and how strong it is in its middle.
const GLOW := 30.0
const GLOW_STRONG := 0.55
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
## The most lanterns drawn at once (the oldest go first), and the most pools of light.
const MOST := 64
const POOLS := 16
## How far the light of one reaches on the ground (world units) as it leaves the hands and up at POOL_HIGH, where it is gone;
## how strong it is.
const REACH := Vector2(2.2, 3.4)
const POOL_HIGH := 6.5
const STRONG := 0.42
## How fast a pool comes and goes (a second), so none blinks as more of them are low than there are pools.
const EASE := 1.5
## What is left of the glow and of the pools by day.
const BY_DAY := Vector2(0.35, 0.0)
## The deepest step of the land lit down its side (world units).
const STEP_MOST := 5.0
## A column's corners from its middle (north-west, north-east, south-east, south-west), and how far in they are asked for.
const CORNERS: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
const INSET := 0.03
## The columns' heights kept at most (_column), and how many are read a frame (_read_round: some 60 us each on a PC, five
## times that on a phone).
const KEPT := 6000
const READ_MOST := 20

## The lanterns in the air: {item, from, wind, number, colour, row, age, wet (the second it got wet, -1 dry), at, lit (its
## pool's strength now, 0..1), pool (one of _pools, null for none)}.
var list: Array[Dictionary] = []
var _shown: MultiMeshInstance3D
var _pools: Array[MeshInstance3D] = []
var _free: Array[MeshInstance3D] = []
## Column -> [the heights of its four corners (world units), whether water lies there].
var _columns := {}
static var _atlas: ImageTexture


func _ready() -> void:
	_shown = MultiMeshInstance3D.new()
	_shown.multimesh = MultiMesh.new()
	_shown.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_shown.multimesh.use_colors = true
	_shown.multimesh.use_custom_data = true
	_shown.multimesh.mesh = _quad()
	_shown.multimesh.instance_count = MOST
	_shown.multimesh.visible_instance_count = 0
	_shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shown.layers = PixelView.LAYER_UNLIT
	_shown.visible = false
	add_child(_shown)


## A lantern was let go: `flight` as SkyLanterns.let_go gives it.
func add(flight: Array) -> void:
	if not SkyLanterns.is_lantern(flight[0]):
		return
	var item := Items.get_item(flight[0])
	var dye: Array = Items.dye_shades(flight[4]) if flight[4] != "" and Items.has(flight[4]) else []
	var paper: Array = dye if dye.size() == 3 else item.get("cloth", [])
	if list.size() >= MOST:
		_drop(0)
	list.append({"item": item, "from": flight[1], "wind": flight[2], "number": flight[3], "colour": Color(paper[1]) if paper.size() == 3 else Color("#f0933c"),
		"row": SkyLanterns.FORMS.find(item.sky_lantern), "age": 0.0, "wet": SkyLanterns.WET_AFTER if flight[5] else -1.0,
		"at": flight[1], "lit": 0.0, "pool": null, "under": 0.0, "low": false, "shines": 0.0, "column": Vector2i(1 << 30, 0)})


## Takes them all away.
func clear() -> void:
	while not list.is_empty():
		_drop(0)
	_shown.visible = false


func _drop(i: int) -> void:
	_give_back(list[i])
	list.remove_at(i)


func _give_back(l: Dictionary) -> void:
	if l.pool != null:
		l.pool.visible = false
		_free.append(l.pool)
		l.pool = null


## Each frame, `delta` seconds of it: the lanterns in `world` on their way, as dark as `daylight` leaves it.
func update(delta: float, world, clock, daylight: float) -> void:
	if list.is_empty():
		if _shown.visible:
			_shown.visible = false
			_columns.clear()
		return
	var rains := SkyLanterns.falls_wet(clock)
	for i in range(list.size() - 1, -1, -1):
		var l: Dictionary = list[i]
		l.age += delta
		if rains and l.wet < 0.0:
			l.wet = l.age
		if l.age >= SkyLanterns.lasts(l.wet):
			_drop(i)
	var mm := _shown.multimesh
	mm.visible_instance_count = list.size()
	_shown.visible = not list.is_empty()
	var dark := 1.0 - smoothstep(0.15, 0.6, daylight)
	var box := AABB()
	for i in list.size():
		var l: Dictionary = list[i]
		var ends := SkyLanterns.lasts(l.wet)
		var died := smoothstep(ends - SkyLanterns.DIES, ends - 1.0, l.age) if l.wet < 0.0 else smoothstep(l.wet, l.wet + 2.5, l.age)
		var before: Vector3 = l.at
		l.at = SkyLanterns.at(l.item, l.from, l.wind, l.number, l.age, l.wet)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, l.at))
		mm.set_instance_color(i, Color(l.colour, died))
		var gone := smoothstep(ends - 1.0, ends, l.age)
		mm.set_instance_custom_data(i, Color(lean(l.at - before, delta, l.age, l.number), l.row, gone, (1.0 - died) * lerpf(BY_DAY.x, 1.0, dark)))
		box = AABB(l.at, Vector3.ZERO) if i == 0 else box.expand(l.at)
		l.shines = (1.0 - died) * lerpf(BY_DAY.y, 1.0, dark)
	_shown.custom_aabb = PixelView.sheared_box(box, SIDE / PixelView.PIXELS_PER_UNIT)
	if world != null:
		_light(delta, world)


## The column of the picture of a lantern that went `moved` in `delta` seconds: how it leans, 0..LEANS - 1.
static func lean(moved: Vector3, delta: float, age: float, number: int) -> float:
	var side := Vector2(moved.x, moved.z).dot(PixelView.right) / maxf(delta, 0.001)
	return clampf(roundf(side * 1.2 + 0.8 * sin(age * 0.9 + number)), -2.0, 2.0) + 2.0


## The pools of light under the lanterns: the lowest have one, each comes and goes softly; one is laid anew a frame.
func _light(delta: float, world) -> void:
	var low: Array = []
	for l: Dictionary in list:
		var c := Vector2i(floori(l.at.x / CELL), floori(l.at.z / CELL))
		var col: Variant = _column(world, c)
		l.under = (col[0][0] + col[0][2]) * 0.5 if col != null else l.at.y - POOL_HIGH
		var high: float = l.at.y - l.under
		if high < POOL_HIGH and l.shines > 0.0:
			low.append([high, l])
	low.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for l: Dictionary in list:
		l.low = false
	for e: Array in low.slice(0, POOLS):
		e[1].low = true
	var laid := false
	for l: Dictionary in list:
		l.lit = move_toward(l.lit, 1.0 if l.low else 0.0, delta * EASE)
		if l.lit <= 0.0:
			_give_back(l)
			continue
		if l.pool == null:
			if _free.is_empty() and _pools.size() >= POOLS:
				l.lit = 0.0
				continue
			l.pool = _free.pop_back() if not _free.is_empty() else _new_pool()
			l.column = Vector2i(1 << 30, 0)
			l.pool.mesh = null
		var c := Vector2i(floori(l.at.x / CELL), floori(l.at.z / CELL))
		if c != l.column and not laid:
			laid = true
			# Till its columns are read it keeps the pool it had, or stays dark.
			if _read_round(world, c):
				l.column = c
				l.pool.mesh = _lay(world, c, l.under)
			elif l.pool.mesh == null:
				l.lit = minf(l.lit, 0.01)
		var high := clampf((l.at.y - l.under) / POOL_HIGH, 0.0, 1.0)
		# Warmer than the paper: the night's and the rain's blue takes the warmth out of a paler light.
		var tone: Color = l.colour.lerp(l.colour.srgb_to_linear(), 0.55)
		var strong: float = STRONG * l.lit * l.shines * (1.0 - smoothstep(0.1, 1.0, high))
		l.pool.visible = strong > 0.004 and l.pool.mesh != null
		if l.pool.visible:
			var m: ShaderMaterial = l.pool.material_override
			m.set_shader_parameter("center", Vector3(l.at.x, l.under, l.at.z))
			m.set_shader_parameter("reach", lerpf(REACH.x, REACH.y, high))
			m.set_shader_parameter("light", Vector3(tone.r, tone.g, tone.b) * strong)
			m.set_shader_parameter("viewer_way", -PixelView.up)


func _new_pool() -> MeshInstance3D:
	var node := _pool()
	add_child(node)
	_pools.append(node)
	return node


static func _pool() -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var m := ShaderMaterial.new()
	m.shader = PoolShader
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.layers = PixelView.LAYER_UNLIT
	return node


## Reads the columns round `c` that _lay asks for, so many a frame (READ_MOST); whether all of them are read.
func _read_round(world, c: Vector2i) -> bool:
	var left := READ_MOST
	var reach := ceili(REACH.y / CELL) + 1
	for dz in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var at := c + Vector2i(dx, dz)
			if dx * dx + dz * dz > reach * reach or _columns.has(at) or world.chunk_at(at.x, at.y) == null:
				continue
			if left == 0:
				return false
			left -= 1
			_column(world, at)
	return true


## The faces round column `c` the light can reach: the tops of the columns, and their sides where the next is lower.
func _lay(world, c: Vector2i, under: float) -> ArrayMesh:
	var reach := ceili(REACH.y / CELL)
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var index := PackedInt32Array()
	for dz in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			if dx * dx + dz * dz > reach * reach:
				continue
			var at := c + Vector2i(dx, dz)
			var col: Variant = _column(world, at)
			if col == null or absf(col[0][0] - under) > STEP_MOST:
				continue
			var tops: PackedFloat32Array = col[0]
			var wet := Vector2(1.0 if col[1] else 0.0, 0.0)
			var n := points.size()
			for k in 4:
				points.append(Vector3((at.x + CORNERS[k].x) * CELL, tops[k], (at.y + CORNERS[k].y) * CELL))
				uvs.append(wet)
			index.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
			# Its sides: north, east, south, west, between corner k and the next.
			for k in 4:
				var way: Vector2i = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][k]
				var beside: Variant = _column(world, at + way)
				if beside == null:
					continue
				var a: float = beside[0][(k + 3) % 4]
				if tops[k] - a < CELL * 0.6:
					continue
				var from := Vector2(at) + CORNERS[k]
				var to := Vector2(at) + CORNERS[(k + 1) % 4]
				var foot := maxf(a, tops[k] - STEP_MOST)
				n = points.size()
				points.append_array([Vector3(from.x * CELL, tops[k], from.y * CELL), Vector3(to.x * CELL, tops[(k + 1) % 4], to.y * CELL),
					Vector3(to.x * CELL, foot, to.y * CELL), Vector3(from.x * CELL, foot, from.y * CELL)])
				for j in 4:
					uvs.append(Vector2.ZERO)
				index.append_array([n, n + 2, n + 1, n, n + 3, n + 2])
	if points.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.custom_aabb = PixelView.sheared_box(mesh.get_aabb(), 1.0)
	return mesh


## The top of column `c`: [the heights of its corners (world units), whether it is water]; null where no land is held.
func _column(world, c: Vector2i) -> Variant:
	var kept: Variant = _columns.get(c)
	if kept != null:
		return kept
	if world.chunk_at(c.x, c.y) == null:
		return null
	if _columns.size() > KEPT:
		_columns.clear()
	var tops := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	var water := WorldData.top_level(world.water_col(c.x, c.y))
	var level: float = (water + world.water_top(water)) * CELL if water >= 0 else -1.0
	var wet := false
	for k in 4:
		var h: float = world.ground_height(c.x + lerpf(INSET, 1.0 - INSET, CORNERS[k].x), c.y + lerpf(INSET, 1.0 - INSET, CORNERS[k].y)) * CELL
		wet = wet or level > h
		tops[k] = maxf(h, level)
	var out := [tops, wet]
	_columns[c] = out
	return out


static func _quad() -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * SIDE / PixelView.PIXELS_PER_UNIT
	var m := ShaderMaterial.new()
	m.shader = LanternShader
	m.set_shader_parameter("shape", atlas())
	m.set_shader_parameter("grid", Vector2(LEANS, ROWS.size()))
	# Over the trees, which are drawn among the see-through things too.
	m.render_priority = 1
	quad.material = m
	return quad


## A pool of light, for what builds its shader before a lantern flies (ShaderWarmup); the lanterns' own is found there by
## itself (`_shown`).
static func sample() -> MeshInstance3D:
	var pool := _pool()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3(1, 0, 0), Vector3(1, 0, 1)])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	pool.mesh = mesh
	return pool


## The pictures of the lanterns: a column a lean, a row a shape (sky_lantern.gdshader, `shape`). Made once.
static func atlas() -> ImageTexture:
	if _atlas == null:
		var img := Image.create_empty(SIDE * LEANS, SIDE * ROWS.size(), false, Image.FORMAT_RGBA8)
		# The glow is the same round every one: worked out once.
		var glow := _glow()
		for form in ROWS.size():
			for k in LEANS:
				img.blit_rect(glow, Rect2i(0, 0, SIDE, SIDE), Vector2i(k * SIDE, form * SIDE))
				_draw(img, Vector2i(k * SIDE, form * SIDE), form, k - LEANS / 2)
		_atlas = ImageTexture.create_from_image(img)
	return _atlas


## The glow round a lantern, in soft steps broken by a dither.
static func _glow() -> Image:
	var img := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	var mid := SIDE / 2
	for y in SIDE:
		for x in SIDE:
			var far := Vector2(x, y).distance_to(Vector2(mid, mid + 2)) / GLOW
			var a := pow(clampf(1.0 - far, 0.0, 1.0), 2.2) * GLOW_STRONG
			a = floorf(a * 16.0 + (BAYER[(y % 4) * 4 + x % 4] + 0.5) / 16.0) / 16.0
			if a > 0.0:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, a))
	return img


## Draws shape `form` leaning `slant` (-2..2) over the glow in the square of `img` at `o`.
static func _draw(img: Image, o: Vector2i, form: int, slant: int) -> void:
	var mid := SIDE / 2
	var rows: Array = ROWS[form]
	var top := mid - rows.size() / 2
	for r in rows.size():
		var half: int = rows[r]
		var k := float(r) / (rows.size() - 1)
		var off := roundi(slant * (0.5 - k) * 1.6)
		for dx in range(-half, half + 1):
			var u := float(dx) / half
			# The flame low inside lights the paper round it; the top and the sides are darker.
			var tone := Vector2(u * 0.75, (k - 0.78) * 1.25).length() * 4.4 - 0.4
			if absf(u) > 0.8:
				tone += 0.8
			if form == 0 and r == 5:
				tone += 0.5
			if form == 1 and absi(dx) in [2, 5]:
				tone += 0.7
			if form == 2 and (r == 0 or absi(dx) == half) or r == rows.size() - 1:
				tone = 5.0
			img.set_pixel(o.x + mid + dx + off, o.y + top + r, Color(clampi(roundi(tone), 0, 5) / 5.0, 0.0, 0.0, 1.0))
	if form != 2:
		# The fire on its wire under the paper.
		for y in 2:
			img.set_pixel(o.x + mid + roundi(-slant * 0.8), o.y + top + rows.size() - 1 + y, Color(0.0, 0.0, 0.0, 1.0))
