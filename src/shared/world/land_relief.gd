extends "res://src/shared/world/land_base.gd"
## The land's layout, part 2 (see land_layout.gd): the window of columns and its noises
## sampled on the lattice, and the relief of a column (plains, mountains, ranges, mesas).


# --- Laying out columns ----------------------------------------------------------


## A window of columns to lay out: `w` by `h` columns `step` cells apart from column
## x0, z0. Its noises are sampled by _sample and _lattice, its rows laid out by
## _layout_row into one entry per column (j = lz * w + lx): height, water (the top
## water cell, -1 for none), top, flags, biome, relief kind, what water it is and
## whether a river drops there (1 rapids, 2 a waterfall), and by _entrances and
## _tunnels the floor of a cave mouth's gallery and the depth of its pit, by _descents
## the floor of a descent into the caves plus one (0 for none) and the top of the
## rubble round it in the halls it passes plus one, by _grottos the floor of a grotto
## plus one (0 for none) and the top of its vault; `climb` is how many levels a river
## there would have climbed up a mountain (see _river_level).
func _window(x0: int, z0: int, w: int, h: int, step := 1) -> Dictionary:
	var count := w * h
	var lay := {"x0": x0, "z0": z0, "w": w, "h": h, "step": step, "grids": []}
	for k: String in ["heights", "water"]:
		var a := PackedInt32Array()
		a.resize(count)
		lay[k] = a
	lay.water.fill(-1)
	for k: String in ["tops", "flags", "biome", "frost", "kind", "feature", "falls", "adit", "pit", "cut", "descent", "pile", "grotto", "vault", "island"]:
		var a := PackedByteArray()
		a.resize(count)
		lay[k] = a
	for k: String in ["land", "coast", "river", "side", "seaward", "lake", "climb", "flows"]:
		var a := PackedFloat32Array()
		a.resize(count)
		lay[k] = a
	_shored = settings.get("shores", 0) >= 1
	_ranged = settings.relief >= 1
	_mounts = mountains_from[settings.mountains]
	return lay


## What _relief asks of the settings at every column, read once a window.
var _shored := false
var _ranged := false
var _mounts := 0.0


## Samples window noise `k` over the window (bytes, see _byte).
func _sample(lay: Dictionary, k: int) -> void:
	var n: FastNoiseLite = window_noises[k]
	var step: int = lay.step
	var f := n.frequency
	# A grid of one sample every `step` cells: the noise runs `step` times faster.
	n.frequency = f * step
	n.offset = Vector3(lay.x0 / float(step), lay.z0 / float(step), 0.0)
	var warped := n.domain_warp_enabled
	if warped:
		n.domain_warp_frequency *= step
		n.domain_warp_amplitude /= step
	lay.grids.append(n.get_image(lay.w, lay.h, false, false, false).get_data())
	if warped:
		n.domain_warp_frequency /= step
		n.domain_warp_amplitude *= step
	n.frequency = f
	n.offset = Vector3.ZERO


## The slow noises of the window on a lattice of points LATTICE cells apart (all over
## the world, so windows agree), which _lattice_row interpolates with their slopes row
## by row: the continent noise and how far a column is from the coast (cells, less than
## zero at sea), how far it is from the middle of a river (and on which side: `side`
## is the same distance with a sign), and how far inside a lake (less than zero
## outside).
func _lattice(lay: Dictionary) -> void:
	var step: int = lay.step
	var x0: int = lay.x0
	var z0: int = lay.z0
	# A window of columns apart (lay_out_apart) keeps the lattice of a column alone.
	var span: int = lay.get("span", maxi(LATTICE, step))
	var gx0 := floori(x0 / float(span)) - 1
	var gz0 := floori(z0 / float(span)) - 1
	var gw := floori((x0 + (lay.w - 1) * step) / float(span)) + 3 - gx0
	var gh := floori((z0 + (lay.h - 1) * step) / float(span)) + 3 - gz0
	lay.lattice = [_grid(n_land, gx0, gz0, gw, gh, span), _grid(n_river, gx0, gz0, gw, gh, span) if net == null else PackedFloat32Array(),
		_grid(n_lake, gx0, gz0, gw, gh, span), gx0, gz0, gw, gh, span, {}]


## Row `r` of the lattice grid `g` read at each column of a window (`w` of them from column x0, `step` apart): [its value, its
## slopes east and south], as _slope reads them before it goes down between two such rows. Kept for the rows of
## columns between them (the last of `lay.lattice`).
static func _lattice_line(g: PackedFloat32Array, gx0: int, gw: int, r: int, x0: int, w: int, step: int, span: int) -> Array:
	var v := PackedFloat64Array()
	var sx := PackedFloat64Array()
	var sz := PackedFloat64Array()
	v.resize(w)
	sx.resize(w)
	sz.resize(w)
	for lx in w:
		var fx := (x0 + lx * step) / float(span) - gx0
		var ix := clampi(floori(fx), 1, gw - 3)
		var tx := fx - ix
		var j := r * gw + ix
		var a := g[j]
		var b := g[j + 1]
		v[lx] = lerpf(a, b, tx)
		sx[lx] = lerpf(b - g[j - 1], g[j + 2] - a, tx)
		sz[lx] = lerpf(g[j + gw] - g[j - gw], g[j + gw + 1] - g[j - gw + 1], tx)
	return [v, sx, sz]


## The lines (_lattice_line) of lattice rows iz and iz + 1 of grid `k` of `g` (lay.lattice), one after the other.
static func _lattice_lines(g: Array, k: int, iz: int, lay: Dictionary) -> Array:
	var kept: Dictionary = g[8]
	var out := []
	for r in [iz, iz + 1]:
		var key: int = r * 3 + k
		if not kept.has(key):
			kept[key] = _lattice_line(g[k], g[3], g[5], r, lay.x0, lay.w, lay.step, g[7])
		out.append_array(kept[key])
	return out


## The slow noises of row `lz` of a window, interpolated from the lattice: the land and
## the distances to the coast, to the middle of a river and to a lake shore; of its
## columns `from` to `to` (exclusive, -1 the row's end) only.
func _lattice_row(lay: Dictionary, lz: int, from := 0, to := -1) -> void:
	var g: Array = lay.lattice
	var land: PackedFloat32Array = g[0]
	var river: PackedFloat32Array = g[1]
	var lake: PackedFloat32Array = g[2]
	var gx0: int = g[3]
	var gw: int = g[5]
	var gh: int = g[6]
	var span: int = g[7]
	var step: int = lay.step
	var x0: int = lay.x0
	var w: int = lay.w
	var out_land: PackedFloat32Array = lay.land
	var out_coast: PackedFloat32Array = lay.coast
	var out_river: PackedFloat32Array = lay.river
	var out_side: PackedFloat32Array = lay.side
	var out_seaward: PackedFloat32Array = lay.seaward
	var out_lake: PackedFloat32Array = lay.lake
	var lake_from: float = lakes_from[settings.rivers]
	var z: int = lay.z0 + lz * step
	var gz0: int = g[4]
	var far_islands: bool = settings.get("islands", 0) >= 1
	var out_isle: PackedByteArray = lay.island
	# The shape noise, where the window has it sampled (not in Currents' bare lattice rows).
	var shapes: PackedByteArray = lay.grids[3] if lay.grids.size() > 3 else PackedByteArray()
	var fz := z / float(span) - gz0
	var iz := clampi(floori(fz), 1, gh - 3)
	var tz := fz - iz
	# A window reads the lattice's rows along once and goes down between them (_lattice_lines), the same to the bit as the
	# few columns of a narrow one, a _slope each.
	var along := w >= 4
	var la := _lattice_lines(g, 0, iz, lay) if along else []
	var ra := _lattice_lines(g, 1, iz, lay) if along and net == null else []
	var ka := _lattice_lines(g, 2, iz, lay) if along else []
	var two := 2.0 * span
	var l0: PackedFloat64Array = la[0] if along else PackedFloat64Array()
	var l1: PackedFloat64Array = la[1] if along else l0
	var l2: PackedFloat64Array = la[2] if along else l0
	var l3: PackedFloat64Array = la[3] if along else l0
	var l4: PackedFloat64Array = la[4] if along else l0
	var l5: PackedFloat64Array = la[5] if along else l0
	var k0: PackedFloat64Array = ka[0] if along else l0
	var k1: PackedFloat64Array = ka[1] if along else l0
	var k2: PackedFloat64Array = ka[2] if along else l0
	var k3: PackedFloat64Array = ka[3] if along else l0
	var k4: PackedFloat64Array = ka[4] if along else l0
	var k5: PackedFloat64Array = ka[5] if along else l0
	for lx in range(from, w if to < 0 else to):
		var x := x0 + lx * step
		var j := lz * w + lx
		var ix := 0
		var tx := 0.0
		var cs: Vector3
		var ks: Vector3
		if along:
			cs = Vector3(lerpf(l1[lx], l4[lx], tz) / two, lerpf(l2[lx], l5[lx], tz) / two, lerpf(l0[lx], l3[lx], tz))
			ks = Vector3(lerpf(k1[lx], k4[lx], tz) / two, lerpf(k2[lx], k5[lx], tz) / two, lerpf(k0[lx], k3[lx], tz))
		else:
			var fx := x / float(span) - gx0
			ix = clampi(floori(fx), 1, gw - 3)
			tx = fx - ix
			cs = _slope(land, gw, ix, iz, tx, tz, span)
			ks = _slope(lake, gw, ix, iz, tx, tz, span)
		var steepness := Vector2(cs.x, cs.y).length()
		out_land[j] = cs.z
		out_coast[j] = (cs.z - coast_level) / maxf(steepness, 1e-6)
		if net != null:
			# The net tells of the rivers (_water_row).
			out_river[j] = 1e6
			out_side[j] = 1e6
		else:
			var rs := Vector3(lerpf(ra[1][lx], ra[4][lx], tz) / two, lerpf(ra[2][lx], ra[5][lx], tz) / two, lerpf(ra[0][lx], ra[3][lx], tz)) \
				if along else _slope(river, gw, ix, iz, tx, tz, span)
			var r := Vector2(rs.z, Vector2(rs.x, rs.y).length())
			# How straight a river here runs towards the coast: its noise slopes across
			# the land noise's (only wanted near the coast, see delta_reach).
			if out_coast[j] > 0.0 and out_coast[j] < delta_reach:
				out_seaward[j] = absf(cs.x * rs.y - cs.y * rs.x) / maxf(steepness * r.y, 1e-12)
			out_river[j] = absf(r.x) / maxf(r.y, 1e-6)
			# Where the noise is nearly flat its distances mean little: a delta's arms
			# would ring round the spot (see _layout_row).
			out_side[j] = r.x / r.y if r.y > delta_slope else 1e6
		out_lake[j] = (ks.z - lake_from) / maxf(Vector2(ks.x, ks.y).length(), 1e-6)
		if far_islands and out_coast[j] < -ISLAND_OFFSHORE * 0.3:
			# A far island: its own coast, with no river nor lake on it.
			var shore := _island_at(x, z)
			if shore.x > out_coast[j]:
				out_coast[j] = shore.x
				if shore.x > -8.0:
					out_river[j] = 1e6
					out_side[j] = 1e6
					out_lake[j] = -1e6
				if shore.x > 0.0:
					# The way in wobbles with the shape noise, so the rock's edges and levels wind.
					var inward := shore.y + ((shapes[j] - 128) / 128.0 * ISLAND_ROCK_WOBBLE if not shapes.is_empty() else 0.0)
					out_isle[j] = ISLE_LAND + clampi(int(inward * 100.0), 0, 100)
				elif shore.x > -ISLAND_REEF * ISLAND_STEEP:
					out_isle[j] = ISLE_REEF


## How far column x, z lies inside the nearest far island of its grid square (ISLAND_GRID), in
## cells times ISLAND_STEEP, as the coast's distance is (less than zero outside; -INF with no
## island near), and how far in from its shore as a share of the way to its middle (y). A square holds a group of one to ISLAND_MOST islands, wholly inside it, so a
## column asks only its own.
func _island_at(x: int, z: int) -> Vector2:
	var g := Vector2i(floori(x / float(ISLAND_GRID)), floori(z / float(ISLAND_GRID)))
	var group: Array = islands.get(g, [null])
	if group.size() == 1 and group[0] == null:
		group = _find_islands(g)
		islands[g] = group
	var best := Vector2(-INF, 0.0)
	for c: PackedFloat32Array in group:
		var reach := c[2]
		# Stretched along its own axis (c[5], c[6]) by c[7].
		var u := (x - c[0]) * c[5] + (z - c[1]) * c[6]
		var v := ((z - c[1]) * c[5] - (x - c[0]) * c[6]) * c[7]
		var d := sqrt(u * u + v * v)
		if d > reach * (1.0 + ISLAND_WOBBLE) + ISLAND_FADE:
			continue
		var a := atan2(v, u)
		# A ragged outline: two waves round it, of 2..3 and 4..6 bays.
		var wave := c[8] * sin(c[9] * a + c[3]) + (1.0 - c[8]) * sin(c[10] * a + c[4])
		var r := reach * (1.0 + ISLAND_WOBBLE * wave)
		if (r - d) * ISLAND_STEEP > best.x:
			best = Vector2((r - d) * ISLAND_STEEP, 1.0 - d / r)
	return best


## The far islands of grid square g (see _island_at), each [x, z, reach, phase 1, phase 2, axis x,
## axis z, stretch, share of wave 1, bays of wave 1, bays of wave 2]: a group of one to
## ISLAND_MOST round a middle with no land within ISLAND_OFFSHORE cells beyond the group's spread
## (the continent noise looked at on ISLAND_RINGS rings round it), or none.
func _find_islands(g: Vector2i) -> Array:
	if _chance(g.x, g.y, 61) >= ISLAND_CHANCE:
		return []
	var count := 1 + int(_chance(g.x, g.y, 72) * ISLAND_MOST)
	var spread := 0.0 if count == 1 else ISLAND_SPREAD
	var margin := ISLAND_REACH[1] * (1.0 + ISLAND_WOBBLE) + ISLAND_FADE + spread + 4.0
	var free := ISLAND_GRID - 2.0 * margin
	var cx := g.x * ISLAND_GRID + margin + _chance(g.x, g.y, 63) * free
	var cz := g.y * ISLAND_GRID + margin + _chance(g.x, g.y, 64) * free
	# Only far out to sea: the continent noise under the coast's level all round the middle, out
	# to ISLAND_OFFSHORE cells beyond the group's spread.
	n_land.offset = Vector3.ZERO
	var most := ISLAND_OFFSHORE + spread
	for ring in range(0, ISLAND_RINGS + 1):
		var rad := most * ring / ISLAND_RINGS
		var dirs := 1 if ring == 0 else 8 + ring * 4
		for k in dirs:
			var a := TAU * k / dirs
			if n_land.get_noise_2d(cx + cos(a) * rad, cz + sin(a) * rad) >= coast_level:
				return []
	var out := []
	# The islands of a group stand round the middle, a third of a turn or so apart.
	var turn0 := _chance(g.x, g.y, 73) * TAU
	for k in count:
		var s := 80 + k * 12
		var small := 1.0 if count == 1 else ISLAND_GROUP_SIZE
		var reach := lerpf(ISLAND_REACH[0], ISLAND_REACH[1], _chance(g.x, g.y, s)) * small
		var turn := turn0 + k * TAU / count + (_chance(g.x, g.y, s + 1) - 0.5) * 1.2
		var far := spread * lerpf(0.6, 1.0, _chance(g.x, g.y, s + 2))
		var axis := _chance(g.x, g.y, s + 3) * PI
		out.append(PackedFloat32Array([cx + cos(turn) * far, cz + sin(turn) * far, reach, _chance(g.x, g.y, s + 4) * TAU,
			_chance(g.x, g.y, s + 5) * TAU, cos(axis), sin(axis), lerpf(1.0, ISLAND_STRETCH, _chance(g.x, g.y, s + 6)),
			lerpf(0.3, 0.8, _chance(g.x, g.y, s + 7)), 2.0 + floorf(_chance(g.x, g.y, s + 8) * 2.0),
			4.0 + floorf(_chance(g.x, g.y, s + 9) * 3.0)]))
	return out


## Values of a noise at the lattice points gx0.., gz0.. (gw by gh), `span` cells apart.
static func _grid(n: FastNoiseLite, gx0: int, gz0: int, gw: int, gh: int, span: int) -> PackedFloat32Array:
	n.offset = Vector3.ZERO
	var out := PackedFloat32Array()
	out.resize(gw * gh)
	for j in gh:
		for i in gw:
			out[j * gw + i] = n.get_noise_2d((gx0 + i) * span, (gz0 + j) * span)
	return out


## The value of a lattice grid at (ix + tx, iz + tz) and the length of its slope per
## cell, both interpolated between the four points around.
static func _smooth(g: PackedFloat32Array, gw: int, ix: int, iz: int, tx: float, tz: float, span: int) -> Vector2:
	var s := _slope(g, gw, ix, iz, tx, tz, span)
	return Vector2(s.z, Vector2(s.x, s.y).length())


## The slope per cell of a lattice grid at (ix + tx, iz + tz) (x, y) and its value (z),
## all interpolated between the four points around.
static func _slope(g: PackedFloat32Array, gw: int, ix: int, iz: int, tx: float, tz: float, span: int) -> Vector3:
	var j := iz * gw + ix
	var v00 := g[j]
	var v10 := g[j + 1]
	var v01 := g[j + gw]
	var v11 := g[j + gw + 1]
	var v := lerpf(lerpf(v00, v10, tx), lerpf(v01, v11, tx), tz)
	# Slopes at the four points from their neighbours, interpolated the same way.
	var sx := lerpf(lerpf(g[j + 1] - g[j - 1], g[j + 2] - g[j], tx),
		lerpf(g[j + gw + 1] - g[j + gw - 1], g[j + gw + 2] - g[j + gw], tx), tz)
	var sz := lerpf(lerpf(g[j + gw] - g[j - gw], g[j + gw + 1] - g[j - gw + 1], tx),
		lerpf(g[j + 2 * gw] - g[j], g[j + 2 * gw + 1] - g[j + 1], tx), tz)
	return Vector3(sx / (2.0 * span), sz / (2.0 * span), v)


## The smooth rise of a mountain at column x, z (see _relief).
func rise_at(x: int, z: int) -> float:
	var lay := _window(x, z, 1, 1)
	for k in window_noises.size():
		_sample(lay, k)
	_lattice(lay)
	_lattice_row(lay, 0)
	var g: Array = lay.grids
	var temp: PackedByteArray = g[12]
	if zone_grid >= 0:
		temp = _zoned(g[zone_grid], temp, 0, 1)
	if settings.relief < 1:
		return _relief(lay.coast[0], g[0][0], g[1][0], g[2][0], g[3][0], g[4][0], g[5][0], g[17][0], g[18][0])[2]
	return _relief(lay.coast[0], g[0][0], g[1][0], g[2][0], g[3][0], g[4][0], g[5][0], g[17][0], g[18][0],
		g[19][0], g[20][0], g[21][0], temp[0], g[13][0])[2]


## The river noise at column x, z: its slope per cell east and south (x, y) and its value (z). A river's middle is where it
## is zero, told so also where it is too flat for the `side` of the layout (delta_slope).
func river_slope(x: int, z: int) -> Vector3:
	var gx := floori(x / float(LATTICE))
	var gz := floori(z / float(LATTICE))
	return _slope(_grid(n_river, gx - 1, gz - 1, 4, 4, LATTICE), 4, 1, 1, x / float(LATTICE) - gx, z / float(LATTICE) - gz, LATTICE)


## Base height of the land at a column: the ocean floor deepening away from the coast,
## low coasts rising inland into plains of low hills, mountains, the terraces of a
## plateau and the raised rim of a cliff coast. A mountain rises from a gentle foot,
## steeper towards the top, with ridges along the zero lines of a noise; how high it
## gets is a slow noise of its own, so some reach nearly the top of the world and
## others stay low hills. Returns [height, kind, rise, mountain]: `rise` is the smooth
## part of a mountain's height, which the rivers climb (see _river_level), `mountain`
## how far up the mountain the column is (0 at its foot, 1 at the top); `coast` is the
## distance from the coast in cells.
func _relief(coast: float, hills: int, ridges: int, mount: int, shape: int, cliff: int, plateau: int, roll: int,
		peak: int, rng := 128, gorge := 128, crag := 128, warm := 128, wet := 128) -> Array:
	# A ragged coast: the distance wobbles with a faster noise.
	coast += (shape - 128) / 128.0 * 6.0
	var h := hills / 255.0
	# Where the cliff noise is low the coast is a flat beach: the land stays a level
	# above the sea for a band of flat_beach cells, and the sea floor slopes gently.
	var cl := cliff / 127.5 - 1.0
	var flat := 1.0 - smoothstep(-0.3, -0.05, cl)
	var level_shores := _shored
	var inland := clampf((coast - flat_beach * flat) / 64.0, 0.0, 1.0)
	# The hills grow in further from the coast than the land rises, and only where
	# the rolling noise is high: elsewhere the plains lie nearly level.
	var rolling := 0.2 + 0.8 * smoothstep(-0.05, 0.4, roll / 127.5 - 1.0)
	var land := sea + 1.0 + inland * (1.0 + h * 7.0 * inland * rolling)
	if level_shores:
		# The low land by the coast lies level with the sea (see shore_low).
		land = maxf(sea, land - shore_low * (1.0 - smoothstep(shore_fade_from, shore_fade_to, coast)))
	# Off a beach the water stays shallow for a few cells, then deepens slowly.
	var shallows := shallows_wide if level_shores else 6.0
	var floor_h := lerpf(sea - 2.0 - minf(5.0, -coast / 8.0), sea - 1.0 - minf(6.0, maxf(0.0, -coast - shallows) / 12.0), flat)
	var kind := PLAIN
	var mask := smoothstep(-6.0, 6.0, coast)
	# Cliff coasts: the land keeps its height right up to the water and drops into
	# the sea in one sheer wall.
	var cliffy := smoothstep(0.35, 0.6, cl)
	if cliffy > 0.5 and coast < 48.0:
		mask = 1.0 if coast > 0.0 else 0.0
		land = maxf(land, sea + 4.0 + h * 3.0)
		kind = CLIFFS
	# Mountains inland where the mountain noise is high.
	if _ranged:
		return _ranges_and_mesas(land, floor_h, mask, kind, coast, h, mount, plateau, peak, rng, gorge, crag,
			warm, wet)
	var from := _mounts
	var mountain := smoothstep(from, from + 0.55, mount / 127.5 - 1.0) * smoothstep(24.0, 140.0, coast)
	var rise := 0.0
	if mountain > 0.0:
		var ridge := 1.0 - absf(ridges / 127.5 - 1.0)
		var tall := 0.4 + 0.6 * smoothstep(-0.3, 0.3, peak / 127.5 - 1.0)
		# About the mountain to the power 1.8: a gentle foot, steeper higher up.
		rise = mount_rise * tall * mountain * mountain * (1.2 - 0.2 * mountain)
		land += rise + mountain * tall * (ridge_rise * ridge * ridge + h * 3.0)
		if mountain > 0.15:
			kind = MOUNTAIN
	# Plateaus rise in terraces four cells apart, with sheer edges.
	var plat := plateau / 127.5 - 1.0
	if plat > 0.42 and coast > 64.0 and mountain < 0.3:
		land = sea + 6.0 + 4.0 * floorf(h * 3.0 + smoothstep(0.42, 0.7, plat) * 2.0)
		kind = HIGHLAND
	var height := clampi(int(round(lerpf(floor_h, land, mask))), 2, size_y - 4)
	if height < sea:
		kind = SEA_FLOOR
	return [height, kind, rise, mountain, 0]


## The relief of worlds made with the relief setting 1 (see _relief): in the cool and
## wet lands long ranges with sharp crests, crags on them and gorges cut across, low
## ranges where the plateaus were and stone tors at their feet; in the hot and dry
## lands mesas in tiers of uneven height with ragged edges, buttes beyond them and
## canyons through them in steps, their walls banded (STRATA). Over a band of climate
## between the two the heights blend. Returns [height, kind, rise, mountain, cut], `cut`
## what _layout_row lays on top: GORGE, CANYON_FLOOR, MESA or TOR, else 0.
func _ranges_and_mesas(land: float, floor_h: float, mask: float, kind: int, coast: float, h: float, mount: int,
		plateau: int, peak: int, rng: int, gorge: int, crag: int, warm: int, wet: int) -> Array:
	var from := _mounts
	var m := mount / 127.5 - 1.0
	var plat := plateau / 127.5 - 1.0
	if m <= from - 0.35 and plat <= -0.1:
		# Most of the land: no range, mesa, butte nor tor can rise here.
		var plain := clampi(int(round(lerpf(floor_h, land, mask))), 2, size_y - 4)
		return [plain, SEA_FLOOR if plain < sea else kind, 0.0, 0.0, 0]
	var c := crag / 127.5 - 1.0
	# How far into the gorge or canyon line a column is, in hundredths of the noise.
	var g := absf(gorge / 127.5 - 1.0) * 100.0
	var dry := smoothstep(-dry_blend, dry_blend, warm - dry_warm) * smoothstep(-dry_blend, dry_blend, dry_wet - wet)
	var out := [land, kind, 0.0, 0.0, 0]
	var ranges := []
	var mesas := []
	if dry < 1.0:
		ranges = _ranges(land, kind, coast, h, m, c, plat, g, peak, rng, from)
		out = ranges
	if dry > 0.0:
		mesas = _mesas(land, kind, coast, h, m, c, plat, g, from)
		out = mesas
		if dry < 1.0:
			# Between the two the heights blend; the shape of the nearer one stays.
			out = (ranges if dry < 0.5 else mesas).duplicate()
			out[0] = lerpf(ranges[0], mesas[0], dry)
			if dry < 0.5:
				out[2] = ranges[2] * (1.0 - dry * 2.0)
	var height := clampi(int(round(lerpf(floor_h, out[0], mask))), 2, size_y - 4)
	out[0] = height
	if height < sea:
		out[1] = SEA_FLOOR
		out[4] = 0
	return out


## Ranges (see _ranges_and_mesas): [land, kind, rise, mountain, cut].
func _ranges(land: float, kind: int, coast: float, h: float, m: float, c: float, plat: float, g: float, peak: int,
		rng: int, from: float) -> Array:
	var rise := 0.0
	var mountain := 0.0
	var cut := 0
	# The ranges stretch wider than the old mountains; the ridged noise draws their
	# crests, the valleys between them stay low.
	var area := smoothstep(from - 0.35, from + 0.25, m) * smoothstep(24.0, 120.0, coast)
	# 1 on the zero line of the range noise, the crest: a broad shoulder and a sharp top.
	var near := 1.0 - absf(rng / 127.5 - 1.0)
	var near2 := near * near
	var crest := 0.5 * near2 + 0.5 * near2 * near2 * near2
	if area > 0.0:
		var tall := 0.45 + 0.55 * smoothstep(-0.3, 0.3, peak / 127.5 - 1.0)
		rise = (range_foot + range_rise * crest * tall) * area
		land += rise + (c * crag_rise * crest + h * 2.0) * area
		mountain = clampf(area * (0.3 + crest), 0.0, 1.0)
		if area > 0.25 and land > sea + 5.0:
			kind = MOUNTAIN
		# A gorge: a narrow cut along the zero line of its noise, down near the foot of
		# the range, the wall on the noise's low side sheer, the other rising in
		# terraces of a level (gorge_terraces) to the mountain's side; it grows
		# shallow towards the range's foot (gorge_fade), so its ends are slopes too.
		if area > 0.35 and g < gorge_reach and land > sea + 8.0:
			var across := _across(n_gorge, _col.x, _col.y)
			if across > -gorge_floor:
				var bottom := sea + 3.0 + area * 3.0 + maxf(0.0, across - gorge_floor) * gorge_terraces
				var deep := minf(minf(land - bottom, (area - 0.35) * gorge_fade), land - sea - 8.0)
				if deep > 0.0:
					land -= deep
					if across < gorge_floor:
						cut = GORGE
	# Where the plateaus were: low ranges of the same crests.
	var low := smoothstep(0.3, 0.6, plat) * smoothstep(48.0, 120.0, coast)
	if low > 0.0 and kind != MOUNTAIN:
		land += low * (3.0 + low_range_rise * crest + c * 2.0 * crest)
		if low > 0.5 and land > sea + 8.0:
			kind = MOUNTAIN
			mountain = maxf(mountain, low * 0.5)
	# Stone tors here and there at the feet of the ranges.
	if kind == PLAIN and cut == 0 and area + low > 0.05 and c > tor_from and coast > 32.0:
		land += 3.0 + (c - tor_from) * 40.0
		cut = TOR
	return [land, kind, rise * 0.5, mountain if kind == MOUNTAIN else 0.0, cut]


## Mesas (see _ranges_and_mesas): [land, kind, rise, mountain, cut].
func _mesas(land: float, kind: int, coast: float, h: float, m: float, c: float, plat: float, g: float,
		from: float) -> Array:
	var cut := 0
	# Mesas rise where the plateaus and where the mountains would; ragged at the edges.
	var near_plateau := plat + c * 0.12 - mesa_from
	var p := maxf(near_plateau, smoothstep(from - 0.1, from + 0.5, m) * 0.6 - 0.05)
	var smooth: bool = settings.get("smooth", 0) >= 1
	if smooth and p > 0.0 and g >= canyon_step and g < canyon_step * CANYON_LOOK and absf(_across(n_gorge, _col.x, _col.y)) < CANYON_HALF:
		# Smooth 1: a canyon's floor is never a slit a column or two wide.
		g = 0.0
	var tier := _mesa_tier(p, h, g)
	if coast > 48.0 and p > -mesa_hollow_from:
		# A hollow walled round by a higher tier (or the lowland in one ringed by
		# mesas) is a pit with sheer walls: it rises to the lowest tier round it.
		var wall := _mesa_wall(tier, from) if tier != -1 else tier
		if wall > tier:
			tier = wall
			p = maxf(p, 0.001)
	if p > 0.0 and coast > 48.0:
		if tier < 0:
			land = sea + 2.0
			cut = CANYON_FLOOR
		else:
			land = sea + 2.0 + mesa_levels[tier]
			cut = MESA
		kind = HIGHLAND
	elif near_plateau > -0.16 and coast > 48.0 and (_butte(near_plateau, p) if smooth else c) > butte_from:
		if smooth:
			c = _butte(near_plateau, p)
		# A butte: a lone pillar beyond the mesas.
		land = sea + 2.0 + mesa_levels[1 if c > butte_from + 0.12 else 0]
		kind = HIGHLAND
		cut = MESA
	return [land, kind, 0.0, 0.0, cut]


## Smooth 1: the noise a butte stands by (see _mesas), the crags' stretched, so it is a hill of
## rock ten columns wide, not a post; lower towards the edges of the band buttes stand in (the
## plateau `near` over -0.16, `p` under 0), where the band would cut it (BUTTE_EDGE).
func _butte(near: float, p: float) -> float:
	return n_crag.get_noise_2d(_col.x * BUTTE_STRETCH, _col.y * BUTTE_STRETCH) \
		- maxf(0.0, BUTTE_EDGE - minf(near + 0.16, -p)) * BUTTE_THIN


## The tier of a mesa (see _mesas) where the plateau is `p` (none, -2, at 0 or less),
## the hills `h` and the gorge noise `g` (in hundredths): -1 on a canyon's floor.
func _mesa_tier(p: float, h: float, g: float) -> int:
	if p <= 0.0:
		return -2
	var tier := clampi(int((smoothstep(0.0, 0.57, p) + (h - 0.5) * 0.35) * mesa_levels.size()), 0,
		mesa_levels.size() - 1)
	# A canyon through the mesas: a floor of sand a few cells wide, walls in steps
	# down from the tier the mesa stands at.
	if g < canyon_step * mesa_levels.size():
		tier = mini(tier, int(g / canyon_step) - 1)
	return maxi(tier, -1)


## The lowest tier of the walls round the column being laid out (`_col`), whose tier is
## `tier`, when a higher tier stands every way within mesa_hollow cells of it, else
## `tier`: eight rays go out from it, two cells a step, until they come to another tier
## (a canyon's floor is a way out: it is narrow, and a ray may step over it).
func _mesa_wall(tier: int, from: float) -> int:
	var wall := mesa_levels.size()
	var hx := _col.x >> 1
	var hz := _col.y >> 1
	for d: Vector2i in WorldData.AROUND:
		var met := tier
		var r := 1
		while r <= mesa_hollow >> 1 and met == tier:
			var key := Vector2i(hx + d.x * r, hz + d.y * r)
			met = mesa_tiers.get(key, -3)
			if met == -3:
				met = _mesa_tier_at(key.x, key.y, from)
			r += 1
		# A canyon's floor runs on a long way: a way out.
		if met <= tier or met == -1:
			return tier
		wall = mini(wall, met)
	return wall


## The tier of a mesa (see _mesa_tier) at column 2·hx, 2·hz, from the noises
## themselves, kept in `mesa_tiers`.
func _mesa_tier_at(hx: int, hz: int, from: float) -> int:
	var key := Vector2i(hx, hz)
	var got: int = mesa_tiers.get(key, -3)
	if got != -3:
		return got
	if mesa_tiers.size() >= MESA_TIERS_KEPT:
		mesa_tiers.clear()
	var x := hx * 2
	var z := hz * 2
	var m := n_mount.get_noise_2d(x, z)
	var plat := n_plateau.get_noise_2d(x, z)
	var c := n_crag.get_noise_2d(x, z)
	var p := maxf(plat + c * 0.12 - mesa_from, smoothstep(from - 0.1, from + 0.5, m) * 0.6 - 0.05)
	got = _mesa_tier(p, n_hills.get_noise_2d(x, z) * 0.5 + 0.5, absf(n_gorge.get_noise_2d(x, z)) * 100.0)
	mesa_tiers[key] = got
	return got


## The warmth bytes of climate 1 for the `count` entries from `from` (a row of the
## window; the rest stay `local`): the zone's warmth `zone`, stirred by zone_spread of
## the local warmth `local`.
func _zoned(zone: PackedByteArray, local: PackedByteArray, from: int, count: int) -> PackedByteArray:
	var out := local.duplicate()
	for j in range(from, from + count):
		var v := (zone[j] - 128) * (1.0 - zone_spread) + (local[j] - 128) * zone_spread
		out[j] = clampi(roundi(128 + v), 0, 255)
	return out


## How many levels above the sea a river runs where it has climbed `climb` levels up a
## mountain: in steps of FALL_STEP, each first a rapid of one level and then a
## waterfall of the rest.
func _river_level(climb: float) -> int:
	var steps := climb / FALL_STEP
	var at := steps - floorf(steps)
	return FALL_STEP * int(steps) + (1 if at > rapid_at else 0)


## How far column x, z lies from the zero line of noise `n`, in cells, less than zero
## on its low side: the noise over the length of its slope.
static func _across(n: FastNoiseLite, x: int, z: int) -> float:
	var v := n.get_noise_2d(x, z)
	var slope := Vector2(n.get_noise_2d(x + 1, z) - n.get_noise_2d(x - 1, z),
		n.get_noise_2d(x, z + 1) - n.get_noise_2d(x, z - 1)).length() * 0.5
	return v / maxf(slope, 1e-6)
