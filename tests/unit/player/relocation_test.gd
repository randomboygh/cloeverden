extends "res://tests/unit/test_case.gd"
## Moving house to another world (Relocation, the playtest's «Переезд»): what the player built round them is
## gathered (blocks, a chest with what it holds, a torch, a bed with its crop; another player's chest stays), taken
## out of the old world, carried as JSON, and set down in a hilly world with a tree on the spot: a place is found
## near the point asked for, the ground reshaped, the tree taken away, and the check finds every block, thing,
## light and bed where it ought to be, the chest still holding what it held.

const Relocation := preload("res://src/shared/game/people/relocation.gd")

const ME := 1
const HOME := Vector3i(24, 4, 24)


func run() -> void:
	_test_move()
	_test_fires()
	_test_hung()
	_test_lost()


## A world of `size` columns of the generator's ground (every cell WILD), the top of column x, z at `height`.call(x, z).
func _natural(height: Callable, size := 64) -> WorldData:
	var w := WorldData.new(40, Vector2i(size, size))
	for z in size:
		for x in size:
			var h: int = height.call(x, z)
			for y in w.size_y:
				var m := Mat.STONE if y < h - 1 else (Mat.DIRT if y <= h else Mat.AIR)
				if m != Mat.AIR:
					w.set_cell(x, y, z, m)
				w.set_natural(x, y, z, true)
	return w


## A house of planks round HOME on flat ground (top at level 3): a floor of 5×5, walls 3 high, a roof, a chest with
## three torches in it, a torch set down, a tilled bed with a turnip beside it, and another player's chest.
func _home() -> Array:
	var w := _natural(func(_x: int, _z: int) -> int: return 3)
	var placed := _placed(w)
	var planks := Mat.index("materials:planks")
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			w.set_cell(HOME.x + dx, HOME.y, HOME.z + dz, planks)
			w.set_cell(HOME.x + dx, HOME.y + 4, HOME.z + dz, planks)
			if absi(dx) == 2 or absi(dz) == 2:
				for y in range(1, 4):
					w.set_cell(HOME.x + dx, HOME.y + y, HOME.z + dz, planks)
	var chest := placed.put("tools:chest", HOME + Vector3i(-1, 1, -1), {"by": ME, "turn": 1})
	chest.items.add("tools:torch", 3)
	placed.put_light("tools:torch", HOME + Vector3i(1, 1, 1))
	var bed := Vector3i(HOME.x + 4, 3, HOME.z)
	w.set_cell(bed.x, bed.y, bed.z, Mat.BED)
	w.set_field(bed, ["plants:turnip", 1.5, 0.0])
	placed.put("tools:chest", HOME + Vector3i(-6, -3, 2), {"by": ME + 1})
	return [w, placed]


func _test_move() -> void:
	reseed("relocation_move")
	var old := _home()
	var w: WorldData = old[0]
	var placed: Placed = old[1]
	var bundle := Relocation.gather(w, placed, HOME, 8, ME)
	var n: Dictionary = bundle.counts
	_check(n.blocks == 25 + 25 + 16 * 3 + 1 and n.things == 1 and n.lights == 1 and n.fields == 1 and n.items == 3,
		"the house is gathered: 98 blocks and the tilled bed, the chest with 3 things in it, the torch, the bed, not the other's chest (%s)" % n)
	Relocation.take_out(w, placed, bundle)
	_check(w.get_cell(HOME.x, HOME.y + 4, HOME.z) == Mat.AIR and w.field_at(Vector3i(HOME.x + 4, 3, HOME.z)) == null
		and placed.things.size() == 1 and placed.lights.is_empty() and w.get_cell(HOME.x, 3, HOME.z) == Mat.DIRT,
		"taken out of the old world: the blocks, the bed's crop, the chest and the torch; the other's chest and the ground stay")
	# Carried to the other world as a file is.
	bundle = JSON.parse_string(JSON.stringify(bundle))
	# A hill sloping east, a tree on the point asked for.
	var w2 := _natural(func(x: int, z: int) -> int: return 3 + x / 6 + (1 if (x + z) % 7 == 0 else 0))
	var placed2 := _placed(w2)
	var tree := Vector2i(30, 30)
	w2.add_tree(tree.x, tree.y, 0)
	var top := w2.surface_y(tree.x, tree.y)
	for y in range(top, top + 5):
		w2.set_cell(tree.x, y, tree.y, Mat.LOG)
	w2.set_cell(tree.x + 1, top + 5, tree.y, Mat.LEAVES)
	var search := Relocation.new(w2, placed2, bundle, tree)
	var steps := 0
	while not search.step(2000):
		steps += 1
	_check(search.found and steps > 0 and Vector2(search.at.x - tree.x, search.at.z - tree.y).length() <= Relocation.SEARCH,
		"a place is found near the point asked for, a few candidates a step (%d steps, %d tried, score %.2f)" % [steps, search.tried, search.score])
	Relocation.apply(w2, placed2, bundle, search.at)
	var got := Relocation.check(w2, placed2, bundle, search.at)
	_check(got.ok and got.blocks == [99, 99] and got.things == [1, 1] and got.items == [3, 3] and got.lights == [1, 1]
		and got.fields == [1, 1], "everything stands where it ought to in the new world, the chest holding its 3 (%s)" % got)
	var at: Vector3i = search.at
	var chest: Dictionary = placed2.at(at + Vector3i(-1, 1, -1))
	_check(not chest.is_empty() and chest.items.count("tools:torch") == 3 and chest.get("by") == ME and chest.turn == 1,
		"the chest keeps its owner, its turn and what it holds")
	var inside := at + Vector3i(0, 1, 0)
	_check(w2.get_cell(inside.x, inside.y, inside.z) == Mat.AIR and w2.get_cell(inside.x, inside.y + 2, inside.z) == Mat.AIR,
		"the hill is dug out inside the house")
	var under := true
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			under = under and Mat.is_solid(w2.get_cell(at.x + dx, at.y - 1, at.z + dz))
	_check(under, "the floor stands on ground everywhere (filled where the hill fell away)")
	var again := Relocation.gather(w2, placed2, at + Vector3i(0, 0, 0), 8, ME)
	_check(again.counts.blocks == 99 and again.counts.things == 1,
		"gathered again there it is the same house: the ground reshaped stays the generator's (%s)" % again.counts)
	if absi(at.x - tree.x) <= 3 and absi(at.z - tree.y) <= 3:
		_check(not w2.trees.has(tree) and w2.get_cell(tree.x, top + 2, tree.y) != Mat.LOG, "the tree on the spot is taken away")


## Fires go over burning or cold; when they burned (Placed.burned) went by the old world's clock and stays there.
func _test_fires() -> void:
	reseed("relocation_fires")
	var old := _home()
	var placed: Placed = old[1]
	placed.clock = Clock.new()
	placed.clock.ran = 5000.0
	placed.put(Placed.CAMPFIRE, HOME + Vector3i(1, 1, -1), {"by": ME, "fuel": 300.0})
	placed.put_out(placed.put(Placed.CAMPFIRE, HOME + Vector3i(-1, 1, 1), {"by": ME, "fuel": 200.0}))
	var bundle: Dictionary = JSON.parse_string(JSON.stringify(Relocation.gather(old[0], placed, HOME, 8, ME)))
	var w2 := _natural(func(_x: int, _z: int) -> int: return 5)
	var placed2 := _placed(w2)
	placed2.clock = Clock.new()
	placed2.clock.ran = 100.0
	var at := Vector3i(30, 6, 30)
	Relocation.apply(w2, placed2, bundle, at)
	var got := Relocation.check(w2, placed2, bundle, at)
	_check(got.ok and got.things == [3, 3], "the fires are there as they were (%s)" % got)
	var burning: Dictionary = placed2.at(at + Vector3i(1, 1, -1))
	var cold: Dictionary = placed2.at(at + Vector3i(-1, 1, 1))
	_check(burning.lit and Placed.burned(burning) == [100.0, INF] and not cold.lit and Placed.burned(cold) == [0.0, 0.0],
		"in the new world one burns from now on, the other has not burned yet")


## A torch hung on the wall hangs on it in the new world too, and stays there.
func _test_hung() -> void:
	reseed("relocation_hung")
	var old := _home()
	var on_wall := Vector3i(0, 2, -1)
	old[1].put_light("tools:torch", HOME + on_wall, 0.0, 0, 1)
	var bundle: Dictionary = JSON.parse_string(JSON.stringify(Relocation.gather(old[0], old[1], HOME, 8, ME)))
	var w2 := _natural(func(_x: int, _z: int) -> int: return 5)
	for key: Vector2i in w2.chunks:
		w2.chunks[key].final = true
	var placed2 := _placed(w2)
	var at := Vector3i(30, 6, 30)
	Relocation.apply(w2, placed2, bundle, at)
	var got := Relocation.check(w2, placed2, bundle, at)
	placed2.step(0.1)
	_check(got.ok and got.lights == [2, 2] and Placed.hang_of(placed2.light_at(at + on_wall)) == 1,
		"a torch hung on a wall hangs there in the new world (%s, %s)" % [got, placed2.lights])


## A block of a material the new world lacks and a thing taken away after: the check says what is lost.
func _test_lost() -> void:
	reseed("relocation_lost")
	var old := _home()
	var bundle := Relocation.gather(old[0], old[1], HOME, 8, ME)
	var w2 := _natural(func(_x: int, _z: int) -> int: return 5)
	var placed2 := _placed(w2)
	var at := Vector3i(30, 6, 30)
	Relocation.apply(w2, placed2, bundle, at)
	placed2.take_away(placed2.at(at + Vector3i(-1, 1, -1)))
	w2.set_cell(at.x, at.y + 4, at.z, Mat.AIR)
	var got := Relocation.check(w2, placed2, bundle, at)
	_check(not got.ok and got.blocks == [98, 99] and got.things == [0, 1] and got.items == [0, 3] and got.lost.size() == 2,
		"the check names the block and the chest that are not there (%s)" % got)
