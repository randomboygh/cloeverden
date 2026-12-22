extends Node3D
## The peaceful circle round the start (Land.peace, queue 2щ item 3) as the ground shows it: pale stones along its
## border, each with the blue line round it that a player nobody may hit has (the user's picks, 2026-12-22), and in the
## build mode the start's own land, where nothing is built nor dug (Peace.keeps), lit red. Both are laid a little a frame:
## the stones of a chunk once it is drawn (on_painted), so the nearest to the player first, and again where the ground
## under one changes (on_cell_changed) or a thing is set down there or taken away (on_thing). Tall grass is drawn low
## round the stones (WorldData.low_grass). `game` is the Main node.

const WorldData := preload("res://src/shared/world/world_data.gd")
const PixelView := preload("res://src/client/view/pixel_view.gd")
const PlanGhost := preload("res://src/client/view/plan_ghost.gd")
const VoxelModel := preload("res://src/client/view/voxel_model.gd")
const VoxelContour := preload("res://src/client/view/voxel_contour.gd")
const MeshBuffers := preload("res://src/client/world/mesh_buffers.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")

const CELL := WorldData.CELL
## About how far apart the stones lie, in cells, and how long a frame may lay them, in microseconds (one chunk's at least).
const APART := 3.4
const LAY_US := 200
## The stones' shapes, taken in turn: half their length (east to west: they lie across the picture in the view the camera
## begins at) and half their width at the foot, their height, and how far a voxel up leans to the east, in voxels; and
## their shades from the foot up, a voxel in four a shade off.
const SHAPES := [[5.4, 2.4, 4, 0.35], [4.2, 2.1, 3, -0.3], [6.2, 2.7, 4, -0.45]]
const SHADES := [Color("#767062"), Color("#8a8375"), Color("#a0998a"), Color("#b2ab9c"), Color("#beb7a8")]
const VOXEL := 1.0 / 16.0
## Where a stone may lie, the first that is level and free: on the border, a step out of it or into it, a step along it.
const BESIDE := [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(-1.0, 0.0), Vector2(0.0, 1.0), Vector2(0.0, -1.0)]
## How far from its middle a stone reaches over the ground, how much the ground under it may rise for the place to be
## level, and how deep its foot is in the water, in cells.
const HALF := 0.35
const LEVEL := 0.3
const DEEP := 0.25
## How far round a stone's place the tall grass is drawn low, and how far none at all is, in cells (to the middle of a
## column).
const MOWN := 1.2
const BARE := 0.75
## No place for a stone (_place).
const NONE := Vector3.INF
## The start's own land in the build mode: its light, how many cells of it are lit a frame, and how near the start
## the player must be for it to show (cells).
const KEPT_TINT := Color(1.0, 0.22, 0.18, 0.26)
const KEPT_A_FRAME := 24
const KEPT_SEEN := 64.0

var game
## The stones of each chunk drawn (chunk key -> MeshInstance3D), a mesh a chunk as what lies on the ground is
## (Props.show_drops): a stone apiece is a draw call each, in the view and in the sun's shadow, and many instances of one
## (MultiMesh) want programs of the world's shader of their own, a stop of seconds in a phone's browser.
var _stones := {}
## The faces of a stone of each shape as it is and turned half round (SHAPES by two), in world units, its middle at the
## foot; made with the first circle.
var _faces: Array[MeshBuffers] = []
## The circle they lie round (its middle's x and z, its radius, in cells), their places on its border (cells), where each
## lies now (world units, its middle at the foot; NONE for nowhere), those in each chunk, and the chunks whose stones are
## to be laid.
var _circle := Vector3.ZERO
var _places := PackedVector2Array()
var _lies := PackedVector3Array()
var _in_chunk := {}
var _left: Array[Vector2i] = []
## The start's own land: its cells, those not lit yet, the sheets of those that are; whether it must be looked at anew.
var _kept := MeshInstance3D.new()
var _kept_material := PlanGhost.stroke_material()
var _kept_cells := {}
var _kept_left: Array[Vector3i] = []
var _kept_sheets := []
var _kept_stale := true


func _init(g) -> void:
	game = g
	_kept.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_kept.extra_cull_margin = 16.0
	_kept.visible = false
	add_child(_kept)


func _process(_delta: float) -> void:
	look()
	if not _left.is_empty():
		_lay_some()
	_step_kept(game.land.peace, game.player.position)


## Takes the circle as the land has it now; called before the first chunk is built too, for its grass.
func look() -> void:
	var peace = game.land.peace
	var circle := Vector3(peace.spots[0].x, peace.spots[0].y, peace.radius()) if peace.on() else Vector3.ZERO
	if circle != _circle:
		_set_circle(circle)


## A cell of the ground changed (ChunkStreamer.cell_changed): what lies over it is laid again.
func on_cell_changed(cell: Vector3i) -> void:
	var peace = game.land.peace
	if peace.keeps_any(cell - Vector3i.ONE, cell + Vector3i.ONE):
		_kept_stale = true
	_look_again(Vector2(cell.x + 0.5, cell.z + 0.5))


## Thing `e` was set down or taken away (Placed): a stone gives way to it, or lies there again.
func on_thing(e: Dictionary) -> void:
	_look_again(Vector2(e.cell.x + 1.0, e.cell.z + 1.0))


## Chunk `key` came or its ground was made anew (ChunkStreamer.painted; `leaves_only`: only its crowns).
func on_painted(_w, key: Vector2i, leaves_only: bool) -> void:
	if leaves_only:
		return
	var peace = game.land.peace
	var low := key * WorldData.CHUNK
	if peace.keeps_any(Vector3i(low.x, 0, low.y), Vector3i(low.x + WorldData.MASK, 0, low.y + WorldData.MASK)):
		_kept_stale = true
	if _in_chunk.has(key) and not _left.has(key):
		_left.append(key)


## Chunk `key` is drawn no more (ChunkStreamer.chunk_freed), nor are the stones on it.
func on_freed(key: Vector2i) -> void:
	_left.erase(key)
	for i: int in _in_chunk.get(key, []):
		_lies[i] = NONE
	_take_up(key)


## The camera turns or tilts (ChunkStreamer.boxes_refit): the stones are culled as the view shows them.
func refit() -> void:
	for node: MeshInstance3D in _stones.values():
		_fit(node)


## Takes `circle` for the one whose border is shown: its stones are laid on the chunks drawn, the rest with theirs.
func _set_circle(circle: Vector3) -> void:
	_circle = circle
	for key: Vector2i in _stones.keys():
		_take_up(key)
	_places.clear()
	_in_chunk.clear()
	var count := maxi(SHAPES.size(), roundi(TAU * circle.z / APART)) if circle.z > 0.0 else 0
	if _faces.is_empty() and count > 0:
		_make_faces()
	_lies.resize(count)
	_lies.fill(NONE)
	for i in count:
		var at := Vector2(circle.x, circle.y) + _way(i, count) * circle.z
		_places.append(at)
		var key := WorldData.chunk_key(floori(at.x), floori(at.y))
		if not _in_chunk.has(key):
			_in_chunk[key] = []
		_in_chunk[key].append(i)
	_left.assign(_in_chunk.keys())
	_lower_grass()


## Has the tall grass drawn low round the stones' places, and the chunks drawn already drawn anew where that changes.
func _lower_grass() -> void:
	var low := {}
	for at in _places:
		for z in range(floori(at.y - MOWN), floori(at.y + MOWN) + 1):
			for x in range(floori(at.x - MOWN), floori(at.x + MOWN) + 1):
				var far := at.distance_to(Vector2(x + 0.5, z + 0.5))
				if far < MOWN:
					low[Vector2i(x, z)] = far > BARE
	var was: Dictionary = game.world.low_grass
	game.world.low_grass = low
	var keys := {}
	for cols: Dictionary in [was, low]:
		for col: Vector2i in cols:
			keys[WorldData.chunk_key(col.x, col.y)] = true
	for key: Vector2i in keys:
		game.chunks.remesh_chunk(key)


## The way out over the border at stone `i` of `count`.
static func _way(i: int, count: int) -> Vector2:
	return Vector2.from_angle(TAU * i / count)


## Lays the stones to be laid for LAY_US microseconds.
func _lay_some() -> void:
	var till := Time.get_ticks_usec() + LAY_US
	while not _left.is_empty():
		_lay(_left.pop_front())
		if Time.get_ticks_usec() > till:
			break


## Lays the stones of chunk `key` if it is drawn, their mesh made anew where one of them lies elsewhere now.
func _lay(key: Vector2i) -> void:
	if not game.chunks.is_shown(key):
		return
	var moved := false
	var lying: Array[int] = []
	for i: int in _in_chunk[key]:
		var at := _place(i)
		moved = moved or at != _lies[i]
		_lies[i] = at
		if at != NONE:
			lying.append(i)
	if not moved:
		return
	_take_up(key)
	if lying.is_empty():
		return
	var node := MeshInstance3D.new()
	node.position = _lies[lying[0]]
	var faces := MeshBuffers.new()
	for i in lying:
		faces.append(_lies[i] - node.position, _faces[i % SHAPES.size() * 2 + i / 2 % 2])
	node.mesh = faces.to_mesh()
	node.material_override = game.world_mat
	node.layers = PixelView.LAYER_THINGS
	_fit(node)
	add_child(node)
	_stones[key] = node


## Frees the stones drawn on chunk `key`.
func _take_up(key: Vector2i) -> void:
	if _stones.has(key):
		_stones[key].queue_free()
		_stones.erase(key)


## Whether anything within a stone's reach of the border changed at column point `at` (cells): the stones by it are laid
## again.
func _look_again(at: Vector2) -> void:
	var from := at - Vector2(_circle.x, _circle.y)
	if _places.is_empty() or absf(from.length() - _circle.z) > APART:
		return
	var here := roundi(from.angle() / TAU * _places.size())
	for k in range(-1, 2):
		var by := _places[posmod(here + k, _places.size())]
		var key := WorldData.chunk_key(floori(by.x), floori(by.y))
		if not _left.has(key):
			_left.append(key)


## Where stone `i` lies (world units, its middle at the foot): at its place on the border or, where that is taken or steep,
## beside it (BESIDE); on open water at its face. NONE where there is no room for it or no ground yet.
func _place(i: int) -> Vector3:
	var out := _way(i, _places.size())
	var steep := NONE
	for step: Vector2 in BESIDE:
		var p := _places[i] + out * step.x + out.orthogonal() * step.y
		var x := floori(p.x)
		var z := floori(p.y)
		var chunk = game.world.chunk_at(x, z)
		if chunk == null or not chunk.final:
			continue
		var y: int = game.world.surface_y(x, z)
		if y < 0:
			return _snap(Vector3(p.x, _water_top(x, z) - DEEP, p.y))
		if game.world.drawn_wood(Vector2i(x, z)) or not game.world.is_natural(x, y - 1, z) or not game.placed.bare(Vector3i(x, y, z)):
			continue
		var low := INF
		var high := -INF
		for corner: Vector2 in [Vector2(-HALF, -HALF), Vector2(HALF, -HALF), Vector2(-HALF, HALF), Vector2(HALF, HALF)]:
			var h: float = game.world.ground_height(p.x + corner.x, p.y + corner.y)
			low = minf(low, h)
			high = maxf(high, h)
		if low >= 0.0 and high - low <= LEVEL:
			return _snap(Vector3(p.x, low, p.y))
		if steep == NONE:
			var h: float = game.world.ground_height(p.x, p.y)
			steep = _snap(Vector3(p.x, maxf(low, h - LEVEL), p.y))
	return steep


## Point `at` (cells) in world units, on the voxels' grid, so the stone is drawn a pixel a voxel as the things are.
static func _snap(at: Vector3) -> Vector3:
	return (at * CELL).snapped(Vector3.ONE * VOXEL)


## How high the open water of column (x, z) stands.
func _water_top(x: int, z: int) -> float:
	var y := WorldData.top_level(game.world.water_col(x, z))
	return y + game.world.water_top(y) if y >= 0 else 0.0


## Culls a chunk's stones by the box of what they draw as the view shows it (Props.fit).
static func _fit(node: MeshInstance3D) -> void:
	var box := node.mesh.get_aabb()
	box = PixelView.sheared_box(AABB(box.position + node.position, box.size), 0.5)
	node.custom_aabb = AABB(box.position - node.position, box.size)


## Makes the faces of the stones (_faces).
func _make_faces() -> void:
	for shape: Array in SHAPES:
		var faces: MeshBuffers = stone(shape).merged_faces()
		for turn in 2:
			var way := Basis(Vector3.UP, turn * PI)
			var turned := MeshBuffers.new()
			turned.verts = Transform3D(way.scaled(Vector3.ONE * VOXEL), Vector3.ZERO) * faces.verts
			turned.normals = Transform3D(way, Vector3.ZERO) * faces.normals
			turned.uvs = faces.uvs
			turned.uv2s = VoxelContour.turned(faces.uv2s, turn * 4)
			turned.colors = faces.colors
			turned.indices = faces.indices
			_faces.append(turned)


## A low stone of shape `shape` (SHAPES) with the blue line round it (VoxelModel.line).
static func stone(shape: Array) -> VoxelModel:
	var model := VoxelModel.new()
	model.line = UiStyle.COLD
	for y: int in shape[2]:
		var k := sqrt(1.0 - pow(float(y) / shape[2], 2.0) * 0.8)
		for x in range(-8, 8):
			for z in range(-8, 8):
				if pow(absf(x + 0.5 - shape[3] * y) / (shape[0] * k), 2.6) + pow(absf(z + 0.5) / (shape[1] * k), 2.6) > 1.0:
					continue
				var off := posmod(hash(Vector3i(x, y, z)), 24)
				var shade: int = y + SHADES.size() - 1 - shape[2] + (1 if off < 2 else (-1 if off < 6 else 0))
				model.set_voxel(Vector3i(x, y, z), SHADES[clampi(shade, 0, SHADES.size() - 1)])
	return model


## Lights the start's own land red while the build mode is on and the player (at `p`) by it, KEPT_A_FRAME cells of it a
## frame; what was lit before shows until all of it is lit anew.
func _step_kept(peace, p: Vector3) -> void:
	_kept.visible = peace.on() and game.build != null and game.build.on and peace.depth(p) > peace.radius() - KEPT_SEEN
	if not _kept.visible:
		return
	if _kept_stale:
		_kept_stale = false
		_find_kept(peace)
	elif _kept_left.is_empty():
		return
	for i in mini(KEPT_A_FRAME, _kept_left.size()):
		PlanGhost.lay_sheet(_kept_sheets, _kept_left.pop_back(), _kept_cells, KEPT_TINT, game.world)
	if _kept_left.is_empty():
		_kept.mesh = PlanGhost.sheet_mesh(_kept_sheets, _kept_material)
		_kept_sheets = []


## Finds the cells of the start's own land the ground shows.
func _find_kept(peace) -> void:
	_kept_cells = {}
	var r := ceili(peace.KEPT)
	for spot: Vector2 in peace.spots:
		for z in range(floori(spot.y) - r, floori(spot.y) + r + 1):
			for x in range(floori(spot.x) - r, floori(spot.x) + r + 1):
				var c := Vector3i(x, game.world.surface_y(x, z) - 1, z)
				if c.y >= 0 and peace.keeps(c):
					_kept_cells[c] = true
	_kept_left.assign(_kept_cells.keys())
	_kept_sheets = PlanGhost.sheet_arrays()
