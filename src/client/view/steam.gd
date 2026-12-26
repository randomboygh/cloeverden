extends Node3D
## Steam off the wet land after a summer rain, once the sun comes out (the user's pick, decision 323, item 9): wisps off the
## ground and, thicker, off the roofs, the stones and the paths. Held by Effects (`steam`), stepped by Sky.
## One MultiMesh of steam.gdshader: a wisp lives, rises and is gone in the shader alone, so a frame costs the CPU nothing
## but the search for their places, BUDGET_US of it a frame, begun anew when the view has moved. The places come of the
## land's squares, so a wisp stays where it is from one search to the next.

const PixelView := preload("res://src/client/view/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Eaves := preload("res://src/shared/world/eaves.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const SteamShader := preload("res://shaders/steam.gdshader")

const CELL := WorldData.CELL
const BUDGET_US := 300
const LOOK_MOVE := 3.0
const LOOK_AGAIN := 5.0
## A place is looked for in every square of so many cells.
const SQUARE := 2
## The share of the squares a wisp rises from: of grass and earth, of what is hard, of a roof; and what is left under a crown.
const ON_SOFT := 0.27
const ON_HARD := 0.6
const ON_ROOF := 0.95
const UNDER_CROWN := 0.0
const MOST := 420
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
	var h := hash(s)
	var luck := (h & 1023) / 1024.0
	if luck > ON_ROOF:
		return
	var fx_ := (s.x + (h >> 10 & 255) / 256.0) * SQUARE
	var fz := (s.y + (h >> 18 & 255) / 256.0) * SQUARE
	var x := floori(fx_)
	var z := floori(fz)
	var w = game.world
	var y: int = w.surface_y(x, z)
	if y <= 0 or w.water_col(x, z) >> y != 0 or w.leaf_col(x, z) != 0:
		return
	var roof := Eaves.built_top(w, x, z) == y - 1
	var m: int = w.get_cell(x, y - 1, z)
	var chance := ON_ROOF if roof else (ON_SOFT if m < _soft.size() and _soft[m] == 1 else ON_HARD)
	# On open ground in places, a few steps across, with clear ones between.
	if not roof:
		chance *= clampf(1.0 + 1.9 * _lie.get_noise_2d(fx_, fz), 0.15, 1.7)
	if luck > chance or Biomes.sandstorms(w.biome_at(x, z)):
		return
	var high: float = w.ground_height(fx_, fz) * CELL
	if high <= 0.0:
		high = y * CELL
	_wisp(Vector3(fx_ * CELL, high - 0.05, fz * CELL), hash(h), 0.85 if roof else 0.75)
	if roof:
		# Dark and sloping to the sun, a roof dries the fastest: another wisp to a square, on its other side.
		var fz2 := (s.y + fposmod(fz / SQUARE + 0.5, 1.0)) * SQUARE
		if Eaves.built_top(w, x, floori(fz2)) == w.surface_y(x, floori(fz2)) - 1:
			_wisp(Vector3(fx_ * CELL, w.ground_height(fx_, fz2) * CELL - 0.05, fz2 * CELL), hash(h + 1), 0.55)


## A wisp out of `foot`, its looks by the number `k`, `strong` how thick.
func _wisp(foot: Vector3, k: int, strong: float) -> void:
	var a := (k & 255) / 255.0
	var b := (k >> 8 & 255) / 255.0
	var wide := lerpf(1.7, 3.2, a)
	var tall := lerpf(2.0, 3.8, b * 0.6 + a * 0.4)
	_buf.append_array([wide, 0.0, 0.0, foot.x, 0.0, tall, 0.0, foot.y, 0.0, 0.0, 1.0, foot.z,
		lerpf(6.0, 11.0, (k >> 16 & 255) / 255.0), (k >> 3 & 1023) / 1024.0, (hash(k) & 1023) / 1024.0 * 0.98, strong])
