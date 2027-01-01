extends RefCounted
## What lies near a start of a world: the way on foot to fresh water, clay, woods and food, and how
## many trees and plants with food stand round it. Read from the generator's layout alone (no chunks):
## columns SPAN cells apart, a row of them at a `step`, so a window reads it over frames. The search for a start
## in a chosen biome (StartFinder), the line under the map of «New world» and tools/start_check.gd
## all measure by this one rule. The ways are in cells, INF where nothing of the kind is in reach.

const Biomes := preload("res://src/shared/content/biomes.gd")
const Bushes := preload("res://src/shared/content/bushes.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Trees := preload("res://src/shared/content/trees.gd")

## Cells between the columns read, and how many of them lie each way from the start.
const SPAN := 16
const REACH := 12
const SIDE := 2 * REACH + 1
## Trees and food are counted within so many cells of the start.
const NEAR := 128.0
## Woods are where so many trees stand by the way, food where so many plants with it do.
const WOODS := 12.0
const FOOD := 3.0
## Trees stand on every second column each way (WorldGen._tree_candidates), and a tree keeps others off:
## how many stand in a square of SPAN cells where each place has the chance p is about
## TREE_PLACES * p * (1 - p)^2 (set against real chunks, 2026-12-22).
const TREE_PLACES := SPAN * SPAN / 4.0
## Pools of a swamp in reach (columns laid out as pools; some of them turn out dry) that make sure water.
const POOLS := 3
## The steps of the walk over the columns: the straight ones first, so the ways come out the
## shortest; a slanting step is as long as it is.
const STRAIGHT := SPAN
const SLANT := 23

## The start's column.
var at := Vector2i.ZERO
var done := false
var water := INF
var clay := INF
var woods := INF
var food := INF
## Trees and plants with food (fruit trees, bushes with berries) within NEAR cells.
var trees := 0.0
var plants := 0.0
## About how many of those plants give each food: item -> plants.
var foods := {}
var _rows: Array[Dictionary] = []
## By biome: [the shares of its trees by their fruit, the shares of its bushes by theirs], item -> share.
var _fruit := {}


func _init(column: Vector2i) -> void:
	at = column


## Reads a row of the land of generator `gen` (the last call walks over it); true once done.
func step(gen) -> bool:
	if done:
		return true
	if _rows.size() < SIDE:
		_rows.append(gen.lay_out_apart(at.x - REACH * SPAN, at.y + (_rows.size() - REACH) * SPAN, SIDE, 1, SPAN))
		return false
	_walk(gen)
	_rows.clear()
	done = true
	return true


## Goes over the land from the start on foot (the sea stops, rivers and lakes do not) and notes what is met.
func _walk(gen) -> void:
	# The columns with a border round them that is never entered.
	var wide := SIDE + 2
	var far := PackedInt32Array()
	far.resize(wide * wide)
	far.fill(-1)
	for i in wide:
		for border in [i, i * wide, i * wide + wide - 1, (wide - 1) * wide + i]:
			far[border] = -2
	var ways := PackedInt32Array([-1, 1, -wide, wide, -wide - 1, -wide + 1, wide - 1, wide + 1])
	var grove: int = gen._byte(0.3)
	var river_from: float = gen.rivers_from[gen.settings.rivers]
	var pools := 0
	var pools_at := INF
	var middle := (REACH + 1) * wide + REACH + 1
	far[middle] = 0
	var queue := PackedInt32Array([middle])
	var i := 0
	while i < queue.size():
		var c := queue[i]
		i += 1
		var x := c % wide - 1
		var z := c / wide - 1
		var row := _rows[z]
		var d := float(far[c])
		var level: int = row.water[x]
		var flags: int = row.flags[x]
		if level < 0:
			water = minf(water, d + _to_shore(gen, row, x, river_from))
			if Vector2(x - REACH, z - REACH).length() * SPAN <= NEAR and flags & (gen.SHEER_TOP | gen.ENTRANCE) == 0:
				_grows(gen, row, x, d, grove)
		elif flags & (gen.MARSH | gen.MIRE) == 0:
			water = minf(water, d)
		else:
			pools += 1
			if pools == POOLS:
				pools_at = d
		if row.tops[x] == gen.bank and level - int(row.heights[x]) <= 1:
			clay = minf(clay, d)
		for k in 8:
			var n := c + ways[k]
			if far[n] == -1:
				if _rows[n / wide - 1].feature[n % wide - 1] == gen.OCEAN:
					far[n] = -2
				else:
					far[n] = far[c] + (STRAIGHT if k < 4 else SLANT)
					queue.append(n)
	water = minf(water, pools_at)


## The cells from dry column `x` of a row to a lake or a river that comes nearer to it than the next
## column, as the layout tells its distances; INF for none.
func _to_shore(gen, row: Dictionary, x: int, river_from: float) -> float:
	var by := INF
	if row.kind[x] == gen.PLAIN and row.heights[x] <= gen.sea + 8:
		by = -minf(row.lake[x], row.coast[x] - gen.lake_shore)
	if row.flows[x] > 0.0 if gen.net != null else row.grids[15][x] / 127.5 - 1.0 - river_from > 0.07:
		by = minf(by, row.river[x] - 2.0)
	return maxf(0.0, by) if by <= SPAN else INF


## Counts the trees and the plants with food of the square round dry column `x`, `d` cells on foot from the start.
func _grows(gen, row: Dictionary, x: int, d: float, grove: int) -> void:
	var b: int = row.biome[x]
	var top: int = row.tops[x]
	var grass := top == Mat.GRASS
	if not _fruit.has(b):
		_fruit[b] = _fruit_of(b)
	var fruit: Array = _fruit[b]
	if grass or top in Biomes.tree_grounds(b, gen.grounds):
		var p: float = Biomes.tree_chance(b)
		if row.grids[8][x] > grove:
			p = maxf(p, Biomes.groves(b))
		if row.flags[x] & gen.WOODS != 0:
			p = maxf(p, gen.WOODS_CHANCE)
		var n := TREE_PLACES * p * (1.0 - p) * (1.0 - p)
		trees += n
		_add_food(fruit[0], n)
	var sparsity: int = Biomes.sparsity(b)
	if grass and sparsity > 0:
		_add_food(fruit[1], SPAN * SPAN / float(sparsity))
	if woods == INF and trees >= WOODS:
		woods = d
	if food == INF and plants >= FOOD:
		food = d


func _add_food(shares: Dictionary, n: float) -> void:
	for item: String in shares:
		plants += n * shares[item]
		foods[item] = foods.get(item, 0.0) + n * shares[item]


## The food most plants near the start give, "" for none.
func most_food() -> String:
	var best := ""
	for item: String in foods:
		if best == "" or foods[item] > foods[best]:
			best = item
	return best


static func _fruit_of(b: int) -> Array:
	var out := [{}, {}]
	var rec: Dictionary = Biomes.of(b)
	for s: Array in rec.get("tree_shares", []):
		var fruit: String = Trees.SPECIES[s[0]].fruit
		if fruit != "":
			out[0][fruit] = out[0].get(fruit, 0.0) + s[1]
	for s: Array in rec.get("bush_shares", []):
		var fruit: String = Bushes.TYPES[s[0]].fruit
		if fruit != "":
			out[1][fruit] = out[1].get(fruit, 0.0) + s[1]
	return out
