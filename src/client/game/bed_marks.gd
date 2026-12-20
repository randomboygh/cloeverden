extends RefCounted
## Marks over the beds near the player in the farming mode (queue 2и item 7, «Сухие и спелые
## грядки видно»): a blue drop over a crop that wants water (growing, not ripe, its bed or
## ground dry: ActionsFarm.wet_at), a golden sparkle twinkling over a ripe one, so a garden
## tells at a glance where to water and where to reap. Only the beds within REACH cells of the
## player, only while the farming mode is on. One MultiMesh of upright pictures (the particle
## shader with a `shape` of FRAMES side by side), drawn nearer the camera than the crops under
## it; the beds round the player are looked over every LOOK seconds. Owned by Props.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const PixelView := preload("res://src/client/view/pixel_view.gd")
const ParticleShader := preload("res://shaders/particle.gdshader")

const CELL := WorldData.CELL
## Where the crops that need no watering grow (ActionsFarm.dry_crop: on water, on bare ground).
const DRY_GROWS := ["water", "bare"]
const PX := 1.0 / 16.0
## How far from the player's cell (cells, each way along x and z) the beds are marked.
const REACH := 8
## The most marks drawn at once (the nearest beds first).
const MOST := 64
## Seconds between looks over the beds round the player.
const LOOK := 0.4
## How high over the bed's top a mark hangs (world units), and how far it bobs (pixels) and
## how fast (bobs a second).
const HIGH := 0.8
const BOB_PX := 1.0
const BOB_SPEED := 0.9
## World units a mark is drawn nearer the camera in depth alone, so the crop it hangs over does
## not hide it (particle.gdshader `behind`).
const NEAR := 3.0
## How long a twinkle of the sparkle lasts, the time between two (seconds) and how much brighter
## it shines then.
const TWINKLE := 0.35
const TWINKLE_EVERY := 1.6
const TWINKLE_GLOW := 1.4
## The pictures, each SIDE pixels square, side by side: the drop, the sparkle. A dark edge (EDGES)
## is filled in by itself round the drawn pixels, so they read over light ground and snow.
const SIDE := 7
const FRAMES := [
	[
		".......",
		"...b...",
		"..bbb..",
		".bwbbb.",
		".bbbbd.",
		"..ddd..",
		".......",
	],
	[
		".......",
		"...y...",
		"..yoy..",
		".yoWoy.",
		"..yoy..",
		"...y...",
		".......",
	],
]
const INKS := {
	"b": Color(0.36, 0.66, 1.0), "w": Color(0.88, 0.96, 1.0), "d": Color(0.22, 0.44, 0.82),
	"y": Color(1.0, 0.78, 0.22), "o": Color(1.0, 0.93, 0.55), "W": Color(1.0, 1.0, 0.95),
}
const EDGES := [Color(0.08, 0.14, 0.3), Color(0.32, 0.2, 0.04)]

var game
## The beds marked now: [world point of the mark's foot, frame (0 drop, 1 sparkle), phase 0..1].
var marks: Array = []
var _look_at := 0.0
var _time := 0.0
var _node: MultiMeshInstance3D
static var _shape: ImageTexture


func _init(g) -> void:
	game = g


## Each frame: the beds round the player looked over now and then while the farming mode is on,
## their marks bobbing and twinkling.
func update(delta: float) -> void:
	var farm = game.get("farm")
	var on: bool = farm != null and farm.on and game.world != null and game.player != null
	if not on:
		if _node != null:
			_node.visible = false
		marks.clear()
		_look_at = 0.0
		return
	_time += delta
	if _time >= _look_at:
		_look_at = _time + LOOK
		look(game.world, game.player.position, game.clock.now())
	_draw()


## The beds within REACH of world point `me` that want water or are ripe, the nearest first, at
## time `now` (Clock.now).
func look(world, me: Vector3, now: float) -> void:
	var mine := Vector2i(floori(me.x / CELL), floori(me.z / CELL))
	var found := []
	var lo := WorldData.chunk_key(mine.x - REACH, mine.y - REACH)
	var hi := WorldData.chunk_key(mine.x + REACH, mine.y + REACH)
	for kz in range(lo.y, hi.y + 1):
		for kx in range(lo.x, hi.x + 1):
			var beds: Dictionary = world.fields_in(Vector2i(kx, kz))
			for c: Vector3i in beds:
				if absi(c.x - mine.x) > REACH or absi(c.z - mine.y) > REACH:
					continue
				var frame := want(beds[c], now, world.get_cell(c.x, c.y, c.z))
				if frame < 0:
					continue
				var d := Vector2(c.x - mine.x, c.z - mine.y).length_squared()
				found.append([d, c, frame])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	marks.clear()
	for i in mini(found.size(), MOST):
		var c: Vector3i = found[i][1]
		var phase := fposmod(float(c.x) * 0.37 + float(c.z) * 0.61, 1.0)
		marks.append([Vector3((c.x + 0.5) * CELL, (c.y + 1) * CELL + HIGH, (c.z + 0.5) * CELL), found[i][2], phase])


## The mark bed record `f` (WorldData.fields) on ground of material `m` wants at time `now`: 1 the
## sparkle (ripe), 0 the drop (a crop growing dry), -1 none (no crop, a sapling, a crop that needs
## no water, wet). A bed is dry by its material (Mat.BED: the server sends a cell, not the record,
## when a bed is watered or dries); a wild crop by its record (sent again when watered,
## ActionsFarm.wet). A giant crop is marked once, on its root's bed.
static func want(f: Array, now: float, m: int) -> int:
	var id: String = f[0]
	if id == "" or Plants.is_sapling(id):
		return -1
	if f.size() >= 7 and int(f[6]) > 1:
		return -1
	if Plants.ripe(id, f[1]):
		return 1
	if Plants.BY_ID.get(id, {}).get("grows", "field") in DRY_GROWS:
		return -1
	if Mat.is_bed(m):
		return 0 if m == Mat.BED else -1
	return -1 if f[2] > now else 0


func _draw() -> void:
	_ensure()
	var mm := _node.multimesh
	var n := marks.size()
	if mm.instance_count < n:
		mm.instance_count = maxi(n, 16)
	for i in n:
		var m: Array = marks[i]
		var phase: float = m[2]
		var bob := roundf(sin((_time * BOB_SPEED + phase) * TAU) * BOB_PX) * PX
		var frame: int = m[1]
		var glow := 1.0
		if frame == 1 and fposmod(_time / TWINKLE_EVERY + phase, 1.0) < TWINKLE / TWINKLE_EVERY:
			glow = TWINKLE_GLOW
		mm.set_instance_transform(i, Transform3D(Basis(), m[0] + Vector3(0.0, bob, 0.0)))
		mm.set_instance_color(i, Color(glow, glow, glow))
		# The frame by the custom data's z (particle.gdshader: z × frames).
		mm.set_instance_custom_data(i, Color(0.0, 0.0, (float(frame) + 0.5) / FRAMES.size(), 0.0))
	mm.visible_instance_count = n
	_node.visible = n > 0


## The MultiMesh of the marks, made the first time the farming mode marks a bed.
func _ensure() -> void:
	if _node != null:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(SIDE, SIDE) * PX
	var mat := ShaderMaterial.new()
	mat.shader = ParticleShader
	mat.set_shader_parameter("brightness", 1.0)
	mat.set_shader_parameter("shape", shape())
	mat.set_shader_parameter("frames", FRAMES.size())
	mat.set_shader_parameter("behind", -NEAR)
	quad.material = mat
	mm.mesh = quad
	mm.instance_count = 16
	mm.visible_instance_count = 0
	_node = MultiMeshInstance3D.new()
	_node.multimesh = mm
	_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_node.extra_cull_margin = 64.0
	_node.layers = PixelView.LAYER_THINGS
	game.world_root.add_child(_node)


## The pictures of FRAMES side by side, each with its dark edge, made once.
static func shape() -> ImageTexture:
	if _shape != null:
		return _shape
	var img := Image.create_empty(SIDE * FRAMES.size(), SIDE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for f in FRAMES.size():
		var rows: Array = FRAMES[f]
		for y in SIDE:
			for x in SIDE:
				var ch: String = rows[y][x]
				if INKS.has(ch):
					img.set_pixel(f * SIDE + x, y, INKS[ch])
					continue
				for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var p := Vector2i(x, y) + o
					if p.x >= 0 and p.y >= 0 and p.x < SIDE and p.y < SIDE and INKS.has(rows[p.y][p.x]):
						img.set_pixel(f * SIDE + x, y, EDGES[f])
						break
	_shape = ImageTexture.create_from_image(img)
	return _shape
