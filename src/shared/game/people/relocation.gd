extends RefCounted
## Moving house to another world (a playtest action, «Тестирование» → «Мир» → «Переезд»): what the player made
## round them is taken out of one world as a bundle of plain data and set down in another, as near a point asked
## for as a fitting place allows, the ground there reshaped to the old one where it differs; then every block,
## thing and bed is looked for where it ought to be.
##
## What the player made (gather): within `radius` columns of the player, the cells that are not the generator's
## (WorldData.WILD cleared: built, dug, tilled) but water (the generator's water carries no WILD either), the
## things set down that are not another player's (`by`), the lights and the beds' and sown grass's records. The
## columns those take are the footprint; each is kept as a profile from its lowest made cell or its ground
## (wild_top), whichever is lower, up to its highest made cell or thing: made cells as they are (material by id,
## form), the generator's ground as ground, air as air.
##
## Where it goes (Search, a few candidates a step: the phone is slow): candidate places round the point asked for,
## ring by ring outwards, each scored by the cells the profiles would change there (ground to dig or fill, water,
## trees, others' made cells), the vertical shift the median of the columns'; a place free of things not ours and
## inside the chunks made. The first ring with a place GOOD enough ends it, else the best of all.
##
## How it is set down (apply): trees and bushes on the footprint and round it taken away, each profile written
## (made cells as they were, ground only where there is none, air where there was air), the column cleared over it,
## filled under it down to the ground, then the beds, the things and the lights. check then looks for each.
##
## Plain data all through (a bundle is written to a file between the two worlds): cells as [x, y, z] off the origin,
## materials and items by id, so the other world's numbers (Mat.remap, its bundles) do not matter.

const Growth := preload("res://src/shared/world/growth.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Items := preload("res://src/shared/content/items.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")

const FORMAT := 1
## The radii (columns) the player may pick, and the one by default.
const RADII: Array[int] = [8, 16, 24, 32, 48]
const RADIUS := 24
## Columns round the point asked for a place is looked for in, and the step between the places tried.
const SEARCH := 40
const STEP := 2
## A place whose mean change a column is no more than this is taken in the first ring that has one.
const GOOD := 0.4
## The score of a column of water (filled), of a tree on it (felled), of a cell another made (taken away).
const WATER_COST := 3.0
const TREE_COST := 2.0
const MADE_COST := 6.0
## The score of each column of distance from the point asked for (nearer wins between alike places).
const DISTANCE_COST := 0.05
## Most columns a place is scored by (the footprint sampled evenly past it).
const SAMPLES := 300
## Columns round the ground eased (BLEND) whose trees go too (a crown leans over the roof: a 3D tree's crown is drawn,
## not cells).
const TREE_MARGIN := 4
## How far a tree's crown may reach from its trunk (its leaves taken with it).
const CROWN := 8
## Levels a thing is taken to stand up to over its cell (the column kept free over it).
const THING_HIGH := 2

## Columns round what was made whose ground goes along as it lay (the yard before a door, the path round a house),
## and the columns past them whose ground is eased from that to the new world's own.
const MARGIN := 3
const BLEND := 4

## Profile entries' kinds: air, the generator's ground (written only where there is none), a made cell, water, a
## dug cell (air made by someone: a cellar stays dug in a later move).
const AIR := 0
const GROUND := 1
const MADE := 2
const WATER := 3
const DUG := 4


# --- Taking a world's part out --------------------------------------------------------------------

## What the player made within `radius` columns of cell `center` in `world` (WorldData) with `placed` (Placed): a
## bundle {"format", "radius", "origin": [x, y, z] (the center column at its median ground), "columns": [[dx, dz,
## lo, profile]...] (lo the profile's lowest level off the origin; profile [[n, kind, material id, form]...] runs
## upwards), "things": [records (Placed.record, cell off the origin)], "lights", "fields": [[dx, dy, dz, record]],
## "turf": [[dx, dy, dz, crop]], "counts"}. Things another player set down (`by` not `me`) stay.
static func gather(world, placed, center: Vector3i, radius: int, me: int) -> Dictionary:
	var cols := {}
	var r2 := radius * radius
	for dz in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			if dx * dx + dz * dz > r2:
				continue
			var x := center.x + dx
			var z := center.z + dz
			if _made_bits(world, x, z) != 0:
				cols[Vector2i(x, z)] = true
	var things: Array = []
	var lights: Array = []
	var tops := {}
	for e: Dictionary in placed.near(Vector2i(center.x - radius, center.z - radius), Vector2i(center.x + radius, center.z + radius)):
		if not _ours(e, center, r2, me):
			continue
		things.append(e)
		for c: Vector3i in placed.cells_of(e):
			_add_top(cols, tops, c)
	for e: Dictionary in placed.lights:
		if _ours(e, center, r2, me):
			lights.append(e)
			_add_top(cols, tops, e.cell)
	var fields: Array = []
	var turf: Array = []
	for key: Vector2i in _keys_round(center, radius):
		for cell: Vector3i in world.fields_in(key):
			# The woods' undergrowth stays where it stands.
			if _within(cell, center, r2) and world.field_at(cell)[2] != Growth.UNDERGROWTH:
				fields.append(cell)
				cols[Vector2i(cell.x, cell.z)] = true
		for cell: Vector3i in world.turf.get(key, {}):
			if _within(cell, center, r2) and str(world.turf[key][cell]) != "":
				turf.append(cell)
				cols[Vector2i(cell.x, cell.z)] = true
	# The ground round it goes along as it lay (MARGIN), so a door does not open into a hill.
	var core := cols.keys()
	for col: Vector2i in core:
		for dz in range(-MARGIN, MARGIN + 1):
			for dx in range(-MARGIN, MARGIN + 1):
				var c: Vector2i = col + Vector2i(dx, dz)
				if not cols.has(c) and world.chunk_at(c.x, c.y) != null:
					cols[c] = true
	# The origin stands at the middle of the grounds under the footprint.
	var grounds: Array[int] = []
	for col: Vector2i in cols:
		grounds.append(world.wild_top(col.x, col.y))
	grounds.sort()
	var oy: int = grounds[grounds.size() / 2] + 1 if not grounds.is_empty() else world.surface_y(center.x, center.z)
	var origin := Vector3i(center.x, oy, center.z)
	var columns: Array = []
	var counts := {"blocks": 0, "things": things.size(), "lights": lights.size(), "fields": fields.size(),
		"turf": turf.size(), "items": 0, "columns": cols.size()}
	for col: Vector2i in cols:
		var c := _column(world, col, tops.get(col, -1))
		counts.blocks += c.blocks
		columns.append([col.x - origin.x, col.y - origin.z, c.lo - origin.y, c.profile])
	var out := {"format": FORMAT, "radius": radius, "origin": [origin.x, origin.y, origin.z], "columns": columns,
		"things": [], "lights": [], "fields": [], "turf": [], "counts": counts}
	for e: Dictionary in things:
		var d := _moved(Placed.record(e), -origin)
		# The day it was set down is one of this world's.
		d.erase("set_day")
		out.things.append(d)
		counts.items += _items_in(d)
	for e: Dictionary in lights:
		out.lights.append(_moved(Placed.record(e), -origin))
	for cell: Vector3i in fields:
		var o: Vector3i = cell - origin
		out.fields.append([o.x, o.y, o.z, (world.field_at(cell) as Array).duplicate()])
	for cell: Vector3i in turf:
		var o: Vector3i = cell - origin
		out.turf.append([o.x, o.y, o.z, str(world.turf_at(cell))])
	return out


## Takes what `bundle` (gather, from this same world, unmoved) holds out of `world` and `placed`: the things and
## lights, the made cells (air: the ground under them as the generator left it, the dug cells still dug), the beds'
## and sown grass's records. The cells changed by column, for the caller to show ([Vector3i]).
static func take_out(world, placed, bundle: Dictionary) -> Array:
	var origin := _origin(bundle)
	var gone := {}
	for d: Dictionary in bundle.things:
		gone[_cell_of(d) + origin] = d.item
	for d: Dictionary in bundle.lights:
		gone[_cell_of(d) + origin] = d.item
	for e: Dictionary in placed.things.duplicate() + placed.lights.duplicate():
		if gone.get(e.cell, "") == e.item:
			placed.take_away(e)
	var changed: Array = []
	for t: Array in bundle.turf:
		world.set_turf(origin + Vector3i(t[0], t[1], t[2]), null)
	for c: Array in bundle.columns:
		var x: int = origin.x + int(c[0])
		var z: int = origin.z + int(c[1])
		var y: int = origin.y + int(c[2])
		var any := false
		for run: Array in c[3]:
			for i in int(run[0]):
				if int(run[1]) == MADE:
					world.set_cell(x, y, z, Mat.AIR)
					any = true
				y += 1
		if any:
			changed.append(Vector3i(x, y - 1, z))
	return changed


## Whether placed thing `e` is within r2 (squared columns) of `center` and not another player's.
static func _ours(e: Dictionary, center: Vector3i, r2: int, me: int) -> bool:
	return _within(e.cell, center, r2) and not (e.get("by") is int and e.by != me)


static func _within(cell: Vector3i, center: Vector3i, r2: int) -> bool:
	var dx := cell.x - center.x
	var dz := cell.z - center.z
	return dx * dx + dz * dz <= r2


## The highest level a thing takes in column `c` (cols and tops by column).
static func _add_top(cols: Dictionary, tops: Dictionary, c: Vector3i) -> void:
	var col := Vector2i(c.x, c.z)
	cols[col] = true
	tops[col] = maxi(int(tops.get(col, -1)), c.y + THING_HIGH)


## The chunks within `radius` columns of `center`.
static func _keys_round(center: Vector3i, radius: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var lo := WorldData.chunk_key(center.x - radius, center.z - radius)
	var hi := WorldData.chunk_key(center.x + radius, center.z + radius)
	for cz in range(lo.y, hi.y + 1):
		for cx in range(lo.x, hi.x + 1):
			out.append(Vector2i(cx, cz))
	return out


## The levels of column (x, z) built by someone, as bits: solid cells not the generator's (WorldData.WILD cleared)
## but water, leaves and trunks (trees grow and fall by set_cell, the generator's water has no WILD); 0 where no
## chunk is kept. With `dug`, the cells not the generator's that are air instead (dug out, a tree's gone).
static func _made_bits(world, x: int, z: int, dug := false) -> int:
	var c = world.chunk_at(x, z)
	if c == null:
		return 0
	var col := ((z & WorldData.MASK) << WorldData.SHIFT) | (x & WorldData.MASK)
	if dug:
		return ~c.wild[col] & c.air[col] & world.all_bits
	return ~c.wild[col] & ~(c.water[col] | c.air[col] | c.leaf[col] | c.logs[col]) & world.all_bits


## Column `col`'s profile: {"lo", "profile", "blocks"} from the lowest of its ground, its lowest built cell and its
## lowest dug cell under its ground (a cellar) up to the higher of its highest built cell and `top` (a thing's).
static func _column(world, col: Vector2i, top: int) -> Dictionary:
	var made := _made_bits(world, col.x, col.y)
	var dug := _made_bits(world, col.x, col.y, true)
	var ground: int = world.wild_top(col.x, col.y)
	var lo := ground
	var hi := maxi(ground, top)
	if made != 0:
		lo = mini(lo, _low_level(made))
		hi = maxi(hi, WorldData.top_level(made))
	if dug != 0:
		lo = mini(lo, _low_level(dug))
	lo = maxi(lo, 0)
	var profile: Array = []
	var blocks := 0
	for y in range(lo, hi + 1):
		var entry := _entry(world, col.x, y, col.y, made & (1 << y) != 0, dug & (1 << y) != 0)
		if entry[0] == MADE:
			blocks += 1
		if not profile.is_empty() and profile[-1][1] == entry[0] and profile[-1][2] == entry[1] and profile[-1][3] == entry[2]:
			profile[-1][0] += 1
		else:
			profile.append([1, entry[0], entry[1], entry[2]])
	return {"lo": lo, "profile": profile, "blocks": blocks}


## The lowest set bit's level of `bits` (not 0).
static func _low_level(bits: int) -> int:
	var y := 0
	while bits & (1 << y) == 0:
		y += 1
	return y


## Cell x, y, z as a profile entry [kind, material id, form] (`made`: built by someone, `dug`: air made by someone).
static func _entry(world, x: int, y: int, z: int, made: bool, dug: bool) -> Array:
	var m: int = world.get_cell(x, y, z)
	if m == Mat.WATER:
		return [WATER, "", 0]
	if m == Mat.AIR:
		return [DUG if dug else AIR, "", 0]
	if made:
		return [MADE, Mat.IDS[m], world.form_at(x, y, z)]
	# The generator's trees are not ground: they go with the place (apply clears the column).
	if m == Mat.LEAVES or m == Mat.LOG or not Mat.is_solid(m):
		return [AIR, "", 0]
	return [GROUND, Mat.IDS[m], 0]


## Record `d` (Placed.record) with its cell moved by `by`.
static func _moved(d: Dictionary, by: Vector3i) -> Dictionary:
	var out := d.duplicate(true)
	var c := _cell_of(d) + by
	out.cell = [c.x, c.y, c.z]
	return out


static func _cell_of(d: Dictionary) -> Vector3i:
	return Vector3i(int(d.cell[0]), int(d.cell[1]), int(d.cell[2]))


static func _origin(bundle: Dictionary) -> Vector3i:
	var o: Array = bundle.origin
	return Vector3i(int(o[0]), int(o[1]), int(o[2]))


## How many things a thing's record holds in its store (Inventory.to_dict: slots [id, count, ...]).
static func _items_in(d: Dictionary) -> int:
	var n := 0
	if d.get("items") is Dictionary:
		for s: Variant in d.items.get("slots", []):
			if s is Array and s.size() > 1:
				n += int(s[1])
	return n


# --- Where it goes ------------------------------------------------------------------------------

## An object of this script is the search for a place (see the head of the file), a few candidates a `step`: `done`
## once over, then `at` (the origin's place in this world) and `score` (the mean change a column there).
var world
var placed
var bundle: Dictionary
var target: Vector2i
var done := false
var at := Vector3i.ZERO
var score := INF
var found := false
## The candidates tried and the ring under way.
var tried := 0
var _ring := 0
var _left: Array[Vector2i] = []
var _best := INF
var _samples: Array = []
var _span := Rect2i()

func _init(w = null, p = null, b := {}, near := Vector2i.ZERO) -> void:
	if w == null:
		return
	world = w
	placed = p
	bundle = b
	target = near
	var cols: Array = bundle.columns
	var every := maxi(1, ceili(float(cols.size()) / SAMPLES))
	for i in range(0, cols.size(), every):
		_samples.append(cols[i])
	var lo := Vector2i(0, 0)
	var hi := Vector2i(0, 0)
	for c: Array in cols:
		lo = Vector2i(mini(lo.x, int(c[0])), mini(lo.y, int(c[1])))
		hi = Vector2i(maxi(hi.x, int(c[0])), maxi(hi.y, int(c[1])))
	_span = Rect2i(lo, hi - lo + Vector2i.ONE)
	_left = [target]

## Tries candidates for up to `budget_us`; true once over.
func step(budget_us: int) -> bool:
	var from := Time.get_ticks_usec()
	while not done:
		if _left.is_empty():
			if found and _best <= GOOD or _ring * STEP >= SEARCH:
				done = true
				break
			_ring += 1
			_left = _ring_of(_ring)
		var cand: Vector2i = _left.pop_back()
		tried += 1
		var got := score_at(cand)
		if got.ok:
			var s: float = got.score + DISTANCE_COST * Vector2(cand - target).length()
			if s < _best:
				_best = s
				score = got.score
				at = Vector3i(cand.x, got.y, cand.y)
				found = true
		if Time.get_ticks_usec() - from >= budget_us:
			break
	return done

## The candidates of ring `n` (STEP columns a ring), round the target.
func _ring_of(n: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var d := n * STEP
	for i in range(-n, n + 1):
		out.append(target + Vector2i(i * STEP, -d))
		out.append(target + Vector2i(i * STEP, d))
	for i in range(-n + 1, n):
		out.append(target + Vector2i(-d, i * STEP))
		out.append(target + Vector2i(d, i * STEP))
	return out

## The origin put over column `cand`: {"ok", "score" (mean change a column), "y" (the origin's level)}. Not ok
## where a chunk it needs is not made or a thing not moved stands on its footprint.
func score_at(cand: Vector2i) -> Dictionary:
	var reach := BLEND + TREE_MARGIN + CROWN
	var lo := cand + _span.position - Vector2i.ONE * reach
	var hi := cand + _span.end + Vector2i.ONE * reach
	for k: Vector2i in [WorldData.chunk_key(lo.x, lo.y), WorldData.chunk_key(hi.x, lo.y),
			WorldData.chunk_key(lo.x, hi.y), WorldData.chunk_key(hi.x, hi.y)]:
		if not world.has_chunk(k):
			return {"ok": false}
	if not placed.near(cand + _span.position, cand + _span.end).is_empty():
		return {"ok": false}
	# The level each sampled column's ground would ask of the origin.
	var shifts: Array[int] = []
	var tops: Array[int] = []
	var cost := 0.0
	for c: Array in _samples:
		var x: int = cand.x + int(c[0])
		var z: int = cand.y + int(c[1])
		var ground := ground_of(c)
		var t: int = top_at(world, x, z)
		if t < 0:
			return {"ok": false}
		tops.append(t)
		shifts.append(t - ground)
		if world.water_col(x, z) != 0:
			cost += WATER_COST
		if world.trees.has(Vector2i(x, z)):
			cost += TREE_COST
		if _made_bits(world, x, z) != 0:
			cost += MADE_COST
	var sorted := shifts.duplicate()
	sorted.sort()
	var y: int = sorted[sorted.size() / 2]
	for s: int in shifts:
		cost += absi(s - y)
	return {"ok": true, "score": cost / maxf(1.0, _samples.size()), "y": y}


## The ground level of column entry `c` (bundle columns) off the origin, one below it: the highest GROUND or MADE
## cell under the first air, else the profile's lowest level less one.
static func ground_of(c: Array) -> int:
	var y: int = int(c[2])
	var ground := y - 1
	for run: Array in c[3]:
		var kind := int(run[1])
		if kind == AIR or kind == WATER or kind == DUG:
			break
		y += int(run[0])
		ground = y - 1
	return ground


## The top of the ground of column (x, z) in `world`: the highest solid cell that is not leaves nor a trunk (water's
## bed under water); -1 where no chunk is kept.
static func top_at(world, x: int, z: int) -> int:
	var c = world.chunk_at(x, z)
	if c == null:
		return -1
	var col := ((z & WorldData.MASK) << WorldData.SHIFT) | (x & WorldData.MASK)
	return maxi(0, WorldData.top_level(~(c.air[col] | c.leaf[col] | c.logs[col] | c.water[col]) & world.all_bits))


# --- Setting it down ----------------------------------------------------------------------------

## Sets `bundle` (gather) down in `world` and `placed` with its origin at `at` (a Search's): the trees and bushes on
## and round the footprint taken away, each column's profile written, the column cleared over it and filled under it
## down to the ground, the ground round it eased into the land (BLEND), then the beds, the sown grass, the things and
## the lights. The ground written stays the generator's (WILD, sloped as natural ground, never gathered by a later
## move); the built and dug cells are the player's. A cell of each column changed, for the caller to show ([Vector3i]).
static func apply(world, placed, bundle: Dictionary, at: Vector3i) -> Array:
	var foot := {}
	for c: Array in bundle.columns:
		foot[Vector2i(at.x + int(c[0]), at.z + int(c[1]))] = c
	var ring := _blend_ring(foot, at)
	var cleared := foot.duplicate()
	cleared.merge(ring)
	var changed: Array = _clear_trees(world, cleared)
	for c: Array in bundle.columns:
		var x: int = at.x + int(c[0])
		var z: int = at.z + int(c[1])
		var lo: int = at.y + int(c[2])
		for b: Vector3i in world.bushes_in(x & ~WorldData.MASK, z & ~WorldData.MASK):
			if b.x == x and b.z == z:
				world.remove_bush(b)
		var y := lo
		var fill := -1
		for run: Array in c[3]:
			var kind := int(run[1])
			var m := _material(str(run[2])) if kind == MADE or kind == GROUND else -1
			if fill < 0 and m >= 0:
				fill = m
			for i in int(run[0]):
				_write(world, x, y, z, kind, m, int(run[3]))
				y += 1
		# Clear over it (a slope, a crown, a cliff's foot), fill under it down to the ground.
		for over in range(y, world.size_y):
			if world.get_cell(x, over, z) != Mat.AIR:
				_ground(world, x, over, z, Mat.AIR)
		var under := lo - 1
		while under >= 0 and _open(world.get_cell(x, under, z)):
			_ground(world, x, under, z, fill if fill >= 0 else Mat.DIRT)
			under -= 1
		changed.append(Vector3i(x, lo, z))
	for col: Vector2i in ring:
		if _ease(world, col, ring[col]):
			changed.append(Vector3i(col.x, at.y, col.y))
	for f: Array in bundle.fields:
		world.set_field(at + Vector3i(f[0], f[1], f[2]), (f[3] as Array).duplicate())
	for t: Array in bundle.turf:
		world.set_turf(at + Vector3i(t[0], t[1], t[2]), str(t[3]))
	for d: Dictionary in bundle.things:
		var id := Items.canon(str(d.item))
		if Items.has(id):
			placed.put(Items.get_item(id).id, _cell_of(d) + at, Placed.more_of(d))
	for d: Dictionary in bundle.lights:
		var id := Items.canon(str(d.item))
		if Items.has(id):
			placed.put_light(Items.get_item(id).id, _cell_of(d) + at, float(d.get("burnt", 0.0)), posmod(int(d.get("turn", 0)), 4),
				int(d.get("hang", Placed.HANG_NONE)))
	return changed


## The columns within BLEND of footprint `foot` (columns -> bundle column) and not on it: column -> [the ground's top
## level of the nearest footprint column once written, its distance in steps].
static func _blend_ring(foot: Dictionary, at: Vector3i) -> Dictionary:
	var out := {}
	var front := {}
	for col: Vector2i in foot:
		front[col] = at.y + ground_of(foot[col])
	for step in range(1, BLEND + 1):
		var next := {}
		for col: Vector2i in front:
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					var n: Vector2i = col + Vector2i(dx, dz)
					if foot.has(n) or out.has(n) or next.has(n):
						continue
					next[n] = front[col]
		for n: Vector2i in next:
			out[n] = [next[n], step]
		front = next
	return out


## Eases the ground of ring column `col` toward the footprint's: its top moved from where it is to the share of the
## way to `edge` [top level, steps] its distance leaves (all the way beside the footprint, a little at the ring's far
## side); a column of water stays. Whether it changed.
static func _ease(world, col: Vector2i, edge: Array) -> bool:
	if world.chunk_at(col.x, col.y) == null or world.water_col(col.x, col.y) != 0:
		return false
	var t := top_at(world, col.x, col.y)
	var want := roundi(lerpf(float(edge[0]), float(t), float(edge[1]) / (BLEND + 1)))
	if want == t:
		return false
	var top: int = world.get_cell(col.x, t, col.y)
	if not Mat.is_solid(top):
		top = Mat.DIRT
	if want < t:
		for y in range(want + 1, t + 1):
			_ground(world, col.x, y, col.y, Mat.AIR)
		_ground(world, col.x, want, col.y, top)
	else:
		for y in range(t + 1, want + 1):
			_ground(world, col.x, y, col.y, top)
	return true


## Cell x, y, z made `m` as the generator's own (WILD): ground or air a move reshaped, not the player's.
static func _ground(world, x: int, y: int, z: int, m: int) -> void:
	world.set_cell(x, y, z, m)
	world.set_natural(x, y, z, true)


## Material `id` in this world's numbers, -1 when this world has none such.
static func _material(id: String) -> int:
	return Mat.index(id) if id != "" else -1


## Whether a cell of material `m` holds nothing up (air, water, a tree's).
static func _open(m: int) -> bool:
	return m == Mat.AIR or m == Mat.WATER or m == Mat.LEAVES or m == Mat.LOG


## Writes profile entry `kind` (material `m`, `form`) into cell x, y, z.
static func _write(world, x: int, y: int, z: int, kind: int, m: int, form: int) -> void:
	var was: int = world.get_cell(x, y, z)
	match kind:
		MADE:
			if m >= 0:
				world.set_cell(x, y, z, m)
				if form != 0:
					world.set_form(x, y, z, form)
		GROUND:
			# The ground there stays as the generator left it; only where there is none it is filled.
			if _open(was):
				_ground(world, x, y, z, m if m >= 0 else Mat.DIRT)
		WATER:
			if was != Mat.WATER:
				world.set_cell(x, y, z, Mat.WATER)
		DUG:
			world.set_cell(x, y, z, Mat.AIR)
		_:
			if was != Mat.AIR:
				_ground(world, x, y, z, Mat.AIR)


## Takes away the trees whose trunks stand on columns `foot` or within TREE_MARGIN of them: their trunks
## and the leaves nearer to them than to a tree kept (within CROWN of the trunk). A cell of each, changed.
static func _clear_trees(world, foot: Dictionary) -> Array:
	var near := {}
	for col: Vector2i in foot:
		for dz in range(-TREE_MARGIN, TREE_MARGIN + 1):
			for dx in range(-TREE_MARGIN, TREE_MARGIN + 1):
				near[col + Vector2i(dx, dz)] = true
	var lo := Vector2i(1 << 30, 1 << 30)
	var hi := -lo
	for col: Vector2i in near:
		lo = Vector2i(mini(lo.x, col.x), mini(lo.y, col.y))
		hi = Vector2i(maxi(hi.x, col.x), maxi(hi.y, col.y))
	var gone: Array[Vector2i] = []
	var kept: Array[Vector2i] = []
	var reach := CROWN * 2
	for key: Vector2i in _keys_round(Vector3i((lo.x + hi.x) / 2, 0, (lo.y + hi.y) / 2), maxi(hi.x - lo.x, hi.y - lo.y) / 2 + reach):
		for col: Vector2i in world.trees_in(key):
			if near.has(col):
				gone.append(col)
			elif col.x >= lo.x - reach and col.x <= hi.x + reach and col.y >= lo.y - reach and col.y <= hi.y + reach:
				kept.append(col)
	var changed: Array = []
	for col: Vector2i in gone:
		world.remove_tree(col.x, col.y)
		var low: int = world.size_y
		var high := 0
		for y in world.size_y:
			if world.get_cell(col.x, y, col.y) == Mat.LOG:
				_ground(world, col.x, y, col.y, Mat.AIR)
				low = mini(low, y)
				high = maxi(high, y)
		if low > high:
			continue
		for z in range(col.y - CROWN, col.y + CROWN + 1):
			for x in range(col.x - CROWN, col.x + CROWN + 1):
				var d := Vector2i(x, z).distance_squared_to(col)
				if kept.any(func(k: Vector2i) -> bool: return Vector2i(x, z).distance_squared_to(k) < d):
					continue
				for y in range(low, mini(world.size_y, high + CROWN + 2)):
					if world.get_cell(x, y, z) == Mat.LEAVES:
						_ground(world, x, y, z, Mat.AIR)
		for dz in range(-CROWN, CROWN + 1, WorldData.CHUNK / 2):
			for dx in range(-CROWN, CROWN + 1, WorldData.CHUNK / 2):
				changed.append(Vector3i(col.x + dx, low, col.y + dz))
	return changed


# --- Looking for each -----------------------------------------------------------------------------

## Whether everything `bundle` holds stands in `world` and `placed` as it was, its origin at `at`: {"ok", "blocks",
## "things", "lights", "fields", "items": [found, of], "lost": [up to LOST_SHOWN lines saying what is not there]}.
static func check(world, placed, bundle: Dictionary, at: Vector3i) -> Dictionary:
	var out := {"ok": true, "blocks": [0, 0], "things": [0, 0], "lights": [0, 0], "fields": [0, 0], "items": [0, 0],
		"lost": []}
	for c: Array in bundle.columns:
		var x: int = at.x + int(c[0])
		var z: int = at.z + int(c[1])
		var y: int = at.y + int(c[2])
		for run: Array in c[3]:
			for i in int(run[0]):
				if int(run[1]) == MADE:
					out.blocks[1] += 1
					var m := _material(str(run[2]))
					if m >= 0 and world.get_cell(x, y, z) == m and (int(run[3]) == 0 or world.form_at(x, y, z) == int(run[3])):
						out.blocks[0] += 1
					else:
						_lose(out, "block %s at %s" % [run[2], Vector3i(x, y, z)])
				y += 1
	for d: Dictionary in bundle.things:
		out.things[1] += 1
		var n := _items_in(d)
		out.items[1] += n
		var cell := _cell_of(d) + at
		if placed.cornered(cell).any(func(here: Dictionary) -> bool: return _same(Placed.record(here), _moved(d, at))):
			out.things[0] += 1
			out.items[0] += n
		else:
			_lose(out, "thing %s at %s (%d inside)" % [d.item, cell, n])
	for d: Dictionary in bundle.lights:
		out.lights[1] += 1
		var cell := _cell_of(d) + at
		var here: Dictionary = placed.light_at(cell)
		if not here.is_empty() and _same(Placed.record(here), _moved(d, at)):
			out.lights[0] += 1
		else:
			_lose(out, "light %s at %s" % [d.item, cell])
	for f: Array in bundle.fields:
		out.fields[1] += 1
		var cell := at + Vector3i(f[0], f[1], f[2])
		if JSON.stringify(world.field_at(cell)) == JSON.stringify(f[3]):
			out.fields[0] += 1
		else:
			_lose(out, "bed at %s" % cell)
	for t: Array in bundle.turf:
		var cell := at + Vector3i(t[0], t[1], t[2])
		if str(world.turf_at(cell)) != str(t[3]):
			_lose(out, "sown %s at %s" % [t[3], cell])
	return out


## Lines of what is lost a check keeps.
const LOST_SHOWN := 20


static func _lose(out: Dictionary, line: String) -> void:
	out.ok = false
	if out.lost.size() < LOST_SHOWN:
		out.lost.append(line)


## Whether two thing records (Placed.record) say the same, as JSON (a float and an int alike: a save is JSON).
static func _same(a: Dictionary, b: Dictionary) -> bool:
	return JSON.stringify(JSON.parse_string(JSON.stringify(a)), "", true) == JSON.stringify(JSON.parse_string(JSON.stringify(b)), "", true)


## The lowest level from cell `c` up where a body stands in column (c.x, c.z): two cells free of anything solid.
static func stand_over(world, c: Vector3i) -> int:
	var y := maxi(c.y, 0)
	while y < world.size_y - 1 and (world.is_solid(c.x, y, c.z) or world.is_solid(c.x, y + 1, c.z)):
		y += 1
	return y
