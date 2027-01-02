extends RefCounted
## Where tools/shot.gd puts the player: spots searched in the world around them (a
## shore, deep water, hills, corners, a cave, a forest, lone trees, dry ground by the
## sea or a waterfall) and scenes built out of cells for a shot (a hut, walls, a trench,
## a lab of ground shapes, a grove, a clearing, blocks round a fire), put back after it,
## since all the shots of one run share one world. `main` is the game.


const WorldData := preload("res://src/shared/world/world_data.gd")
const WorldCells := preload("res://src/shared/world/world_cells.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Plans := preload("res://src/shared/game/plans/plans.gd")
const WorldGen := preload("res://src/shared/world/world_gen.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const Felling := preload("res://src/shared/game/hands/felling.gd")
const TreeLooks := preload("res://src/shared/content/tree_looks.gd")
const Foliage := preload("res://src/client/world/foliage.gd")
const Grass := preload("res://src/shared/world/grass.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const Bushes := preload("res://src/shared/content/bushes.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const TreeVolumes := preload("res://src/client/world/tree_volumes.gd")
const Drifts := preload("res://src/shared/world/drifts.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Items := preload("res://src/shared/content/items.gd")
const Picture := preload("res://src/shared/game/people/picture.gd")
const CELL := 0.5
## How far around the player (in cells) the shore, water and lone tree searches look:
## the world has no edge, only the chunks generated around.
const SEARCH := 120
var main: Node
## The trees `stumps` left standing to be felled in the shot (their feet).
var felling_at := []
## Replaces the ground around cell `at` with test shapes for corners: a diagonal creek,
## a stone plateau with outer and inner corners, a channel two cells wide with a bend.
## A stone wall three levels high two cells south of the player, between them and
## the camera, to look at how the player shows through what hides them.
## The cells a wall replaced, to put back after its shot: the world is shared by all
## the shots of one run.
var wall_cells: Array = []
## The campfire a shot put out, to be lit again after it.
var out_fire := {}
## Where build_room stands its room, found by the first shot that wants it.
var _room_spot := Vector3i.ZERO
var _room_found := false
var _house_spot := Vector3i.ZERO
var _house_found := false
## The cell of the sign written in front of the player (signs).
var sign_cell := Vector3i.ZERO


func flat_near(w, p: Vector3) -> Vector3:
	var cx := floori(p.x / CELL)
	var cz := floori(p.z / CELL)
	for r in range(0, 60):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var x := cx + dx
				var z := cz + dz
				var y: int = w.surface_y(x, z)
				if y <= w.sea_level or w.get_cell(x, y - 1, z) != Mat.GRASS:
					continue
				var flat := true
				for oz in range(-7, 8):
					for ox in range(-7, 8):
						var nx := x + ox
						var nz := z + oz
						if w.surface_y(nx, nz) != y or w.leaf_col(nx, nz) != 0 \
								or w.slope_mask(nx, y - 1, nz) != WorldData.FULL:
							flat = false
							break
					if not flat:
						break
				if flat:
					return (Vector3(x, y, z) + Vector3(0.5, 0.0, 0.5)) * CELL
	return p


## The nearest spot to `p` inside a tall-grass meadow, a lawn of dense low grass or a
## field of ears (see Grass):
## flat grass with the same cover for 2 cells around (for `margin` cells, flat for 2: a spot
## well inside a big field).
func find(w, p: Vector3, what: String, margin := 2) -> Vector3:
	var cx := floori(p.x / CELL)
	var cz := floori(p.z / CELL)
	if what.contains(":"):
		return find_plant(w, cx, cz, what)
	if what == "ring":
		return find_ring(w, cx, cz)
	if what == "murk":
		return find_murk(w, cx, cz, p)
	for r in range(0, 150):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var x := cx + dx
				var z := cz + dz
				var y: int = w.surface_y(x, z)
				if y <= w.sea_level or w.get_cell(x, y - 1, z) != Mat.GRASS:
					continue
				var ok := true
				for oz in range(-margin, margin + 1):
					for ox in range(-margin, margin + 1):
						var nx := x + ox
						var nz := z + oz
						if w.surface_y(nx, nz) != y and maxi(absi(ox), absi(oz)) <= 2 \
								or w.get_cell(nx, w.surface_y(nx, nz) - 1, nz) != Mat.GRASS or w.leaf_col(nx, nz) != 0:
							ok = false
						elif what == "meadow" and Grass.tier_at(nx, nz) != Grass.TALL_TIER:
							ok = false
						elif what == "lawn" and Grass.tier_at(nx, nz) != Grass.LAWN_TIER:
							ok = false
						elif what == "ears" and not Grass.ear_field_at(w, nx, y, nz):
							ok = false
						if not ok:
							break
					if not ok:
						break
				if ok:
					return (Vector3(x, y, z) + Vector3(0.5, 0.0, 0.5)) * CELL
	return p


## A spot six cells south of the nearest murky water (a swamp's pool, WorldCells.murk),
## where the will-o'-the-wisps hang; `p` when there is none.
func find_murk(w, cx: int, cz: int, p: Vector3) -> Vector3:
	for r in range(0, 200):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var x := cx + dx
				var z := cz + dz
				var y: int = WorldCells.top_level(w.water_col(x, z))
				if y < 0 or w.murk(x, y, z) == 0:
					continue
				var sy: int = w.surface_y(x, z + 6)
				return Vector3(x + 0.5, maxi(sy, y + 1), z + 6.5) * CELL
	return p


## A spot south of the middle of the nearest fairy ring on open grass (Grass.fairy_ring),
## the ring in front of the player; the spot over cx, cz when there is none.
func find_ring(w, cx: int, cz: int) -> Vector3:
	var g := Vector2i(floori(float(cx) / Grass.RING_GRID), floori(float(cz) / Grass.RING_GRID))
	for r in range(0, 36):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var ring := Grass.fairy_ring((g.x + dx) * Grass.RING_GRID, (g.y + dz) * Grass.RING_GRID)
				var x := floori(ring.x)
				var z := floori(ring.y)
				if ring.z <= 0.0 or w.chunk_at(x, z) == null:
					continue
				var y: int = w.surface_y(x, z)
				if y > w.sea_level and w.get_cell(x, y - 1, z) == Mat.GRASS and w.leaf_col(x, z) == 0:
					return (Vector3(x, y, z + ceili(ring.z) + 2) + Vector3(0.5, 0.0, 0.5)) * CELL
	return Vector3(cx + 0.5, w.surface_y(cx, cz), cz + 0.5) * CELL


## A spot two cells south of the nearest grass with plant `id` on it (see Grass.plants_on),
## where the plants are in front of the player; `p` when there is none.
func find_plant(w, cx: int, cz: int, id: String) -> Vector3:
	for r in range(0, 150):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var x := cx + dx
				var z := cz + dz
				var y: int = w.surface_y(x, z)
				# Crowns to the south would hide it in the 3/4 view.
				var open := true
				for k in range(1, 7):
					open = open and w.leaf_col(x, z + k) == 0
				if open and y > w.sea_level and Grass.plants_on(w, x, y - 1, z).has(id) and w.surface_y(x, z + 2) == y \
						and not w.trees.has(Vector2i(x, z + 2)):
					return (Vector3(x, y, z + 2) + Vector3(0.5, 0.0, 0.5)) * CELL
	return Vector3(cx + 0.5, w.surface_y(cx, cz), cz + 0.5) * CELL


## A spot eight cells south of the middle of the biggest group of plant `id` (one with
## `group_grid`: an oasis of cacti) within a few of its squares of `p`, counting only the
## spots it grows on; `p` when none is near.
func find_grove(w, p: Vector3, id: String) -> Vector3:
	var rec := {}
	for c in Plants.CUSTOM:
		if c.id == id:
			rec = c
	var g := Grass._groups_of(rec) if not rec.is_empty() else {}
	if g.is_empty():
		return p
	var grid: int = g.grid
	var sq := Vector2i(floori(p.x / CELL / grid), floori(p.z / CELL / grid))
	var best := 0
	var best_at := p
	for dz in range(-4, 5):
		for dx in range(-4, 5):
			var spots: Dictionary = Grass._group_spots(g, sq + Vector2i(dx, dz))
			var grown := 0
			var mid := Vector2.ZERO
			for s: Vector2i in spots:
				var y: int = w.surface_y(s.x, s.y)
				if Grass.plants_on(w, s.x, y - 1, s.y).has(id):
					grown += 1
					mid += Vector2(s)
			if grown > best:
				best = grown
				mid /= grown
				var at := Vector2i(roundi(mid.x), roundi(mid.y) + 8)
				best_at = Vector3(at.x + 0.5, w.surface_y(at.x, at.y), at.y + 0.5) * CELL
	return best_at


## A spot two cells south of the patch round `p` where plant `id` grows most thickly in
## the open (counted on a coarse grid of the loaded ground), so a field of it fills the view; `p`
## when it grows nowhere near.
func find_patch(w, p: Vector3, id: String) -> Vector3:
	var cx := floori(p.x / CELL)
	var cz := floori(p.z / CELL)
	var best := p
	var best_n := 0
	for z in range(cz - 120, cz + 121, 6):
		for x in range(cx - 120, cx + 121, 6):
			var n := 0
			for dz in range(-8, 3, 2):
				for dx in range(-10, 11, 2):
					var y: int = w.surface_y(x + dx, z + dz)
					# Only where no crown hides it from the camera.
					if y > w.sea_level and w.leaf_col(x + dx, z + dz) == 0 and Grass.plants_on(w, x + dx, y - 1, z + dz).has(id):
						n += 1
			var y0: int = w.surface_y(x, z + 2)
			if n > best_n and y0 > w.sea_level and w.leaf_col(x, z + 2) == 0:
				best_n = n
				best = (Vector3(x, y0, z + 2) + Vector3(0.5, 0.0, 0.5)) * CELL
	print("patch of %s: %d cells" % [id, best_n])
	return best


## The nearest stone top with moss nearly all round it (see Grass.stone_moss) and open
## ground to the south of it to stand on, or Vector3i.MIN.
func stone_moss_near(w, at: Vector3i) -> Vector3i:
	for r in range(0, 120):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var x := at.x + dx
				var z := at.z + dz
				var y: int = w.surface_y(x, z) - 1
				var ok: bool = w.surface_y(x, z + 3) - 1 == y and Grass.stone_moss(w, x, y, z)
				var mossy := 0
				for oz in range(-4, 2):
					for ox in range(-3, 4):
						if Grass.stone_moss(w, x + ox, y, z + oz):
							mossy += 1
				if ok and mossy >= 30:
					return Vector3i(x, y, z)
	return Vector3i.MIN


## Turns a patch of the stone tops round `at` into copper ore, as the mountains have
## it, kept in wall_cells to be put back.
func copper_patch(w, at: Vector3i) -> void:
	for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(1, -1), Vector2i(2, -1),
			Vector2i(-1, -1), Vector2i(0, -2), Vector2i(-1, 0)]:
		var c := at + Vector3i(o.x, 0, o.y)
		wall_cells.append([c, w.get_cell(c.x, c.y, c.z), w.is_natural(c.x, c.y, c.z)])
		w.set_cell(c.x, c.y, c.z, Mat.of_role("ore", Mat.STONE))
		main.actions.cell_changed.emit(c)


## Picks the moss off the stone tops round `at` (see Grass.stone_moss) one top at a
## time, the ground drawn again between, as hands would: a round patch of them, as a
## player clearing a mossy rock leaves it, with a top left here and there inside.
func pick_moss(w, at: Vector3i) -> void:
	for dz in range(-4, 2):
		for dx in range(-3, 4):
			if dx * dx + (dz + 1) * (dz + 1) > 11 or Vector2i(dx, dz) in [Vector2i(1, -2), Vector2i(-1, 0)]:
				continue
			var c := at + Vector3i(dx, 0, dz)
			if Grass.stone_moss(w, c.x, c.y, c.z):
				var one: Array[Vector3i] = [c]
				main.actions.mow(main.host.player, one)
				await main.get_tree().create_timer(0.4).timeout
	# The moss picked is cleared off the ground, so the stone shows.
	for key: Vector2i in w.drops.keys():
		w.drops.erase(key)
		main.actions.drops_changed.emit(key)


## Pulls the grass up with bare hands for fibre in an L of cells round `at` (its
## column; the ground's top found), as gathering in a meadow does.
func pick_fiber(w, at: Vector3i) -> void:
	main.controls.put_in_hand("", -1, false)
	for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, -1), Vector2i(0, -2), Vector2i(-1, 0),
			Vector2i(1, -1)]:
		var c := at + Vector3i(o.x, 0, o.y)
		c.y = w.surface_y(c.x, c.z) - 1
		for k in 2:
			if main.actions.can_mow(c):
				var one: Array[Vector3i] = [c]
				main.actions.mow(main.host.player, one)


## The middle of the highest snowdrift on open ground (a mound, not a bank or a collar) in
## the 5 by 5 chunks round `at` (world units), in cells, its y the ground's level; `at` in
## cells when there is none.
func big_drift(w, at: Vector3) -> Vector3:
	var c := Vector2i(floori(at.x / CELL) >> 4, floori(at.z / CELL) >> 4)
	var best := at / CELL
	var high := 0.0
	for cz in range(c.y - 2, c.y + 3):
		for cx in range(c.x - 2, c.x + 3):
			var buf: PackedFloat32Array = Drifts.build(w, cx * 16, cz * 16)[1]
			for i in range(0, buf.size(), 12):
				var lean := absf(buf[i + 1]) + absf(buf[i + 9])
				var mid := Vector3i(Vector3(buf[i + 3], buf[i + 7], buf[i + 11]) / CELL)
				if lean > 0.0 and buf[i + 5] > high and _open_south(w, mid):
					high = buf[i + 5]
					best = Vector3(buf[i + 3], buf[i + 7], buf[i + 11]) / CELL
	return best


## Whether nothing stands higher than column `c` for 10 cells south of it and 6 each
## way west and east (the camera looks north: the player is seen, not hidden).
func _open_south(w, c: Vector3i) -> bool:
	for dz in range(0, 11):
		for dx in range(-6, 7):
			if w.surface_y(c.x + dx, c.z + dz) > c.y:
				return false
	return true


## Standing spot at the nearest place of a kind (see WorldGen.find_place):
## the chunks there are built first, then a dry spot by the water is picked.
func place(w, what: String) -> Vector3:
	var at: Vector3 = main.player.position
	var near := Vector2i(int(at.x / CELL), int(at.z / CELL))
	if what == "sea_palms":
		# A palm beach on the open sea, the sea south (toward the camera), the palms behind.
		var c := south_coast(near, "tropical_beach")
		main.player.position = Vector3(c.x + 0.5, w.size_y - 1, c.z + 0.5) * CELL
		main.chunks.build_around()
		return dry_near(w, Vector2(c.x, c.z), 6)
	var p := Vector2(main.gen.find_place("mountain" if what == "mountain-cave" else what, near))
	if what == "mountain-cave":
		p = mountain_cave(p)
	elif not what in ["lake", "river", "canyon", "gorge",
			"mesa", "tor", "cliffs", "beach", "tropical_beach", "oasis", "crater", "hot_spring", "waterfall", "rapids", "delta", "pit", "adit", "peak", "mountain"]:
		p = inland(what, near, p)
	main.player.position = Vector3(p.x + 0.5, w.size_y - 1, p.y + 0.5) * CELL
	main.chunks.build_around()
	match what:
		"waterfall":
			return falls_view(w, p, 2)
		"rapids":
			return falls_view(w, p, 1)
		"lake", "river", "canyon", "swamp", "delta", "oasis", "hot_spring":
			return dry_near(w, p, 24)
		"crater":
			# On the rim, off the lava.
			return dry_near(w, p, 24, Mat.index("resources:lava"))
		"cliffs":
			return coast(w, p, seaward(w, p), 3.0)
		"beach", "tropical_beach":
			return coast(w, p, seaward(w, p), 4.0)
	return dry_near(w, p, 20)


## The nearest spot of biome `biome` on a long shore of the sea running east-west with the sea
## south of it: the land there, the sea 12 cells south across 48 cells east-west and none 16 north
## (a beach to walk along, the land behind). Rings of a 16-cell grid out from `near`.
func south_coast(near: Vector2i, biome: String) -> Vector3i:
	const STEP := 16
	var g = main.gen
	var b := Biomes.named(biome)
	for r in range(0, 400):
		var a := r * STEP
		for side: Array in [[-a, -a, 2 * r + 1, 1], [-a, a, 2 * r + 1, 1], [-a, -a + STEP, 1, maxi(0, 2 * r - 1)],
				[a, -a + STEP, 1, maxi(0, 2 * r - 1)]]:
			if side[2] * side[3] == 0:
				continue
			var lay: Dictionary = g.lay_out(near.x + side[0], near.y + side[1], side[2], side[3], STEP)
			for j in side[2] * side[3]:
				if lay.biome[j] != b or lay.water[j] >= 0 or lay.coast[j] > 10.0:
					continue
				var x: int = near.x + side[0] + (j % side[2]) * STEP
				var z: int = near.y + side[1] + (j / side[2]) * STEP
				var probe: Dictionary = g.lay_out(x - 24, z - 16, 7, 5, 8)
				var fits := true
				for k in 7:
					# Row 0 is 16 north (land), row 3 is 8 south, row 4 is 16 south (sea).
					if probe.water[k] >= 0 or probe.water[4 * 7 + k] < 0 or probe.biome[2 * 7 + k] != b:
						fits = false
				if fits:
					return Vector3i(x, 0, z)
	return Vector3i(near.x, 0, near.y)


## The heart of the biome `what` within `reach` cells of `near`: of the columns a grid of
## STEP cells apart, the one with the most of its 7×7 neighbours in that biome, the
## nearest of those; `p` when the biome is not there. The nearest place is on an edge,
## where the neighbours' trees and grounds mix in.
func inland(what: String, near: Vector2i, p: Vector2, reach := 3200) -> Vector2:
	const STEP := 32
	var n := reach * 2 / STEP
	var x0 := near.x - reach
	var z0 := near.y - reach
	var lay: Dictionary = main.gen.lay_out(x0, z0, n, n, STEP)
	var hit := PackedByteArray()
	hit.resize(n * n)
	for j in n * n:
		hit[j] = 1 if main.gen._is_place(what, lay, j) else 0
	var best := p
	var best_score := -1.0
	for z in range(3, n - 3):
		for x in range(3, n - 3):
			if hit[z * n + x] == 0:
				continue
			var count := 0
			for dz in range(-3, 4):
				for dx in range(-3, 4):
					count += hit[(z + dz) * n + x + dx]
			var at := Vector2(x0 + x * STEP, z0 + z * STEP)
			var score := count - at.distance_to(Vector2(near)) / 100000.0
			if score > best_score:
				best_score = score
				best = at
	return best


## Nearest dry standing spot to the cell point `p` within `radius` cells.
func dry_near(w, p: Vector2, radius: int, avoid := -1) -> Vector3:
	var best := Vector3.ZERO
	var best_d := INF
	for dz in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			var x := int(p.x) + dx
			var z := int(p.y) + dz
			var y: int = w.surface_y(x, z)
			if y <= w.sea_level or y >= w.size_y - 2 or w.get_cell(x, y, z) != Mat.AIR:
				continue
			if avoid >= 0 and w.get_cell(x, y - 1, z) == avoid:
				continue
			var d := Vector2(dx, dz).length()
			if d < best_d:
				best_d = d
				best = Vector3(x + 0.5, y, z + 0.5)
	return best * CELL if best_d < INF else main.player.position


## A spot before the mouth of the nearest cave cut into a mountain's side (see
## WorldGen._tunnels) to the cell point `p`, looking in.
func mountain_cave(p: Vector2) -> Vector2:
	var g := Vector2i(floori(p.x / WorldGen.TUNNEL_GRID), floori(p.y / WorldGen.TUNNEL_GRID))
	for r in 8:
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var t: Array = main.gen._tunnel(g.x + dx, g.y + dz)
				if not t.is_empty():
					return Vector2(t[0], t[1]) - t[2] * 3.0
	return p


## A dry spot beside a step of a river near the cell point `p` that drops `drop`
## levels or more to the south (seen from the front), with no crowns over it, level
## with its top or above, so the fall is not cut away.
func falls_view(w, p: Vector2, drop: int) -> Vector3:
	var best := Vector3i(-1, -1, -1)
	var best_d := INF
	for dz in range(-60, 61):
		for dx in range(-60, 61):
			var x := int(p.x) + dx
			var z := int(p.y) + dz
			var y: int = w.surface_y(x, z)
			if y >= 0:
				continue
			var top: int = w.size_y - 1
			while top > 0 and w.get_cell(x, top, z) == Mat.AIR:
				top -= 1
			if w.get_cell(x, top, z) != Mat.WATER:
				continue
			# Falls to the south first, then to the east or west.
			var k := 0
			var turn := 0.0
			for o: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0)]:
				if k == 0 and w.get_cell(x + o.x, top, z + o.y) == Mat.AIR:
					k = 1
					while w.get_cell(x + o.x, top - k, z + o.y) == Mat.AIR:
						k += 1
					turn = 0.0 if o.y > 0 else 20.0
			if k < drop or Vector2(dx, dz).length() + turn >= best_d:
				continue
			var leafy := false
			for oz in range(-2, 7):
				for ox in range(-4, 5):
					leafy = leafy or w.leaf_col(x + ox, z + oz) != 0
			if leafy:
				continue
			best_d = Vector2(dx, dz).length() + turn
			best = Vector3i(x, top, z)
	if best.y < 0:
		return dry_near(w, p, 24)
	for r in range(2, 16):
		for dz in range(-r, r + 1):
			for dx in [-r, r]:
				var y: int = w.surface_y(best.x + dx, best.z + dz)
				if y > best.y and y < best.y + 4 and w.get_cell(best.x + dx, y, best.z + dz) == Mat.AIR:
					return Vector3(best.x + dx + 0.5, y, best.z + dz + 0.5) * CELL
	return Vector3(best.x + 0.5, best.y + 1, best.z - 1.5) * CELL


## The one of eight directions from the cell point `p` in which the sea is nearest.
func seaward(w, p: Vector2) -> Vector2:
	var best := Vector2.DOWN
	var best_d := INF
	for k in 8:
		var dir := Vector2.RIGHT.rotated(k * PI / 4.0)
		for i in 120:
			var q := p + dir * i
			if w.surface_y(int(q.x), int(q.y)) <= w.sea_level:
				if i < best_d:
					best_d = i
					best = dir
				break
	return best


## Walks from the cell point `from` toward `dir` until the sea, and stands `back`
## cells before it.
func coast(w, from: Vector2, dir: Vector2, back: float) -> Vector3:
	var p := from
	for i in 200:
		var q := p + dir
		if w.surface_y(int(q.x), int(q.y)) <= w.sea_level:
			break
		p = q
	return dry_near(w, p - dir * back, 4)


## Nearest dry cell next to open water, to look at the shore.
func shore(w, at: Vector3) -> Vector3:
	var from := at / CELL
	var best := from
	var best_d := INF
	for z in range(int(from.z) - SEARCH, int(from.z) + SEARCH):
		for x in range(int(from.x) - SEARCH, int(from.x) + SEARCH):
			var y: int = w.surface_y(x, z)
			if y <= w.sea_level or y > w.sea_level + 2:
				continue
			# Open water south of it, not a creek in a ravine.
			if w.get_cell(x, w.sea_level, z + 6) != Mat.WATER or w.get_cell(x, w.sea_level, z + 18) != Mat.WATER:
				continue
			var p := Vector3(x + 0.5, y, z + 0.5)
			if p.distance_to(from) < best_d:
				best_d = p.distance_to(from)
				best = p
	return best * CELL


## Water near `at` at the edge of a sea or lake, with the feet on the bottom (a
## swimmer floats up from there): one cell deep for `depth` 1, else at least `depth`
## deep. Open water lies south, the shore a few cells north.
func in_water(w, at: Vector3, depth: int) -> Vector3:
	var from := at / CELL
	var sea: int = w.sea_level
	var best := at
	var best_d := INF
	for z in range(int(from.z) - SEARCH, int(from.z) + SEARCH):
		for x in range(int(from.x) - SEARCH, int(from.x) + SEARCH):
			var d := Vector2(x, z).distance_to(Vector2(from.x, from.z))
			if d >= best_d or w.get_cell(x, sea + 1 - depth, z) != Mat.WATER:
				continue
			if depth == 1 and w.get_cell(x, sea - 1, z) == Mat.WATER:
				continue
			var open := true
			for o in [Vector2i(-5, 6), Vector2i(0, 6), Vector2i(5, 6), Vector2i(-5, 10), Vector2i(5, 10)]:
				open = open and w.get_cell(x + o.x, sea - 1, z + o.y) == Mat.WATER
			if not open or w.surface_y(x, z - (2 if depth == 1 else 4)) <= sea or w.surface_y(x, z - 1) > 0 and depth == 1:
				continue
			var y := sea + 1 - depth
			while w.get_cell(x, y - 1, z) == Mat.WATER:
				y -= 1
			if w.corner_fills(x, y, z) != 0 or w.corner_fills(x, sea, z) != 0:
				continue
			best = Vector3(x + 0.5, y, z + 0.5) * CELL
			best_d = d
	return best


## The spot near `at` with the most sloping ground around it.
func hills(w, at: Vector3) -> Vector3:
	var from := at / CELL
	var best := from
	var best_n := -1
	for z in range(int(from.z) - 48, int(from.z) + 49, 6):
		for x in range(int(from.x) - 48, int(from.x) + 49, 6):
			var y: int = w.surface_y(x, z)
			if y <= w.sea_level or w.get_cell(x, y, z) != Mat.AIR:
				continue
			var n := 0
			for dz in range(-10, 11, 2):
				for dx in range(-14, 15, 2):
					var top: int = w.surface_y(x + dx, z + dz) - 1
					if top >= 0 and w.slope_mask(x + dx, top, z + dz) != w.FULL:
						n += 1
			if n > best_n:
				best_n = n
				best = Vector3(x + 0.5, y, z + 0.5)
	return best * CELL


## Roads on the hills near `at` (decision 210, the paved road): a paved road three cells wide
## running east-west through the spot, a boardwalk two wide running north-south across it and a
## trodden path beside the paving, each laid into the top of natural ground as a hand lays it
## (WorldData.set_material keeps the slope): the spot of them (open hills, few trees).
func roads_spot(w, at: Vector3) -> Vector3:
	var from := at / CELL
	var spot := from
	var best_n := -1000000
	for z in range(int(from.z) - 96, int(from.z) + 97, 6):
		for x in range(int(from.x) - 96, int(from.x) + 97, 6):
			var y: int = w.surface_y(x, z)
			if y <= w.sea_level or w.get_cell(x, y, z) != Mat.AIR:
				continue
			var n := 0
			for dz in range(-14, 15, 2):
				for dx in range(-18, 19, 2):
					var top: int = w.surface_y(x + dx, z + dz) - 1
					if top <= w.sea_level:
						n -= 20
					elif w.slope_mask(x + dx, top, z + dz) != w.FULL:
						n += 1
			for col: Vector2i in w.trees:
				if absi(col.x - x) <= 18 and absi(col.y - z) <= 16:
					n -= 30
			if n > best_n:
				best_n = n
				spot = Vector3(x + 0.5, y, z + 0.5)
	return spot * CELL


## Lays the roads of `roads_spot` round `spot` (once the chunks there are built: the
## generator would lay them anew).
func lay_roads(w, spot: Vector3) -> void:
	var c := Vector3i((spot / CELL).floor())
	var paving := Mat.index("materials:paving")
	var deck := Mat.index("materials:boardwalk")
	var trail := Mat.index("resources:path")
	for dx in range(-14, 15):
		for dz in range(-1, 2):
			_lay(w, c.x + dx, c.z + 3 + dz, paving)
		_lay(w, c.x + dx, c.z + 7, trail)
	for dz in range(-12, 13):
		for dx in range(0, 2):
			_lay(w, c.x - 6 + dx, c.z + dz, deck)


func _lay(w, x: int, z: int, m: int, bed := false) -> void:
	var y: int = w.surface_y(x, z) - 1
	if bed and y < -1:
		# Open water (surface_y -1): down to it, a crown over it left out, then to what lies under it.
		y = w.size_y - 1
		while y > 0 and w.get_cell(x, y, z) != Mat.WATER:
			y -= 1
		while y > 0 and w.get_cell(x, y, z) == Mat.WATER:
			y -= 1
	if m < 0 or y < 0 or not w.is_natural(x, y, z) or not Mat.can_slope(w.get_cell(x, y, z)):
		return
	w.bushes.erase(Vector3i(x, y + 1, z))
	w.set_turf(Vector3i(x, y, z), null)
	w.set_material(x, y, z, m)
	main.actions.cell_changed.emit(Vector3i(x, y, z))


## The dry spot near `at` with the most cut or filled corners on the cliffs around it.
func corners(w, at: Vector3) -> Vector3:
	var from := at / CELL
	var best := from
	var best_n := -1
	for z in range(int(from.z) - 80, int(from.z) + 81, 8):
		for x in range(int(from.x) - 80, int(from.x) + 81, 8):
			var y: int = w.surface_y(x, z)
			if y <= w.sea_level or w.get_cell(x, y, z) != Mat.AIR:
				continue
			var n := 0
			for dz in range(-10, 11, 2):
				for dx in range(-16, 17, 2):
					var top: int = w.surface_y(x + dx, z + dz)
					for ty in range(maxi(0, top - 8), top):
						if w.corner_cuts(x + dx, ty, z + dz) != 0:
							n += 1
			if n > best_n:
				best_n = n
				best = Vector3(x + 0.5, y, z + 0.5)
	return best * CELL


## The cave floor near `at` deepest under the ground, under a roof the cut can find,
## with room to stand around it.
static func cave(w, at: Vector3) -> Vector3:
	var from := at / CELL
	var best := from
	var best_depth := 0
	for z in range(int(from.z) - 80, int(from.z) + 81, 2):
		for x in range(int(from.x) - 80, int(from.x) + 81, 2):
			var top: int = w.surface_y(x, z)
			for y in range(1, top - 6):
				if w.get_cell(x, y, z) != Mat.AIR or w.get_cell(x, y + 1, z) != Mat.AIR \
						or w.get_cell(x, y - 1, z) == Mat.AIR or w.get_cell(x, y - 1, z) == Mat.WATER:
					continue
				# A roof within the levels the cut looks at (see ChunkStreamer.update_cut),
				# or the spot is the floor of a tall cavern and the view stays uncut.
				var roofed := false
				for ry in range(y + 2, mini(y + 18, top)):
					if Mat.is_roof(w.get_cell(x, ry, z)):
						roofed = true
						break
				if not roofed:
					continue
				var room := 0
				for dz in range(-3, 4):
					for dx in range(-3, 4):
						if w.get_cell(x + dx, y, z + dz) == Mat.AIR and w.get_cell(x + dx, y + 1, z + dz) == Mat.AIR:
							room += 1
				if room >= 30 and top - y > best_depth:
					best_depth = top - y
					best = Vector3(x + 0.5, y, z + 0.5)
	return best * CELL


## The middle of the nearest region (to `at`, world units) of the kind of cave named
## `kind` ("lava_cave"), in cells (x, z); `at` itself when there is none near.
static func cave_region(gen, kind: String, at: Vector3) -> Vector2i:
	var b := Biomes.named(kind)
	var from := Vector2i(int(at.x / CELL), int(at.z / CELL))
	var tier := 1 if Biomes.of(b).get("tier", "upper") == "lower" else 0
	for r in range(0, 4000, 32):
		for k in 32:
			var a := k * TAU / 32.0
			var p := from + Vector2i(int(cos(a) * r), int(sin(a) * r))
			if gen.cave_kind(p.x, p.y, tier) == b and gen.lay_out(p.x, p.y, 1, 1).heights[0] > gen.sea + 6:
				return p
	return from


## A spot on a cave floor near `at` (world units) beside a cell of material `mark` (an id
## without its mod: "lava", "crystal", "water"), roofed over, with room round it; the
## deepest such spot if no cell of it lies near.
static func cave_by(w, at: Vector3, mark: String) -> Vector3:
	var from := at / CELL
	var m := Mat.WATER if mark == "water" else Mat.index("resources:" + mark)
	var best := Vector3.INF
	var best_d := INF
	for z in range(int(from.z) - 70, int(from.z) + 71):
		for x in range(int(from.x) - 70, int(from.x) + 71):
			var top: int = w.surface_y(x, z)
			for y in range(2, top - 5):
				if w.get_cell(x, y, z) != m or (m == Mat.WATER and w.get_cell(x, y + 1, z) != Mat.AIR):
					continue
				for d: Vector2i in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
					for dy in range(-1, 3):
						var p := Vector3i(x + d.x, y + dy, z + d.y)
						if w.get_cell(p.x, p.y, p.z) == Mat.AIR and w.get_cell(p.x, p.y + 1, p.z) == Mat.AIR \
								and Mat.is_solid(w.get_cell(p.x, p.y - 1, p.z)):
							var dist := Vector2(x - from.x, z - from.z).length()
							if dist < best_d:
								best_d = dist
								best = Vector3(p.x + 0.5, p.y, p.z + 0.5)
	return best * CELL if best != Vector3.INF else cave(w, at)


## Builds a plank hut on flat grass near `at` with the most trees around and puts the
## player in it, so the cut under its roof shows the walls and crowns above as ghosts.
func hut(w, at: Vector3) -> Vector3:
	var from := at / CELL
	var best := Vector3i(from.floor())
	var best_n := -1
	for z in range(int(from.z) - 60, int(from.z) + 61, 4):
		for x in range(int(from.x) - 60, int(from.x) + 61, 4):
			var y: int = w.surface_y(x, z)
			if y <= w.sea_level or y + 8 >= w.size_y:
				continue
			var flat := true
			for dz in range(-4, 4):
				for dx in range(-4, 4):
					if w.surface_y(x + dx, z + dz) != y or w.get_cell(x + dx, y - 1, z + dz) != Mat.GRASS:
						flat = false
			if not flat:
				continue
			var n := 0
			for dz in range(-14, 15, 2):
				for dx in range(-20, 21, 2):
					for dy in range(4, 16, 2):
						if w.get_cell(x + dx, y + dy, z + dz) == Mat.LEAVES:
							n += 1
			if n > best_n:
				best_n = n
				best = Vector3i(x, y, z)
	for dz in range(-4, 4):
		for dx in range(-4, 4):
			var wall := dx == -4 or dx == 3 or dz == -4 or dz == 3
			var door := dz == 3 and (dx == -1 or dx == 0)
			for dy in 5:
				var m := maxi(Mat.index("materials:planks"), Mat.STONE) if dy == 4 or wall and not (door and dy < 2) else Mat.AIR
				w.set_cell(best.x + dx, best.y + dy, best.z + dz, m)
	# Bushes inside would hide the player.
	for c: Vector3i in w.bushes.keys():
		if absi(c.x - best.x) <= 5 and absi(c.z - best.z) <= 5:
			w.remove_bush(c)
	for dz in range(-8, 9, 8):
		for dx in range(-8, 9, 8):
			main.chunks.on_cell_changed(best + Vector3i(dx, 0, dz))
	return (Vector3(best) + Vector3(0.5, 0.0, 0.5)) * CELL


## The spot of flat grass near `at` (searched 60 cells round, then 120) at a forest's edge:
## the most trees behind it (north, drawn above it) and at its sides, none over it or
## within 24 cells south of it (crowns there are drawn over it in the 3/4 view), the ground
## 15 cells across and from 6 cells north to `front` + 8 south flat. For the cabin, and for
## a shot by a fire at the forest's edge (`edge`).
func forest_edge(w, at: Vector3, front := 4) -> Vector3i:
	var from := at / CELL
	var best := Vector3i(from.floor())
	var best_n := -1
	for reach in [60, 120]:
		for z in range(int(from.z) - reach, int(from.z) + reach + 1, 4):
			for x in range(int(from.x) - reach, int(from.x) + reach + 1, 4):
				var y: int = w.surface_y(x, z)
				if y <= w.sea_level or y + 12 >= w.size_y:
					continue
				# The ground flat grass; no crown over it or south of it.
				var ok := true
				for dz in range(-6, 8 + front):
					for dx in range(-7, 8):
						if w.surface_y(x + dx, z + dz) != y or w.get_cell(x + dx, y - 1, z + dz) != Mat.GRASS:
							ok = false
							break
					if not ok:
						break
				for dz in range(-8, 24 + front):
					if not ok:
						break
					for dx in range(-11, 12):
						if w.leaf_col(x + dx, z + dz) != 0:
							ok = false
							break
				if not ok:
					continue
				# The trees behind it (north, drawn above it) and at its sides.
				var n := 0
				for dz in range(-28, 9, 2):
					for dx in range(-26, 27, 2):
						if dz >= -8 and absi(dx) < 12:
							continue
						for dy in range(4, 16, 2):
							if w.get_cell(x + dx, y + dy, z + dz) == Mat.LEAVES:
								n += 1
				if n > best_n:
					best_n = n
					best = Vector3i(x, y, z)
		if best_n >= 0:
			break
	return best


## A modest log cabin (the presentation's home, 2026-12-08) on flat grass near `at` at a
## forest's edge: trees behind it and at its sides, none over it or south of it (crowns
## there would be drawn over the yard in the 3/4 view); 9×7 cells, log walls three high on a
## plank floor, a pitched roof of tiles (ramps up to a ridge along x, as the test manor's), log
## gables; in its south wall a door (open) and a window, a window in the east one; inside
## a bed, a table with a lit candle, a stool and a chest; a lantern by the door. Returns
## where the player stands: `front` cells south of the door. `size` other than 9×7 makes a home of that many
## cells (walls included) with nothing inside (the view in layers thins the roof over the room's back, «Срез за
## спиной»), and the player stands inside, in its middle, five cells from the south wall (the weekly video «Cosy home», 2026-12-18; things put round them).
func cabin(w, at: Vector3, front := 4, size := Vector2i(9, 7)) -> Vector3:
	var home := size != Vector2i(9, 7)
	var best := forest_edge(w, at, maxi(front, 4))
	var h := best.y
	var logs: int = maxi(Mat.index("materials:log_wall"), Mat.STONE)
	var planks: int = maxi(Mat.index("materials:planks"), Mat.STONE)
	var tiles: int = maxi(Mat.index("materials:roof_tiles"), Mat.STONE)
	var r := Rect2i(best.x - size.x / 2, best.z + 3 - size.y, size.x, size.y)
	# Bushes and young trees (no leaves in their columns) off the cabin and its yard.
	for c: Vector3i in w.bushes.keys():
		if c.x >= r.position.x - 3 and c.x <= r.end.x + 2 and c.z >= r.position.y - 3 and c.z <= r.end.y + front + 4:
			w.remove_bush(c)
	for key: Vector2i in w.trees.keys():
		if key.x >= r.position.x - 3 and key.x <= r.end.x + 2 and key.y >= r.position.y - 3 and key.y <= r.end.y + front + 4:
			w.remove_tree(key.x, key.y)
			# Its trunk too (the noted tree goes, its cells of log would stay as blocks).
			for y in range(h - 3, h + 16):
				if w.get_cell(key.x, y, key.y) == Mat.LOG:
					w.set_cell(key.x, y, key.y, Mat.AIR)
	# The yard before it and its sides cut short (as a sickle leaves it): tall grass round the
	# door would stand over the player and the fire, lit gold by them.
	for z in range(r.position.y - 3, r.end.y + front + 5):
		for x in range(r.position.x - 3, r.end.x + 3):
			var top: int = w.surface_y(x, z) - 1
			if Grass.has_tall(w, Vector3i(x, top, z)):
				w.set_turf(Vector3i(x, top, z), "")
	for z in range(r.position.y - 1, r.end.y + 1):
		for x in range(r.position.x - 1, r.end.x + 1):
			for y in range(h, h + 9):
				if w.get_cell(x, y, z) != Mat.AIR:
					w.set_cell(x, y, z, Mat.AIR)
	for z in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			w.set_cell(x, h - 1, z, planks)
			if x == r.position.x or x == r.end.x - 1 or z == r.position.y or z == r.end.y - 1:
				for y in range(h, h + 3):
					w.set_cell(x, y, z, logs)
	# The roof: from over the walls, a cell out round them, a cell up a cell in from the north
	# and the south to the ridge, a shell two cells thick, its top blocks ramps.
	var base := h + 3
	for z in range(r.position.y - 1, r.end.y + 1):
		var north := z - (r.position.y - 1)
		var south := r.end.y - z
		var form := WorldData.FORM_CUBE
		if north != south:
			form = WorldData.FORM_RAMP | (2 if north < south else 0) << 2
		var k := mini(mini(north, south), (r.size.y + 2) / 2 - 1)
		for x in range(r.position.x - 1, r.end.x + 1):
			var eaves := x == r.position.x - 1 or x == r.end.x
			var gable := x == r.position.x or x == r.end.x - 1
			if gable and z >= r.position.y and z < r.end.y and k > 1:
				for y in range(base, base + k - 1):
					w.set_cell(x, y, z, logs)
			for y in range(base + (k if eaves else maxi(k - 1, 0)), base + k + 1):
				w.set_cell(x, y, z, tiles)
			w.set_form(x, base + k, z, form)
	var p = main.session.placed
	var door := Vector3i(r.position.x + 2, h, r.end.y - 1)
	var openings: Array = [["tools:door", door, 0, 1, 2], ["tools:window_2x2", Vector3i(r.position.x + 5, h + 1, r.end.y - 1), 0, 2, 2],
			["tools:window_1x2", Vector3i(r.end.x - 1, h + 1, r.position.y + 3), 1, 1, 2]]
	if home:
		# A home's light: more windows in the south wall and two in each side wall (the north one is for things hung).
		openings = [["tools:door", door, 0, 1, 2]]
		for x in range(r.position.x + 5, r.end.x - 2, 4):
			openings.append(["tools:window_2x2", Vector3i(x, h + 1, r.end.y - 1), 0, 2, 2])
		for side in [r.position.x, r.end.x - 1]:
			for z in [r.position.y + 1, r.end.y - 4]:
				openings.append(["tools:window_2x2", Vector3i(side, h + 1, z), 1, 2, 2])
	for g: Array in openings:
		var c: Vector3i = g[1]
		for i in g[3]:
			for dy in g[4]:
				w.set_cell(c.x + (i if g[2] == 0 else 0), c.y + dy, c.z + (i if g[2] == 1 else 0), Mat.AIR)
		p.put(g[0], c, {"turn": g[2], "open": g[0] == "tools:door"})
	if home:
		level_bumps(w, Rect2i(best.x - 20, best.z - 8, 41, 40))
		redraw(best)
		return (Vector3(best.x, h, r.end.y - 5) + Vector3(0.5, 0.0, 0.5)) * CELL
	var inside := Vector3i(r.position.x + 1, h, r.position.y + 1)
	p.put("tools:wooden_bed", inside)
	p.put("tools:chest", inside + Vector3i(3, 0, 0))
	p.put("tools:table", inside + Vector3i(4, 0, 2), {"top": ["tools:table_candle", "tools:table_jug", "tools:table_bread", "tools:table_cups"], "top_lit": 1})
	p.put("tools:stool", inside + Vector3i(6, 0, 3), {"turn": 1})
	p.put_light("tools:lantern", door + Vector3i(-1, 0, 1))
	# The yard and the ground the view shows before the cabin trodden level: no lone bumps.
	level_bumps(w, Rect2i(best.x - 20, best.z - 8, 41, 40))
	redraw(best)
	return (Vector3(door) + Vector3(0.5, 0.0, 0.5 + front)) * CELL


## The ground round a house just laid at `best` drawn anew, whole chunks of it: a changed cell alone
## has only the columns beside it built again, and a wall's column by the door was left as grass.
func redraw(best: Vector3i) -> void:
	for dz in range(-8, 33, 8):
		for dx in range(-24, 25, 8):
			main.chunks.on_cell_changed(best + Vector3i(dx, 0, dz))
	var low := WorldData.chunk_key(best.x - 24, best.z - 8)
	var high := WorldData.chunk_key(best.x + 24, best.z + 32)
	for z in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			main.chunks.on_chunk_changed(Vector2i(x, z))


## A kitchen garden by a house (the always-on screen's shots): three wet beds of carrots `rows` long, a cell apart,
## from `at` east, its trees, bushes and tall grass gone.
func garden(w, at: Vector3i, rows := 6) -> void:
	var crop := "plants:carrot"
	var c: Dictionary = Plants.custom(crop)
	for key: Vector2i in w.trees.keys():
		if key.x >= at.x - 2 and key.x <= at.x + rows + 2 and key.y >= at.z - 2 and key.y <= at.z + 7:
			w.remove_tree(key.x, key.y)
	for b: Vector3i in w.bushes.keys():
		if b.x >= at.x - 1 and b.x <= at.x + rows + 1 and b.z >= at.z - 1 and b.z <= at.z + 6:
			w.remove_bush(b)
	for row in 3:
		for i in rows:
			var x := at.x + i
			var z := at.z + row * 2
			var top: int = w.surface_y(x, z) - 1
			w.set_turf(Vector3i(x, top, z), "")
			w.set_cell(x, top, z, Mat.BED_WET)
			if not c.is_empty():
				w.set_field(Vector3i(x, top, z), [crop, c.grow_days * 0.8, 1.0e9])
	for dx in range(-8, rows + 9, 8):
		main.chunks.on_cell_changed(at + Vector3i(dx, 0, 2))


## A hut of logs under a flat roof of tiles, 5×4 cells, north-west of `at` (the player's cell,
## its level the floor's top), and a stone tower 3×3 cells and 7 high north-east of it: the
## shot of the snow over the snow line (peak-hut), which lies on natural ground all year and
## on built cells only in winter.
func peak_hut(w, at: Vector3i) -> void:
	var logs: int = maxi(Mat.index("materials:log_wall"), Mat.STONE)
	var planks: int = maxi(Mat.index("materials:planks"), Mat.STONE)
	var tiles: int = maxi(Mat.index("materials:roof_tiles"), Mat.STONE)
	for z in range(at.z - 8, at.z - 2):
		for x in range(at.x - 6, at.x + 7):
			for y in range(at.y - 1, at.y + 10):
				w.set_cell(x, y, z, Mat.AIR)
	for z in range(at.z - 7, at.z - 3):
		for x in range(at.x - 5, at.x):
			w.set_cell(x, at.y - 1, z, planks)
			if x == at.x - 5 or x == at.x - 1 or z == at.z - 7 or z == at.z - 4:
				for y in range(at.y, at.y + 3):
					w.set_cell(x, y, z, logs)
	for z in range(at.z - 8, at.z - 2):
		for x in range(at.x - 6, at.x + 1):
			w.set_cell(x, at.y + 3, z, tiles)
	for z in range(at.z - 7, at.z - 4):
		for x in range(at.x + 2, at.x + 5):
			for y in range(at.y - 1, at.y + 6):
				w.set_cell(x, y, z, Mat.STONE)
	for z in range(at.z - 9, at.z - 1, 2):
		for x in range(at.x - 7, at.x + 8, 2):
			for y in range(at.y - 2, at.y + 8, 2):
				main.chunks.on_cell_changed(Vector3i(x, y, z))


## Lowers each lone bump in `area` (a column of natural ground one cell higher than all
## four around it, no tree, bush or thing on it) to the ground round it, its top kept
## (grass stays grass). Returns the columns lowered.
func level_bumps(w, area: Rect2i) -> Array[Vector2i]:
	var low: Array[Vector2i] = []
	for z in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var top: int = w.surface_y(x, z)
			var m: int = w.get_cell(x, top - 1, z)
			if not Mat.can_slope(m) or w.trees.has(Vector2i(x, z)) or w.bushes.has(Vector3i(x, top, z)) \
					or w.blockers.has(Vector3i(x, top, z)):
				continue
			var around := -1
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				around = maxi(around, w.surface_y(x + o.x, z + o.y))
			if around == top - 1:
				w.set_cell(x, top - 1, z, Mat.AIR)
				w.set_cell(x, top - 2, z, m)
				low.append(Vector2i(x, z))
	return low


## A stump on the ground in column `col`, where a tree was felled: the species of the tree
## standing nearest (an oak if none), its trunk's one cell of log at its foot (Growth.stump_look).
func stump(w, col: Vector2i) -> void:
	var species := -1
	var near := INF
	for key: Vector2i in w.trees.keys():
		var d := Vector2(key - col).length()
		if d < near and d < 40.0:
			near = d
			species = w.trees[key]
	if species < 0:
		species = maxi(0, Trees.index("plants:oak"))
	var h: int = w.surface_y(col.x, col.y)
	w.add_tree(col.x, col.y, species)
	w.set_cell(col.x, h, col.y, Mat.LOG)
	main.chunks.on_cell_changed(Vector3i(col.x, h, col.y))
	# Its chunk's trees laid again in 3D (an edit of cells alone leaves them as they were).
	main.chunks._apply_trees(WorldData.chunk_key(col.x, col.y))


## A cliff of the landscape's materials in layers north of the player on flat ground
## near `at`, twelve cells wide and five high, its face to the camera: turf over soil,
## then stone with veins of every ore, a lens of sand, one of clay and a block of brick
## in it, to look at how the materials meet on the sides of cells.
func strata(w, at: Vector3) -> Vector3:
	var spot := Vector3i((flat_near(w, at) / CELL).floor())
	var stone: int = Mat.STONE
	var rows := [Mat.GRASS, Mat.DIRT, stone, stone, stone]
	var veins := {}
	var ores := ["materials:copper_ore", "materials:iron_ore", "materials:tin_ore", "materials:gold_ore", "materials:silver_ore"]
	var spots := [[Vector2i(-5, 2), Vector2i(-4, 2), Vector2i(-4, 3)], [Vector2i(-1, 3), Vector2i(0, 3), Vector2i(0, 4)],
		[Vector2i(3, 2)], [Vector2i(5, 4), Vector2i(6, 4)], [Vector2i(1, 2)]]
	for k in ores.size():
		var m: int = Mat.index(ores[k])
		if m > 0:
			for o: Vector2i in spots[k]:
				veins[o] = m
	var lenses := [["resources:sand", [Vector2i(-6, 1), Vector2i(-5, 1), Vector2i(-6, 2)]],
		["resources:clay", [Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1)]], ["materials:brick", [Vector2i(-2, 4), Vector2i(-2, 3)]]]
	for l: Array in lenses:
		var m: int = Mat.index(l[0])
		if m > 0:
			for o: Vector2i in l[1]:
				veins[o] = m
	for dx in range(-6, 7):
		for row in rows.size():
			var m: int = veins.get(Vector2i(dx, row), rows[row])
			for dz in range(-6, -3):
				var c := spot + Vector3i(dx, 4 - row, dz)
				wall_cells.append([c, w.get_cell(c.x, c.y, c.z), w.is_natural(c.x, c.y, c.z)])
				w.set_cell(c.x, c.y, c.z, m)
				main.actions.cell_changed.emit(c)
	return (Vector3(spot) + Vector3(0.5, 0.0, 0.5)) * CELL


## Cracks every other built cell of a material that decays within 20 cells of `at`
## (building decay, WorldData.cracks) and draws their chunks again.
func crack_near(w, at: Vector3) -> void:
	var from := Vector3i((at / CELL).floor())
	var keys := {}
	for z in range(from.z - 20, from.z + 21):
		for x in range(from.x - 20, from.x + 21):
			for y in range(maxi(from.y - 4, 0), mini(from.y + 8, w.size_y)):
				var m: int = w.get_cell(x, y, z)
				if Mat.decays[m] > 0.0 and not w.is_natural(x, y, z) and (x + 2 * y + 3 * z) % 2 == 0:
					w.crack(Vector3i(x, y, z), m)
					keys[WorldData.chunk_key(x, z)] = true
	for key: Vector2i in keys:
		main.chunks.remesh_chunk(key)


## The buildings of the world left alone `stages` game days a stage of decay (Decay with
## Rules.building_decay_days 1, nobody near): they crack and fall as they would.
func age_near(stages: float) -> void:
	var s = main.session
	var each: float = s.rules.building_decay_days
	s.rules.building_decay_days = 1.0
	var n := 2000
	for i in n:
		s.decay.step(stages / n, [], s.decay.LOOK_EVERY + 0.01)
	# The last stage's work through every chunk due.
	for i in 20000:
		s.decay.step(0.0, [], s.decay.LOOK_EVERY + 0.01)
	s.rules.building_decay_days = each


## Short walls of every building material in a row on flat grass near `at`, each three
## cells long and three high on a floor of its own laid flush with the ground, the
## player in front of them (the building stage, materials as cells), and stairs.
func walls(w, at: Vector3) -> Vector3:
	var spot := Vector3i((flat_near(w, at) / CELL).floor())
	var names := ["core:stone", "materials:planks", "materials:brick", "materials:log_wall", "materials:wattle", "materials:cut_stone"]
	for i in names.size():
		var m: int = Mat.index(names[i])
		if m <= 0:
			continue
		var x0 := spot.x - 11 + i * 4
		for dx in 3:
			for dz in range(-3, 0):
				w.set_cell(x0 + dx, spot.y - 1, spot.z + dz, m)
			for dy in 3:
				w.set_cell(x0 + dx, spot.y + dy, spot.z - 4, m)
	# A flight of stairs two wide west of them, three steps up to a landing of planks,
	# planks under each, and a lone stairs turned to rise east before it.
	var planks: int = maxi(Mat.index("materials:planks"), Mat.STONE)
	var x1 := spot.x - 15
	for x in [x1, x1 + 1]:
		for i in 3:
			for y in range(spot.y, spot.y + i):
				w.set_cell(x, y, spot.z - 1 - i, planks)
			main.session.placed.put("tools:stairs", Vector3i(x, spot.y + i, spot.z - 1 - i))
		for z in range(spot.z - 6, spot.z - 3):
			for y in range(spot.y, spot.y + 3):
				w.set_cell(x, y, z, planks)
	main.session.placed.put("tools:stairs", Vector3i(x1 + 3, spot.y, spot.z), {"turn": 1})
	# West of the stairs a wall of planks with a door shut, one open and a window.
	for x in range(x1 - 9, x1 - 1):
		for y in 3:
			var gap := (x == x1 - 7 or x == x1 - 4) and y < 2 or x == x1 - 2 and y == 1
			w.set_cell(x, spot.y + y, spot.z - 4, Mat.AIR if gap else planks)
	main.session.placed.put("tools:door", Vector3i(x1 - 7, spot.y, spot.z - 4))
	main.session.placed.put("tools:door", Vector3i(x1 - 4, spot.y, spot.z - 4), {"open": true})
	main.session.placed.put("tools:window", Vector3i(x1 - 2, spot.y + 1, spot.z - 4))
	for c: Vector3i in w.bushes.keys():
		if absi(c.x - spot.x) <= 26 and c.z >= spot.z - 7 and c.z <= spot.z + 2:
			w.remove_bush(c)
	for dx in range(-32, 17, 8):
		main.chunks.on_cell_changed(spot + Vector3i(dx, 0, -2))
	return (Vector3(spot) + Vector3(-6.5, 0.0, 2.5)) * CELL


## Blocks of material `id` by their age on flat ground near `at` (wear growing with the days,
## WorldData.built; building decay's crack steps, WorldData.cracks): from the west, pieces two
## cells wide and deep, three high, built 0, 15, 30, 45 and 60 game days ago, one of no known
## day (an old save's), then cracked at steps 1, 2 and 3. The day of now is 300. Returns where
## the player stands: south of the middle.
func aging(w, at: Vector3, id: String) -> Vector3:
	var spot := Vector3i((flat_near(w, at) / CELL).floor())
	var m: int = maxi(Mat.index(id), Mat.STONE)
	var today := 300
	for c in [main.session.clock, main.clock]:
		if c != null:
			c.day = today
	w.build_day = today
	var ages := [0, 15, 30, 45, 60, -1, 60, 60, 60]
	for i in ages.size():
		var x0 := spot.x - 13 + i * 3
		for dx in 2:
			for dz in range(-5, -3):
				for dy in 3:
					var c := Vector3i(x0 + dx, spot.y + dy, spot.z + dz)
					w.set_cell(c.x, c.y, c.z, m)
					var key := WorldData.chunk_key(c.x, c.z)
					if ages[i] < 0:
						w.built.get(key, {}).erase(c)
					else:
						w.built[key][c] = today - int(ages[i])
					if i >= 6:
						w.crack(c, m, i - 5)
	for c: Vector3i in w.bushes.keys():
		if absi(c.x - spot.x) <= 20 and c.z >= spot.z - 7 and c.z <= spot.z + 2:
			w.remove_bush(c)
	for dx in range(-16, 17, 8):
		main.chunks.on_cell_changed(spot + Vector3i(dx, 0, -4))
	return (Vector3(spot) + Vector3(0.5, 0.0, 1.5)) * CELL


## A cellar dug `depth` cells into flat ground (backlog 2g item 8): a room six cells by five
## under a ceiling of planks at the ground's level, a chest and a cellar bin at its north
## wall (or, `open`, the two on the open ground beside the spot, nothing dug). Returns where
## the player stands: on the room's floor south of them.
func cellar(w, at: Vector3, depth := 6, open := false) -> Vector3:
	var spot := Vector3i((flat_near(w, at) / CELL).floor())
	var planks: int = maxi(Mat.index("materials:planks"), Mat.STONE)
	var x0 := spot.x - 3
	var z0 := spot.z - 2
	var floor_y := spot.y if open else spot.y - depth
	if not open:
		for z in range(z0, z0 + 5):
			for x in range(x0, x0 + 6):
				for y in range(floor_y, spot.y):
					w.set_cell(x, y, z, planks if y == spot.y - 1 else Mat.AIR)
	var p = main.session.placed
	p.put("tools:chest", Vector3i(x0, floor_y, z0))
	p.put("tools:cellar_bin", Vector3i(x0 + 3, floor_y, z0))
	return Vector3(x0 + 2.5, floor_y, z0 + 3.5) * CELL


## Doors and windows of every size in a brick wall on flat ground near `at`, from the
## west: a door 2×3, a door 2×2 open, a door 1×2, windows 1×2, 2×1, 2×2 and 3×2; before
## its east end a fireplace burning, a wide cupboard, a barrel and a cupboard. Returns
## where the player stands: in the middle, or by the cupboards with `by_storage`.
func openings(w, at: Vector3, by_storage := false) -> Vector3:
	var spot := Vector3i((flat_near(w, at) / CELL).floor())
	var brick: int = maxi(Mat.index("materials:brick"), Mat.STONE)
	var x0 := spot.x - 15
	var z := spot.z - 4
	# [item, first x, cells wide, from level, cells high, open]
	var gaps := [["tools:door_2x3", 0, 2, 0, 3, false], ["tools:door_2x2", 3, 2, 0, 2, true], ["tools:door", 6, 1, 0, 2, false],
		["tools:window_1x2", 8, 1, 1, 2, false], ["tools:window_2x1", 10, 2, 2, 1, false],
		["tools:window_2x2", 13, 2, 1, 2, false], ["tools:window_3x2", 16, 3, 1, 2, false]]
	for x in range(x0 - 1, x0 + 31):
		for dz in range(-3, 4):
			for y in range(spot.y, spot.y + 5):
				if w.get_cell(x, y, z + dz) != Mat.AIR:
					w.set_cell(x, y, z + dz, Mat.AIR)
		if x > x0 + 20:
			continue
		for y in 4:
			var gap := false
			for g: Array in gaps:
				gap = gap or x >= x0 + g[1] and x < x0 + g[1] + g[2] and y >= g[3] and y < g[3] + g[4]
			if not gap:
				w.set_cell(x, spot.y + y, z, brick)
	var p = main.session.placed
	for g: Array in gaps:
		p.put(g[0], Vector3i(x0 + g[1], spot.y + g[3], z), {"open": g[5]})
	for x in range(x0 + 21, x0 + 31):
		for y in 3:
			w.set_cell(x, spot.y + y, z, brick)
	p.put("tools:fireplace", Vector3i(x0 + 21, spot.y, z + 1), {"fuel": 2400.0})
	p.put("tools:wide_cupboard", Vector3i(x0 + 24, spot.y, z + 1))
	p.put("tools:barrel", Vector3i(x0 + 26, spot.y, z + 1))
	p.put("tools:cupboard", Vector3i(x0 + 27, spot.y, z + 1))
	if by_storage:
		# The other storage, each with its own picture on its strip in the bag's list.
		p.put("tools:brine_tub", Vector3i(x0 + 28, spot.y, z + 1))
		p.put("tools:iron_safe", Vector3i(x0 + 29, spot.y, z + 1))
		p.put("tools:trap", Vector3i(x0 + 30, spot.y, z + 1))
	for c: Vector3i in w.bushes.keys():
		if c.x >= x0 - 2 and c.x <= x0 + 32 and absi(c.z - z) <= 4:
			w.remove_bush(c)
	for dx in range(-16, 33, 8):
		main.chunks.on_cell_changed(Vector3i(x0 + dx, spot.y, z))
	if by_storage:
		return (Vector3(x0 + 25, spot.y, z + 3) + Vector3(0.5, 0.0, 0.5)) * CELL
	return (Vector3(x0 + 15, spot.y, z + 5) + Vector3(0.5, 0.0, 0.5)) * CELL


## Fences and the rest of stage 1's building near `at`, on flat ground: a pen of fence
## 8×6 with a wicket open in its south side and a gate shut in its east side; west of it a
## brick wall with the big gates 3×3, the west ones shut; east of it a wall four high with
## a ladder up it, and a deck of planks on it with a hatch open and a wide one shut.
## Returns where the player stands: south of the pen.
func fences(w, at: Vector3) -> Vector3:
	var spot := Vector3i((flat_near(w, at) / CELL).floor())
	var brick: int = maxi(Mat.index("materials:brick"), Mat.STONE)
	var planks: int = maxi(Mat.index("materials:planks"), Mat.STONE)
	var p = main.session.placed
	var y := spot.y
	for x in range(spot.x - 16, spot.x + 18):
		for z in range(spot.z - 12, spot.z + 4):
			for dy in 8:
				if w.get_cell(x, y + dy, z) != Mat.AIR:
					w.set_cell(x, y + dy, z, Mat.AIR)
	# The pen: x -4..3, z -9..-4, on trodden bare ground (tall grass hid the fence).
	var a := Vector2i(spot.x - 4, spot.z - 9)
	var b := Vector2i(spot.x + 3, spot.z - 4)
	for x in range(a.x - 2, b.x + 3):
		for z in range(a.y - 2, b.y + 4):
			if w.get_cell(x, y - 1, z) == Mat.GRASS:
				w.set_cell(x, y - 1, z, Mat.DIRT)
	for x in range(a.x, b.x + 1):
		for z in range(a.y, b.y + 1):
			if x != a.x and x != b.x and z != a.y and z != b.y:
				continue
			if z == b.y and x == spot.x - 1 or x == b.x and (z == a.y + 2 or z == a.y + 3):
				continue
			p.put("tools:fence", Vector3i(x, y, z), {"turn": 0 if z == a.y or z == b.y else 1})
	p.put("tools:wicket", Vector3i(spot.x - 1, y, b.y), {"turn": 0, "open": true})
	p.put("tools:gate", Vector3i(b.x - 1, y, a.y + 2), {"turn": 3})
	# The barn wall to the west with the big gates.
	var wx := spot.x - 15
	for x in range(wx, wx + 8):
		for dy in 4:
			var gap := x >= wx + 2 and x < wx + 5 and dy < 3
			if not gap:
				w.set_cell(x, y + dy, spot.z - 6, brick)
	p.put("tools:door_3x3", Vector3i(wx + 2, y, spot.z - 6))
	# The wall to the east, four high, a deck of planks on it to the north, a ladder up it.
	var ex := spot.x + 8
	for x in range(ex, ex + 7):
		for z in range(spot.z - 9, spot.z - 4):
			for dy in 4:
				var edge := z == spot.z - 5 or x == ex or x == ex + 6 or z == spot.z - 9
				if edge or dy == 3:
					w.set_cell(x, y + dy, z, planks if dy == 3 else brick)
	p.put("tools:hatch", Vector3i(ex + 2, y + 3, spot.z - 7), {"turn": 0, "open": true})
	w.set_cell(ex + 2, y + 3, spot.z - 7, Mat.AIR)
	for c: Vector3i in [Vector3i(ex + 4, y + 3, spot.z - 8), Vector3i(ex + 5, y + 3, spot.z - 8),
			Vector3i(ex + 4, y + 3, spot.z - 7), Vector3i(ex + 5, y + 3, spot.z - 7)]:
		w.set_cell(c.x, c.y, c.z, Mat.AIR)
	p.put("tools:hatch_2x2", Vector3i(ex + 4, y + 3, spot.z - 8))
	for dy in 4:
		p.put("tools:ladder", Vector3i(ex + 3, y + dy, spot.z - 4))
	for c: Vector3i in w.bushes.keys():
		if c.x >= spot.x - 17 and c.x <= spot.x + 18 and c.z >= spot.z - 12 and c.z <= spot.z + 4:
			w.remove_bush(c)
	for dx in range(-16, 25, 8):
		for dz in [-8, 0]:
			main.chunks.on_cell_changed(Vector3i(spot.x + dx, y, spot.z + dz))
	return (Vector3(spot) + Vector3(0.5, 0.0, 1.5)) * CELL


## Signs near `at` on flat ground (decision 183): a board on a brick wall to the north, a
## sign written south-west of it and a signpost south-east of that pointing on; the
## sign's cell is kept in sign_cell. Returns where the player stands: by the board when
## `near` is "board", on the cleared ground with no signs when "none", by a cross where
## someone died (Placed.put_grave) and no signs when "grave", else between the sign and the signpost (their text is read within
## Placed.SIGN_READ cells).
func signs(w, at: Vector3, near := "posts") -> Vector3:
	var spot := Vector3i((flat_near(w, at) / CELL).floor())
	var brick: int = maxi(Mat.index("materials:brick"), Mat.STONE)
	var p = main.session.placed
	var y := spot.y
	for x in range(spot.x - 8, spot.x + 9):
		for z in range(spot.z - 10, spot.z + 6):
			for dy in 6:
				if w.get_cell(x, y + dy, z) != Mat.AIR:
					w.set_cell(x, y + dy, z, Mat.AIR)
			if w.get_cell(x, y - 1, z) == Mat.GRASS:
				w.set_cell(x, y - 1, z, Mat.DIRT)
	for x in range(spot.x - 3, spot.x + 4):
		for dy in 3:
			w.set_cell(x, y + dy, spot.z - 7, brick)
	if near == "grave":
		p.put_grave((Vector3(spot) + Vector3(0.5, 0.0, -1.5)) * CELL, {"name": "Тихон", "cause": "cold", "day": 12,
			"days": 3.4, "life": {"walked": 4650.0, "trees": 23.0, "built": 140.0, "dug": 60.0, "jumps": 12.0}})
		for dx in range(-8, 9, 8):
			for dz in [-8, 0]:
				main.chunks.on_cell_changed(Vector3i(spot.x + dx, y, spot.z + dz))
		return (Vector3(spot) + Vector3(0.5, 0.0, 1.0)) * CELL
	if near == "none":
		for dx in range(-8, 9, 8):
			for dz in [-8, 0]:
				main.chunks.on_cell_changed(Vector3i(spot.x + dx, y, spot.z + dz))
		return (Vector3(spot) + Vector3(0.5, 0.0, -2.5)) * CELL
	p.put("tools:notice_board", Vector3i(spot.x, y, spot.z - 6),
		{"text": "Правила лагеря:\nне рубить у ручья\nкостёр тушить на ночь\nсундук общий"})
	sign_cell = Vector3i(spot.x - 2, y, spot.z - 1)
	p.put("tools:sign", sign_cell, {"text": "Лагерь «Ручей»\nдобро пожаловать"})
	p.put("tools:signpost", Vector3i(spot.x + 2, y, spot.z + 2), {"text": "К озеру\n120 шагов"})
	for c: Vector3i in w.bushes.keys():
		if c.x >= spot.x - 9 and c.x <= spot.x + 9 and c.z >= spot.z - 11 and c.z <= spot.z + 6:
			w.remove_bush(c)
	for dx in range(-8, 9, 8):
		for dz in [-8, 0]:
			main.chunks.on_cell_changed(Vector3i(spot.x + dx, y, spot.z + dz))
	if near == "board":
		return (Vector3(spot) + Vector3(0.5, 0.0, -3.5)) * CELL
	return (Vector3(spot) + Vector3(0.5, 0.0, 1.0)) * CELL


## A shut room of brick 9×9 inside, three levels high under a roof, on flat ground near
## `at`: in its east wall from the north a window 1×2, a door 1×2 (open with `open_door`)
## and a window 2×2 (the door first, where the low morning sun lands in view, with
## `door_first`), so the sun shines in through the windows and not the shut door; with
## `lamps` a lantern stands outside before each of them. Returns where the player
## stands: inside, by the west wall.
func lit_room(w, at: Vector3, open_door := false, lamps := false, door_first := false) -> Vector3:
	var spot := Vector3i((flat_near(w, at) / CELL).floor())
	var brick: int = maxi(Mat.index("materials:brick"), Mat.STONE)
	var a := spot + Vector3i(-4, 0, -4)
	var east := a.x + 9
	# [item, first z, cells wide, from level, cells high]
	var gaps := [["tools:window_1x2", 1, 1, 1, 2], ["tools:door", 4, 1, 0, 2], ["tools:window_2x2", 7, 2, 1, 2]]
	if door_first:
		gaps = [["tools:door", 1, 1, 0, 2], ["tools:window_1x2", 4, 1, 1, 2], ["tools:window_2x2", 7, 2, 1, 2]]
	# Clear of trees far to the east and the south, where the morning sun comes from.
	for x in range(a.x - 4, a.x + 30):
		for z in range(a.z - 4, a.z + 30):
			for y in range(a.y, a.y + 24):
				var inside := x >= a.x - 1 and x <= east and z >= a.z - 1 and z <= a.z + 9
				var wall := x == a.x - 1 or x == east or z == a.z - 1 or z == a.z + 9
				var m := Mat.AIR
				# The roof stops short of the east wall: the low sun comes in under its eave.
				if inside and y == a.y + 3 and x < east:
					m = brick
				elif inside and wall and y < a.y + 3:
					m = brick
					for g: Array in gaps:
						if x == east and z >= a.z + g[1] and z < a.z + g[1] + g[2] and y - a.y >= g[3] and y - a.y < g[3] + g[4]:
							m = Mat.AIR
				if w.get_cell(x, y, z) != m:
					w.set_cell(x, y, z, m)
	var p = main.session.placed
	for g: Array in gaps:
		# Turned a quarter back, the square's west column (its cells) stands in the wall.
		p.put(g[0], Vector3i(east, a.y + g[3], a.z + g[1]), {"turn": 3, "open": open_door and g[0] == "tools:door"})
		if lamps:
			p.put_light("tools:lantern", Vector3i(east + 1, a.y, a.z + g[1]))
	for c: Vector3i in w.bushes.keys():
		if c.x >= a.x - 6 and c.x <= a.x + 32 and c.z >= a.z - 6 and c.z <= a.z + 32:
			w.remove_bush(c)
	for dx in range(-8, 33, 8):
		for dz in range(-8, 33, 8):
			main.chunks.on_cell_changed(a + Vector3i(dx, 0, dz))
	return (Vector3(a.x + 2, a.y, a.z + 4) + Vector3(0.5, 0.0, 0.5)) * CELL


## Furniture on a floor of planks 10×7 on flat ground near `at`, low walls of planks on
## its west and north sides: a table with a stool each side, a bed, a cupboard and a
## barrel by the north wall, a rug in the middle. Returns where the player stands.
func furniture(w, at: Vector3) -> Vector3:
	var spot := Vector3i((flat_near(w, at) / CELL).floor())
	var planks: int = maxi(Mat.index("materials:planks"), Mat.STONE)
	var a := spot + Vector3i(-5, 0, -9)
	for x in range(a.x, a.x + 10):
		for z in range(a.z, a.z + 7):
			w.set_cell(x, a.y - 1, z, planks)
			for y in range(a.y, a.y + 3):
				if w.get_cell(x, y, z) != Mat.AIR:
					w.set_cell(x, y, z, Mat.AIR)
	for x in range(a.x - 1, a.x + 10):
		w.set_cell(x, a.y, a.z - 1, planks)
	for z in range(a.z - 1, a.z + 7):
		w.set_cell(a.x - 1, a.y, z, planks)
	var p = main.session.placed
	p.put("tools:wooden_bed", a + Vector3i(0, 0, 0))
	p.put("tools:cupboard", a + Vector3i(3, 0, 0))
	p.put("tools:barrel", a + Vector3i(4, 0, 0))
	p.put("tools:table", a + Vector3i(6, 0, 2))
	p.put("tools:stool", a + Vector3i(5, 0, 2), {"turn": 3})
	p.put("tools:stool", a + Vector3i(8, 0, 3), {"turn": 1})
	p.put("tools:rug", a + Vector3i(2, 0, 3))
	for c: Vector3i in w.bushes.keys():
		if c.x - spot.x >= -20 and c.x - spot.x <= 16 and absi(c.z - spot.z + 6) <= 10:
			w.remove_bush(c)
	for dx in range(-16, 17, 8):
		main.chunks.on_cell_changed(a + Vector3i(dx, 0, 2))
	return (Vector3(spot) + Vector3(0.5, 0.0, 0.5)) * CELL


## A room's corner for the build mode's touch shots (2026-11-26) on flat ground near `at`:
## a floor of planks 9×7 with the air over it cleared, a brick wall three high along its
## north side and another along its west side, no trees or bushes round. Returns where
## the player stands: in the room's south-east corner, so a thing pressed by either wall
## is pressed from aside.
func build_room(w, at: Vector3) -> Vector3:
	# Found once a run: built over, the ground there is no longer the flat found first.
	if not _room_found:
		_room_spot = Vector3i((flat_near(w, at) / CELL).floor())
		_room_found = true
	var spot := _room_spot
	var planks: int = maxi(Mat.index("materials:planks"), Mat.STONE)
	var brick: int = maxi(Mat.index("materials:brick"), Mat.STONE)
	var a := spot + Vector3i(-6, 0, -7)
	for x in range(a.x - 1, a.x + 10):
		for z in range(a.z - 1, a.z + 8):
			w.set_cell(x, a.y - 1, z, planks)
			for y in range(a.y, a.y + 5):
				if (z == a.z - 1 or x == a.x - 1) and y < a.y + 3:
					w.set_cell(x, y, z, brick)
				elif w.get_cell(x, y, z) != Mat.AIR:
					w.set_cell(x, y, z, Mat.AIR)
	for key: Vector2i in w.trees.keys():
		if absi(key.x - a.x - 4) < 24 and key.y - a.z > -30 and key.y - a.z < 24:
			w.remove_tree(key.x, key.y)
	for c: Vector3i in w.bushes.keys():
		if absi(c.x - a.x - 4) <= 16 and c.z - a.z >= -12 and c.z - a.z <= 14:
			w.remove_bush(c)
	for dx in range(-24, 25, 8):
		for dz in range(-24, 17, 8):
			main.chunks.on_cell_changed(a + Vector3i(4 + dx, 0, 3 + dz))
	return (Vector3(a + Vector3i(7, 0, 6)) + Vector3(0.5, 0.0, 0.5)) * CELL


## Lights hung on walls and from a ceiling (backlog 2з item 4) on flat ground near `at`: a floor of planks 9×5,
## log walls four high on its west, north and east sides, open to the south (the view), a plank ceiling one row
## deep along the north wall; torches and lanterns on the walls inside, lanterns under the ceiling's edge. Returns
## where the player stands, before the room.
func hung_room(w, at: Vector3) -> Vector3:
	var spot := Vector3i((flat_near(w, at) / CELL).floor())
	var planks: int = maxi(Mat.index("materials:planks"), Mat.STONE)
	var logs: int = maxi(Mat.index("materials:log_wall"), Mat.STONE)
	var a := spot + Vector3i(-4, 0, -6)
	for x in range(a.x - 1, a.x + 10):
		for z in range(a.z - 1, a.z + 9):
			w.set_cell(x, a.y - 1, z, planks if z < a.z + 5 else w.get_cell(x, a.y - 1, z))
			for y in range(a.y, a.y + 8):
				var m := Mat.AIR
				if z < a.z + 5 and (z == a.z - 1 or x == a.x - 1 or x == a.x + 9) and y < a.y + 4:
					m = logs
				elif z >= a.z - 1 and z <= a.z and x >= a.x - 1 and x <= a.x + 9 and y == a.y + 4:
					m = planks
				if w.get_cell(x, y, z) != m:
					w.set_cell(x, y, z, m)
	for key: Vector2i in w.trees.keys():
		if absi(key.x - a.x - 4) < 24 and key.y - a.z > -30 and key.y - a.z < 24:
			w.remove_tree(key.x, key.y)
	for c: Vector3i in w.bushes.keys():
		if absi(c.x - a.x - 4) <= 16 and c.z - a.z >= -12 and c.z - a.z <= 14:
			w.remove_bush(c)
	var p = main.session.placed
	# [item, cell from the room's north-west corner, hang]: 1 the wall to the north, 2 east, 4 west, 5 the ceiling.
	for h: Array in [["tools:torch", Vector3i(1, 1, 0), 1], ["tools:tar_torch", Vector3i(7, 1, 0), 1],
			["tools:lantern", Vector3i(4, 1, 0), 1], ["tools:oil_lamp", Vector3i(0, 1, 3), 4], ["tools:glow_lamp", Vector3i(8, 1, 3), 2],
			["tools:lantern", Vector3i(2, 3, 0), 5], ["tools:firefly_jar", Vector3i(6, 3, 0), 5]]:
		p.put_light(h[0], a + h[1], 0.0, 0, h[2])
	for dx in range(-24, 25, 8):
		for dz in range(-24, 17, 8):
			main.chunks.on_cell_changed(a + Vector3i(4 + dx, 0, 3 + dz))
	return (Vector3(a + Vector3i(4, 0, 7)) + Vector3(0.5, 0.0, 0.5)) * CELL


## The front of a house with a porch for what hangs (hanging baskets) on flat ground near `at`: a log wall ten cells
## wide and five high, a roof of planks four cells deep before it on four posts. `ceiling` are the items hung in a row from
## the porch's edge, `wall` those on the wall beside them. Returns where the player stands, before the porch.
func flower_porch(w, at: Vector3, ceiling: Array, wall: Array) -> Vector3:
	var spot := Vector3i((flat_near(w, at) / CELL).floor())
	var planks: int = maxi(Mat.index("materials:planks"), Mat.STONE)
	var logs: int = maxi(Mat.index("materials:log_wall"), Mat.STONE)
	var wide := 16
	var a := spot + Vector3i(-wide / 2, 0, -7)
	for x in range(a.x - 3, a.x + wide + 3):
		for z in range(a.z - 6, a.z + 12):
			for y in range(a.y, a.y + 9):
				var m := Mat.AIR
				var inside := x >= a.x and x < a.x + wide
				if inside and z < a.z and z >= a.z - 4 and y < a.y + 5:
					m = logs
				elif inside and z >= a.z - 4 and z < a.z + (2 if x < a.x + wide / 2 or wall.is_empty() else 0) and y == a.y + 5:
					m = planks
				if w.get_cell(x, y, z) != m:
					w.set_cell(x, y, z, m)
			if x >= a.x and x < a.x + wide and z >= a.z and z < a.z + 2:
				w.set_cell(x, a.y - 1, z, planks)
	for key: Vector2i in w.trees.keys():
		if absi(key.x - a.x - 8) < 24 and key.y - a.z > -30 and key.y - a.z < 24:
			w.remove_tree(key.x, key.y)
	for c: Vector3i in w.bushes.keys():
		if absi(c.x - a.x - 8) <= 18 and c.z - a.z >= -12 and c.z - a.z <= 14:
			w.remove_bush(c)
	var p = main.session.placed
	for i in ceiling.size():
		p.put_light(ceiling[i], a + Vector3i(1 + i * 3 if not wall.is_empty() else 1 + i * 2, 4, 1), 0.0, i, 5)
	for i in wall.size():
		p.put_light(wall[i], a + Vector3i(1 + wide / 2 + i * 3, 4, 0), 0.0, 0, 1)
	for dx in range(-24, 33, 8):
		for dz in range(-24, 25, 8):
			main.chunks.on_cell_changed(a + Vector3i(4 + dx, 0, 3 + dz))
	return (Vector3(a + Vector3i(wide / 2, 0, 6)) + Vector3(0.5, 0.0, 0.5)) * CELL


## A garden of living hedges on flat ground near `at`: `rows`, each [item, text (Hedges), day planted, the cells of it as [x, z]
## corners it goes by]; things of `more` [item, x, z, turn] after them. Returns where the player stands, `stand` from the corner.
func hedges(w, at: Vector3, rows: Array, more: Array, stand: Array) -> Vector3:
	var spot := Vector3i((flat_near(w, at) / CELL).floor())
	var a := spot + Vector3i(-14, 0, -9)
	for x in range(a.x - 6, a.x + 36):
		for z in range(a.z - 8, a.z + 28):
			for y in range(a.y, a.y + 9):
				if w.get_cell(x, y, z) != Mat.AIR:
					w.set_cell(x, y, z, Mat.AIR)
			if w.get_cell(x, a.y - 1, z) != Mat.GRASS:
				w.set_cell(x, a.y - 1, z, Mat.GRASS)
	for key: Vector2i in w.trees.keys():
		if absi(key.x - a.x - 14) < 46 and absi(key.y - a.z - 9) < 44:
			w.remove_tree(key.x, key.y)
	for e: Dictionary in main.session.placed.things.duplicate():
		if absi(e.cell.x - a.x - 14) < 34 and absi(e.cell.z - a.z - 9) < 32:
			main.session.placed._remove(e)
	for c: Vector3i in w.bushes.keys():
		if absi(c.x - a.x - 14) <= 24 and absi(c.z - a.z - 9) <= 20:
			w.remove_bush(c)
	var p = main.session.placed
	for r: Array in rows:
		var c := Vector2i(r[3][0][0], r[3][0][1])
		for corner: Array in r[3]:
			var to := Vector2i(corner[0], corner[1])
			while true:
				var cell := a + Vector3i(c.x, 0, c.y)
				if p.fence_at(cell).is_empty():
					p.put(r[0], cell, {"text": r[1], "set_day": r[2]})
				if c == to:
					break
				c += (to - c).sign()
	for m: Array in more:
		p.put(m[0], a + Vector3i(m[1], 0, m[2]), {"turn": m[3]})
	for dx in range(-48, 49, 16):
		for dz in range(-48, 49, 16):
			main.chunks.on_cell_changed(a + Vector3i(14 + dx, 0, 9 + dz))
	return (Vector3(a + Vector3i(stand[0], 0, stand[1])) + Vector3(0.5, 0.0, 0.5)) * CELL


## A vineyard on flat ground near `at`: a wall with lattices, three arbours beside it, before them a row of trellises, each with
## the vine of `vines` it comes to (texts of Vines, "" bare). Returns where the player stands, before the row.
func vineyard(w, at: Vector3, vines: Array) -> Vector3:
	var spot := Vector3i((flat_near(w, at) / CELL).floor())
	var logs: int = maxi(Mat.index("materials:log_wall"), Mat.STONE)
	var a := spot + Vector3i(-10, 0, -5)
	for x in range(a.x - 5, a.x + 27):
		for z in range(a.z - 8, a.z + 9):
			for y in range(a.y, a.y + 9):
				var m := logs if x >= a.x - 2 and x < a.x + 7 and z == a.z - 2 and y < a.y + 4 else Mat.AIR
				if w.get_cell(x, y, z) != m:
					w.set_cell(x, y, z, m)
			if w.get_cell(x, a.y - 1, z) != Mat.GRASS:
				w.set_cell(x, a.y - 1, z, Mat.GRASS)
	for key: Vector2i in w.trees.keys():
		if absi(key.x - a.x - 10) < 32 and absi(key.y - a.z) < 26:
			w.remove_tree(key.x, key.y)
	for c: Vector3i in w.bushes.keys():
		if absi(c.x - a.x - 10) <= 22 and absi(c.z - a.z) <= 14:
			w.remove_bush(c)
	var p = main.session.placed
	for i in 3:
		p.put("plants:grape_lattice", a + Vector3i(-2 + i * 3, 0, -1), {"text": vines[i % vines.size()], "turn": 0})
		p.put("plants:grape_arbour", a + Vector3i(8 + i * 5, 0, -2), {"text": vines[i % vines.size()]})
	for i in 10:
		p.put("plants:grape_trellis", a + Vector3i(i * 2, 0, 3), {"text": vines[i / 2 % vines.size()]})
	for dx in range(-24, 33, 8):
		for dz in range(-24, 25, 8):
			main.chunks.on_cell_changed(a + Vector3i(4 + dx, 0, 3 + dz))
	return (Vector3(a + Vector3i(10, 0, 5)) + Vector3(0.5, 0.0, 0.5)) * CELL


## A yard of little fruit trees in tubs on flat ground near `at`: rows of `rows` (each a list of a tub's id and its tree's text), and with
## `home` ([the same]) a room of logs behind them with those in it, a table, a chair and a bed. Returns where the player stands: in the
## room, or before the rows.
func tub_trees(w, at: Vector3, rows: Array, home: Array) -> Vector3:
	var spot := Vector3i((flat_near(w, at) / CELL).floor())
	var logs: int = maxi(Mat.index("materials:log_wall"), Mat.STONE)
	var planks: int = maxi(Mat.index("materials:planks"), Mat.STONE)
	var a := spot + Vector3i(-8, 0, -7)
	var room := Rect2i(a.x, a.z, 16, 9) if not home.is_empty() else Rect2i()
	for x in range(a.x - 14, a.x + 32):
		for z in range(a.z - 9, a.z + 20):
			var inside := room.has_point(Vector2i(x, z))
			var edge := inside and not room.grow(-1).has_point(Vector2i(x, z))
			for y in range(a.y, a.y + 9):
				var m := planks if inside and y == a.y + 3 else logs if edge and y < a.y + 3 else Mat.AIR
				if w.get_cell(x, y, z) != m:
					w.set_cell(x, y, z, m)
			if w.get_cell(x, a.y - 1, z) != (planks if inside else Mat.GRASS):
				w.set_cell(x, a.y - 1, z, planks if inside else Mat.GRASS)
	for key: Vector2i in w.trees.keys():
		if absi(key.x - a.x - 8) < 34 and absi(key.y - a.z) < 34:
			w.remove_tree(key.x, key.y)
	for c: Vector3i in w.bushes.keys():
		if absi(c.x - a.x - 8) <= 30 and absi(c.z - a.z) <= 26:
			w.remove_bush(c)
	var p = main.session.placed
	if not home.is_empty():
		p.put("tools:table", a + Vector3i(9, 0, 2), {"top": ["tools:table_candle", "tools:table_jug", "tools:table_bread", "tools:table_cups"], "top_lit": 1})
		p.put("tools:wooden_chair", a + Vector3i(8, 0, 2), {})
		p.put("tools:wooden_bed", a + Vector3i(1, 0, 1), {})
		for i in home.size():
			p.put(home[i][0], a + Vector3i(4 + i * 8, 0, 1), {"text": home[i][1]})
	for r in rows.size():
		for i in rows[r].size():
			p.put(rows[r][i][0], a + Vector3i(-8 + i * 4, 0, (11 if not home.is_empty() else 0) + r * 5), {"text": rows[r][i][1]})
	for dx in range(-24, 33, 8):
		for dz in range(-24, 25, 8):
			main.chunks.on_cell_changed(a + Vector3i(4 + dx, 0, 3 + dz))
	for x in room.size.x:
		for z in room.size.y:
			main.chunks.on_cell_changed(a + Vector3i(x, 3, z))
	return (Vector3(a + Vector3i(7, 0, 5 if not home.is_empty() else 8)) + Vector3(0.5, 0.0, 0.5)) * CELL


## A house of two floors for the build cut of the floors (2026-11-27) on flat ground near
## `at`: two rooms of brick 9×7, each five levels high as the build mode's room (a floor of
## planks, walls three high, a ceiling of planks), the upper one on the lower one's
## ceiling, a doorway in each south wall, a blueprint's ghost wall on the upper floor. The
## trees round stay (natural, never cut). Returns where the player stands: inside the
## lower room, or the upper one (`upper`). `sunk`: the lower floor lies in place of the
## ground's top cell, as the build mode lays a floor.
func two_floors(w, at: Vector3, upper := false, sunk := false) -> Vector3:
	# Found once a run, like build_room's.
	if not _house_found:
		_house_spot = Vector3i((flat_near(w, at) / CELL).floor())
		_house_found = true
	var spot := _house_spot
	var planks: int = maxi(Mat.index("materials:planks"), Mat.STONE)
	var brick: int = maxi(Mat.index("materials:brick"), Mat.STONE)
	var a := spot + Vector3i(-4, -1 if sunk else 0, -5)
	for x in range(a.x, a.x + 9):
		for z in range(a.z, a.z + 7):
			for y in range(a.y, a.y + 12):
				w.set_cell(x, y, z, Mat.AIR)
	for k in 2:
		var y0 := a.y + 5 * k
		for x in range(a.x, a.x + 9):
			for z in range(a.z, a.z + 7):
				w.set_cell(x, y0, z, planks)
				w.set_cell(x, y0 + 4, z, planks)
				var edge := x == a.x or x == a.x + 8 or z == a.z or z == a.z + 6
				var door := z == a.z + 6 and x == a.x + 4
				for y in range(y0 + 1, y0 + 4):
					if edge and not (door and y < y0 + 3):
						w.set_cell(x, y, z, brick)
	var plans = main.session.plans
	var ghost: Array = []
	for z in range(a.z + 1, a.z + 6):
		for y in range(a.y + 6, a.y + 9):
			var c := Vector3i(a.x + 4, y, z)
			plans.cells[c] = "materials:planks"
			ghost.append(c)
	plans.changed.emit(ghost, "materials:planks")
	for dx in range(-16, 17, 8):
		for dz in range(-16, 17, 8):
			main.chunks.on_cell_changed(a + Vector3i(4 + dx, 0, 3 + dz))
	return (Vector3(a + Vector3i(6, 6 if upper else 1, 4)) + Vector3(0.5, 0.0, 0.5)) * CELL


## The blueprint on flat ground near `at` (Plans): a room of planks 7×6 three levels high
## with its lowest level built, a floor's ghost inside, a brick wall's ghost to the east,
## a trench to dig south-east and a fence south-west.
## Returns where the player stands, south of the room.
func plan(w, at: Vector3) -> Vector3:
	var spot := Vector3i((flat_near(w, at) / CELL).floor())
	var plans = main.session.plans
	var a := spot + Vector3i(-4, 0, -9)
	var room := Plans.shape("square", a, a + Vector3i(6, 0, 5), 3, Vector2(spot.x, spot.z) * CELL)
	var planks: int = maxi(Mat.index("materials:planks"), Mat.STONE)
	var ghost: Array = []
	for c: Vector3i in room:
		if c.y == a.y:
			w.set_cell(c.x, c.y, c.z, planks)
		else:
			ghost.append(c)
			plans.cells[c] = "materials:planks"
	plans.changed.emit(ghost, "materials:planks")
	var floor := Plans.shape("plane", a + Vector3i(1, -1, 1), a + Vector3i(5, -1, 4), 1)
	for c: Vector3i in floor:
		plans.cells[c] = "materials:planks"
	plans.changed.emit(floor, "materials:planks")
	var wall := Plans.shape("line", a + Vector3i(9, 0, 0), a + Vector3i(9, 0, 5), 2)
	for c: Vector3i in wall:
		plans.cells[c] = "materials:brick"
	plans.changed.emit(wall, "materials:brick")
	# The forms of built blocks (WorldData.forms) west of the room: a flight of stairs
	# rising east on stone, ramps rising north, upturned ramps over a plank wall, and the
	# ghost of a flight of ramps.
	var stone := Mat.STONE
	for i in 3:
		for z in range(1, 4):
			var c := a + Vector3i(-12 + i, i, z)
			for y in range(a.y, c.y):
				w.set_cell(c.x, y, c.z, stone)
			w.set_cell(c.x, c.y, c.z, planks)
			w.set_form(c.x, c.y, c.z, WorldData.FORM_STAIRS | 1 << 2)
	for x in range(-12, -9):
		var c := a + Vector3i(x, 0, 5)
		w.set_cell(c.x, c.y, c.z, stone)
		w.set_form(c.x, c.y, c.z, WorldData.FORM_RAMP)
		for y in 2:
			w.set_cell(c.x, c.y + y, c.z + 2, planks)
		w.set_cell(c.x, c.y + 2, c.z + 1, planks)
		w.set_form(c.x, c.y + 2, c.z + 1, WorldData.FORM_UPPER | 2 << 2)
	var ramps: Array = []
	for i in 3:
		var c := a + Vector3i(-7, i, -2 + i)
		ramps.append(c)
		plans.cells[c] = "materials:planks"
		plans.forms[c] = WorldData.FORM_RAMP | 2 << 2
	plans.changed.emit(ramps, "materials:planks")
	# Ground to dig out (Plans.CUT) south-east of the room, a trench two deep, and the
	# ghost of a fence south-west of it.
	var trench: Array = []
	for x in range(2, 6):
		for z in range(-3, -1):
			for y in range(1, 3):
				var c := spot + Vector3i(x, -y, z)
				trench.append(c)
				plans.cells[c] = Plans.CUT
	plans.changed.emit(trench, Plans.CUT)
	var fence: Array = []
	for i in 4:
		for c: Vector3i in [spot + Vector3i(-9 + i, 0, -2), spot + Vector3i(-9, 0, -2 + i)]:
			fence.append(c)
			plans.cells[c] = "tools:fence"
	plans.changed.emit(fence, "tools:fence")
	for c: Vector3i in w.bushes.keys():
		if c.x - spot.x >= -20 and c.x - spot.x <= 16 and absi(c.z - spot.z + 6) <= 10:
			w.remove_bush(c)
	for dx in range(-16, 17, 8):
		main.chunks.on_cell_changed(a + Vector3i(dx, 0, 2))
	return (Vector3(spot) + Vector3(0.5, 0.0, 0.5)) * CELL


## The forms of built blocks (WorldData.forms) on flat ground near `at`: a row of
## stairs, of ramps and of upturned ramps (over a stone each), each facing north, east,
## south and west, and a flight of stairs and one of ramps going up north. Returns where
## the player stands, south of them.
func forms(w, at: Vector3, only := 0) -> Vector3:
	var spot := Vector3i((flat_near(w, at) / CELL).floor())
	var planks: int = maxi(Mat.index("materials:planks"), Mat.STONE)
	var stone := Mat.STONE
	for c: Vector3i in w.bushes.keys():
		if absi(c.x - spot.x) <= 14 and absi(c.z - spot.z + 6) <= 10:
			w.remove_bush(c)
	# A stone floor under them, so no grass hides them.
	for z in range(-12, 0):
		for x in range(-10, 9):
			w.set_cell(spot.x + x, spot.y - 1, spot.z + z, stone)
	var kinds := [WorldData.FORM_STAIRS, WorldData.FORM_RAMP, WorldData.FORM_UPPER]
	if only != 0:
		kinds = [only]
	for r in kinds.size():
		for side in 4:
			var c := spot + Vector3i(-8 + 2 * side, 0, -10 + 3 * r)
			if kinds[r] == WorldData.FORM_UPPER:
				w.set_cell(c.x, c.y, c.z, stone)
				c.y += 1
			w.set_cell(c.x, c.y, c.z, planks)
			w.set_form(c.x, c.y, c.z, kinds[r] | side << 2)
	for f in (2 if only == 0 else 0):
		for i in 3:
			for x in 2:
				var c := spot + Vector3i(2 + 3 * f + x, i, -4 - i)
				for y in range(spot.y, c.y):
					w.set_cell(c.x, y, c.z, stone)
				w.set_cell(c.x, c.y, c.z, planks if f == 0 else stone)
				w.set_form(c.x, c.y, c.z, WorldData.FORM_STAIRS if f == 0 else WorldData.FORM_RAMP)
	for dx in range(-16, 17, 8):
		for dz in [-8, 0]:
			main.chunks.on_cell_changed(spot + Vector3i(dx, 0, dz))
	return (Vector3(spot) + Vector3(0.5, 0.0, 0.5)) * CELL


## Blocks of stone round the campfire whose north-west cell is `fire`, kept in
## wall_cells to be taken away again: a wall two high to the south-west, a low wall to
## the south-east, a pillar three high to the north-east and a lone block to the
## north-west.
func fire_blocks(w, fire: Vector3i) -> void:
	var cells := []
	for x in range(fire.x - 7, fire.x - 3):
		for y in 2:
			cells.append(Vector3i(x, fire.y + y, fire.z + 4))
	for x in range(fire.x + 3, fire.x + 6):
		cells.append(Vector3i(x, fire.y, fire.z + 6))
	for y in 3:
		cells.append(Vector3i(fire.x + 6, fire.y + y, fire.z - 3))
	cells.append(Vector3i(fire.x - 3, fire.y, fire.z - 4))
	for c: Vector3i in cells:
		wall_cells.append([c, w.get_cell(c.x, c.y, c.z), w.is_natural(c.x, c.y, c.z)])
		w.set_cell(c.x, c.y, c.z, Mat.STONE)
		w.set_natural(c.x, c.y, c.z, false)
		main.actions.cell_changed.emit(c)


## A room of stone round the campfire whose north-west cell is `fire`, with no roof: walls three high, 10 by 10
## cells inside, kept in wall_cells to be taken away again (no light of a fire or a torch passes them).
func fire_room(w, fire: Vector3i) -> void:
	for x in range(fire.x - 5, fire.x + 7):
		for z in range(fire.z - 5, fire.z + 7):
			if x != fire.x - 5 and x != fire.x + 6 and z != fire.z - 5 and z != fire.z + 6:
				continue
			for y in 3:
				var c := Vector3i(x, fire.y + y, z)
				wall_cells.append([c, w.get_cell(c.x, c.y, c.z), w.is_natural(c.x, c.y, c.z)])
				w.set_cell(c.x, c.y, c.z, Mat.STONE)
				w.set_natural(c.x, c.y, c.z, false)
				main.actions.cell_changed.emit(c)


## Puts back the cells in wall_cells one by one.
func unwall_cells(w) -> void:
	for c in wall_cells:
		w.set_cell(c[0].x, c[0].y, c[0].z, c[1])
		w.set_natural(c[0].x, c[0].y, c[0].z, c[2])
		main.actions.cell_changed.emit(c[0])
	wall_cells.clear()


func wall(w, at: Vector3i, north := false) -> void:
	for z in (range(at.z - 2, at.z) if north else range(at.z + 2, at.z + 4)):
		for x in range(at.x - 5, at.x + 6):
			for y in range(at.y, at.y + 3):
				wall_cells.append([Vector3i(x, y, z), w.get_cell(x, y, z), w.is_natural(x, y, z)])
				w.set_cell(x, y, z, Mat.STONE)
				w.set_natural(x, y, z, false)
	wall_changed(at)


func unwall(w, at: Vector3i) -> void:
	for c in wall_cells:
		w.set_cell(c[0].x, c[0].y, c[0].z, c[1])
		w.set_natural(c[0].x, c[0].y, c[0].z, c[2])
	wall_cells.clear()
	wall_changed(at)
	main.roof.build(w)


## Raises stone `depth` cells high all round `at` but for a pit of 7 by 5 cells it stands
## in (kept in wall_cells), as if the player had dug it out.
func pit_round(w, at: Vector3i, depth: int) -> void:
	for x in range(at.x - 14, at.x + 15):
		for z in range(at.z - 14, at.z + 15):
			if absi(x - at.x) <= 3 and absi(z - at.z) <= 2:
				continue
			for y in range(at.y, at.y + depth):
				wall_cells.append([Vector3i(x, y, z), w.get_cell(x, y, z), w.is_natural(x, y, z)])
				w.set_cell(x, y, z, Mat.STONE)
	for x in range(at.x - 16, at.x + 17, 8):
		for z in range(at.z - 16, at.z + 17, 8):
			main.chunks.on_cell_changed(Vector3i(x, at.y, z))


## Digs a trench three cells wide and four deep running north to south through `at`
## (kept in wall_cells to be filled again) and returns the spot on its floor.
func trench(w, at: Vector3i) -> Vector3:
	for z in range(at.z - 10, at.z + 11):
		for x in range(at.x - 1, at.x + 2):
			for y in range(at.y - 4, at.y):
				wall_cells.append([Vector3i(x, y, z), w.get_cell(x, y, z), w.is_natural(x, y, z)])
				w.set_cell(x, y, z, Mat.AIR)
	for z in range(at.z - 16, at.z + 17, 8):
		wall_changed(Vector3i(at.x, at.y, z - 2))
	main.roof.build(w)
	return Vector3(at.x + 0.5, at.y - 4, at.z + 0.5) * CELL


## Hollows a room seven cells across and two high in the rock with its floor at `at`
## (kept in wall_cells to be filled again): a cave round the player.
func room(w, at: Vector3i) -> void:
	for z in range(at.z - 3, at.z + 4):
		for x in range(at.x - 3, at.x + 4):
			for y in range(at.y, at.y + 2):
				wall_cells.append([Vector3i(x, y, z), w.get_cell(x, y, z), w.is_natural(x, y, z)])
				w.set_cell(x, y, z, Mat.AIR)
	wall_changed(Vector3i(at.x, at.y, at.z))
	main.roof.build(w)


func wall_changed(at: Vector3i) -> void:
	for x in range(at.x - 8, at.x + 9, 8):
		for dz in [-2, 2]:
			main.chunks.on_cell_changed(Vector3i(x, at.y, at.z + dz))


func lab(w, at: Vector3i) -> void:
	var h := at.y
	for z in range(at.z - 18, at.z + 20):
		for x in range(at.x - 28, at.x + 30):
			var lx := x - at.x
			var lz := z - at.z
			var top := h
			var water := -1
			if lx - lz >= 8 and lx - lz <= 13:
				top = h - 8
				water = h - 5
			elif lx + lz >= 18 and lx + lz <= 21 and lx < 20:
				top = h - 4
				water = h - 3
			elif lx >= -24 and lx <= -11 and lz >= -14 and lz <= -3 and not (lx >= -16 and lz <= -9):
				top = h + 4
			elif (lz == 8 or lz == 9) and lx >= -24 and lx <= -3 or (lx == -4 or lx == -3) and lz >= 8 and lz <= 17:
				top = h - 4
			for y in w.size_y:
				var m := Mat.AIR
				if y < top:
					m = Mat.STONE if top > h or y < top - 4 else Mat.DIRT
					if y == top - 1 and top <= h:
						m = Mat.GRASS
				elif y <= water:
					m = Mat.WATER
				w.set_cell(x, y, z, m)
				w.set_natural(x, y, z, true)
	for z in range(at.z - 22, at.z + 25, 8):
		for x in range(at.x - 32, at.x + 35, 8):
			main.chunks.on_cell_changed(Vector3i(x, h, z))
	main.player.position = Vector3(at.x + 0.5, h, at.z + 0.5) * CELL


## A flat meadow at `at` with trees of every species: oaks in the back row (some go
## bare in winter, the others keep their leaves), spruces of three sizes in front,
## bushes of every type between them.
## Grown once; later grove shots reuse it.
func grove(w, at: Vector3i) -> void:
	var h := at.y
	var oaks := [-24, -8, 8, 24]
	var spruces := [-16, 0, 16]
	if w.get_cell(at.x, h - 1, at.z - 30) != Mat.GRASS or w.get_cell(at.x, h, at.z - 30) != Mat.AIR:
		for z in range(at.z - 34, at.z + 30):
			for x in range(at.x - 44, at.x + 46):
				for y in w.size_y:
					var m := Mat.AIR
					if y < h:
						m = Mat.GRASS if y == h - 1 else Mat.DIRT
					w.set_cell(x, y, z, m)
					w.set_natural(x, y, z, true)
		for key: Vector2i in w.trees.keys():
			if absi(key.x - at.x) < 52 and absi(key.y - at.z) < 40:
				w.remove_tree(key.x, key.y)
		for b: Vector3i in w.bushes.keys():
			if absi(b.x - at.x) <= 46 and absi(b.z - at.z) <= 36:
				w.remove_bush(b)
		# Bushes of every type in turn in a row before the spruces, blueberries between
		# them.
		var k := 0
		for dx in range(-21, 22, 6):
			Growth.place_bush(w, at.x + dx, h, at.z + 10 + (k % 2), k % Bushes.TYPES.size())
			k += 1
		for dx in [-9, -7, 7, 9]:
			Growth.place_bush(w, at.x + dx, h, at.z + 4 + absi(dx) % 3, Bushes.first(true, 1))
		# Oaks that go bare in winter and oaks that keep their leaves, in turn.
		for i in oaks.size():
			var x: int = (at.x + oaks[i]) | 1
			while Foliage.goes_bare(Vector2i(x, (at.z - 8) | 1), Trees.first(Trees.BROAD)) != (i % 2 == 0):
				x += 2
			Growth.place(w, x, h, (at.z - 8) | 1, Trees.first(Trees.BROAD))
		var sizes := [0.75, 1.0, 1.2]
		for i in spruces.size():
			Growth.place(w, (at.x + spruces[i]) | 1, h, (at.z + 6) | 1, Trees.first(Trees.NEEDLES), sizes[i])
		for z in range(at.z - 38, at.z + 34, 8):
			for x in range(at.x - 48, at.x + 50, 8):
				main.chunks.on_cell_changed(Vector3i(x, h, z))
	main.player.position = Vector3(at.x + 0.5, h, at.z + 0.5) * CELL


## A flat orchard at `at`: one tree of every loaded species in a row behind the player
## (the ground plants of the shade grow under their crowns on their own), a bush of every
## type in a row before them.
func orchard(w, at: Vector3i) -> void:
	var h: int = w.surface_y(at.x, at.z)
	var span := 6 * maxi(Trees.SPECIES.size(), Bushes.TYPES.size()) + 8
	for z in range(at.z - 30, at.z + 20):
		for x in range(at.x - span, at.x + span):
			for y in w.size_y:
				var m := Mat.AIR
				if y < h:
					m = Mat.GRASS if y == h - 1 else Mat.DIRT
				w.set_cell(x, y, z, m)
				w.set_natural(x, y, z, true)
	for key: Vector2i in w.trees.keys():
		if absi(key.x - at.x) < span + 10 and key.y - at.z > -40 and key.y - at.z < 30:
			w.remove_tree(key.x, key.y)
	for b: Vector3i in w.bushes.keys():
		if absi(b.x - at.x) <= span and b.z - at.z >= -30 and b.z - at.z <= 20:
			w.remove_bush(b)
	var n := Trees.SPECIES.size()
	for i in n:
		Growth.place(w, (at.x + (i - n / 2) * 11) | 1, h, (at.z - 8) | 1, i, Growth.fit(i, w.size_y - h))
	var k := Bushes.TYPES.size()
	for i in k:
		Growth.place_bush(w, at.x + (i - k / 2) * 6, h, at.z + 5 + (i % 2), i)
	for z in range(at.z - 32, at.z + 24, 8):
		for x in range(at.x - span - 8, at.x + span + 8, 8):
			main.chunks.on_cell_changed(Vector3i(x, h, z))
	main.player.position = (Vector3(at.x, h, at.z) + Vector3(0.5, 0.0, 0.5)) * CELL


## The crops sown from the wild plants' seeds (tools/art/make_sown_art.gd: `plants:sown_*`) on
## flat bare earth at `at` (nothing wild grows on it), a column 2 cells apart west to east
## for each, its four stages in rows 2 cells apart north of the player: on a wet bed, a
## water lily's on a pool of water, a cactus's on sand. `only`: these crops instead (ids), 3 cells apart.
func sown_beds(w, at: Vector3i, only: Array = []) -> void:
	var h: int = w.surface_y(at.x, at.z)
	var crops := []
	for c: Dictionary in Plants.CUSTOM:
		if c.kind == Plants.KINDS.CROP and (c.id in only if not only.is_empty() else c.id.begins_with("plants:sown_") and c.id != "plants:sown_flax"):
			crops.append(c)
	var step := 3 if not only.is_empty() else 2
	var half := crops.size() + 6
	var sand := Mat.index("resources:sand")
	for z in range(at.z - 16, at.z + 8):
		for x in range(at.x - half, at.x + half):
			for y in w.size_y:
				var m := Mat.AIR
				if y < h:
					m = Mat.DIRT
				w.set_cell(x, y, z, m)
				w.set_natural(x, y, z, true)
	for key: Vector2i in w.trees.keys():
		if absi(key.x - at.x) < half + 10 and key.y - at.z > -30 and key.y - at.z < 20:
			w.remove_tree(key.x, key.y)
	for b: Vector3i in w.bushes.keys():
		if absi(b.x - at.x) <= half and b.z - at.z >= -16 and b.z - at.z <= 8:
			w.remove_bush(b)
	for i in crops.size():
		var c: Dictionary = crops[i]
		var x: int = at.x + (i - crops.size() / 2) * step
		for stage in 4:
			var cell := Vector3i(x, h - 1, at.z - 4 - stage * 2)
			match c.get("grows", "field"):
				"water":
					w.set_cell(cell.x, cell.y, cell.z, Mat.WATER)
				"bare":
					w.set_cell(cell.x, cell.y, cell.z, sand if sand >= 0 else Mat.STONE)
				_:
					w.set_cell(cell.x, cell.y, cell.z, Mat.BED_WET)
			w.set_field(cell, [c.id, c.grow_days * (stage + 0.01) / 3.0, 1.0e9])
	for z in range(at.z - 24, at.z + 16, 8):
		for x in range(at.x - half - 8, at.x + half + 8, 8):
			main.chunks.on_cell_changed(Vector3i(x, h, z))
	main.player.position = (Vector3(at.x, h, at.z) + Vector3(0.5, 0.0, 0.5)) * CELL


## The giant crops (ideas 2г item 20) on flat bare earth at `at`, north of the player: for
## each crop of `crops` west to east a square of four ripe wet beds grown into its giant
## (WorldData.giant_root) and beside it, east, the same four beds of it as they ripen.
func giant_beds(w, at: Vector3i, crops: Array) -> void:
	var h: int = w.surface_y(at.x, at.z)
	for z in range(at.z - 16, at.z + 8):
		for x in range(at.x - 16, at.x + 16):
			for y in w.size_y:
				w.set_cell(x, y, z, Mat.DIRT if y < h else Mat.AIR)
				w.set_natural(x, y, z, true)
	for key: Vector2i in w.trees.keys():
		if absi(key.x - at.x) < 26 and key.y - at.z > -30 and key.y - at.z < 20:
			w.remove_tree(key.x, key.y)
	for b: Vector3i in w.bushes.keys():
		if absi(b.x - at.x) <= 16 and b.z - at.z >= -16 and b.z - at.z <= 8:
			w.remove_bush(b)
	for i in crops.size():
		var c: Dictionary = Plants.BY_ID[crops[i]]
		var x0: int = at.x + (i - crops.size() / 2) * 6 - 2
		for k in 8:
			var cell := Vector3i(x0 + k % 4, h - 1, at.z - 6 + k / 4)
			w.set_cell(cell.x, cell.y, cell.z, Mat.BED_WET)
			var f := [c.id, c.grow_days * 2.0, 1.0e9]
			if k % 4 < 2:
				f.append_array(["", 50, 1.0, WorldData.GIANT_PARTS.find(Vector3i(k % 4, 0, k / 4)) + 1])
			w.set_field(cell, f)
	for z in range(at.z - 24, at.z + 16, 8):
		for x in range(at.x - 30, at.x + 30, 8):
			main.chunks.on_cell_changed(Vector3i(x, h, z))
	main.player.position = (Vector3(at.x, h, at.z) + Vector3(0.5, 0.0, 0.5)) * CELL


## Weeds on beds (ideas 2г item 33) on flat bare earth at `at`, north of the player: for each of `crops` west to
## east (ids, "" an empty bed) a column of wet beds, its rows north to south with weeds of none, a sprout, a rosette
## and grown (ActionsFarm.weeds_of); the crop half grown on the first two rows, ripe on the last two.
func weed_beds(w, at: Vector3i, crops: Array) -> void:
	var h: int = w.surface_y(at.x, at.z)
	for z in range(at.z - 16, at.z + 8):
		for x in range(at.x - 16, at.x + 16):
			for y in w.size_y:
				w.set_cell(x, y, z, Mat.DIRT if y < h else Mat.AIR)
				w.set_natural(x, y, z, true)
	for key: Vector2i in w.trees.keys():
		if absi(key.x - at.x) < 26 and key.y - at.z > -30 and key.y - at.z < 20:
			w.remove_tree(key.x, key.y)
	for b: Vector3i in w.bushes.keys():
		if absi(b.x - at.x) <= 16 and b.z - at.z >= -16 and b.z - at.z <= 8:
			w.remove_bush(b)
	var weed: Dictionary = Plants.BY_ID.get(Plants.WEED, {})
	var span: float = weed.get("grow_days", 3.0)
	var weeds := [0.0, 0.01, span * 0.6, span * 1.01]
	for i in crops.size():
		var id: String = crops[i]
		var c: Dictionary = Plants.BY_ID.get(id, {})
		var x: int = at.x + (i - crops.size() / 2) * 2
		for row in 4:
			var cell := Vector3i(x, h - 1, at.z - 9 + row * 2)
			w.set_cell(cell.x, cell.y, cell.z, Mat.BED_WET)
			var grown: float = 0.0 if c.is_empty() else c.grow_days * (0.55 if row < 2 else 1.01)
			w.set_field(cell, [id, grown, 1.0e9, "", 50, 1.0, 0, 0.0, weeds[row]])
	for z in range(at.z - 24, at.z + 16, 8):
		for x in range(at.x - 30, at.x + 30, 8):
			main.chunks.on_cell_changed(Vector3i(x, h, z))
	main.player.position = (Vector3(at.x, h, at.z) + Vector3(0.5, 0.0, 0.5)) * CELL


## A flat bare plate of sand at `at`, wider than a crown, with nothing on it but a row
## of trees of `species` (ids of trees.yaml) 22 cells apart, north of the player, at
## their full size: for looking at trees' shapes and light alone. The air over it is cleared up to the world's top.
func specimen(w, at: Vector3i, species: Array) -> void:
	var h: int = w.surface_y(at.x, at.z)
	var sand := Mat.index("resources:sand")
	var ground := sand if sand >= 0 else Mat.STONE
	for z in range(at.z - 28, at.z + 20):
		for x in range(at.x - 40, at.x + 40):
			for y in w.size_y:
				w.set_cell(x, y, z, ground if y < h else Mat.AIR)
				w.set_natural(x, y, z, true)
	for key: Vector2i in w.trees.keys():
		if absi(key.x - at.x) < 50 and key.y - at.z > -38 and key.y - at.z < 30:
			w.remove_tree(key.x, key.y)
	for b: Vector3i in w.bushes.keys():
		if absi(b.x - at.x) <= 40 and b.z - at.z >= -28 and b.z - at.z <= 20:
			w.remove_bush(b)
	for i in species.size():
		var kind := Trees.index(species[i])
		Growth.place(w, (at.x + (i * 2 - species.size() + 1) * 11) | 1, h, (at.z - 6) | 1, kind, Growth.fit(kind, w.size_y - h))
	for z in range(at.z - 32, at.z + 24, 8):
		for x in range(at.x - 44, at.x + 44, 8):
			main.chunks.on_cell_changed(Vector3i(x, h, z))
	# The player stands behind, in a gap between the crowns (none turns see-through),
	# so the row is in the middle of the picture.
	main.player.position = (Vector3(at.x + 11 * (species.size() % 2), h, at.z - 15) + Vector3(0.5, 0.0, 0.5)) * CELL


## The feet of the last young_row's trees (or saplings): [key, the foot's place, its variant, its turn in eighths], for
## the shot to tell where they are and which mockup frame each is.
var row_feet := []


## The young trees (Growth.place_young, their sapling's record under the foot: Growth.young_at) of the
## species `keys` in a row west to east on flat bare ground at `at`, 10 cells apart, each in the column
## nearest its place of `variant` (Growth.variant_of of TreeLooks.YOUNG_VARIANTS), set turned `turn` eighths
## (Growth.forced_turns: the mockups' frames are turned so); with
## `sapling_stage` 0 or 1 their saplings at that stage instead. Gives where the player stands, south of
## the row's middle.
func young_row(w, at: Vector3i, keys: Array, variant := 0, turn := 0, sapling_stage := -1) -> Vector3:
	var h: int = w.surface_y(at.x, at.z)
	row_feet.clear()
	var half := keys.size() * 5 + 8
	for z in range(at.z - 20, at.z + 16):
		for x in range(at.x - half, at.x + half):
			for y in w.size_y:
				w.set_cell(x, y, z, (Mat.GRASS if y == h - 1 else Mat.DIRT) if y < h else Mat.AIR)
				w.set_natural(x, y, z, true)
	# The other trees taken far enough north and south that none stands in front of the row seen from either side (a
	# tall one north of it hid a sapling seen from the north).
	for key: Vector2i in w.trees.keys():
		if absi(key.x - at.x) < half + 8 and absi(key.y - at.z) < 40:
			w.remove_tree(key.x, key.y)
	for b: Vector3i in w.bushes.keys():
		if absi(b.x - at.x) <= half and b.z - at.z >= -20 and b.z - at.z <= 16:
			w.remove_bush(b)
	for i in keys.size():
		var id: String = "plants:" + keys[i]
		var kind := Trees.index(id)
		if kind < 0:
			push_warning("young_row: no tree species %s" % id)
			continue
		# The nearest column on the trees' lattice whose tree takes `variant`, a step along the row costing three
		# across it (a neighbour shifted towards it hid one tree behind the other; one far north or south stood at the
		# picture's edge).
		var want := Vector2i((at.x + (i * 2 - keys.size() + 1) * 5) | 1, (at.z - 4) | 1)
		var col := want
		var best := -1
		for dx in [0, -2, 2, -4, 4]:
			for dz in [0, -2, 2, -4, 4, -6, 6, -8, 8, -10, 10, -12, 12]:
				var c := want + Vector2i(dx, dz)
				var cost := 3 * absi(dx) + absi(dz)
				if (best < 0 or cost < best) and Growth.variant_of(c, TreeLooks.YOUNG_VARIANTS) == variant:
					col = c
					best = cost
		var found := best >= 0
		if not found:
			push_warning("young_row: no column near %s takes variant %d" % [want, variant])
		Growth.forced_turns[col] = posmod(turn, 8) * (TreeLooks.TURNS / 8)
		var sapling := "plants:spruce_sapling" if Trees.SPECIES[kind].tiers or Trees.SPECIES[kind].shape == "cone" \
			else "plants:oak_sapling"
		row_feet.append([keys[i], Vector3(col.x + 0.5, h, col.y + 0.5) * CELL,
			Growth.variant_of(col, TreeLooks.YOUNG_VARIANTS), Growth.turn_of(col) * 8.0 / TreeLooks.TURNS])
		if sapling_stage >= 0:
			# The sapling itself at that stage (Plants.stage: half its span to the young tree a stage).
			var c: Dictionary = Plants.BY_ID.get(sapling, {})
			var span: float = c.get("grow_days", 1.0) * (c.young if c.get("young", 0.0) > 0.0 else 1.0)
			w.set_field(Vector3i(col.x, h - 1, col.y), [sapling, span * (0.25 + 0.5 * sapling_stage), 0.0, id])
			continue
		w.set_field(Vector3i(col.x, h - 1, col.y), [sapling, 0.0, 1.0, id])
		Growth.place_young(w, col.x, h, col.y, kind)
	for z in range(at.z - 24, at.z + 20, 8):
		for x in range(at.x - half - 4, at.x + half + 4, 8):
			main.chunks.on_cell_changed(Vector3i(x, h, z))
	return (Vector3(at.x, h, at.z + 6) + Vector3(0.5, 0.0, 0.5)) * CELL


## The bushes `ids` (Bushes, without the mod) in a row west to east on flat bare ground at `at`, 6 cells apart, for
## setting them against their 3D mockup (tools/art/trees/src/p3d_bush.py): each on the cell nearest its place (2
## columns, 10 rows round it) of variant `variant` (Growth.variant_of of its looks; -1 either), set turned `turn`
## eighths (Growth.forced_turns; -1: its cell's own turn), picked (its berries gone) when `picked`. Gives where the player
## stands, south of the row's middle.
func bush_row(w, at: Vector3i, ids: Array, variant := -1, turn := -1, picked := false) -> Vector3:
	var h: int = w.surface_y(at.x, at.z)
	row_feet.clear()
	var half := ids.size() * 3 + 8
	for z in range(at.z - 16, at.z + 16):
		for x in range(at.x - half, at.x + half):
			for y in w.size_y:
				w.set_cell(x, y, z, (Mat.GRASS if y == h - 1 else Mat.DIRT) if y < h else Mat.AIR)
				w.set_natural(x, y, z, true)
	for key: Vector2i in w.trees.keys():
		if absi(key.x - at.x) < half + 8 and absi(key.y - at.z) < 22:
			w.remove_tree(key.x, key.y)
	for b: Vector3i in w.bushes.keys():
		if absi(b.x - at.x) <= half + 4 and absi(b.z - at.z) <= 18:
			w.remove_bush(b)
	for i in ids.size():
		var type := Bushes.index("plants:" + ids[i])
		if type < 0:
			push_warning("bush_row: no bush %s" % ids[i])
			continue
		var col := Vector2i(at.x + (i * 2 - ids.size() + 1) * 3, at.z - 4)
		var best := col
		var near := 1 << 20
		var variants: int = maxi(TreeVolumes.bush_looks.get(type, [{}, {}]).size(), 1)
		for dz in range(-10, 11):
			for dx in range(-2, 3):
				var c := col + Vector2i(dx, dz)
				if (variant < 0 or Growth.variant_of(c, variants) == variant) and dx * dx + dz * dz < near:
					best = c
					near = dx * dx + dz * dz
		if near == 1 << 20:
			push_warning("bush_row: no cell near %s for %s variant %d" % [col, ids[i], variant])
		if turn >= 0:
			Growth.forced_turns[best] = turn * (TreeLooks.TURNS / 8)
		Growth.place_bush(w, best.x, h, best.y, type)
		if picked:
			w.bush_picked[Vector3i(best.x, h, best.y)] = true
		row_feet.append([ids[i], Vector3(best.x + 0.5, h, best.y + 0.5) * CELL, Growth.variant_of(best, variants),
			Growth.turn_of(best) * 8.0 / TreeLooks.TURNS])
	for z in range(at.z - 20, at.z + 20, 8):
		for x in range(at.x - half - 4, at.x + half + 4, 8):
			main.chunks.on_cell_changed(Vector3i(x, h, z))
	return (Vector3(at.x, h, at.z + 6) + Vector3(0.5, 0.0, 0.5)) * CELL


## Trees of a species drawn as pictures (TreeLooks) on flat bare ground at `at`: its
## thick, middle and thin look of `variant` (-1: either) one behind another north to
## south, the thick one set turned `turn` (TreeLooks.TURNS-ths: 8 an eighth; Growth.forced_turns; -1: as its column stands),
## so the camera at turn 0 shows the drawing of side `turn`: for comparing them with the
## approved sheets.
## Gives where the player stands, south of the thick one, the three in the middle of the view. With `only` (0 thick,
## 1 middle, 2 thin) that one alone, the player south of it (a tall species' sizes one at a time).
func pictured(w, at: Vector3i, species: String, variant := -1, turn := -1, dry := -1, felled := false,
		only := -1) -> Vector3:
	var h: int = w.surface_y(at.x, at.z)
	for z in range(at.z - 60, at.z + 24):
		for x in range(at.x - 24, at.x + 24):
			for y in w.size_y:
				w.set_cell(x, y, z, (Mat.GRASS if y == h - 1 else Mat.DIRT) if y < h else Mat.AIR)
				w.set_natural(x, y, z, true)
	for key: Vector2i in w.trees.keys():
		if absi(key.x - at.x) < 34 and key.y - at.z > -70 and key.y - at.z < 34:
			w.remove_tree(key.x, key.y)
	for b: Vector3i in w.bushes.keys():
		if absi(b.x - at.x) <= 24 and b.z - at.z >= -60 and b.z - at.z <= 24:
			w.remove_bush(b)
	var kind := Trees.index(species)
	# Thick to the north, thin to the south (scales that let each size, see Growth.look_index),
	# each on the column nearest its place of the variant and size asked (`dry` 1: trees that keep
	# their dry leaves in winter, 0: trees that go bare, -1: either). 15 and 11 cells apart: a
	# tree's crown stays clear of the trunk of the one behind it, and the three of the tallest
	# species (a ceiba) still fit a phone's frame; a column off the line only a little.
	var s: Dictionary = Trees.SPECIES[kind]
	var variants: int = s.pictures.get("variants", TreeLooks.VARIANTS)
	var thick := Vector2i(at.x, at.z)
	for k in 3:
		if only >= 0 and k != only:
			continue
		var want := Vector2i(at.x | 1, (at.z - [34, 19, 8][k]) | 1)
		var scale: float = [1.0, 0.8, 0.6][k]
		var col := want
		var found := false
		# The columns nearest first, further off (6, 8) only when none nearer will do (`dry` asks for
		# more); the thick one's then any up to 16 off the line and 8 further north (a side `turn` asks
		# for more), east first (the place is west of the spawn, toward the world's edge).
		var tries: Array[Vector2i] = []
		for dxs: Array in [[0, 2, -2, 4, -4], [6, -6, 8, -8]]:
			for dz: int in ([0, -2] if k == 0 else [0, 2]):
				for dx: int in dxs:
					tries.append(Vector2i(dx, dz))
		if k == 0:
			for dx in range(16, -17, -2):
				for dz in [0, -2, -4, -6, -8]:
					tries.append(Vector2i(dx, dz))
		# A variant asked for is set on the column (Growth.forced_variants): one of 4 is seldom near the line.
		for o in tries:
			var c := want + o
			if not found and Growth.look_index(s, c, scale) / variants == 2 - k \
					and (dry < 0 or Foliage.goes_bare(c, kind) == (dry == 0)):
				col = c
				found = true
		if variant >= 0:
			Growth.forced_variants[col] = variant
		if k == 0 and turn >= 0:
			Growth.forced_turns[col] = turn
		Growth.place(w, col.x, h, col.y, kind, scale)
		if felled:
			# Felled: the stump each leaves.
			Felling.clear(w, Vector3i(col.x, h + 1, col.y))
		if k == maxi(only, 0):
			thick = col
	for z in range(at.z - 64, at.z + 28, 8):
		for x in range(at.x - 28, at.x + 28, 8):
			main.chunks.on_cell_changed(Vector3i(x, h, z))
	# On their line in front of the thick one, clear of its roots, where the view holds all
	# three (behind the middle one's crown when that is tall: the shot opens no window round
	# the player in the crowns, see Shots.pictured).
	return (Vector3(thick.x, h, thick.y + 5) + Vector3(0.5, 0.0, 0.5)) * CELL


## Trees in a row from west to east on flat bare ground at `at`, `apart` cells from each other, with things hung on
## their trunks: `row` is [species, how it stands ("thick", "middle", "thin", "young", "stump"), [[item, the side of the
## trunk (Placed.SIDES), levels over the ground, its text], ...]] a tree, each on the column nearest its place whose look
## is that size. Gives where the player stands, south of the middle of the row.
func hung_trees(w, at: Vector3i, row: Array, apart := 8) -> Vector3:
	var h: int = w.surface_y(at.x, at.z)
	var wide := (row.size() * apart) / 2 + 8
	for z in range(at.z - 14, at.z + 18):
		for x in range(at.x - wide, at.x + wide):
			for y in w.size_y:
				w.set_cell(x, y, z, (Mat.GRASS if y == h - 1 else Mat.DIRT) if y < h else Mat.AIR)
				w.set_natural(x, y, z, true)
	for key: Vector2i in w.trees.keys():
		if absi(key.x - at.x) < wide + 12 and key.y - at.z > -26 and key.y - at.z < 32:
			w.remove_tree(key.x, key.y)
	for b: Vector3i in w.bushes.keys():
		if absi(b.x - at.x) <= wide and b.z - at.z >= -14 and b.z - at.z <= 18:
			w.remove_bush(b)
	var placed = main.session.placed
	# What an earlier shot of the run hung here goes with its tree.
	for e: Dictionary in placed.things + placed.lights:
		if absi(e.cell.x - at.x) <= wide and absi(e.cell.z - at.z) <= 18:
			placed.take_away(e)
	for i in row.size():
		var kind := Trees.index(row[i][0])
		var s: Dictionary = Trees.SPECIES[kind]
		var stands: String = row[i][1]
		var size := maxi(0, ["thin", "middle", "thick"].find("thick" if stands == "stump" else stands))
		var scale: float = [0.6, 0.8, 1.0][size]
		var want := Vector2i((at.x + roundi((i - (row.size() - 1) * 0.5) * apart)) | 1, at.z | 1)
		var col := want
		var found := false
		for r in range(0, 5):
			for dz in range(-r, r + 1):
				for dx in range(-r, r + 1):
					var c := want + Vector2i(dx, dz) * 2
					if not found and maxi(absi(dx), absi(dz)) == r and absi(dx) <= 1 \
							and Growth.look_index(s, c, scale) / int(s.pictures.get("variants", TreeLooks.VARIANTS)) == size:
						col = c
						found = true
		if stands == "young":
			w.set_field(Vector3i(col.x, h - 1, col.y), ["plants:spruce_sapling" if s.tiers or s.shape == "cone"
				else "plants:oak_sapling", 0.0, 1.0, row[i][0]])
			Growth.place_young(w, col.x, h, col.y, kind)
		else:
			Growth.place(w, col.x, h, col.y, kind, scale)
		if stands == "stump":
			Felling.clear(w, Vector3i(col.x, h + 1, col.y))
		for t: Array in row[i][2]:
			var side: Vector3i = placed.SIDES[t[1]]
			var c := Vector3i(col.x, h + int(t[2]), col.y) + side
			var turn := posmod(int(t[1]) + 2, 4)
			if placed.is_light_item(t[0]):
				placed.put_light(t[0], c, 0.0, 0, turn + 1)
			else:
				placed.put(t[0], c, {"turn": turn, "text": t[3] if t.size() > 3 else ""})
	for z in range(at.z - 18, at.z + 22, 8):
		for x in range(at.x - wide - 4, at.x + wide + 4, 8):
			main.chunks.on_cell_changed(Vector3i(x, h, z))
	return (Vector3(at.x, h, at.z + 5) + Vector3(0.5, 0.0, 0.5)) * CELL


## The stumps of 7 species (group `group` of the pictured species with stumps, in the
## order of Trees.SPECIES) on flat bare ground at `at`: a species a row, north to south, its
## thick, middle and thin stump west to east (columns whose look's size is that, see
## Growth.stump_look). With `fell` the thick tree of each row stands (Shots: felled later).
## Gives where the player stands, south of the middle of the rows (of the last of fewer).
func stumps(w, at: Vector3i, group: int, fell := false) -> Vector3:
	var h: int = w.surface_y(at.x, at.z)
	for z in range(at.z - 50, at.z + 14):
		for x in range(at.x - 20, at.x + 20):
			for y in w.size_y:
				w.set_cell(x, y, z, (Mat.GRASS if y == h - 1 else Mat.DIRT) if y < h else Mat.AIR)
				w.set_natural(x, y, z, true)
	for key: Vector2i in w.trees.keys():
		if absi(key.x - at.x) < 30 and key.y - at.z > -60 and key.y - at.z < 24:
			w.remove_tree(key.x, key.y)
	for b: Vector3i in w.bushes.keys():
		if absi(b.x - at.x) <= 20 and b.z - at.z >= -50 and b.z - at.z <= 14:
			w.remove_bush(b)
	var kinds := []
	for i in Trees.SPECIES.size():
		if not Trees.SPECIES[i].pictures.get("stumps", []).is_empty():
			kinds.append(i)
	kinds = _group(kinds, group)
	felling_at = []
	for r in kinds.size():
		var s: Dictionary = Trees.SPECIES[kinds[r]]
		for k in 3:
			var want := Vector2i((at.x - 9 + k * 8) | 1, (at.z - 44 + r * 6) | 1)
			var col := want
			var found := false
			for c in [want, want + Vector2i(2, 0), want + Vector2i(-2, 0), want + Vector2i(0, 2),
					want + Vector2i(0, -2), want + Vector2i(2, 2), want + Vector2i(-2, 2), want + Vector2i(2, -2),
					want + Vector2i(-2, -2)]:
				if not found and Growth.look_index(s, c, 1.0) / int(s.pictures.get("variants", TreeLooks.VARIANTS)) == 2 - k:
					col = c
					found = true
			Growth.place(w, col.x, h, col.y, kinds[r], 1.0)
			if fell and k == 0:
				felling_at.append(Vector3i(col.x, h, col.y))
			else:
				Felling.clear(w, Vector3i(col.x, h + 1, col.y))
	for z in range(at.z - 54, at.z + 18, 8):
		for x in range(at.x - 24, at.x + 24, 8):
			main.chunks.on_cell_changed(Vector3i(x, h, z))
	return (Vector3(at.x - 1, h, at.z + mini(-23, -41 + (kinds.size() - 1) * 6)) + Vector3(0.5, 0.0, 0.5)) * CELL


## Group `group` of the species `kinds` (indexes of Trees.SPECIES, in its order): 7 each, the 4th (3) the willow and
## the palms alone.
func _group(kinds: Array, group: int) -> Array:
	if group == 3:
		return kinds.filter(func(i: int) -> bool:
			return Trees.SPECIES[i].id in ["plants:willow", "plants:palm", "plants:fan_palm"])
	return kinds.slice(group * 7, group * 7 + 7)


## The pieces of wood `kind` (Growth.PIECE_*) of 7 species (group `group` of the species
## with that piece drawn, in the order of Trees.SPECIES) on flat bare ground at `at`: a
## species a row, north to south, each set lying turned `turn` eighths in the world
## (Growth.forced_turns). Gives where the player stands, south of the middle of the rows.
func pieces(w, at: Vector3i, group: int, kind: int, turn: int) -> Vector3:
	var h: int = w.surface_y(at.x, at.z)
	for z in range(at.z - 60, at.z + 14):
		for x in range(at.x - 30, at.x + 30):
			for y in w.size_y:
				w.set_cell(x, y, z, (Mat.GRASS if y == h - 1 else Mat.DIRT) if y < h else Mat.AIR)
				w.set_natural(x, y, z, true)
	for key: Vector2i in w.trees.keys():
		if absi(key.x - at.x) < 40 and key.y - at.z > -70 and key.y - at.z < 24:
			w.remove_tree(key.x, key.y)
	for b: Vector3i in w.bushes.keys():
		if absi(b.x - at.x) <= 30 and b.z - at.z >= -60 and b.z - at.z <= 14:
			w.remove_bush(b)
	var kinds := []
	for i in Trees.SPECIES.size():
		if Trees.SPECIES[i].pictures.get("pieces", {}).has(TreeLooks.PIECES[kind]):
			kinds.append(i)
	kinds = _group(kinds, group)
	var gap := 8 if kind == Growth.PIECE_FALLEN else 6
	for r in kinds.size():
		var want := Vector2i((at.x - 1) | 1, (at.z - 8 - (kinds.size() - 1 - r) * gap) | 1)
		if kind != Growth.PIECE_BROKEN:
			# Lying from its column: its middle where the others' are.
			var off := Vector2.from_angle(turn * PI / 4.0) * (Growth.piece_reach(kind) * 0.4)
			want -= Vector2i(roundi(off.x / 2.0) * 2, roundi(off.y / 2.0) * 2)
		Growth.forced_turns[want] = posmod(turn, 8) * (TreeLooks.TURNS / 8)
		Growth.place_piece(w, want.x, h, want.y, kinds[r], kind)
	for z in range(at.z - 64, at.z + 18, 8):
		for x in range(at.x - 34, at.x + 34, 8):
			main.chunks.on_cell_changed(Vector3i(x, h, z))
	return (Vector3(at.x, h, at.z - 8 - (kinds.size() - 1) * gap / 2.0) + Vector3(0.5, 0.0, 0.5)) * CELL


## A flat clearing at `at` (level of the ground there) with an oak west of the player
## and a spruce east of them, grown afresh each time; `fell` fells both away from the
## player a cell above their feet, as the axe would. With `bank` the ground behind them
## stands a level higher, as a river's bank does, and wraps round the oak's west side
## and the spruce's east side: their feet stand against it.
func clearing(w, at: Vector3i, fell: bool, species: Array = [], bank := false) -> void:
	var h: int = w.surface_y(at.x, at.z)
	for z in range(at.z - 24, at.z + 24):
		for x in range(at.x - 30, at.x + 30):
			var top := h
			if bank and (z < (at.z - 3) | 1 or z == (at.z - 3) | 1 and (x < ((at.x - 7) | 1) or x > ((at.x + 7) | 1))):
				top = h + 1
			for y in w.size_y:
				var m := Mat.AIR
				if y < top:
					m = Mat.GRASS if y == top - 1 else Mat.DIRT
				w.set_cell(x, y, z, m)
	for key: Vector2i in w.trees.keys():
		if absi(key.x - at.x) < 40 and absi(key.y - at.z) < 34:
			w.remove_tree(key.x, key.y)
	for b: Vector3i in w.bushes.keys():
		if absi(b.x - at.x) <= 30 and absi(b.z - at.z) <= 24:
			w.remove_bush(b)
	var oak := Vector2i((at.x - 7) | 1, (at.z - 3) | 1)
	var spruce := Vector2i((at.x + 7) | 1, (at.z - 3) | 1)
	# `species` names the two trees instead, west and east (ids of trees.yaml).
	var west := Trees.index(species[0]) if species.size() > 0 else Trees.first(Trees.BROAD)
	var east := Trees.index(species[1]) if species.size() > 1 else Trees.first(Trees.NEEDLES)
	Growth.place(w, oak.x, h, oak.y, west, minf(1.0, Growth.fit(west, w.size_y - h)))
	Growth.place(w, spruce.x, h, spruce.y, east, minf(0.8, Growth.fit(east, w.size_y - h)))
	for z in range(at.z - 28, at.z + 28, 8):
		for x in range(at.x - 34, at.x + 34, 8):
			main.chunks.on_cell_changed(Vector3i(x, h, z))
	main.player.position = (Vector3(at.x, h, at.z) + Vector3(0.5, 0.0, 0.5)) * CELL
	# For a shot's `fell_after` (its two trees fall then).
	felling_at = [Vector3i(oak.x, h, oak.y), Vector3i(spruce.x, h, spruce.y)]
	if fell:
		for t in [oak, spruce]:
			main.actions.fell(main.host.player, Vector3i(t.x, h + 1, t.y))


## The open spot near `at` with the most crowns around it.
func forest(w, at: Vector3) -> Vector3:
	var from := at / CELL
	var best := from
	var best_n := -1
	for z in range(int(from.z) - 80, int(from.z) + 81, 6):
		for x in range(int(from.x) - 80, int(from.x) + 81, 6):
			var y: int = w.surface_y(x, z)
			if y <= w.sea_level or w.get_cell(x, y, z) != Mat.AIR:
				continue
			var n := 0
			for dz in range(-16, 17, 2):
				for dx in range(-24, 25, 2):
					# Columns with leaves (surface_y looks through crowns, so it
					# cannot tell a tree from the ground under it).
					var cx := x + dx
					var cz := z + dz
					if w.leaf_col(cx, cz) != 0:
						n += 1
			if n > best_n:
				best_n = n
				best = Vector3(x + 0.5, y, z + 0.5)
	return best * CELL


## The open spot near `at` with the most trees standing apart from the others.
func lone_trees(w, at: Vector3) -> Vector3:
	var from := at / CELL
	var trunks: Array[Vector2i] = []
	for z in range(int(from.z) - SEARCH, int(from.z) + SEARCH):
		for x in range(int(from.x) - SEARCH, int(from.x) + SEARCH):
			for y in range(w.surface_y(x, z) - 1, 0, -1):
				if w.get_cell(x, y, z) == Mat.LOG and w.get_cell(x, y - 1, z) != Mat.LOG:
					trunks.append(Vector2i(x, z))
					break
	var lone: Array[Vector2i] = []
	for t in trunks:
		var alone := true
		for o in trunks:
			if o != t and absi(o.x - t.x) <= 6 and absi(o.y - t.y) <= 6:
				alone = false
				break
		if alone:
			lone.append(t)
	var best := from
	var best_n := -1
	for z in range(int(from.z) - 96, int(from.z) + 97, 4):
		for x in range(int(from.x) - 96, int(from.x) + 97, 4):
			var y: int = w.surface_y(x, z)
			if y <= w.sea_level or w.get_cell(x, y, z) != Mat.AIR:
				continue
			var n := 0
			for t in lone:
				if absi(t.x - x) <= 24 and absi(t.y - z) <= 14:
					n += 1
			if n > best_n:
				best_n = n
				best = Vector3(x + 0.5, y, z + 0.5)
	return best * CELL


## A spot near `at` (world units) by the tallest slope turned to the camera within 60
## cells: the ground going down southward a level a cell at most, 5 cells along.
func steep(w, at: Vector3) -> Vector3:
	var c0 := Vector2i(int(at.x / CELL), int(at.z / CELL))
	var best := -1
	var spot := c0
	for dz in range(-60, 60):
		for dx in range(-60, 60):
			var x := c0.x + dx
			var z := c0.y + dz
			var ok := true
			for k in 4:
				var d: int = w.surface_y(x, z - 2 + k) - w.surface_y(x, z - 1 + k)
				ok = ok and d >= 0 and d <= 1
			var drop: int = w.surface_y(x, z - 2) - w.surface_y(x, z + 2)
			if ok and drop > best:
				best = drop
				spot = Vector2i(x, z)
	main.player.position = Vector3(spot.x + 0.5, w.surface_y(spot.x, spot.y) + 1, spot.y + 0.5) * CELL
	main.chunks.build_around()
	return main.player.position


## A ceiling's ghost over walls (Plans.earthwork laid on a structure, 2026-11-26): on a
## flat near `at` a square of plank walls 7×6 three high, a dip two deep inside, and a plane
## of planks drawn by the server over the walls' tops with the ground levelling on: the room
## under it is not filled with soil. With `earth` the earthwork is built at once and the
## ceiling's ghost taken off, to show what was done under it. Where the player stands:
## south of the room.
func ceiling(w, at: Vector3, earth: bool) -> Vector3:
	var spot := Vector3i((flat_near(w, at) / CELL).floor())
	var planks: int = maxi(Mat.index("materials:planks"), Mat.STONE)
	var a := spot + Vector3i(-3, 0, -9)
	var b := a + Vector3i(6, 0, 5)
	var keys := {}
	for c: Vector3i in Plans.shape("square", a, b, 3, Vector2(spot.x, spot.z) * CELL):
		w.set_cell(c.x, c.y, c.z, planks)
		w.set_natural(c.x, c.y, c.z, false)
		keys[WorldData.chunk_key(c.x, c.z)] = true
	for d: Vector3i in [Vector3i(0, 0, -6), Vector3i(1, 0, -6), Vector3i(0, 0, -7)]:
		for y in 2:
			var c: Vector3i = spot + d - Vector3i(0, y + 1, 0)
			w.set_cell(c.x, c.y, c.z, Mat.AIR)
	for key: Vector2i in keys:
		main.chunks.remesh_chunk(key)
	var hp = main.host.player
	hp.hands = ["materials:planks", ""]
	hp.active = 0
	hp.position = (Vector3(spot) + Vector3(0.5, 0.0, 0.5)) * CELL
	main.session.plans.draw(main.session.actions, hp, "plane", a + Vector3i(0, 3, 0), b + Vector3i(0, 3, 0), 1, 1,
		false, 0, true)
	if earth:
		var plans = main.session.plans
		var cells: Array = plans.cells.keys()
		for c: Vector3i in cells:
			if plans.cells[c] == Plans.CUT:
				w.set_cell(c.x, c.y, c.z, Mat.AIR)
			elif plans.cells[c] == Plans.soil_item():
				w.set_cell(c.x, c.y, c.z, Mat.DIRT)
				w.set_natural(c.x, c.y, c.z, true)
		plans.erase(main.session.actions, hp, cells)
		for key: Vector2i in keys:
			main.chunks.remesh_chunk(key)
	return Vector3(spot.x + 0.5, spot.y, spot.z + 0.5) * CELL


## Uneven ground for a figure drawn with its earthwork (Plans.earthwork; the building UX's
## PR 6, 2026-11-26): on a flat near `at`, bumps of natural dirt one and two levels high and
## dips one and two deep where a room and walls are drawn north of the feet by the server,
## with the ground levelled under them when `level`, and built at once when `built`. Where
## the player stands.
func uneven(w, at: Vector3, level: bool, built: bool) -> Vector3:
	var spot := Vector3i((flat_near(w, at) / CELL).floor())
	var dirt := Mat.DIRT
	var bumps := [[Vector3i(-3, 0, -8), 2], [Vector3i(-2, 0, -8), 1], [Vector3i(-3, 0, -7), 1], [Vector3i(0, 0, -6), 1],
		[Vector3i(1, 0, -6), 2], [Vector3i(1, 0, -5), 1], [Vector3i(-4, 0, -4), 1], [Vector3i(4, 0, -9), 2], [Vector3i(4, 0, -8), 1],
		[Vector3i(5, 0, -9), 1]]
	for bump: Array in bumps:
		for y in bump[1]:
			var c: Vector3i = spot + bump[0] + Vector3i(0, y, 0)
			w.set_cell(c.x, c.y, c.z, dirt)
			w.set_natural(c.x, c.y, c.z, true)
	var dips := [[Vector3i(-1, 0, -9), 1], [Vector3i(-1, 0, -8), 2], [Vector3i(0, 0, -9), 1], [Vector3i(-4, 0, -6), 1],
		[Vector3i(2, 0, -4), 1], [Vector3i(6, 0, -6), 2], [Vector3i(6, 0, -5), 1]]
	for dip: Array in dips:
		for y in dip[1]:
			var c: Vector3i = spot + dip[0] - Vector3i(0, y + 1, 0)
			w.set_cell(c.x, c.y, c.z, Mat.AIR)
	var keys := {}
	for d: Array in bumps + dips:
		var c: Vector3i = spot + d[0]
		keys[WorldData.chunk_key(c.x, c.z)] = true
	for key: Vector2i in keys:
		main.chunks.remesh_chunk(key)
	var hp = main.host.player
	hp.hands = ["materials:planks", ""]
	hp.active = 0
	hp.position = (Vector3(spot) + Vector3(0.5, 0.0, 0.5)) * CELL
	var plans = main.session.plans
	plans.draw(main.session.actions, hp, "line", spot + Vector3i(4, 0, -9), spot + Vector3i(6, 0, -9), 2, 1, false, 0, level)
	plans.draw(main.session.actions, hp, "line", spot + Vector3i(6, 0, -8), spot + Vector3i(6, 0, -4), 1, 1, false, 0, level)
	plans.draw(main.session.actions, hp, "square", spot + Vector3i(-4, 0, -9), spot + Vector3i(2, 0, -4), 2, 1, false, 0, level)
	if built:
		# Built at once as the action button would: the earth dug and filled, the blocks set.
		var cells: Array = plans.cells.keys()
		cells.sort_custom(func(x: Vector3i, y: Vector3i) -> bool: return x.y < y.y)
		for c: Vector3i in cells:
			var item: String = plans.cells[c]
			if item == Plans.CUT:
				w.set_cell(c.x, c.y, c.z, Mat.AIR)
			else:
				main.session.actions.build_cell(c, Mat.index(Plans.Items.get_item(item).place), 0)
				w.set_natural(c.x, c.y, c.z, item == Plans.soil_item())
		plans.erase(main.session.actions, hp, cells)
		for key: Vector2i in keys:
			main.chunks.remesh_chunk(key)
	return Vector3(spot.x + 0.5, spot.y, spot.z + 0.5) * CELL


## A room to show paintings in (backlog 2в item 10): on flat grass at a forest's edge near
## `at`, 27×8 cells of plank floor walled three high with logs, no roof; on its north wall
## (inside) the seven canvases painted with the pictures they are made with (Picture.made), on
## the west one a bare small canvas; with `things` ([item, text] each) those hang on the north wall instead, in its
## middle. Returns where the player stands: in the room's middle, two cells from the south wall.
func gallery(w, at: Vector3, things: Array = []) -> Vector3:
	var best := forest_edge(w, at, 4)
	var h := best.y
	var logs: int = maxi(Mat.index("materials:log_wall"), Mat.STONE)
	var planks: int = maxi(Mat.index("materials:planks"), Mat.STONE)
	var r := Rect2i(best.x - 13, best.z - 5, 27, 8)
	for c: Vector3i in w.bushes.keys():
		if c.x >= r.position.x - 3 and c.x <= r.end.x + 2 and c.z >= r.position.y - 3 and c.z <= r.end.y + 6:
			w.remove_bush(c)
	var changed: Array[Vector3i] = []
	for z in range(r.position.y - 3, r.end.y + 6):
		for x in range(r.position.x - 3, r.end.x + 3):
			var top: int = w.surface_y(x, z) - 1
			if Grass.has_tall(w, Vector3i(x, top, z)):
				w.set_turf(Vector3i(x, top, z), "")
				changed.append(Vector3i(x, top, z))
	for z in range(r.position.y - 1, r.end.y + 1):
		for x in range(r.position.x - 1, r.end.x + 1):
			for y in range(h, h + 9):
				if w.get_cell(x, y, z) != Mat.AIR:
					w.set_cell(x, y, z, Mat.AIR)
					changed.append(Vector3i(x, y, z))
	for z in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			w.set_cell(x, h - 1, z, planks)
			changed.append(Vector3i(x, h - 1, z))
			if x == r.position.x or x == r.end.x - 1 or z == r.position.y or z == r.end.y - 1:
				for y in range(h, h + 3):
					w.set_cell(x, y, z, logs)
					changed.append(Vector3i(x, y, z))
	main.chunks.build_around()
	for c in changed:
		main.actions.cell_changed.emit(c)
	var p = main.session.placed
	var row := r.position.y + 1
	var x := r.position.x + 2
	if not things.is_empty():
		x = best.x - things.reduce(func(wide: int, t: Array) -> int: return wide + Placed.size_of(t[0]) + 1, 0) / 2 + 1
		for t: Array in things:
			p.put(t[0], Vector3i(x, h, row), {"turn": 0, "text": t[1]})
			x += Placed.size_of(t[0]) + 1
		return (Vector3(best.x, h, r.end.y - 3) + Vector3(0.5, 0.0, 0.5)) * CELL
	for id: String in ["tools:canvas_small", "tools:canvas_mini", "tools:canvas_wide", "tools:canvas_mini_tall",
			"tools:canvas_tall", "tools:canvas_mini_wide", "tools:canvas_large"]:
		p.put(id, Vector3i(x, h, row), {"turn": 0, "text": Picture.made(id)})
		x += Placed.size_of(id) + 1
	p.put("tools:canvas_small", Vector3i(r.position.x + 1, h, r.position.y + 3), {"turn": 3})
	return (Vector3(best.x, h, r.end.y - 3) + Vector3(0.5, 0.0, 0.5)) * CELL


## A room to show the woven rugs in (backlog 2г item 25): on flat ground at a forest's edge near `at`, 18×12
## cells of plank floor walled three high with logs, no roof; four rugs hung on its north wall and on its floor
## the five woven with the patterns they are made with (Picture.made), and an old rug dyed green. Returns where the player stands: in the room's middle, two cells from the south wall.
func rug_room(w, at: Vector3) -> Vector3:
	var best := forest_edge(w, at, 4)
	var h := best.y
	var logs: int = maxi(Mat.index("materials:log_wall"), Mat.STONE)
	var planks: int = maxi(Mat.index("materials:planks"), Mat.STONE)
	var r := Rect2i(best.x - 9, best.z - 8, 18, 12)
	for c: Vector3i in w.bushes.keys():
		if c.x >= r.position.x - 3 and c.x <= r.end.x + 2 and c.z >= r.position.y - 3 and c.z <= r.end.y + 6:
			w.remove_bush(c)
	var changed: Array[Vector3i] = []
	for z in range(r.position.y - 3, r.end.y + 6):
		for x in range(r.position.x - 3, r.end.x + 3):
			var top: int = w.surface_y(x, z) - 1
			if Grass.has_tall(w, Vector3i(x, top, z)):
				w.set_turf(Vector3i(x, top, z), "")
				changed.append(Vector3i(x, top, z))
	for z in range(r.position.y - 1, r.end.y + 1):
		for x in range(r.position.x - 1, r.end.x + 1):
			for y in range(h, h + 9):
				if w.get_cell(x, y, z) != Mat.AIR:
					w.set_cell(x, y, z, Mat.AIR)
					changed.append(Vector3i(x, y, z))
	for z in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			w.set_cell(x, h - 1, z, planks)
			changed.append(Vector3i(x, h - 1, z))
			if x == r.position.x or x == r.end.x - 1 or z == r.position.y or z == r.end.y - 1:
				for y in range(h, h + 3):
					w.set_cell(x, y, z, logs)
					changed.append(Vector3i(x, y, z))
	main.chunks.build_around()
	for c in changed:
		main.actions.cell_changed.emit(c)
	var p = main.session.placed
	var x0 := r.position.x
	var z0 := r.position.y
	for put: Array in [["tools:rug_large_hung", 1, 1, 0], ["tools:rug_hung", 6, 1, 0], ["tools:rug_runner_hung", 9, 1, 0],
			["tools:rug_mat_hung", 14, 1, 0], ["tools:rug_large", 1, 3, 0], ["tools:rug_wide", 6, 3, 0],
			["tools:rug", 13, 3, 0], ["tools:rug_mat", 6, 6, 0], ["tools:rug_runner", 10, 6, 0]]:
		var lies: String = Placed.taken_down_as(put[0])
		p.put(put[0], Vector3i(x0 + put[1], h, z0 + put[2]), {"turn": put[3], "text": Picture.made(lies)})
	# An old rug dyed green in a vat before rugs were woven to a pattern: its pattern in green (Picture.clean).
	p.put("tools:rug", Vector3i(x0 + 10, h, z0 + 3), {"turn": 0, "text": "plants:dye_green"})
	return (Vector3(best.x, h, r.end.y - 3) + Vector3(0.5, 0.0, 0.5)) * CELL


## A room of plank floor walled three high with logs, no roof, 13×7 cells on flat ground at a forest's edge near
## `at` (insect_room, trophy_room): [its rect, its floor level, the spot it was built round].
func _log_room(w, at: Vector3) -> Array:
	var best := forest_edge(w, at, 4)
	var h := best.y
	var logs: int = maxi(Mat.index("materials:log_wall"), Mat.STONE)
	var planks: int = maxi(Mat.index("materials:planks"), Mat.STONE)
	var r := Rect2i(best.x - 6, best.z - 4, 13, 7)
	for c: Vector3i in w.bushes.keys():
		if c.x >= r.position.x - 3 and c.x <= r.end.x + 2 and c.z >= r.position.y - 3 and c.z <= r.end.y + 6:
			w.remove_bush(c)
	var changed: Array[Vector3i] = []
	for z in range(r.position.y - 3, r.end.y + 6):
		for x in range(r.position.x - 3, r.end.x + 3):
			var top: int = w.surface_y(x, z) - 1
			if Grass.has_tall(w, Vector3i(x, top, z)):
				w.set_turf(Vector3i(x, top, z), "")
				changed.append(Vector3i(x, top, z))
	for z in range(r.position.y - 1, r.end.y + 1):
		for x in range(r.position.x - 1, r.end.x + 1):
			for y in range(h, h + 9):
				if w.get_cell(x, y, z) != Mat.AIR:
					w.set_cell(x, y, z, Mat.AIR)
					changed.append(Vector3i(x, y, z))
	for z in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			w.set_cell(x, h - 1, z, planks)
			changed.append(Vector3i(x, h - 1, z))
			if x == r.position.x or x == r.end.x - 1 or z == r.position.y or z == r.end.y - 1:
				for y in range(h, h + 3):
					w.set_cell(x, y, z, logs)
					changed.append(Vector3i(x, y, z))
	main.chunks.build_around()
	for c in changed:
		main.actions.cell_changed.emit(c)
	return [r, h, best]


## A room to show insects in (backlog 2г item 12): on flat ground at a forest's edge near `at`, 13×7 cells of
## plank floor walled three high with logs, no roof; on its north wall (inside) a case with six insects pinned
## and two frames, one with a butterfly and one bare. Returns where the player stands: in the room's middle, two
## cells from the south wall.
func insect_room(w, at: Vector3) -> Vector3:
	var room := _log_room(w, at)
	var r: Rect2i = room[0]
	var h: int = room[1]
	var best: Vector3i = room[2]
	var p = main.session.placed
	var row := r.position.y + 1
	p.put("animals:insect_frame", Vector3i(r.position.x + 2, h, row), {"turn": 0, "top": ["animals:butterfly_purple"]})
	p.put("animals:insect_case", Vector3i(r.position.x + 5, h, row), {"turn": 0, "top": ["animals:butterfly_white",
		"animals:butterfly_yellow", "animals:butterfly_orange", "animals:ladybird", "animals:stag_beetle", "animals:dragonfly"]})
	p.put("animals:insect_frame", Vector3i(r.position.x + 10, h, row), {"turn": 0, "top": ["animals:rose_chafer"]})
	p.put("animals:insect_frame", Vector3i(r.position.x + 1, h, r.position.y + 3), {"turn": 3, "top": ["animals:butterfly_blue"]})
	return (Vector3(best.x, h, r.end.y - 3) + Vector3(0.5, 0.0, 0.5)) * CELL


## A room to show the aquariums in (the "Aquariums" bundle, the log room of insect_room): by its north wall one on a cabinet
## with two fish, a bowl with one and the large one with three; the player three cells south of them.
func tank_room(w, at: Vector3) -> Vector3:
	var room := _log_room(w, at)
	var r: Rect2i = room[0]
	var h: int = room[1]
	var p = main.session.placed
	var row := r.position.y + 1
	p.put("tools:aquarium", Vector3i(r.position.x + 1, h, row), {"turn": 0, "top": ["animals:perch", "animals:roach"]})
	p.put("tools:fish_bowl", Vector3i(r.position.x + 5, h, row), {"turn": 0, "top": ["animals:roach"]})
	p.put("tools:large_aquarium", Vector3i(r.position.x + 8, h, row), {"turn": 0, "top": ["animals:parrotfish", "animals:spawning_sockeye", "animals:pike"]})
	return (Vector3(r.position.x + 6, h, row + 3) + Vector3(0.5, 0.0, 0.6)) * CELL


## A room to show trophy fish in (backlog 2г item 16, the log room of insect_room): on its north wall (inside) a
## fireplace with a trophy board over it, a pike hung on it, and two more boards beside it: a catfish and an
## empty one; the player three cells south of the fireplace, near enough to read the pike's board.
func trophy_room(w, at: Vector3, of_beasts := false) -> Vector3:
	var room := _log_room(w, at)
	var r: Rect2i = room[0]
	var h: int = room[1]
	var best: Vector3i = room[2]
	var p = main.session.placed
	var row := r.position.y + 1
	var mid := best.x - 1
	p.put("tools:fireplace", Vector3i(mid, h, row), {"turn": 0, "fuel": 600.0})
	if of_beasts:
		# The trophies of the hunt: on two boards and in a case and a frame.
		p.put("animals:trophy_board", Vector3i(mid, h + 1, row), {"turn": 0, "text": "animals:stag_antlers|1100|randomboy"})
		p.put("animals:trophy_board", Vector3i(mid + 2, h + 1, row), {"turn": 0, "text": "animals:yak_horns|920|randomboy"})
		p.put("animals:insect_case", Vector3i(mid - 4, h + 1, row), {"turn": 0, "top": ["animals:bear_claw|1450|randomboy", "animals:wolf_fang",
			"animals:eagle_feather|560|randomboy", "animals:lion_mane", "animals:ostrich_plume", "animals:viper_slough"]})
		p.put("animals:insect_frame", Vector3i(mid + 5, h + 1, row), {"turn": 0, "top": ["animals:boar_tusks|270|randomboy"]})
		return (Vector3(best.x, h, row + 3) + Vector3(0.0, 0.0, 0.5)) * CELL
	p.put("animals:trophy_board", Vector3i(mid, h + 1, row), {"turn": 0, "text": "animals:pike|9840|randomboy"})
	p.put("animals:trophy_board", Vector3i(mid - 4, h + 1, row), {"turn": 0, "text": "animals:catfish|47250|randomboy"})
	p.put("animals:trophy_board", Vector3i(mid + 4, h + 1, row), {"turn": 0})
	return (Vector3(best.x, h, row + 3) + Vector3(0.0, 0.0, 0.5)) * CELL


## A room to show mirrors in (the "Mirrors" bundle, the log room of insect_room): on its north wall (inside) a bronze,
## a silver and a glass mirror two cells apart, the glass one in the middle, and a glass one on its west wall; the
## player `ahead` cells south of the middle one, in front of it.
func mirror_room(w, at: Vector3, ahead: float) -> Vector3:
	var room := _log_room(w, at)
	var r: Rect2i = room[0]
	var h: int = room[1]
	var best: Vector3i = room[2]
	var p = main.session.placed
	var row := r.position.y + 1
	var mid := best.x - 1
	p.put("tools:mirror_bronze", Vector3i(mid - 4, h, row), {"turn": 0})
	p.put("tools:mirror_glass", Vector3i(mid, h, row), {"turn": 0})
	p.put("tools:mirror_silver", Vector3i(mid + 4, h, row), {"turn": 0})
	p.put("tools:mirror_glass", Vector3i(r.position.x + 1, h, r.position.y + 3), {"turn": 3})
	return (Vector3(best.x, h, row + ahead) + Vector3(0.0, 0.0, 0.5)) * CELL


## A pit dug by the player (backlog 2г item 18): `spec` [east, south of its north-west cell from `feet`, width, length
## south, cells deep, filled with water (a pond) or not (an empty pit)] in the ground at `feet`'s level.
func pond(w, feet: Vector3i, spec: Array) -> void:
	var h: int = w.surface_y(feet.x, feet.z)
	for z in range(feet.z + int(spec[1]), feet.z + int(spec[1]) + int(spec[3])):
		for x in range(feet.x + int(spec[0]), feet.x + int(spec[0]) + int(spec[2])):
			for d in int(spec[4]):
				w.set_cell(x, h - 1 - d, z, Mat.WATER if spec[5] else Mat.AIR)
			main.chunks.on_cell_changed(Vector3i(x, h - 1, z))


## A trench dug from the nearest water within 30 cells of `feet` out into the land, and the pit at its end, as a player
## digs them: water fills them to its own level (ActionsDig.flood_cells, decision 214). `spec`: "len" cells, "depth"
## cells under the water's top, "bend" cells before it turns (0 for straight), "pit" the pit's side, "wide" the
## trench's width. The standing spot beside the pit.
func water_trench(w, actions, feet: Vector3i, spec: Dictionary) -> Vector3:
	var best := Vector3i.MAX
	var way := Vector2i.ZERO
	var n := int(spec.get("len", 8)) + int(spec.get("pit", 0)) + 1
	# Flat bank a level over the water for the trench's length and a cell either side: south first (toward the
	# camera), then east and west.
	for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0)]:
		var best_d := INF
		var across := Vector2i(d.y, d.x)
		for dz in range(-60, 61):
			for dx in range(-60, 61):
				var x := feet.x + dx
				var z := feet.z + dz
				var bits: int = w.water_col(x, z)
				if bits == 0 or Vector2(dx, dz).length() >= best_d:
					continue
				var level: int = WorldData.top_level(bits)
				if spec.get("sea", false) and not w.sea(x, level, z):
					continue
				var ok := true
				for i in range(1, n + 1):
					for k in range(-1, 2):
						var c := Vector2i(x, z) + d * i + across * k
						var top: int = w.surface_y(c.x, c.y) - 1
						if top < level or top > level + int(spec.get("high", 2)) or w.water_col(c.x, c.y) != 0:
							ok = false
					if not ok:
						break
				if ok:
					best = Vector3i(x, level, z)
					best_d = Vector2(dx, dz).length()
					way = d
		if best != Vector3i.MAX:
			break
	if best == Vector3i.MAX:
		return main.player.position
	var level := best.y
	var low: int = level - int(spec.get("depth", 2)) + 1
	var cols := {}
	var at := Vector2i(best.x, best.z)
	var side := Vector2i(way.y, way.x) if way.x == 0 else Vector2i(way.y, -way.x)
	var bend := int(spec.get("bend", 0))
	for i in int(spec.get("len", 8)):
		if bend > 0 and i == bend:
			way = Vector2i(1, 0) if way.y != 0 else Vector2i(0, 1)
		at += way
		for k in int(spec.get("wide", 1)):
			cols[at + side * k] = true
	var pit := int(spec.get("pit", 0))
	for dz in pit:
		for dx in pit:
			cols[at + way + Vector2i(dx - pit / 2, dz - pit / 2) + way * (pit / 2)] = true
	var dug: Array[Vector3i] = []
	for c: Vector2i in cols:
		for y in range(w.surface_y(c.x, c.y) - 1, low - 1, -1):
			if w.get_cell(c.x, y, c.y) != Mat.AIR:
				w.set_cell(c.x, y, c.y, Mat.AIR)
				actions.cell_changed.emit(Vector3i(c.x, y, c.y))
				dug.append(Vector3i(c.x, y, c.y))
	dug.reverse()
	actions._flood(dug)
	# South of the pit (the camera looks north), off the trench.
	var stand := at + way * (1 + pit / 2) + Vector2i(pit / 2 + 3, 2)
	if cols.has(stand) or w.water_col(stand.x, stand.y) != 0:
		stand += Vector2i(3, 0)
	return Vector3(stand.x + 0.5, w.surface_y(stand.x, stand.y), stand.y + 0.5) * CELL


## A cliff of stone under turf north of the player on flat ground near `at` (backlog 2к item 10), `high` cells
## high and thirteen wide, its face to the camera, with a rope with a grappling hook thrown up it from its foot
## (Ropes.spot, as a tap there throws it) and a second one hanging down it two cells east, thrown from the top.
## Returns where the player stands: "foot" before the rope, "climb" on it half way up, "top" on the cliff by
## the hook, "below" a few cells back looking at both.
func rope_cliff(w, at: Vector3, stand: String, high := 4) -> Vector3:
	var Ropes = load("res://src/shared/game/placed/ropes.gd")
	var p = main.session.placed
	# The ropes of an earlier shot of the run would hang in the air.
	for e: Dictionary in p.ropes.duplicate():
		p.take_away(e)
	var spot := Vector3i((flat_near(w, at) / CELL).floor())
	var y := spot.y
	for x in range(spot.x - 8, spot.x + 9):
		for z in range(spot.z - 12, spot.z + 5):
			for dy in range(0, high + 6):
				var c := Vector3i(x, y + dy, z)
				var m := Mat.AIR
				if z <= spot.z - 4 and dy < high:
					m = Mat.GRASS if dy == high - 1 else Mat.STONE
				if w.get_cell(c.x, c.y, c.z) != m:
					w.set_cell(c.x, c.y, c.z, m)
			if w.get_cell(x, y - 1, z) == Mat.AIR:
				w.set_cell(x, y - 1, z, Mat.DIRT)
	for c: Vector3i in w.bushes.keys():
		if c.x >= spot.x - 9 and c.x <= spot.x + 9 and c.z >= spot.z - 13 and c.z <= spot.z + 5:
			w.remove_bush(c)
	var foot := (Vector3(spot.x, y, spot.z - 2) + Vector3(0.5, 0.0, 0.5)) * CELL
	var up: Dictionary = Ropes.spot(w, foot, Vector3i(spot.x, y + 1, spot.z - 4), "tools:grapple")
	if up.has("cell"):
		p.put("tools:grapple", up.cell, {"turn": up.turn, "rope": up.rope})
	var top := (Vector3(spot.x + 2, y + high, spot.z - 5) + Vector3(0.5, 0.0, 0.5)) * CELL
	var down: Dictionary = Ropes.spot(w, top, Vector3i(spot.x + 2, y - 1, spot.z - 3), "tools:grapple")
	if down.has("cell"):
		p.put("tools:grapple", down.cell, {"turn": down.turn, "rope": down.rope})
	for dx in range(-16, 17, 8):
		for dz in [-8, 0]:
			main.chunks.on_cell_changed(Vector3i(spot.x + dx, y, spot.z + dz))
	match stand:
		"foot":
			return foot
		"climb":
			return (Vector3(spot.x, y + high / 2, spot.z - 3) + Vector3(0.5, 0.0, 0.5)) * CELL
		"top":
			return (Vector3(spot.x - 1, y + high, spot.z - 5) + Vector3(0.5, 0.0, 0.5)) * CELL
	return (Vector3(spot.x + 1, y, spot.z + 1) + Vector3(0.5, 0.0, 0.5)) * CELL


## A ready blueprint (decision 231) built at once from its record `bp` (Blueprints) (layers bottom up, rows north to south,
## letters west to east): its ground layer on the ground at `at`, north-west corner `size` / 2 off it, the trees, bushes
## and tall grass round it gone, natural ground over its ground layer inside its outline cut away, «down» blocks run down
## to solid ground. `water` [x0, z0, x1, z1, depth] off its corner: a pool dug there first (bridges, a pier). `mound`:
## earth heaped beside each column to its top block (stairs up a slope). Returns the spot `front` cells south of it.
func blueprint(w, at: Vector3, bp: Dictionary, opts := {}) -> Vector3:
	var size: Array = bp.size
	var g := Vector3i((at / CELL).floor())
	var corner := Vector3i(g.x - int(size[0]) / 2, 0, g.z - int(size[2]) / 2)
	var top: int = w.surface_y(g.x, g.z) - 1
	var ground := int(bp.get("ground", 0))
	var r := Rect2i(corner.x, corner.z, int(size[0]), int(size[2]))
	for c: Vector3i in w.bushes.keys():
		if r.grow(4).has_point(Vector2i(c.x, c.z)):
			w.remove_bush(c)
	for key: Vector2i in w.trees.keys():
		if r.grow(4).has_point(key):
			w.remove_tree(key.x, key.y)
			for y in range(top - 3, top + 20):
				if w.get_cell(key.x, y, key.y) in [Mat.LOG, Mat.LEAVES]:
					w.set_cell(key.x, y, key.y, Mat.AIR)
	for z in range(r.position.y - 6, r.end.y + 10):
		for x in range(r.position.x - 6, r.end.x + 6):
			for y in range(top - 6, top + 22):
				if w.get_cell(x, y, z) == Mat.LEAVES:
					w.set_cell(x, y, z, Mat.AIR)
	# The site levelled as the real thing would: what stands over the ground layer inside the outline cut, pits under it
	# filled with earth (only for these shots: the foundation is the blueprint's own «down» blocks).
	for z in range(r.position.y - 2, r.end.y + 2):
		for x in range(r.position.x - 2, r.end.x + 2):
			for y in range(top + 1, top + 24):
				if w.get_cell(x, y, z) != Mat.AIR:
					w.set_cell(x, y, z, Mat.AIR)
			for y in range(top - 3, top + 1):
				if w.get_cell(x, y, z) == Mat.AIR or w.get_cell(x, y, z) == Mat.WATER:
					w.set_cell(x, y, z, Mat.DIRT)
			var t: int = w.surface_y(x, z) - 1
			if Grass.has_tall(w, Vector3i(x, t, z)):
				w.set_turf(Vector3i(x, t, z), "")
	if opts.has("water"):
		var q: Array = opts.water
		for z in range(corner.z + int(q[1]), corner.z + int(q[3]) + 1):
			for x in range(corner.x + int(q[0]), corner.x + int(q[2]) + 1):
				for y in range(top - int(q[4]) - 1, top + 1):
					w.set_cell(x, y, z, Mat.WATER if y > top - int(q[4]) - 1 and y < top else (Mat.AIR if y == top else Mat.DIRT))
				w.set_cell(x, top - int(q[4]) - 1, z, Mat.index("resources:sand"))
	var parts: Dictionary = bp.get("parts", {})
	var legend: Dictionary = bp.get("legend", {})
	var layers: Array = bp.layers
	for i in layers.size():
		var y := top + i - ground
		var rows: Array = layers[i]
		for dz in rows.size():
			var row: String = rows[dz]
			for dx in row.length():
				var ch := row[dx]
				var c := Vector3i(corner.x + dx, y, corner.z + dz)
				if ch == " ":
					continue
				if ch == ".":
					w.set_cell(c.x, c.y, c.z, Mat.AIR)
					continue
				var tokens: PackedStringArray = String(legend.get(ch, "")).split(" ", false)
				if tokens.is_empty():
					continue
				var id: String = parts.get(tokens[0], tokens[0])
				var m := Mat.index(Items.get_item(id).get("place", ""))
				if m < 0:
					push_error("blueprint %s: no material %s" % [bp.id, id])
					continue
				w.set_cell(c.x, c.y, c.z, m)
				var form := 0
				var faces := {"n": 0, "e": 1, "s": 2, "w": 3}
				for k in range(1, tokens.size()):
					var f: int = {"ramp": WorldData.FORM_RAMP, "upper": WorldData.FORM_UPPER, "stairs": WorldData.FORM_STAIRS,
						"hip": WorldData.FORM_HIP, "notch": WorldData.FORM_NOTCH}.get(tokens[k], -1)
					if f >= 0:
						form = f | int(faces.get(tokens[k + 1] if k + 1 < tokens.size() else "n", 0)) << 2
					if tokens[k] == "down":
						for d in range(1, 12):
							var b: int = w.get_cell(c.x, c.y - d, c.z)
							if b != Mat.AIR and b != Mat.WATER:
								break
							w.set_cell(c.x, c.y - d, c.z, m)
				if form != 0:
					w.set_form(c.x, c.y, c.z, form)
	if opts.has("mound"):
		var w_size := int(size[0])
		var peak := 0
		for dz in range(-4, int(size[2])):
			var hi := -1
			if dz >= 0:
				for i in layers.size():
					var row: String = layers[i][dz]
					for ch in row:
						if ch != " " and ch != ".":
							hi = i
			var y_top := top + (hi - ground if dz >= 0 else peak)
			peak = maxi(peak, hi - ground)
			for x in range(corner.x - 4, corner.x + w_size + 4):
				if dz >= 0 and x >= corner.x and x < corner.x + w_size:
					continue
				for y in range(top + 1, y_top + 1):
					w.set_cell(x, y, corner.z + dz, Mat.GRASS if y == y_top else Mat.DIRT)
		for dz in range(-4, 0):
			for x in range(corner.x, corner.x + w_size):
				for y in range(top + 1, top + peak + 1):
					w.set_cell(x, y, corner.z + dz, Mat.GRASS if y == top + peak else Mat.DIRT)
	var p = main.session.placed
	for key in ["things", "extras"]:
		for t: Dictionary in bp.get(key, []):
			var c := Vector3i(corner.x + int(t.at[0]), top + int(t.at[1]) - ground, corner.z + int(t.at[2]))
			if p.is_light_item(t.item):
				p.put_light(t.item, c, 0.0, int(t.turn), int(t.get("hang", 0)))
			else:
				p.put(t.item, c, {"turn": int(t.turn), "text": Picture.made(t.item)})
	# A changed cell has three columns each way built again: farther apart than seven, one on a chunk's edge is left out.
	for dz in range(-16, int(size[2]) + 17, 7):
		for dx in range(-16, int(size[0]) + 17, 7):
			main.chunks.on_cell_changed(Vector3i(corner.x + dx, top, corner.z + dz))
	if opts.has("stand"):
		var at2 := Vector2i(corner.x + int(opts.stand[0]), corner.z + int(opts.stand[1]))
		return (Vector3(at2.x, w.surface_y(at2.x, at2.y), at2.y) + Vector3(0.5, 0.0, 0.5)) * CELL
	# The player east of it, by its middle (the view centred near it, tall ones a little south).
	return (Vector3(corner.x + int(size[0]) + 1, top + 1, corner.z + int(size[2]) / 2 + int(opts.get("front", 0))) + Vector3(0.5, 0.0, 0.5)) * CELL


## A yard round the player: the ground in the box [west, north, east, south] cells off them laid level (its top kept, a
## margin of four cells round it too), a fence along the box's edge, and in its south side at column `gate` a wicket, shut.
func yard(w, at: Vector3, box: Array, gate: int) -> void:
	var feet := Vector3i((at / CELL).floor())
	var x0 := feet.x + int(box[0])
	var z0 := feet.z + int(box[1])
	var x1 := feet.x + int(box[2])
	var z1 := feet.z + int(box[3])
	for z in range(z0 - 4, z1 + 5):
		for x in range(x0 - 4, x1 + 5):
			var top: int = w.surface_y(x, z)
			if top == feet.y:
				continue
			var m: int = w.get_cell(x, top - 1, z)
			for y in range(mini(top, feet.y), maxi(top, feet.y)):
				w.set_cell(x, y, z, Mat.AIR if top > feet.y else Mat.DIRT)
			w.set_cell(x, feet.y - 1, z, m)
			main.chunks.on_cell_changed(Vector3i(x, feet.y - 1, z))
	var p = main.session.placed
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			if x != x0 and x != x1 and z != z0 and z != z1:
				continue
			var c := Vector3i(x, feet.y, z)
			if z == z1 and x == feet.x + gate:
				p.put("tools:wicket", c)
			else:
				p.put("tools:fence", c, {"turn": 0 if z == z0 or z == z1 else 1})
