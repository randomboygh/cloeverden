extends RefCounted
## Marks over the beds near the player in the farming mode (queue 2и item 7, «Сухие и спелые
## грядки видно»): a blue drop over a crop that wants water (growing, not ripe, its bed or
## ground dry: ActionsFarm.wet_at), a golden sparkle twinkling over a ripe one, so a garden
## tells at a glance where to water and where to reap. Only the beds within REACH cells of the
## player, only while the farming mode is on. Drawn all at once (PixelMarks), nearer the camera
## than the crops under them; the beds round the player are looked over every LOOK seconds.
## Owned by Props.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const PixelMarks := preload("res://src/client/game/pixel_marks.gd")

const CELL := WorldData.CELL
## Where the crops that need no watering grow (ActionsFarm.dry_crop: on water, on bare ground).
const DRY_GROWS := ["water", "bare"]
## How far from the player's cell (cells, each way along x and z) the beds are marked.
const REACH := 8
## The most marks drawn at once (the nearest beds first).
const MOST := 64
## Seconds between looks over the beds round the player.
const LOOK := 0.4
## How high over the bed's top a mark hangs (world units up the picture: a crop is as tall in it at any tilt of the camera).
const HIGH := 0.8
## How long a twinkle of the sparkle lasts, the time between two (seconds) and how much brighter
## it shines then.
const TWINKLE := 0.35
const TWINKLE_EVERY := 1.6
const TWINKLE_GLOW := 1.4
## The pictures, each 7 pixels square, side by side: the drop, the sparkle. A dark edge (EDGES)
## is filled in by itself round the drawn pixels, so they read over light ground and snow.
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
## The beds marked now: [the middle of the bed's top (world), frame (0 drop, 1 sparkle), phase 0..1].
var marks: Array = []
var _look_at := 0.0
var _time := 0.0
var _drawn: PixelMarks
static var _shape: ImageTexture


func _init(g) -> void:
	game = g


## Each frame: the beds round the player looked over now and then while the farming mode is on,
## their marks bobbing and twinkling.
func update(delta: float) -> void:
	var farm = game.get("farm")
	var on: bool = farm != null and farm.on and game.world != null and game.player != null
	if not on:
		if _drawn != null:
			_drawn.draw([])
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
		marks.append([Vector3(c.x + 0.5, c.y + 1, c.z + 0.5) * CELL, found[i][2], phase])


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
	if _drawn == null:
		_drawn = PixelMarks.new(game, shape(), FRAMES.size())
	var list := []
	for m: Array in marks:
		var phase: float = m[2]
		var glow := 1.0
		if m[1] == 1 and fposmod(_time / TWINKLE_EVERY + phase, 1.0) < TWINKLE / TWINKLE_EVERY:
			glow = TWINKLE_GLOW
		list.append([m[0], m[1], glow, HIGH + PixelMarks.bob(_time, phase)])
	_drawn.draw(list)


## The pictures of FRAMES side by side, each with its dark edge, made once.
static func shape() -> ImageTexture:
	if _shape == null:
		_shape = PixelMarks.texture_of(FRAMES, INKS, EDGES)
	return _shape
