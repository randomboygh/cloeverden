extends RefCounted
## The bees of the hives (decision 210, backlog 2в.11; Hives): by day outside winter, out of
## the rain, a cloud of bees drifts slowly before the entrance of each settled hive near the player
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
## How fast the cloud before an entrance drifts (radians a second: a slow, lazy whirl).
const CLOUD_PACE := 0.9
## A flight to a flower: the whole trip in seconds, and the parts of it spent on the way out
## (up to OUT) and at the flower (up to BACK); the rest is the way home.
const TRIP := 20.0
const OUT := 0.3
const BACK := 0.7
## Daylight under which the bees are home; rain over which they stay in.
const DAY := 0.35
const RAIN := 0.3
## The colours of the bees' pixels: their yellow and the dark of their bands.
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
## The bees' own clock (seconds of game time: it follows the game's pace and stops with it).
var _t := 0.0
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
	var delta := minf(game.world_root.get_process_delta_time(), 0.5)
	_t += delta
	var now := _t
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


## Every bee out at time `t`: the cloud drifting lazily before each entrance, the flyers on their
## way to a flower, at it, or back. Each flyer takes its flower from the same trip count as its
## phase, so it never jumps to another flower halfway.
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
			var p := door + Vector3(sin(t * CLOUD_PACE * (0.8 + 0.3 * sin(s)) + s) * CLOUD_WIDE * (0.5 + 0.5 * sin(s)),
				(0.5 + 0.5 * sin(t * CLOUD_PACE * 0.7 + s * 0.6)) * CLOUD_HIGH,
				cos(t * CLOUD_PACE * 1.2 + s * 1.3) * CLOUD_WIDE * 0.6)
			_put(mm, i, p, s)
			i += 1
		for k in FLYERS:
			var s := seed + 31.0 + k * 5.3
			var trip := t / TRIP + float(k) / FLYERS + fposmod(s * 0.01, 1.0)
			var phase := trip - floorf(trip)
			var spot: Vector3 = spots[(k + int(floorf(trip))) % spots.size()]
			var p: Vector3
			if phase < OUT:
				p = _fly(door, spot, phase / OUT, s, t)
			elif phase < BACK:
				# At the flower: a slow hover from one blossom of the clump to the next and back.
				var f := (phase - OUT) / (BACK - OUT)
				var a := s + floorf(f * 2.0) * 2.1
				var g := smoothstep(0.0, 1.0, fposmod(f * 2.0, 1.0))
				var hop := Vector3(cos(a), 0.0, sin(a)).lerp(Vector3(cos(a + 2.1), 0.0, sin(a + 2.1)), g) * 0.12
				p = spot + hop + Vector3(0.0, 0.03 + 0.03 * sin(t * 1.5 + s), 0.0)
			else:
				p = _fly(spot, door, (phase - BACK) / (1.0 - BACK), s, t)
			_put(mm, i, p, s)
			i += 1


## A bee between `a` and `b`, `f` of the way: a low arc, easing off and in, with a gentle sway.
static func _fly(a: Vector3, b: Vector3, f: float, s: float, t: float) -> Vector3:
	var p := a.lerp(b, smoothstep(0.0, 1.0, f))
	p.y += sin(f * PI) * 0.45 + sin(t * 2.0 + s) * 0.02
	p.x += sin(t * 1.3 + s * 2.0) * 0.03
	return p


## Bee `s` at `p`, in its own steady colour (most yellow, some a darker amber): no blinking.
func _put(mm: MultiMesh, i: int, p: Vector3, s: float) -> void:
	mm.set_instance_transform(i, Transform3D(Basis(), p))
	mm.set_instance_color(i, YELLOW if fposmod(s * 3.7, 1.0) < 0.7 else YELLOW.lerp(DARK, 0.4))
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
