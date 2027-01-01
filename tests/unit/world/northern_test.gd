extends "res://tests/unit/test_case.gd"
## What the cold lands give (backlog 2х item 2): the tool each thing of them takes; the tusks, the soapstone and the
## golden root lying on their own lands alone (deposits, ActionsDig.deposit_at), left by the cutting of the grass round
## them, the ground under them by the hoe, a sapling and the feet, the root gone for the winter; the cloudberries picked
## by hand; a tusk out of a glacier's ice (found_here). What is made of them: tools with an ivory handle, the arch walked
## under (`arch`), the tea that drives sleep off (`wakes`), the jam that eases a cold, the berries in ice that cool a hot
## body, the stove whose stone warms on after its fire (`fire.keeps_heat`) and the lamp that warms a little (`heats`). The
## stove told to the clients is in net_requests_test.gd, the cloudberries in a bed are with the other crops in
## farming_test.gd.

const Warmth := preload("res://src/shared/game/player/warmth.gd")
const Gestures := preload("res://src/shared/game/people/gestures.gd")
const PointerWords := preload("res://src/client/input/touch/pointer_words.gd")
const QuickNeeds := preload("res://src/client/ui/hud/quick_needs.gd")
const DigActions := preload("res://src/shared/game/hands/actions_dig.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")

const TUSK := "resources:mammoth_tusk"
const SOAPSTONE := "resources:soapstone"
const ROOT := "resources:golden_root"
const BERRY := "resources:cloudberry"
const ICE := "resources:ice"
const IRON := "tools:iron_pickaxe"
const STEEL := "tools:steel_pickaxe"
## The weakest tool that breaks each deposit off (the user's pick 6А, 2026-12-22: as at the volcano).
const LEAST := {TUSK: IRON, SOAPSTONE: IRON, ROOT: "tools:iron_shovel"}
const STOVE := "tools:soapstone_stove"
const LAMP := "tools:soapstone_lamp"
## Clock's summer and winter.
const SUMMER := 1
const WINTER := 3
## The side of a piece of land (_of), in cells.
const SIDE := 128


func run() -> void:
	_test_tools()
	_test_lands()
	_test_root()
	_test_mown_round()
	_test_ground_kept()
	_test_berries()
	_test_tusk_in_ice()
	_test_ivory()
	_test_arch()
	_test_tea()
	_test_jam()
	_test_berry_ice()
	_test_stove()
	_test_lamp()


## Flat land of biome `biome`, `top` two cells thick on stone (its ground at y 2), as the world grew it.
func _of(top: String, biome: String, size := SIDE) -> WorldData:
	var w := WorldData.new(8, Vector2i(size, size))
	var m := Mat.index(top)
	for z in size:
		for x in size:
			w.set_cell(x, 0, z, Mat.STONE)
			for y in [1, 2]:
				w.set_cell(x, y, z, m)
				w.set_natural(x, y, z, true)
	for key: Vector2i in w.chunks:
		w.chunks[key].biome.fill(Biomes.index(biome))
	return w


## Where each deposit lies on the ground of a land of _of, but at its edges: id -> its cells.
func _deposits(actions: WorldActions, size := SIDE) -> Dictionary:
	var out := {}
	for z in range(4, size - 4):
		for x in range(4, size - 4):
			var id := actions.deposit_at(Vector3i(x, 2, z))
			if id != "":
				out.get_or_add(id, []).append(Vector3i(x, 2, z))
	return out


## What lies on the ground of `w` (item -> how many), taken away as it is counted.
func _take(w: WorldData) -> Dictionary:
	var out := {}
	for key: Vector2i in w.drops:
		for d: Array in w.drops[key]:
			out[d[0]] = out.get(d[0], 0) + WorldActions.count(d)
	w.drops.clear()
	return out


func _stand(who, cell: Vector3i) -> void:
	who.position = (Vector3(cell) + Vector3(0.5, 1.0, 1.5)) * WorldData.CELL


## The bag's slot of `ch` that holds item `id`.
func _slot(ch: Survivor, id: String) -> int:
	for i in ch.inventory.slots.size():
		if ch.inventory.slots[i] != null and ch.inventory.slots[i][0] == id:
			return i
	return -1


## A character with `n` of item `id` in the bag.
func _fed(id: String, n := 1) -> Survivor:
	var ch := Survivor.new()
	ch.clock = Clock.new()
	ch.body = Body.new()
	ch.give(id, n)
	return ch


func _test_tools() -> void:
	for id: String in LEAST:
		var rec: Dictionary = Plants.BY_ID[id]
		var least := Items.get_item(LEAST[id])
		var wrong := []
		for tool_id: String in Array(Items.IDS) + [""]:
			var t := Tools.of(tool_id)
			if Tools.can_break(t, rec) != (t.tool == least.tool and t.power >= least.power):
				wrong.append(tool_id)
		_check(DigActions.is_deposit(id) and wrong.is_empty() and Tools.least_of(rec.dig, int(rec.hardness)) == least.id,
			"%s comes to %s and better ones, to nothing else: %s" % [id, least.id, wrong])
		_check(Lang.t(Tools.lacking(Tools.of("tools:stone_pickaxe"), rec)).contains(Lang.t(Items.title(least.id))), "a weaker tool is told so")
	_check(PointerWords._why_not(Tools.of("tools:wooden_shovel"), Plants.BY_ID[ROOT]) == "[needs_a_better_shovel_n2]"
		and PointerWords._why_not(Tools.HAND, Plants.BY_ID[TUSK]) == "[needs_a_pickaxe_n2]", "and in the few words under the finger")
	_check(Tools.can_dig(Tools.of("tools:wooden_pickaxe"), Mat.index(ICE)), "blue ice comes to any pickaxe")


## Each lies on its own lands: the tusks on all three, by ones and twos; the soapstone and the root on the stony tundra by
## more; none on another land's grass, where nobody aiming at it looks for one (Grass.deposit_ground).
func _test_lands() -> void:
	var here := {}
	for land: Array in [["biomes:tundra", "core:grass"], ["biomes:stony_tundra", "core:grass"], ["biomes:ice_waste", "resources:snow"]]:
		var w := _of(land[1], land[0])
		var lie := _deposits(WorldActions.new(w, {"season": SUMMER, "day": 0}, Rules.new()))
		for id: String in lie:
			here[[land[0], id]] = lie[id].size()
	_check(here.keys().filter(func(k: Array) -> bool: return k[1] == TUSK).size() == 3 and here[["biomes:tundra", TUSK]] < 40,
		"tusks stick out of the ground of every cold land, few of them: %s" % [here])
	_check(here.get(["biomes:stony_tundra", SOAPSTONE], 0) > here[["biomes:stony_tundra", TUSK]] and here.get(["biomes:stony_tundra", ROOT], 0) >= 3
		and here.size() == 5, "soapstone and golden root lie on the stony tundra alone")
	var grass := Mat.GRASS
	_check(Grass.deposit_ground(grass, Biomes.index("biomes:tundra")) and not Grass.deposit_ground(grass, Biomes.index("biomes:meadow"))
		and not Grass.deposit_ground(grass, WorldData.NO_BIOME) and not Grass.deposit_ground(Mat.STONE, Biomes.index("biomes:stony_tundra"))
		and Grass.deposit_ground(Mat.index("resources:basalt"), Biomes.index("biomes:meadow")), "only the lands that have a deposit are looked over for one")


## A golden root: dug out with an iron shovel, its ground stays; back in spring; in winter it is not there, neither for
## the shovel nor for the ground under it. A tusk stays the winter through.
func _test_root() -> void:
	var w := _of("core:grass", "biomes:stony_tundra")
	var clock := Clock.new()
	clock.season = SUMMER
	var actions := WorldActions.new(w, clock, Rules.new())
	var who := Who.new()
	var lie := _deposits(actions)
	var cell: Vector3i = lie[ROOT][0]
	_stand(who, cell)
	who.item = "tools:copper_shovel"
	_check(actions.dig_at(who, cell, Vector3i.UP).is_empty() and actions.deposit_at(cell) == ROOT and not who.said.is_empty()
		and who.said[-1].contains(Lang.t(Items.title("tools:iron_shovel"))), "a copper shovel leaves the root and is told what digs it: %s" % [who.said])
	who.item = "tools:iron_shovel"
	_check(actions.dig_at(who, cell, Vector3i.UP).has("swing") and w.get_cell(cell.x, cell.y, cell.z) == Mat.GRASS
		and actions.deposit_at(cell) == "" and _take(w).get(ROOT, 0) >= 1, "an iron one takes it out and leaves the ground")
	var key := WorldData.chunk_key(cell.x, cell.z)
	w.spring += 1
	actions._deposits.clear()
	_check(w.spring_reset(key) and actions.deposit_at(cell) == ROOT, "in spring it grows there again")
	clock.season = WINTER
	actions._deposits.clear()
	var tusk: Vector3i = lie[TUSK][0]
	_check(actions.deposit_at(cell) == "" and actions.deposit_at(tusk) == TUSK, "in winter the root is gone, the tusk is not")
	who.item = "tools:wooden_shovel"
	_check(actions.dig_at(who, cell, Vector3i.UP).has("swing") and w.get_cell(cell.x, cell.y, cell.z) == Mat.AIR
		and not _take(w).has(ROOT), "and any shovel digs the ground it grows in")
	who.item = IRON
	_stand(who, tusk)
	_check(actions.dig_at(who, tusk, Vector3i.UP).has("swing") and _take(w).get(TUSK, 0) >= 1, "an iron pickaxe breaks the tusk out in winter too")


## The grass round a deposit is mown and the deposit stays, for the hand, for a scythe's arc and for a sword's.
func _test_mown_round() -> void:
	var w := _of("core:grass", "biomes:stony_tundra")
	var actions := WorldActions.new(w, {"season": SUMMER, "day": 0}, Rules.new())
	var who := Who.new()
	var lie := _deposits(actions)
	for tool_id: String in ["", "tools:iron_scythe", "tools:iron_sword"]:
		var cell: Vector3i = lie[SOAPSTONE].pop_back()
		_stand(who, cell)
		who.item = tool_id
		var beside: Array[Vector3i] = []
		for z in range(-1, 2):
			for x in range(-1, 2):
				beside.append(cell + Vector3i(x, 0, z))
		var cut := 0
		for c in beside:
			var took := actions.mow_targets(who, [c] as Array[Vector3i], who.tool())
			if not took.is_empty():
				actions.mow_swing(who, took)
				cut += took.size()
		actions._deposits.clear()
		_check(not actions.can_mow(cell, who.tool()) and cut > 0 and actions.deposit_at(cell) == SOAPSTONE,
			"%s cuts the grass round the stone and leaves it: %d" % [tool_id if tool_id != "" else "a hand", cut])


## The ground under a deposit is neither tilled nor planted nor trodden into a path, which would take the thing away
## unseen; once it is broken off, the ground is like any other.
func _test_ground_kept() -> void:
	var w := _of("core:grass", "biomes:stony_tundra")
	var clock := Clock.new()
	clock.season = SUMMER
	var actions := WorldActions.new(w, clock, Rules.new())
	# On the trees' lattice (can_root).
	var cell: Vector3i = _deposits(actions)[SOAPSTONE].filter(func(c: Vector3i) -> bool: return c.x & 1 == 1 and c.z & 1 == 1)[0]
	for broken: bool in [false, true]:
		if broken:
			w.set_turf(cell, "")
			actions._deposits.clear()
		var state := "with the stone broken off" if broken else "under a stone"
		_check(actions.can_till(cell) == broken and actions.can_root(cell) == broken,
			"the ground %s: tilled %s, planted %s" % [state, actions.can_till(cell), actions.can_root(cell)])
		for n in int(Mat.RECORDS[Mat.GRASS].tread_steps):
			actions.wear(cell)
		var now: String = Mat.IDS[w.get_cell(cell.x, cell.y, cell.z)]
		_check((now != "core:grass") == broken, "the ground %s walked over: %s" % [state, now])


## Cloudberries are picked by hand off the tundra's grass, seeds with them now and then; none in winter, none on other
## lands. They keep a month, the longest of the berries, and count as any berries do (`any: {berries}`).
func _test_berries() -> void:
	var w := _of("core:grass", "biomes:tundra", 96)
	var clock := Clock.new()
	clock.season = SUMMER
	var actions := WorldActions.new(w, clock, Rules.new())
	var who := Who.new()
	var got := {}
	var picked := 0
	var bare := Vector3i.ZERO
	for z in range(4, 92):
		for x in range(4, 92):
			var cell := Vector3i(x, 2, z)
			if not BERRY in Grass.plants_on(w, x, 2, z):
				continue
			if bare == Vector3i.ZERO:
				bare = cell
				continue
			if picked >= 60 or actions.picking(cell) == "":
				continue
			_stand(who, cell)
			picked += int(actions.mow(who, [cell] as Array[Vector3i]))
	got = _take(w)
	_check(picked >= 40 and got.get(BERRY, 0) >= picked * 2 and got.get("resources:cloudberry_seeds", 0) > 0
		and got.get("resources:cloudberry_seeds", 0) < picked, "picked by hand, two and more a plant, seeds now and then: %d, %s" % [picked, got])
	_check(actions.picking(bare) == Plants.BY_ID[BERRY].title, "the hand is told what it picks")
	clock.season = WINTER
	_check(not BERRY in actions.in_season(Grass.plants_on(w, bare.x, 2, bare.z), bare), "none in winter")
	var longest := ""
	for id: String in Items.IDS:
		if "berries" in Items.get_item(id).get("groups", []) and (longest == "" or Items.spoils(id) > Items.spoils(longest)):
			longest = id
	_check(longest == BERRY, "no berry keeps longer: %s" % longest)


## The ice of a glacier has a mammoth's tusk in it now and then, for a steel pickaxe; the ice of a cave has none.
func _test_tusk_in_ice() -> void:
	var ice := Mat.index(ICE)
	var cell := Vector3i(20, 2, 20)
	var who := Who.new()
	for biome: String in ["biomes:glacier", "biomes:tundra"]:
		var w := _of(ICE, biome, 40)
		var actions := WorldActions.new(w, {"season": SUMMER, "day": 0}, Rules.new())
		var glacier := biome == "biomes:glacier"
		_check(Mat.RECORDS[ice].finds.get(TUSK, 0.0) > 0.0 and actions.found_here(TUSK, cell, Tools.of(STEEL)) == glacier
			and not actions.found_here(TUSK, cell, Tools.of(IRON)), "a tusk is frozen into a glacier's ice alone, for a steel pickaxe (%s)" % biome)
		_stand(who, cell)
		who.finds = Finds.new()
		for tool_id: String in [IRON, STEEL]:
			who.item = tool_id
			w.set_cell(cell.x, cell.y, cell.z, ice)
			w.set_natural(cell.x, cell.y, cell.z, true)
			actions.dig(who, [cell] as Array[Vector3i], 0.0)
			_check(who.finds.left.has(TUSK) == (glacier and tool_id == STEEL), "dug with %s in %s, the ice brings it nearer or not" % [tool_id, biome])


## A tool with an ivory handle works as the steel one does and serves twice as long; its recipe takes the same steel and a
## tusk in the place of the planks. The simplest tool of a kind is still the plain one (Items.with_tool).
func _test_ivory() -> void:
	var odd := []
	for kind: String in ["axe", "pickaxe", "shovel", "knife", "sword"]:
		var plain := Items.get_item("tools:steel_" + kind)
		var ivory := Items.get_item("tools:ivory_" + kind)
		for f: String in ["tool", "power", "swing", "reach", "anim", "draw", "strong_area", "strong_chop", "mows", "repair"]:
			if plain.get(f) != ivory.get(f):
				odd.append([kind, f, plain.get(f), ivory.get(f)])
		if ivory.durability != plain.durability * 2:
			odd.append([kind, "durability"])
		var by_steel: Dictionary = Crafting.get_recipe("tools:steel_" + kind)
		var by_tusk: Dictionary = Crafting.get_recipe("tools:ivory_" + kind)
		var needs: Dictionary = by_steel.needs.duplicate()
		needs.erase("materials:planks")
		needs[TUSK] = 1
		if by_tusk.needs != needs or by_tusk.at != by_steel.at or by_tusk.level != by_steel.level:
			odd.append([kind, by_tusk.needs, needs])
		if Tools.least_of(kind, int(plain.power)) != plain.id:
			odd.append([kind, "the simplest", Tools.least_of(kind, int(plain.power))])
	_check(odd.is_empty(), "ivory tools are the steel ones, twice as lasting: %s" % [odd])
	_check(Items.with_tool("knife") == "tools:flint_knife" and Items.with_tool("axe") == "tools:stone_axe",
		"a recipe asking for a knife shows the simplest one: %s, %s" % [Items.with_tool("knife"), Items.with_tool("axe")])
	var flute := Items.get_item("tools:ivory_flute")
	_check(flute.instrument.kind == "pipe" and flute.instrument.sound != Items.get_item("tools:pipe").instrument.sound
		and FileAccess.file_exists("res://content/tools/ivory/sounds/%s_1.wav" % flute.instrument.sound), "the flute plays the pipe's part with a voice of its own")


## The arch of two tusks: a body walks under it either way, whichever way it is turned, and not through its roots, the only
## cells it takes.
func _test_arch() -> void:
	for turn in 4:
		var w := _flat(24)
		var placed := _placed(w)
		var n := Placed.size_of("tools:tusk_arch")
		var body := Body.new()
		body.world = w
		var arch := placed.put("tools:tusk_arch", Vector3i(10, 1, 10), {"turn": turn})
		_check(n == 3 and placed.cells_of(arch).size() == 2, "the arch is %d cells wide and stands on two: %s" % [n, placed.cells_of(arch)])
		# Through its middle, across it (its width runs along x in turns 0 and 2).
		var mid := Vector3(10.0 + n * 0.5, 1.0, 10.0 + n * 0.5)
		var way := Vector3(0.0, 0.0, 1.0) if turn % 2 == 0 else Vector3(1.0, 0.0, 0.0)
		for s: float in [1.0, -1.0]:
			var from := mid - way * s * (n * 0.5 + 1.5)
			var to := _push(body, from, Vector2(way.x, way.z) * s, 2.0)
			_check((to - mid).dot(way * s) > n * 0.5, "turned %d, a body walks under it: %s -> %s" % [turn, from, to])
		var side := Vector3(way.z, 0.0, way.x)
		var stopped := 0
		for s: float in [1.0, -1.0]:
			var root := mid + side * s * (n * 0.5 - 0.3)
			var to := _push(body, root - way * (n * 0.5 + 1.5), Vector2(way.x, way.z), 2.0)
			stopped += int((to - mid).dot(way) < n * 0.5)
		_check(stopped == 2, "turned %d, its roots stop a body: %d of 2" % [turn, stopped])


## The tea of a golden root gives energy back at once, thirsty or not, the better brewed the more; one rested and not
## thirsty does not drink it up, and a tap for water never takes it.
func _test_tea() -> void:
	const TEA := "plants:golden_root_tea"
	var ch := _fed(TEA, 3)
	ch.vitals.water = Vitals.MAX
	ch.vitals.energy = 30.0
	var gives := Items.wakes(TEA)
	_check(gives > 0.0 and ch.eat(_slot(ch, TEA)) and is_equal_approx(ch.vitals.energy, 30.0 + gives) and ch.said.has("[sleep_is_driven_off]"),
		"drunk not thirsty, it gives %d of energy: %.1f" % [gives, ch.vitals.energy])
	ch.vitals.energy = Vitals.MAX - 5.0
	_check(ch.eat(_slot(ch, TEA)) and ch.vitals.energy == Vitals.MAX, "never past the full")
	_check(not ch.eat(_slot(ch, TEA)) and ch.inventory.count(TEA) == 1, "one rested and not thirsty leaves it")
	_check(QuickNeeds.best_drink(ch.inventory) == -1 and QuickNeeds.choices(ch.inventory, true).size() == 1,
		"a tap for water leaves it for the tired, a hold offers it")


## Cloudberry jam eases a cold though the body is full; a full one in health leaves it.
func _test_jam() -> void:
	const JAM := "plants:cloudberry_jam"
	var ch := _fed(JAM, 3)
	ch.vitals.satiety = Vitals.MAX
	_check(not ch.eat(_slot(ch, JAM)) and ch.inventory.count(JAM) == 3, "full and well, no jam is eaten")
	ch.vitals.fall_ill("core:cold", 600.0, 1.0, 1.0, 4.0)
	_check(ch.vitals.ill() and ch.eat(_slot(ch, JAM)) and ch.inventory.count(JAM) == 2 and ch.vitals.cold_sick <= 600.0 * (1.0 - Items.cures(JAM)) + 0.1
		and ch.said.has("[the_illness_eases]"), "ill, it is eaten though full, and the cold passes sooner: %.0f s" % ch.vitals.cold_sick)
	ch.vitals.cold_sick = 0.0
	ch.vitals.satiety = 20.0
	_check(ch.eat(_slot(ch, JAM)) and ch.vitals.satiety > 20.0, "hungry, it is food")


## Berries in ice feed and quench, and cool a body too hot even when it wants neither; a body warm enough and full leaves them.
func _test_berry_ice() -> void:
	const TREAT := "tools:berry_ice"
	var ch := _fed(TREAT, 4)
	ch.vitals.satiety = Vitals.MAX
	ch.vitals.water = Vitals.MAX
	ch.vitals.warmth = Vitals.COMFORT
	_check(not ch.eat(_slot(ch, TREAT)) and ch.vitals.warmth == Vitals.COMFORT, "full and not hot, it is left")
	ch.vitals.warmth = Vitals.MAX
	_check(ch.eat(_slot(ch, TREAT)) and is_equal_approx(ch.vitals.warmth, Vitals.MAX - Items.chills(TREAT)) and ch.said.has("[the_heat_lets_go]"),
		"hot, it cools though full: %.1f" % ch.vitals.warmth)
	ch.vitals.warmth = Vitals.COMFORT
	ch.vitals.satiety = 20.0
	ch.vitals.water = 20.0
	_check(ch.eat(_slot(ch, TREAT)) and ch.vitals.satiety > 20.0 and ch.vitals.water > 20.0 and ch.vitals.warmth < Vitals.COMFORT,
		"hungry and thirsty, it feeds and quenches")
	_check("berries" in Crafting.get_recipe(TREAT).any and Items.get_item(BERRY).groups.has("berries"), "it is made of any berries")


## The soapstone stove: full it burns longer than any other hearth without coal of its own; while it burns its stone takes
## the heat in, and the fire out it warms on, less and less, for its `fire.keeps_heat` at most; that is saved with it.
func _test_stove() -> void:
	var rec := Items.get_item(STOVE)
	_check(rec.fire.most > Items.get_item("tools:brick_stove").fire.most and rec.fire.keeps_heat > 0.0 and Placed.STONE_TAKES >= 1.0,
		"it burns %.0f s full and warms %.0f s on" % [rec.fire.most, rec.fire.keeps_heat])
	var w := _flat(24)
	var camp := _placed(w)
	var brick := camp.put("tools:brick_stove", Vector3i(18, 1, 18), {"lit": true, "fuel": 100.0})
	var stove := camp.put(STOVE, Vector3i(8, 1, 8), {"lit": true, "fuel": 400.0})
	var at := camp.center(stove) + Vector3(0.0, 0.0, 1.0)
	_check(stove.warm == 0.0 and not brick.has("warm") and Placed.stone_warmth(brick) == 0.0, "set down it is cold, a stove of brick keeps nothing")
	var told := []
	camp.fuel_changed.connect(func(e: Dictionary) -> void: told.append(e))
	camp.step(100.0)
	_check(is_equal_approx(stove.warm, 100.0 * Placed.STONE_TAKES) and told.has(stove), "burning, its stone takes the heat in: %.0f s" % stove.warm)
	var lit := Warmth.fire_heat(camp, at)
	camp.put_out(stove)
	var out := Warmth.fire_heat(camp, at)
	_check(not stove.lit and out > 0.0 and out < lit and Warmth.fire_heat(camp, camp.center(brick)) == 0.0,
		"its fire out it warms on, less than burning (%.1f, %.1f), a brick one burnt down does not" % [lit, out])
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Placed.record(stove)))
	var other := _placed(_flat(24))
	other.from_list([saved])
	var back := other.at(stove.cell)
	_check(not back.is_empty() and not back.lit and absf(back.warm - stove.warm) <= 1.0, "that is saved with it: %s" % [saved])
	told.clear()
	camp.step(stove.warm * 0.5)
	var half := Warmth.fire_heat(camp, at)
	_check(half < out and half > 0.0 and told.has(stove), "it cools slowly, and the clients are told")
	camp.step(stove.warm + 1.0)
	_check(stove.warm == 0.0 and Warmth.fire_heat(camp, at) == 0.0, "till it is cold")
	camp.light(_with(Builder.new(), "resources:branch"), stove)
	stove.fuel = rec.fire.most
	stove.lit = true
	camp.step(rec.fire.keeps_heat)
	_check(is_equal_approx(stove.warm, rec.fire.keeps_heat) and Placed.stone_warmth(stove) == 1.0, "never more than its stone holds")


## The soapstone lamp warms a little beside it, less than a fire; a body in the cold cools slower by it; it is no fireside
## to rest by; empty it warms nothing, and only fat fills it.
func _test_lamp() -> void:
	for id: String in [LAMP, Items.burns_to(LAMP), "tools:ice_lantern", "tools:ice_lantern_empty"]:
		var item := Items.get_item(id)
		_check(VoxelProps.standing(item) == VoxelProps.of_item(item, true), "%s stands as it lies, not on its end like a torch" % id)
	var w := _of("core:grass", "biomes:tundra", 24)
	var camp := _placed(w)
	var cell := Vector3i(8, 3, 8)
	var at := (Vector3(cell) + Vector3(1.5, 0.0, 0.5)) * WorldData.CELL
	camp.put_light(LAMP, cell)
	var near := Warmth.lamp_heat(camp, at)
	_check(camp.heaters.size() == 1 and near > 2.0 and near < Warmth.FIRE_HEAT * 0.5 and Warmth.fire_heat(camp, at) == 0.0
		and Warmth.lamp_heat(camp, at + Vector3(Warmth.LAMP_REACH + 1.0, 0.0, 0.0)) == 0.0, "it warms %.1f degrees beside it, nothing far off" % near)
	var warm := {}
	for by: Placed in [camp, _placed(_flat(24))]:
		var ch := Survivor.new()
		ch.world = w
		ch.clock = Clock.new()
		ch.body = Body.new()
		ch.placed = by
		ch.at = at
		ch.vitals.warmth = 40.0
		_check(Gestures.make(ch, "sit", Time.get_ticks_msec() / 1000.0), "the body sits down")
		ch._warm(at, 0.01, 6.0)
		_check(not ch.vitals.fireside, "a lamp is no fireside")
		warm[by == camp] = ch.vitals.warmth
	_check(warm[true] > warm[false] and warm[true] < 40.0, "a body beside it cools slower in the tundra's spring: %s" % [warm])
	camp.step(Items.burns(LAMP) + 1.0)
	var empty := camp.light_at(cell)
	_check(empty.get("item", "") == Items.burns_to(LAMP) and camp.heaters.is_empty() and Warmth.lamp_heat(camp, at) == 0.0, "burnt down it stands cold")
	var who := Builder.new()
	who.placed = camp
	who.position = at
	who.inventory.add("resources:branch", 5)
	_check(Items.lamp_oil_in(who.inventory, empty.item) == "", "branches do not fill it")
	who.inventory.add("animals:fat", 1)
	_check(Items.lamp_oil_in(who.inventory, empty.item) == "animals:fat" and camp.refuel_light(who, empty) and camp.heaters.size() == 1
		and Warmth.lamp_heat(camp, at) == near, "fat does, and it warms again")

