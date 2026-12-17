extends RefCounted
## The garden decor by a house that moves (backlog 2г item 4): the wind chimes (an item's `chime`), whose tubes
## swing with the wind and ring softly near the player, the harder it blows the more often (a short "wind_chime"
## sound, no loop), and the sundials (an item's `sundial`), whose shadow turns with the sun and lengthens as it goes
## down, none at night or under thick clouds; and the lights floating on water (an item's `floats`: a floating
## lantern), which bob on its waves. Their models are drawn apart from the thing's (VoxelProps.of_item:
## `<model>_swing`, `<model>_shadow`, tools/art/voxel_garden_art.gd) and put on its node. Owned by Props, which
## tells it of the things as they come and go.

const Items := preload("res://src/shared/content/items.gd")
const Placed := preload("res://src/shared/game/placed.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const PixelView := preload("res://src/client/view/pixel_view.gd")
const VoxelProps := preload("res://src/client/view/voxel_props.gd")

const CELL := WorldData.CELL
## Where a chime's tubes hang from in its post's voxels (VoxelGardenArt.chime: the hook under the arm's end), and
## how high the hanging part's top stands over its own origin (VoxelGardenArt.CHIME_DROP).
const CHIME_HOOK := Vector3(5.5, 24.0, 4.5)
const CHIME_DROP := 17.0
## How far the tubes lean away from the wind at a wind of 1 (radians), how far they swing about that, how fast,
## and the least swing in still air.
const CHIME_LEAN := 0.14
const CHIME_SWING := 0.1
const CHIME_SWING_SPEED := 3.2
const CHIME_STILL := 0.015
## The wind (Clock.storm_wind) under which a chime is silent, and the one its rings are most often at.
const CHIME_QUIET := 0.08
const CHIME_GALE := 1.6
## The sundial's middle in its voxels (VoxelGardenArt.DIAL_MIDDLE), where the shadow starts, its strip's length
## in voxels, the gnomon's height over the plate, and the shortest and longest the shadow is drawn.
const DIAL_MIDDLE := Vector3(8.0, 9.0, 8.0)
const SHADOW_LENGTH := 6.0
const GNOMON_HIGH := 4.0
const SHADOW_SHORTEST := 0.6
const SHADOW_LONGEST := 1.25
## The sun's height (to_sun.y) under which a sundial casts no shadow, and the clouds (Clock.clouds) over which.
const SUN_LOW := 0.06
const THICK_CLOUDS := 0.85
## How far a floating light bobs up and down (world units: a voxel of its model), how fast (radians a second), and
## how much more in a wind of 1 (Clock.storm_wind).
const BOB := 1.0 / 16.0
const BOB_SPEED := 1.6
const BOB_WIND := 0.8
## The box a moving part is culled by, in its own voxels round its pivot: wide, for the view's shear (as the
## vanes' arrows, Props.VANE_BOX).
const PART_BOX := AABB(Vector3(-320.0, -320.0, -320.0), Vector3(640.0, 640.0, 640.0))

var game
## The Props that owns it (its meshes).
var props
## The chimes set down, by cell: {e, pivot (the node turned), wait (seconds to the next ring)}.
var _chimes := {}
## The sundials set down, by cell: {pivot, mesh}.
var _dials := {}
## The lights floating on water, by cell: {node, rest (where it stands still), off (its last bob)}.
var _floats := {}
var _last := -1.0


func _init(g, p) -> void:
	game = g
	props = p


## Thing `e`, drawn as `node` (Props), was set down or came into the client's copy: its moving part is put on it.
func add(e: Dictionary, node: MeshInstance3D) -> void:
	var item := Items.get_item(e.item)
	if Placed.is_chime(e):
		var pivot := _part(node, item, "_swing", CHIME_HOOK, Vector3(-0.5, -CHIME_DROP, -0.5))
		if pivot != null:
			_chimes[e.cell] = {"e": e, "pivot": pivot, "wait": randf() * 4.0}
	elif Placed.is_sundial(e):
		var pivot := _part(node, item, "_shadow", DIAL_MIDDLE, Vector3.ZERO)
		if pivot != null:
			_dials[e.cell] = pivot
			_turn_dial(pivot)


## Light `e` that floats (Placed.floats_light), drawn as `node` standing still, was set down: it bobs on the water.
func add_float(e: Dictionary, node: MeshInstance3D) -> void:
	_floats[e.cell] = {"node": node, "rest": node.position, "off": 0.0}


## The thing at `cell` was taken away.
func remove(cell: Vector3i) -> void:
	_chimes.erase(cell)
	_dials.erase(cell)
	_floats.erase(cell)


## A pivot at `at` (the thing's voxels) on `node` holding the model `<model><suffix>` of `item` moved by `shift`
## from it; null when the model is missing.
func _part(node: MeshInstance3D, item: Dictionary, suffix: String, at: Vector3, shift: Vector3) -> Node3D:
	var m = VoxelProps.of_item(item, true, suffix)
	if m == null:
		return null
	var pivot := Node3D.new()
	pivot.position = at
	var mesh := MeshInstance3D.new()
	mesh.mesh = props.meshes.of(m)
	mesh.material_override = game.world_mat
	mesh.layers = PixelView.LAYER_THINGS
	mesh.position = shift
	mesh.custom_aabb = PART_BOX
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(mesh)
	node.add_child(pivot)
	return pivot


## Each frame: the chimes swing and ring, the sundials' shadows follow the sun.
func update() -> void:
	if _chimes.is_empty() and _dials.is_empty() and _floats.is_empty():
		return
	var now := Time.get_ticks_msec() / 1000.0
	var delta := 0.0 if _last < 0.0 else minf(now - _last, 0.5)
	_last = now
	var clock = game.clock
	if clock == null:
		return
	for cell: Vector3i in _chimes.keys():
		var c: Dictionary = _chimes[cell]
		if not is_instance_valid(c.pivot):
			_chimes.erase(cell)
			continue
		_swing(c.pivot, cell, now, clock)
		_ring(c, delta, clock)
	for cell: Vector3i in _dials.keys():
		var pivot: Node3D = _dials[cell]
		if not is_instance_valid(pivot):
			_dials.erase(cell)
			continue
		_turn_dial(pivot)
	for cell: Vector3i in _floats.keys():
		var f: Dictionary = _floats[cell]
		if not is_instance_valid(f.node):
			_floats.erase(cell)
			continue
		_bob(f, cell, now, clock)


## Bobs floating light `f` (add_float) on the water, a little more in a wind; not while the build mode carries it
## off its place (Props.hold_at), where it is left as it is held.
func _bob(f: Dictionary, cell: Vector3i, t: float, clock) -> void:
	var node: MeshInstance3D = f.node
	if not node.position.is_equal_approx(f.rest + Vector3(0.0, f.off, 0.0)):
		if node.position.is_equal_approx(f.rest):
			f.off = 0.0
		return
	var blow: float = clampf(clock.storm_wind, 0.0, 2.0)
	f.off = sin(t * BOB_SPEED + cell.x * 0.9 + cell.z * 1.7) * BOB * (1.0 + BOB_WIND * blow)
	node.position = f.rest + Vector3(0.0, f.off, 0.0)


## Leans chime tubes `pivot` away from the wind and swings them about that, the more the harder it blows.
func _swing(pivot: Node3D, cell: Vector3i, t: float, clock) -> void:
	var blow: float = clampf(clock.storm_wind, 0.0, 2.5)
	var to := Vector2(cos(clock.wind_angle), sin(clock.wind_angle))
	var phase := cell.x * 1.3 + cell.z * 0.7
	var lean := CHIME_LEAN * minf(blow, 1.5) + sin(t * CHIME_SWING_SPEED * (1.0 + 0.4 * blow) + phase) * (CHIME_STILL + CHIME_SWING * blow)
	var across := sin(t * CHIME_SWING_SPEED * 1.37 + phase * 2.0) * (CHIME_STILL + CHIME_SWING * 0.5 * blow)
	# The bottom moves along the wind turned about the axis across it (up × the wind), and a little across.
	var basis := Basis(Vector3(-to.y, 0.0, to.x), lean)
	pivot.basis = Basis(Vector3(to.x, 0.0, to.y), across) * basis


## Rings chime `c` now and then when the player is within its reach, the more often the harder the wind blows.
func _ring(c: Dictionary, delta: float, clock) -> void:
	var blow: float = clock.storm_wind
	if blow < CHIME_QUIET or game.player == null or game.sound == null:
		return
	c.wait -= delta
	if c.wait > 0.0:
		return
	var item := Items.get_item(c.e.item)
	var per_minute := lerpf(item.get("chime_calm", 3.0), item.get("chime_gale", 30.0),
		clampf((blow - CHIME_QUIET) / (CHIME_GALE - CHIME_QUIET), 0.0, 1.0))
	c.wait = 60.0 / maxf(per_minute, 0.1) * randf_range(0.5, 1.5)
	var at: Vector3 = (c.pivot as Node3D).global_position
	var reach: float = item.get("chime", 0.0) * CELL
	if at.distance_to(game.player.position) <= reach:
		game.sound.play("wind_chime", at, clampf(0.5 + 0.3 * blow, 0.5, 1.0))


## Turns sundial shadow `pivot` to where the shadow falls from the sun as the sky lays it (Sky.to_sun), longer as
## it goes down; hidden at night and under thick clouds.
func _turn_dial(pivot: Node3D) -> void:
	var sky = game.get("sky")
	var clock = game.clock
	var to_sun: Vector3 = sky.to_sun if sky != null else Vector3.UP
	var lit: bool = sky != null and clock != null and to_sun.y > SUN_LOW and sky.sun_light > 0.2 and clock.clouds < THICK_CLOUDS
	pivot.visible = lit
	if not lit:
		return
	var way := Vector2(-to_sun.x, -to_sun.z)
	if way.length() < 0.01:
		pivot.scale = Vector3(SHADOW_SHORTEST, 1.0, 1.0)
		return
	way = way.normalized()
	pivot.rotation = Vector3(0.0, atan2(-way.y, way.x), 0.0)
	var long := GNOMON_HIGH * sqrt(maxf(1.0 - to_sun.y * to_sun.y, 0.0)) / maxf(to_sun.y, 0.05) / SHADOW_LENGTH
	pivot.scale = Vector3(clampf(long, SHADOW_SHORTEST, SHADOW_LONGEST), 1.0, 1.0)
