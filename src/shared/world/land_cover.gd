extends "res://src/shared/world/land_water.gd"
## The land's layout, part 4 (see land_layout.gd): a row laid out, and what covers it (ravines,
## bare rock, swamps, the climate's biome, woods, sheer tops).


## Lays out one row of the window: height, top, flags and biome of each column, with
## the sea, the lakes and the rivers cut in (_water_row), then its climate, ground and
## biome laid over (_cover_row).
func _layout_row(lay: Dictionary, lz: int) -> void:
	_lattice_row(lay, lz)
	var temp: PackedByteArray = lay.grids[12]
	if zone_grid >= 0:
		temp = _zoned(lay.grids[zone_grid], temp, lz * lay.w, lay.w)
	_water_row(lay, lz, temp)
	_cover_row(lay, lz, temp)


## The climate, the ground and the biome of each column of row `lz` laid out by
## _water_row: ravines, bare rock, swamps and their pools, the climate's biomes, the
## mountains' woods, sheer tops and cave mouths; it finishes the row's heights, water,
## tops, flags and biomes. Only columns `from` to `to` (exclusive, -1 the row's end).
func _cover_row(lay: Dictionary, lz: int, temp: PackedByteArray, from := 0, to := -1) -> void:
	var grids: Array = lay.grids
	var shape: PackedByteArray = grids[3]
	var steep: PackedByteArray = grids[6]
	var soil: PackedByteArray = grids[7]
	var forest: PackedByteArray = grids[8]
	var gully: PackedByteArray = grids[9]
	var mouths: PackedByteArray = grids[10]
	var pools: PackedByteArray = grids[11]
	var moist: PackedByteArray = grids[13]
	var swamp: PackedByteArray = grids[14]
	var flow: PackedByteArray = grids[15]
	var dunes: PackedByteArray = grids[16]
	var roll: PackedByteArray = grids[17]
	# How much colder a level up is: in zones, half as much, so the hills of a hot zone
	# are not tundra.
	var zoned := zone_grid >= 0
	var cooling := 0.003 if zoned else 0.006
	var coast: PackedFloat32Array = lay.coast
	var river: PackedFloat32Array = lay.river
	var carried: PackedFloat32Array = lay.flows
	var lake: PackedFloat32Array = lay.lake
	var heights: PackedInt32Array = lay.heights
	var water: PackedInt32Array = lay.water
	var tops: PackedByteArray = lay.tops
	var flags: PackedByteArray = lay.flags
	var biome: PackedByteArray = lay.biome
	var kinds: PackedByteArray = lay.kind
	var features: PackedByteArray = lay.feature
	var cuts: PackedByteArray = lay.cut
	var frosts: PackedByteArray = lay.frost
	var w: int = lay.w
	var soil_t := _byte(0.25)
	var smooth: bool = settings.get("smooth", 0) >= 1
	var steep_t := _byte(0.4)
	var mouth_t := _byte(MOUTH_FROM[settings.caves])
	var rough_t := _byte(0.3)
	var pool_t := _byte(0.12)
	var mud_t := _byte(0.0)
	var swamp_t := _byte(0.35)
	var mire_reach := 36
	var mire_t := _byte(-0.2)
	var river_from: float = rivers_from[settings.rivers]
	var wide: bool = settings.get("landscape", 0) >= 1
	var wet_fade := wet_fade_wide if wide else 0.04
	# Drylands 1: the hottest and driest biomes by windows the zoned climate reaches
	# (Biomes dry_warmth), and the oases by a desert's moisture away from water.
	var dry: bool = settings.get("drylands", 0) >= 1
	# Volcanic land: its region noise, the level over which it lies and the soil noise's
	# level under which a hot spring lies.
	var volcanic_rec := Biomes.of(Biomes.VOLCANIC) if volcano_grid >= 0 else {}
	var region: PackedByteArray = grids[volcano_grid] if not volcanic_rec.is_empty() else PackedByteArray()
	var region_t := _byte(volcanic_rec.get("region_from", 1.0))
	var spring_t := _byte(volcanic_rec.get("springs_below", -1.0))
	# Most of the land lies under the least level volcanic land can have, and asks no more.
	var volcanoes := not region.is_empty()
	var x0: int = lay.x0
	var z0: int = lay.z0 + lz * lay.step
	var edge: PackedByteArray = grids[edge_grid] if edge_grid >= 0 else PackedByteArray()
	# With grounds 1: moss, clay by fresh water, stone on steep wooded mountainsides.
	var grounds_on: bool = settings.get("grounds", 0) >= 1
	var pools_up: bool = settings.get("swamps", 0) >= 1
	var clay_soil_t := _byte(clay_soil)
	var scree_t := _byte(steep_stone)
	var rock_t := _byte(steep_rock)
	var rows := _ground_rows()
	# Islands 1: the far islands' reefs, land and rock (see lay.island).
	var isles: PackedByteArray = lay.island
	var hills_grid: PackedByteArray = grids[0]
	var coral_t := _byte(ISLAND_CORAL)
	for lx in range(from, w if to < 0 else to):
		var j := lz * w + lx
		var height: int = heights[j]
		var kind: int = kinds[j]
		var wt: int = water[j]
		var watery := wt >= 0
		var feature: int = features[j]
		var top: int = tops[j]
		var sheer := flags[j] != 0
		var cut: int = cuts[j]
		var f := 0
		var b := Biomes.NONE
		# How near water is, in steps of 16 cells: the coast, a lake or a river.
		var near := minf(coast[j], -lake[j])
		var flows := flow[j] / 127.5 - 1.0 - river_from
		if net != null:
			flows = 1.0 if carried[j] > 0.0 else -1.0
			if flows > 0.0:
				# It is told of no farther than its valley reaches, where the land is to be dry already.
				near = minf(near, (river[j] - 2.0) * 80.0 / RiverNet.REACH)
		elif flows > 0.07:
			near = minf(near, river[j])
		# How far fresh water is that a desert greens by (an oasis): a lake (only low in
		# the plains, away from the sea, as _water_row lays them), or a river that carries
		# water (a dry bed does not), from its bank.
		var fresh := INF
		if kind == PLAIN and height <= sea + 8:
			fresh = -minf(lake[j], coast[j] - lake_shore)
		if flows > oasis_flow:
			fresh = minf(fresh, river[j] - 2.0)
		var wet := clampi(int(near / 16.0), 0, 15)
		# Climate: warmth from the slow noise, colder up the hills; wetter near water.
		var warmth := clampf(0.5 + (temp[j] / 255.0 - 0.5) * 1.6, 0.0, 1.0)
		var t := warmth - (height - sea) * cooling
		# The snow of the heights lies where the land is cold enough, none where it is
		# as warm as a desert (see Chunk.frost), thinning out over snowless_fade.
		frosts[j] = 255 - int(smoothstep(Biomes.SNOWLESS_FROM, Biomes.SNOWLESS_FROM + snowless_fade, warmth) * 255.0)
		var m := (moist[j] / 255.0) * 0.6 + 0.4 - mini(wet, 5) * wet_fade
		# Ravines: narrow winding cuts along a noise's zero line, ravine_depth cells
		# deep, through the dry hot lowland and the rolling hills only (see _ravine).
		# They grow shallow towards where the land is no longer rough or dry or lies
		# near water or the sea, a level a cell at most, so a ravine ends in a slope.
		var g := absi(gully[j] - 128)
		var rough := maxf(minf(t - 0.6, 0.6 - m) * 20.0, (roll[j] - rough_t) * 0.8)
		var most := mini(floori(minf(rough, near - 32.0)), height - sea - 1)
		if kind == PLAIN and most > 0 and wt < 0 and g < 64 and feature == DRY:
			var deep := mini(_ravine(x0 + lx * lay.step, z0), most)
			height -= deep
			if smooth and deep > 0:
				lay.falls[j] = RAVINE
		# Bare rock: mountains above their rock line, which wavers a little, high
		# plateaus and cliff coasts.
		var rocky := (height > sea + 12 and cut != CANYON_FLOOR and cut != MESA) or (kind == CLIFFS and height >= sea) \
			or cut == TOR
		if kind == MOUNTAIN:
			rocky = height >= sea + rock_line + (shape[j] - 128) / 48
		var climate := false
		var x: int = x0 + lx * lay.step
		var volcanic := not watery and (cut == CONE or cut == CRATER
			or (volcanoes and region[j] + 5 > region_t + 3 and region[j] + int(_chance(x, z0, 45) * 6.0) > region_t + 3 + _calm(x, z0) * 127.5))
		if volcanic:
			b = Biomes.VOLCANIC
			# Hot springs lie in the deepest hollows of the low patches' ground.
			var spring := cut == 0 and kind == PLAIN and not sheer and height > sea + 1 and soil[j] < spring_t
			if cut == CRATER:
				top = volcanic_rec.crater_mat if volcanic_rec.crater_mat >= 0 else Mat.STONE
			elif spring:
				# A hot spring: a pool sunk a level or two into the ground (its banks are
				# raised round it, see _banks), floored with the low patches' ground.
				wt = height
				height -= 1 if soil[j] > spring_t - 8 else 2
				watery = true
				feature = LAKE
				features[j] = LAKE
				top = Biomes.stone_as(b)
				if settings.get("pools", 0) >= 1:
					# Pools 1: only where the ground round it lies at its level (see _swamp_pools).
					f |= POOL_SPOT
			elif height <= sea + 2 and wet <= 1:
				# By the sea: the low patches' ground (black sand).
				top = Biomes.stone_as(b)
			else:
				top = _patches(b, Biomes.top(b, grounds), soil[j])
			if cut != 0:
				sheer = false
		elif rocky and wt < 0:
			top = Mat.STONE
			b = _biome(Biomes.ROCK)
			if kind == MOUNTAIN:
				# Loose scree lies in slopes, stone juts out of it in sheer outcrops.
				sheer = steep[j] >= steep_t
				if not sheer:
					top = scree
				# With climate 1 the rock of cold mountains is a glacier: its ground on
				# the slopes, ice in the outcrops.
				if zoned and Biomes.GLACIER >= 0 and _in_window(Biomes.GLACIER, t, m):
					b = Biomes.GLACIER
					top = grounds.get("ice", Mat.STONE) if sheer else Biomes.top(b, grounds)
			elif cut == TOR:
				sheer = true
		elif watery:
			# The open sea of a warm zone may be a biome of its own (the tropics'
			# turquoise shallows); lakes and rivers are the sea's.
			b = _biome(Biomes.relief(Biomes.SEA, t, m) if zoned and feature == OCEAN else Biomes.SEA)
			if feature != RIVER:
				top = beach if (soil[j] < soil_t if not smooth else not _clay_at(lay.x0 + lx * lay.step, z0, near, soil[j], CLAY_FROM)) else bank
			if isles[j] == ISLE_REEF and feature == OCEAN and height >= sea - ISLAND_REEF_DEEP and t >= ISLAND_REEF_WARM \
					and soil[j] > coral_t and not Mat.CORALS.is_empty():
				# A reef round a far island in a warm sea: patches of its rubble (the corals stand on
				# it, Grass.on_floor), each of the reef materials in patches of the dune noise.
				top = Mat.CORALS[mini(Mat.CORALS.size() - 1, dunes[j] * Mat.CORALS.size() / 256)]
				# A reef grows up towards the light: it lies ISLAND_REEF_TOP under the water.
				height = maxi(height, sea - ISLAND_REEF_TOP)
		elif feature == CANYON:
			b = _biome(Biomes.BEACH)
		elif cut == CANYON_FLOOR:
			# The floor of a canyon through mesas: sand.
			b = _biome(Biomes.BEACH)
			top = beach
			sheer = false
		elif cut == MESA:
			# A mesa: banded walls, its top sand or clay in the heat, grass else.
			b = _biome(Biomes.PLATEAU)
			f |= STRATA
			var hot := t > 0.55 and m < 0.62
			top = (beach if (soil[j] < _byte(0.0) if not smooth else not _clay_at(lay.x0 + lx * lay.step, z0, INF, soil[j], CLAY_MESA)) else bank) if hot else Mat.GRASS
			if hot and Biomes.pick(t, m, dry) != Biomes.NONE:
				b = Biomes.pick(t, m, dry)
		elif kind == HIGHLAND:
			b = _biome(Biomes.PLATEAU)
			top = Mat.STONE if height >= sea + 14 else Mat.GRASS
			if wide and top == Mat.GRASS:
				# New worlds: the plateau's own ground, with stone and scree showing through.
				top = _patches(b, Biomes.top(b, grounds), soil[j])
		elif height <= sea + 2 and wet <= 1:
			# With climate 1 the beach of a warm coast may be a biome of its own (palms).
			b = _biome(Biomes.relief(Biomes.BEACH, t, m) if zoned else Biomes.BEACH)
			top = beach if (soil[j] < soil_t if not smooth else not _clay_at(lay.x0 + lx * lay.step, z0, near, soil[j], CLAY_FROM)) else bank
		elif kind == PLAIN and height <= sea + 4 and swamp[j] > swamp_t and wet <= 4 and t > 0.3 and isles[j] < ISLE_LAND:
			# A swamp: wet ground a level or two above the sea, with pools (with climate
			# 1 a hot one may be a biome of its own: mangroves). Ground higher than that
			# keeps its height, and pools lie only where it is that low, so the ground
			# round a swamp and round a pool is never a wall (a body pulls itself out of
			# water onto ground one level over it, see Body).
			b = _biome(Biomes.relief(Biomes.SWAMP, t, m) if zoned else Biomes.SWAMP)
			var low := height <= sea + 1
			height = maxi(height, sea + 1 + int(soil[j] > _byte(0.4))) if low else height
			var p := pools[j]
			if low and near >= pool_shore and (p > pool_t or (p > pool_t - mire_reach and soil[j] > mire_t)):
				# Pools, and mires along part of their shores and in hollows of their
				# own, all at one level, so the murky water of a pool runs into the
				# murkier, shallow water of a mire with no step.
				wt = sea + 1
				height = wt - (2 if p > pool_t + 20 else 1)
				top = bank
				f |= MARSH if p > pool_t else MIRE
			elif pools_up and near >= pool_shore \
					and (p > pool_t or (p > pool_t - mire_reach and soil[j] > mire_t)):
				# Swamps 1: the swamp's ground above the sea's level holds pools and mires
				# too, sunk into it at its own level, where the ground round lies at that
				# level (decided over the window, see _swamp_pools).
				wt = height
				height = wt - (2 if p > pool_t + 20 else 1)
				top = bank
				f |= POOL_SPOT | (MARSH if p > pool_t else MIRE)
			else:
				top = bank if p > mud_t else Mat.GRASS
				if wide and top == Mat.GRASS and low and _chance(x0 + lx * lay.step, z0, 41) < Biomes.of(b).get("hummocks", 0.0):
					# New worlds: a grassy hummock a level over the wet ground.
					height += 1
			sheer = false
		elif isles[j] >= ISLE_LAND and Biomes.ISLAND >= 0:
			# A far island's land: its own biome by the climate (palms in the hot zone, a bare
			# rocky one in the cold), and in its middle a knoll of rock, richer in ore.
			b = Biomes.relief(Biomes.ISLAND, t, m) if zoned else Biomes.ISLAND
			top = _patches(b, Biomes.top(b, grounds), soil[j])
			if isles[j] >= ISLE_ROCK:
				# Its levels by the way in and the crag noise, so it rises in uneven outcrops.
				var knoll := 1 + clampi(int((isles[j] - ISLE_ROCK) * 0.01 / ISLAND_ROCK_STEP + (hills_grid[j] - 128) / 48.0), 0, 3)
				height += knoll
				top = Mat.STONE if steep[j] >= scree_t or knoll > 1 else scree
				sheer = steep[j] >= steep_t
		else:
			# The climate's say: the loaded biome whose windows hold the warmth and the
			# moisture, with its ground (sand in dunes, stone and clay showing through).
			climate = true
			# With edges 1 the biome is picked by a warmth and a moisture stirred a little, so two
			# biomes meet in a band of patches, not on a line (edge_fray).
			var fray := (edge[j] / 127.5 - 1.0) * edge_fray if edge_grid >= 0 else 0.0
			b = Biomes.pick(t + fray, m - fray, dry)
			if b == Biomes.NONE:
				b = Biomes.pick(t, m, dry)
			# New worlds: by a lake or a river a desert turns green (an oasis).
			var gr: Array = rows[b] if b < rows.size() else []
			# With drylands 1 the biome that greens is the one of the moisture away from
			# water: the land by the water is wetter by up to wet_fade × 5, which took it out
			# of the desert's window before the oasis was asked for.
			var wb := b
			if dry and fresh < OASIS_LOOK:
				wb = Biomes.pick(t + fray, (moist[j] / 255.0) * 0.6 + 0.4 - 5 * wet_fade - fray, true)
				if wb == Biomes.NONE:
					wb = b
			var wr: Array = rows[wb] if wb < rows.size() else []
			if wide and not wr.is_empty() and wr[G_BY_WATER] >= 0 \
					and fresh < wr[G_BY_WATER_REACH] + _chance(x0 + lx * lay.step, z0, 43) * 4.0:
				b = wr[G_BY_WATER]
				gr = rows[b] if b < rows.size() else []
			if gr.is_empty():
				top = Biomes.top(b, grounds)
			else:
				top = _patches(b, gr[G_TOP], soil[j])
				if grounds_on and top == Mat.GRASS:
					top = _ground_of(b, top, soil[j], fresh_reach(lake[j], river[j], flows), x0 + lx * lay.step, z0, clay_soil_t)
				if gr[G_DUNES] > 0.0 and kind == PLAIN and not sheer:
					height += int(dunes[j] / 255.0 * gr[G_DUNES])
		# Some mountains are wooded between the foot and the rock, whatever grows below.
		if kind == MOUNTAIN and wt < 0 and climate and height >= sea + mount_woods and forest[j] > _byte(-0.15):
			f |= WOODS
			top = Mat.GRASS
			if grounds_on and not sheer:
				# Stone shows through the steepest of a wooded mountainside, scree round it.
				top = Mat.STONE if steep[j] >= rock_t else (scree if steep[j] >= scree_t else top)
		elif kind == MOUNTAIN and wt < 0 and climate and zoned and Biomes.ALPINE >= 0 and height >= sea + rock_line - alpine_below \
				and _in_window(Biomes.ALPINE, t, m):
			# With climate 1 the open upper slopes are an alpine meadow (in new worlds
			# with stone and scree showing through).
			b = Biomes.ALPINE
			top = Biomes.top(b, grounds)
			if wide:
				top = _patches(b, top, soil[j])
		# A dry bed through land that lies under snow (a canyon in the ice waste) is
		# snow too, not sand.
		if zoned and top == beach and wt < 0 and not watery and Biomes.top(Biomes.pick(t, m, dry), grounds) == snow:
			top = snow
		if cut == GORGE and wt < 0:
			# The floor of a gorge: scree between sheer walls.
			top = scree
			b = _biome(Biomes.ROCK)
			sheer = false
		if sheer:
			f |= SHEER_TOP
		# Cave mouths here and there in the hills, more often in the mountains.
		if height > sea + 3 and mouths[j] > (mouth_t - 20 if rocky else mouth_t) and cut != CONE and cut != CRATER and not watery:
			f |= ENTRANCE
		heights[j] = height
		water[j] = wt
		tops[j] = top
		flags[j] = f
		biome[j] = b


## Smooth 1: whether the sand of column x, z shows clay, by a noise of its own over `from`: patches
## drawn out along the shore (`near`: the distance to water, across them) or, over CLAY_SHORE cells
## from it (INF: none near), all one way, bent by the soil noise `soil`; towards their edges they break up into islets.
func _clay_at(x: int, z: int, near: float, soil: int, from: float) -> bool:
	var bend := (soil - 128) / 128.0 * 7.0
	var off := smoothstep(CLAY_SHORE, CLAY_SHORE * 2.0, absf(near))
	var v := 0.0
	if off < 1.0:
		v = n_clay.get_noise_3d(x * CLAY_ALONG, (near + bend) * CLAY_ACROSS, z * CLAY_ALONG)
	if off > 0.0:
		v = lerpf(v, n_clay.get_noise_2d((x + z) * CLAY_ALONG * 0.7, (x - z + bend) * CLAY_ACROSS * 0.7), off)
	if absf(v - from) > CLAY_FRAY:
		return v > from
	return v + n_clay.get_noise_2d(x * CLAY_FINE + 500.0, z * CLAY_FINE) * CLAY_FRAY > from


## How far a column is from a lake or a river that carries water (`flows` over 0.07, as
## `near` takes it), in cells from its bank.
static func fresh_reach(lake_d: float, river_d: float, flows: float) -> float:
	return minf(-lake_d, river_d - 2.0 if flows > 0.07 else INF)


## With grounds 1, the grass `top` of climate biome `b` at column x, z: clay (the bank's ground) within
## clay_reach (+ up to clay_fray by chance) of fresh water where the soil noise `soil` is over
## `clay_t`, the biome's moss where it is over its `moss_above`, else grass.
func _ground_of(b: int, top: int, soil: int, reach: float, x: int, z: int, clay_t: int) -> int:
	if bank >= 0 and soil > clay_t and reach < clay_reach + _chance(x, z, 46) * clay_fray:
		return bank
	var gr := _ground_row(b)
	if not gr.is_empty() and gr[G_MOSS] >= 0 and soil > gr[G_MOSS_ABOVE]:
		return gr[G_MOSS]
	return top


## The ground `top` of biome `b` with its patches by the soil noise `soil` (a byte):
## stone (or its `ground_below`) below its `stone_below`, its `clay_as` (or its
## `ground_above`) above its `clay_above`.
func _patches(b: int, top: int, soil: int) -> int:
	var gr := _ground_row(b)
	if gr.is_empty():
		return top
	if soil < gr[G_STONE_BELOW]:
		return gr[G_STONE]
	if soil > gr[G_CLAY_ABOVE]:
		return gr[G_CLAY]
	return top


## What _cover_row, _patches and _ground_of ask of each biome's record, by biome (an index
## of Biomes.RECORDS), the fields G_*: through the records' dictionaries and Biomes'
## lookups it was a quarter of a climate biome's column (2026-12-10). Made again when the
## biome tables change (mods read again).
const G_TOP := 0
## Drylands 1: fresh water farther than this many cells greens no biome (the widest
## by_water_reach 64, its chance 4 more), so the biome away from water is not looked up.
const OASIS_LOOK := 68.0
const G_STONE_BELOW := 1
const G_STONE := 2
const G_CLAY_ABOVE := 3
const G_CLAY := 4
const G_MOSS := 5
const G_MOSS_ABOVE := 6
const G_BY_WATER := 7
const G_BY_WATER_REACH := 8
const G_DUNES := 9
var _grounds_rows: Array = []
var _grounds_for: Array = []


func _ground_rows() -> Array:
	if not is_same(_grounds_for, Biomes.RECORDS):
		_grounds_for = Biomes.RECORDS
		_grounds_rows = []
		for b in Biomes.RECORDS.size():
			var rec: Dictionary = Biomes.RECORDS[b]
			var moss := Biomes.moss_as(b)
			_grounds_rows.append([Biomes.top(b, grounds), _byte(rec.stone_below), Biomes.stone_as(b), _byte(rec.clay_above),
				Biomes.clay_as(b, grounds), moss, _byte(rec.moss_above) if moss >= 0 else 0, Biomes.by_water(b),
				rec.by_water_reach, rec.dunes])
	return _grounds_rows


## Biome `b`'s row of _ground_rows, empty for none (NONE, or a biome not loaded).
func _ground_row(b: int) -> Array:
	var rows := _ground_rows()
	return rows[b] if b >= 0 and b < rows.size() else []


## How deep a ravine cuts column x, z, 0 outside one. Its floor runs along the zero
## line of the gully noise, ravine_floor cells either way of it; the wall on the
## noise's low side is sheer, the one on its high side goes up in terraces of a level
## (ravine_terraces), so whoever falls in walks out (the slopes round them off). The distance
## to the line in cells is the noise over the length of its slope.
func _ravine(x: int, z: int) -> int:
	var across := _across(n_gully, x, z)
	if across <= -ravine_floor:
		return 0
	return clampi(ravine_depth - floori((across - ravine_floor) * ravine_terraces), 0, ravine_depth)


## The biome byte of a relief biome the loaded bundles may not give (-1): NONE then.
static func _biome(i: int) -> int:
	return i if i >= 0 else Biomes.NONE


## Biome `b`'s warmth and moisture windows hold `t` and `m`.
static func _in_window(b: int, t: float, m: float) -> bool:
	var r: Dictionary = Biomes.of(b)
	return t >= r.warmth[0] and t <= r.warmth[1] and m >= r.moisture[0] and m <= r.moisture[1]
