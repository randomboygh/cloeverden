extends RefCounted
## The shots of the themed video «Sky and weather» of 2026-12-28 (PRs #1853-#1905): tools/promo/make_weekly.py renders
## them through tools/shot.gd `--shots`, one Godot run each (tools/promo/README.md, «The weekly video»). Keys as in
## tools/shot/shots.gd; each clip is played by a function here (`film`, tools/shot/film.gd) by the game's own rules of the
## weather, the eclipse and the meteorite, only their hour is the clip's. 24 frames a second, no interface.

const Film := preload("res://tools/shot/film.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const Falls := preload("res://src/shared/world/falls.gd")
const RainFront := preload("res://src/shared/game/nature/rain_front.gd")
const Meteorites := preload("res://src/shared/game/nature/meteorites.gd")

const CELL := WorldData.CELL
## What every scene has: the land settled first, close up (×7 on 9:16), high-quality shadows, a walker its function leads.
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true, "shadow_quality": 4,
	"clear_glass": true, "warm": true, "walk": 0.0, "walk_lead": 0, "run_up": 1, "settings": {"pixel_scale": 4}}

static var SHOTS := {
	# Dew on the grass at sunrise (#1880): a walk through a web strung between two bushes.
	"sky-dew": {"film": _dew, "film_lead": 40,
		"time": 0.3, "season": 1, "weather": "clear", "at": [606, -859], "dew": 1.0, "wind": 0.15, "gust": 0.2, "beasts": [],
		"looks": {"build": "thin", "skin": 2, "hair": "braids", "hair_colour": 5, "eyes": 3, "face": "freckles"},
		"wear": [["tools:straw_hat", "plants:dye_yellow"], ["tools:linen_shirt", "plants:dye_red"], ["tools:linen_trousers", "plants:dye_blue"]],
		"frames_every": 140}.merged(CLIP),
	# The eclipse (#1871): crescents of light under the trees, the moon's shadow, the dark, the sun again.
	"sky-eclipse": {"film": _eclipse, "film_lead": 60,
		"time": 0.45, "season": 1, "weather": "clear", "forest": true, "cabin": true, "cabin_front": 8, "beasts": [],
		"flock": [["animals:hen", "red", -4, 1, {}], ["animals:hen", "red", -3, 4, {}], ["animals:hen", "wild", 5, 3, {}], ["animals:rooster", "wild", 4, 0, {}]], "acts": [[0, 0, "awake"]],
		"looks": {"build": "stocky", "skin": 5, "hair": "topknot", "hair_colour": 4, "eyes": 1, "face": "beard"},
		"wear": [["tools:linen_shirt", "plants:dye_yellow"], ["tools:linen_trousers", "plants:dye_red"], "tools:high_boots"],
		"frames_every": 198}.merged(CLIP),
	# The wall of rain (#1889): the front of a downpour overtakes a walker on the road.
	"sky-rain": {"film": _rain, "film_lead": 72,
		"time": 0.45, "season": 1, "weather": "cloudy", "roads": true, "plant": [["plants:oak", -6, -8], ["plants:linden", 9, -9], ["plants:oak", 22, -8], ["plants:linden", 34, -9]], "bushes": [["plants:raspberry", 15, -3], ["plants:raspberry", 5, 5]],
		"clear_trees": [-12, -4, 46, 26], "clear_leaves": true, "mow": [-12, -3, 46, 4], "beasts": [],
		"looks": {"build": "normal", "skin": 1, "hair": "ponytail", "hair_colour": 6, "eyes": 0, "face": "blush"},
		"wear": [["tools:hood", "plants:dye_red"], ["tools:linen_shirt", "plants:dye_yellow"], ["tools:linen_trousers", "plants:dye_blue"], "tools:high_boots"],
		"frames_every": 142}.merged(CLIP),
	# Steam after a summer rain (#1905): the sun comes out, the roof and the yard steam.
	"sky-steam": {"film": _steam, "film_lead": 130,
		"time": 0.56, "season": 1, "weather": "cloudy", "rain": false, "at": [1164, -808], "beasts": [],
		"clear_trees": [-12, -14, 12, 30], "clear_leaves": true, "level": [-11, -13, 11, 14],
		"houses": [["core:cabin", 0, -7]], "plant": [["plants:linden", -9, -14], ["plants:oak", 10, -13]],
		"bushes": [["plants:raspberry", -8, 0], ["plants:raspberry", 8, 3], ["plants:raspberry", -6, 9]], "put": [["tools:rain_barrel", [5, -3]]], "mow": [-11, -3, 11, 14],
		"looks": {"build": "normal", "skin": 7, "hair": "curls", "hair_colour": 1, "eyes": 2},
		"wear": [["tools:bandana", "plants:dye_red"], ["tools:linen_shirt", "plants:dye_teal"], ["tools:kilt", "plants:dye_red"], "tools:sandals"],
		"frames_every": 170}.merged(CLIP),
	# A rainbow in the spray of a waterfall (#1883).
	"sky-rainbow": {"film": _rainbow, "film_lead": 170,
		"time": 0.64, "season": 1, "weather": "clear", "at": [-590, -1880], "turn": 6, "wind": 0.15, "gust": 0.2, "beasts": [],
		"looks": {"build": "thin", "skin": 4, "hair": "long", "hair_colour": 1, "eyes": 5},
		"wear": ["plants:wild_wreath", ["tools:linen_shirt", "plants:dye_violet"], ["tools:linen_trousers", "plants:dye_blue"], "tools:sandals"],
		"acts": [[62, 150, "gesture", "sit"]], "no_marks": true, "frames_every": 142}.merged(CLIP),
	# The meteorite (#1853): over a walker by a fire in the night taiga, and its burst far beyond the wood.
	"sky-meteor": {"film": _meteor, "film_lead": 60,
		"time": 0.95, "moon": 0.7, "season": 1, "weather": "clear", "at": [2750, 1553], "beasts": [],
		"clear_trees": [[-5, -5, 7, 24]], "clear_leaves": true, "put": [["core:campfire", [2, 1]]], "mow": [-5, -5, 7, 8],
		"looks": {"build": "normal", "skin": 3, "hair": "short", "hair_colour": 4, "eyes": 4, "face": "stubble"},
		"wear": [["animals:wool_sweater", "plants:dye_yellow"], "tools:leather_trousers", "tools:high_boots"],
		"frames_every": 246}.merged(CLIP),
}


# --- What the clips share -------------------------------------------------------------

## The bag slows no one, no first steps' hints.
static func _stage(f: Film) -> void:
	f.main.character.inventory.heavy = false
	f.main.host.player.inventory.heavy = false
	f.main.settings.values.first_steps = false


## A value (a number or a Vector2) going through `points` ([[frame, value], ...]) at frame `i`, at rest at each.
static func _eased(points: Array, i: float) -> Variant:
	if i <= points[0][0]:
		return points[0][1]
	for k in range(1, points.size()):
		if i < points[k][0]:
			return lerp(points[k - 1][1], points[k][1], smoothstep(points[k - 1][0], points[k][0], i))
	return points[-1][1]


## The walker's push at frame `i` (Vector2 x east, y south, length 1 a run), and the camera `off` cells off them, coming
## after them softly, so a step up is no jolt.
static func _lead(f: Film, push: Vector2, off: Vector2) -> void:
	if f.main.bot != null:
		f.main.bot.way = push
	var at: Vector3 = f.main.player.position + Vector3(off.x * CELL, 0.5, off.y * CELL)
	var was: Vector3 = f.memo.get("cam", at)
	f.memo.cam = Vector3(at.x, lerpf(was.y, at.y, 0.12), at.z)
	f.main.view.free_at = f.memo.cam
	f.main.view.cam_target = PixelView.screen_plane(f.memo.cam)


## The player put `off` cells off the clip's first place.
static func _put(f: Film, off: Vector2) -> void:
	var at: Vector3 = f.home / CELL + Vector3(off.x, 0.0, off.y)
	at.y = f.main.world.surface_y(floori(at.x), floori(at.z))
	f.main.player.position = at * CELL
	f.main.host.player.teleport(at * CELL)


## The camera on the spot `off` cells off the clip's first place, whatever the walker does.
static func _look(f: Film, off: Vector2) -> void:
	var at: Vector3 = f.home + Vector3(off.x * CELL, 0.5, off.y * CELL)
	f.main.view.free_at = at
	f.main.view.cam_target = PixelView.screen_plane(at)


# --- The scenes -----------------------------------------------------------------------

static func _dew(f: Film, i: int) -> void:
	if f.first:
		_stage(f)
		f.main.session.clock.morning_fog_pin = 0
		_put(f, Vector2(-1.4, -13.0))
		# The first sun goes level through the trees: its shafts and flecks would lie over the grass as bright strips.
		for shaft: Node3D in f.main.sun_rays.shafts:
			shaft.layers = 0
		for fleck: Node3D in f.main.sun_rays.flecks:
			fleck.layers = 0
	# From the far side towards us through the web between the two bushes, four cells before the shot's place; then she stops
	# to look round.
	f.main.bot.way = Vector2(0.0, _eased([[-10, 0.0], [4, 0.42], [96, 0.42], [116, 0.0]], i))
	_look(f, Vector2(-1.4, _eased([[0, -6.5], [139, -3.0]], i)))


## How much of the sun is covered at the clip's frames, the middle of the eclipse, and its length and dark part (days).
const COVERED := [[0, 0.8], [40, 0.925], [84, 0.96], [108, 1.0]]
const PASSES := 118
const UNCOVERED := [[124, 1.0], [140, 0.96], [172, 0.925], [226, 0.78]]
const LENGTH := 0.1
const DARK := 0.04


static func _eclipse(f: Film, i: int) -> void:
	if f.first:
		_stage(f)
	var clock = f.main.session.clock
	var out := i >= PASSES
	var points: Array = UNCOVERED if out else COVERED
	var e: float = Film.along(points, i)
	var gone := clampf(e, 0.0, 1.0) * (LENGTH - DARK) * 0.5
	if e >= 1.0:
		gone = LENGTH * (0.45 if not out else 0.55)
	elif out:
		gone = LENGTH - gone
	clock.eclipse_days = LENGTH
	clock.eclipse_dark = DARK
	clock.eclipse_at = clock.now() - gone
	f.main.clock.set_look({&"eclipse_days": LENGTH, &"eclipse_dark": DARK, &"eclipse_at": f.main.clock.now() - gone})
	# Out of the yard into the shade of the maple, where the little suns lie.
	f.main.bot.way = Vector2(0.12, 0.4) * _eased([[-6, 0.0], [10, 1.0], [66, 1.0], [86, 0.0]], i)
	_look(f, Vector2(1.5, 4.5))


## The frame the front's line reaches the walker.
const REACHED := 84
## How far she is by then (world units).
const CAUGHT := 7.0


static func _rain(f: Film, i: int) -> void:
	var clock = f.main.session.clock
	if f.first:
		_stage(f)
		clock.wind_dir_pin = 0.2
		clock.settle_weather()
	if i == -60:
		clock.set_weather(clock.WEATHERS.find_custom(func(w: Dictionary) -> bool: return w.id == "downpour"))
	if i == -57:
		clock.front_gone = 0.0
	if i > -57:
		# Its way is the clip's: the line stands so far behind the walker, going at its own pace.
		if i == -56:
			# (The walk is timed by its pushes: a run is some 4 world units a second.)
			f.memo.line = RainFront.along(clock, f.home) - clock.front_from + CAUGHT - REACHED * f.step * RainFront.PACE
		clock.front_gone = f.memo.line + i * f.step * RainFront.PACE
	# She walks, hears it coming and hurries on.
	_lead(f, Vector2(_eased([[-8, 0.0], [2, 0.36], [46, 0.36], [62, 0.7]], i), 0.0), Vector2(-1.0, 0.0))


static func _steam(f: Film, i: int) -> void:
	if f.first:
		_stage(f)
	var sun := smoothstep(-110.0, 20.0, i)
	f.main.clock.set_look({&"clouds": lerpf(0.85, 0.22, sun), &"rain": 0.75 * (1.0 - smoothstep(-110.0, -50.0, i)), &"wet": lerpf(0.9, 0.35, smoothstep(-20.0, 150.0, i)), &"puddles": 0.6,
		&"dripping": 1.0, &"storm_wind": 0.3, &"fog": 0.0, &"haze": 0.1 * (1.0 - sun)})
	if f.first:
		f.main.sky.settle()
	# (No rainbow over the land: the next scene has its own.)
	f.main.sky.after_rain = 0.0
	# Out from under the eaves into the sun.
	f.main.bot.way = Vector2(0.1, 0.4) * _eased([[4, 0.0], [20, 0.75], [100, 0.75], [122, 0.0]], i)
	_look(f, Vector2(0.0, -1.5))


static func _rainbow(f: Film, i: int) -> void:
	if f.first:
		_by_fall(f)
		_stage(f)
		_put(f, Vector2(-1.5, -6.5))
	# (The view looks east: south is to the right.) Along the sand to the fall, then she stands and looks.
	f.main.bot.way = Vector2(0.22, 1.0).normalized() * _eased([[-4, 0.0], [10, 0.3], [30, 0.3], [52, 0.0]], i)
	_look(f, Vector2(2.5, _eased([[0, 1.5], [130, 4.0]], i)))


## The player on the dry spot by the foot of the fall near the shot's place.
static func _by_fall(f: Film) -> void:
	var w = f.main.world
	var c := Vector3i((f.home / CELL).floor())
	for y in range(w.size_y - 1, 0, -1):
		if w.get_cell(c.x, y, c.z) != 0:
			c.y = y
			break
	var best := INF
	for fall: Array in Falls.near(w, c, 26):
		var p := Vector3i((fall[0] / CELL).floor())
		for dz in range(-7, 8):
			for dx in range(-7, 8):
				var s: int = w.surface_y(p.x + dx, p.z + dz)
				var d := Vector2(dx, dz).length() - Vector2(dx, dz).dot(Vector2(fall[1].x, fall[1].z)) * 0.5
				if s >= p.y and s <= p.y + 2 and d < best:
					best = d
					f.home = Vector3(p.x + dx + 0.5, s, p.z + dz + 0.5) * CELL
	f.main.player.position = f.home
	f.main.host.player.teleport(f.home)
	f.main.view.look_at_player()
	var chunks = f.main.chunks
	chunks.build_around()
	for key: Vector2i in chunks.dirty_chunks.keys():
		chunks.build_chunk(key)
	while not chunks.paint_queue.is_empty():
		chunks._paint(chunks._next_paint())


## The frame it is first seen at (over the fire some 88 later, the burst beyond the wood 200 later), and where it comes down,
## cells off the player's place: far off, so nothing of the strike is given away.
const FLIES := -23
const STRIKES := Vector2i(70, -210)


static func _meteor(f: Film, i: int) -> void:
	if f.first:
		_stage(f)
	if i == FLIES:
		var stones: Meteorites = f.main.host.session.meteorites
		var p: Vector3 = f.home / CELL
		stones.rng.seed = 5
		stones._search = {"id": "biomes:meteorite", "who": f.main.host.player, "from": Vector2i(floori(p.x), floori(p.z))}
		stones._fly(Vector2i(floori(p.x), floori(p.z)) + STRIKES, false)
	# The stone itself and its smoke are kept back: only its light and the shadows running round the trees tell of it.
	f.main.effects.meteor._trail.layers = 0
	# By the fire as it flies over, then a few steps after it to the edge of the wood.
	f.main.bot.way = Vector2(0.0, -1.0) * _eased([[84, 0.0], [98, 0.45], [122, 0.45], [140, 0.0]], i)
	_look(f, Vector2(0.0, _eased([[30, -3.0], [150, -5.5]], i)))
