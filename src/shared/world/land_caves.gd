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


## With the setting boulders 1: boulders of stone lying about the land, as `rock` of each
## column (the cells of boulder stone on its ground, 0 none). One may lie in each square of
## BOULDER_GRID columns (squares all over the world, so windows agree), at a place by chance
## BOULDER_EDGE or more columns inside it, of a size of BOULDER_SIZES by chance; a column is as
## high as the boulder's dome over it (a little ragged), with the chance of its own biome's
## `boulders`, on its own ground: all a column's say comes from the column and its square, so
## the chunks round agree. None on water or by it, on sheer ground, mires, cave mouths or mesas.
func _boulders(lay: Dictionary) -> void:
	if settings.get("boulders", 0) < 1 or lay.step != 1:
		return
	var heights: PackedInt32Array = lay.heights
	var water: PackedInt32Array = lay.water
	var flags: PackedByteArray = lay.flags
	var biome: PackedByteArray = lay.biome
	var adit: PackedByteArray = lay.adit
	var pit: PackedByteArray = lay.pit
	var rock: PackedByteArray = lay.rock
	var w: int = lay.w
	var h: int = lay.h
	var x0: int = lay.x0
	var z0: int = lay.z0
	var room := BOULDER_GRID - 2 * BOULDER_EDGE
	for lz in range(1, h - 1):
		for lx in range(1, w - 1):
			var j := lz * w + lx
			var b: int = biome[j]
			if b == Biomes.NONE or Biomes.of(b).get("boulders", 0.0) <= 0.0:
				continue
			if flags[j] & (SHEER_TOP | ENTRANCE | MIRE | MARSH | STRATA) or adit[j] != 0 or pit[j] != 0:
				continue
			var x := x0 + lx
			var z := z0 + lz
			var gx := floori(x / float(BOULDER_GRID))
			var gz := floori(z / float(BOULDER_GRID))
			if _chance(gx, gz, 61) >= Biomes.of(b).boulders:
				continue
			var site := Vector2(gx * BOULDER_GRID + BOULDER_EDGE + _hash(gx, gz, 62) % room,
				gz * BOULDER_GRID + BOULDER_EDGE + _hash(gx, gz, 63) % room)
			var size: Array = BOULDER_SIZES[_hash(gx, gz, 64) % BOULDER_SIZES.size()]
			var r: float = size[0]
			var d := Vector2(x, z).distance_to(site) + _chance(x, z, 65) * 0.45
			if d > r:
				continue
			var dry := true
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					if water[j + dz * w + dx] >= 0:
						dry = false
			if not dry:
				continue
			var k := d / r
			var most := mini(size[1], size_y - 4 - heights[j])
			if most >= 1:
				rock[j] = clampi(roundi(size[1] * sqrt(1.0 - k * k) + 0.25), 1, most)
