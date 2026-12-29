extends RefCounted
## The textures of the prototype's cell materials, each three tiles of TILE px side by
## side (the top, the sides, the underside), drawn from a seeded noise per texel:
## `tools/art/make_textures.gd` writes them into `content/<mod>/textures/<texture>.png`,
## where the game reads them (PixelTextures.build_atlas) and where they can be painted
## over by hand. Not loaded by the game.

const TILE := 16
const KINDS := 3

const DIRT := Color(0.47, 0.35, 0.25)
const STONE := Color(0.5, 0.52, 0.55)
const GRASS := Color(0.4, 0.54, 0.25)


## The texture named `name` (the bare id of the material), or null for one not drawn here.
static func picture(name: String) -> Image:
	if not name in ["grass", "dirt", "stone", "sand", "water", "log", "leaves", "planks", "clay", "copper_ore", "tin_ore", "iron_ore", "scree", "brick", "snow", "peat", "salt", "ice",
			"silver_ore", "gold_ore", "platinum_ore", "silver_block", "gold_block", "platinum_block",
			"log_wall", "wattle", "cut_stone", "bed", "bed_wet", "mycelium", "deepstone", "lava",
			"basalt", "black_sand", "ash", "roof_tiles", "roof_slate", "roof_green", "moss_ground", "path", "scorched", "old_burn", "green_burn",
			"paving", "boardwalk", "reef", "whitewash", "cut_basalt", "parquet", "parquet_steps", "parquet_rows"]:
		return null
	var img := Image.create_empty(TILE * KINDS, TILE, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	for kind in KINDS:
		rng.seed = hash(name) * 31 + kind + 7
		for py in TILE:
			for px in TILE:
				img.set_pixel(kind * TILE + px, py, _texel(name, kind, px, py, rng))
	return img


static func _vary(c: Color, rng: RandomNumberGenerator, amount := 0.05) -> Color:
	var k := 1.0 + rng.randf_range(-amount, amount)
	return Color(c.r * k, c.g * k, c.b * k)


static func _texel(name: String, kind: int, px: int, py: int, rng: RandomNumberGenerator) -> Color:
	match name:
		"grass":
			if kind == 0:
				var r := rng.randf()
				return _vary(GRASS * (0.9 if r < 0.12 else (1.07 if r > 0.92 else 1.0)), rng, 0.03)
			if kind == 1 and py < 2 + (px * 7 % 3):
				return _vary(GRASS * 0.95, rng, 0.03)
			return _dirt(px, py, rng)
		"dirt":
			return _dirt(px, py, rng)
		"path":
			return _path(kind, px, py, rng)
		"paving":
			return _paving(kind, px, py, rng)
		"boardwalk":
			return _boardwalk(kind, px, py, rng)
		"scorched":
			return _scorched(kind, px, py, rng)
		"old_burn":
			return _old_burn(kind, px, py, rng)
		"green_burn":
			return _green_burn(kind, px, py, rng)
		"bed", "bed_wet":
			var c := _bed(kind, px, py, rng)
			return Color(c.r * 0.68, c.g * 0.7, c.b * 0.78) if name == "bed_wet" else c
		"stone":
			if kind == 1:
				# Strata on walls.
				var seam := (py + (px / 5) % 2) % 6 == 5
				return _vary(STONE * (0.82 if seam else 1.0), rng, 0.03)
			var crack := (px * 3 + py * 5) % 23 == 0 or rng.randf() < 0.05
			return _vary(STONE * (0.85 if crack else 1.0), rng, 0.03)
		"sand":
			return _vary(Color(0.77, 0.67, 0.48) * (0.93 if rng.randf() < 0.1 else 1.0), rng, 0.025)
		"water":
			return Color(0.25, 0.45, 0.55)
		"log":
			if kind == 1:
				return _vary(Color(0.36, 0.27, 0.2) * (0.8 if px % 3 == 0 else 1.0), rng, 0.04)
			var r := Vector2(px - 7.5, py - 7.5).length()
			return _vary(Color(0.66, 0.52, 0.36) * (0.82 if int(r) % 3 == 0 else 1.0), rng, 0.03)
		"leaves":
			return _vary(Color(0.3, 0.45, 0.22) * (0.8 if rng.randf() < 0.25 else 1.0), rng, 0.06)
		"planks":
			var line := py % 4 == 3 or (px == (py / 4 * 5) % 16 and py % 4 != 3)
			return _vary(Color(0.64, 0.49, 0.33) * (0.72 if line else 1.0), rng, 0.03)
		"parquet", "parquet_steps", "parquet_rows":
			return _parquet(name, kind, px, py, rng)
		"clay":
			return _clay(kind, px, py, rng)
		"copper_ore":
			if rng.randf() < 0.12:
				return _vary(Color(0.78, 0.5, 0.3), rng)
			return _vary(STONE, rng, 0.03)
		"iron_ore":
			# Rock with rusty red-brown grains and a few dark ones.
			var r := rng.randf()
			if r < 0.12:
				return _vary(Color(0.62, 0.32, 0.2), rng, 0.04)
			if r < 0.17:
				return _vary(Color(0.2, 0.16, 0.14), rng, 0.02)
			return _vary(STONE * 0.92, rng, 0.03)
		"tin_ore":
			# Darker rock with pale silvery grains and a few black ones.
			var r := rng.randf()
			if r < 0.1:
				return _vary(Color(0.82, 0.84, 0.86), rng, 0.03)
			if r < 0.16:
				return _vary(Color(0.22, 0.22, 0.24), rng, 0.02)
			return _vary(STONE * 0.86, rng, 0.03)
		"scree":
			# Pebbles of a few greys, a shade darker in the gaps between them.
			var r := rng.randf()
			var gap := (px + (py / 3) * 2) % 4 == 0 and py % 3 == 2
			var tone := 0.78 if gap else (0.9 if r < 0.3 else (1.08 if r > 0.8 else 1.0))
			return _vary(Color(0.52, 0.5, 0.48) * tone, rng, 0.035)
		"snow":
			# Bluish white with faint drifts; the sides show a crust over packed grey snow.
			var drift := (px + py * 3) % 11 == 0 or (px * 2 + py) % 13 == 0
			var tone := 0.92 if drift else (1.0 if rng.randf() < 0.8 else 0.95)
			if kind == 1 and py > 3:
				tone *= 0.88
			return _vary(Color(0.78, 0.82, 0.88) * tone, rng, 0.02)
		"moss_ground":
			# The deep green of a wood's moss under its carpet (Grass.CARPET), each texel a
			# little lighter or darker; the sides show it over earth.
			if kind == 1 and py > 2 + (px * 5 % 3):
				return _dirt(px, py, rng)
			# Muted toward the grass and earth round it, its texels close in tone (the user's pick 2026-12-05).
			return Color(0.29, 0.37, 0.2) * (0.92 + 0.16 * rng.randf())
		"peat":
			# Dark brown, calm: soft tufts of old moss, a stem of sedge here and there, a reddish tip now and then.
			var r := rng.randf()
			if kind == 0:
				var tuft := sin((px + 2 * sin(py * TAU / TILE)) * TAU / TILE * 2.0) * cos(py * TAU / TILE * 3.0)
				if r < 0.03:
					return _vary(Color(0.46, 0.29, 0.21), rng, 0.05)
				if tuft > 0.5 and r < 0.45:
					return _vary(Color(0.37, 0.3, 0.18), rng, 0.03)
				return _vary(Color(0.35, 0.26, 0.17) * (1.09 if r > 0.9 else (0.92 if r < 0.2 else 1.0)), rng, 0.03)
			var fibre := (px * 2 + py * 5) % 9 == 0
			return _vary(Color(0.34, 0.25, 0.16) * (1.2 if fibre else (0.9 if r < 0.45 else 1.0)), rng, 0.04)
		"salt":
			# A white crust of fine grains, a duller one now and then (its cracks and ridges are marks, tools/art/ground_marks);
			# the sides show the crust over damp grey mud.
			if kind == 1 and py > 2:
				return _vary(Color(0.5, 0.48, 0.44), rng, 0.04)
			var r := rng.randf()
			return _vary(Color(0.71, 0.69, 0.635) * (0.93 if r < 0.1 else (1.07 if r > 0.93 else 1.0)), rng, 0.015)
		"ice":
			# Pale blue ice with darker streaks and a few white bubbles.
			var r := rng.randf()
			if r < 0.05:
				return _vary(Color(0.9, 0.95, 1.0), rng, 0.02)
			var streak := (px + py * 3) % 13 < 2
			return _vary(Color(0.55, 0.74, 0.86) * (0.85 if streak else 1.0), rng, 0.03)
		"silver_ore":
			# Grey rock with white flecks of native silver.
			var r := rng.randf()
			if r < 0.09:
				return _vary(Color(0.9, 0.91, 0.93), rng, 0.03)
			if r < 0.13:
				return _vary(Color(0.7, 0.72, 0.75), rng, 0.03)
			return _vary(STONE * 0.95, rng, 0.03)
		"gold_ore":
			# Pale quartz-streaked rock with yellow grains.
			var r := rng.randf()
			var vein := (px + py * 2 + kind * 5) % 11 < 2
			if r < 0.08 or (vein and r < 0.3):
				return _vary(Color(0.95, 0.76, 0.25), rng, 0.04)
			if vein:
				return _vary(Color(0.78, 0.77, 0.72), rng, 0.03)
			return _vary(STONE, rng, 0.03)
		"reef":
			# A reef's floor: pale rubble of dead coral, knobbly lumps lit on top, pink and orange crumbs, sand between.
			var r := rng.randf()
			var knob := ((px * 7 + py * 3 + kind * 5) % 9 < 2) or ((px + py * 5) % 13 == 0)
			if r < 0.05:
				return _vary(Color(0.92, 0.52, 0.6), rng, 0.04)
			if r < 0.09:
				return _vary(Color(0.95, 0.64, 0.36), rng, 0.04)
			if knob:
				return _vary(Color(0.93, 0.88, 0.8), rng, 0.03)
			if r > 0.88:
				return _vary(Color(0.62, 0.58, 0.54), rng, 0.03)
			return _vary(Color(0.82, 0.76, 0.68), rng, 0.04)
		"platinum_ore":
			# Dark heavy rock with dull grey-white grains.
			var r := rng.randf()
			if r < 0.1:
				return _vary(Color(0.78, 0.8, 0.82), rng, 0.03)
			return _vary(STONE * 0.72, rng, 0.03)
		"silver_block", "gold_block", "platinum_block":
			# Cast plates two by two on a tile, a lit rim top left and a dark one bottom right.
			var base: Color = {"silver_block": Color(0.8, 0.82, 0.85), "gold_block": Color(0.9, 0.7, 0.24),
				"platinum_block": Color(0.7, 0.72, 0.74)}[name]
			var lx := px % 8
			var ly := py % 8
			var k := 1.18 if lx == 0 or ly == 0 else (0.72 if lx == 7 or ly == 7 else 1.0)
			if (lx + ly) % 9 == 3 and k == 1.0:
				k = 1.1
			return _vary(base * k, rng, 0.02)
		"brick":
			var row := py / 4
			var mortar := py % 4 == 3 or (px + (row % 2) * 4) % 8 == 7
			return _vary(Color(0.74, 0.7, 0.64) if mortar else Color(0.58, 0.32, 0.25), rng, 0.04)
		"roof_tiles":
			return _pantile(Color(0.66, 0.31, 0.21), kind, px, py, rng)
		"roof_green":
			return _pantile(Color(0.33, 0.47, 0.33), kind, px, py, rng)
		"roof_slate":
			return _slate(kind, px, py, rng)
		"log_wall":
			return _log_wall(kind, px, py, rng)
		"wattle":
			return _wattle(kind, px, py, rng)
		"cut_stone":
			return _cut_stone(kind, px, py, rng)
		"whitewash":
			return _cut_stone(kind, px, py, rng, Color(0.9, 0.89, 0.85), Color(0.76, 0.75, 0.72))
		"cut_basalt":
			return _cut_basalt(kind, px, py, rng)
		"mycelium":
			# Dark earth laced with white threads; on the sides the threads thin out.
			var thread := (px * 3 + py) % 7 == 0 or (px + py * 5) % 11 == 0
			if thread and (kind == 0 or py < 5) and rng.randf() < 0.8:
				return _vary(Color(0.78, 0.76, 0.7), rng, 0.05)
			return _vary(Color(0.3, 0.24, 0.22) * (0.9 if rng.randf() < 0.2 else 1.0), rng, 0.04)
		"deepstone":
			# Dark blue-grey stone with faint pale specks.
			if rng.randf() < 0.04:
				return _vary(Color(0.5, 0.54, 0.62), rng, 0.03)
			var crack := (px * 5 + py * 3) % 19 == 0
			return _vary(Color(0.26, 0.28, 0.34) * (0.8 if crack else 1.0), rng, 0.03)
		"lava":
			# Bright orange molten rock, yellow where it is hottest, under a dark crust in cracks.
			var cell := (px / 4 + py / 4 * 3 + kind) % 5
			var crust := (px + py * 2) % 9 == 0 or (px * 2 + py) % 13 == 0
			if crust:
				return _vary(Color(0.25, 0.1, 0.06), rng, 0.05)
			if cell == 0 or rng.randf() < 0.1:
				return _vary(Color(1.0, 0.85, 0.3), rng, 0.03)
			return _vary(Color(0.95, 0.42, 0.12), rng, 0.04)
		"basalt":
			# Dark grey rock; on the sides columns of it split by thin joints, on the top
			# a few pale grey specks and darker joints.
			if kind == 1 and (px % 5 == 4 or (py + px / 5 * 3) % 7 == 6):
				return _vary(Color(0.17, 0.17, 0.19), rng, 0.03)
			if rng.randf() < 0.03:
				return _vary(Color(0.44, 0.43, 0.43), rng, 0.03)
			var joint := (px * 3 + py * 7) % 17 == 0
			return _vary(Color(0.29, 0.29, 0.31) * (0.78 if joint else 1.0), rng, 0.04)
		"black_sand":
			# Near-black grains, glinting a little.
			var r := rng.randf()
			if r < 0.05:
				return _vary(Color(0.42, 0.41, 0.42), rng, 0.03)
			return _vary(Color(0.2, 0.19, 0.2) * (0.85 if r > 0.9 else 1.0), rng, 0.03)
		"ash":
			# Soft pale grey ash with darker cinders.
			var r := rng.randf()
			if r < 0.07:
				return _vary(Color(0.3, 0.29, 0.29), rng, 0.04)
			return _vary(Color(0.5, 0.49, 0.48) * (0.94 if r > 0.85 else 1.0), rng, 0.025)
	return Color.MAGENTA


static func _dirt(px: int, py: int, rng: RandomNumberGenerator) -> Color:
	var r := rng.randf()
	if r < 0.06:
		return _vary(Color(0.6, 0.52, 0.42), rng, 0.03)
	return _vary(DIRT * (0.88 if r > 0.9 else 1.0), rng, 0.03)


const PATH := Color(0.63, 0.53, 0.39)


## A trodden path: on the top packed earth, paler and smoother than dirt, a pebble and
## a darker dent here and there; on the sides a few texels of it over the dirt.
static func _path(kind: int, px: int, py: int, rng: RandomNumberGenerator) -> Color:
	if kind == 0 or kind == 1 and py < 2:
		var r := rng.randf()
		if r < 0.03:
			return _vary(Color(0.72, 0.67, 0.58), rng, 0.03)
		if r > 0.95:
			return _vary(PATH * 0.9, rng, 0.02)
		return _vary(PATH, rng, 0.02)
	return _dirt(px, py, rng)


const PAVING := Color(0.5, 0.49, 0.46)
const PAVING_JOINT := Color(0.31, 0.28, 0.24)


## A paved road (мостовая): on the top square setts of hewn stone four texels a side in
## rows staggered by half a sett, each its own shade, lit on the top and left edges, set
## in a joint of dark sand; on the sides one row of setts over the dirt.
static func _paving(kind: int, px: int, py: int, rng: RandomNumberGenerator) -> Color:
	if kind == 2 or kind == 1 and py > 3:
		return _dirt(px, py, rng)
	var row := py / 4
	var shift := (row % 2) * 2 if kind == 0 else 0
	var lx := (px + shift) % 4
	var ly := py % 4
	if lx == 3 or ly == 3:
		return _vary(PAVING_JOINT, rng, 0.04)
	var sett := ((px + shift) / 4 % 4) * 5 + row * 3
	var k: float = [1.0, 0.88, 1.08, 0.95, 0.84, 1.03, 0.92][sett % 7]
	if lx == 0 or ly == 0:
		k *= 1.1
	elif lx == 2 and ly == 2:
		k *= 0.9
	return _vary(PAVING * k, rng, 0.02)


const DECK := Color(0.62, 0.47, 0.31)


## A boardwalk (настил): on the top boards lying across, four texels wide with a dark
## gap between them, a board's end now and then and a nail by it; on the sides the
## boards' ends over a sleeper and the dirt under it.
static func _boardwalk(kind: int, px: int, py: int, rng: RandomNumberGenerator) -> Color:
	if kind == 2 or kind == 1 and py > 4:
		return _dirt(px, py, rng)
	if kind == 1:
		if py == 4:
			return _vary(Color(0.27, 0.21, 0.15), rng, 0.04)
		var end := px % 4 == 3
		return _vary(DECK * (0.62 if end else ([1.12, 1.0, 0.9, 0.85][py])), rng, 0.03)
	var board := py / 4
	var ly := py % 4
	if ly == 3:
		return _vary(Color(0.32, 0.24, 0.17), rng, 0.05)
	var cut := (board * 7 + 3) % 16
	if px == cut:
		return _vary(Color(0.3, 0.23, 0.16), rng, 0.04)
	if ly == 1 and px == (cut + 15) % 16:
		return _vary(Color(0.32, 0.31, 0.3), rng, 0.03)
	var k: float = [1.0, 0.94, 1.06, 0.97][board % 4] * (1.08 if ly == 0 else 1.0)
	if (px * 3 + board * 5) % 9 == 0:
		k *= 0.92
	return _vary(DECK * k, rng, 0.02)


const SCORCHED := Color(0.22, 0.2, 0.19)


## Scorched ground after a forest fire: on the top dark burnt earth with flecks of pale
## ash and bits of black charcoal; on the sides a few texels of it over the dirt.
static func _scorched(kind: int, px: int, py: int, rng: RandomNumberGenerator) -> Color:
	if kind == 0 or kind == 1 and py < 2:
		var r := rng.randf()
		if r < 0.09:
			return _vary(Color(0.52, 0.5, 0.47), rng, 0.04)
		if r > 0.93:
			return _vary(Color(0.09, 0.08, 0.08), rng, 0.02)
		if r > 0.8:
			return _vary(SCORCHED * 1.25, rng, 0.03)
		return _vary(SCORCHED, rng, 0.03)
	return _dirt(px, py, rng)


## An old burn: the ash washed into the dark earth, grey flecks and black bits of charcoal
## left, the first green shoots here and there.
static func _old_burn(kind: int, px: int, py: int, rng: RandomNumberGenerator) -> Color:
	if kind == 0 or kind == 1 and py < 2:
		var r := rng.randf()
		if r < 0.05:
			return _vary(Color(0.45, 0.43, 0.4), rng, 0.04)
		if r > 0.95:
			return _vary(Color(0.1, 0.09, 0.08), rng, 0.02)
		if r > 0.91 and kind == 0:
			return _vary(Color(0.34, 0.45, 0.2), rng, 0.05)
		return _vary(Color(0.27, 0.23, 0.2) * (1.12 if r > 0.75 else 1.0), rng, 0.03)
	return _dirt(px, py, rng)


## A burn growing over: green shoots thick on the dark earth, a few black bits still showing.
static func _green_burn(kind: int, px: int, py: int, rng: RandomNumberGenerator) -> Color:
	if kind == 0 or kind == 1 and py < 2:
		var r := rng.randf()
		if r < 0.04:
			return _vary(Color(0.12, 0.1, 0.09), rng, 0.02)
		if r < 0.38:
			return _vary(Color(0.28, 0.25, 0.21), rng, 0.03)
		return _vary(GRASS * (0.88 if r > 0.85 else 0.97), rng, 0.04)
	return _dirt(px, py, rng)


## A bed: on the top ridges of loose soil across the tile, a texel of light on each and
## a furrow of shade between; on the sides the loose soil a few texels deep over the dirt.
static func _bed(kind: int, px: int, py: int, rng: RandomNumberGenerator) -> Color:
	if kind == 0:
		var row := py % 4
		var k: float = [1.12, 1.0, 0.82, 0.7][row]
		if rng.randf() < 0.08:
			k *= 0.9
		return _vary(DIRT * k, rng, 0.03)
	if kind == 1 and py < 3:
		return _vary(DIRT * (1.08 if (px + py) % 3 == 0 else 0.95), rng, 0.04)
	return _dirt(px, py, rng)


const CLAY := Color(0.6, 0.47, 0.4)
## Where the plates of dried clay on the top meet: a few points on the tile, wrapped.
const CLAY_PLATES: Array[Vector2] = [Vector2(3, 3), Vector2(11, 2), Vector2(7, 10), Vector2(15, 11), Vector2(1, 13)]


## Clay: on the top plates of dried clay, each its own shade, a few cracked apart;
## all of it faint, so the tile does not show its repeat; on the sides wavy layers of silt with a pebble here
## and there; below mottled. Specks of rust and pale silt everywhere.
static func _clay(kind: int, px: int, py: int, rng: RandomNumberGenerator) -> Color:
	var r := rng.randf()
	var tone := 1.0
	if kind == 0:
		var plate := _plate(px, py)
		tone = [1.0, 0.98, 1.02, 0.99, 1.01][plate]
		if _cracked(plate, _plate(px + 1, py)) or _cracked(plate, _plate(px, py + 1)):
			tone = 0.93
	elif kind == 1:
		var wave := int(round(sin(px * TAU / 16.0) * 1.2))
		var layer := posmod(py + wave, 16) / 3
		tone = [1.02, 0.97, 1.0, 1.03, 0.96, 0.99][layer]
		if r > 0.994:
			return _vary(Color(0.55, 0.53, 0.5), rng, 0.04)
	else:
		tone = [1.0, 0.98, 1.02, 0.99, 1.0][_plate(px, py)]
	if r < 0.01:
		return _vary(Color(0.62, 0.44, 0.35), rng, 0.03)
	if r > 0.985 and r <= 0.994:
		return _vary(Color(0.65, 0.53, 0.46), rng, 0.02)
	return _vary(CLAY * tone, rng, 0.025)


## Whether plates `a` and `b` are cracked apart: only some of them, so the cracks run
## and break off instead of paving the ground.
static func _cracked(a: int, b: int) -> bool:
	return a != b and (a + b) % 3 == 1


## The plate of clay a texel lies on: the nearest of CLAY_PLATES, on the tile wrapped round.
static func _plate(px: int, py: int) -> int:
	var p := Vector2(posmod(px, TILE) + 0.5, posmod(py, TILE) + 0.5)
	var best := INF
	var plate := 0
	for i in CLAY_PLATES.size():
		for oy in [-TILE, 0, TILE]:
			for ox in [-TILE, 0, TILE]:
				var d := p.distance_to(CLAY_PLATES[i] + Vector2(ox, oy))
				if d < best:
					best = d
					plate = i
	return plate


## Log wall (сруб): on the sides logs lying across, four texels thick, lit along the top
## and dark in the seam under it; on the top and underside the hewn wood along the logs.
static func _log_wall(kind: int, px: int, py: int, rng: RandomNumberGenerator) -> Color:
	var wood := Color(0.56, 0.4, 0.26)
	if kind != 1:
		var seam := px % 4 == 3
		var grain := (py * 3 + px * 7) % 11 == 0
		return _vary(wood * (0.7 if seam else (0.9 if grain else 1.05)), rng, 0.03)
	var ly := py % 4
	var course := py / 4
	var k: float = [1.12, 1.0, 0.92, 0.62][ly]
	if ly != 3 and (px * 5 + course * 3) % 13 == 0:
		k *= 0.88
	return _vary(wood * k, rng, 0.03)


## Wattle (плетень): twigs woven over and under upright stakes, light where a twig comes
## over a stake and dark in the gaps between the rows; the top shows the stakes' ends
## along a row of twigs.
static func _wattle(kind: int, px: int, py: int, rng: RandomNumberGenerator) -> Color:
	var twig := Color(0.55, 0.43, 0.28)
	var gap := Color(0.3, 0.23, 0.16)
	if kind != 1:
		var stake := px % 4 == 1 and py % 4 == 1
		if stake:
			return _vary(Color(0.66, 0.54, 0.38), rng, 0.03)
		return _vary(twig * (0.75 if py % 2 == 0 else 1.0), rng, 0.05)
	var row := py / 3
	var ly := py % 3
	if px % 4 == 0:
		# A stake: the twig of this row passes in front of it or behind.
		return _vary(Color(0.47, 0.36, 0.24) if (row + px / 4) % 2 == 0 else twig * 1.15, rng, 0.03)
	if ly == 2 or (py == 15):
		return _vary(gap, rng, 0.08)
	var bulge := 1.1 if ly == 0 else 0.92
	return _vary(twig * bulge, rng, 0.05)


## Cut stone (тёсаный камень): ashlar blocks eight by four texels in running bond,
## a lit rim on top and left and a joint of pale mortar; the top is slabs of eight by eight.
static func _cut_stone(kind: int, px: int, py: int, rng: RandomNumberGenerator, base := Color(0.6, 0.6, 0.58),
		mortar := Color(0.45, 0.44, 0.42)) -> Color:
	var lx: int
	var ly: int
	var h := 4 if kind == 1 else 8
	var row := py / h
	lx = (px + (row % 2) * 4) % 8 if kind == 1 else px % 8
	ly = py % h
	if lx == 7 or ly == h - 1:
		return _vary(mortar, rng, 0.03)
	var k := 1.1 if lx == 0 or ly == 0 else 1.0
	var block := (px + (row % 2) * 4) / 8 + row * 3
	k *= [1.0, 0.96, 1.03, 0.98][block % 4]
	if rng.randf() < 0.04:
		k *= 0.9
	return _vary(base * k, rng, 0.02)


## Hewn basalt: on its top the columns of basalt sawn across, six-sided slabs eight texels wide in
## rows eight high, on its sides and underside dark blocks as wide as they are tall, each with a
## light chamfer along its top and left and a dark joint round it.
static func _cut_basalt(kind: int, px: int, py: int, rng: RandomNumberGenerator) -> Color:
	var base := Color(0.31, 0.315, 0.345)
	var joint := Color(0.15, 0.15, 0.17)
	if kind == 0:
		var hex := _hexagon(px, py)
		if hex.z == 0:
			return _vary(joint * 1.15, rng, 0.03)
		var k: float = [1.0, 1.12, 0.92, 1.05][(hex.x * 3 + hex.y * 5) % 4]
		if hex.z == 2:
			k *= 1.25
		if rng.randf() < 0.05:
			k *= 0.88
		return _vary(base * 1.08 * k, rng, 0.02)
	var row := py / 8
	var lx := (px + (row % 2) * 4) % 8
	var ly := py % 8
	if lx == 7 or ly == 7:
		return _vary(joint, rng, 0.03)
	var block := (px + (row % 2) * 4) / 8 % 2 + row * 2
	var k: float = [1.0, 0.93, 1.05, 0.97][block % 4]
	if ly == 0:
		k *= 1.42
	elif lx == 0:
		k *= 1.22
	elif ly == 6 or lx == 6:
		k *= 0.84
	elif rng.randf() < 0.1:
		k *= 1.12 if rng.randf() < 0.5 else 0.88
	return _vary(base * k, rng, 0.02)


## Where texel px, py lies among six-sided slabs eight texels wide in rows eight high, every other
## row moved by half a slab: the slab's column and row, and what of it: 0 the joint, 1 its face, 2
## its lit upper edge.
static func _hexagon(px: int, py: int) -> Vector3i:
	# The upper outline of a slab over its eight columns: how far down its point starts.
	const TOP := [3, 2, 1, 0, 0, 1, 2, 3]
	var row := py / 8
	var ly := py % 8
	var lx := (px + (row % 2) * 4) % 8
	if ly < TOP[lx]:
		# The lower point of the slab over it in the row before.
		row = posmod(row - 1, 2)
		lx = (px + (row % 2) * 4) % 8
		ly += 8
	var col := (px + (row % 2) * 4) / 8 % 2
	# A joint down its left side and along its two upper sides.
	var under: int = ly - TOP[lx]
	if under == 0 or (lx == 0 and ly >= 3 and ly < 8):
		return Vector3i(col, row, 0)
	return Vector3i(col, row, 2 if under == 1 else 1)


## Clay roof tiles (pantiles) of colour `base`: rows four texels high, each tile four
## wide and rounded, lit on its left, dark down its right, a shadow under each row where
## the next row down lies under it; rows staggered by half a tile. The underside: bare
## battens over the tiles' backs.
static func _pantile(base: Color, kind: int, px: int, py: int, rng: RandomNumberGenerator) -> Color:
	if kind == 2:
		var batten := py % 4 == 0
		return _vary(Color(0.45, 0.34, 0.24) if batten else base * 0.62, rng, 0.03)
	var row := py / 4
	var lx := posmod(px + (row % 2) * 2, 4)
	var ly := py % 4
	var k := 1.0
	if ly == 3:
		k = 0.55
	elif lx == 0:
		k = 1.2
	elif lx == 3:
		k = 0.78
	elif ly == 0:
		k = 1.08
	# Weathering: a tile here and there lighter or darker.
	var tile := (px + (row % 2) * 2) / 4 * 7 + row * 13
	k *= [1.0, 0.92, 1.0, 1.07, 1.0, 0.95, 1.0][tile % 7]
	return _vary(base * k, rng, 0.03)


## Slate roof: flat grey-blue slates four texels wide and four high, staggered by half,
## each edged by a thin dark seam below and on its right, its top edge a shade lighter.
static func _slate(kind: int, px: int, py: int, rng: RandomNumberGenerator) -> Color:
	var base := Color(0.36, 0.39, 0.45)
	if kind == 2:
		return _vary(Color(0.45, 0.34, 0.24) if py % 4 == 0 else base * 0.6, rng, 0.03)
	var row := py / 4
	var lx := posmod(px + (row % 2) * 2, 4)
	var ly := py % 4
	var k := 1.0
	if ly == 3:
		k = 0.6
	elif lx == 3:
		k = 0.8
	elif ly == 0:
		k = 1.12
	var tile := (px + (row % 2) * 2) / 4 * 5 + row * 11
	k *= [1.0, 0.9, 1.05, 0.96, 1.1][tile % 5]
	return _vary(base * k, rng, 0.025)


## Parquet of two woods, light boards and mahogany, four texels wide with a dark joint: `parquet` in columns a cell wide whose
## boards slant one way and the other, a light row and a red one by turns; `parquet_steps` and `parquet_rows` of boards twice
## as long as wide, those across and those along meeting at right angles, red by the zigzag they are in or by the way they lie.
## Its sides are plain courses, red and light by turns: the red one is folded over the floor's open edges (bond in world.gdshader).
static func _parquet(name: String, kind: int, px: int, py: int, rng: RandomNumberGenerator) -> Color:
	var red := false
	var joint := false
	var board := 0
	if kind != 0:
		var course := py / 4
		red = course % 2 == 0
		joint = py % 4 == 3 or px == course * 5 % 16
	elif name == "parquet":
		var along := px % 8
		var down := (py + (along if px < 8 else 7 - along)) % 16
		red = down / 4 % 2 == 1
		joint = down % 4 == 3 or along == 7
		board = px / 8 * 4 + down / 4
	else:
		# In squares as wide as a board: `way` 0 and 1 are the halves of a board lying across, 3 and 2 of one along.
		var across := px / 4
		var down := py / 4
		var way := posmod(across - down, 4)
		var lies := way < 2
		var row := down if lies else across
		red = row % 2 == 1 if name == "parquet_steps" else not lies
		joint = (py if lies else px) % 4 == 3 or (way == 1 and px % 4 == 3) or (way == 2 and py % 4 == 3)
		board = row + (0 if lies else 4)
	var wood := Color(0.45, 0.26, 0.185) if red else Color(0.64, 0.49, 0.33)
	var k: float = 1.0 if kind != 0 else [1.0, 0.95, 1.05, 0.98, 1.03, 0.94, 1.06, 1.0][board]
	if joint:
		k *= 0.7 if red else 0.76
	elif rng.randf() < 0.12:
		k *= 0.94
	return _vary(wood * k, rng, 0.02)
