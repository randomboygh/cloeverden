extends Node3D
## Hot springs (WorldCells.water_heat, a biome's `water_heat`) seen from afar: steam stands over their water all the year
## round, thin on a summer's noon and thick in the cold, and the ground beside them lies bare in the snow (the units of
## the water go to Effects.warm_water, its heat map). Held by Effects (`hot_springs`), stepped by Sky.
## One MultiMesh of steam.gdshader, a veil over every fourth column of the water: all movement is in the shader. A chunk is
## looked over once and again only when its water changes, one chunk a frame; most have no such biome, asked at one go.

const PixelView := preload("res://src/client/common/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const Warmth := preload("res://src/shared/game/player/warmth.gd")
const SteamShader := preload("res://shaders/steam.gdshader")

const CELL := WorldData.CELL
const PART := "effects: steam over hot springs"
## Seconds between two looks for the chunks round the view, and how many chunks each way they are.
const LOOK := 0.5
const REACH := 3
## Of sixteen columns of the water so many have a veil.
const ONE_IN_16 := 4
## How wide a veil is and how high it may stand (world units), from-to.
const WIDE := Vector2(2.2, 4.5)
const TALL := Vector2(2.4, 4.6)
const MOST := 400
## How much steams at WARM degrees of the air and over, and at COLD and under.
const LEAST := 0.45
const WARM := 24.0
const COLD := 0.0
## How thick the veils are at their foot (steam.gdshader `thick`).
const THICK := 1.0
const LEAN := 0.25
const HELD := 40
const NIGHT := Color(0.78, 0.86, 1.0)

var hidden := false
## The benchmark's: as many veils as over a big pool (HELD) stand round the player, where there is no spring.
var held := false:
	set(on):
		held = on
		_changed = true
var game
var fx
var wisps: MultiMeshInstance3D
var material: ShaderMaterial
var _look := 0.0
## Chunk key -> [the hash of its water, the veils ([foot, dice]), the warm units]; only chunks near the view are kept.
var _kept := {}
var _todo: Array[Vector2i] = []
var _changed := false
var _up := Vector2.ZERO


func _init(g, effects) -> void:
	game = g
	fx = effects


func _ready() -> void:
	material = ShaderMaterial.new()
	material.shader = SteamShader
	material.render_priority = 1
	material.set_shader_parameter("thick", THICK)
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


## The parts of the picture this draws, for «Что рисуется»: [name, Callable(hide)].
func parts() -> Array:
	return [[PART, func(hide: bool) -> void: hidden = hide]]


func update(delta: float, clock, indoor: bool) -> void:
	if game.world == null:
		return
	_look -= delta
	if _look <= 0.0:
		_look = LOOK
		_list()
	if not _todo.is_empty():
		_over(_todo.pop_back())
	if _todo.is_empty() and (_changed or _up != PixelView.up):
		_give()
	wisps.visible = fx.enabled and not hidden and not indoor and wisps.multimesh.instance_count > 0
	if not wisps.visible:
		return
	var air := Warmth.air(game.world, clock, game.player.position)
	material.set_shader_parameter("share", lerpf(1.0, LEAST, clampf(inverse_lerp(COLD, WARM, air), 0.0, 1.0)))
	# A low sun warms it, as the steam after a rain (Steam); at night it is the moon's blue.
	var day := smoothstep(0.0, 0.35, clock.daylight())
	var golden := clampf(1.0 + cos(clock.sun_time() * TAU) * 3.0, 0.0, 1.0)
	var tone := NIGHT.lerp(Color.WHITE.lerp(Color(1.0, 0.88, 0.72), golden), day) * maxf(fx._light_given, 0.12)
	material.set_shader_parameter("tone", Vector3(tone.r, tone.g, tone.b))
	material.set_shader_parameter("lean", clock.wind_dir() * minf(clock.storm_wind, 1.0) * LEAN)


## Lists the chunks round the view to look over, and forgets those left behind.
func _list() -> void:
	var at := PixelView.world_at(game.view.cam_target, game.player.position.y) / CELL
	var w = game.world
	var mid: Vector2i = w.chunk_key(floori(at.x), floori(at.z))
	for key: Vector2i in _kept.keys():
		if maxi(absi(key.x - mid.x), absi(key.y - mid.y)) > REACH + 1 or not w.chunks.has(key):
			_changed = _changed or not _kept[key][1].is_empty()
			_kept.erase(key)
	_todo.clear()
	for z in range(mid.y - REACH, mid.y + REACH + 1):
		for x in range(mid.x - REACH, mid.x + REACH + 1):
			var key := Vector2i(x, z)
			var c = w.chunks.get(key)
			if c != null and _hot(c) and (not _kept.has(key) or _kept[key][0] != hash(c.water)):
				_todo.append(key)


## Whether chunk `c` has land whose water is hot.
func _hot(c) -> bool:
	for b in Biomes.HOT:
		if c.biome.has(b):
			return true
	return false


## Looks chunk `key` over: the veils over the hot water under the open sky, and the units it warms.
func _over(key: Vector2i) -> void:
	var w = game.world
	var c = w.chunks.get(key)
	if c == null:
		return
	var veils := []
	var units := {}
	for i in WorldData.CHUNK * WorldData.CHUNK:
		var x: int = key.x * WorldData.CHUNK + i % WorldData.CHUNK
		var z: int = key.y * WorldData.CHUNK + i / WorldData.CHUNK
		var top: int = WorldData.top_level(w.water_col(x, z))
		if top < 0 or w.water_heat(x, z) <= 0.0 or w.roof_level(x, z) > top:
			continue
		units[Vector2i(floori(x * CELL), floori(z * CELL))] = floorf(top * CELL)
		var dice := hash(Vector2i(x, z))
		if (dice >> 28 & 15) < ONE_IN_16:
			veils.append([Vector3((x + (dice & 15) / 15.0) * CELL, (top + w.water_top(top)) * CELL,
				(z + (dice >> 4 & 15) / 15.0) * CELL), dice >> 8])
	_kept[key] = [hash(c.water), veils, units]
	_changed = true


func _give() -> void:
	_changed = false
	_up = PixelView.up
	var buf := PackedFloat32Array()
	var units := {}
	for key: Vector2i in _kept:
		units.merge(_kept[key][2])
		for v: Array in _kept[key][1]:
			buf.append_array(_veil(v[0], v[1]))
	if held:
		var at: Vector3 = game.player.position
		for i in HELD:
			buf.append_array(_veil(at + Vector3(i % 8 - 4, 0.0, i / 8 - 3), hash(i)))
	var count := mini(buf.size() / 16, MOST)
	buf.resize(count * 16)
	wisps.multimesh.instance_count = count
	if count > 0:
		wisps.multimesh.buffer = buf
	if units != fx.warm_water:
		fx.warm_water = units
		game.props.warm_again()


## The floats in the MultiMesh of a veil with the middle of its foot at `foot`, its size and thickness by `dice`.
static func _veil(foot: Vector3, dice: int) -> Array:
	var wide := Vector3(PixelView.right.x, 0.0, PixelView.right.y) * lerpf(WIDE.x, WIDE.y, (dice & 63) / 63.0)
	var thick := lerpf(0.6, 1.0, (dice >> 12 & 15) / 15.0)
	return [wide.x, 0.0, -wide.z, foot.x, 0.0, lerpf(TALL.x, TALL.y, (dice >> 6 & 63) / 63.0), 0.0, foot.y,
		wide.z, 0.0, wide.x, foot.z, thick, thick, 1.0, 0.0]
