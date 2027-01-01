extends "res://tests/unit/test_case.gd"
## The sizes of the trees beyond the thin, middle and thick ones (Growth): the two small trees a sapling grows through,
## the great tree (GREAT) with its stump and its wood, a planted thick tree grown great over the years
## (ActionsNature.grow_great), the crowns that rise out of the world, and the saplings and great trees of the
## generator's woods (WorldGen._undergrowth, _greats), the saplings waiting in the shade (Growth.UNDERGROWTH).

const OAK := "plants:oak"
const SPRUCE := "plants:spruce"


func run() -> void:
	_test_great()
	_test_open_sky()
	_test_grows_great()
	_test_waits()
	_test_woods()
	_test_thinned()


## A great tree of every species that has one stands, falls to a stump of its own size and gives more wood than the thick
## one; the column keeps it in the chunk's save.
func _test_great() -> void:
	var bad := []
	var seen := 0
	for i in Trees.SPECIES.size():
		if not Growth.has_great(i):
			continue
		seen += 1
		var s: Dictionary = Trees.SPECIES[i]
		for v in 2:
			var col := Vector2i(33, 33)
			while Growth.variant_of(col) != v:
				col.x += 2
			var w := _ground(Vector2i(80, 64))
			Growth.place(w, col.x, 2, col.y, i, Growth.GREAT)
			var foot := []
			var look := Growth.standing_look(w, col, foot)
			if look != Growth.GREAT_SIZE * int(s.pictures.variants) + v or foot != [2]:
				bad.append("%s %d stands as %d" % [s.id, v, look])
				continue
			var key := WorldData.chunk_key(col.x, col.y)
			var again := WorldData.new(48, Vector2i(80, 64))
			if not again.unpack_chunk(bytes_to_var(var_to_bytes(w.pack_chunk(key)))) or again.tree_age.get(col) != Growth.GREAT_AGE:
				bad.append("%s %d is not kept" % [s.id, v])
			Felling.fell(w, Vector3i(col.x, 4, col.y), Vector2(1.0, 0.0))
			if Growth.stump_look(w, col) != Growth.GREAT_SIZE or Growth.standing_look(w, col) >= 0:
				bad.append("%s %d leaves the stump %d" % [s.id, v, Growth.stump_look(w, col)])
			var logs := _logs(w, s)
			var most: int = s.pictures.looks[(Growth.GREAT_SIZE - 1) * int(s.pictures.variants) + v].trunk
			if s.log != "" and logs <= most / 2 + 1:
				bad.append("%s %d gives %d logs, a thick one %d" % [s.id, v, logs, most / 2])
			Felling.fell(w, Vector3i(col.x, 2, col.y), Vector2(1.0, 0.0))
			if w.log_col(col.x, col.y) != 0:
				bad.append("%s %d is not uprooted" % [s.id, v])
	_check(seen >= 20 and bad.is_empty(), "great trees of %d species stand, are kept, felled and uprooted: %s" % [seen, bad])
	var dead := Trees.index("plants:deadwood")
	_check(dead < 0 or not Growth.has_great(dead) and Growth.look_index(Trees.SPECIES[dead], Vector2i(9, 9), Growth.GREAT) < 6,
		"a dead tree has no great look: it grows thick at most")


## The logs lying in world `w` of species `s`.
func _logs(w: WorldData, s: Dictionary) -> int:
	var n := 0
	for key in w.drops:
		for d: Array in w.drops[key]:
			if d[0] == s.log:
				n += 1
	return n


## Level ground at 1 of `size` columns.
func _ground(size: Vector2i) -> WorldData:
	var w := WorldData.new(48, size)
	for z in size.y:
		for x in size.x:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.GRASS)
	return w


## Under the open sky a tree needs room for its trunk alone: its crown rises out of the world, drawn and standing; under
## a roof it still keeps within the room there is. Every look stands so close under the ceiling.
func _test_open_sky() -> void:
	var spruce := Trees.index(SPRUCE)
	_check(Growth.fit(spruce, 22, true) == 1.0 and Growth.fit(spruce, 22) < 1.0, "a thick spruce grows where its trunk has room")
	var bad := []
	for i in Trees.SPECIES.size():
		var s: Dictionary = Trees.SPECIES[i]
		if s.pictures.is_empty():
			continue
		for scale: float in [0.6, 0.9, 1.0, Growth.GREAT]:
			var foot := 48 - Growth.open_height(i, scale)
			for n in 6:
				var col := Vector2i(15 + 2 * n, 15 + 2 * (n % 3))
				var w := WorldData.new(48, Vector2i(48, 32))
				w.set_cell(col.x, foot - 1, col.y, Mat.GRASS)
				Growth.place(w, col.x, foot, col.y, i, scale)
				if Growth.standing_look(w, col) != Growth.look_index(s, col, scale):
					bad.append("%s %.1f at %d" % [s.id, scale, foot])
				elif w.leaf_col(col.x, col.y) & ~w.all_bits != 0:
					bad.append("%s %.1f has leaves over the world" % [s.id, scale])
				Felling.fell(w, Vector3i(col.x, foot + 1, col.y), Vector2(1.0, 0.0))
				if Growth.standing_look(w, col) >= 0:
					bad.append("%s %.1f still stands felled" % [s.id, scale])
	_check(bad.is_empty(), "trees stand with their tops out of the world: %s" % [bad.slice(0, 8)])


## A planted thick oak grows great its species' `great_years` warm years after it became a tree, where its trunk has
## room; a thin one never does, nor one that stood there before.
func _test_grows_great() -> void:
	var w := _ground(Vector2i(64, 64))
	w.track_edits = true
	var clock := Clock.new()
	clock.season = 1
	var actions := WorldActions.new(w, clock, _calm())
	var oak := Trees.index(OAK)
	var thick := Vector2i(21, 21)
	while Growth.look_index(Trees.SPECIES[oak], thick, 1.0) < 4:
		thick.x += 2
	var thin := Vector2i(21, 41)
	while Growth.look_index(Trees.SPECIES[oak], thin, 1.0) >= 2:
		thin.x += 2
	clock.warm_days = 5
	for col: Vector2i in [thick, thin]:
		w.set_field(Vector3i(col.x, 1, col.y), ["plants:oak_sapling", 14.0, 0.0, OAK])
		_check(actions.grow_tree(Vector3i(col.x, 1, col.y)) and w.tree_age.get(col) == 5, "a sapling grown up counts from today")
	var wild := Vector2i(thick.x, 61)
	Growth.place(w, wild.x, 2, wild.y, oak, 1.0)
	var years: float = Trees.SPECIES[oak].great_years
	_check(years > 0.0, "an oak grows great")
	clock.warm_days = 5 + ceili(years * actions.warm_year()) - 1
	_check(not _great_all(actions, [thick, thin, wild]), "a day short of its years it is thick")
	clock.warm_days += 1
	# Something over its trunk keeps it from growing.
	w.set_cell(thick.x, 10, thick.y, Mat.STONE)
	_check(not _great_all(actions, [thick]), "a tree with a roof over its trunk waits")
	w.set_cell(thick.x, 10, thick.y, Mat.AIR)
	_check(_great_all(actions, [thick, thin, wild]), "its years on it grows")
	var variants: int = Trees.SPECIES[oak].pictures.variants
	_check(Growth.standing_look(w, thick) / variants == Growth.GREAT_SIZE and w.tree_age[thick] == Growth.GREAT_AGE, "great")
	_check(Growth.standing_look(w, thin) / variants == 0 and Growth.standing_look(w, wild) / variants <= 2 and not w.tree_age.has(wild),
		"the thin one and the wild one stay")
	_check(not _great_all(actions, [thick, thin, wild]), "and no more")
	Felling.fell(w, Vector3i(thin.x, 3, thin.y), Vector2(1.0, 0.0))
	_check(not w.tree_age.has(thin), "felled, its years are forgotten")


func _great_all(actions: WorldActions, cols: Array) -> bool:
	var grew := false
	for c: Vector2i in cols:
		grew = actions.grow_great(WorldData.chunk_key(c.x, c.y), c.y) or grew
	return grew


## Undergrowth stays as it is in the shade of a tree, under its leaves too, and grows once the tree is felled, past its
## stump; it is no bush's place.
func _test_waits() -> void:
	var w := _ground(Vector2i(64, 64))
	var clock := Clock.new()
	clock.season = 1
	var actions := WorldActions.new(w, clock, _calm())
	var oak := Trees.index(OAK)
	Growth.place(w, 31, 2, 31, oak, 1.0)
	var at := Vector3i(35, 1, 31)
	var f := Growth.undergrowth("plants:oak_sapling", 2, oak)
	_check(Plants.stage(f[0], f[1]) == 2 and f[3] == OAK, "undergrowth of the third stage")
	w.set_field(at, f.duplicate())
	w.set_cell(at.x, 2, at.z, Mat.LEAVES)
	_check(not Growth.bush_fits(w, at.x, 2, at.z), "no bush grows on it")
	for i in 10:
		actions.grow_fields(2.0, 0.0)
	_check(w.field_at(at) == f, "in the shade it waits: %s" % [w.field_at(at)])
	Felling.fell(w, Vector3i(31, 3, 31), Vector2(-1.0, 0.0))
	w.set_cell(at.x, 2, at.z, Mat.AIR)
	for i in 12:
		actions.grow_fields(2.0, 0.0)
	_check(w.field_at(at) == null and w.trees.get(Vector2i(at.x, at.z)) == oak and not Growth.young_at(w, at.x, 2, at.z),
		"the tree felled, it grows up: %s" % [w.field_at(at)])


## The generator's woods: saplings of the trees round them, of every stage, on ground with nothing in it; a few great
## trees, no other trunk near; a chunk made anew beside them gets their crowns again.
func _test_woods() -> void:
	var gen := WorldGen.new(1, 48)
	var middle := WorldData.chunk_key(gen.spawn_guess.x, gen.spawn_guess.y)
	var kinds := {}
	var great := []
	var trees := 0
	var wrong := []
	# A wood west of this world's start, and the land beside it.
	for i in 48:
		var key := middle + Vector2i(-17 + i % 8, -1 + i / 8)
		_ensure_stage(gen, key, WorldGen.PLANTED)
		for t: Array in gen.planted[key]:
			if t.size() == 4:
				trees += 1
			elif t[4] == WorldGen.GREAT_KIND:
				trees += 1
				great.append([key, t])
			elif t[4] >= WorldGen.UNDERGROWTH:
				var f: Variant = gen.world.field_at(Vector3i(t[0], t[3], t[1]))
				var stage: int = t[4] - WorldGen.UNDERGROWTH
				if f == null or f[2] != Growth.UNDERGROWTH or Plants.stage(f[0], f[1]) != stage or Growth.sapling_tree(f) != t[2]:
					wrong.append([t, f])
				kinds[stage] = kinds.get(stage, 0) + 1
	var few := 0
	for k in kinds:
		few += kinds[k]
	_check(trees > 100 and kinds.size() == 4 and few > trees / 20 and few < trees / 2 and wrong.is_empty(),
		"saplings of every stage in the woods: %s for %d trees, wrong %s" % [kinds, trees, wrong.slice(0, 3)])
	_check(not great.is_empty() and great.size() < trees / 8, "%d great trees of %d" % [great.size(), trees])
	var near := 0
	var grown := 0
	for g: Array in great:
		var t: Array = g[1]
		var col := Vector2i(t[0], t[1])
		if gen.world.tree_age.get(col, 0) == Growth.GREAT_AGE:
			grown += 1
			if Growth.standing_look(gen.world, col) / int(Trees.SPECIES[t[2]].pictures.variants) != Growth.GREAT_SIZE:
				near += 100
		for o: Array in gen.planted[g[0]]:
			if o != t and (o.size() == 4) and maxi(absi(o[0] - t[0]), absi(o[1] - t[1])) <= WorldGen.GREAT_ROOM:
				near += 1
	_check(grown > 0 and near == 0, "%d of %d great ones stand, no trunk near (%d)" % [grown, great.size(), near])
	_check(not gen.world.chunks.values().any(func(c) -> bool: return c.edited), "the woods made are no edit")


## A wood stands a quarter thinner than its trees' rolls ask, the closest pairs parted (WorldGen._crowded): about as much
## in a thin wood and a thick one, and never both of a pair.
func _test_thinned() -> void:
	var gen := WorldGen.new(7, 48)
	for chance: float in [0.1, 0.14, 0.3]:
		var all := 0
		var left := {}
		for z in range(1, 240, 2):
			for x in range(1, 240, 2):
				if gen._chance(x, z, 1) < chance and gen._chance(x - 2, z, 1) >= chance and gen._chance(x, z - 2, 1) >= chance:
					all += 1
					if not gen._crowded(x, z, chance):
						left[Vector2i(x, z)] = true
		var share := 1.0 - float(left.size()) / all
		_check(share > 0.2 and share < 0.3, "a quarter of the trees of a wood of chance %.2f goes: %.2f" % [chance, share])
		var near := 0
		for c: Vector2i in left:
			near += int(left.has(c + Vector2i(2, 2))) + int(left.has(c + Vector2i(2, -2)))
		_check(chance > 0.14 or near == 0, "no two stand corner to corner: %d" % near)


## The rules without weeds, which come up at random.
func _calm() -> Rules:
	var rules := Rules.new()
	rules.weeds = false
	return rules
