extends RefCounted
## The bees of the hives (decision 210, backlog 2в.11; Hives): by day outside winter, out of
## the rain, a cloud of bees whirls before the entrance of each settled hive near the player
## and a few fly off to the flowers round it (the clumps Grass.flower_clump finds within
## FLOWER_REACH cells), linger there and come back. Pixels only, no animals of the game: one
## MultiMesh of upright dots in the particles' material for every bee drawn, placed each frame
## from the time (no state to keep), and a soft hum near a hive (a short "bees" sound now and then, no loop).
## Owned by Props, which tells it of the hives as they come and go.

const Items := preload("res://src/shared/content/items.gd")
const Placed := preload("res://src/shared/game/placed.gd")
const Hives := preload("res://src/shared/game/hives.gd")
const Grass := preload("res://src/shared/world/grass.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const PixelView := preload("res://src/client/view/pixel_view.gd")
const ParticleShader := preload("res://shaders/particle.gdshader")

const CELL := WorldData.CELL
const PX := 1.0 / 16.0
## The bees whirling before an entrance and the ones flying to the flowers, of a hive.
const CLOUD := 10
const FLYERS := 4
## How far from the player a hive's bees are drawn (world units), and how many hives at most.
const NEAR := 14.0
const MOST_HIVES := 8
## How far from a hive its bees look for flowers (cells), and how many spots they keep.
const FLOWER_REACH := 6
const FLOWER_SPOTS := 6
## The cloud's size round the entrance (world units across, up).
const CLOUD_WIDE := 0.32
const CLOUD_HIGH := 0.22
## A flight to a flower: seconds out, at the flower and back.
const TRIP := 9.0
## Daylight under which the bees are home; rain over which they stay in.
const DAY := 0.35
const RAIN := 0.3
## The colours of a bee's pixel: its yellow and its dark band, flickering as it flies.
const YELLOW := Color(0.95, 0.74, 0.2)
const DARK := Color(0.22, 0.16, 0.08)
## Seconds between two looks at which hives are near and settled.
const LOOK_EVERY := 0.5
## Seconds between two hums of a hive near the player, and how near it hums (world units).
const HUM_EVERY := 6.0
const HUM_NEAR := 3.0

var game
## The hives set down, by cell: the thing and the flower spots of its bees (world points).
var _hives := {}
## The hives near the player with bees out: [the thing, its entrance, its flower spots].
var _out: Array = []
var _look := 0.0
var _hum := 0.0
var _node: MultiMeshInstance3D
## The time of the last frame drawn (seconds).
var _last := -1.0
var _mat: ShaderMaterial


func _init(g) -> void:
	game = g


## Hive `e` was set down (or came into the client's copy).
func add(e: Dictionary) -> void:
	_hives[e.cell] = {"e": e, "spots": []}
	_look = 0.0


## The thing at `cell` was taken away.
func remove(cell: Vector3i) -> void:
	_hives.erase(cell)
	_look = 0.0


## Each frame: now and then which hives near the player have bees out (_find), then every bee
## drawn where it is at this moment.
func update() -> void:
	if _hives.is_empty() and _out.is_empty():
		return
	var now := Time.get_ticks_msec() / 1000.0
	var delta := 0.0 if _last < 0.0 else minf(now - _last, 0.5)
	_last = now
	_look -= delta
	if _look <= 0.0:
		_look = LOOK_EVERY
		_find()
	if _out.is_empty():
		if _node != null:
			_node.visible = false
		return
	_draw(now)
	_hum -= delta
	if _hum <= 0.0:
		_hum = HUM_EVERY
		_hum_near()


## The hives near the player whose bees are out now: settled, by day, outside winter, not in
## the rain.
func _find() -> void:
	_out = []
	var clock = game.clock
	var player = game.player
	if clock == null or player == null or clock.season == clock.WINTER or clock.daylight() < DAY or clock.rain > RAIN:
		return
	for cell: Vector3i in _hives:
		var h: Dictionary = _hives[cell]
		var e: Dictionary = h.e
		if not Hives.settled_in(e) or Placed.center(e).distance_to(player.position) > NEAR:
			continue
		if h.spots.is_empty():
			h.spots = _flowers(e)
		_out.append([e, entrance(e), h.spots])
		if _out.size() >= MOST_HIVES:
			break


## Where the bees of hive `e` go in and out (world units): the middle of its front, low down, a
## little before it.
static func entrance(e: Dictionary) -> Vector3:
	var front := Placed.front_of(e)
	var mid := Placed.center(e)
	return Vector3(mid.x + front.x * 0.3, Vector3(e.cell).y * CELL + 0.3, mid.z + front.y * 0.3)


## Spots among the flowers within FLOWER_REACH cells of hive `e` (world points on their tops),
## the clumps' hearts first; where there are none, a few cells of open ground round it.
func _flowers(e: Dictionary) -> Array:
	var world = game.world
	var c: Vector3i = e.cell
	var found := []
	for dz in range(-FLOWER_REACH, FLOWER_REACH + 1):
		for dx in range(-FLOWER_REACH, FLOWER_REACH + 1):
			if absi(dx) + absi(dz) < 2:
				continue
			var clump := Grass.flower_clump(c.x + dx, c.z + dz)
			if clump > 0.0:
				found.append([clump + randf() * 0.2, Vector2i(c.x + dx, c.z + dz)])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var spots := []
	for f: Array in found:
		var col: Vector2i = f[1]
		var y: int = world.surface_y(col.x, col.y) if world != null else c.y
		if y <= 0:
			continue
		spots.append(Vector3(col.x + 0.5, y + 0.25, col.y + 0.5) * CELL)
		if spots.size() >= FLOWER_SPOTS:
			break
	while spots.size() < 3:
		var a := randf() * TAU
		spots.append(Placed.center(e) + Vector3(cos(a), -0.2, sin(a)) * 1.5)
	return spots


## Every bee out at time `t`: the cloud whirling before each entrance, the flyers on their way
## to a flower, at it, or back.
func _draw(t: float) -> void:
	_ensure()
	var mm := _node.multimesh
	var n := _out.size() * (CLOUD + FLYERS)
	if mm.instance_count < n:
		mm.instance_count = n
	mm.visible_instance_count = n
	var i := 0
	for o: Array in _out:
		var e: Dictionary = o[0]
		var door: Vector3 = o[1]
		var spots: Array = o[2]
		var seed := float(e.cell.x * 7 + e.cell.z * 13)
		for k in CLOUD:
			var s := seed + k * 1.7
			var p := door + Vector3(sin(t * 2.3 + s) * CLOUD_WIDE * (0.5 + 0.5 * sin(s)),
				absf(sin(t * 1.7 + s * 0.6)) * CLOUD_HIGH,
				cos(t * 2.9 + s * 1.3) * CLOUD_WIDE * 0.6)
			_put(mm, i, p, t, s)
			i += 1
		for k in FLYERS:
			var s := seed + 31.0 + k * 5.3
			var phase := fposmod(t / TRIP + float(k) / FLYERS + s * 0.01, 1.0)
			var spot: Vector3 = spots[(k + int(t / TRIP)) % spots.size()]
			var p: Vector3
			if phase < 0.35:
				p = _fly(door, spot, phase / 0.35, s, t)
			elif phase < 0.6:
				p = spot + Vector3(sin(t * 3.1 + s) * 0.12, absf(sin(t * 2.2 + s)) * 0.08, cos(t * 2.7 + s) * 0.12)
			else:
				p = _fly(spot, door, (phase - 0.6) / 0.4, s, t)
			_put(mm, i, p, t, s)
			i += 1


## A bee between `a` and `b`, `f` of the way: a low arc with a wobble.
static func _fly(a: Vector3, b: Vector3, f: float, s: float, t: float) -> Vector3:
	var p := a.lerp(b, f)
	p.y += sin(f * PI) * 0.45 + sin(t * 9.0 + s) * 0.03
	p.x += sin(t * 5.0 + s * 2.0) * 0.05
	return p


func _put(mm: MultiMesh, i: int, p: Vector3, t: float, s: float) -> void:
	mm.set_instance_transform(i, Transform3D(Basis(), p))
	mm.set_instance_color(i, YELLOW if fposmod(t * 6.0 + s, 1.0) < 0.75 else DARK)
	mm.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, 0.0))


## The MultiMesh of the bees, made the first time any is out.
func _ensure() -> void:
	if _node != null:
		_node.visible = true
		var light := clampf(game.clock.daylight(), 0.3, 1.0)
		_mat.set_shader_parameter("light", light)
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


## A soft hum from the nearest hive with bees out when the player stands by it.
func _hum_near() -> void:
	var player = game.player
	if player == null or game.sound == null:
		return
	for o: Array in _out:
		if (o[1] as Vector3).distance_to(player.position) < HUM_NEAR:
			game.sound.play("bees", o[1], 0.6)
			return
