extends "res://tests/unit/test_case.gd"
## Every wild plant that gives something comes to a bare hand off its own ground (backlog, section 6: a cactus on sand,
## morels and fireweed on a burn came to nothing, the hand dug the ground from under them): the ground stays, the plant is
## gone till spring. The same plants by the action button, a sword and a scythe; ground opened or laid by hand turns up no
## new ones; one stage of a burn picked clean does not keep the next one's plants away. Deposits (`breaks_to`) are in
## volcanic_test.gd and northern_test.gd, what grows on the sea floor in dive_test.gd, by trunks in actions_test.gd.

const SIDE := 96
## The ground's level.
const Y := 2
const SUMMER := 1
const AUTUMN := 2


func run() -> void:
	_test_every_plant()
	_test_tools()
	_test_opened()
	_test_burn()


## A flat land of `top` in biome `biome`, as the world grew it: a stream across it, crowns over its east half.
func _flat_land(top: int, biome: int) -> WorldData:
	var w := WorldData.new(12, Vector2i(SIDE, SIDE))
	for z in SIDE:
		for x in SIDE:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, top)
			w.set_cell(x, Y, z, Mat.WATER if z % 32 == 16 else top)
			w.set_natural(x, 1, z, true)
			w.set_natural(x, Y, z, true)
			if x >= SIDE / 2:
				w.set_cell(x, 9, z, Mat.LEAVES)
	for key: Vector2i in w.chunks:
		w.chunks[key].biome.fill(biome)
	return w


func _actions(w: WorldData, season := SUMMER) -> WorldActions:
	var clock := Clock.new()
	clock.season = season
	clock.season_clock = clock.season_days * 0.5
	clock.shrooms = 1.0
	return WorldActions.new(w, clock, Rules.new())


## Where plant `id` stands now on the ground of `w`, `most` cells at most.
func _where(w: WorldData, actions: WorldActions, id: String, most := 12) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for z in range(3, SIDE - 3):
		for x in range(3, SIDE - 3):
			var c := Vector3i(x, Y, z)
			if id in actions.in_season(Grass.plants_on(w, x, Y, z), c) and actions.deposit_at(c) == "":
				out.append(c)
				if out.size() >= most:
					return out
	return out


func _stand(who, cell: Vector3i) -> void:
	who.position = (Vector3(cell) + Vector3(0.5, 1.0, 1.5)) * WorldData.CELL


## What lies on the ground of `w` (item -> how many), taken away as it is counted.
func _take(w: WorldData) -> Dictionary:
	var out := {}
	for key: Vector2i in w.drops:
		for d: Array in w.drops[key]:
			out[d[0]] = out.get(d[0], 0) + WorldActions.count(d)
	w.drops.clear()
	return out


## The grounds plant `c` may grow on: its own (`on`), else grass, sand and clay as its `grows` says.
func _grounds(c: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for id: String in c.get("on", []):
		out.append(Mat.index(id))
	if out.is_empty():
		if c.grows != "bare":
			out.append(Mat.GRASS)
		if c.grows in ["bare", "bank"] or float(c.get("water_cover", -1.0)) >= 0.0:
			out.append(Mat.BEACH if c.grows == "bare" else Mat.BANK)
	return out


func _test_every_plant() -> void:
	var tried := {}
	var missed := []
	var lands := {}
	for c: Dictionary in Plants.CUSTOM:
		if c.kind != Plants.KINDS.CUSTOM or c.gives.is_empty() or not c.get("breaks_to", {}).is_empty() \
				or c.grows in ["water", "seafloor"] or not c.get("over_ore", []).is_empty() or c.get("phenomenon", false) \
				or float(c.get("trunks", 0.0)) > 0.0:
			continue
		var biome: int = Biomes.index(c.biomes[0]) if not c.biomes.is_empty() else Biomes.index("biomes:meadow")
		var season := AUTUMN if c.get("autumn", false) else SUMMER
		var found := false
		for m in _grounds(c):
			var key := [m, biome, season]
			if not lands.has(key):
				lands[key] = _flat_land(m, biome)
			var w: WorldData = lands[key]
			var at := _where(w, _actions(w, season), c.id)
			if at.is_empty():
				continue
			found = true
			tried[[c.id, Mat.IDS[m]]] = true
			_pick(w, _actions(w, season), c.id, at, m)
		if not found:
			missed.append(c.id)
	_check(missed.is_empty(), "the test lands grow every wild plant: %s are missing" % [missed])
	for pair: Array in [["plants:cactus", Mat.BEACH], ["plants:morel", Mat.index("resources:old_burn")],
			["plants:fireweed", Mat.index("resources:green_burn")], ["plants:sedge", Mat.BANK]]:
		_check(tried.has([pair[0], Mat.IDS[pair[1]]]), "%s is tried on %s" % [pair[0], Mat.IDS[pair[1]]])
	var clay := _flat_land(Mat.BANK, Biomes.index("biomes:meadow"))
	var reeds := _where(clay, _actions(clay), Plants.REEDS)
	_check(not reeds.is_empty(), "reeds grow on a bank of clay")
	_pick(clay, _actions(clay), Plants.REEDS, reeds, Mat.BANK)


## Bare hands take plant `id` off the cells `at` of ground `m`, which stays, and get what it gives.
func _pick(w: WorldData, actions: WorldActions, id: String, at: Array[Vector3i], m: int) -> void:
	var who := Who.new()
	var given := {}
	var left := []
	for cell in at:
		_stand(who, cell)
		# (A tap goes for food beside the cell first, WorldActions.tap_choice: a few of them.)
		for i in 6:
			if id in Grass.plants_on(w, cell.x, Y, cell.z):
				actions.dig_at(who, cell, Vector3i.UP)
		if id in Grass.plants_on(w, cell.x, Y, cell.z) or w.get_cell(cell.x, Y, cell.z) != m:
			left.append(cell)
		given.merge(_take(w))
	_check(left.is_empty(), "bare hands take %s off %s and leave the ground: not at %s" % [id, Mat.IDS[m], left])
	for item: String in Plants.BY_ID[id].gives:
		_check(given.has(Items.get_item(item).get("id", item)), "%s on %s gives %s: %s" % [id, Mat.IDS[m], item, given.keys()])


## The action button takes a cactus before the sand; a sword and a scythe cut it; the next blow of the hand digs the sand;
## in spring it stands there again, in winter there is none to cut.
func _test_tools() -> void:
	var w := _flat_land(Mat.BEACH, Biomes.index("biomes:desert"))
	var actions := _actions(w)
	var at := _where(w, actions, "plants:cactus", 4)
	if at.size() < 4:
		_check(false, "cacti grow on the sand of a desert")
		return
	var who := Who.new()
	_stand(who, at[0])
	var ahead := actions.front_choice(who)
	_check(ahead.get("mow", []) == [at[0]] and actions.front_kind(who) == "mow", "the action button goes for the cactus: %s" % [ahead])
	_check(actions.picking(at[0]) != "", "a cactus is picked by its name")
	for i in 2:
		who.item = ["tools:iron_sword", "tools:iron_scythe"][i]
		_stand(who, at[i])
		_check(not actions.dig_at(who, at[i], Vector3i.UP).is_empty() and w.get_cell(at[i].x, Y, at[i].z) == Mat.BEACH
			and _take(w).has("resources:fiber") and w.turf_at(at[i]) == "", "%s cuts a cactus" % who.item)
	who.item = "tools:iron_shovel"
	_check(not actions.front_choice(who).has("mow"), "a shovel cuts nothing")
	who.item = ""
	_check(not actions.can_mow(at[0], Tools.HAND), "bare sand has nothing to cut")
	_stand(who, at[0])
	actions.dig_at(who, at[0], Vector3i.UP)
	_check(w.get_cell(at[0].x, Y, at[0].z) == Mat.AIR, "and is dug by the next blow")
	w.spring += 1
	w.spring_reset(WorldData.chunk_key(at[1].x, at[1].z))
	_check("plants:cactus" in Grass.plants_on(w, at[1].x, Y, at[1].z), "the cactus stands there again in spring")
	_check(not _actions(w, 3).can_mow(at[2], Tools.HAND), "in winter there is none to cut")


## Sand opened by digging or laid by hand where a cactus stood turns up no other.
func _test_opened() -> void:
	var w := _flat_land(Mat.BEACH, Biomes.index("biomes:desert"))
	var actions := _actions(w)
	var at := _where(w, actions, "plants:cactus", 1)
	if at.is_empty():
		_check(false, "cacti grow on the sand of a desert")
		return
	var c := at[0]
	var who := Who.new()
	_stand(who, c)
	actions.dig_at(who, c, Vector3i.UP)
	actions.dig_at(who, c, Vector3i.UP)
	var under := c + Vector3i.DOWN
	_check(w.get_cell(c.x, Y, c.z) == Mat.AIR and Grass.plants_on(w, c.x, under.y, c.z).is_empty() and not actions.can_mow(under, Tools.HAND),
		"no cactus comes up in the pit where one stood")
	var sand: String = Mat.RECORDS[Mat.BEACH].item
	who.item = Items.get_item(sand).get("id", sand)
	who.inventory.add(who.item, 1)
	actions.place_at(who, c, Vector3i.UP, 12)
	_check(w.get_cell(c.x, Y, c.z) == Mat.BEACH and Grass.plants_on(w, c.x, Y, c.z).is_empty(), "nor on the sand laid back there")


## Morels picked off an old burn: the greening one after it grows its fireweed there all the same.
func _test_burn() -> void:
	var old := Mat.index("resources:old_burn")
	var w := _flat_land(old, Biomes.index("biomes:forest"))
	var actions := _actions(w)
	var c := Vector3i(20, Y, 20)
	w.set_turf(c, "")
	w.set_scorch(Vector2i(c.x, c.z), [actions.clock.now() - Mat.RECORDS[old].regrow_days - 1.0, "core:grass"])
	actions.overgrow(WorldData.chunk_key(c.x, c.z))
	_check(w.get_cell(c.x, Y, c.z) == Mat.index("resources:green_burn") and w.turf_at(c) == null, "the next stage of a burn begins unpicked")
