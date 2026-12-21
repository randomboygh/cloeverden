extends Node3D
## A spring's water alive (backlog 2н.7, the user's pick 2В): over the pool of the springs
## near the player (LandLayout.spring_rises, the world setting springs 1) small bubbles come up
## and burst, a few glints twinkle on it, and now and then a small ring spreads from where the
## water wells up; Nature hears it gurgle from `near`. Nothing over a frozen pool. Held by
## WaterEffects (its part SPRINGS_PART), stepped with it; the springs round the player are
## looked for again only every LOOK seconds.

const WorldData := preload("res://src/shared/world/world_data.gd")

const CELL := WorldData.CELL
const PX := 1.0 / 16.0
## How many springs bubble at once (the nearest), and how near the player (cells) one must be.
const SPRINGS := 2
const NEAR := 28
## Seconds between two looks for the springs round the player.
const LOOK := 1.0
## Seconds between two rings from a spring's middle, from-to.
const RING_GAP := Vector2(1.5, 4.0)

var game
## WaterEffects: its emitters' maker (fx) and its rings.
var water
## The middle of each spring's pool on its water now, world units (INF while unused).
var places: Array[Vector3] = []
## The middle of the nearest spring's water (INF for none): the gurgle is heard from there.
var near := Vector3.INF
var _bubbles: Array[CPUParticles3D] = []
var _glints: Array[CPUParticles3D] = []
var _look := 0.0
var _ring_in := 0.0


func _init(g, w) -> void:
	game = g
	water = w


func _ready() -> void:
	var fx = water.fx
	var size: int = _size()
	for i in SPRINGS:
		# Bubbles: pale specks rising a little from under the surface and bursting on it.
		var b: CPUParticles3D = fx._emitter(18, 0.8, Vector2(2.0 * PX, 2.0 * PX), 1.4)
		fx.remove_child(b)
		add_child(b)
		b.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		b.emission_box_extents = Vector3(size * CELL * 0.35, 0.02, size * CELL * 0.35)
		b.direction = Vector3.UP
		b.spread = 10.0
		b.initial_velocity_min = 0.08
		b.initial_velocity_max = 0.18
		b.gravity = Vector3.ZERO
		b.color_ramp = fx._ramp([Color(0.85, 0.95, 1.0, 0.0), Color(0.88, 0.97, 1.0, 0.9), Color(0.95, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.0)])
		((b.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter("sky_only", 0.0)
		_bubbles.append(b)
		# Glints: a few white stars twinkling on the water.
		var g: CPUParticles3D = fx._emitter(4, 1.2, Vector2(5.0 * PX, 5.0 * PX), 1.6)
		fx.remove_child(g)
		add_child(g)
		g.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		g.emission_box_extents = Vector3(size * CELL * 0.4, 0.0, size * CELL * 0.4)
		g.gravity = Vector3.ZERO
		g.initial_velocity_min = 0.0
		g.initial_velocity_max = 0.0
		g.color_ramp = fx._ramp([Color(1.0, 1.0, 1.0, 0.0), Color(1.0, 1.0, 1.0, 0.9), Color(1.0, 1.0, 1.0, 0.0),
			Color(1.0, 1.0, 1.0, 0.7), Color(1.0, 1.0, 1.0, 0.0)])
		var mat: ShaderMaterial = (g.mesh as QuadMesh).material
		mat.set_shader_parameter("sky_only", 0.0)
		mat.set_shader_parameter("shape", fx._star())
		_glints.append(g)
		places.append(Vector3.INF)


## How many cells across a spring's pool is (LandLayout.SPRING_SIZE).
func _size() -> int:
	return game.gen.SPRING_SIZE if game.gen != null and "SPRING_SIZE" in game.gen else 2


## Steps them by `delta` seconds; `on` false stops them all (the part hidden, the effects off, indoors).
func step(delta: float, on: bool) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = LOOK
		_place(_found() if on else [])
	if near.is_finite() and on:
		_ring_in -= delta
		if _ring_in <= 0.0:
			_ring_in = randf_range(RING_GAP.x, RING_GAP.y)
			water.ring(places[0])


## The middles of the springs with open water within NEAR of the player, nearest first (at most SPRINGS).
func _found() -> Array:
	var gen = game.gen
	if gen == null or game.player == null or not gen.has_method("spring_rises") or gen.settings.get("springs", 0) < 1:
		return []
	var p: Vector3 = game.player.position / CELL
	var cell := Vector2i(floori(p.x), floori(p.z))
	var grid: int = gen.SPRING_GRID
	var size: int = gen.SPRING_SIZE
	var out := []
	for gz in range(floori(float(cell.y - NEAR) / grid), floori(float(cell.y + NEAR) / grid) + 1):
		for gx in range(floori(float(cell.x - NEAR) / grid), floori(float(cell.x + NEAR) / grid) + 1):
			var s: Vector2i = gen.spring_spot(gx * grid, gz * grid)
			if (s - cell).length_squared() > NEAR * NEAR or not gen.spring_rises(s):
				continue
			var top: float = water.water_top(s.x, s.y)
			if top == -INF:
				continue
			out.append(Vector3((s.x + size * 0.5) * CELL, top, (s.y + size * 0.5) * CELL))
	out.sort_custom(func(a: Vector3, b: Vector3) -> bool:
		return a.distance_squared_to(game.player.position) < b.distance_squared_to(game.player.position))
	return out.slice(0, SPRINGS)


## Hands the emitters to the springs at `found` (world units, nearest first).
func _place(found: Array) -> void:
	near = found[0] if not found.is_empty() else Vector3.INF
	for i in SPRINGS:
		var at: Vector3 = found[i] if i < found.size() else Vector3.INF
		if at == places[i]:
			continue
		places[i] = at
		var on := at.is_finite()
		_bubbles[i].emitting = on
		_glints[i].emitting = on
		if on:
			_bubbles[i].position = at - Vector3(0.0, 0.03, 0.0)
			_glints[i].position = at + Vector3(0.0, 0.01, 0.0)
			_bubbles[i].restart()
			_glints[i].restart()
