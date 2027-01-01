extends "res://src/shared/world/land_relief.gd"
## The land's layout, part 3 (see land_layout.gd): a row's heights and water (the sea, lakes,
## rivers stepping down, canyons, volcano cones).


## The relief of each column of row `lz` with the sea, the lakes, the rivers (their
## rapids and falls) and the deltas cut in: its height, water, top, kind, feature and
## cut, and in its flags only whether it is sheer (SHEER_TOP), for _cover_row to go on
## from. `temp` is the row's warmth (zoned with climate 1). Only columns `from` to `to`
## (exclusive, -1 the row's end).
func _water_row(lay: Dictionary, lz: int, temp: PackedByteArray, from := 0, to := -1) -> void:
	var grids: Array = lay.grids
	var hills: PackedByteArray = grids[0]
	var ridges: PackedByteArray = grids[1]
	var mount: PackedByteArray = grids[2]
	var shape: PackedByteArray = grids[3]
	var cliff: PackedByteArray = grids[4]
	var plateau: PackedByteArray = grids[5]
	var steep: PackedByteArray = grids[6]
	var moist: PackedByteArray = grids[13]
	var flow: PackedByteArray = grids[15]
	var roll: PackedByteArray = grids[17]
	var peak: PackedByteArray = grids[18]
	var old_relief: bool = settings.relief < 1
	var ranges: PackedByteArray = grids[19] if not old_relief else PackedByteArray()
	var gorges: PackedByteArray = grids[20] if not old_relief else PackedByteArray()
	var crags: PackedByteArray = grids[21] if not old_relief else PackedByteArray()
	var coast: PackedFloat32Array = lay.coast
	var river: PackedFloat32Array = lay.river
	var climbs: PackedFloat32Array = lay.climb
	var lake: PackedFloat32Array = lay.lake
	var side: PackedFloat32Array = lay.side
	var carries: PackedFloat32Array = lay.flows
	var still := false
	var seaward: PackedFloat32Array = lay.seaward
	var heights: PackedInt32Array = lay.heights
	var water: PackedInt32Array = lay.water
	var tops: PackedByteArray = lay.tops
	var flags: PackedByteArray = lay.flags
	var kinds: PackedByteArray = lay.kind
	var features: PackedByteArray = lay.feature
	var cuts: PackedByteArray = lay.cut
	var falls: PackedByteArray = lay.falls
	var w: int = lay.w
	var steep_t := _byte(0.4)
	var river_from: float = rivers_from[settings.rivers]
	var wide: bool = settings.get("landscape", 0) >= 1
	var mouth_reach := river_mouth_wide if wide else river_mouth
	var level_shores: bool = settings.get("shores", 0) >= 1
	# Banks 1: a river keeps a band of shallows by its banks, its banks lie at its water's
	# level and its valley rises a level every bank_run columns (see bank_shallow).
	var gentle: bool = settings.get("banks", 0) >= 1
	var isles: PackedByteArray = lay.island
	var x0: int = lay.x0
	var step: int = lay.step
	var z0: int = lay.z0 + lz * step
	var cones_on := volcano_grid >= 0 and Biomes.VOLCANIC >= 0
	if cones_on and (w - 1) * step < CONE_GRID and is_inf(_cone_at(x0, z0).x) and is_inf(_cone_at(x0 + (w - 1) * step, z0).x):
		# No cone in the squares this row lies in.
		cones_on = false
	if net != null:
		net.apart = step >= RiverNet.FINE or w == 1
	for lx in range(from, w if to < 0 else to):
		var j := lz * w + lx
		_col = Vector2i(x0 + lx * step, z0)
		var r := _relief(coast[j], hills[j], ridges[j], mount[j], shape[j], cliff[j], plateau[j], roll[j], peak[j]) \
			if old_relief else _relief(coast[j], hills[j], ridges[j], mount[j], shape[j], cliff[j], plateau[j], roll[j],
				peak[j], ranges[j], gorges[j], crags[j], temp[j], moist[j])
		var height: int = r[0]
		var kind: int = r[1]
		var cut: int = r[4]
		if isles[j] >= ISLE_LAND and height >= sea:
			# A far island's land rises a few levels more towards its middle (see ISLAND_RISE).
			height += int(round(ISLAND_RISE * smoothstep(0.0, 0.4, (isles[j] - ISLE_LAND) * 0.01)))
		# Volcanic land: a cone over the land, its crater sunk into its top; no river
		# nor lake lies on one.
		var on_cone := false
		var cone_at := 1.0
		if cones_on and height >= sea:
			var cone := _cone_at(_col.x, _col.y)
			var reach := cone.x * (1.0 + (shape[j] - 128) / 128.0 * CONE_WOBBLE)
			if reach < 1.0:
				on_cone = true
				cone_at = reach
				var rise := cone.y * smoothstep(0.0, CONE_COAST, coast[j])
				if reach < cone.z and rise > CRATER_DEPTH + 2:
					height += int(rise) - CRATER_DEPTH
					cut = CRATER
				else:
					height += int(round(rise * pow((1.0 - reach) / (1.0 - cone.z), CONE_POWER))) if reach > cone.z else int(rise)
					cut = CONE
				height = mini(height, size_y - 4)
		var feature := DRY
		var top := Mat.GRASS
		var sheer := steep[j] >= steep_t or kind == CLIFFS or kind == HIGHLAND
		if kind == MOUNTAIN:
			# The foot and the woods of a mountain lie in slopes; only its rock has
			# sheer outcrops (see below).
			sheer = false
		var wt := -1
		# Rivers along the zero lines of the river noise, where the flow noise lets
		# them run, narrow at the source and wider towards the sea or a lake, higher
		# up in the mountains, where they rise: none comes over the top.
		var up: float = 1.0 if on_cone else r[3]
		var flowing := smoothstep(river_from, river_from + 0.35, flow[j] / 127.5 - 1.0) * (1.0 - smoothstep(0.45, 0.9, up)) \
			if net == null else 0.0
		var d := river[j]
		var rw := 0.6
		if flowing > 0.0:
			var mouth := 1.0 - smoothstep(0.0, mouth_reach, minf(coast[j], -lake[j]))
			var wider := 1.0
			if wide:
				wider += (river_widest - 1.0) * smoothstep(river_dry, river_wet, moist[j] / 255.0 * 0.6 + 0.4)
			rw += (1.6 + 4.4 * mouth) * flowing * wider
		var wet_bed := flowing > 0.2
		var climb: float = r[2] * river_climb
		still = false
		if net != null:
			# The net of rivers tells of them (RiverNet), not the noise (_lattice_row lays none).
			if isles[j] < ISLE_LAND and (not on_cone or cone_at > CONE_RIVERS):
				var n: PackedFloat32Array = net.at(_col.x, _col.y)
				if n[0] < INF:
					carries[j] = 1.0 + n[3]
					flowing = 1.0
					d = n[0]
					rw = n[1]
					if not still:
						rw = maxf(rw, net_least)
					river[j] = maxf(0.0, d - rw + 2.0)
					climb = n[2]
					still = n[3] == RiverNet.OXBOW
			wet_bed = flowing > 0.0
		climbs[j] = climb
		var level := sea + _river_level(climb) if climb > 0.0 and flowing > 0.0 else sea
		# Near the coast the river parts into the arms of a delta (see delta_reach):
		# lines beside the river's middle at the same distance from it, so they leave
		# the main channel and spread towards the sea; `fan` is how far the outer arms
		# are, and `d` the distance to the nearest channel.
		var delta := (1.0 - smoothstep(0.0, delta_reach, coast[j])) * flowing * smoothstep(0.5, 0.8, seaward[j]) \
			if net == null and flowing > 0.0 and height >= sea and coast[j] < delta_reach else 0.0
		var fan := 0.0
		if delta > 0.0:
			var spread := delta_spread * pow(delta, 1.5)
			var outer := spread + delta_spread * pow(smoothstep(0.45, 1.0, delta), 1.5)
			var across := absf(side[j] + (shape[j] - 128) / 128.0 * 3.0 * delta)
			var arm := 0.6 + 2.8 * delta
			fan = outer + arm
			rw += 3.0 * delta
			if absf(across - spread) <= arm or absf(across - outer) <= arm:
				d = 0.0
			elif across < fan:
				d = minf(d, rw + 0.5)
		# The river's bed, also cut into the floor of the lake or the sea it flows
		# into, so the channel runs on without a step until the floor is deeper.
		var channel := size_y
		if wet_bed and d <= rw and not (still and height < sea):
			var sink := (2 if d < rw - 1.0 else 1) if not wide else clampi(1 + int((rw - d) / river_sink), 1, river_deep)
			if gentle:
				sink = clampi(1 + int(maxf(0.0, rw - d - bank_shallow) / river_sink), 1, river_deep if wide else 2)
			if net != null and height < sea:
				# The channel of a river's mouth ends in the shallows by and by.
				sink = int(sink * (1.0 - smoothstep(0.0, MOUTH_CHANNEL, -coast[j])))
			channel = level - sink
		if height < sea:
			wt = sea
			feature = OCEAN
			height = mini(height, channel)
		else:
			# Lakes over the high spots of the lake noise in the plains, with gentle
			# shores.
			var in_lake := minf(lake[j], coast[j] - lake_shore)
			# Shores 1: the shore rises a level every lake_shore_run cells, and the lake
			# stays shallow twice as far out.
			var run := lake_shore_run if level_shores else 1.0
			if kind == PLAIN and height <= sea + 8 and in_lake > -8.0 * run and not on_cone:
				if in_lake > 0.0:
					height = mini(mini(height, sea - 1 - mini(4, int(in_lake / (6.0 if level_shores else 3.0)))), channel)
					wt = sea
					feature = LAKE
				else:
					# The shore at the water's level, so it slopes into the water.
					height = mini(height, sea + int(-in_lake / run))
			# Where the flow fades the valley rises and the river ends.
			if wt < 0 and flowing > 0.0:
				var bed := level if wet_bed else int(lerpf(height, level, flowing / 0.2))
				var canyon := kind == HIGHLAND or height > bed + 10
				var rf := rw + (3.5 if canyon else 1.5)
				if d <= rw and wet_bed:
					height = mini(height, channel)
					wt = level
					top = beach
					sheer = false
					feature = RIVER if not still else LAKE
					# Rapids: where the river drops a level, boulders in the channel
					# break the water.
					var at := fposmod(climb / FALL_STEP, 1.0)
					if climb > 0.0 and absf(at - rapid_at) < 0.06:
						falls[j] = 1
						if d < rw - 0.5 and _chance(x0 + lx * lay.step, z0, 9) < rapid_boulders:
							height = level
							top = Mat.STONE
					elif climb > FALL_STEP * 0.5 and minf(at, 1.0 - at) < 0.06:
						falls[j] = 2
				elif d <= rf:
					if canyon:
						height = mini(height, bed)
						top = beach
						sheer = false
						feature = CANYON
					else:
						height = bed if gentle else clampi(height, bed, bed + 1)
						sheer = false
				elif canyon and d <= rf + 2.0:
					# The canyon walls stay sheer.
					if height > bed + 2:
						sheer = true
				elif not canyon:
					# A valley: the ground beyond the bank rises a cell per cell at most.
					# Beyond a canyon's walls the land keeps its height: dug down into a
					# valley it left the walls standing as a ridge two columns thick.
					height = mini(height, bed + 1 + int((d - rf) / (bank_run if gentle else 1.0) + (pow((d - rf) / 14.0, 2.0) if net != null else 0.0)))
			# The islands of a delta lie low between its arms.
			if wt < 0 and fan > 0.0:
				height = mini(height, sea + 1 + int(maxf(0.0, absf(side[j]) - fan) / 2.0))
		heights[j] = height
		water[j] = wt
		tops[j] = top
		flags[j] = SHEER_TOP if sheer else 0
		kinds[j] = kind
		features[j] = feature
		cuts[j] = cut


## The cone of volcanic land over column x, z: Vector3(its distance from the cone's
## middle as a share of its reach, the cone's rise, its crater's share of the reach); the
## distance is INF where no cone stands. Each square of CONE_GRID cells holds one cone at
## most, with the chance `cones` of the volcanic biome, where the region noise at its
## middle is CONE_INSIDE over the biome's `region_from`; it lies wholly in its square,
## so a column asks only its own (see `cones`).
func _cone_at(x: int, z: int) -> Vector3:
	var g := Vector2i(floori(x / float(CONE_GRID)), floori(z / float(CONE_GRID)))
	var c: Array = cones.get(g, [null])
	if c.size() == 1:
		c = _find_cone(g)
		cones[g] = c
	if c.is_empty():
		return Vector3(INF, 0.0, 0.0)
	return Vector3(Vector2(x - c[0], z - c[1]).length() / c[3], c[2], c[4])


## How much higher the region noise of volcanic land must be at column x, z (see
## VOLCANO_CALM): CALM_RISE in the middle of the world, 0 far from it.
static func _calm(x: int, z: int) -> float:
	if absi(x) > VOLCANO_CALM + VOLCANO_FADE or absi(z) > VOLCANO_CALM + VOLCANO_FADE:
		return 0.0
	return CALM_RISE * (1.0 - smoothstep(VOLCANO_CALM, VOLCANO_CALM + VOLCANO_FADE, Vector2(x, z).length()))


func _find_cone(g: Vector2i) -> Array:
	var rec := Biomes.of(Biomes.VOLCANIC)
	if rec.is_empty() or _chance(g.x, g.y, 46) >= rec.cones:
		return []
	var reach := minf(lerpf(rec.cone_reach[0], rec.cone_reach[1], _chance(g.x, g.y, 47)), CONE_GRID * 0.5 - 2.0)
	var rise := lerpf(rec.cone_rise[0], rec.cone_rise[1], _chance(g.x, g.y, 48))
	var free := CONE_GRID - 2.0 * reach
	var cx := g.x * CONE_GRID + reach + _chance(g.x, g.y, 49) * free
	var cz := g.y * CONE_GRID + reach + _chance(g.x, g.y, 50) * free
	if n_volcano.get_noise_2d(cx, cz) < rec.region_from + CONE_INSIDE + _calm(int(cx), int(cz)):
		return []
	return [cx, cz, rise, reach, rec.crater_share]
