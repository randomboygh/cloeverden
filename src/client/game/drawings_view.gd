extends RefCounted
## The drawings in chalk, charcoal and ochre (Drawings) as they are drawn on the walls and floors: a mesh a chunk, its points
## flat squares a hair off the surface in the world's material, so light, night and the cuts of the view fall on them as on the
## wall. A point is a little uneven in tone, as chalk on a rough stone, and a washed drawing lets the wall through and has
## lost points. A mesh is made a bit a frame, anew when its chunk's drawings change; the old one stays until it is ready. On
## open ground no drawing shows while snow lies. Owned by Props.

const Drawings := preload("res://src/shared/game/placed/drawings.gd")
const Items := preload("res://src/shared/content/items.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const MeshBuffers := preload("res://src/client/world/mesh_buffers.gd")
const PixelTextures := preload("res://src/client/common/pixel_textures.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")

## Microseconds a frame for the mesh being made, and while the world loads.
const BUDGET := 500
const LOAD_BUDGET := 6000
## How far off its surface a point lies, in points.
const OFF := 0.12
## The share of a drawing left by its stage.
const KEEP: Array[float] = [0.95, 0.66, 0.38]
## The snow lying (Clock.snow) under which the open ground still shows what is drawn on it.
const SNOW := 0.25
## The way right and down of a face as one before it sees it (Drawings.WAYS), and the corner of its cell its first point is at.
const RIGHT: Array[Vector3i] = [Vector3i(-1, 0, 0), Vector3i(0, 0, -1), Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(1, 0, 0)]
const DOWN: Array[Vector3i] = [Vector3i(0, -1, 0), Vector3i(0, -1, 0), Vector3i(0, -1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1)]
const CORNER: Array[Vector3i] = [Vector3i(1, 1, 0), Vector3i(1, 1, 1), Vector3i(0, 1, 1), Vector3i(0, 1, 0), Vector3i(0, 1, 0)]

## The tones of each ink (by its number), the plain one first.
static var _tones := []

var game
var props
## chunk -> its mesh.
var nodes := {}
## The faces not drawn now: the desk shows them itself while somebody draws there (SketchDesk).
var hidden := {}
var _queue := {}
## The chunk being made: its faces left to do and the buffers.
var _job := Vector2i.ZERO
var _faces := []
var _at := 0
var _buffers: MeshBuffers
var _snowed := false


func _init(g, p) -> void:
	game = g
	props = p
	_tones = []


## The colour of a point of ink `ink` at point `x`, `y` of plane `salt` with `keep` of it left over a wall of colour `under`;
## clear when the point is gone.
static func tone(ink: int, x: int, y: int, salt: int, keep: float, under: Color) -> Color:
	var h := noise(x, y, salt)
	if h * 0.6 + noise(floori(x / 3.0), y >> 1, salt + 1) * 0.4 > 0.25 + keep * 0.72:
		return Color.TRANSPARENT
	if _tones.is_empty():
		_read_tones()
	var tones: Array = _tones[ink]
	var c: Color = tones[0] if h < 0.55 else (tones[1] if h < 0.85 else tones[2])
	return c.lerp(under, clampf((1.0 - keep) * 0.8, 0.04, 0.85) + (0.12 if h > 0.6 else 0.0))


static func noise(x: int, y: int, salt: int) -> float:
	var h := (x * 73856093 ^ y * 19349663 ^ salt * 83492791) & 0x7fffffff
	h = ((h ^ h >> 13) * 1274126177) & 0x7fffffff
	return float((h ^ h >> 16) & 1023) / 1024.0


static func _read_tones() -> void:
	_tones = [[]]
	for ink in range(1, Drawings.INKS + 1):
		var item := Drawings.ink_item(ink)
		var list: Array = Items.get_item(item.id).ink_tones.map(func(s: String) -> Color: return Color(s)) if not item.is_empty() else []
		while list.size() < 3:
			list.append(list[-1] if not list.is_empty() else Color.WHITE)
		_tones.append(list)


## The place of point `x`, `y` of face `f` on its endless plane, and the plane's salt: neighbouring faces go on one from another.
static func plane_of(f: Vector4i) -> Vector3i:
	var c := Vector3i(f.x, f.y, f.z) + CORNER[f.w]
	var r := RIGHT[f.w]
	var d := DOWN[f.w]
	var n := Drawings.WAYS[f.w]
	return Vector3i((c.x * r.x + c.y * r.y + c.z * r.z) * Drawings.DOTS, (c.x * d.x + c.y * d.y + c.z * d.z) * Drawings.DOTS,
		c.x * n.x + c.y * n.y + c.z * n.z + f.w * 1009)


func changed(key: Vector2i, _faces_changed := []) -> void:
	_queue[key] = true


## The desk takes the faces `faces` over from the wall (none: gives them back).
func hide(faces: Array) -> void:
	for f: Vector4i in hidden:
		changed(Drawings.key_of(f))
	hidden = {}
	for f: Vector4i in faces:
		hidden[f] = true
		changed(Drawings.key_of(f))


func update() -> void:
	if game.world == null or game.clock == null or game.drawings == null:
		return
	var snowed: bool = game.clock.snow > SNOW
	if snowed != _snowed:
		_snowed = snowed
		for key: Vector2i in game.drawings.chunks:
			_queue[key] = true
	if _queue.is_empty() and _buffers == null:
		return
	var till := Time.get_ticks_usec() + (BUDGET if game.ready_to_play else LOAD_BUDGET)
	while Time.get_ticks_usec() < till:
		if _buffers == null and not _begin():
			return
		if _at < _faces.size():
			_face(_faces[_at])
			_at += 1
		else:
			_show()


func _begin() -> bool:
	for key: Vector2i in _queue:
		var chunk = game.world.chunk_at(key.x * WorldData.CHUNK, key.y * WorldData.CHUNK)
		var faces: Array = game.drawings.faces_in(key)
		if not faces.is_empty() and (chunk == null or not chunk.final):
			continue
		_queue.erase(key)
		_job = key
		_faces = faces
		_at = 0
		_buffers = MeshBuffers.new()
		return true
	return false


## The points of face `f` into the buffers: runs of one tone along a row are one quad.
func _face(f: Vector4i) -> void:
	var had: Array = game.drawings.at(f)
	if had.is_empty() or hidden.has(f):
		return
	var o := Drawings.front(f)
	if f.w == Drawings.TOP and _snowed and not game.placed.covered(o):
		return
	var under: Color = PixelTextures.tint(game.world.get_cell(f.x, f.y, f.z))
	var keep: float = KEEP[clampi(had[1], 0, KEEP.size() - 1)]
	var plane := plane_of(f)
	var r := Vector3(RIGHT[f.w])
	var d := Vector3(DOWN[f.w])
	var n := Vector3(Drawings.WAYS[f.w])
	var base := Vector3(Vector3i(f.x - _job.x * WorldData.CHUNK, f.y, f.z - _job.y * WorldData.CHUNK) + CORNER[f.w]) * Drawings.DOTS + n * OFF
	var tail := Vector2(ChunkMesher.pack(ChunkMesher.NO_TILE, 0, 0), ChunkMesher.NO_TILES)
	var none := Vector2.ZERO
	var points: PackedByteArray = had[0]
	for y in Drawings.DOTS:
		var row := points[y * 2] | points[y * 2 + 1] << 8
		if row == 0:
			continue
		var from := 0
		var run := Color.TRANSPARENT
		for x in Drawings.DOTS + 1:
			var c := Color.TRANSPARENT
			var ink := row >> (x * 2) & 3 if x < Drawings.DOTS else 0
			if ink != 0:
				c = tone(ink, plane.x + x, plane.y + y, plane.z, keep, under)
			if c == run:
				continue
			if run.a > 0.0:
				var a := base + r * from + d * y
				var b := base + r * x + d * y
				_buffers.quad4(a, b, b + d, a + d, n, none, none, none, none, Color(run, 0.5), tail)
			from = x
			run = c


func _show() -> void:
	var node: MeshInstance3D = nodes.get(_job)
	if _buffers.verts.is_empty():
		if node != null:
			node.queue_free()
			nodes.erase(_job)
	else:
		if node == null:
			node = MeshInstance3D.new()
			node.material_override = game.world_mat
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.layers = PixelView.LAYER_THINGS
			node.scale = Vector3.ONE * WorldData.CELL / Drawings.DOTS
			node.position = Vector3(_job.x, 0, _job.y) * WorldData.CHUNK * WorldData.CELL
			game.world_root.add_child(node)
			nodes[_job] = node
		node.mesh = _buffers.to_mesh()
		props.fit(node)
	_buffers = null
	_faces = []


## The boxes the drawings are culled by follow the view (Props.refit_boxes).
func refit() -> void:
	for node: MeshInstance3D in nodes.values():
		props.fit(node)
