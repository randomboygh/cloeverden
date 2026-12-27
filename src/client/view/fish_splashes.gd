extends MultiMeshInstance3D
## The splashes the fish make on the water (the user's ask, 2026-12-22): one breaking out of it in a leap (LEAP), falling back
## in (PLUNGE), something small going in (DIP: a little fish, one diving away in a fright, the points of a leister), and the
## small wake behind one swimming right under the surface (WAKE). They are what all the water's own are made of
## (WaterEffects.splash, the boats' wake): drops of one pixel thrown up and falling, broken rings running out, two arms of
## waves drifting apart, in the same colours (RING_FADE, DROP_FADE), no outline. Only laid out beforehand, picture by picture
## (assets/fish_splashes.png, made by tools/art/animals/splashes.py), for a whole shoal splashes at once: all are one MultiMesh
## of MOST splashes, two pictures each, what lies on the water and what flies over it, with particle.gdshader (no shader of its own).
## They all go on a picture at the same time, FLIES a second, so nothing is told to the screen between two of them, and with none
## about it is not drawn at all. Held by WaterEffects (its part RINGS_PART, setting «Вода» 1 and up), stepped by it.

const PixelView := preload("res://src/client/common/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const ParticleShader := preload("res://shaders/particle.gdshader")
const Sheet := preload("res://assets/fish_splashes.png")

enum {LEAP, PLUNGE, DIP, WAKE}

const PX := 1.0 / 16.0
const CELL := WorldData.CELL
## The sheet's cells: their side in pixels, how many, and by how many rows the point the drops are thrown from lies under a
## cell's middle.
const SIDE := 40
const CELLS := 100
const FOOT := 7
## Each splash's pictures: the first cell of what lies on the water and how many there are, then the same of what flies over
## it. A wake has nothing flying: its second row is the same piece going up to the right, the first one to the right.
const FRAMES := {LEAP: [0, 11, 11, 16], PLUNGE: [27, 14, 41, 20], DIP: [61, 10, 71, 11], WAKE: [82, 9, 91, 9]}
## Pictures a second of what flies, and how many of them one of what lies on the water stays, one of a wake.
const FLIES := 24.0
const LIES := 2
const WAKE_LIES := 3
## How the rings and the drops of all the water's splashes fade over their lives (WaterEffects.splash): evenly spaced colours.
const RING_FADE := [Color(0.86, 0.94, 0.96, 0.85), Color(0.8, 0.9, 0.94, 0.5), Color(0.8, 0.9, 0.94, 0.0)]
const DROP_FADE := [Color(0.95, 0.98, 1.0), Color(0.82, 0.92, 0.97), Color(0.7, 0.84, 0.92, 0.6)]
## Splashes at once, and how many of them are kept free of WAKE for the others.
const MOST := 64
const KEPT := 14
## How high over the water what lies on it is drawn (world units).
const ABOVE := 0.02
## A fish swimming no deeper than this (world units, Creatures.depth_of) no farther than WAKE_REACH from the view's middle leaves
## a wake now and then: a piece of it every WAKE_STEP world units on, WAKE_PIECES of them on average, begun again about WAKE_GAP
## seconds after. Looked at every LOOK seconds.
const WAKE_DEEP := 0.4
const WAKE_REACH := 24.0
const WAKE_STEP := 5.5 * PX
const WAKE_PIECES := 8
const WAKE_GAP := 2.2
const LOOK := 0.1
## A fish this near a hull (world units, Boats.covers) leaves none: it would lie over the floor of the boat.
const WAKE_CLEAR := 0.4
## Seconds after a fish's fright before another one of its makes a DIP.
const FRIGHT_GAP := 3.0

var game
## The WaterEffects holding these (its water_top).
var water
## By splash: its kind, its age in pictures of what flies (-1 for a place free) and its first cell of what lies on the water.
var _kind := PackedInt32Array()
var _age := PackedInt32Array()
var _lies := PackedInt32Array()
var _alive := 0
var _tick := 0.0
var _look := 0.0
var _light := -1.0
## The splashes to come (add with a delay): [seconds left, kind, at].
var _later := []
## The fish leaving a wake now: the animal -> where it was at the last piece of it.
var _wakes := {}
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
	_lies.resize(MOST)
	_age.resize(MOST)
	_age.fill(-1)
	# The splashes are put in world coordinates anywhere round the view.
	custom_aabb = AABB(Vector3(-1e5, -1e3, -1e5), Vector3(2e5, 2e3, 2e5))


## A splash of kind `kind` (any but WAKE) in `delay` seconds where the water is at or near world point `at` (its surface found,
## WaterEffects.water_top), turned and mirrored by chance. Nothing where there is no open water, nor with too many about.
func add(kind: int, at: Vector3, delay := 0.0) -> void:
	if delay > 0.0:
		_later.append([delay, kind, at])
	else:
		_put(kind, at, randi() % 4, randf() < 0.5, FRAMES[kind][0])


## A piece of wake at world point `at`, as `add` puts a splash, its fish going the way `way` (world x and z).
func wake(at: Vector3, way: Vector2) -> void:
	if _alive >= MOST - KEPT:
		return
	var eighth := _eighth(way)
	@warning_ignore("integer_division")
	_put(WAKE, at, eighth / 2, false, FRAMES[WAKE][2 * (eighth % 2)])


## The way `way` (world x and z) as it goes on the screen, in eighths of a turn: 0 to the right, 1 up to the right, 2 up.
static func _eighth(way: Vector2) -> int:
	return posmod(roundi(-PixelView.screen_dir(way).angle() / (PI / 4.0)), 8)


func _put(kind: int, at: Vector3, quarter: int, mirrored: bool, first: int) -> void:
	var i := _age.find(-1)
	if i < 0:
		return
	var top: float = water.water_top(floori(at.x / CELL), floori(at.z / CELL), floori(at.y / CELL))
	if top == -INF:
		return
	_kind[i] = kind
	_age[i] = 0
	_lies[i] = first
	_alive += 1
	var places := _places(Vector3(at.x, top, at.z), quarter, mirrored)
	multimesh.set_instance_transform(i * 2, places[0])
	multimesh.set_instance_transform(i * 2 + 1, places[1])
	_draw(i)
	multimesh.visible_instance_count = MOST * 2


## Where the two pictures of a splash go, its middle at point `at` of the water's surface: the one that lies on it, its top
## away from the viewer (the shader turns both to the camera) and then turned `quarter` quarters to the left, seen from above;
## and the one that stands over it; `mirrored`: both left for right.
static func _places(at: Vector3, quarter: int, mirrored: bool) -> Array[Transform3D]:
	var side := -1.0 if mirrored else 1.0
	var way := Vector2.from_angle(quarter * PI / 2.0).round()
	var lies := PixelView.snap(at) + Vector3(0.0, ABOVE, 0.0)
	var foot := FOOT * PX / (PixelView.slope if PixelView.slope > 0.01 else 1.0)
	return [Transform3D(Basis(Vector3(way.x, 0.0, -way.y) * side, Vector3(-way.y, 0.0, -way.x), Vector3.UP), lies),
		Transform3D(Basis(Vector3(side, 0.0, 0.0), Vector3.UP, Vector3(0.0, 0.0, 1.0)), lies + Vector3(0.0, foot, 0.0))]


## Steps them by `delta` seconds; `on` false takes them all away; `light` how lit the open sky is (WaterEffects._light).
func step(delta: float, on: bool, light: float) -> void:
	_time += delta
	if on:
		_look -= delta
		if _look <= 0.0:
			_look = LOOK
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
	_tick += delta * FLIES
	if _tick < 1.0 and on:
		return
	var on_by := int(_tick)
	_tick -= on_by
	for i in MOST:
		if _age[i] < 0:
			continue
		_age[i] += on_by
		if _age[i] >= maxi(_lasts(_kind[i], 0), _lasts(_kind[i], 1)) or not on:
			_age[i] = -1
			_alive -= 1
		_draw(i)
	if _alive == 0:
		multimesh.visible_instance_count = 0


## How many pictures of what flies a splash of `kind` lasts: what lies on the water (`part` 0), what flies over it (1).
static func _lasts(kind: int, part: int) -> int:
	if kind == WAKE:
		return FRAMES[kind][1] * WAKE_LIES if part == 0 else 0
	return FRAMES[kind][1] * LIES if part == 0 else FRAMES[kind][3]


## Splash `i`'s two pictures at its age, faded by it; out of the view with none.
func _draw(i: int) -> void:
	for part in 2:
		var n := _shows(i, part)
		multimesh.set_instance_custom_data(i * 2 + part, _cell(n))
		if n >= 0:
			multimesh.set_instance_color(i * 2 + part, _faded(RING_FADE if part == 0 else DROP_FADE, float(_age[i]) / _lasts(_kind[i], part)))


## The cell of the sheet splash `i` shows of what lies on the water (`part` 0) or flies over it (1); -1 for none.
func _shows(i: int, part: int) -> int:
	var kind := _kind[i]
	if _age[i] < 0 or _age[i] >= _lasts(kind, part):
		return -1
	@warning_ignore("integer_division")
	return FRAMES[kind][2] + _age[i] if part == 1 else _lies[i] + _age[i] / (WAKE_LIES if kind == WAKE else LIES)


## The colour of `fade` (three evenly spaced) at share `k` (0..1) of a life.
static func _faded(fade: Array, k: float) -> Color:
	return fade[0].lerp(fade[1], k * 2.0) if k < 0.5 else fade[1].lerp(fade[2], k * 2.0 - 1.0)


## What particle.gdshader is told to draw cell `n` of the sheet: past its `share` with none (-1).
static func _cell(n: int) -> Color:
	return Color(0.0, 0.0, 2.0) if n < 0 else Color(0.0, (n + 0.5) / CELLS, 0.0)


## A bird of a flock swimming (Creatures.floats) leaves its wake all the way it goes.
func _wake_behind(a, view: Vector2) -> void:
	if not a.moving or PixelView.screen_plane(a.pos).distance_to(view) > WAKE_REACH:
		_wakes.erase(a)
		return
	var from: Vector3 = _wakes.get(a, a.pos)
	var way := Vector2(a.pos.x - from.x, a.pos.z - from.z)
	if not _wakes.has(a) or way.length() >= WAKE_STEP:
		_wakes[a] = a.pos
		if way != Vector2.ZERO:
			wake(a.pos - Vector3(way.x, 0.0, way.y).normalized() * 0.4, way)


## The fish seen swimming right under the surface: each leaves a wake behind its tail now and then, and splashes as it dives
## away from someone.
func _fish_by_the_surface() -> void:
	var creatures = game.creatures
	if creatures == null or creatures.wildlife == null or game.view == null:
		return
	var view: Vector2 = game.view.cam_target
	var hulls: Array = game.boats.keels() if game.boats != null else []
	for a in creatures.wildlife.animals:
		var deep: float = creatures.depth_of(a)
		if creatures.floats(a):
			_wake_behind(a, view)
			continue
		if deep <= 0.0 or deep > WAKE_DEEP or a.hop > 0.0 or not a.moving or PixelView.screen_plane(a.pos).distance_to(view) > WAKE_REACH \
				or not hulls.is_empty() and game.boats.covers(hulls, a.pos, WAKE_CLEAR):
			_wakes.erase(a)
		elif a.state == "flee":
			_wakes.erase(a)
			if _time - _frights.get(a, -INF) > FRIGHT_GAP:
				_frights[a] = _time
				add(DIP, a.pos + Vector3(0.0, deep, 0.0))
		elif _wakes.has(a):
			var way := Vector2(a.pos.x - _wakes[a].x, a.pos.z - _wakes[a].z)
			if way.length() >= WAKE_STEP:
				_wakes[a] = a.pos
				wake(creatures.tail(a) + Vector3(0.0, deep, 0.0), way)
				if randi() % WAKE_PIECES == 0:
					_wakes.erase(a)
		elif randf() < LOOK / WAKE_GAP:
			_wakes[a] = a.pos
	for a in _wakes.keys():
		if a.gone:
			_wakes.erase(a)
	for a in _frights.keys():
		if a.gone or _time - _frights[a] > FRIGHT_GAP:
			_frights.erase(a)
