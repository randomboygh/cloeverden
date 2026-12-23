extends RefCounted
## The bubbles over the shellfish in the sand (decision 213, backlog 2г.1; Shellfish): on the
## wet sand at the water's edge near the player, each cell where a shellfish lives today
## breathes now and then a few little bubbles that rise a pixel or three and pop, over a dark
## pore. Pixels only: one MultiMesh of upright dots in the particles' material, placed each
## frame from the time. Which cells breathe follows from the cell and the day (Shellfish.at),
## as the server decides what digging them gives: the ground round the player is looked over
## a few rows a frame (the phone is slow), the whole square every SCAN_ROWS / ROWS frames.
## Owned by Props.

const Shellfish := preload("res://src/shared/game/shellfish.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const PixelView := preload("res://src/client/view/pixel_view.gd")
const ParticleShader := preload("res://shaders/particle.gdshader")

const CELL := WorldData.CELL
const PX := 1.0 / 16.0
## How far round the player the sand is looked over (cells each way), and how many rows of
## that square a frame.
const REACH := 12
const ROWS := 3
## The most breathing cells drawn, and the bubbles of each.
const MOST := 24
const BUBBLES := 5
## The pixels of the pore, a little oval of damp sand round a dark hole: x and z off its
## middle, and 1 for the hole.
const PORES: Array[Vector3i] = [Vector3i(-1, 0, 1), Vector3i(0, 0, 1), Vector3i(1, 0, 0), Vector3i(-2, 0, 0),
	Vector3i(2, 0, 0), Vector3i(-1, -1, 0), Vector3i(0, -1, 0), Vector3i(1, -1, 0), Vector3i(-1, 1, 0),
	Vector3i(0, 1, 0), Vector3i(1, 1, 0)]
## A breath: seconds of bubbling, then of rest; a bubble's rise (seconds, pixels).
const BREATH := 2.2
const REST := 0.9
const RISE := 0.55
const RISE_PX := 4.0
## The colours of a bubble (its light and its rim, flickering as it rises), of the pore's
## hole and of the damp sand round it.
const BUBBLE := Color(0.92, 0.96, 1.0)
const RIM := Color(0.7, 0.8, 0.86)
const PORE := Color(0.3, 0.24, 0.17)
const WET := Color(0.62, 0.5, 0.36)

var game
## The breathing cells found by the last whole look, and by the one going on.
var spots: Array[Vector3i] = []
var _found: Array[Vector3i] = []
## The square being looked over: its corner, the next row, and the day it is for.
var _from := Vector2i.ZERO
var _row := 0
var _day := -1
var _node: MultiMeshInstance3D
var _mat: ShaderMaterial


func _init(g) -> void:
	game = g


## Each frame: a few more rows of the square round the player looked over, then every
## breathing cell's bubbles drawn where they are at this moment.
func update() -> void:
	var world = game.world
	var clock = game.clock
	var player = game.player
	if world == null or clock == null or player == null or Shellfish.burrowers().most <= 0.0:
		_hide()
		return
	var day: int = clock.day
	if day != _day:
		_day = day
		spots.clear()
		_found.clear()
		_row = 2 * REACH + 1
	_look(world, player.position)
	if spots.is_empty():
		_hide()
		return
	_draw(Time.get_ticks_msec() / 1000.0)


## Looks over ROWS rows of the square round the player; a whole square looked over becomes
## the cells drawn, and a new one starts round where the player is now.
func _look(world, at: Vector3) -> void:
	if _row > 2 * REACH:
		spots = _found
		_found = []
		_row = 0
		_from = Vector2i(floori(at.x / CELL) - REACH, floori(at.z / CELL) - REACH)
	for i in ROWS:
		if _row > 2 * REACH:
			return
		var z := _from.y + _row
		_row += 1
		for dx in 2 * REACH + 1:
			var x := _from.x + dx
			var y: int = world.surface_y(x, z) - 1
			if y > 0 and _found.size() < MOST and Shellfish.at(world, x, y, z, _day) != "":
				_found.append(Vector3i(x, y, z))


func _hide() -> void:
	if _node != null:
		_node.visible = false


## Every breathing cell's pore and, while it breathes, its bubbles rising at time `t`.
func _draw(t: float) -> void:
	_ensure()
	var mm := _node.multimesh
	var n := spots.size() * (BUBBLES + PORES.size())
	if mm.instance_count < n:
		mm.instance_count = n
	var i := 0
	for c: Vector3i in spots:
		var seed := float((c.x * 7919 + c.z * 104729) & 0xFFFF) * 0.013
		# The pore a little off the cell's middle, the same each day.
		var pore := Vector3(c.x + 0.5 + sin(seed) * 0.2, c.y + 1.0, c.z + 0.5 + cos(seed * 1.3) * 0.2) * CELL
		for d: Vector3i in PORES:
			mm.set_instance_transform(i, Transform3D(Basis(), pore + Vector3(d.x * PX, PX * 0.5, d.y * PX)))
			mm.set_instance_color(i, PORE if d.z == 1 else WET)
			mm.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, 0.0))
			i += 1
		var phase := fposmod(t + seed * 5.0, BREATH + REST)
		for k in BUBBLES:
			var b := phase - float(k) * (BREATH - RISE) / BUBBLES
			if b < 0.0 or b > RISE or phase > BREATH:
				mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), pore))
			else:
				var f := b / RISE
				var side := sin(seed * 3.0 + k * 2.1) * PX * 1.5
				var p := pore + Vector3(side, PX * (1.0 + f * RISE_PX), side * 0.5)
				var size := 1.5 if f < 0.7 else 2.0
				mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(size, size, size)), p))
				mm.set_instance_color(i, BUBBLE if fposmod(f * 3.0, 1.0) < 0.6 else RIM)
			mm.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, 0.0))
			i += 1
	mm.visible_instance_count = i


## The MultiMesh of the bubbles, made the first time any cell breathes near the player.
func _ensure() -> void:
	if _node != null:
		_node.visible = true
		_mat.set_shader_parameter("light", clampf(game.clock.daylight(), 0.35, 1.0))
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var dot := QuadMesh.new()
	dot.size = Vector2(PX, PX)
	_mat = ShaderMaterial.new()
	_mat.shader = ParticleShader
	_mat.set_shader_parameter("brightness", 1.0)
	dot.material = _mat
	mm.mesh = dot
	_node = MultiMeshInstance3D.new()
	_node.multimesh = mm
	_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_node.extra_cull_margin = 64.0
	_node.layers = PixelView.LAYER_THINGS
	game.world_root.add_child(_node)
