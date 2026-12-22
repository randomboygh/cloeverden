extends Node3D
## The peaceful circle round the start (Land.peace, queue 2щ item 3) as the ground shows it: its border while the
## player is near it, from inside and from outside alike, fading away from them; in the build mode the start's own
## land too, where nothing is built nor dug (Peace.keeps). `game` is the Main node.

const WorldData := preload("res://src/shared/world/world_data.gd")
const PeaceShader := preload("res://shaders/peace.gdshader")
const PlanGhost := preload("res://src/client/view/plan_ghost.gd")
const VoxelModel := preload("res://src/client/view/voxel_model.gd")

const CELL := WorldData.CELL
## How high over the ground the line runs, how wide it and its dark edges are, how long a piece of it is, in cells.
const LIFT := 0.06
const WIDTH := 0.25
const EDGE := 0.13
const PIECE := 0.5
## How near the border the player must be for it to show (cells), and how far from them it is still whole.
const SEEN := 16.0
const WHOLE := 7.0
const LIGHT := Color("#f3e7cc")
const DARK := Color("#2a1d12")
## The start's own land in the build mode.
const KEPT_TINT := Color(1.0, 0.22, 0.18, 0.26)

## The look being shown (the draft's variants): "line", "dash", "stones".
static var look := "line"

var game
var _line := MeshInstance3D.new()
var _mesh := ImmediateMesh.new()
var _material := ShaderMaterial.new()
var _stones: MultiMeshInstance3D
var _built := ""
var _kept := MeshInstance3D.new()
var _kept_of := ""


func _init(g) -> void:
	game = g
	_material.shader = PeaceShader
	_line.mesh = _mesh
	_line.material_override = _material
	for m: MeshInstance3D in [_line, _kept]:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.extra_cull_margin = 16.0
		m.visible = false
		add_child(m)


func _process(_delta: float) -> void:
	var peace = game.land.peace
	var p: Vector3 = game.player.position
	_show_kept(peace)
	var near: bool = peace.on() and absf(peace.depth(p)) < SEEN
	_line.visible = near and look != "stones"
	if _stones != null:
		_stones.visible = peace.on() and look == "stones"
	if not near:
		return
	_material.set_shader_parameter("seen_from", Vector2(p.x, p.z))
	_material.set_shader_parameter("seen", Vector2(WHOLE, SEEN) * CELL)
	var key := "%s %s %s" % [peace.spots, peace.radius(), look]
	if key != _built:
		_built = key
		_build(peace)


## The start's own land lit red while the build mode is on.
func _show_kept(peace) -> void:
	_kept.visible = peace.on() and game.build != null and game.build.on
	if not _kept.visible or _kept_of == str(peace.spots):
		return
	_kept_of = str(peace.spots)
	var cells: Array[Vector3i] = []
	var r := ceili(peace.KEPT)
	var seen := {}
	for spot: Vector2 in peace.spots:
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c := Vector3i(floori(spot.x) + dx, 0, floori(spot.y) + dz)
				if seen.has(c) or not peace.keeps(c):
					continue
				seen[c] = true
				c.y = game.world.surface_y(c.x, c.z) - 1
				if c.y > 0:
					cells.append(c)
	_kept.mesh = PlanGhost.sheets([[cells, KEPT_TINT]], PlanGhost.stroke_material(), game.world)


## Builds the border anew over the ground as it is.
func _build(peace) -> void:
	_mesh.clear_surfaces()
	var r: float = peace.radius()
	var pieces := maxi(8, roundi(TAU * r / PIECE))
	if look == "stones":
		_set_stones(peace, r)
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pieces:
		if look == "dash" and i % 6 >= 3:
			continue
		var a := Vector2.from_angle(TAU * i / pieces)
		var b := Vector2.from_angle(TAU * (i + 1) / pieces)
		var w := WIDTH * 0.5
		for band: Array in [[-w - EDGE, -w, Color(DARK, 0.45)], [-w, w, Color(LIGHT, 0.95)], [w, w + EDGE, Color(DARK, 0.45)]]:
			_quad([a * (r + band[0]) + peace.spots[0], b * (r + band[0]) + peace.spots[0], b * (r + band[1]) + peace.spots[0], a * (r + band[1]) + peace.spots[0]], band[2])
	_mesh.surface_end()


func _quad(c: Array, color: Color) -> void:
	var p: Array[Vector3] = []
	for v: Vector2 in c:
		p.append(_on_ground(v))
	for i: int in [0, 1, 2, 0, 2, 3]:
		_mesh.surface_set_color(color)
		_mesh.surface_add_vertex(p[i])


func _on_ground(p: Vector2) -> Vector3:
	var y: float = game.world.ground_height(p.x, p.y)
	if y <= 0.0:
		y = game.player.position.y / CELL
	return Vector3(p.x, y + LIFT, p.y) * CELL


## Low pale stones along the border, a couple of cells apart.
func _set_stones(peace, r: float) -> void:
	if _stones != null:
		_stones.queue_free()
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
		var at := _on_ground(peace.spots[0] + Vector2.from_angle(TAU * i / n) * r)
		at.y -= (LIFT + 0.08) * CELL
		var turn := Basis(Vector3.UP, (i % 4) * PI * 0.5).scaled(Vector3.ONE / 16.0 * (0.85 + 0.3 * float((i * 7) % 5) / 4.0))
		mm.set_instance_transform(i, Transform3D(turn, at))
	_stones = MultiMeshInstance3D.new()
	_stones.multimesh = mm
	_stones.material_override = game.world_mat
	_stones.extra_cull_margin = 16.0
	add_child(_stones)
