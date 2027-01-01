extends "res://tests/unit/test_case.gd"
## Saving and loading a world and its chunks.
const Numbering := preload("res://src/shared/world/numbering.gd")
const ServerStore := preload("res://src/server/server_store.gd")
const OldSaves := preload("res://src/client/old_saves.gd")
const SavesFile := preload("res://src/client/ui/settings/saves_file.gd")
const PlayerCode := preload("res://src/client/net/player_code.gd")
const PlayerKey := preload("res://src/client/net/player_key.gd")
const ServerList := preload("res://src/client/net/server_list.gd")
const Seal := preload("res://src/shared/net/seal.gd")
const CharacterCode := preload("res://src/shared/net/character_code.gd")
const AndroidFiles := preload("res://src/client/ui/settings/android_files.gd")
const SaveWriter := preload("res://src/shared/world/save_writer.gd")
const WorldText := preload("res://src/shared/world/world_text.gd")


## What ServerStore.save asks of the server: nobody in the world.
class NoPlayers:
	var accounts := {}
	var next_id := 3

	func keeps(_a) -> bool:
		return true


func run() -> void:
	_test_save()
	_test_regrow_saved()
	_test_nature_layer()
	_test_spring_saved()
	_test_backup()
	_test_commit()
	_test_writer()
	_test_parts()
	_test_server_parts()
	_test_number()
	_test_migrations()
	_test_old_saves()
	_test_saves_file()
	_test_saves_file_maps()


func _test_save() -> void:
	var a := WorldGen.new(42)
	var at := a.find_place("forest", Vector2i(a.spawn_guess.x, a.spawn_guess.z))
	var home := WorldData.chunk_key(at.x, at.y)
	var area: Array[Vector2i] = []
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			area.append(home + Vector2i(dx, dz))
	for k in area:
		_ensure_stage(a, k, WorldGen.SHAPED)
	var w := a.world
	_check(w.unsaved.is_empty(), "the generator's writes are not changes to save")
	var trunks: Array = w.tree_chunks.get(home, {}).keys()
	_check(not trunks.is_empty(), "the forest chunk has trees")
	if trunks.is_empty():
		return
	# The one nearest the middle, so the crown felled stays in the chunk (a restored chunk
	# does not shape its neighbours' edges again).
	var mid := home * WorldData.CHUNK + Vector2i(8, 8)
	trunks.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return (p - mid).length_squared() < (q - mid).length_squared())
	var trunk: Vector2i = trunks[0]
	var foot := w.surface_y(trunk.x, trunk.y)
	for y in range(w.size_y - 1, 0, -1):
		if w.get_cell(trunk.x, y, trunk.y) == Mat.LOG and w.get_cell(trunk.x, y - 1, trunk.y) != Mat.LOG:
			foot = y
			break
	Felling.fell(w, Vector3i(trunk.x, foot + 1, trunk.y), Vector2(1.0, 0.0))
	var x0 := home.x * WorldData.CHUNK
	var z0 := home.y * WorldData.CHUNK
	var top := w.surface_y(x0 + 1, z0 + 1)
	for y in range(top - 3, top):
		w.set_cell(x0 + 1, y, z0 + 1, Mat.AIR)
	var stone := Vector3i(x0 + 14, w.surface_y(x0 + 14, z0 + 8), z0 + 8)
	w.set_cell(stone.x, stone.y, stone.z, Mat.STONE)
	var bushes: Array = w.bush_chunks.get(home, {}).keys()
	if not bushes.is_empty():
		w.remove_bush(bushes[0])
	w.tree_twigs[trunk] = 2
	var lawn := Vector3i(x0 + 8, w.surface_y(x0 + 8, z0 + 3) - 1, z0 + 3)
	w.set_turf(lawn, "")
	# Grass cut off a natural slope leaves dirt of the same shape.
	var cut := Vector3i(-1, -1, -1)
	for z in range(z0, z0 + WorldData.CHUNK):
		for x in range(x0, x0 + WorldData.CHUNK):
			var y := w.surface_y(x, z) - 1
			if cut.y < 0 and w.get_cell(x, y, z) == Mat.GRASS and w.is_natural(x, y, z) and w.slope_mask(x, y, z) != WorldData.FULL:
				cut = Vector3i(x, y, z)
	if cut.y >= 0:
		var mask := w.slope_mask(cut.x, cut.y, cut.z)
		w.set_material(cut.x, cut.y, cut.z, Mat.DIRT)
		w.refresh_shapes()
		_check(w.get_cell(cut.x, cut.y, cut.z) == Mat.DIRT and w.slope_mask(cut.x, cut.y, cut.z) == mask, "cut grass keeps its slope")
	_check(w.unsaved.has(home) and not a.forget(home), "a changed chunk is kept and waits to be saved")
	var store := WorldStore.new("user://test_saves/save")
	store.erase()
	store = WorldStore.new("user://test_saves/save")
	for k: Vector2i in w.unsaved:
		_check(store.write_chunk(k, a.pack(k)), "chunk %s is written" % k)
	var written := w.unsaved.size()
	w.unsaved.clear()
	var again := WorldStore.new("user://test_saves/save")
	_check(again.chunk_count() == written, "the save lists its chunks")
	# A new run, the chunks made from the far corner: the changed chunk comes back
	# after some of its neighbours have their terrain.
	var b := WorldGen.new(42)
	b.saved = again
	for i in range(area.size() - 1, -1, -1):
		_ensure_stage(b, area[i], WorldGen.SHAPED)
	_check(_same_cells(b.world, w, area) and _same_view(b, b.world, w, area), "changed chunks come back from the save")
	# Only within the area: a chunk that comes back from the save is SHAPED at once, so
	# the test plants nothing beyond it, while the first run planted the ring around.
	_check(_within(b.world.trees, area) == _within(w.trees, area) and _within(b.world.bushes, area) == _within(w.bushes, area)
		and _within(b.world.drops, area, true) == _within(w.drops, area, true) and _within(b.world.tree_twigs, area) == _within(w.tree_twigs, area)
		and b.world.turf_at(lawn) == "", "with their trees, bushes, what was gathered and cut and what lies on the ground")
	_check(b.world.unsaved.is_empty() and b.world.chunks[home].edited, "and stay kept without a new save")
	# A neighbour dropped and made again regrows the crowns of the saved chunk's trees.
	var remade := 0
	for side in area:
		if not b.world.chunks[side].edited:
			b.forget(side)
			_ensure_stage(b, side, WorldGen.SHAPED)
			remade += 1
	_check(remade > 0 and _same_cells(b.world, w, area), "neighbours made again get the saved chunk's crowns")
	# A save made when the materials, trees, bushes and biomes were numbered in another
	# order (its world.json's `numberings`, Numbering): read in the loaded order, its
	# stone comes back as stone by name. Here the save's list says dirt where stone is
	# and stone where dirt is, and lists the tree species backwards.
	var now := Numbering.current()
	var swapped: Array = now.materials.duplicate()
	swapped[Mat.DIRT] = now.materials[Mat.STONE]
	swapped[Mat.STONE] = now.materials[Mat.DIRT]
	var backwards: Array = now.trees.duplicate()
	backwards.reverse()
	var c := WorldGen.new(42)
	c.saved = again
	c.number_by([{"materials": swapped, "trees": backwards}])
	# The cells of such a chunk are put in order a few levels a step, not all at once (DATA-16).
	var first := c.start(home, WorldGen.TERRAIN)
	_check(first != null and first.remaps > 1 and first.rows > first.remaps, "a saved chunk's cells are renumbered over several steps")
	c = WorldGen.new(42)
	c.saved = again
	c.number_by([{"materials": swapped, "trees": backwards}])
	for i in range(area.size() - 1, -1, -1):
		_ensure_stage(c, area[i], WorldGen.SHAPED)
	_check(b.world.get_cell(stone.x, stone.y, stone.z) == Mat.STONE and c.world.get_cell(stone.x, stone.y, stone.z) == Mat.DIRT,
		"a saved chunk is read by the material order of its save")
	var last: int = backwards.size() - 1
	_check(c.world.trees.has(trunks[1]) and c.world.trees[trunks[1]] == last - b.world.trees[trunks[1]],
		"and its trees by the species order of its save")
	_check(c.numbering == 1 and c.numberings.size() == 2 and c.pack(home).order == 1,
		"the loaded order is added to the save's, and a chunk packed names it")
	# Saved again in the loaded order without the chunk being changed (world.json takes
	# the list on every save), then read again: the chunk keeps its meaning (DATA-1).
	for k: Vector2i in c.world.unsaved:
		again.write_chunk(k, c.pack(k))
	c.world.unsaved.clear()
	again.write_json("world.json", {"seed": 42.0, "content": WorldStore.CONTENT, "materials": now.materials, "numberings": c.numberings})
	var d := WorldGen.new(42)
	d.saved = WorldStore.new("user://test_saves/save")
	d.number_by(Numbering.of_world(d.saved.read_json("world.json")))
	for i in range(area.size() - 1, -1, -1):
		_ensure_stage(d, area[i], WorldGen.SHAPED)
	_check(d.numbering == 1 and d.world.get_cell(stone.x, stone.y, stone.z) == Mat.DIRT and d.world.trees.get(trunks[1]) == c.world.trees[trunks[1]],
		"an unchanged chunk keeps its meaning after the world is saved in the loaded order and read again")
	# A chunk changed and saved again names the loaded order: read the same.
	d.world.set_material(stone.x, stone.y + 1, stone.z, Mat.STONE)
	again.write_chunk(home, d.pack(home))
	var e := WorldGen.new(42)
	e.saved = WorldStore.new("user://test_saves/save")
	e.number_by(Numbering.of_world(e.saved.read_json("world.json")))
	for i in range(area.size() - 1, -1, -1):
		_ensure_stage(e, area[i], WorldGen.SHAPED)
	_check(e.world.get_cell(stone.x, stone.y, stone.z) == Mat.DIRT and e.world.get_cell(stone.x, stone.y + 1, stone.z) == Mat.STONE,
		"a chunk saved in the loaded order is read as it was written")
	_check(Numbering.of_world({}).is_empty() and Numbering.of_world({"content": 4})[0].materials == Array(WorldStore.OLD_MATERIALS)
		and Numbering.of_world({"content": 9}) == [{}], "a new world has no orders; an old save the one of its materials")
	_check(WorldStore.materials_of({"content": 4}) == WorldStore.OLD_MATERIALS and WorldStore.materials_of({"content": 9}).is_empty()
		and WorldStore.materials_of({"content": 2, "materials": ["core:air"]}) == PackedStringArray(["core:air"]),
		"an old save without its list numbers by the core's first thirteen; a newer one by its own list")
	# The rest of the files.
	_check(store.write_json("world.json", {"seed": 42.0}) and store.exists() and store.read_json("world.json").seed == 42.0,
		"world.json is written and read")
	_check(WorldStore.world_dir(42, {"size": 2, "water": 0}) == WorldStore.root + "/42-20111", "a world's directory names its seed and settings")
	_check(WorldStore.world_dir(42, {"caves": 0}) == WorldStore.root + "/42-111110", "and its caves when they are not as before the setting")
	_check(WorldStore.world_dir(42, {"caves": 0, "relief": 1}) == WorldStore.root + "/42-111110r1", "and its relief")
	_check(WorldStore.world_dir(42, {"caves": 0, "banks": 1}) == WorldStore.root + "/42-111110b1", "and its river banks")
	_check(WorldStore.world_dir(42, {"caves": 0, "swamps": 1}) == WorldStore.root + "/42-111110w1", "and its swamps")
	_check(WorldStore.world_dir(42, {"caves": 0, "drylands": 1}) == WorldStore.root + "/42-111110d1", "and its dry lands")
	_check(WorldStore.world_dir(42, {"caves": 0, "springs": 1}) == WorldStore.root + "/42-111110f1", "and its springs")
	_check(WorldStore.world_dir(42, {"caves": 0, "smooth": 1}) == WorldStore.root + "/42-111110m1", "and its smooth cliffs")
	_check(WorldStore.world_dir(42, {"caves": 0, "pools": 1}) == WorldStore.root + "/42-111110q1", "and its level hot springs")
	_check(WorldStore.world_dir(42, {"caves": 0, "nets": 1}) == WorldStore.root + "/42-111110t1", "and its net of rivers")
	_check(WorldStore.world_dir(42, {"caves": 0, "start": 77}) == WorldStore.root + "/42-111110p77", "and the biome it starts in")
	_check(WorldStore.world_dir(42, {"caves": 0, "start": 0}) == WorldStore.root + "/42-111110", "but not the usual start")
	_check(WorldStore.world_dir(42, {"caves": 0, "relief": 1, "climate": 1}) == WorldStore.root + "/42-111110r1c1", "and its climate")
	store.erase()
	_check(not DirAccess.dir_exists_absolute("user://test_saves/save"), "a save is erased")


## The entries of `d` (keyed by a column or a cell, or by a chunk key when `by_chunk`)
## that lie in the chunks `area`.
func _within(d: Dictionary, area: Array, by_chunk := false) -> Dictionary:
	var out := {}
	for k in d:
		var key: Vector2i = k if by_chunk else WorldData.chunk_key(k.x, k.z if k is Vector3i else k.y)
		if key in area:
			out[k] = d[k]
	return out


## A chunk saved before its trees' species were drawn as pictures (no "looks" in its
## record) grows its old trees again as their looks when it comes back, and waits to be
## saved so.
func _test_regrow_saved() -> void:
	var a := WorldGen.new(42)
	var at := a.find_place("forest", Vector2i(a.spawn_guess.x, a.spawn_guess.z))
	var home := WorldData.chunk_key(at.x, at.y)
	var area: Array[Vector2i] = []
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			area.append(home + Vector2i(dx, dz))
	for k in area:
		_ensure_stage(a, k, WorldGen.SHAPED)
	var w := a.world
	var col := Vector2i.ZERO
	var found := false
	var foot := [0]
	for c: Vector2i in w.tree_chunks.get(home, {}):
		if not found and Growth.standing_look(w, c, foot) >= 0:
			col = c
			found = true
	_check(found, "the forest chunk has a tree drawn as pictures")
	if not found:
		return
	# The tree as it grew before: taken away and grown in the old shape.
	var species: int = w.trees[col]
	Felling.clear(w, Vector3i(col.x, foot[0], col.y))
	var s: Dictionary = Trees.SPECIES[species]
	var old: Array[Vector3i] = old_tree(w, col.x, foot[0], col.y, s)
	Growth.fill(w, old, 0, old.size())
	# Its trunk may be as high as a look's, its crown over it (standing_look would take it
	# for one): what tells it was grown again is its crown.
	var chunk := Rect2i(home * WorldData.CHUNK, Vector2i(WorldData.CHUNK, WorldData.CHUNK))
	var was := _leaf_cols(w, chunk)
	var d: Dictionary = a.pack(home)
	d.erase("looks")
	var store := WorldStore.new("user://test_saves/regrow")
	store.erase()
	store = WorldStore.new("user://test_saves/regrow")
	store.write_chunk(home, d)
	var b := WorldGen.new(42)
	b.saved = WorldStore.new("user://test_saves/regrow")
	for k in area:
		_ensure_stage(b, k, WorldGen.SHAPED)
	_check(_leaf_cols(b.world, chunk) != was and Growth.standing_look(b.world, col) >= 0 and b.world.unsaved.has(home),
		"an old tree of a saved chunk grows again as its look, and the chunk waits to be saved")
	store.erase()


## Nature's marks are light (audit DATA-102): a storm's branches and fruit lie their
## `lies_days` and keep no chunk; a chunk forgotten keeps them in the light layer, which
## goes through world.json and back onto the chunk made again.
func _test_nature_layer() -> void:
	var a := WorldGen.new(42)
	var at := a.find_place("forest", Vector2i(a.spawn_guess.x, a.spawn_guess.z))
	var home := WorldData.chunk_key(at.x, at.y)
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			_ensure_stage(a, home + Vector2i(dx, dz), WorldGen.SHAPED)
	var w := a.world
	var clock := Clock.new()
	clock.season = 1
	var s := Session.new(w, a, clock, Rules.new(), Placed.new())
	clock.storm_wind = Storms.FULL
	# A tree the wind fells or sows changes the land for good, which a storm seldom does: none of these rolls.
	s.storms.rng.seed = 3
	for i in 400:
		s.storms.step_around(Storms.TICK, [Vector3((home.x * 16 + 8) * WorldData.CELL, 0.0, (home.y * 16 + 8) * WorldData.CELL)])
	var lying := 0
	var timed := true
	for key: Vector2i in w.drops:
		for d: Array in w.drops[key]:
			lying += 1
			timed = timed and WorldData.lies_light(d)
	var edited := 0
	for key: Vector2i in w.chunks:
		if w.chunks[key].edited:
			edited += 1
	_check(lying > 0 and timed and not w.tree_twigs.is_empty(), "a full storm breaks branches off, each lying its time (%d)" % lying)
	_check(edited == 0 and w.unsaved.is_empty(), "and keeps no chunk as the players' (%d kept)" % edited)
	var gone_by: float = clock.now() + 3.5
	# The chunk forgotten keeps its marks in the light layer.
	var key := home
	for k: Vector2i in w.drops:
		if not w.tree_chunks.get(k, {}).is_empty():
			key = k
	var had: Array = w.drops[key].duplicate(true)
	var twigs := {}
	for col: Vector2i in w.tree_chunks.get(key, {}):
		if w.tree_twigs.has(col):
			twigs[col] = w.tree_twigs[col]
	_check(a.forget(key) and not w.chunks.has(key) and not w.drops.has(key) and w.nature.has(key),
		"the chunk is forgotten, its marks kept in the light layer")
	var text := JSON.stringify(w.lights_to_list(clock.now()))
	_ensure_stage(a, key, WorldGen.SHAPED)
	var back := {}
	for col: Vector2i in twigs:
		back[col] = w.tree_twigs.get(col, -1)
	_check(not w.nature.has(key) and w.drops.get(key, []) == had and not twigs.is_empty() and back == twigs,
		"made again, the chunk has its things lying and its trees' broken branches back")
	# Through world.json into another world.
	var b := WorldGen.new(42)
	b.world.lights_from_list(JSON.parse_string(text))
	_check(b.world.nature.has(key), "the light layer goes through world.json")
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			_ensure_stage(b, key + Vector2i(dx, dz), WorldGen.SHAPED)
	var same: bool = b.world.drops.get(key, []).size() == had.size()
	for i in mini(had.size(), b.world.drops.get(key, []).size()):
		var d: Array = b.world.drops[key][i]
		same = same and d[0] == had[i][0] and d[1].is_equal_approx(had[i][1]) and d[3] == had[i][3] \
			and is_equal_approx(d[4], had[i][4])
	_check(same and not b.world.chunks[key].edited, "and onto that world's chunk when it is made")
	_check(b.world.timed.has(key), "where it comes back, its chunk is among those whose things go in their time (SIM-102)")
	var lights := w.lights_to_list(gone_by)
	var left := 0
	for e: Dictionary in lights:
		left += e.get("drops", []).size()
	_check(left == 0, "a thing whose day is past is not saved")
	_check(w.timed.has(key), "a chunk with things that go in their time is looked at by the sack step")
	_check(s.actions.expire_sacks(gone_by, []).is_empty() and w.drops.is_empty() and w.timed.is_empty(),
		"and is gone from the ground after its lies_days, its chunk no longer looked at")
	w.spring += 1
	_check(w.lights_to_list(gone_by).is_empty() and w.nature.is_empty(),
		"a spring later the records are not saved either, and the layer is empty")


## A chunk saved before a spring began has its berries, branches and cut grass back when
## it is read (audit DATA-101), whether it was held at the spring or not.
func _test_spring_saved() -> void:
	var w := WorldData.new(8, Vector2i(32, 32))
	var key := Vector2i(1, 1)
	w.add_tree(20, 20, 0)
	w.add_bush(Vector3i(22, 1, 22), 0)
	w.tree_fruits[Vector2i(20, 20)] = 2
	w.bush_picked[Vector3i(22, 1, 22)] = true
	w.set_turf(Vector3i(24, 1, 24), "")
	var d := w.pack_chunk(key)
	_check(d.spring == 0, "a chunk is saved with its spring")
	w.spring = 1
	w.unsaved.clear()
	_check(w.unpack_chunk(d) and w.tree_fruits.is_empty() and w.bush_picked.is_empty() \
		and w.turf_at(Vector3i(24, 1, 24)) == null and w.unsaved.has(key) and w.chunks[key].spring == 1,
		"read a spring later, it has its fruit, berries and tall grass back, and waits to be saved")
	d.erase("spring")
	w.tree_fruits[Vector2i(20, 20)] = 2
	w.spring = 0
	_check(w.unpack_chunk(d) and w.tree_fruits.is_empty(), "one saved before springs were kept counts as last year's")


## The leaves of the columns of `r`, a column after another.
static func _leaf_cols(w: WorldData, r: Rect2i) -> PackedInt64Array:
	var out := PackedInt64Array()
	for z in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			out.append(w.leaf_col(x, z))
	return out


## world.json.bak: the world.json before the last save, opened when world.json cannot be
## read; neither readable: the world is not opened (audit DATA-4).
func _test_backup() -> void:
	var path := "user://test_saves/backup"
	WorldStore.erase_dir(path)
	var store := WorldStore.new(path)
	_check(store.open_world().meta.is_empty() and store.open_world().error == "", "a world never saved opens new, with no error")
	var first := {"format": WorldStore.FORMAT, "seed": 7.0, "day": 1}
	_check(store.write_world(first) and not FileAccess.file_exists(path + "/" + WorldStore.BACKUP),
		"the first save of a new world has nothing to keep")
	_check(store.write_world({"format": WorldStore.FORMAT, "seed": 7.0, "day": 2})
		and WorldStore.read_json_at(path + "/" + WorldStore.BACKUP).get("day") == 1.0, "a save keeps the world.json before it")
	# world.json cut off (a browser's store written in part).
	var f := FileAccess.open(path + "/" + WorldStore.WORLD, FileAccess.WRITE)
	f.store_string("{\"format\": 1, \"se")
	f.close()
	store = WorldStore.new(path)
	var got := store.open_world()
	_check(got.backup and got.error == "" and got.meta.get("day") == 1.0, "an unreadable world.json opens its backup")
	_check(WorldStore.read_world(path).meta.get("day") == 1.0, "and so does the list of worlds")
	_check(store.write_world({"format": WorldStore.FORMAT, "seed": 7.0, "day": 3})
		and WorldStore.read_json_at(path + "/" + WorldStore.BACKUP).get("day") == 1.0,
		"the next save writes world.json and keeps the good backup, not the broken file")
	_check(store.write_world({"format": WorldStore.FORMAT, "seed": 7.0, "day": 4})
		and WorldStore.read_json_at(path + "/" + WorldStore.BACKUP).get("day") == 3.0, "then backs up its own")
	# Cut between the two moves: world.json gone, the backup there.
	DirAccess.remove_absolute(path + "/" + WorldStore.WORLD)
	store = WorldStore.new(path)
	_check(store.exists() and store.open_world().meta.get("day") == 3.0, "a world whose world.json is gone opens its backup")
	# Both unreadable, or of another format.
	WorldStore.write_json_at(path + "/" + WorldStore.WORLD, {"format": 99.0, "seed": 7.0})
	WorldStore.write_json_at(path + "/" + WorldStore.BACKUP, {"seed": 7.0})
	got = WorldStore.new(path).open_world()
	_check(got.meta.is_empty() and got.error.contains("format 99"), "neither readable: not opened, and the error says why (%s)" % got.error)
	_check(WorldStore.list_worlds().all(func(w: Dictionary) -> bool: return w.dir != path), "and it is not listed")
	WorldStore.erase_dir(path)


## A save of several files: written beside, moved together; a failed write moves none.
func _test_commit() -> void:
	var path := "user://test_saves/commit"
	WorldStore.erase_dir(path)
	var store := WorldStore.new(path)
	var key := Vector2i(2, -3)
	_check(store.write_chunk(key, {"order": 0}, true) and store.put_beside("players/a.json", {"id": 1.0})
		and store.put_beside(WorldStore.WORLD, {"format": WorldStore.FORMAT, "seed": 5.0}), "the files are written beside")
	_check(not store.has_chunk(key) and not store.exists() and WorldStore.new(path).chunk_count() == 0
		and store.chunks_beside() == [key], "nothing is in place before the commit")
	_check(store.commit() and store.has_chunk(key) and store.exists() and WorldStore.new(path).has_chunk(key)
		and store.read_json("players/a.json").get("id") == 1.0 and store.chunks_beside().is_empty(), "the commit moves them all")
	_check(store.write_chunk(key, {"order": 1}, true) and store.put_beside(WorldStore.WORLD, {"format": WorldStore.FORMAT, "seed": 6.0}),
		"a second save is written beside")
	store.discard()
	_check(store.read_chunk(key).get("order") == 0 and store.open_world().meta.get("seed") == 5.0
		and WorldStore.remove_beside(path) == 0, "a discarded save leaves the files before it and nothing beside")
	WorldStore.erase_dir(path)


## A save written by SaveWriter (optimization row 17): by a worker thread and a step a call the same files, a chunk's
## the very bytes store_var wrote; world.json joined from its parts, the one before kept as the backup; a failed write
## moves nothing, a failed region of the map drops nothing but itself.
func _test_writer() -> void:
	var gen := WorldGen.new(42, 40)
	var key := Vector2i(0, 0)
	gen.generate_area(key, key + Vector2i.ONE)
	var d := gen.pack(key)
	var old_path := "user://test_saves/writer_old.bin"
	var f := FileAccess.open_compressed(old_path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	f.store_var(d)
	f.close()
	var files := {}
	for thread: bool in [true, false]:
		var path := "user://test_saves/writer_%s" % thread
		WorldStore.erase_dir(path)
		var store := WorldStore.new(path)
		_check(store.write_world({"format": WorldStore.FORMAT, "seed": 1.0}), "a world.json there before")
		var w := SaveWriter.new(store)
		w.chunk(key, d)
		w.map(Vector2i(1, 2), PackedByteArray([1, 2, 3]))
		w.json("players/a.json", {"id": 2.0})
		w.world({"seed": "42", "format": str(WorldStore.FORMAT)}, {"seed": 42})
		w.start(thread)
		_check(w.threaded == (thread and SaveWriter.can_thread()), "a worker thread writes it only where there are threads")
		if not thread:
			var steps := 0
			while not w.done():
				w.step()
				steps += 1
			_check(steps == 7, "a step a call: chunk, region, player, world.json joined, written, summary, commit (%d)" % steps)
		w.finish()
		store.landed(w)
		_check(w.ok and store.has_chunk(key) and store.open_world().meta.get("seed") == 42.0
			and store.read_json(WorldStore.BACKUP).get("seed") == 1.0 and store.read_json("players/a.json").get("id") == 2.0
			and store.read_maps().get(Vector2i(1, 2)) == PackedByteArray([1, 2, 3]) and WorldStore.remove_beside(path) == 0,
			"everything moved in, world.json's last one kept as the backup (thread %s)" % thread)
		_check(FileAccess.get_file_as_bytes(WorldStore.chunk_path_at(path, key)) == FileAccess.get_file_as_bytes(old_path)
			and store.read_chunk(key).hash() == d.hash(), "the chunk's file is the one store_var wrote (thread %s)" % thread)
		files[thread] = FileAccess.get_file_as_string(path + "/" + WorldStore.WORLD)
		# A write that fails: a folder where world.json's file would go.
		var bad := SaveWriter.new(store)
		bad.chunk(key + Vector2i.RIGHT, d)
		bad.map(Vector2i(9, 9), PackedByteArray([7]))
		DirAccess.make_dir_recursive_absolute(path + "/players/b.json.tmp")
		bad.json("players/b.json", {"id": 3.0})
		bad.world({"seed": "43"}, {"seed": 43})
		bad.start(thread)
		bad.finish()
		store.landed(bad)
		_check(not bad.ok and not store.has_chunk(key + Vector2i.RIGHT) and not FileAccess.file_exists(
			WorldStore.chunk_path_at(path, key + Vector2i.RIGHT)) and store.open_world().meta.get("seed") == 42.0
			and bad.maps_failed.is_empty() and store.read_maps().has(Vector2i(9, 9)),
			"a failed write moves nothing in, the region of the map is written all the same (thread %s)" % thread)
		WorldStore.erase_dir(path)
	_check(files[true] == files[false] and files[true] == "{\"format\":%d,\"seed\":42}" % WorldStore.FORMAT,
		"both write the same world.json: %s" % files[true])
	DirAccess.remove_absolute(old_path)


## The text of a record made part by part (WorldText.parts_of, joined: world.json's, single player's record of the
## player) is the text of the whole, whatever changed since the last time; a part's is made again only when it changed.
func _test_parts() -> void:
	var text := WorldText.new()
	var d := {"position": [1.5, 0.0, -2.0], "melodies": [{"title": "a \"b\"", "steps": 8}], "bag": {"z": 1, "a": null}}
	_check(WorldText.joined(text.parts_of(d)) == JSON.stringify(d), "the parts' texts joined are the whole's")
	d.position[0] = 2.5
	d.melodies.append({"title": "c", "steps": 16})
	_check(WorldText.joined(text.parts_of(d)) == JSON.stringify(d), "parts changed since are made again")
	text._part_texts.melodies[1] = "[]"
	d.position[0] = 3.5
	_check(text.parts_of(d).melodies == "[]" and text.parts_of(d).position == "[3.5,0.0,-2.0]", "the others are not")
	d.erase("melodies")
	_check(WorldText.joined(text.parts_of(d)) == JSON.stringify(d), "a part gone leaves none of its text")


## The server's save writes world.json only when a part of it but the clock changed (or
## WORLD_EVERY after the last time, or on stop), joined from the text of its parts, each
## thing placed made again only when it changed: what is written reads back as
## Session.to_saved would have it (audit NET-4).
func _test_server_parts() -> void:
	var path := "user://test_saves/server_parts"
	WorldStore.erase_dir(path)
	var gen := WorldGen.new(42, 40)
	var s := Session.new(gen.world, gen, Clock.new(), Rules.new(), Placed.new())
	s.decay.on = false
	var spot := Vector3i(gen.spawn_guess.x, 30, gen.spawn_guess.z)
	s.placed.put(Placed.CAMPFIRE, spot)
	var chest: Dictionary = s.placed.put("tools:cupboard", spot + Vector3i(4, 0, 0))
	_check(chest.items != null, "a cupboard holds things")
	if chest.items == null:
		return
	chest.items.add("core:stick", 3)
	var info := {"seed": 42, "settings": {}, "mods": ["core"]}
	var store := ServerStore.new(WorldStore.new(path), s, info)
	var server := NoPlayers.new()
	var whole := func() -> Dictionary:
		var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_saved(info, "", 0.0, true)))
		d.next_player = float(server.next_id)
		d[WorldStore.ID] = store.world_id()
		for k: String in ServerStore.CLOCK_PARTS + ["created"]:
			d.erase(k)
		return d
	var written := func() -> Dictionary:
		var d: Dictionary = store.store.read_json(WorldStore.WORLD)
		for k: String in ServerStore.CLOCK_PARTS + ["created"]:
			d.erase(k)
		return d
	_check(store.save(server) and written.call() == whole.call(), "the first save writes world.json as the session has it")
	var first: float = store.store.read_json(WorldStore.WORLD).played
	store.played += 5.0
	_check(store.save(server) and store.store.read_json(WorldStore.WORLD).played == first,
		"nothing but the clock changed: world.json is not written again")
	# update's save is written by a worker thread where there are threads: ended by settle.
	store.update(ServerStore.WORLD_EVERY - store.every + 0.01, server)
	store.settle()
	store.update(store.every, server)
	store.settle()
	_check(absf(float(store.store.read_json(WorldStore.WORLD).played) - store.played) < 0.01,
		"the clock alone is written WORLD_EVERY seconds after world.json was last written")
	chest.items.add("core:stick", 2)
	_check(store.save(server) and written.call() == whole.call()
		and str(written.call().placed).count("core:stick") == chest.items.count("core:stick"),
		"a cupboard's things changed: world.json is written with them")
	var stamp: int = chest.items.stamp
	chest.items.add("plants:rowan", 1)
	_check(chest.items.stamp > stamp, "a change of a bag's things moves its stamp")
	stamp = chest.items.stamp
	var before: String = str(chest.items.to_dict())
	chest.items.spoil(Items.spoils("plants:rowan") * 0.1)
	_check(Items.spoils("plants:rowan") > 0.0 and str(chest.items.to_dict()) != before and chest.items.stamp > stamp,
		"food going off a little, which tells no one, moves the stamp too")
	_check(store.save(server) and written.call() == whole.call(), "food gone off in a cupboard is saved")
	s.teams.from_dict({"teams": [], "names": {"2": "Ann"}, "next": 1})
	_check(store.save(server) and written.call() == whole.call() and written.call().teams.names.has("2"),
		"a part of world.json changed (the teams): it is written")
	var e2: Dictionary = s.placed.put(Placed.CAMPFIRE, spot + Vector3i(0, 0, 4))
	s.placed.fall_apart(chest)
	_check(store.save(server) and written.call() == whole.call(), "a thing put and one taken away: world.json has them as the session")
	e2.fuel = 1.0
	_check(store.save(server) and written.call() == whole.call(), "a thing's field changed (a fire's fuel): written")
	store.played += 2.0
	_check(store.save(server, true) and absf(float(store.store.read_json(WorldStore.WORLD).played) - store.played) < 0.01,
		"on stop world.json is written with the clock even when nothing else changed")
	WorldStore.erase_dir(path)


## A world's own number (WorldStore.id_of), by which a player's game knows the world of a server again: random, made
## for a world that has none with its first save, kept by every save after it and by a copy of the folder. What a player
## is told is their own name for it (map_name).
func _test_number() -> void:
	var ids := {}
	for i in 50:
		ids[WorldStore.id_of({})] = true
	_check(ids.size() == 50 and ids.keys().all(func(id: String) -> bool: return id.length() == WorldStore.ID_LENGTH and id.is_valid_hex_number()),
		"each world made gets a number of its own")
	var id: String = ids.keys()[0]
	_check(WorldStore.id_of({WorldStore.ID: id}) == id, "a world keeps the one it has")
	for bad: Variant in [null, 5.0, "", "abc", "x".repeat(WorldStore.ID_LENGTH), id + "00", [id]]:
		var got := WorldStore.id_of({WorldStore.ID: bad})
		_check(got != str(bad) and got.length() == WorldStore.ID_LENGTH, "what is no number is not taken for one: %s" % [bad])
	var path := "user://test_saves/number"
	WorldStore.erase_dir(path)
	var gen := WorldGen.new(42, 40)
	var s := Session.new(gen.world, gen, Clock.new(), Rules.new(), Placed.new())
	s.decay.on = false
	var info := {"seed": 42, "settings": {}, "mods": ["core"]}
	# A world saved before there were numbers.
	var old: Dictionary = s.to_saved(info, "", 0.0, true)
	_check(not old.has(WorldStore.ID) and WorldStore.new(path).write_world(old), "an old world has none")
	var opened := func() -> ServerStore:
		var at := WorldStore.new(path)
		return ServerStore.new(at, s, info, at.open_world().meta)
	var first: ServerStore = opened.call()
	_check(first.save(NoPlayers.new(), true) and first.store.read_json(WorldStore.WORLD).get(WorldStore.ID) == first.world_id(),
		"a server gives it one with the first save")
	var second: ServerStore = opened.call()
	_check(second.world_id() == first.world_id() and second.save(NoPlayers.new(), true)
		and second.store.read_json(WorldStore.WORLD).get(WorldStore.ID) == first.world_id(), "and it stays when the server starts anew")
	_check(second.store.read_json(WorldStore.SUMMARY).get(WorldStore.ID) == first.world_id(), "the list of the worlds has it")
	var mine := WorldStore.map_name(first.world_id(), "me")
	_check(mine == WorldStore.map_name(first.world_id(), "me") and mine != WorldStore.map_name(first.world_id(), "you")
		and mine != WorldStore.map_name(id, "me") and not mine.contains(first.world_id()), "each player has their own name for each world")
	WorldStore.erase_dir(path)


## Saves of older formats are made into the format of now as they are read, one step
## after another (SaveMigrations); a newer one is not opened (audit DATA-11, GAME-15).
func _test_migrations() -> void:
	var M := WorldStore.SaveMigrations
	_check(M.FORMAT == WorldStore.FORMAT and M.FORMAT >= 2, "saves are written in the format of now (%d)" % M.FORMAT)
	_check(M.readable({"format": 1.0}) and M.readable({"format": float(M.FORMAT)}) and not M.readable({"format": float(M.FORMAT + 1)})
		and not M.readable({}) and not M.readable({"format": "1"}) and not M.readable({"format": 1.5}),
		"every format up to now is read, a newer one or none is not")
	var path := "user://test_saves/migrations"
	WorldStore.erase_dir(path)
	WorldStore.write_json_at(path + "/" + WorldStore.WORLD, {"format": 1, "seed": 3.0,
		"props": {"chest": [1, 2, 3], "campfire": [4, 5, 6]}, "chest": {"slots": [["core:log", 2]]}})
	var meta: Dictionary = WorldStore.read_world(path).meta
	_check(M.format_of(meta) == M.FORMAT and not meta.has("props") and not meta.has("chest") and meta.get("placed") is Array
		and meta.placed.size() == 2 and meta.placed[0].item == M.OLD_CHEST and meta.placed[0].items == {"slots": [["core:log", 2.0]]}
		and meta.placed[1].item == M.OLD_CAMPFIRE, "a format 1 world's chest and campfire by name become things placed (%s)" % [meta.get("placed")])
	WorldStore.write_json_at(path + "/players/a.json", {"format": 1, "crafting": {"jobs": [{"recipe": "x:y"}, {"recipe": "x:z", "n": 9}], "serial": 4}})
	var rec := WorldStore.new(path).read_player("players/a.json")
	_check(M.format_of(rec) == M.FORMAT and rec.crafting.jobs[0].n == 4 and rec.crafting.jobs[1].n == 9.0 and rec.crafting.serial == 5,
		"a format 1 player's jobs from before serials get the next ones")
	WorldStore.write_json_at(path + "/players/b.json", {"format": float(M.FORMAT + 1), "id": 1.0})
	_check(WorldStore.new(path).read_player("players/b.json").is_empty(), "a player's record of a newer format is not read")
	WorldStore.write_json_at(path + "/" + WorldStore.WORLD, {"format": float(M.FORMAT + 1), "seed": 3.0})
	DirAccess.remove_absolute(path + "/" + WorldStore.BACKUP)
	_check(WorldStore.read_world(path).error.contains("format"), "nor is a world of a newer format")
	WorldStore.erase_dir(path)
	# Renamed records are found by their `was`, with no table in code.
	_check(Items.canon("core:log") == "resources:log" and Items.canon("tools:planks") == "materials:planks"
		and Crafting.canon("core:campfire") == "resources:campfire" and Mat.index(Content.canon("materials", "materials:sand")) == Mat.index("resources:sand"),
		"old ids of items, recipes and materials are found by `was`")
	_check(Items.canon_count("tools:planks", 4) == 4 and Items.canon_count("tools:oars", 1) == 3,
		"a thing moved to another mod is one for one; an old thing of another name counts by was_count")


## After a rename the saves of the former folder go over into today's (OldSaves): the worlds and the
## settings move, a file today's folder already has (a log the engine began) stays, the former
## folder is gone, and a second start moves nothing.
func _test_old_saves() -> void:
	var root := ProjectSettings.globalize_path("user://test_old_saves")
	OldSaves._remove(root)
	var old := root.path_join("Survivium")
	var here := root.path_join("Cloeverden")
	DirAccess.make_dir_recursive_absolute(old.path_join("saves/world_1"))
	DirAccess.make_dir_recursive_absolute(old.path_join("logs"))
	DirAccess.make_dir_recursive_absolute(here.path_join("logs"))
	var files := {"settings.cfg": "old settings", "saves/world_1/world.json": "a world",
		"logs/godot.log": "old log", "logs/journal_1.log": "old journal"}
	for f: String in files:
		FileAccess.open(old.path_join(f), FileAccess.WRITE).store_string(files[f])
	FileAccess.open(here.path_join("logs/godot.log"), FileAccess.WRITE).store_string("new log")
	var moved := OldSaves.move_folder(old, here)
	_check(moved == 3, "the settings, the saves folder and the old journal moved: %d" % moved)
	_check(FileAccess.get_file_as_string(here.path_join("settings.cfg")) == "old settings", "the settings came over")
	_check(FileAccess.get_file_as_string(here.path_join("saves/world_1/world.json")) == "a world", "the world came over")
	_check(FileAccess.get_file_as_string(here.path_join("logs/godot.log")) == "new log", "today's log stays")
	_check(FileAccess.file_exists(here.path_join("logs/journal_1.log")), "an old log not here came over")
	_check(not DirAccess.dir_exists_absolute(old), "the former folder is deleted")
	_check(OldSaves.move_folder(old, here) == 0, "a second start moves nothing")
	OldSaves._remove(root)


## The saves into a file and back (SavesFile, «Другое» → «Сохранения»): the worlds, the
## settings' files and one's own mods go in, caches and half-written files stay out; taken in,
## a world of here saved later stays, the others come, the settings take the place of these,
## and nothing outside the saves' paths is written. Which character goes on: character_code_test.
func _test_saves_file() -> void:
	var top := "user://test_saves_file"
	OldSaves._remove(ProjectSettings.globalize_path(top))
	var a := top.path_join("a")
	var b := top.path_join("b")
	var was := _device_in(b)
	var key := Seal.make_key().save_to_string()
	var servers := "[recent]\n\n\"ws://10.0.0.1:7777\"=[\"Of a\", 5]\n"
	var a_mods := top.path_join("a_mods")
	var b_mods := top.path_join("b_mods")
	var files := {
		a.path_join("saves/1-11111/world.json"): JSON.stringify({"format": WorldStore.FORMAT, "seed": 1, "saved": "2026-12-01T10:00:00"}),
		a.path_join("saves/1-11111/summary.json"): "{}",
		a.path_join("saves/1-11111/chunks/0_0.bin"): "chunk",
		a.path_join("saves/1-11111/chunks/1_1.bin.tmp"): "half",
		a.path_join("saves/2-11111/world.json"): JSON.stringify({"format": WorldStore.FORMAT, "seed": 2, "saved": "2026-12-05T10:00:00"}),
		a.path_join("saves/current.json"): "{\"seed\": 1}",
		a.path_join("settings.cfg"): "a settings",
		a.path_join("servers.cfg"): servers,
		a.path_join("player.key"): key,
		a.path_join("works.json"): JSON.stringify({"melodies": [{"title": "Of a"}, {"title": "Of both"}]}),
		a.path_join("biomes.json"): JSON.stringify({"been": ["biomes:taiga"], "old": ["2-11111"]}),
		a.path_join("building_copies.json"): JSON.stringify([{"n": 1}, {"n": 2}]),
		a.path_join("pinned.cfg"): "a pinned",
		a.path_join("logs/godot.log"): "a log",
		a.path_join("shader_cache/x.bin"): "cache",
		a_mods.path_join("mine/mod.yaml"): "id: mine",
		a_mods.path_join("mine/data/items.yaml"): "items: []",
		a_mods.path_join("mine/notes.exe"): "not a mod's file",
		b.path_join("saves/2-11111/world.json"): JSON.stringify({"format": WorldStore.FORMAT, "seed": 2, "saved": "2026-12-09T10:00:00"}),
		b.path_join("saves/3-11111/world.json"): JSON.stringify({"format": WorldStore.FORMAT, "seed": 3, "saved": "2026-12-02T10:00:00"}),
		b.path_join("settings.cfg"): "b settings",
		b.path_join("works.json"): JSON.stringify({"melodies": [{"title": "Of both"}], "books": [{"title": "Of b"}]}),
		b.path_join("biomes.json"): JSON.stringify({"been": ["biomes:beach"], "old": []}),
		b.path_join("building_copies.json"): JSON.stringify([{"n": 2}]),
	}
	for f: String in files:
		DirAccess.make_dir_recursive_absolute(f.get_base_dir())
		FileAccess.open(f, FileAccess.WRITE).store_string(files[f])
	DirAccess.make_dir_recursive_absolute(b_mods)
	var zip := top.path_join("saves.zip")
	var packing := SavesFile.new()
	_check(packing.pack(zip, a, a_mods), "the saves are packed: %s" % packing.out.error)
	var steps := 1
	while not packing.step(0):
		steps += 1
	_check(steps > 1 and packing.percent() == 100, "packed a file a step at the least: %d steps" % steps)
	# Two worlds' four files, current.json, four settings' files, the editors' works, the biomes known, the copies of buildings, two of the mod's.
	_check(packing.out.files == 14 and packing.out.worlds == 2, "what is packed: %s" % packing.out)
	var listed := SavesFile.listed(a, a_mods).map(func(f: Array) -> String: return f[0])
	_check(not listed.any(func(n: String) -> bool: return n.contains("log") or n.contains("cache") or n.ends_with(".tmp") or n.ends_with(".exe")),
		"no logs, caches, half-written files or files no mod has: %s" % [listed])
	var taking := SavesFile.new()
	_check(taking.take(zip, b, b_mods), "the file is taken: %s" % taking.out.error)
	while not taking.step(1000):
		pass
	_check(FileAccess.get_file_as_string(b.path_join("saves/1-11111/chunks/0_0.bin")) == "chunk", "a world new here came with its chunks")
	_check(not FileAccess.file_exists(b.path_join("saves/1-11111/chunks/1_1.bin.tmp")), "no half-written file")
	_check(JSON.parse_string(FileAccess.get_file_as_string(b.path_join("saves/2-11111/world.json"))).saved == "2026-12-09T10:00:00",
		"a world saved here later stays")
	_check(FileAccess.file_exists(b.path_join("saves/3-11111/world.json")), "a world only here stays")
	_check(FileAccess.get_file_as_string(b.path_join("saves/current.json")) == "{\"seed\": 1}", "the world to start with came")
	_check(FileAccess.get_file_as_string(b.path_join("settings.cfg")) == "a settings", "the settings came in place of these")
	_check(FileAccess.get_file_as_string(b.path_join("servers.cfg")) == servers and FileAccess.get_file_as_string(b.path_join("player.key")) == key,
		"the servers joined came, and the key they know the player by to a device that had none")
	_check(JSON.parse_string(FileAccess.get_file_as_string(b.path_join("works.json"))) == {"melodies": [{"title": "Of both"}, {"title": "Of a"}],
		"books": [{"title": "Of b"}]}, "the editors' works came beside those made here, none of which went")
	_check(JSON.parse_string(FileAccess.get_file_as_string(b.path_join("biomes.json"))) == {"been": ["biomes:beach", "biomes:taiga"], "old": []},
		"the biomes the player was in came beside those of here")
	_check(JSON.parse_string(FileAccess.get_file_as_string(b.path_join("building_copies.json"))).map(func(c: Dictionary) -> int: return int(c.n)) == [2, 1]
		and FileAccess.get_file_as_string(b.path_join("pinned.cfg")) == "a pinned", "so did the copies of buildings, and what was pinned came")
	_check(FileAccess.get_file_as_string(b_mods.path_join("mine/data/items.yaml")) == "items: []", "one's own mod came")
	_check(not DirAccess.dir_exists_absolute(b.path_join("logs")) and not DirAccess.dir_exists_absolute(b.path_join("shader_cache")),
		"no logs or caches came")
	var got := taking.out
	_check(got.worlds == 1 and got.kept == 1 and got.mods == 2 and got.settings == 6 and got.files == 12,
		"what was taken: %s" % got)
	# The same world saved later in the file takes the place of the one here, whole; the file is of a game that did not
	# keep the biomes yet.
	DirAccess.remove_absolute(a.path_join("biomes.json"))
	FileAccess.open(a.path_join("saves/2-11111/world.json"), FileAccess.WRITE).store_string(
		JSON.stringify({"format": WorldStore.FORMAT, "seed": 2, "saved": "2026-12-10T10:00:00"}))
	FileAccess.open(b.path_join("saves/2-11111/extra.json"), FileAccess.WRITE).store_string("{}")
	FileAccess.open(a.path_join("player.key"), FileAccess.WRITE).store_string(Seal.make_key().save_to_string())
	packing = SavesFile.new()
	packing.pack(zip, a, a_mods)
	while not packing.step(1000):
		pass
	# Which of the two copies stays is asked first: nothing is touched by the question, nor by «keep», which brings the rest.
	taking = SavesFile.new()
	var asked := taking.replaces(zip, b)
	_check(asked.size() == 1 and asked[0].seed == 2 and asked[0].here.saved == "2026-12-09T10:00:00"
		and asked[0].there.saved == "2026-12-10T10:00:00", "the one world that would give its place is asked about: %s" % [asked])
	OldSaves._remove(ProjectSettings.globalize_path(b.path_join("saves/1-11111")))
	taking = SavesFile.new()
	taking.take(zip, b, b_mods, true)
	while not taking.step(1000):
		pass
	_check(JSON.parse_string(FileAccess.get_file_as_string(b.path_join("saves/2-11111/world.json"))).saved == "2026-12-09T10:00:00"
		and FileAccess.file_exists(b.path_join("saves/2-11111/extra.json")) and FileAccess.file_exists(b.path_join("saves/1-11111/world.json"))
		and taking.out.kept == 1 and taking.out.worlds == 1, "the world here is kept whole, one that is not here comes: %s" % taking.out)
	taking = SavesFile.new()
	taking.take(zip, b, b_mods)
	while not taking.step(1000):
		pass
	_check(SavesFile.new().replaces(zip, b).is_empty(), "the same copy on both sides is not asked about")
	_check(JSON.parse_string(FileAccess.get_file_as_string(b.path_join("saves/2-11111/world.json"))).saved == "2026-12-10T10:00:00"
		and not FileAccess.file_exists(b.path_join("saves/2-11111/extra.json")), "a world saved later in the file comes whole")
	_check(JSON.parse_string(FileAccess.get_file_as_string(b.path_join("biomes.json"))) == {"been": ["biomes:beach", "biomes:taiga"], "old": ["1-11111", "2-11111"]},
		"and its map is to be looked through for the biomes")
	_check(taking.asks() and FileAccess.get_file_as_string(b.path_join("player.key")) == key and taking.out.skipped == 0,
		"a device whose player was on servers keeps its key till it is asked: nobody turns into another player")
	# A zip that is no file of saves, and the paths a file of saves may not write.
	var other := ZIPPacker.new()
	other.open(zip)
	other.start_file("user/settings.cfg")
	other.write_file("x".to_utf8_buffer())
	other.close_file()
	other.close()
	taking = SavesFile.new()
	_check(not taking.take(zip, b, b_mods) and taking.out.error == "[not_a_file_of_saves]", "a zip without the note is refused")
	_check(FileAccess.get_file_as_string(b.path_join("settings.cfg")) == "a settings", "nothing written from it")
	for name: String in ["user/saves/../../evil.cfg", "user/evil.cfg", "user/logs/x.log", "user/saves/w/../x.json",
			"user/saves/w/a:b.json", "content/../x.yaml", "content/mod/x.exe", "other/settings.cfg", "user/settings.cfg/x"]:
		_check(SavesFile.target(name, b, b_mods) == "", "a file of saves may not write %s" % name)
	_check(SavesFile.target("user/saves/-5-11111/chunks/-1_2.bin", b, b_mods) == b.path_join("saves/-5-11111/chunks/-1_2.bin"),
		"a chunk of a world of a seed below zero is taken")
	_check(AndroidFiles.document_id("/storage/emulated/0/Download/Cloeverden") == "primary:Download/Cloeverden"
		and AndroidFiles.document_id("/storage/5205-FE93/Download/") == "5205-FE93:Download"
		and AndroidFiles.document_id("/storage/emulated/0") == "primary:"
		and AndroidFiles.document_id("/data/user/0/x") == "" and AndroidFiles.document_id("/storage") == "",
		"the picker opens at the storage provider's document of a shared folder or a card's")
	_check(not AndroidFiles.usable() and not AndroidFiles.open_picker("/storage/emulated/0/Download")
		and AndroidFiles.picker_answer().is_empty(), "no Android picker off Android")
	_check(SavesFile.file_name().match("*-saves-????-??-??-????.zip"), "the file is named after the day and the minute")
	OldSaves._remove(ProjectSettings.globalize_path(top))
	_device_in(was[0], was[1])


## Who the player is and the servers they know lie in folder `at` from now on, as user:// of a device; where they lay.
func _device_in(at: String, servers := "") -> Array:
	var was := [PlayerKey.path, ServerList.path]
	PlayerKey.path = at if servers != "" else at.path_join("player.key")
	ServerList.path = servers if servers != "" else at.path_join("servers.cfg")
	PlayerCode.forget()
	return was


## The maps of the servers' worlds (MapKeeper) go with the file of saves to another device of the same player: the one
## saved later stays, as with worlds; they are under names of the device they were drawn on (WorldStore.map_name), so
## they come only where its key pair is.
func _test_saves_file_maps() -> void:
	var top := "user://test_saves_file_maps"
	OldSaves._remove(ProjectSettings.globalize_path(top))
	var a := top.path_join("a")
	var b := top.path_join("b")
	var none := top.path_join("mods")
	var file := func(root: String, name: String, text: String) -> void:
		var path := root.path_join(name)
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		FileAccess.open(path, FileAccess.WRITE).store_string(text)
	var has := func(root: String, name: String) -> String:
		return FileAccess.get_file_as_string(root.path_join(name)) if FileAccess.file_exists(root.path_join(name)) else ""
	var marks := func(saved: int) -> String:
		return JSON.stringify({"format": 1, "saved": saved})
	var was := _device_in(b)
	var key := Seal.make_key().save_to_string()
	file.call(a, "player.key", key)
	file.call(a, "maps/w1/map/marks.json", marks.call(2000))
	file.call(a, "maps/w1/map/0_0.bin", "a1")
	file.call(a, "maps/w1/map/seen.bin.tmp", "half")
	file.call(a, "maps/w2/map/marks.json", marks.call(2000))
	file.call(a, "maps/w2/map/0_0.bin", "a2")
	file.call(a, "maps/w3/map/marks.json", marks.call(2000))
	file.call(b, "maps/w1/map/marks.json", marks.call(1000))
	file.call(b, "maps/w1/map/7_7.bin", "b1")
	file.call(b, "maps/w2/map/marks.json", marks.call(3000))
	file.call(b, "maps/w2/map/0_0.bin", "b2")
	file.call(b, "maps/w4/map/marks.json", marks.call(1000))
	var zip := top.path_join("saves.zip")
	var packing := SavesFile.new()
	packing.pack(zip, a, none)
	while not packing.step(1000):
		pass
	_check(packing.out.worlds == 0 and packing.out.files == 6, "the maps are packed, and are no worlds: %s" % packing.out)
	var take := func() -> Dictionary:
		var taking := SavesFile.new()
		taking.take(zip, b, none)
		while not taking.step(1000):
			pass
		return taking.out
	# The same character on a device with a key pair of its own (its code was entered there): the maps would lie there unused.
	var other := Seal.make_key().save_to_string()
	file.call(b, "player.key", other)
	PlayerCode.take(CharacterCode.of_device(PlayerKey.of_text(key)), "")
	var out: Dictionary = take.call()
	_check(has.call(b, "maps/w1/map/7_7.bin") == "b1" and not DirAccess.dir_exists_absolute(b.path_join("maps/w3"))
		and has.call(b, "player.key") == other and out.files == 0, "the maps of another key pair stay out: %s" % out)
	# The same device's.
	file.call(b, "player.key", key)
	DirAccess.remove_absolute(PlayerCode.path())
	PlayerCode.forget()
	out = take.call()
	_check(has.call(b, "maps/w1/map/0_0.bin") == "a1" and has.call(b, "maps/w1/map/7_7.bin") == ""
		and has.call(b, "maps/w1/map/seen.bin.tmp") == "", "a map saved later comes whole")
	_check(has.call(b, "maps/w2/map/0_0.bin") == "b2", "one saved here later stays")
	_check(has.call(b, "maps/w3/map/marks.json") != "" and has.call(b, "maps/w4/map/marks.json") != "", "one new here comes, one only here stays")
	_check(out.worlds == 0 and out.kept == 0 and out.files == 3, "none is counted as a world: %s" % out)
	# A device with no key becomes the player's, maps and all.
	OldSaves._remove(ProjectSettings.globalize_path(b))
	DirAccess.make_dir_recursive_absolute(b)
	PlayerCode.forget()
	out = take.call()
	_check(has.call(b, "player.key") == key and has.call(b, "maps/w2/map/0_0.bin") == "a2", "a new device takes the key and the maps: %s" % out)
	OldSaves._remove(ProjectSettings.globalize_path(top))
	_device_in(was[0], was[1])
