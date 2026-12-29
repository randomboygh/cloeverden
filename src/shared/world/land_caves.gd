extends "res://src/shared/world/land_cover.gd"
## The land's layout, part 5 (see land_layout.gd): hollows filled, cave mouths and banks over
## a whole window.


## A hollow a body cannot climb out of: a column, or a few side by side, two levels or
## more below the ground (or the top of the water) round them, with no way lower out
## within PIT_REACH columns. Each such column rises to a level under the lowest way out
## of the columns round it (the highest level a way to the edge of that square must
## climb over), over any water it held. Each column is judged by the layout round it
## before the banks are raised, so the columns of the chunk fill the same in every
## window; the window's edge (MARGIN) is left as it is.
func _fill_pits(lay: Dictionary) -> void:
	var heights: PackedInt32Array = lay.heights
	var water: PackedInt32Array = lay.water
	var w: int = lay.w
	var tops := PackedInt32Array()
	tops.resize(heights.size())
	for j in heights.size():
		tops[j] = maxi(heights[j], water[j])
	for lz in range(PIT_REACH, lay.h - PIT_REACH):
		for lx in range(PIT_REACH, w - PIT_REACH):
			var j := lz * w + lx
			var t := tops[j]
			if tops[j - 1] < t + 2 and tops[j + 1] < t + 2 and tops[j - w] < t + 2 and tops[j + w] < t + 2:
				continue
			var out := _way_out(tops, w, lx, lz)
			if out - t >= 2:
				heights[j] = out - 1


## The lowest level over which column lx, lz of the window gets to the edge of the
## square PIT_REACH columns round it: of all the ways there, the one whose highest
## column is lowest (see _fill_pits).
static func _way_out(tops: PackedInt32Array, w: int, lx: int, lz: int) -> int:
	const SIDE := PIT_REACH * 2 + 1
	const ALL := SIDE * SIDE
	# First the ground a level over it at most: if that reaches the edge, so does
	# the way out (most columns beside a drop are on its low side).
	var t := tops[lz * w + lx]
	var seen := PackedByteArray()
	seen.resize(ALL)
	seen[ALL / 2] = 1
	var todo := PackedInt32Array([ALL / 2])
	var head := 0
	while head < todo.size():
		var i0 := todo[head]
		head += 1
		var ix := i0 % SIDE
		var iz := i0 / SIDE
		if ix == 0 or iz == 0 or ix == SIDE - 1 or iz == SIDE - 1:
			return t
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var i := (iz + d.y) * SIDE + ix + d.x
			if not seen[i] and tops[(lz + iz + d.y - PIT_REACH) * w + lx + ix + d.x - PIT_REACH] <= t + 1:
				seen[i] = 1
				todo.append(i)
	# Over the square's columns, cheapest first: what each costs to reach.
	var cost := PackedInt32Array()
	cost.resize(ALL)
	cost.fill(1 << 20)
	var done := PackedByteArray()
	done.resize(ALL)
	cost[ALL / 2] = tops[lz * w + lx]
	for _k in ALL:
		var best := -1
		for i in ALL:
			if not done[i] and (best < 0 or cost[i] < cost[best]):
				best = i
		var bx := best % SIDE
		var bz := best / SIDE
		if bx == 0 or bz == 0 or bx == SIDE - 1 or bz == SIDE - 1:
			return cost[best]
		done[best] = 1
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var i := (bz + d.y) * SIDE + bx + d.x
			if done[i]:
				continue
			var c := maxi(cost[best], tops[(lz + bz + d.y - PIT_REACH) * w + lx + bx + d.x - PIT_REACH])
			if c < cost[i]:
				cost[i] = c
	return cost[ALL / 2]


## Smooth 1: no lone post nor slit of a column or two on the cliffs: the posts go down, the slits
## fill up, then the posts left where only a part of a slit could fill go too (_level_narrow).
## It runs before the passes that open caves, fill pits and raise banks.
func _cliffs(lay: Dictionary) -> void:
	if settings.get("smooth", 0) < 1:
		return
	_level_narrow(lay, true)
	if _level_narrow(lay, false):
		_level_narrow(lay, true)


## Smooth 1: levels what is narrower than three columns, posts or slits. A dry column that stands
## over every square of three columns a side it lies in (over the most, of those squares, of the
## lowest column in each) goes down to that level; for slits the same the other way up. By
## CLIFF_STEP levels or more, by one where the ground is no slope (sheer, stone, a mesa). It takes the ground, the biome and the
## sheerness of the column it takes the level of, so a post in the sand becomes sand. Not by water,
## nor on cones and craters; the floor of a canyon, a gorge or a ravine is a way through and is not
## filled. A column is judged by those two round it, as they were before the pass; the window's edge
## is left as it is, so by a chunk's edge a later pass may judge a column a little differently from
## the next window (a post left, never a hole). Whether any column moved.
func _level_narrow(lay: Dictionary, posts: bool) -> bool:
	var heights: PackedInt32Array = lay.heights
	var flags: PackedByteArray = lay.flags
	var tops: PackedByteArray = lay.tops
	var cuts: PackedByteArray = lay.cut
	var water: PackedInt32Array = lay.water
	var w: int = lay.w
	var h: int = lay.h
	# As if upside down for slits.
	var up := 1 if posts else -1
	# The columns over (posts) or under (slits) a neighbour by enough to stand out, and by how much each must.
	var out := PackedInt32Array()
	var least := PackedInt32Array()
	for lz in range(2, h - 2):
		for lx in range(2, w - 2):
			var j := lz * w + lx
			var c := heights[j]
			if heights[j - 1] == c and heights[j + 1] == c and heights[j - w] == c and heights[j + w] == c:
				continue
			var step := 1 if flags[j] & (SHEER_TOP | STRATA) or not Mat.can_slope(tops[j]) else CLIFF_STEP
			if (c - heights[j - 1]) * up < step and (c - heights[j + 1]) * up < step \
					and (c - heights[j - w]) * up < step and (c - heights[j + w]) * up < step:
				continue
			if water[j] >= 0 or cuts[j] == CONE or cuts[j] == CRATER \
					or not posts and (cuts[j] == CANYON_FLOOR or cuts[j] == GORGE or lay.falls[j] == RAVINE):
				continue
			out.append(j)
			least.append(step)
	var moved := PackedInt32Array()
	for i in out.size():
		var j := out[i]
		# Of the nine squares of three it lies in, the one whose lowest column is highest.
		var best := -1
		for sz in range(-1, 2):
			for sx in range(-1, 2):
				var mid := j + sz * w + sx
				var low := mid
				for a: int in [mid - w - 1, mid - w, mid - w + 1, mid - 1, mid + 1, mid + w - 1, mid + w, mid + w + 1]:
					if (heights[a] - heights[low]) * up < 0:
						low = a
				if best < 0 or (heights[low] - heights[best]) * up > 0:
					best = low
			if (heights[j] - heights[best]) * up < least[i]:
				break
		if (heights[j] - heights[best]) * up < least[i]:
			continue
		var dry := true
		for dz in range(-2, 3):
			for a in range(j + dz * w - 2, j + dz * w + 3):
				dry = dry and water[a] < 0
		if dry:
			moved.append(j)
			moved.append(best)
	if moved.is_empty():
		return false
	var biome: PackedByteArray = lay.biome
	var was := [heights.duplicate(), tops.duplicate(), biome.duplicate(), flags.duplicate(), cuts.duplicate()]
	for i in range(0, moved.size(), 2):
		var j := moved[i]
		var from := moved[i + 1]
		heights[j] = was[0][from]
		tops[j] = was[1][from]
		biome[j] = was[2][from]
		flags[j] = was[3][from]
		cuts[j] = was[4][from]
	return true


## Where each cave mouth of the window opens (columns three in from its edge, which
## see the same neighbours in every window, before the banks are raised): beside a
## drop of WALL cells or more a gallery at the foot of the drop, else on rolling ground
## high enough a pit, deepest in the middle of the mouth. None within three columns of
## water.
func _entrances(lay: Dictionary) -> void:
	var heights: PackedInt32Array = lay.heights
	var water: PackedInt32Array = lay.water
	var flags: PackedByteArray = lay.flags
	var adit: PackedByteArray = lay.adit
	var pit: PackedByteArray = lay.pit
	var mouths: PackedByteArray = lay.grids[10]
	var w: int = lay.w
	var pit_t := _byte(MOUTH_FROM[settings.caves] + 0.13)
	# Pits only in the rolling half of the land.
	var roll: PackedByteArray = lay.grids[17]
	var pit_roll_t := _byte(0.1)
	for lz in range(3, lay.h - 3):
		for lx in range(3, w - 3):
			var j := lz * w + lx
			if flags[j] & ENTRANCE == 0:
				continue
			var hh := heights[j]
			var foot := hh
			var top := hh
			var dry := true
			for dz in range(-3, 4):
				var base := j + dz * w
				for dx in range(-3, 4):
					if water[base + dx] >= 0:
						dry = false
					foot = mini(foot, heights[base + dx])
					top = maxi(top, heights[base + dx])
			if not dry:
				continue
			if top - foot >= WALL:
				if hh > foot and foot > sea:
					adit[j] = foot + 1
			elif hh > sea + 5 and mouths[j] > pit_t and roll[j] > pit_roll_t:
				pit[j] = mini(mini(2 + (mouths[j] - pit_t) / 4, PIT_DEPTH), hh - 2)


## Swamps 1: a pool or a mire on a swamp's ground above the sea's level (a column the row
## laid out as one, marked POOL_SPOT: its water at the ground's level) stays only where the
## eight columns round it are dry and lie at that level or a level over it (as the rows laid
## them out, a POOL_SPOT column at its water's level): its shore is level ground or a bank a
## body climbs out onto, never lower ground the water would stand over. A column refused, or
## on the window's edge, is dry muddy ground at that level. Each column is judged by the rows'
## layout alone, so the chunk's columns hold the same pools in every window. It runs before
## the other window passes, which see only the pools kept. With pools 1 the hot springs of volcanic land are judged the
## same way, so the water of each is level and where its ground goes up a level the pool ends at a bank.
func _swamp_pools(lay: Dictionary) -> void:
	var flags: PackedByteArray = lay.flags
	var heights: PackedInt32Array = lay.heights
	var water: PackedInt32Array = lay.water
	var w: int = lay.w
	var h: int = lay.h
	var count := w * h
	# The rows' ground: a POOL_SPOT column's at its water's level, and dry.
	var ground := heights.duplicate()
	var wet := PackedByteArray()
	wet.resize(count)
	var any := false
	for j in count:
		if flags[j] & POOL_SPOT:
			ground[j] = water[j]
			any = true
		elif water[j] >= 0:
			wet[j] = 1
	if not any:
		return
	for lz in h:
		for lx in w:
			var j := lz * w + lx
			if flags[j] & POOL_SPOT == 0:
				continue
			var level := ground[j]
			var keep := lz > 0 and lz < h - 1 and lx > 0 and lx < w - 1
			if keep:
				for dz in range(-1, 2):
					var base := j + dz * w
					for dx in range(-1, 2):
						var up := ground[base + dx] - level
						if up < 0 or up > 1 or wet[base + dx] != 0:
							keep = false
			if keep:
				flags[j] &= ~POOL_SPOT
			else:
				heights[j] = level
				water[j] = -1
				flags[j] &= ~(POOL_SPOT | MARSH | MIRE)


## Springs 1 (backlog 2н.7): each SPRING_GRID square of the land has one spot (spring_spot)
## where a spring may rise, with the chance its biome's `spring_chance` gives (SPRING_WOODS more
## on the wooded side of a mountain).
const SPRING_GRID := 64
const SPRING_WOODS := 0.12
## How far a spring keeps from a lake, a river or the coast (cells, as the rows measure them).
const SPRING_AWAY := 6.0
## The highest a spring's dry neighbour may lie over its ground (a hillside rises behind it),
## and the lowest under it (raised to the water's level).
const SPRING_RISE := 2
const SPRING_DROP := 1
## No tree nor bush grows this near a spring's pool (cells), farther to its south (SPRING_CLEAR_SOUTH),
## where crowns stand between it and the camera; the spot keeps that far from its square's edges,
## so its clearing lies in its square.
const SPRING_CLEAR := 6
const SPRING_CLEAR_SOUTH := 13
## A spring's pool is this many columns each way from its spot.
const SPRING_SIZE := 2


## The column where the spring of the SPRING_GRID square holding column (x, z) would rise.
func spring_spot(x: int, z: int) -> Vector2i:
	var gx := floori(float(x) / SPRING_GRID)
	var gz := floori(float(z) / SPRING_GRID)
	return Vector2i(gx * SPRING_GRID + SPRING_CLEAR + _hash(gx, gz, 81) % (SPRING_GRID - 2 * SPRING_CLEAR - SPRING_SIZE),
		gz * SPRING_GRID + SPRING_CLEAR + _hash(gx, gz, 82) % (SPRING_GRID - SPRING_CLEAR - SPRING_CLEAR_SOUTH - SPRING_SIZE))


## Springs 1: a spring at the spot of each SPRING_GRID square in the window (spring_spot) where the
## rows laid out dry land of a biome with a `spring_chance` (more on a wooded mountainside), off
## sheer tops, cuts and cave mouths, away from other water. It is a pool of SPRING_SIZE × SPRING_SIZE
## columns from the spot, a level deep, its water at the level of its lowest column (like a swamp's
## pool), floored with stone; the ring of columns round it dry and lying from SPRING_DROP under that
## level to SPRING_RISE over it (on a hillside or level ground; a lower one is raised to that level),
## stones here and there on it. Each
## spot is judged by the rows' layout alone (a spot whose ring leaves the window is left dry: that
## is the margin), so the chunk's columns hold the same springs in every window. It runs right
## after _swamp_pools, before the passes that raise banks round water.
func _springs(lay: Dictionary) -> void:
	if settings.get("springs", 0) < 1:
		return
	var heights: PackedInt32Array = lay.heights
	var water: PackedInt32Array = lay.water
	var flags: PackedByteArray = lay.flags
	var tops: PackedByteArray = lay.tops
	var w: int = lay.w
	var h: int = lay.h
	var x0: int = lay.x0
	var z0: int = lay.z0
	for gz in range(floori(float(z0) / SPRING_GRID), floori(float(z0 + h - 1) / SPRING_GRID) + 1):
		for gx in range(floori(float(x0) / SPRING_GRID), floori(float(x0 + w - 1) / SPRING_GRID) + 1):
			var spot := spring_spot(gx * SPRING_GRID, gz * SPRING_GRID)
			var lx := spot.x - x0
			var lz := spot.y - z0
			if lx < 1 or lz < 1 or lx + SPRING_SIZE >= w or lz + SPRING_SIZE >= h:
				continue
			var level := _spring_level(lay, lx, lz, gx, gz)
			if level < 0:
				continue
			var j := lz * w + lx
			var stone := Biomes.stone_as(lay.biome[j])
			for dz in range(-1, SPRING_SIZE + 1):
				for dx in range(-1, SPRING_SIZE + 1):
					var a := j + dz * w + dx
					if dx >= 0 and dz >= 0 and dx < SPRING_SIZE and dz < SPRING_SIZE:
						water[a] = level
						heights[a] = level - 1
						tops[a] = stone
						lay.feature[a] = LAKE
						flags[a] &= ~WOODS
					else:
						# The ring at the water's level at least (no water over lower ground),
						# stones on it here and there.
						heights[a] = maxi(heights[a], level)
						if _hash(spot.x + dx, spot.y + dz, 84) % 3 != 0:
							tops[a] = stone


## The level of the water of a spring whose pool starts at column lx, lz of window `lay` (the
## spot of square gx, gz), as the rows laid it out; -1 where no spring rises (see _springs).
func _spring_level(lay: Dictionary, lx: int, lz: int, gx: int, gz: int) -> int:
	var heights: PackedInt32Array = lay.heights
	var water: PackedInt32Array = lay.water
	var flags: PackedByteArray = lay.flags
	var cuts: PackedByteArray = lay.cut
	var w: int = lay.w
	var j := lz * w + lx
	var b: int = lay.biome[j]
	if b >= Biomes.RECORDS.size():
		return -1
	var chance: float = Biomes.RECORDS[b].get("spring_chance", 0.0)
	if flags[j] & WOODS:
		chance += SPRING_WOODS
	if chance <= 0.0 or _chance(gx, gz, 83) >= chance:
		return -1
	var level := 1 << 20
	for dz in SPRING_SIZE:
		for dx in SPRING_SIZE:
			var a := j + dz * w + dx
			if water[a] >= 0 or cuts[a] != 0 or flags[a] & (SHEER_TOP | ENTRANCE | POOL_SPOT | GALLERY) != 0 \
					or minf(lay.coast[a], minf(-lay.lake[a], lay.river[a])) < SPRING_AWAY:
				return -1
			level = mini(level, heights[a])
	if level <= sea + 2:
		return -1
	for dz in range(-1, SPRING_SIZE + 1):
		for dx in range(-1, SPRING_SIZE + 1):
			var a := j + dz * w + dx
			var up: int = heights[a] - level
			if water[a] >= 0 or flags[a] & (SHEER_TOP | POOL_SPOT) != 0 or up > SPRING_RISE or up < -SPRING_DROP:
				return -1
	return level


## Water above the sea must not stand beside open air: the ground beside water rises
## to its level, and the ground beyond falls from it a level a column, up to
## BANK_SLOPE columns out, so a bank raised over its land (where a river above a rapid
## runs past land laid out below it) is a slope, not a wall one column thick. Within
## MARGIN columns of a chunk's edge the window sees all the water that raises it, so
## every window raises the same. Caves keep away from water on their own (see _fill_row).
func _banks(lay: Dictionary) -> void:
	var heights: PackedInt32Array = lay.heights
	var water: PackedInt32Array = lay.water
	var w: int = lay.w
	var h: int = lay.h
	# How high each column must be: water lends its level plus one, so the column next
	# to it must reach the level and each one further a level less.
	var need := PackedInt32Array()
	need.resize(heights.size())
	need.fill(-100000)
	var top := -1
	for j in heights.size():
		if water[j] >= 0:
			need[j] = water[j] + 1
			top = maxi(top, water[j])
	if top < 0:
		return
	# Ground lies at the sea or above, so water a level over it raises only its banks.
	var passes := clampi(top - sea, 1, BANK_SLOPE)
	for p in passes:
		var next := need.duplicate()
		for lz in range(1, h - 1):
			for lx in range(1, w - 1):
				var j := lz * w + lx
				if water[j] >= 0:
					continue
				next[j] = maxi(need[j], maxi(maxi(need[j - 1], need[j + 1]), maxi(need[j - w], need[j + w])) - 1)
		need = next
	for j in heights.size():
		if water[j] < 0:
			heights[j] = maxi(heights[j], need[j])


## A steep hillside running on the diagonal (a level a column both along x and along z)
## is drawn as slopes only where no column sticks out of it: a column with its two
## opposite neighbours lower (a ridge one column wide, a tongue, a peak), or an outer
## corner whose one high corner has the column across it lower too, stays a cube, and
## with the noise's steps many of them in a row made the hillside a checkerboard of
## cubes. Each such column of soft dry ground (not sheer, away from water and cave
## mouths) is lowered a level, again and again (lowering a column can make its
## neighbour stick out) up to HILLSIDE_ROUNDS times, over the whole window: the columns
## of the chunk see their margin as the window round them has it, so at a chunk's edge
## a column may be judged a little differently from the next window's (a cube left
## there, never a hole). Worlds with the setting hillsides 1 only.
func _hillsides(lay: Dictionary) -> void:
	if settings.get("hillsides", 0) < 1:
		return
	var heights: PackedInt32Array = lay.heights
	var water: PackedInt32Array = lay.water
	var tops: PackedByteArray = lay.tops
	var flags: PackedByteArray = lay.flags
	var adit: PackedByteArray = lay.adit
	var pit: PackedByteArray = lay.pit
	var w: int = lay.w
	var h: int = lay.h
	# Columns that may be lowered: soft dry ground, nothing wet or a cave mouth round it.
	var soft := PackedByteArray()
	soft.resize(heights.size())
	for lz in range(1, h - 1):
		for lx in range(1, w - 1):
			var j := lz * w + lx
			if flags[j] & (SHEER_TOP | ENTRANCE | MIRE | MARSH | STRATA) or adit[j] != 0 or pit[j] != 0 or not Mat.can_slope(tops[j]):
				continue
			var dry := true
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					if water[j + dz * w + dx] >= 0:
						dry = false
			if dry:
				soft[j] = 1
	var diag := PackedInt32Array([-w - 1, -w + 1, w + 1, w - 1])
	for _round in HILLSIDE_ROUNDS:
		var changed := false
		for lz in range(1, h - 1):
			for lx in range(1, w - 1):
				var j := lz * w + lx
				if not soft[j]:
					continue
				var c := heights[j]
				var n := heights[j - w] == c - 1
				var s := heights[j + w] == c - 1
				var wv := heights[j - 1] == c - 1
				var e := heights[j + 1] == c - 1
				var out := n and s or wv and e
				if not out and (n or s) and (wv or e):
					# Outer corner: its high corner is the one away from both low sides
					# (NW 0, NE 1, SE 2, SW 3); the column across that corner lower too?
					var k := (2 if wv else 3) if n else (1 if wv else 0)
					out = heights[j + diag[k]] == c - 1
				if out:
					heights[j] = c - 1
					changed = true
		if not changed:
			break
