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
					var wide: bool = settings.cave_shape >= 1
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
	if n_mount.get_noise_2d(x, z) < mountains_from[settings.mountains] + 0.1:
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


## Cave shape 2: the grottos through the window (see GROTTO_GRID): each column of one
## gets the level of its floor plus one in `grotto` and the top of its vault in `vault`.
## The mouth's floor is the ground at the foot of the slope; the hall behind it is a lens
## of a vault over a level floor, its outline bent by noise, stalactites hanging here and
## there. Each square of the grid decides on its own, so every window cuts the same.
func _grottos(lay: Dictionary) -> void:
	var x0: int = lay.x0
	var z0: int = lay.z0
	var w: int = lay.w
	var h: int = lay.h
	var heights: PackedInt32Array = lay.heights
	var grotto: PackedByteArray = lay.grotto
	var vault: PackedByteArray = lay.vault
	var reach := GROTTO_LONG + GROTTO_WIDE + 8.0
	var room := Rect2(x0, z0, w, h).grow(reach)
	var mid_along := GROTTO_LONG * 0.5 + 2.0
	var half_wide := GROTTO_WIDE * 0.5
	var half_mouth := GROTTO_MOUTH * 0.5
	for gz in range(floori((z0 - reach) / float(GROTTO_GRID)), floori((z0 + h + reach) / float(GROTTO_GRID)) + 1):
		for gx in range(floori((x0 - reach) / float(GROTTO_GRID)), floori((x0 + w + reach) / float(GROTTO_GRID)) + 1):
			var g := _grotto(gx, gz)
			if g.is_empty() or not room.has_point(Vector2(g[0], g[1])):
				continue
			var mouth := Vector2(g[0], g[1])
			var dir: Vector2 = g[2]
			var floor_y: int = g[3]
			for lz in h:
				for lx in w:
					var x := x0 + lx
					var z := z0 + lz
					var v := Vector2(x, z) + Vector2(0.5, 0.5) - mouth
					var along := v.dot(dir)
					var across := v.cross(dir)
					if along < -4.0 or along > GROTTO_LONG + 6.0 or absf(across) > half_wide * (1.0 + GROTTO_WOBBLE) + 1.0:
						continue
					var j := lz * w + lx
					var wob := 1.0 + GROTTO_WOBBLE * n_mid.get_noise_2d(x * 6.0, z * 6.0 + 501.0)
					var d := Vector2((along - mid_along) / (GROTTO_LONG * 0.5), across / half_wide).length() / wob
					var head := 0.0
					if d < 1.0:
						head = 3.0 + (GROTTO_HEAD - 3.0) * sqrt(1.0 - d * d)
						# Stalactites: the vault a cell to three lower now and then.
						if d < 0.8 and _chance(x, z, 51) < 0.07:
							head = maxf(head - 1.0 - _hash(x, z, 52) % 3, 3.0)
					if along < mid_along and absf(across) < half_mouth:
						var a := across / half_mouth
						head = maxf(head, 3.0 + (GROTTO_ARCH - 3.0) * sqrt(1.0 - a * a))
					if head < 2.5:
						continue
					# The floor runs level from the foot GROTTO_LEVEL cells (where the slope is still
					# low over it, cut open to the sky between sheer sides up to the face with the
					# mouth), then sinks into the hall half a level a cell.
					var fl := _grotto_floor(floor_y, along)
					# The vault keeps GROTTO_ROOF cells of ground over it, three cells over the
					# floor at least; lower ground over it opens it to the sky (see _grotto_air).
					var top := mini(fl + roundi(head), heights[j] - GROTTO_ROOF)
					if top - fl < 3:
						top = fl + roundi(head)
					if heights[j] <= fl:
						continue
					if grotto[j] == 0 or fl + 1 < grotto[j]:
						grotto[j] = fl + 1
					vault[j] = maxi(vault[j], top)


## Cave shape 2: the sinkholes through the window (see SINKHOLE_GRID), into `grotto` and
## `vault` as a grotto's: over the hole the vault is the sky, round it a dome that keeps
## GROTTO_ROOF cells of ground over it; the floor heaps up under the hole.
func _sinkholes(lay: Dictionary) -> void:
	var x0: int = lay.x0
	var z0: int = lay.z0
	var w: int = lay.w
	var h: int = lay.h
	var heights: PackedInt32Array = lay.heights
	var grotto: PackedByteArray = lay.grotto
	var vault: PackedByteArray = lay.vault
	var reach := SINKHOLE_HALL * 0.5 * (1.0 + GROTTO_WOBBLE) + 2.0
	var room := Rect2(x0, z0, w, h).grow(reach)
	for gz in range(floori((z0 - reach) / float(SINKHOLE_GRID)), floori((z0 + h + reach) / float(SINKHOLE_GRID)) + 1):
		for gx in range(floori((x0 - reach) / float(SINKHOLE_GRID)), floori((x0 + w + reach) / float(SINKHOLE_GRID)) + 1):
			var g := _sinkhole(gx, gz)
			if g.is_empty() or not room.has_point(Vector2(g[0], g[1])):
				continue
			var mid := Vector2(g[0], g[1])
			var floor_y: int = g[3]
			var dome: float = g[4]
			var rim: Vector2 = mid - (g[2] as Vector2) * (SINKHOLE_HOLE * 0.5)
			var rim_y := _ground_at(rim)
			for lz in h:
				for lx in w:
					var x := x0 + lx
					var z := z0 + lz
					var v := Vector2(x, z) + Vector2(0.5, 0.5) - mid
					if v.length() > reach:
						continue
					var j := lz * w + lx
					var wob := 1.0 + GROTTO_WOBBLE * n_mid.get_noise_2d(x * 6.0, z * 6.0 + 901.0)
					var d := v.length() / (SINKHOLE_HALL * 0.5 * wob)
					if d >= 1.0:
						continue
					var hole := v.length() / (SINKHOLE_HOLE * 0.5 * wob)
					# The fallen roof heaped under the hole, two levels in its middle, and a cone
					# of scree from its rim on the side the slope comes from, falling a level a
					# cell every way, the way back up.
					var fl := floor_y + (roundi(2.0 * (1.0 - hole)) if hole < 1.0 else 0)
					fl = maxi(fl, rim_y - roundi((Vector2(x, z) + Vector2(0.5, 0.5) - rim).length()))
					var head := 3.0 + (dome - 3.0) * sqrt(1.0 - d * d)
					if d < 0.8 and _chance(x, z, 56) < 0.07:
						head = maxf(head - 1.0 - _hash(x, z, 57) % 3, 3.0)
					var top := heights[j] if hole < 1.0 else mini(fl + roundi(head), heights[j] - GROTTO_ROOF)
					if heights[j] <= fl or (hole >= 1.0 and top - fl < 3):
						# No air here, but the halls keep under it as under the rest (WorldGen._halls).
						if grotto[j] == 0:
							grotto[j] = mini(fl, heights[j]) + 1
						continue
					if grotto[j] == 0 or fl + 1 < grotto[j]:
						grotto[j] = fl + 1
					vault[j] = maxi(vault[j], top)


## The sinkhole of grid square gx, gz, if it has one: [x, z of its middle, the way from the
## rim its scree slope comes down, the level of its floor, the height of its dome over the floor], else empty.
func _sinkhole(gx: int, gz: int) -> Array:
	var key := Vector2i(gx, gz)
	if not sinkholes.has(key):
		sinkholes[key] = _find_sinkhole(gx, gz)
	return sinkholes[key]


func _find_sinkhole(gx: int, gz: int) -> Array:
	if settings.cave_shape < 2 or _chance(gx, gz, 58) >= SINKHOLE_CHANCE[settings.caves]:
		return []
	var floor_y := maxi(2, sea - SINKHOLE_FLOOR)
	# Up to four spots in the square, the first on level dry plains with the ground deep
	# enough over the floor for a dome, no water near.
	for k in 4:
		var x := gx * SINKHOLE_GRID + 32 + _hash(gx, gz, 59 + k * 3) % (SINKHOLE_GRID - 64)
		var z := gz * SINKHOLE_GRID + 32 + _hash(gx, gz, 60 + k * 3) % (SINKHOLE_GRID - 64)
		var r := int(SINKHOLE_HALL * 0.5 * (1.0 + GROTTO_WOBBLE)) + 4
		var lay := lay_out(x - r, z - r, 5, 5, r / 2)
		var hh: PackedInt32Array = lay.heights
		var lo := hh[12]
		var hi := hh[12]
		var ok := true
		for i in 25:
			ok = ok and lay.water[i] < 0 and (lay.kind[i] == PLAIN or lay.kind[i] == HIGHLAND) and lay.flags[i] & ENTRANCE == 0
			lo = mini(lo, hh[i])
			hi = maxi(hi, hh[i])
		if not ok or hi - lo > 4 or lo - floor_y < SINKHOLE_DEEP or hi >= size_y - 4:
			continue
		var turn := _chance(gx, gz, 62 + k) * TAU
		return [x + 0.5, z + 0.5, Vector2(cos(turn), sin(turn)), floor_y, minf(lo - floor_y - GROTTO_ROOF, GROTTO_HEAD)]
	return []


## Cave shape 2: works out one grotto or sinkhole square that the window's caves will ask
## for and that is not known yet (each takes a few laid out windows of its own, too much
## for one step on a phone with the rest); false when all are known. The chunk jobs call
## it before they cut the caves, a step at a time (see WorldGen.step).
func _settle_caves(lay: Dictionary) -> bool:
	if settings.cave_shape < 2:
		return false
	var reach := int(size_y / DESCENT_SLOPE + DESCENT_FLAT) + TUNNEL_LEN + 4
	for grid: int in [GROTTO_GRID, SINKHOLE_GRID]:
		var known: Dictionary = grottos if grid == GROTTO_GRID else sinkholes
		for gz in range(floori((lay.z0 - reach) / float(grid)), floori((lay.z0 + lay.h + reach) / float(grid)) + 1):
			for gx in range(floori((lay.x0 - reach) / float(grid)), floori((lay.x0 + lay.w + reach) / float(grid)) + 1):
				if not known.has(Vector2i(gx, gz)):
					if grid == GROTTO_GRID:
						_grotto(gx, gz)
					else:
						_sinkhole(gx, gz)
					return true
	return false


## The level of a grotto's floor `along` cells in from the foot of its slope, its mouth's
## floor at `floor_y` (see _grottos).
static func _grotto_floor(floor_y: int, along: float) -> int:
	return floor_y - clampi(floori((along - GROTTO_LEVEL) * 0.5), 0, GROTTO_SINK)


## The grotto from grid square gx, gz, if it has one: [x, z of its mouth, the way in,
## the level of its floor], else empty.
func _grotto(gx: int, gz: int) -> Array:
	var key := Vector2i(gx, gz)
	if not grottos.has(key):
		grottos[key] = _find_grotto(gx, gz)
	return grottos[key]


func _find_grotto(gx: int, gz: int) -> Array:
	if settings.cave_shape < 2 or _chance(gx, gz, 50) >= GROTTO_CHANCE[settings.caves]:
		return []
	# A glance over the square (columns GROTTO_GRID / 8 apart): the dry columns with ground
	# half GROTTO_CLIMB higher beside them, two of them by chance, are looked at closer.
	var g := GROTTO_GRID / 8
	var glance := lay_out(gx * GROTTO_GRID, gz * GROTTO_GRID, 9, 9, g)
	var gh: PackedInt32Array = glance.heights
	var near := []
	for lz in range(1, 8):
		for lx in range(1, 8):
			var j := lz * 9 + lx
			if glance.water[j] >= 0 or gh[j] <= sea + 1:
				continue
			for k in [j - 10, j - 9, j - 8, j - 1, j + 1, j + 8, j + 9, j + 10]:
				if gh[k] >= gh[j] + GROTTO_CLIMB / 2:
					near.append(Vector2i(gx * GROTTO_GRID + lx * g, gz * GROTTO_GRID + lz * g))
					break
	for t in mini(2, near.size()):
		var c: Vector2i = near[_hash(gx, gz, 53 + t) % near.size()]
		var found := _grotto_near(c)
		if not found.is_empty():
			return found
	return []


## The foot of a steep slope among the columns GROTTO_REACH / 3 apart round column c (see
## _find_grotto): dry, level and dry for two steps in front, rising behind by GROTTO_CLIMB
## within GROTTO_REACH; [x, z, the way in, the foot's height], else empty.
func _grotto_near(c: Vector2i) -> Array:
	var step := GROTTO_REACH / 3
	var n := 9
	var x0 := c.x - 4 * step
	var z0 := c.y - 4 * step
	var lay := lay_out(x0, z0, n, n, step)
	var hh: PackedInt32Array = lay.heights
	var water: PackedInt32Array = lay.water
	for lz in range(3, n - 3):
		for lx in range(3, n - 3):
			var j := lz * n + lx
			var foot := hh[j]
			if water[j] >= 0 or foot <= sea + 1 or foot >= size_y - GROTTO_HEAD - GROTTO_ROOF - 2:
				continue
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					if dx == 0 and dz == 0:
						continue
					# Level in front, rising behind, dry all along.
					var front := j - dz * n - dx
					var before := front - dz * n - dx
					if water[front] >= 0 or hh[front] > foot + 1 or water[before] >= 0 or hh[before] > foot + 2:
						continue
					var ok := true
					for r in range(1, 4):
						var k := j + (dz * n + dx) * r
						ok = ok and water[k] < 0 and hh[k] >= foot + GROTTO_CLIMB * (r + 1) / 4
					if ok:
						return [x0 + lx * step + 0.5, z0 + lz * step + 0.5, Vector2(dx, dz).normalized(), foot]
	return []


## The height of the ground at cell point p, as laid out.
func _ground_at(p: Vector2) -> int:
	var lay := lay_out(floori(p.x), floori(p.y), 1, 1)
	return lay.heights[0] if lay.water[0] < 0 else -1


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
	# And from the back of a grotto's hall.
	if settings.cave_shape >= 2:
		for gz in range(floori((z0 - reach) / float(GROTTO_GRID)), floori((z0 + h + reach) / float(GROTTO_GRID)) + 1):
			for gx in range(floori((x0 - reach) / float(GROTTO_GRID)), floori((x0 + w + reach) / float(GROTTO_GRID)) + 1):
				var g := _grotto(gx, gz)
				if not g.is_empty():
					var back: Vector2 = Vector2(g[0], g[1]) + g[2] * (GROTTO_LONG * 0.6)
					var top := _grotto_floor(g[3], GROTTO_LONG * 0.6)
					found.append([back.x, back.y, g[2], top, _chance(gx, gz, 55) < DESCENT_DEEP, true])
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
		_swamp_pools(lay)
		_springs(lay)
		_cliffs(lay)
		_entrances(lay)
		_fill_pits(lay)
		_banks(lay)
		_hillsides(lay)
		_tunnels(lay)
		if settings.cave_shape >= 2:
			_grottos(lay)
			_sinkholes(lay)
		if settings.cave_shape >= 1:
			_cut_descents(lay)
	return lay


## Whether column (x, z) is in a spring's pool (springs 1): its square's spot is a spring
## (spring_rises) and the column within SPRING_SIZE of it. Drinking from it never makes one
## ill (ActionsWater.drink).
func spring_at(x: int, z: int) -> bool:
	if settings.get("springs", 0) < 1:
		return false
	var s := spring_spot(x, z)
	return x >= s.x and z >= s.y and x < s.x + SPRING_SIZE and z < s.y + SPRING_SIZE and spring_rises(s)


## Whether spring_rises has judged spot `s` already (a cheap answer now).
func spring_known(s: Vector2i) -> bool:
	return _springs_seen.has(s)


## Whether a spring rises at spot `s` (spring_spot): the window laid out round its pool holds
## its water. Remembered in this generator (a twin keeps its own).
func spring_rises(s: Vector2i) -> bool:
	if not _springs_seen.has(s):
		if _springs_seen.size() > 4096:
			_springs_seen.clear()
		var lay := lay_out(s.x - 1, s.y - 1, SPRING_SIZE + 2, SPRING_SIZE + 2)
		_springs_seen[s] = lay.water[SPRING_SIZE + 3] >= 0 and lay_out(s.x, s.y, 1, 1).water[0] < 0
	return _springs_seen[s]


## Whether column (x, z) lies within SPRING_CLEAR of a spring's pool, SPRING_CLEAR_SOUTH to its
## south (no tree nor bush grows there). What
## spring_at found for each spot is remembered in this generator (a twin keeps its own).
func spring_near(x: int, z: int) -> bool:
	if settings.get("springs", 0) < 1:
		return false
	var s := spring_spot(x, z)
	var dx := (x - s.x - (SPRING_SIZE - 1) * 0.5) / SPRING_CLEAR
	var dz := (z - s.y - (SPRING_SIZE - 1) * 0.5) / (SPRING_CLEAR_SOUTH if z > s.y else SPRING_CLEAR)
	return dx * dx + dz * dz <= 1.0 and spring_rises(s)


## spring_rises' memory: spot -> whether a spring rises there.
var _springs_seen := {}


## Columns `step` cells apart (a multiple of LATTICE), `w` by `h` of them from column x0,
## z0, each laid out as lay_out(x, z, 1, 1) lays it out alone, in one window: the slow
## noises are read on the lattice of a column alone (LATTICE cells apart, not `step`). A
## quarter of the time of a window a column (the spawn's search, seek_spawn).
func lay_out_apart(x0: int, z0: int, w: int, h: int, step: int) -> Dictionary:
	var lay := _window(x0, z0, w, h, step)
	lay.span = LATTICE
	for k in window_noises.size():
		_sample(lay, k)
	_lattice(lay)
	for lz in h:
		_layout_row(lay, lz)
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
## mountains), "grotto" (the middle of a grotto's mouth, cave shape 2), "sinkhole" (the
## middle of one, cave shape 2),
## "forest", "taiga", "desert" or "tundra"; `near` itself when there is
## none within `reach` cells. Columns are laid out on a spiral `stride` cells apart.
## For tools and tests.
func find_place(what: String, near: Vector2i, reach := 6000, stride := 16) -> Vector2i:
	if what == "grotto":
		return _near_grotto(near, reach)
	if what == "sinkhole":
		return _near_sinkhole(near, reach)
	for r in range(0, reach / stride):
		var found := find_on_ring(what, near, r, stride)
		if not found.is_empty():
			return found[0]
	return near


## One step of find_place, for a search spread over frames: [the column]
## of ring `r` round `near` (`stride` cells a step, ring 0 is `near` itself) that holds
## `what`, or [] when none does (not a grotto or a sinkhole: find_place looks for those
## on their own grids).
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


## The mouth of the grotto nearest `near` within `reach` cells, `near` when there is none.
func _near_grotto(near: Vector2i, reach: int) -> Vector2i:
	var g0 := Vector2i(floori(near.x / float(GROTTO_GRID)), floori(near.y / float(GROTTO_GRID)))
	for r in reach / GROTTO_GRID + 1:
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var g := _grotto(g0.x + dx, g0.y + dz)
				if not g.is_empty():
					return Vector2i(floori(g[0]), floori(g[1]))
	return near


## The middle of the sinkhole nearest `near` within `reach` cells, `near` when there is none.
func _near_sinkhole(near: Vector2i, reach: int) -> Vector2i:
	var g0 := Vector2i(floori(near.x / float(SINKHOLE_GRID)), floori(near.y / float(SINKHOLE_GRID)))
	for r in reach / SINKHOLE_GRID + 1:
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var g := _sinkhole(g0.x + dx, g0.y + dz)
				if not g.is_empty():
					return Vector2i(floori(g[0]), floori(g[1]))
	return near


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
			if net != null:
				return feature == RIVER and lay.flows[j] == 1.0 + RiverNet.ARM and lay.coast[j] < 30.0 and lay.coast[j] > 10.0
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
