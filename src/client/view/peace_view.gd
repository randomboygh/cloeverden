extends Node3D
## The peaceful circle round the start (Land.peace, queue 2щ item 3) as the ground shows it: its border while the
## player is near it, from inside and from outside alike, fading away from them; in the build mode the start's own
## land too, where nothing is built nor dug (Peace.keeps). Both are laid over the ground a little a frame, the border
## an arc at a time and the nearest to the player first, and again where the ground under them changes
## (on_cell_changed) or comes (on_painted). `game` is the Main node.

const WorldData := preload("res://src/shared/world/world_data.gd")
const PeaceShader := preload("res://shaders/peace.gdshader")
const PlanGhost := preload("res://src/client/view/plan_ghost.gd")
const VoxelModel := preload("res://src/client/view/voxel_model.gd")

const CELL := WorldData.CELL
## How high over the ground the border's line runs and half its width with its dark edges, in cells.
const LIFT := 0.06
const HALF := 0.255
## The border goes in arcs of ARC straight pieces, each about PIECE cells long.
const PIECE := 0.5
const ARC := 12
## How near the border the player must be for it to show, and how far from them it is still whole (cells).
const SEEN := 16.0
const WHOLE := 7.0
## How far from a changed cell the ground's slopes may change with it, in cells.
const TOUCHED := 2.0
## No ground there yet (_on_ground).
const NONE := Vector3.INF
## The start's own land in the build mode: its light, how many cells of it are lit a frame, and how near the start
## the player must be for it to show (cells).
const KEPT_TINT := Color(1.0, 0.22, 0.18, 0.26)
const KEPT_A_FRAME := 24
const KEPT_SEEN := 64.0

## The look being shown (the draft's variants): "line", "dash", "stones".
static var look := "line"

var game
var _line := MeshInstance3D.new()
var _mesh := ArrayMesh.new()
var _material := ShaderMaterial.new()
var _stones: MultiMeshInstance3D
## The circle the arcs are of (its middle's x and z, its radius, in cells), how many arcs go round it and how many of
## them to each side of the player's own may be near them.
var _circle := Vector3.ZERO
var _count := 0
var _reach := 0
## The arcs laid over the ground near the player (number, clockwise from the east -> the points of its strip), those
## to be laid again, the player's own arc as last looked at, and whether every arc near is laid.
var _arcs := {}
var _stale := {}
var _here := 0
var _settled := false
var _uvs := PackedVector2Array()
## The start's own land: its cells, those not lit yet, the sheets of those that are; whether it must be looked at anew.
var _kept := MeshInstance3D.new()
var _kept_material := PlanGhost.stroke_material()
var _kept_cells := {}
var _kept_left: Array[Vector3i] = []
var _kept_sheets := []
var _kept_stale := true


func _init(g) -> void:
	game = g
	_material.shader = PeaceShader
	_line.mesh = _mesh
	_line.material_override = _material
	for i in ARC:
		for corner: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(-1, 0), Vector2i(1, 1), Vector2i(-1, 1)]:
			_uvs.append(Vector2(corner.x, float(i + corner.y) / ARC))
	for m: MeshInstance3D in [_line, _kept]:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.extra_cull_margin = 16.0
		m.visible = false
		add_child(m)


func _process(_delta: float) -> void:
	var peace = game.land.peace
	var p: Vector3 = game.player.position
	_step_kept(peace, p)
	var near: bool = peace.on() and absf(peace.depth(p)) < SEEN
	_line.visible = near and look != "stones"
	if _stones != null:
		_stones.visible = peace.on() and look == "stones"
	if not near:
		return
	_material.set_shader_parameter("seen_from", Vector2(p.x, p.z))
	_material.set_shader_parameter("dashed", look == "dash")
	var circle := Vector3(peace.spots[0].x, peace.spots[0].y, peace.radius())
	if circle != _circle:
		_set_circle(circle)
	_step_arcs(Vector2(p.x, p.z) / CELL)


## A cell of the ground changed (ChunkStreamer.cell_changed): what lies over it is laid again.
func on_cell_changed(cell: Vector3i) -> void:
	var peace = game.land.peace
	if peace.keeps_any(cell - Vector3i.ONE, cell + Vector3i.ONE):
		_kept_stale = true
	var from := Vector2(cell.x + 0.5 - _circle.x, cell.z + 0.5 - _circle.y)
	if _count == 0 or absf(from.length() - _circle.z) > TOUCHED:
		return
	var at := from.angle() / TAU * _count
	var side := TOUCHED / (PIECE * ARC)
	for n in range(floori(at - side), floori(at + side) + 1):
		_stale[posmod(n, _count)] = true
	_settled = false


## Chunk `key` came or its ground was made anew (ChunkStreamer.painted; `leaves_only`: only its crowns).
func on_painted(_w, key: Vector2i, leaves_only: bool) -> void:
	if leaves_only:
		return
	var peace = game.land.peace
	var low := key * WorldData.CHUNK
	if peace.keeps_any(Vector3i(low.x, 0, low.y), Vector3i(low.x + WorldData.MASK, 0, low.y + WorldData.MASK)):
		_kept_stale = true
	var area := Rect2(low, Vector2.ONE * WorldData.CHUNK).grow(PIECE * ARC)
	for n: int in _arcs:
		if area.has_point(Vector2(_circle.x, _circle.y) + Vector2.from_angle(TAU * (n + 0.5) / _count) * _circle.z):
			_stale[n] = true
			_settled = false


## Takes `circle` for the one whose border is shown: none of its arcs is laid yet.
func _set_circle(circle: Vector3) -> void:
	_circle = circle
	_count = maxi(4, roundi(TAU * circle.z / (PIECE * ARC)))
	_reach = mini(_count / 2, ceili(asin(minf(1.0, SEEN / circle.z)) / TAU * _count))
	_arcs.clear()
	_stale.clear()
	_settled = false
	if look == "stones":
		_set_stones()


## Lays one arc of the border over the ground: of those near the player (at `p`, cells) not laid yet or over changed
## ground the nearest; those left behind are let go.
func _step_arcs(p: Vector2) -> void:
	var here := floori((p - Vector2(_circle.x, _circle.y)).angle() / TAU * _count)
	if _settled and here == _here:
		return
	_here = here
	_settled = true
	var changed := false
	for n: int in _arcs.keys():
		if absi(posmod(n - here + _count / 2, _count) - _count / 2) > _reach:
			_arcs.erase(n)
			changed = true
	for i in 2 * _reach + 1:
		var n := posmod(here + ((i + 1) / 2 if i % 2 == 1 else -i / 2), _count)
		if _arcs.has(n) and not _stale.has(n):
			continue
		_settled = false
		var strip := _strip(n)
		if not strip.is_empty():
			_arcs[n] = strip
			_stale.erase(n)
			changed = true
			break
	if changed:
		_show_arcs()


## The points of arc `n`'s strip over the ground, two triangles a piece; none while some of its ground is yet to come.
func _strip(n: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	var inner := NONE
	var outer := NONE
	for i in ARC + 1:
		var way := Vector2.from_angle(TAU * (n * ARC + i) / (_count * ARC))
		var a := _on_ground(way * (_circle.z - HALF))
		var b := _on_ground(way * (_circle.z + HALF))
		if a == NONE or b == NONE:
			return PackedVector3Array()
		if i > 0:
			out.append_array(PackedVector3Array([inner, outer, b, inner, b, a]))
		inner = a
		outer = b
	return out


## The point of the ground, or of the water over it, at `from` the circle's middle (cells), in world units; NONE while
## there is no ground yet.
func _on_ground(from: Vector2) -> Vector3:
	var p := from + Vector2(_circle.x, _circle.y)
	var x := floori(p.x)
	var z := floori(p.y)
	var chunk = game.world.chunk_at(x, z)
	if chunk == null or not chunk.final:
		return NONE
	var y: float = game.world.ground_height(p.x, p.y)
	if y < 0.0:
		y = _water_top(x, z)
	return Vector3(p.x, y + LIFT, p.y) * CELL


## How high the open water of column (x, z) stands, or of the one beside it where the shore's corner is cut.
func _water_top(x: int, z: int) -> float:
	for o: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var y := WorldData.top_level(game.world.water_col(x + o.x, z + o.y))
		if y >= 0:
			return y + game.world.water_top(y)
	return 0.0


## Shows the arcs laid as one mesh.
func _show_arcs() -> void:
	_mesh.clear_surfaces()
	if _arcs.is_empty():
		return
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	for n: int in _arcs:
		points.append_array(_arcs[n])
		uvs.append_array(_uvs)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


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


## Low pale stones along the border, a couple of cells apart.
func _set_stones() -> void:
	if _stones != null:
		_stones.queue_free()
	var r := _circle.z
	var model := VoxelModel.new()
	var pale := [Color("#a8a294"), Color("#968f80"), Color("#bab3a4")]
	for y in 5:
		var half := Vector2(4.2, 3.2) - Vector2(0.35, 0.3) * y * y * 0.45
		for x in range(-5, 6):
			for z in range(-4, 5):
				if pow((x + 0.2) / half.x, 2.0) + pow((z - 0.1) / half.y, 2.0) <= 1.0:
					model.set_voxel(Vector3i(x, y, z), pale[posmod(x * 7 + y * 3 + z * 5, 3)].lightened(0.12 * float(y >= 3)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = model.build_mesh()
	var n := roundi(TAU * r / 3.4)
	mm.instance_count = n
	for i in n:
		var at := _on_ground(Vector2.from_angle(TAU * i / n) * r)
		if at == NONE:
			at = Vector3.DOWN * 100.0
		at.y -= (LIFT + 0.08) * CELL
		var turn := Basis(Vector3.UP, (i % 4) * PI * 0.5).scaled(Vector3.ONE / 16.0 * (0.85 + 0.3 * float((i * 7) % 5) / 4.0))
		mm.set_instance_transform(i, Transform3D(turn, at))
	_stones = MultiMeshInstance3D.new()
	_stones.multimesh = mm
	_stones.material_override = game.world_mat
	_stones.extra_cull_margin = 16.0
	add_child(_stones)
