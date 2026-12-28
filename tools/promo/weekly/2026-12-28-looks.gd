extends RefCounted
## The shots of the themed video «Looks» of 2026-12-28 (the picture's styles, PRs #1863-#1922): tools/promo/make_weekly.py
## renders them through tools/shot.gd `--shots`, one Godot run each (tools/promo/README.md, «The weekly video»). Keys as in
## tools/shot/shots.gd; a look is put on inside the clip as its setting puts it on, by a function here (`film`,
## tools/shot/film.gd), and the scene goes on under it. 24 frames a second, a beat of the melody is 12 frames, and the
## looks change on its beats.

const Film := preload("res://tools/shot/film.gd")
const Crt := preload("res://src/client/view/crt.gd")
const WorldGen := preload("res://src/shared/world/world_gen.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const AirEffects := preload("res://src/client/view/air_effects.gd")

## What every scene has: a clip without the interface, the land settled first, close up (×7 on 9:16), high shadows.
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true, "shadow_quality": 4,
	"weather": "clear", "settings": {"pixel_scale": 4}}

static var SHOTS := {
	# The LCD look and its dark one (#1863): a walk past a white house in its garden.
	"looks-lcd": {"film": _lcd, "at": [1164, -808], "time": 0.42, "season": 1,
		"looks": {"build": "normal", "skin": 3, "hair": "ponytail", "hair_colour": 5, "eyes": 3, "face": "freckles"},
		"wear": ["tools:straw_hat", ["tools:linen_shirt", "plants:dye_red"], ["tools:linen_trousers", "plants:dye_blue"], "tools:high_boots"],
		"clear_trees": [-16, -16, 16, 32], "clear_leaves": true, "level": [-15, -15, 15, 16],
		"houses": [["core:house", 0, -8, {"parts": {"wall": "materials:whitewash"}}]],
		"plant": [["plants:apple", -10, -5], ["plants:birch", 10, -7], ["plants:linden", -13, 14], ["plants:oak", 13, 17]],
		"put": [["tools:rain_barrel", [-5, -3]], ["tools:wooden_bench", [4, -3]], ["tools:barrel", [6, -3]]],
		"garden": {"fence": [-11, 3, 11, 10], "gaps": [], "cut": [-16, -6, 16, 12]},
		"pave": [["resources:path", -14, 1, 14, 1], ["resources:path", 0, -3, 0, 0]],
		"beds": [[-9, 4, 6, 5, "plants:sunflower_seeds", 1.0, true], [-2, 4, 5, 5, "plants:grain", 1.0, true],
			[4, 4, 6, 5, "plants:carrot_seeds", 0.6, true]],
		"route": [[-30, -7, 1], [170, 7, 1]], "camera": [[-30, -4, 0], [170, 4, 0]], "run_up": 30,
		"frames_every": 158}.merged(CLIP),
	# The lilac palette (#1922): two friends by a fire in an autumn wood at night.
	"looks-lilac": {"film": _lilac, "at": [262, -620], "time": 0.93, "season": 2, "moon": 0.9,
		"looks": {"build": "thin", "skin": 4, "hair": "long", "hair_colour": 9, "eyes": 4, "face": "blush"},
		"wear": [["tools:bandana", "plants:dye_yellow"], ["animals:wool_sweater", "plants:dye_green"], ["tools:linen_trousers", "plants:dye_brown"], "tools:high_boots"],
		"clear_trees": [-9, -3, 9, 26], "clear_leaves": true, "litter": true, "level": [-9, -3, 9, 14], "mow": [-10, -5, 10, 14],
		"put": [["core:campfire", [0, 4], {"fuel": 2000.0}], ["tools:hide_tent", [4, 0]], ["tools:tent", [-5, 0]]],
		"company": [{"name": "Rowan", "at": [-2.6, 4.4], "face": [0, 4.4], "gear": {"body": "animals:wool_sweater", "legs": "tools:leather_trousers", "feet": "tools:high_boots"},
			"dyes": {"body": "plants:dye_blue"}, "looks": {"build": "stocky", "skin": 6, "hair": "short", "hair_colour": 4, "eyes": 1, "face": "long_beard"},
			"does": [[-20, "gesture", "sit", 400]]}],
		"route": [[-20, 2.6, -1], [44, 2.6, 4.4]], "camera": [[0, 0, 1.5], [158, 0, 3.0]], "run_up": 24, "no_marks": true,
		"acts": [[60, 260, "gesture", "sit"]], "frames_every": 158}.merged(CLIP),
	# The ink drawing (#1922): a walk along a palm beach.
	"looks-ink": {"film": _ink, "at": [-1355, -2801], "time": 0.42, "season": 1,
		"looks": {"build": "stocky", "skin": 6, "hair": "curls", "hair_colour": 0, "eyes": 1, "face": "beard"},
		"wear": ["tools:leather_hat", ["tools:linen_shirt", "plants:dye_yellow"], "tools:leather_trousers", "tools:high_boots"],
		"route": [[-30, -3, 0], [170, 10, 0]], "camera": [[-30, 0, 0.5], [170, 7, 0.5]], "run_up": 30,
		"frames_every": 158}.merged(CLIP),
	# Tilt shift (#1895): a village with its hens, a toy town once the look is on; the camera goes slowly over it.
	"looks-tilt": {"film": _tilt, "at": [320, -316], "time": 0.40, "season": 1,
		"looks": {"build": "thin", "skin": 1, "hair": "braids", "hair_colour": 2, "eyes": 2, "face": "blush"},
		"wear": [["tools:bandana", "plants:dye_red"], ["tools:linen_shirt", "plants:dye_violet"], ["tools:kilt", "plants:dye_yellow"], "tools:sandals"],
		"clear_trees": [-20, -26, 22, 34], "clear_leaves": true, "level": [-19, -24, 21, 20],
		"houses": [["core:cabin", -7, -8], ["core:house", 6, -9, {"parts": {"wall": "materials:whitewash"}}], ["core:well_roof", 0, 9], ["core:stall", 8, 9]],
		"plant": [["plants:birch", -1, -15], ["plants:apple", -8, 10], ["plants:linden", 14, 1], ["plants:oak", -14, -1], ["plants:birch", 3, 17], ["plants:apple", -7, 16]],
		"put": [["tools:wooden_bench", [-3, -3]], ["tools:rain_barrel", [-10, -3]], ["tools:barrel", [2, -4]]],
		"garden": {"cut": [-18, -20, 20, 20]},
		"pave": [["resources:path", -16, 0, 18, 1], ["resources:path", -7, -4, -7, -1], ["resources:path", 6, -4, 6, -1], ["resources:path", 0, 2, 0, 7]],
		"flock": [["animals:rooster", "wild", 3.4, 3.2, {}], ["animals:hen", "red", 5, 4, {}], ["animals:hen", "white", -3, 3.5, {}],
			["animals:hen", "speckled", -5, 5, {}], ["animals:chick", "red", 4.2, 5.4, {}], ["animals:chick", "white", 5.6, 5.0, {}]],
		"mates": [{"gear": {"head": "tools:straw_hat", "body": "tools:leather_vest", "legs": "tools:linen_trousers", "feet": "tools:moccasins"},
			"looks": {"build": "normal", "skin": 7, "hair": "bald", "hair_colour": 0, "face": "long_beard"},
			"hands": ["tools:bucket", ""], "route": [[-20, 9, 1.4], [170, -3, 1.4]], "face": "w"}],
		"route": [[-20, -8, 0], [150, 4, 0]], "camera": [[0, -2, -1], [158, 2, 0]], "run_up": 24,
		"acts": [[0, 158, "awake"]], "frames_every": 158}.merged(CLIP),
	# The map (#1882): a tap on the small map opens the large one, and the land comes up out of the stars along the way.
	"looks-map": {"film": _map, "film_lead": 30, "at": [1470, -1610], "time": 0.42, "season": 1, "hud": true, "touch": true, "warm": true,
		"looks": {"build": "normal", "skin": 2, "hair": "short", "hair_colour": 4, "eyes": 3, "face": "stubble"},
		"wear": [["tools:linen_shirt", "plants:dye_teal"], ["tools:linen_trousers", "plants:dye_brown"], "tools:high_boots", "tools:leather_hat"],
		"clear_trees": [-9, -4, 14, 22], "mow": [-10, -6, 16, 8], "bag": true, "close_bag": true,
		"fill": [["tools:stone_axe", 1], ["tools:flint_knife", 1], ["plants:raspberry", 12], ["plants:apple", 5], ["tools:torch", 3]],
		"frames_every": 184}.merged(CLIP),
	# Frost on the glass (#1901): it grows in plumes from the edges on a sunny winter morning and glitters as the phone is
	# tilted. The end card lies over the last seconds.
	"looks-frost": {"film": _frost, "at": [2656, 1553], "time": 0.7, "season": 3, "snow": 1.0, "air": -20.0, "beasts": [],
		"looks": {"build": "normal", "skin": 5, "hair": "bun", "hair_colour": 3, "eyes": 4, "face": "blush"},
		"wear": [["animals:wool_hat", "plants:dye_red"], ["animals:wool_sweater", "plants:dye_teal"], "animals:wool_scarf", "tools:leather_trousers", "animals:felt_boots"],
		"clear_trees": [-60, -5, 14, 60], "clear_leaves": true, "mow": [-14, -4, 14, 12],
		"plant": [["plants:spruce", -8, -9], ["plants:spruce", -3, -7], ["plants:spruce", 3, -10], ["plants:spruce", 8, -7], ["plants:spruce", 13, -10], ["plants:spruce", -13, -12]],
		"route": [[-30, -5, 0], [225, 5, 0]], "camera": [[-30, -3, 0], [225, 3, 0]], "run_up": 30,
		"frames_every": 220}.merged(CLIP),
}


## The world as it is, on a pocket game's glass from the fourth beat, and inverted from the ninth.
static func _lcd(f: Film, i: int) -> void:
	_look(f, Crt.LCD + 1 if i >= 108 else Crt.LCD if i >= 48 else 0, 0)


static func _lilac(f: Film, i: int) -> void:
	_look(f, 0, Crt.RETRO_LILAC if i >= 60 else 0)


static func _ink(f: Film, i: int) -> void:
	_look(f, Crt.INK_DRAWING if i >= 48 else 0, 0)


## The strong tilt shift comes in over half a second from the fourth beat (its passes are on from before the clip: switched on
## inside it, they would show a frame of nothing).
static func _tilt(f: Film, i: int) -> void:
	var tilt = f.main.view.tilt_shift
	if f.first:
		f.main.view.set_tilt(2)
	var k := smoothstep(48.0, 60.0, i)
	var l: Dictionary = tilt.LEVELS[2]
	var t := Vector4(maxf(l.sigma * k, 0.01), l.sharp, l.whole, k)
	for rect in tilt._rects:
		rect.material.set_shader_parameter("tilt", t)
	tilt._rects[1].material.set_shader_parameter("rich", l.rich * k)
	tilt.glass_mat.set_shader_parameter("tilt", t)
	f.main.view.grade_mat.set_shader_parameter("tilt", t)


## The screen effect `crt` and the palette `palette`, as the settings set them.
static func _look(f: Film, crt: int, palette: int) -> void:
	if f.memo.get("look") != [crt, palette]:
		f.memo.look = [crt, palette]
		f.main.view.set_look(crt, palette, 0)


# --- The map ----------------------------------------------------------------------------------

## The way the land is explored along, cells of the world, and how far round the traveller it is seen (chunks).
const WAY := [Vector2(1470, -1610), Vector2(1400, -1520), Vector2(1470, -1370), Vector2(1390, -1290), Vector2(1335, -1150)]
const SEEN := 7.2
## The middle of the open map as the way begins and as it ends.
const VIEW := [Vector2(1430, -1500), Vector2(1385, -1300)]
## The frame of the tap, and the ones the way is gone between.
const TAP := 36
const GO := [54, 176]


## A tap on the small map opens the large one; then a journey goes by, the land coming up out of the stars round the one
## who walks it, lit from the north-west.
static func _map(f: Film, i: int) -> void:
	var hud = f.main.hud
	var mm = hud.minimap
	var mv = hud.map_view
	if f.first:
		f.phone()
		f.no_toasts()
		f.main.settings.values.first_steps = false
		f.main.character.inventory.heavy = false
		f.main.host.player.inventory.heavy = false
		f.main.settings.set_value("minimap_size", 2)
		_explore(f)
	f.stick(Vector2(0.45 * f.ease_in_out(-24.0, -8.0) * (1.0 - f.ease_in_out(24.0, 34.0)), 0.0))
	f.tap(TAP, f.middle(mm))
	if i == TAP + 2:
		# From now on the journey says where the player is.
		hud._state_left = INF
	var gone: float = f.memo.long * smoothstep(GO[0], GO[1], i)
	var now := Time.get_ticks_msec()
	mm._fresh.clear()
	for key: Vector2i in f.memo.born:
		if f.memo.born[key] > gone:
			f.memo.seen_at.erase(key)
			mm._fresh[key] = -1
		else:
			if not f.memo.seen_at.has(key):
				f.memo.seen_at[key] = i if i > GO[0] else -1000
			var age := int((i - f.memo.seen_at[key]) * f.step * 1000.0)
			if age < mm.FADE_MS:
				mm._fresh[key] = now - age
	mm.explored_stamp += 1
	if i > TAP + 2:
		var at := _along(gone)
		mm.player_cell = Vector2i(at)
		mv.centre = VIEW[0].lerp(VIEW[1], smoothstep(GO[0], GO[1], i)).round()
		mv.redraw()


## The land round the way painted on the map ahead, and how far along the way each chunk of it is seen from.
static func _explore(f: Film) -> void:
	var mm = f.main.hud.minimap
	var long := 0.0
	for k in WAY.size() - 1:
		long += WAY[k].distance_to(WAY[k + 1])
	f.memo.long = long
	f.memo.seen_at = {}
	var born := {}
	var s := 0.0
	while s <= long:
		var at := _along(s) / WorldData.CHUNK
		for z in range(floori(at.y - SEEN), ceili(at.y + SEEN) + 1):
			for x in range(floori(at.x - SEEN), ceili(at.x + SEEN) + 1):
				var key := Vector2i(x, z)
				if not born.has(key) and Vector2(x + 0.5, z + 0.5).distance_to(at) <= SEEN:
					born[key] = s
		s += 4.0
	f.memo.born = born
	var gen := WorldGen.new(f.main.world_seed, 48, f.main.world_options)
	for key: Vector2i in born:
		gen.generate_area(key, key + Vector2i.ONE)
	for key: Vector2i in born:
		mm.paint_chunk(gen.world, key)
	mm.flush()
	# What the game itself has painted meanwhile is on the way too.
	for s2 in [[f.main.chunks.painted, mm.paint_chunk], [f.main.chunks.touched, mm.touch]]:
		if s2[0].is_connected(s2[1]):
			s2[0].disconnect(s2[1])


## The point `gone` cells along the way.
static func _along(gone: float) -> Vector2:
	for k in WAY.size() - 1:
		var part: float = WAY[k].distance_to(WAY[k + 1])
		if gone <= part:
			return WAY[k].lerp(WAY[k + 1], gone / part)
		gone -= part
	return WAY[-1]


# --- The frost --------------------------------------------------------------------------------

## The frost grows over the glass in the first four seconds, and the phone is tilted in the hand: the glints follow.
static func _frost(f: Film, i: int) -> void:
	var air = f.main.effects.air
	if f.first:
		f.memo.shine = Vector2.ZERO
		f.memo.grown = 0.0
		RenderingServer.frame_pre_draw.connect(func() -> void:
			var t: float = f.frame * f.step
			var roll := deg_to_rad(16.0) * sin(t * TAU / 4.0)
			var nod := deg_to_rad(12.0) * sin(t * TAU / 6.0)
			var down := Vector3(sin(roll), -cos(0.6 + nod), -sin(0.6 + nod)).normalized()
			f.memo.shine = AirEffects.shine_at(f.memo.shine, down, 0.0, f.step)
			f.main.view.grade_mat.set_shader_parameter("frost_shine", Vector3(f.memo.shine.x, f.memo.shine.y, air._shine)))
	air._frost = lerpf(0.12, 1.0, smoothstep(0.0, 96.0, i))
