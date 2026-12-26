extends Node3D
## Steam off the wet land after a summer rain, once the sun comes out (the user's pick, decision 323, item 9): as over a cup
## of coffee, a veil that sways and swells stands on the far edges of roofs, of steps of the land and of paths, and here
## and there by itself on open ground. Held by Effects (`steam`), stepped by Sky.
## One MultiMesh of steam.gdshader: a quad for each cell's side along an edge, all movement in the shader, so a frame costs
## the CPU nothing but the search for the edges, BUDGET_US of it a frame, begun anew when the view has moved.

const PixelView := preload("res://src/client/view/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Eaves := preload("res://src/shared/world/eaves.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const SteamShader := preload("res://shaders/steam.gdshader")

const CELL := WorldData.CELL
const BUDGET_US := 350
const LOOK_MOVE := 3.0
const LOOK_AGAIN := 5.0
## Cells a square of the search has a side.
const SQUARE := 4
## How high it stands at most (world units) and how thick it is: on a roof, a step of the land, a path's edge, by itself.
const ROOF := Vector2(5.0, 1.0)
const LEDGE := Vector2(3.6, 0.85)
const PATH := Vector2(3.2, 0.95)
const OPEN := Vector2(3.8, 0.75)
## The veils by themselves: the share of the squares with one, and how wide they are (world units).
const OPEN_SHARE := 0.34
const OPEN_WIDE := Vector2(3.0, 6.0)
## Cells over which it thins out towards an edge's end.
const ENDS := 2
const MOST := 900
const SOFT_STEPS := ["step_dirt", "step_sand", "step_grass", "step_snow"]
const PART := "effects: steam after rain"

var hidden := false
var game
var fx
var wisps: MultiMeshInstance3D
var material: ShaderMaterial
var _home := Vector3.INF
var _up := Vector2.ZERO
var _since := 0.0
var _squares: Array[Vector2i] = []
var _next := -1
var _buf := PackedFloat32Array()
var _soft := PackedByteArray()
## Where on open ground it rises thick and where hardly.
var _lie := FastNoiseLite.new()


func _init(g, effects) -> void:
	game = g
	fx = effects


func _ready() -> void:
	_lie.frequency = 0.05
	material = ShaderMaterial.new()
	material.shader = SteamShader
	# Over the crowns, which are drawn among the see-through things too.
	material.render_priority = 1
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.center_offset = Vector3(0.0, 0.5, 0.0)
	quad.material = material
	wisps = MultiMeshInstance3D.new()
	wisps.multimesh = MultiMesh.new()
	wisps.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	wisps.multimesh.use_custom_data = true
	wisps.multimesh.mesh = quad
	wisps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wisps.extra_cull_margin = 64.0
	wisps.visible = false
	add_child(wisps)
	for m in Mat.RECORDS.size():
		_soft.append(1 if Mat.RECORDS[m].get("step", "") in SOFT_STEPS else 0)


## `rises` how much of it there is, 0..1; `light` the open sky's, `golden` how low the sun stands.
func update(delta: float, rises: float, light: float, golden: float, wind: Vector2, indoor: bool) -> void:
	var on: bool = fx.enabled and not hidden and not indoor and game.world != null and rises > 0.01
	wisps.visible = on
	if not on:
		_next = -1
		_home = Vector3.INF
		return
	material.set_shader_parameter("share", rises)
	var warm := Color(1.0, 1.0, 1.0).lerp(Color(1.0, 0.88, 0.72), golden) * light
	material.set_shader_parameter("tone", Vector3(warm.r, warm.g, warm.b))
	material.set_shader_parameter("lean", wind)
	_since += delta
	if _next < 0:
		var at := PixelView.world_at(game.view.cam_target, game.player.position.y)
		if _home.is_finite() and at.distance_to(_home) < LOOK_MOVE and _up == PixelView.up and _since < LOOK_AGAIN:
			return
		_begin(at)
	var until := Time.get_ticks_usec() + BUDGET_US
	while _next >= 0 and Time.get_ticks_usec() < until:
		_look()


func _begin(at: Vector3) -> void:
	_home = at
	_up = PixelView.up
	_since = 0.0
	_buf = PackedFloat32Array()
	_squares.clear()
	var size: Vector2 = Vector2(game.view.image_size) / 32.0
	var half := Vector2(size.x + LOOK_MOVE + 1.0, size.y / maxf(PixelView.squash, 0.3) + LOOK_MOVE + 3.0)
	var reach := Vector2(absf(PixelView.right.x) * half.x + absf(_up.x) * half.y, absf(PixelView.right.y) * half.x + absf(_up.y) * half.y)
	var step := SQUARE * CELL
	for z in range(floori((at.z - reach.y) / step), ceili((at.z + reach.y) / step)):
		for x in range(floori((at.x - reach.x) / step), ceili((at.x + reach.x) / step)):
			var d := Vector2(x, z) * step - Vector2(at.x, at.z)
			if absf(d.dot(PixelView.right)) < half.x and absf(d.dot(_up)) < half.y:
				_squares.append(Vector2i(x, z))
	# The farthest first, as they are drawn in this order.
	_squares.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(a).dot(_up) > Vector2(b).dot(_up))
	_next = 0


func _look() -> void:
	if _next >= _squares.size():
		_next = -1
		var count := mini(_buf.size() / 16, MOST)
		_buf.resize(count * 16)
		wisps.multimesh.instance_count = count
		if count > 0:
			wisps.multimesh.buffer = _buf
		return
	var s := _squares[_next]
	_next += 1
	for z in range(s.y * SQUARE, (s.y + 1) * SQUARE):
		for x in range(s.x * SQUARE, (s.x + 1) * SQUARE):
			for d: Vector2i in WorldData.SIDES:
				# The sides away from the eye; a roof steams all over, from its near edge up.
				var away := Vector2(d).dot(_up)
				if away > 0.3 or away < -0.3 and _edge(x, z, d) == ROOF:
					_side(x, z, d)
	_open(s)


## What the far side `d` of column (`x`, `z`) is the edge of: ROOF, LEDGE, PATH, or nothing (zero).
func _edge(x: int, z: int, d: Vector2i) -> Vector2:
	var w = game.world
	var y: int = w.surface_y(x, z)
	if y <= 0 or w.leaf_col(x, z) != 0 or w.water_col(x, z) >> y != 0:
		return Vector2.ZERO
	var far: int = w.surface_y(x + d.x, z + d.y)
	if Eaves.built_top(w, x, z) == y - 1 and y - far >= 2:
		return ROOF
	if y - far >= 1:
		return LEDGE if w.form_at(x, y - 1, z) == WorldData.FORM_CUBE and w.slope_mask(x, y - 1, z) == WorldData.FULL else Vector2.ZERO
	if y == far and _hard(w.get_cell(x, y - 1, z)) and not _hard(w.get_cell(x + d.x, far - 1, z + d.y)):
		return PATH
	return Vector2.ZERO


func _hard(m: int) -> bool:
	return m < _soft.size() and _soft[m] == 0


func _side(x: int, z: int, d: Vector2i) -> void:
	var kind := _edge(x, z, d)
	if kind == Vector2.ZERO or Biomes.sandstorms(game.world.biome_at(x, z)):
		return
	var along := Vector2i(-d.y, d.x)
	if Vector2(along).dot(PixelView.right) < 0.0:
		along = -along
	var left := 1.0
	var right := 1.0
	if absf(Vector2(d).dot(_up)) > 0.9:
		# Straight before the eye: thinner towards both ends.
		var a := 0
		while a < ENDS and _edge(x - along.x * (a + 1), z - along.y * (a + 1), d) == kind:
			a += 1
		var b := 0
		while b < ENDS and _edge(x + along.x * (b + 1), z + along.y * (b + 1), d) == kind:
			b += 1
		left = minf(a, b + 1) / ENDS
		right = minf(a + 1, b) / ENDS
	var foot := Vector2(x + 0.5 + d.x * 0.49, z + 0.5 + d.y * 0.49)
	var high: float = maxf(game.world.ground_height(foot.x, foot.y), 0.0)
	if high <= 0.0:
		high = game.world.surface_y(x, z)
	_put(Vector3(foot.x, high, foot.y) * CELL, absf(Vector2(along).dot(PixelView.right)) * CELL, kind.x, left * kind.y, right * kind.y, 0.0)


## A veil by itself on the open ground of square `s`.
func _open(s: Vector2i) -> void:
	var h := hash(s)
	if (h & 1023) / 1024.0 > OPEN_SHARE * clampf(1.0 + 1.9 * _lie.get_noise_2d(s.x * SQUARE, s.y * SQUARE), 0.1, 2.0):
		return
	var at := Vector2(s.x + (h >> 10 & 255) / 256.0, s.y + (h >> 18 & 255) / 256.0) * SQUARE
	var x := floori(at.x)
	var z := floori(at.y)
	var w = game.world
	var y: int = w.surface_y(x, z)
	if y <= 0 or w.water_col(x, z) >> y != 0 or w.leaf_col(x, z) != 0 or Eaves.built_top(w, x, z) == y - 1 or Biomes.sandstorms(w.biome_at(x, z)):
		return
	var k := hash(h)
	var high: float = w.ground_height(at.x, at.y)
	_put(Vector3(at.x, high if high > 0.0 else float(y), at.y) * CELL, lerpf(OPEN_WIDE.x, OPEN_WIDE.y, (k & 255) / 255.0),
		OPEN.x * lerpf(0.8, 1.3, (k >> 8 & 255) / 255.0), OPEN.y, OPEN.y, 1.0)


func _put(foot: Vector3, wide: float, tall: float, left: float, right: float, alone: float) -> void:
	_buf.append_array([wide, 0.0, 0.0, foot.x, 0.0, tall, 0.0, foot.y - 0.03, 0.0, 0.0, 1.0, foot.z, left, right, alone, 0.0])
