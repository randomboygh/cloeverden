extends MultiMeshInstance3D
## The splashes the fish make on the water (the user's ask, 2026-12-22): one breaking out of it in a leap (LEAP), falling back
## in (PLUNGE), something small going in (DIP: a little fish, one diving away in a fright, the points of a leister), the tail
## of one swimming right under the surface (STIR). Drawn by hand frame by frame, as the fish are
## (assets/fish_splashes.png, made by tools/art/animals/splashes.py): what lies on the water and what stands up over it,
## a picture each, all in one MultiMesh of MOST splashes with particle.gdshader (no shader of its own). They all go on a
## frame at the same time, FPS a second, so nothing is told to the picture between two frames and with none about it is not
## drawn at all. Held by WaterEffects (its part RINGS_PART, setting «Вода» 1 and up), stepped by it.

const PixelView := preload("res://src/client/view/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const ParticleShader := preload("res://shaders/particle.gdshader")
const Sheet := preload("res://assets/fish_splashes.png")

enum {LEAP, PLUNGE, DIP, STIR}

const PX := 1.0 / 16.0
const CELL := WorldData.CELL
## The sheet's cells: their side in pixels, how many, and by how many rows the foot of what stands up lies under a cell's
## middle.
const SIDE := 40
const CELLS := 58
const FOOT := 7
## Each splash's first cell and its frames: that many of what lies on the water, then as many of what stands up.
const FRAMES := {LEAP: [0, 7], PLUNGE: [14, 9], DIP: [32, 7], STIR: [46, 6]}
const FPS := 12.0
## Splashes at once, and how many of them are kept free of STIR for the others.
const MOST := 32
const KEPT := 10
## How high over the water what lies on it is drawn (world units).
const ABOVE := 0.02
## A fish swimming no deeper than this (world units, Creatures.depth_of) stirs the water: looked at every STIR_LOOK seconds,
## each about once in STIR_GAP seconds.
const STIR_DEEP := 0.4
const STIR_LOOK := 0.2
const STIR_GAP := 2.4
## Seconds after a fish's fright before another one of its makes a DIP.
const FRIGHT_GAP := 3.0

var game
## The WaterEffects holding these (its water_top).
var water
## By splash: its kind and its frame, -1 for a place free.
var _kind := PackedInt32Array()
var _frame := PackedInt32Array()
var _alive := 0
var _tick := 0.0
var _look := 0.0
var _light := -1.0
## The splashes to come (add with a delay): [seconds left, kind, at].
var _later := []
## The fish frightened of late: the animal -> when (seconds of _time).
var _frights := {}
var _time := 0.0


func _init(g, holder) -> void:
	game = g
	water = holder
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.size = Vector2(SIDE, SIDE) * PX
	var mat := ShaderMaterial.new()
	mat.shader = ParticleShader
	# Over the water and the fish seen through it.
	mat.render_priority = 2
	mat.set_shader_parameter("sky_only", 0.0)
	mat.set_shader_parameter("shape", Sheet)
	mat.set_shader_parameter("frames", CELLS)
	mat.set_shader_parameter("flips", float(CELLS))
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = MOST * 2
	mm.visible_instance_count = 0
	for i in MOST * 2:
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, _cell(-1))
	multimesh = mm
	_kind.resize(MOST)
	_frame.resize(MOST)
	_frame.fill(-1)
	# The splashes are put in world coordinates anywhere round the view.
	custom_aabb = AABB(Vector3(-1e5, -1e3, -1e5), Vector3(2e5, 2e3, 2e5))


## A splash of kind `kind` in `delay` seconds where the water is at or near world point `at` (its surface found,
## WaterEffects.water_top), every other one the other way round. Nothing where there is no open water, nor with too many
## about.
func add(kind: int, at: Vector3, delay := 0.0) -> void:
	if delay > 0.0:
		_later.append([delay, kind, at])
		return
	var i := _frame.find(-1)
	if i < 0 or (kind == STIR and _alive >= MOST - KEPT):
		return
	var top: float = water.water_top(floori(at.x / CELL), floori(at.z / CELL), floori(at.y / CELL))
	if top == -INF:
		return
	_kind[i] = kind
	_frame[i] = 0
	_alive += 1
	var places := _places(Vector3(at.x, top, at.z), randf() < 0.5)
	multimesh.set_instance_transform(i * 2, places[0])
	multimesh.set_instance_transform(i * 2 + 1, places[1])
	_draw(i)
	multimesh.visible_instance_count = MOST * 2


## Where the two pictures of a splash go, its middle at point `at` of the water's surface: the one that lies on it, its top
## away from the viewer (the shader turns both to the camera), and the one that stands on it; `turned`: left for right.
static func _places(at: Vector3, turned: bool) -> Array[Transform3D]:
	var right := Vector3(-1.0 if turned else 1.0, 0.0, 0.0)
	var lies := PixelView.snap(at) + Vector3(0.0, ABOVE, 0.0)
	var foot := FOOT * PX / (PixelView.slope if PixelView.slope > 0.01 else 1.0)
	return [Transform3D(Basis(right, Vector3(0.0, 0.0, -1.0), Vector3.UP), lies),
		Transform3D(Basis(right, Vector3.UP, Vector3(0.0, 0.0, 1.0)), lies + Vector3(0.0, foot, 0.0))]


## Steps them by `delta` seconds; `on` false takes them all away; `light` how lit the open sky is (WaterEffects._light).
func step(delta: float, on: bool, light: float) -> void:
	_time += delta
	if on:
		_look -= delta
		if _look <= 0.0:
			_look = STIR_LOOK
			_fish_by_the_surface()
	for i in range(_later.size() - 1, -1, -1):
		var l: Array = _later[i]
		l[0] -= delta
		if l[0] <= 0.0:
			_later.remove_at(i)
			if on:
				add(l[1], l[2])
	if _alive == 0:
		return
	if light != _light:
		_light = light
		(multimesh.mesh.material as ShaderMaterial).set_shader_parameter("light", light)
	_tick += delta * FPS
	if _tick < 1.0 and on:
		return
	var frames := int(_tick)
	_tick -= frames
	for i in MOST:
		if _frame[i] < 0:
			continue
		_frame[i] += frames
		if _frame[i] >= FRAMES[_kind[i]][1] or not on:
			_frame[i] = -1
			_alive -= 1
		_draw(i)
	if _alive == 0:
		multimesh.visible_instance_count = 0


## Splash `i`'s two pictures at its frame; out of the view with none.
func _draw(i: int) -> void:
	for part in 2:
		multimesh.set_instance_custom_data(i * 2 + part, _cell(_shows(i, part)))


## The cell of the sheet splash `i` shows of what lies on the water (`part` 0) or stands over it (1); -1 for none.
func _shows(i: int, part: int) -> int:
	var of: Array = FRAMES[_kind[i]]
	return -1 if _frame[i] < 0 else of[0] + part * of[1] + _frame[i]


## What particle.gdshader is told to draw cell `n` of the sheet: past its `share` with none (-1).
static func _cell(n: int) -> Color:
	return Color(0.0, 0.0, 2.0) if n < 0 else Color(0.0, (n + 0.5) / CELLS, 0.0)


## The fish seen swimming right under the surface: each stirs the water with its tail now and then, and splashes as it dives
## away from someone.
func _fish_by_the_surface() -> void:
	var creatures = game.creatures
	if creatures == null or creatures.wildlife == null or game.view == null:
		return
	for a in creatures.wildlife.animals:
		var deep: float = creatures.depth_of(a)
		if deep <= 0.0 or deep > STIR_DEEP or a.hop > 0.0 or not a.moving:
			continue
		if a.state == "flee":
			if _time - _frights.get(a, -INF) > FRIGHT_GAP:
				_frights[a] = _time
				add(DIP, a.pos + Vector3(0.0, deep, 0.0))
		elif randf() < STIR_LOOK / STIR_GAP:
			add(STIR, creatures.tail(a) + Vector3(0.0, deep, 0.0))
	for a in _frights.keys():
		if a.gone or _time - _frights[a] > FRIGHT_GAP:
			_frights.erase(a)
