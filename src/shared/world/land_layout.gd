extends "res://src/shared/world/land_caves.gd"
## The land laid out from noise, which WorldGen extends: for any window of columns,
## `lay_out` gives height, water, top material, biome and flags (see `_window` and
## `_layout_row`), the same wherever and whenever it is asked, so chunks, the maps, the
## setup screen and `find_place` all read the one landscape. Continents and oceans come
## from a very slow noise sampled on a lattice, mountains, plateaus and cliff coasts from
## slower and faster ones over the land, rivers run along the zero lines of a noise,
## stepping down mountains and parting into deltas, lakes fill its high spots, and the
## climate (warmth and moisture) is noise too; caves are cut into mountain sides
## (`_tunnels`). Nothing here writes cells: WorldGen fills the chunks from the layout.
## It is a chain of parts, each calling only itself and the parts before it (callers
## preload this one, WorldGen extends it): land_base.gd (the settings' tables, the fields,
## the noises) <- land_relief.gd (the window, the lattice, the relief) <- land_water.gd (a row's water)
## <- land_cover.gd (a row's cover and biome) <- land_caves.gd (pits, cave mouths, banks)
## <- land_layout.gd (galleries, descents, `lay_out`, places and the map).


## Caves in the sides of mountains (see TUNNEL_GRID): a gallery ADIT cells high and
## three wide winds uphill from a spot on a slope, open to the sky where the slope is
## still low over it, and ends in a chamber over bigger caves. Each square of the grid
## decides on its own whether it has one and where, so every window cuts the same.
func _tunnels(lay: Dictionary) -> void:
	var x0: int = lay.x0
	var z0: int = lay.z0
	var w: int = lay.w
	var h: int = lay.h
	var heights: PackedInt32Array = lay.heights
	var flags: PackedByteArray = lay.flags
	var adit: PackedByteArray = lay.adit
	var reach := TUNNEL_LEN + 4
	for gz in range(floori((z0 - reach) / float(TUNNEL_GRID)), floori((z0 + h + reach) / float(TUNNEL_GRID)) + 1):
		for gx in range(floori((x0 - reach) / float(TUNNEL_GRID)), floori((x0 + w + reach) / float(TUNNEL_GRID)) + 1):
			var t := _tunnel(gx, gz)
			if t.is_empty():
				continue
			var mouth := Vector2(t[0], t[1])
			var dir: Vector2 = t[2]
			var floor_y: int = t[3]
			var bend := _chance(gx, gz, 10) * TAU
			for lz in h:
				for lx in w:
					var v := Vector2(x0 + lx, z0 + lz) + Vector2(0.5, 0.5) - mouth
					var along := v.dot(dir)
					if along < -0.5 or along > TUNNEL_LEN:
						continue
					var across := absf(v.cross(dir) - sin(along * 0.22 + bend) * 2.0)
					var room := along > TUNNEL_LEN - 7
					var wide: bool = settings.cave_shape == 1
					if across > ((5.0 if wide else 3.2) if room else (2.4 if wide else 1.4)):
						continue
					var j := lz * w + lx
					if heights[j] < floor_y:
						continue
					adit[j] = floor_y if adit[j] == 0 else mini(adit[j], floor_y)
					flags[j] |= GALLERY
					if room:
						flags[j] |= ENTRANCE


## The cave cut into a mountain's side from grid square gx, gz, if it has one:
## [x, z, the way in, the level of its floor], else empty.
func _tunnel(gx: int, gz: int) -> Array:
	var key := Vector2i(gx, gz)
	if not tunnels.has(key):
		tunnels[key] = _find_tunnel(gx, gz)
	return tunnels[key]


func _find_tunnel(gx: int, gz: int) -> Array:
	if _chance(gx, gz, 6) >= TUNNEL_CHANCE[settings.caves]:
		return []
	var x := gx * TUNNEL_GRID + 8 + _hash(gx, gz, 7) % (TUNNEL_GRID - 16)
	var z := gz * TUNNEL_GRID + 8 + _hash(gx, gz, 8) % (TUNNEL_GRID - 16)
	if n_mount.get_noise_2d(x, z) < MOUNTAIN_FROM[settings.mountains] + 0.1:
		return []
	# The slope around the spot, from the columns four cells to each side.
	var lay := lay_out(x - 4, z - 4, 3, 3, 4)
	var hh: PackedInt32Array = lay.heights
	if lay.kind[4] != MOUNTAIN or hh[4] <= sea + 4 or hh[4] >= size_y - 10:
		return []
	for k in 9:
		if lay.water[k] >= 0:
			return []
	var up := Vector2(hh[5] - hh[3], hh[7] - hh[1])
	if up.length() < 3.0:
		return []
	return [x + 0.5, z + 0.5, up.normalized(), hh[4]]


## Cave shape 1: the descents into the caves through the window (see DESCENT_GRID):
## each column of one gets its floor plus one in `descent` (the lowest where two
## cross), and those near its end the ENTRANCE flag, so the halls are big there. Each
## square of the grid decides on its own, so every window cuts the same.
func _cut_descents(lay: Dictionary) -> void:
	var x0: int = lay.x0
	var z0: int = lay.z0
	var w: int = lay.w
	var h: int = lay.h
	var reach := int(size_y / DESCENT_SLOPE + DESCENT_FLAT) + TUNNEL_LEN + 4
	var found := []
	for gz in range(floori((z0 - reach) / float(DESCENT_GRID)), floori((z0 + h + reach) / float(DESCENT_GRID)) + 1):
		for gx in range(floori((x0 - reach) / float(DESCENT_GRID)), floori((x0 + w + reach) / float(DESCENT_GRID)) + 1):
			found.append(_descent(gx, gz))
	# A gallery into a mountain's side goes on down from its chamber.
	for gz in range(floori((z0 - reach) / float(TUNNEL_GRID)), floori((z0 + h + reach) / float(TUNNEL_GRID)) + 1):
		for gx in range(floori((x0 - reach) / float(TUNNEL_GRID)), floori((x0 + w + reach) / float(TUNNEL_GRID)) + 1):
			var t := _tunnel(gx, gz)
			if not t.is_empty():
				var end: Vector2 = Vector2(t[0], t[1]) + t[2] * (TUNNEL_LEN - 3.0)
				found.append([end.x, end.y, t[2], t[3] - 1, _chance(gx, gz, 13) < DESCENT_DEEP, true])
	var descent: PackedByteArray = lay.descent
	var pile: PackedByteArray = lay.pile
	var flags: PackedByteArray = lay.flags
	var heights: PackedInt32Array = lay.heights
	var longest := size_y / DESCENT_SLOPE + DESCENT_FLAT
	var room := Rect2(x0, z0, w, h).grow(DESCENT_PILE + DESCENT_WIDTH + 3.0)
	for d: Array in found:
		if d.is_empty():
			continue
		var start := Vector2(d[0], d[1])
		var dir: Vector2 = d[2]
		var top: int = d[3]
		var tunnel: bool = d.size() > 5
		if not room.intersects(Rect2(start - dir * longest, Vector2.ZERO).expand(start + dir * longest).grow(1.0)):
			continue
		var bend := fposmod(start.x * 0.37 + start.y * 0.61, TAU)
		for lz in h:
			for lx in w:
				var x := x0 + lx
				var z := z0 + lz
				var v := Vector2(x, z) + Vector2(0.5, 0.5) - start
				var along := v.dot(dir)
				if absf(along) > longest or along < -0.5 and tunnel:
					continue
				var across := absf(v.cross(dir) - sin(along * 0.15 + bend) * 2.0)
				if across > DESCENT_WIDTH * 0.5 + DESCENT_PILE:
					continue
				var low := _descent_floor(x, z, d[4])
				# Behind its start it goes on up until it comes out of the ground.
				var y := top - floori(along * DESCENT_SLOPE)
				if y < low - roundi(DESCENT_FLAT * DESCENT_SLOPE):
					continue
				y = maxi(y, low)
				var j := lz * w + lx
				# Beside it the rubble falls away a level a cell into a hall it passes, so
				# whoever steps off walks back up.
				var side := ceili(across - DESCENT_WIDTH * 0.5)
				if side > 0:
					if y - side > low:
						pile[j] = maxi(pile[j], y - side + 1)
					continue
				if y >= heights[j]:
					continue
				descent[j] = y + 1 if descent[j] == 0 else mini(descent[j], y + 1)
				if y <= low + 2:
					flags[j] |= ENTRANCE


## The lowest floor a descent at column x, z goes down to: under every floor of the
## halls of the upper tier there, or of the lower one when `deep` (see WorldGen._halls).
func _descent_floor(x: int, z: int, deep: bool) -> int:
	var mid := sea - HALL_MID + n_mid.get_noise_2d(x, z) * HALL_WANDER - (TIER_GAP if deep else 0.0)
	return maxi(1, floori(mid - 3.0))


## The descent into the caves from grid square gx, gz, if it has one: [x, z, the way
## down, the level it starts at, whether it goes on to the lower tier], else empty. It
## starts on dry ground that lies within four levels for four cells round it.
func _descent(gx: int, gz: int) -> Array:
	var key := Vector2i(gx, gz)
	if not descents.has(key):
		descents[key] = _find_descent(gx, gz)
	return descents[key]


func _find_descent(gx: int, gz: int) -> Array:
	if _chance(gx, gz, 11) >= DESCENT_CHANCE[settings.caves]:
		return []
	# Up to three spots in the square, the first that fits.
	for k in 3:
		var x := gx * DESCENT_GRID + 8 + _hash(gx, gz, 12 + k * 7) % (DESCENT_GRID - 16)
		var z := gz * DESCENT_GRID + 8 + _hash(gx, gz, 14 + k * 7) % (DESCENT_GRID - 16)
		var lay := lay_out(x - 4, z - 4, 3, 3, 4)
		var hh: PackedInt32Array = lay.heights
		var lo := hh[4]
		var hi := hh[4]
		var dry := true
		for i in 9:
			dry = dry and lay.water[i] < 0
			lo = mini(lo, hh[i])
			hi = maxi(hi, hh[i])
		if not dry or hi - lo > 4 or hh[4] <= sea + 4 or hh[4] >= size_y - 10:
			continue
		var deep := _chance(gx, gz, 13) < DESCENT_DEEP
		if hh[4] - _descent_floor(x, z, deep) < 6:
			continue
		var turn := _chance(gx, gz, 15 + k) * TAU
		return [x + 0.5, z + 0.5, Vector2(cos(turn), sin(turn)), hh[4], deep]
	return []


## The columns of a window laid out at once (tools, the spawn, the map).
func lay_out(x0: int, z0: int, w: int, h: int, step := 1) -> Dictionary:
	var lay := _window(x0, z0, w, h, step)
	for k in window_noises.size():
		_sample(lay, k)
	_lattice(lay)
	for lz in h:
		_layout_row(lay, lz)
	if step == 1 and w > 2 and h > 2:
		_entrances(lay)
		_fill_pits(lay)
		_banks(lay)
		_tunnels(lay)
		if settings.cave_shape == 1:
			_cut_descents(lay)
	return lay


## True when no water lies within two columns of window column j.
static func _dry_around(water: PackedInt32Array, j: int) -> bool:
	for dz in range(-2, 3):
		var base := j + dz * WINDOW
		for dx in range(-2, 3):
			if water[base + dx] >= 0:
				return false
	return true


## A row of a 3D noise: `width` columns by every other level up to `depth`, as bytes
## (x + (y >> 1) * width), at the noise's offset.
static func _slice(n: FastNoiseLite, width: int, depth: int) -> PackedByteArray:
	# get_image_3d gives slices along z; a 1-deep volume with x along the row and y up.
	var imgs: Array = n.get_image_3d(width, depth / 2 + 1, 1, false, false)
	return (imgs[0] as Image).get_data()


# --- Places and the map ----------------------------------------------------------


## A column near `near` (in cells) that holds `what`: "lake", "river", "canyon" (a
## river between sheer walls), "swamp", "plateau", "cliffs" (a cliff coast), "beach",
## "mountain", "peak" (a snowy one), "waterfall", "rapids", "delta" (the arms of a
## river at its mouth), "pit" (a cave mouth in the plains), "adit" (one in the
## mountains),
## "forest", "taiga", "desert" or "tundra"; `near` itself when there is
## none within `reach` cells. Columns are laid out on a spiral `stride` cells apart.
## For tools and tests.
func find_place(what: String, near: Vector2i, reach := 6000, stride := 16) -> Vector2i:
	for r in range(0, reach / stride):
		var found := find_on_ring(what, near, r, stride)
		if not found.is_empty():
			return found[0]
	return near


## One step of find_place, for a search spread over frames (the benchmark): [the column]
## of ring `r` round `near` (`stride` cells a step, ring 0 is `near` itself) that holds
## `what`, or [] when none does.
func find_on_ring(what: String, near: Vector2i, r: int, stride := 16) -> Array:
	if r == 0:
		return [near] if _is_place(what, lay_out(near.x, near.y, 1, 1), 0) else []
	# The ring of radius r: the rows north and south, the columns west and east.
	var a := r * stride
	for side: Array in [[-a, -a, 2 * r + 1, 1], [-a, a, 2 * r + 1, 1], [-a, -a + stride, 1, 2 * r - 1],
			[a, -a + stride, 1, 2 * r - 1]]:
		var x0: int = near.x + side[0]
		var z0: int = near.y + side[1]
		var lay := lay_out(x0, z0, side[2], side[3], stride)
		for j in side[2] * side[3]:
			if _is_place(what, lay, j):
				var w: int = side[2]
				return [Vector2i(x0 + (j % w) * stride, z0 + (j / w) * stride)]
	return []


func _is_place(what: String, lay: Dictionary, j: int) -> bool:
	var b: int = lay.biome[j]
	var kind: int = lay.kind[j]
	var feature: int = lay.feature[j]
	match what:
		"lake":
			return feature == LAKE and lay.lake[j] > 6.0
		"river":
			return feature == RIVER and kind == PLAIN
		"canyon":
			return feature == CANYON or (lay.cut[j] == CANYON_FLOOR and lay.heights[j] > sea)
		"gorge":
			return lay.cut[j] == GORGE and lay.heights[j] > sea + 2
		"mesa":
			return lay.cut[j] == MESA and lay.heights[j] > sea + 12
		"tor":
			return lay.cut[j] == TOR
		"swamp":
			return b == Biomes.SWAMP or (b >= 0 and Biomes.where(b) == "swamp")
		"plateau":
			return b == Biomes.PLATEAU
		"cliffs":
			return kind == CLIFFS and lay.heights[j] >= sea + 3 and lay.coast[j] < 6.0
		"beach":
			return (b == Biomes.BEACH or (b >= 0 and Biomes.where(b) == "beach")) and feature == DRY and lay.coast[j] < 8.0 and kind == PLAIN
		"mountain":
			return b == Biomes.ROCK and kind == MOUNTAIN
		"peak":
			return kind == MOUNTAIN and lay.heights[j] >= sea + WorldData.SNOW_LINE + 3 and lay.frost[j] > 200
		"waterfall":
			return lay.falls[j] == 2
		"rapids":
			return lay.falls[j] == 1
		"delta":
			return feature == RIVER and lay.coast[j] < 30.0 and lay.coast[j] > 10.0 and lay.river[j] > 8.0
		"pit":
			var mouths: PackedByteArray = lay.grids[10]
			return lay.flags[j] & ENTRANCE and kind == PLAIN and mouths[j] > _byte(0.7) and lay.heights[j] > sea + 7
		"adit":
			return lay.flags[j] & ENTRANCE and kind == MOUNTAIN
		"crater":
			return lay.cut[j] == CRATER
		"hot_spring":
			return b == Biomes.VOLCANIC and b >= 0 and lay.water[j] >= 0
	# Any other name is a biome's ("forest", "desert"...), off the wooded slopes of
	# mountains, where trees grow whatever the biome.
	return b != Biomes.NONE and b == Biomes.named(what) and lay.flags[j] & WOODS == 0


## Colour of a laid-out column for a map of the world before it is walked: the sea by
## depth, lakes and rivers blue, land by biome, lighter higher up.
func column_color(lay: Dictionary, j: int) -> Color:
	var h: int = lay.heights[j]
	var wt: int = lay.water[j]
	if wt >= 0:
		var deep := clampf((wt - h - 1) / 6.0, 0.0, 1.0)
		return Color(0.36, 0.6, 0.68).lerp(Color(0.12, 0.24, 0.42), deep)
	if lay.cut[j] == CRATER:
		return Color(0.95, 0.42, 0.12)
	var c := Biomes.color(lay.biome[j])
	return c * (0.75 + 0.5 * clampf((h - sea) / 24.0, 0.0, 1.0))
