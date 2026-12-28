extends Node3D
## Hail lying on the land (the user's pick, decision 323, item 12): white grains gather on the ground, the roofs and
## the stones while it hails and melt away in about a minute after it (Clock.hail_lies says how much of it lies); and
## the stones that hop off the ground as they land. Held and stepped by Effects (`hail_ground`).
## A MultiMesh a chunk of upright clumps of a few grains (particle.gdshader, the shader of the petals under the
## blossoming crowns): each is shown from a share of its own on (`shown`), and its picture runs through the MELT_STEPS
## stages of melting (`flips`), so nothing is laid anew as they gather and melt. The chunks round the view are strewn
## BUDGET_US a frame, the nearest first, by numbers that come of their cells: a chunk come back to has the same grains.

const PixelView := preload("res://src/client/common/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const ParticleShader := preload("res://shaders/particle.gdshader")

const PX := 1.0 / 16.0
const CELL := WorldData.CELL
const BUDGET_US := 500
## Seconds after which the chunks laid are looked over for what was dug or built in them.
const LOOK_AGAIN := 3.0
## Clumps to a cell of open ground, and the share of them left under a crown: it holds most of the stones.
const DENSE := 2.7
const UNDER_CROWN := 0.35
## The share of them on a bare place against a drift, where the stones have rolled together; what a steep roof holds
## of them; and how many more lie at the foot of a step or a wall.
const THIN := 0.16
const STEEP := 0.35
const FOOT := 1.1
## No hail lies this near a burning fire (cells).
const WARM := 3.6
## The pictures of a clump, SIZE pixels, its foot in the middle below: CLUMPS of them, made by numbers (_picture), each in
## MELT_STEPS stages of melting side by side; an instance may show its own mirrored.
const SIZE := Vector2i(12, 8)
const CLUMPS := 40
const MELT_STEPS := 4
## A stone's pictures from the largest to the smallest (x lit, h its light, o its shaded foot), each melting into the next.
const STONES := [
	["hxx", "xxx", ".oo"],
	["hx", "xx", "oo"],
	["xx", "oo"],
	["x", "o"],
	["x"],
	["o"],
]
const AROUND: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1),
	Vector2i(1, -1), Vector2i(-1, -1)]
## Hopping stones at once in the hardest hail.
const HOPS := 90
const HOP_FROM := 7

## The world the hail lies in (WorldData), given by Effects.
var world
## The fires burning (Effects.fires, each its place in `at`).
var fires := []
## Microseconds a frame the strewing may take (a film's own is longer).
var budget := BUDGET_US
var hops: CPUParticles3D
var _material: ShaderMaterial
var _quad: QuadMesh
## Chunk key -> its MultiMeshInstance3D, with the hash of the cells it was strewn over in its meta `cells`.
var _laid := {}
## The chunk being strewn, the column it has come to and what is laid so far.
var _key := Vector2i.ZERO
var _col := -1
var _buf := PackedFloat32Array()
var _cells := 0
var _todo: Array[Vector2i] = []
var _home := Vector2i.MAX
var _since := 0.0
var _melt := 0.0
var _shown := true
var _given := Vector3(-1.0, -1.0, -1.0)
## Where the stones lie thick and where thin: no two places alike.
var _lie := FastNoiseLite.new()


## `emitter` the hops' particles (Effects.hail_hops), null for what does not hop (AshFall).
func _init(emitter: CPUParticles3D) -> void:
	hops = emitter


func _ready() -> void:
	_lie.frequency = 0.045
	_draw_with(_picture(), CLUMPS * MELT_STEPS, SIZE, 1.35)
	hops.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	hops.direction = Vector3.UP
	hops.spread = 35.0
	hops.initial_velocity_min = 1.6
	hops.initial_velocity_max = 3.2
	hops.gravity = Vector3(0.0, -16.0, 0.0)
	hops.color = Color(0.94, 0.97, 1.0)


## Makes what every clump is drawn with: `picture` of `frames` pictures `size` pixels each side by side.
func _draw_with(picture: ImageTexture, frames: int, size: Vector2i, brightness: float) -> void:
	_material = ShaderMaterial.new()
	_material.shader = ParticleShader
	_material.set_shader_parameter("shape", picture)
	_material.set_shader_parameter("frames", frames)
	_material.set_shader_parameter("sky_only", 1.0)
	_material.set_shader_parameter("shown", 0.0)
	_material.set_shader_parameter("fogged", 1.0)
	_material.set_shader_parameter("brightness", brightness)
	_quad = QuadMesh.new()
	_quad.size = Vector2(size) * PX
	_quad.center_offset = Vector3(0.0, size.y * 0.5 * PX, 0.0)
	_quad.material = _material


static func _picture() -> ImageTexture:
	var img := Image.create_empty(SIZE.x * CLUMPS * MELT_STEPS, SIZE.y, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for c in CLUMPS:
		# A lone stone, a few strewn wide, or a heap close together.
		var n: int = [1, 2, 2, 3, 4, 4, 5, 7][c % 8]
		var spread := rng.randf_range(0.28, 0.5) if n > 3 else rng.randf_range(0.3, 0.5)
		var stones := []
		for i in n:
			var kind: int = [0, 1, 1, 2, 2, 2, 3, 3, 3, 3, 3, 3, 4, 4, 4, 4, 4, 4, 4, 5][rng.randi() % 20]
			var at := Vector2(SIZE) * 0.5 + Vector2(rng.randf_range(-1.0, 1.0) * SIZE.x, rng.randf_range(-1.0, 1.0) * SIZE.y) * spread
			stones.append([Vector2i(at), kind, rng.randf_range(0.7, 1.5)])
		# The nearer ones over the farther.
		stones.sort_custom(func(p: Array, q: Array) -> bool: return p[0].y < q[0].y)
		for s in MELT_STEPS:
			for one: Array in stones:
				var kind: int = one[1] + roundi(s * float(one[2]))
				if kind < STONES.size():
					_stone(img, Rect2i((c * MELT_STEPS + s) * SIZE.x, 0, SIZE.x, SIZE.y), one[0], STONES[kind])
	return ImageTexture.create_from_image(img)


## Draws `stone` (a picture of STONES) with its foot at `at` in part `part` of `img`.
static func _stone(img: Image, part: Rect2i, at: Vector2i, stone: Array) -> void:
	for y in stone.size():
		for x in str(stone[y]).length():
			var p := part.position + at + Vector2i(x, y - stone.size() + 1)
			if not part.has_point(p):
				continue
			match stone[y][x]:
				"h":
					img.set_pixelv(p, Color(1, 1, 1))
				"x":
					img.set_pixelv(p, Color(0.94, 0.96, 0.99))
				"o":
					img.set_pixelv(p, Color(0.68, 0.75, 0.86))


## `view` the screen-plane centre, `ground` the height the player stands on, `light` the open sky's (Effects), `on`
## the effects setting; the stones hop only for one `outside`.
func update(delta: float, view: Vector2, ground: float, clock, light: float, on: bool, outside: bool) -> void:
	var lies: float = clock.hail_lies
	hops.emitting = outside and clock.hail > 0.3 and not hops.emission_points.is_empty()
	if world == null or not on or lies <= 0.0 and clock.hail < 0.02:
		_show(false)
		if _home != Vector2i.MAX:
			_clear()
		return
	_show(lies > 0.0)
	# Melting goes by how little is left; stones falling anew are whole ones.
	_melt = move_toward(_melt, 0.0, delta * 0.5) if clock.hail > 0.1 else maxf(_melt, 1.0 - lies)
	var now := Vector3(snappedf(lies, 0.01), snappedf(_melt * (MELT_STEPS + 0.6), 0.05), light)
	if now != _given:
		_given = now
		# The most of them stay till the melting is well on: they grow smaller first.
		_material.set_shader_parameter("shown", now.x if clock.hail > 0.1 else pow(now.x, 0.6))
		_material.set_shader_parameter("flips", minf(now.y, MELT_STEPS - 0.01))
		_material.set_shader_parameter("light", maxf(light, 0.12))
	_since += delta
	var at := PixelView.world_at(view, ground)
	var mid: Vector2i = world.chunk_key(floori(at.x / CELL), floori(at.z / CELL))
	if mid != _home or _since > LOOK_AGAIN:
		_look(at, mid)
	var until := Time.get_ticks_usec() + budget
	while Time.get_ticks_usec() < until and _next():
		pass


## (Set only as it changes: «Что рисуется» may hide it.)
func _show(on: bool) -> void:
	if on != _shown:
		_shown = on
		visible = on


func _clear() -> void:
	for n: Node in _laid.values():
		n.queue_free()
	_laid = {}
	_todo.clear()
	_col = -1
	_home = Vector2i.MAX
	_melt = 0.0
	if hops != null:
		hops.emission_points = PackedVector3Array()


## Which chunks round `at` are still to be strewn, or strewn anew as their cells have changed.
func _look(at: Vector3, mid: Vector2i) -> void:
	_home = mid
	_since = 0.0
	# (A test's is in no tree.)
	var size := (get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(640.0, 360.0)) * PX * 0.5
	var half := Vector2(size.x + 2.0, size.y / maxf(PixelView.squash, 0.3) + 4.0)
	var reach := Vector2(absf(PixelView.right.x) * half.x + absf(PixelView.up.x) * half.y,
		absf(PixelView.right.y) * half.x + absf(PixelView.up.y) * half.y) / CELL
	var c := Vector2(at.x, at.z) / CELL
	var a: Vector2i = world.chunk_key(floori(c.x - reach.x), floori(c.y - reach.y))
	var b: Vector2i = world.chunk_key(floori(c.x + reach.x), floori(c.y + reach.y))
	var keep := Rect2i(a, b - a + Vector2i.ONE)
	for key: Vector2i in _laid.keys():
		if not keep.has_point(key):
			_laid[key].queue_free()
			_laid.erase(key)
	_todo.clear()
	for z in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			var key := Vector2i(x, z)
			if world.chunks.has(key) and not (_col >= 0 and key == _key) and (not _laid.has(key) or _laid[key].get_meta(&"cells") != _cells_of(key)):
				_todo.append(key)
	# The nearest last: they are taken from the end.
	_todo.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return mid.distance_squared_to(p) > mid.distance_squared_to(q))


func _cells_of(key: Vector2i) -> int:
	var c = world.chunks[key]
	return hash([c.air, world.form_chunks.get(key, {}).size(), PixelView.up, fires.size()])


## Strews the next column; false when all are done.
func _next() -> bool:
	if _col < 0:
		if _todo.is_empty():
			return false
		_key = _todo.pop_back()
		if not world.chunks.has(_key):
			return true
		_col = 0
		_cells = _cells_of(_key)
		_buf = PackedFloat32Array()
	_strew(_key.x * WorldData.CHUNK + _col % WorldData.CHUNK, _key.y * WorldData.CHUNK + _col / WorldData.CHUNK)
	_col += 1
	if _col == WorldData.CHUNK * WorldData.CHUNK:
		_col = -1
		_lay()
	return true


func _lay() -> void:
	var node: MultiMeshInstance3D = _laid.get(_key)
	if node == null:
		node = MultiMeshInstance3D.new()
		node.multimesh = MultiMesh.new()
		node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		node.multimesh.use_colors = true
		node.multimesh.use_custom_data = true
		node.multimesh.mesh = _quad
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin = 64.0
		add_child(node)
		_laid[_key] = node
	node.set_meta(&"cells", _cells)
	var from := PackedVector3Array()
	for k in range(0, _buf.size(), 20 * HOP_FROM):
		from.append(Vector3(_buf[k + 3], _buf[k + 7], _buf[k + 11]))
	node.set_meta(&"hops", from)
	_hop_from_laid()
	node.multimesh.instance_count = _buf.size() / 20
	if not _buf.is_empty():
		node.multimesh.buffer = _buf


## Whether the surf runs over column (`x`, `z`) with its top at `y`: land level with the sea near it (WaterMesher.SURF_OUT).
func _washed(x: int, y: int, z: int) -> bool:
	if y != world.sea_level + 1:
		return false
	for far: int in [3, 6, 9, 12]:
		for d: Vector2i in AROUND:
			if world.water_col(x + d.x * far, z + d.y * far) != 0:
				return true
	return false


## The clumps on column (`x`, `z`).
func _strew(x: int, z: int) -> void:
	var y: int = world.surface_y(x, z)
	if y <= 0:
		return
	var h := hash(Vector2i(x, z))
	# Thicker in some places than in others, a few cells across.
	var drift := 0.5 + 0.9 * _lie.get_noise_2d(x, z) + 0.6 * _lie.get_noise_2d(x * 3.7 + 500.0, z * 3.7)
	# Cell by cell now none, now many: an even number each would show the cells.
	var luck := (h >> 10 & 255) / 255.0
	var want := DENSE * lerpf(THIN, 1.0, smoothstep(0.25, 0.95, drift)) * 2.2 * luck * luck
	var cube: bool = world.form_at(x, y - 1, z) == WorldData.FORM_CUBE
	if not cube:
		want *= STEEP
	for d: Vector2i in WorldData.SIDES:
		if world.surface_y(x + d.x, z + d.y) > y:
			want += FOOT
			break
	if world.leaf_col(x, z) != 0:
		want *= UNDER_CROWN
	var n := floori(want) + (1 if (h & 1023) / 1024.0 < want - floorf(want) else 0)
	if n == 0:
		return
	# What is asked for only where some would lie: most columns have none.
	if Biomes.sandstorms(world.biome_at(x, z)) or _washed(x, y, z):
		return
	for f: Dictionary in fires:
		if Vector2(x - f.at.x / CELL, z - f.at.z / CELL).length() < WARM + (h >> 18 & 255) / 255.0:
			return
	var m: int = world.get_cell(x, y - 1, z)
	if world.log_col(x, z) & (1 << (y - 1)) != 0 or Mat.shader_bits[m] >> Mat.GLOW_SHIFT & 15 != 0:
		return
	var flat: bool = cube and world.slope_mask(x, y - 1, z) == WorldData.FULL
	for i in n:
		h = hash(h + i)
		var fx := x + (h & 255) / 256.0
		var fz := z + (h >> 8 & 255) / 256.0
		var high: float = y * CELL if flat else world.ground_height(fx, fz) * CELL
		if high <= 0.0:
			continue
		if not flat and world.ground_height(fx - PixelView.up.x * 0.4, fz - PixelView.up.y * 0.4) * CELL > high + 0.1:
			# A slope that falls away from the eye: seen edge on, its clumps would stand in a white line over its ridge.
			continue
		var tone := 0.8 + 0.2 * (h >> 16 & 15) / 15.0
		_buf.append_array([1.0 if h & 1 else -1.0, 0.0, 0.0, fx * CELL, 0.0, 1.0, 0.0, high + 0.02, 0.0, 0.0, 1.0, fz * CELL,
			tone * 0.97, tone, minf(1.0, tone * 1.04), 1.0,
			(h >> 20 & 1023) / 1024.0, 0.55 + 0.45 * (hash(h) & 255) / 255.0, ((hash(h + 7) & 0xffff) % CLUMPS + 0.02) / CLUMPS, 0.0])


## The stones hop where clumps lie, one in HOP_FROM of them, in all the chunks laid.
func _hop_from_laid() -> void:
	if hops == null:
		return
	var points := PackedVector3Array()
	for n: Node in _laid.values():
		points.append_array(n.get_meta(&"hops"))
	hops.emission_points = points
