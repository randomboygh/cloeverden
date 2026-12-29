extends "res://src/shared/world/world_gen.gd"
## The benchmark's world (seed SEED, the user's ask 2026-12-10): the generator's own land of
## the plan's seed and settings (content/core/bench_world.yaml, BenchLand.plan), with the
## places the benchmark times its cases at (`places`: a forest, a meadow, a lake's shore, the
## sea, a campfire by a birch grove, another in a field of ears) within a few hundred cells
## of one another, a town of things in rows in a clearing (`town`), the latest things of the game in rows in
## another (`novelties`, the run «Новинки») and the last of those by a campfire on a lake's beach (`camp`, the quick
## check), so every run on every device draws the same land. The benchmark goes into
## it from wherever it is started and back (src/client/ui/bench/benchmark.gd); it is made anew each
## time and never saved (SaveGame.bench_next). The plan sets down its campfires, burning, the lights by one and the
## things in rows.

const Content := preload("res://src/shared/content/content.gd")
const Items := preload("res://src/shared/content/items.gd")
const SEED := preload("res://src/shared/world/world_store.gd").BENCH_SEED
const PLAN := "core/bench_world.yaml"
## The blocks of things in rows (`town`, `novelties`, `camp`), each round its own place.
const ROWS := ["town", "novelties", "camp"]
## How many cells under the top of its columns a vein of the novelties lies (`veins`).
const VEIN_DEPTH := 6

## Where the player comes into the next world made: the plan's `spawn`, or one of its places (the quick check starts in
## the forest, no trip there: Benchmark._to_bench_world).
static var come_to := "spawn"
static var _plan := {}
## The clearings round the blocks of things (_box), kept clear of the wild trees.
var _clearings: Array[Rect2i] = []
## What is laid in the novelties' ground (veins()): [material, columns, how far under their top].
var _veins: Array = []
## The patches of another land laid over this one (`lands`, _cover_row): [biome, its middle, how far it reaches].
var _lands: Array = []


func _init(_seed_value := SEED, sy := 48, _options := {}) -> void:
	# The seed and settings are the plan's: no world setting counts.
	super(int(plan().get("seed", 1)), sy, plan().get("settings", {}), false)
	seeking = false
	for block: String in ROWS:
		var box := _box(block)
		if box.has_area():
			_clearings.append(box)
	_veins = veins()
	_lands = lands()
	var at := place(come_to)
	spawn_guess = Vector3i(at.x, ground_at(at.x, at.y) + 1, at.y)


## Nothing of it decays (Session.from_saved): it lives for one run.
func decays() -> bool:
	return false


## No camp of the start by the spawn (Session.from_saved): its campfire, burning in the
## meadow, would be timed with the meadow's cases.
func starts_camp() -> bool:
	return false


## The plan (PLAN), read once.
static func plan() -> Dictionary:
	if _plan.is_empty():
		var got: Variant = Content.parsed(Content.ROOT.path_join(PLAN))
		_plan = got if got is Dictionary else {"": []}
		if not got is Dictionary:
			Journal.error("bench", "benchmark world: cannot read %s" % PLAN)
	return _plan


## The names of the plan's places (`places`).
static func place_names() -> Array:
	var v: Variant = plan().get("places", {})
	return v.keys() if v is Dictionary else []


## The column of place `name` ("spawn" or one of `places`), (0, 0) when the plan lacks it.
static func place(name: String) -> Vector2i:
	var v: Variant = plan().get(name) if name == "spawn" else plan().get("places", {}).get(name)
	return Vector2i(int(v[0]), int(v[1])) if v is Array and v.size() == 2 else Vector2i.ZERO


## The level the player stands at in place `name` where that is under the ground (`depths`: a cave's hall), 0 on it.
static func depth(name: String) -> int:
	return int(plan().get("depths", {}).get(name, 0))


## The ground's level at column x, z (the top cell's level).
func ground_at(x: int, z: int) -> int:
	return lay_out(x, z, 1, 1).heights[0]


## What the plan sets down (Placed.put_plan, a new world only): its campfires and lights (`fires`: [place,
## item, cells east, cells south]), each fire full of fuel, so they burn while the run lasts, and the things in rows
## (ROWS), a light among them lit, a hearth with the seconds of `fuel` its line gives it.
func plan_things() -> Array:
	var out := []
	var fires: Variant = plan().get("fires")
	for f: Variant in fires if fires is Array else []:
		if not f is Array or f.size() != 4 or not Items.has(str(f[1])):
			continue
		var id: String = Items.get_item(str(f[1])).id
		var c := place(str(f[0])) + Vector2i(int(f[2]), int(f[3]))
		var fuel := float(Items.get_item(id).get("fuel_max", 0.0))
		out.append([id, Vector3i(c.x, ground_at(c.x, c.y) + 1, c.y), 0] + ([fuel] if fuel > 0.0 else []))
	for block: String in ROWS:
		for t: Array in things_of(block):
			var row: Array = [t[0], Vector3i(t[1].x, ground_at(t[1].x, t[1].y) + 1, t[1].y), 0]
			if not t[2].is_empty():
				row.append_array([float(t[2].get("fuel", -1.0)), t[2]])
			out.append(row)
	return out


## The veins under the novelties' grass (`veins`: [ore, x0, z0, x1, z1], the columns east and south of their place, both
## ends in), for the plants over ore (Grass._over_ore) to come up over them, and the druses standing on it (`druses`, the
## same way): [material, the columns, how many cells under their top], a material no mod has left out.
static func veins() -> Array:
	var out := []
	var rows: Variant = plan().get("novelties")
	var at := place("novelties")
	for key: String in ["veins", "druses"]:
		var list: Variant = rows.get(key) if rows is Dictionary else null
		for v: Variant in list if list is Array else []:
			if not v is Array or v.size() != 5 or Mat.index(str(v[0])) < 0:
				continue
			var from := at + Vector2i(int(v[1]), int(v[2]))
			out.append([Mat.index(str(v[0])), Rect2i(from, at + Vector2i(int(v[3]), int(v[4])) - from + Vector2i.ONE),
				VEIN_DEPTH if key == "veins" else -1])
	return out


## The patches of another land (`lands`: [biome, its place, cells round it]): [the biome, its middle, those cells], a
## biome no mod has left out.
static func lands() -> Array:
	var out := []
	var list: Variant = plan().get("lands")
	for v: Variant in list if list is Array else []:
		if v is Array and v.size() == 3 and Biomes.index(str(v[0])) >= 0:
			out.append([Biomes.index(str(v[0])), place(str(v[1])), int(v[2])])
	return out


## The ground and the biomes of row `lz` as the generator lays them out (LandCover), then the biome of the patches
## (`lands`) on it: their trees, bushes and plants are that land's, the ground stays as it lay.
func _cover_row(lay: Dictionary, lz: int, temp: PackedByteArray, from := 0, to := -1) -> void:
	super(lay, lz, temp, from, to)
	var step: int = lay.step
	var z: int = lay.z0 + lz * step
	for l: Array in _lands:
		var dz := z - int(l[1].y)
		if absi(dz) > l[2]:
			continue
		for lx in range(from, to if to >= 0 else int(lay.w)):
			var dx: int = lay.x0 + lx * step - int(l[1].x)
			if dx * dx + dz * dz <= l[2] * l[2]:
				lay.biome[lz * int(lay.w) + lx] = l[0]


## A row of the chunk as WorldGen fills it, then the novelties' veins laid VEIN_DEPTH cells under the top of their
## columns (in stone: under the grass there are a few cells of dirt) and their druses on it.
func _fill_row(key: Vector2i, lay: Dictionary, row: int) -> void:
	super(key, lay, row)
	var z := key.y * CHUNK + row
	for v: Array in _veins:
		var box: Rect2i = v[1]
		if z < box.position.y or z >= box.end.y:
			continue
		var c: WorldData.Chunk = world.chunks[key]
		for lx in CHUNK:
			var x := key.x * CHUNK + lx
			if x < box.position.x or x >= box.end.x:
				continue
			var y: int = lay.heights[(row + MARGIN) * WINDOW + lx + MARGIN] - int(v[2])
			if y > 0:
				c.cells[(y << WorldData.LAYER_SHIFT) | (row << WorldData.SHIFT) | lx] = v[0]
				c.air[(row << WorldData.SHIFT) | lx] &= ~(1 << y)


## The things of block `block` (one of ROWS: rows of things round the place of that name): [item,
## north-west column, what it holds ({items: [[item, count]]}, Placed.put_plan)], in the plan's order along the rows.
## A thing is its item, or [item, {items: …}] (a hive with its bees); an item no mod has is left out. A block whose
## `things` name another has the last of that one's, as many as its rows hold.
static func things_of(block: String) -> Array:
	var out := []
	var rows: Variant = plan().get(block)
	if not rows is Dictionary or not rows.get("rows") is Array or not rows.rows.size() in [5, 6]:
		return out
	var r: Array = rows.rows
	var list: Variant = rows.get("things")
	var last := 0
	if list is String:
		list = plan().get(list, {}).get("things")
		last = int(r[2]) * int(r[3])
	var things := []
	for t: Variant in list if list is Array else []:
		var id := str(t[0]) if t is Array and not t.is_empty() else str(t)
		if Items.has(id):
			things.append([Items.get_item(id).id, t[1] if t is Array and t.size() > 1 and t[1] is Dictionary else {}])
	if things.is_empty():
		return out
	if last > 0:
		things = things.slice(-last)
	var at := place(block) + Vector2i(int(r[0]), int(r[1]))
	for j in int(r[3]):
		for i in int(r[2]):
			var t: Array = things[(j * int(r[2]) + i) % things.size()]
			out.append([t[0], at + Vector2i(i, j) * _step(r), t[1]])
	return out


## The cells from one thing of rows `r` (a block's `rows`) to the next, east and south.
static func _step(r: Array) -> Vector2i:
	return Vector2i(int(r[4]), int(r[-1]))


## The cells round block `block`'s things kept clear of the wild trees (its `margin`; a thing stands on 2 by 2, the
## block's step between them the most).
static func _box(block: String) -> Rect2i:
	var list := things_of(block)
	if list.is_empty():
		return Rect2i()
	var rows: Dictionary = plan()[block]
	var step := _step(rows.rows)
	var side := maxi(2, mini(step.x, step.y) - 1)
	var box := Rect2i(list[0][1], Vector2i(side, side))
	for t: Array in list:
		box = box.merge(Rect2i(t[1], Vector2i(side, side)))
	return box.grow(int(rows.get("margin", 4)))


## The wild trees of a chunk off the clearings of the blocks of things (WorldGen's).
func _tree_candidates(key: Vector2i, lay: Dictionary) -> Array:
	if _clearings.is_empty():
		return super(key, lay)
	return super(key, lay).filter(func(t: Array) -> bool:
		var at := Vector2i(t[0], t[1])
		return not _clearings.any(func(b: Rect2i) -> bool: return b.has_point(at)))
