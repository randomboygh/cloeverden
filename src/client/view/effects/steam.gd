extends Node3D
## Steam off the wet land after a summer rain, once the sun comes out (the user's pick, decision 323, item 9): as over a cup
## of coffee, a veil that sways and swells stands on the far edges of roofs, of steps of the land and of paths, and here
## and there by itself on open ground. Held by Effects (`land_steam`), stepped by Sky.
## One MultiMesh of steam.gdshader: a quad for each cell's side along an edge, all movement in the shader, so a frame costs
## the CPU nothing but the search for the edges, BUDGET_US of it a frame, begun anew when the view has moved.

const PixelView := preload("res://src/client/common/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Eaves := preload("res://src/shared/world/eaves.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const SummerSteam := preload("res://src/shared/game/nature/summer_steam.gd")
const SteamShader := preload("res://shaders/steam.gdshader")

const CELL := WorldData.CELL
## Microseconds a frame the search may take, how far the view moves (world units) and how many seconds go by before it
## begins anew.
const BUDGET_US := 350
const LOOK_MOVE := 3.0
const LOOK_AGAIN := 5.0
## Cells a square of the open ground has a side: one veil by itself at most in each.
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
const SOFT_STEPS := ["step_dirt", "step_mud", "step_sand", "step_grass", "step_snow"]
const PART := "effects: steam after rain"

## How far the wind carries its top (world units a unit of height in a wind of 1).
const LEAN := 0.2

## Seconds in which it comes out of the ground in full, and in which it goes when the camera turns.
const COMES := 7.0
const GOES := 0.6
## And in which it is back after that.
const BACK := 2.5

var hidden := false
## The benchmark's: the thickest steam whatever the weather.
var held := false
var game
var fx
var wisps: MultiMeshInstance3D
var material: ShaderMaterial
var _home := Vector3.INF
var _up := Vector2.ZERO
var _since := 0.0
## The search under way: the chunks still to look over, the one being looked over, the column it has come to and what is
## found in it, and all the floats of the MultiMesh so far.
var _busy := false
## Whether the MultiMesh holds what a search has found, and which way the camera looked in it.
var _whole := false
var _laid_up := Vector2.ZERO
## How much of it is seen now, 0..1: it follows how much there is, slowly.
var _shown := 0.0
var _back := false
var _todo: Array[Vector2i] = []
var _key := Vector2i.ZERO
var _col := -1
var _found := PackedFloat32Array()
var _buf := PackedFloat32Array()
## Chunk key -> [hash of its cells and of the way the camera looks, the floats of its veils].
var _kept := {}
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


## The parts of the picture this draws, for «Что рисуется»: [name, Callable(hide)].
func parts() -> Array:
	return [[PART, func(hide: bool) -> void: hidden = hide]]


func update(delta: float, clock, indoor: bool) -> void:
	var on: bool = fx.enabled and not hidden and not indoor and game.world != null
	var rises := (1.0 if held else SummerSteam.at(clock, game.world, game.player.position)) if on else 0.0
	# Its places are looked for while the rain still falls, so all of it grows out of the ground together.
	if not on or rises <= 0.0 and _shown <= 0.0 and not SummerSteam.may_come(clock):
		wisps.visible = false
		_shown = 0.0
		_back = false
		if _home != Vector3.INF:
			_busy = false
			_whole = false
			_home = Vector3.INF
			_kept.clear()
		return
	_find(delta)
	# Seen from another side it goes, and comes again on the edges of that side.
	var turned := not _whole or _laid_up != PixelView.up
	if turned and _shown > 0.0:
		_back = true
	elif not turned and _shown >= rises:
		_back = false
	_shown = move_toward(_shown, 0.0 if turned else rises, delta / (GOES if turned else (BACK if _back else COMES)))
	wisps.visible = _shown > 0.0
	if not wisps.visible:
		return
	material.set_shader_parameter("share", smoothstep(0.0, 1.0, _shown))
	# A low sun warms it.
	var golden := clampf(1.0 + cos(clock.sun_time() * TAU) * 3.0, 0.0, 1.0)
	var warm := Color.WHITE.lerp(Color(1.0, 0.88, 0.72), golden) * maxf(fx._light_given, 0.12)
	material.set_shader_parameter("tone", Vector3(warm.r, warm.g, warm.b))
	material.set_shader_parameter("lean", clock.wind_dir() * minf(clock.storm_wind, 1.0) * LEAN)


## The search for the places: begun anew as the view moves, BUDGET_US of it a frame.
func _find(delta: float) -> void:
	_since += delta
	if not _busy:
		var at := PixelView.world_at(game.view.cam_target, game.player.position.y)
		if _home.is_finite() and at.distance_to(_home) < LOOK_MOVE and _up == PixelView.up and _since < LOOK_AGAIN:
			return
		_begin(at)
	var until := Time.get_ticks_usec() + BUDGET_US
	while _busy and Time.get_ticks_usec() < until:
		_look()


func _begin(at: Vector3) -> void:
	_busy = true
	_home = at
	_up = PixelView.up
	_since = 0.0
	_col = -1
	_buf = PackedFloat32Array()
	_todo.clear()
	var size: Vector2 = Vector2(game.view.image_size) / 32.0
	var half := Vector2(size.x + LOOK_MOVE + 1.0, size.y / maxf(PixelView.squash, 0.3) + LOOK_MOVE + 3.0)
	var reach := Vector2(absf(PixelView.right.x) * half.x + absf(_up.x) * half.y, absf(PixelView.right.y) * half.x + absf(_up.y) * half.y) / CELL
	var c := Vector2(at.x, at.z) / CELL
	var w = game.world
	var a: Vector2i = w.chunk_key(floori(c.x - reach.x), floori(c.y - reach.y))
	var b: Vector2i = w.chunk_key(floori(c.x + reach.x), floori(c.y + reach.y))
	for z in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			# (The middle of a chunk, and half its diagonal.)
			var to := (Vector2(x + 0.5, z + 0.5) * WorldData.CHUNK - c) * CELL
			var off := WorldData.CHUNK * CELL * 0.71
			if absf(to.dot(PixelView.right)) < half.x + off and absf(to.dot(_up)) < half.y + off and w.chunks.has(Vector2i(x, z)):
				_todo.append(Vector2i(x, z))
	# The nearest last: they are taken from the end.
	var mid := c / WorldData.CHUNK - Vector2(0.5, 0.5)
	_todo.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return mid.distance_squared_to(p) > mid.distance_squared_to(q))
	for key: Vector2i in _kept.keys():
		if not key in _todo:
			_kept.erase(key)


## Looks over the next column; a chunk whose cells are as they were keeps its veils.
func _look() -> void:
	var w = game.world
	if _col < 0:
		if _todo.is_empty():
			_give()
			return
		_key = _todo.pop_back()
		var c = w.chunks.get(_key)
		if c == null:
			return
		var now := hash([c.air, w.form_chunks.get(_key, {}).size(), _up])
		if _kept.has(_key) and _kept[_key][0] == now:
			_buf.append_array(_kept[_key][1])
			return
		_kept[_key] = [now, PackedFloat32Array()]
		_found = PackedFloat32Array()
		_col = 0
	var x: int = _key.x * WorldData.CHUNK + _col % WorldData.CHUNK
	var z: int = _key.y * WorldData.CHUNK + _col / WorldData.CHUNK
	var y: int = w.surface_y(x, z)
	if y > 0 and w.leaf_col(x, z) == 0:
		var hard := _hard(w.get_cell(x, y - 1, z))
		for d: Vector2i in WorldData.SIDES:
			# The sides away from the eye; a roof steams all over, from its near edge up.
			var away := Vector2(d).dot(_up)
			if absf(away) < 0.3:
				continue
			# (Most of the land is level: asked first.)
			var drop: int = y - w.surface_y(x + d.x, z + d.y)
			if drop > 0 and away > 0.0 or drop > 1 or drop == 0 and hard and away > 0.0:
				var kind := _edge(x, z, d)
				if kind == ROOF or away > 0.0 and kind != Vector2.ZERO:
					_side(x, z, d, kind)
	if x % SQUARE == 0 and z % SQUARE == 0:
		_open(Vector2i(x / SQUARE, z / SQUARE))
	_col += 1
	if _col == WorldData.CHUNK * WorldData.CHUNK:
		_col = -1
		_kept[_key][1] = _found
		_buf.append_array(_found)


func _give() -> void:
	if _shown > 0.0 and _laid_up != _up:
		# Those of the side seen before are still going: these wait for it.
		return
	_busy = false
	_whole = true
	_laid_up = _up
	var count := mini(_buf.size() / 16, MOST)
	_buf.resize(count * 16)
	wisps.multimesh.instance_count = count
	if count > 0:
		wisps.multimesh.buffer = _buf


## What the far side `d` of column (`x`, `z`) is the edge of: ROOF, LEDGE, PATH, or nothing (zero).
func _edge(x: int, z: int, d: Vector2i) -> Vector2:
	var w = game.world
	var y: int = w.surface_y(x, z)
	if y <= 0 or w.leaf_col(x, z) != 0 or w.water_col(x, z) >> y != 0 or w.chunk_at(x + d.x, z + d.y) == null:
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


func _side(x: int, z: int, d: Vector2i, kind: Vector2) -> void:
	if Biomes.sandstorms(game.world.biome_at(x, z)):
		return
	var along := Vector2i(-d.y, d.x)
	if Vector2(along).dot(PixelView.right) < 0.0:
		along = -along
	# Thinner towards both ends of a straight edge; one of a cell or two (a slanting edge goes in such steps) is of a piece.
	var a := 0
	while a < ENDS and _edge(x - along.x * (a + 1), z - along.y * (a + 1), d) == kind:
		a += 1
	var b := 0
	while b < ENDS and _edge(x + along.x * (b + 1), z + along.y * (b + 1), d) == kind:
		b += 1
	var left := 0.5
	var right := 0.5
	if a + b > 1:
		left = minf(a, b + 1) / ENDS
		right = minf(a + 1, b) / ENDS
	var foot := Vector2(x + 0.5 + d.x * 0.49, z + 0.5 + d.y * 0.49)
	var high: float = game.world.ground_height(foot.x, foot.y)
	if high <= 0.0:
		high = game.world.surface_y(x, z)
	# Up a gable the foot climbs with the roof.
	var w = game.world
	var from: float = w.ground_height(foot.x - along.x * 0.45, foot.y - along.y * 0.45)
	var to: float = w.ground_height(foot.x + along.x * 0.45, foot.y + along.y * 0.45)
	var climb := clampf((to - from) / 0.9, -2.0, 2.0) if from > 0.0 and to > 0.0 else 0.0
	_put(Vector3(foot.x, high, foot.y) * CELL, Vector3(along.x, climb, along.y) * CELL, kind.x, left * kind.y, right * kind.y, 0.0)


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
	_put(Vector3(at.x, high if high > 0.0 else float(y), at.y) * CELL, Vector3(PixelView.right.x, 0.0, PixelView.right.y) * lerpf(OPEN_WIDE.x, OPEN_WIDE.y, (k & 255) / 255.0),
		OPEN.x * lerpf(0.8, 1.3, (k >> 8 & 255) / 255.0), OPEN.y, OPEN.y, 1.0)


## A veil with the middle of its foot at `foot`, its foot along `wide` (world units).
func _put(foot: Vector3, wide: Vector3, tall: float, left: float, right: float, alone: float) -> void:
	_found.append_array([wide.x, 0.0, -wide.z, foot.x, wide.y, tall, 0.0, foot.y - 0.03, wide.z, 0.0, wide.x, foot.z, left, right, alone, 0.0])
