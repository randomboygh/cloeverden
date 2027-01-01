extends "res://tests/unit/test_case.gd"
## What is laid into a station that works by itself (StationLoads): the raw thing turns into what is made of it where it
## lies, is taken back while it is not ready, and may be made into another thing.

const StationLoads := preload("res://src/shared/game/placed/station_loads.gd")
const SkillSet := preload("res://src/shared/game/player/skill_set.gd")

const Dice := preload("res://src/shared/game/dice.gd")

const CLAY := "resources:clay"
const BRICK := "materials:brick"


## One with skills, so what a level opens is closed to it.
class Skilled extends Who:
	var skills := SkillSet.new()
	var player_name := "Olga"
	var id := 7


func run() -> void:
	_test_bricks()
	_test_share()
	_test_forge()
	_test_odd_ones()
	_test_fuel()
	_test_turn()
	_test_taken_back()
	_test_beside()
	_test_groups()
	_test_done()
	_test_closed()
	_test_saved()
	_test_told()
	_test_parts()
	_test_deep_parts()


## A world with station `item` at its middle (burning, when it is a fire) and `who` standing by it: [placed, the station,
## the workshop].
func _by(item: String, who) -> Array:
	var placed := _placed(_flat(48))
	var e := placed.put(item, Vector3i(20, 1, 20), {"fuel": 3000.0} if Items.get_item(item).fire.here else {})
	who.position = Placed.center(e) + Vector3(0.0, 0.0, 1.0)
	return [placed, e, Workshop.new(who, placed, Rules.new())]


## Puts `n` of `id` into the bag of `who` and lays the stack into station `e`; how many of it went in.
func _lay(shop, e: Dictionary, id: String, n: int, to := -1) -> int:
	shop.who.inventory.add(id, n)
	# Not the word of a recipe learned.
	shop.who.said.clear()
	return StationLoads.lay(shop, e, shop.who.inventory, _at(shop.who.inventory, id), to)


func _at(inv, id: String) -> int:
	return inv.slots.find_custom(func(s) -> bool: return s != null and s[0] == id)


## Clay laid into a burning kiln lies there and turns into bricks where it lies, whoever is by, as juice in a barrel.
func _test_bricks() -> void:
	var who := Who.new()
	var by := _by("tools:kiln", who)
	var placed: Placed = by[0]
	var kiln: Dictionary = by[1]
	var shop: Workshop = by[2]
	var brick := Crafting.get_recipe("tools:brick")
	_check(StationLoads.takes(kiln) and not StationLoads.takes(placed.put("tools:chest", Vector3i(30, 1, 30)))
		and not StationLoads.takes(placed.put("tools:workbench", Vector3i(34, 1, 30))), "a kiln takes things in, a chest and a workbench do not")
	_check(StationLoads.picks(shop, kiln, CLAY)[0].makes == BRICK and StationLoads.picks(shop, kiln, "resources:stone").is_empty(),
		"clay makes bricks in a kiln, a stone nothing")
	_check(_lay(shop, kiln, CLAY, 20, 2) == 20 and who.inventory.count(CLAY) == 0 and kiln.items.slots[2][0] == CLAY and kiln.items.slots[2][1] == 20,
		"twenty clay go into the slot they are dropped on and lie there")
	_check(kiln.items.made_of(2) == [BRICK, 20] and kiln.items.count(CLAY) == 0 and kiln.items.count(BRICK) == 0
		and shop.stock().count(CLAY) == 0, "to be twenty bricks, and are counted as neither")
	var days := shop.alone_days(brick)
	who.position = Vector3(2.5, 1.0, 2.5) * WorldData.CELL
	placed.spoil(days * 0.5, true)
	_check(absf(kiln.items.brewing(2) - 0.5) < 0.05 and is_equal_approx(kiln.items.work_left(2), days * (1.0 - kiln.items.brewing(2))),
		"half its time on, with nobody by, the clay is half fired: %.2f" % kiln.items.brewing(2))
	placed.put_out(kiln)
	placed.spoil(days, false)
	_check(kiln.items.works.size() == 1, "a kiln gone cold fires nothing")
	kiln.lit = true
	placed.spoil(days * 0.6, false)
	_check(kiln.items.works.is_empty() and kiln.items.slots[2][0] == BRICK and kiln.items.slots[2][1] == 20
		and Inventory.worn_of(kiln.items.slots[2]) == 0, "lit again, twenty bricks lie where the clay lay")
	_check(kiln.items.move_all(who.inventory) == 20, "and are taken like any stack")


## Fewer things are done sooner, down to a quarter of a full slot's time; what is laid onto a work under way makes the
## whole as far as both together.
func _test_share() -> void:
	var who := Who.new()
	var by := _by("tools:kiln", who)
	var kiln: Dictionary = by[1]
	var shop: Workshop = by[2]
	var brick := Crafting.get_recipe("tools:brick")
	var full := shop.alone_days(brick)
	_check(is_equal_approx(StationLoads.days_of(shop, brick, 20), full) and is_equal_approx(StationLoads.days_of(shop, brick, 10), full * 0.5)
		and is_equal_approx(StationLoads.days_of(shop, brick, 1), full * 0.25), "half a slot takes half the time, one brick a quarter")
	_lay(shop, kiln, CLAY, 5)
	kiln.items.work(full * 0.25 * 0.6)
	_check(_lay(shop, kiln, CLAY, 10) == 10 and kiln.items.works.size() == 1 and kiln.items.slots[0][1] == 15
		and absf(kiln.items.brewing(0) - 0.2) < 0.02, "ten more clay on five that are 0.6 done make fifteen 0.2 done: %.2f" % kiln.items.brewing(0))
	_check(_lay(shop, kiln, CLAY, 20) == 20 and kiln.items.slots[0][1] == 20 and kiln.items.slots[1][1] == 15,
		"a slot takes a stack of bricks, what is over goes into the next: %s" % [kiln.items.slots])
	# No free slot: nothing more goes in, and the player is told.
	for i in 6:
		_lay(shop, kiln, CLAY, 20)
	who.said.clear()
	who.inventory.sort("kind")
	_check(kiln.items.slots.all(func(s) -> bool: return s[1] == 20) and StationLoads.lay(shop, kiln, who.inventory, _at(who.inventory, CLAY)) == 0
		and who.said.size() == 1, "a full kiln takes no more: %s" % [who.said])


## The forge takes the charcoal of the recipe itself, out of the bag or a chest near, and gives all back when the work is
## taken out unfinished.
func _test_forge() -> void:
	var who := Who.new()
	var by := _by("tools:forge", who)
	var placed: Placed = by[0]
	var forge: Dictionary = by[1]
	var shop: Workshop = by[2]
	var ore := "materials:copper_ore"
	var coal := "materials:charcoal"
	_check(_lay(shop, forge, ore, 20) == 0 and who.inventory.count(ore) == 20 and forge.items.works.is_empty() and who.said.size() == 1,
		"copper ore without charcoal stays in the bag: %s" % [who.said])
	who.inventory.add(coal, 4)
	var chest := placed.put("tools:chest", Vector3i(22, 1, 23))
	chest.items.add(coal, 20)
	_check(StationLoads.lay(shop, forge, who.inventory, _at(who.inventory, ore)) == 20 and forge.items.made_of(0) == ["materials:copper_bar", 10]
		and who.inventory.count(coal) == 0 and chest.items.count(coal) == 14, "twenty ore become ten bars, the charcoal comes from the bag, then the chest")
	# Over its own stack: as much ore as a stack of bars takes.
	_check(_lay(shop, forge, ore, 20) == 20 and forge.items.slots[0][1] == 40 and forge.items.made_of(0) == ["materials:copper_bar", 20],
		"a slot takes the ore of a whole stack of bars")
	forge.items.work(0.01)
	var had: int = who.inventory.slots.count(null)
	_check(StationLoads.take_back(shop, forge.items, 0, who.inventory) == 40 and who.inventory.count(ore) == 40 and who.inventory.count(coal) == 20
		and forge.items.slots[0] == null and forge.items.works.is_empty() and who.inventory.slots.count(null) == had - 3,
		"taken back unfinished, all the ore and the charcoal are in the bag")
	# No room for all: nothing is taken.
	StationLoads.lay(shop, forge, who.inventory, _at(who.inventory, ore))
	while who.inventory.slots.has(null):
		who.inventory.slots[who.inventory.slots.find(null)] = ["resources:stone", 20]
	who.said.clear()
	_check(StationLoads.take_back(shop, forge.items, 0, who.inventory) == 0 and forge.items.works.size() == 1 and who.said.size() == 1,
		"with no room in the bag it stays in the forge: %s" % [who.said])
	# Bellows make it go faster.
	placed.put("tools:bellows", Vector3i(22, 1, 20))
	placed.spoil(shop.left_days(Crafting.get_recipe("tools:copper_bar"), forge, 10) * 0.5, false)
	_check(absf(forge.items.brewing(0) - 0.5) < 0.06, "with bellows half the shorter time is half the work: %.2f" % forge.items.brewing(0))


## Only whole times go in: the odd one stays; too little of one time is filled up from what is near.
func _test_odd_ones() -> void:
	var who := Who.new()
	var by := _by("tools:forge", who)
	var placed: Placed = by[0]
	var forge: Dictionary = by[1]
	var shop: Workshop = by[2]
	var ore := "materials:copper_ore"
	who.inventory.add("materials:charcoal", 10)
	_check(_lay(shop, forge, ore, 7) == 6 and who.inventory.count(ore) == 1 and forge.items.made_of(0) == ["materials:copper_bar", 3], "seven ore: three bars, one ore stays")
	who.said.clear()
	_check(StationLoads.lay(shop, forge, who.inventory, _at(who.inventory, ore)) == 0 and who.inventory.count(ore) == 1 and who.said.size() == 1,
		"one ore alone makes nothing: %s" % [who.said])
	placed.put("tools:chest", Vector3i(22, 1, 23)).items.add(ore, 1)
	_check(StationLoads.lay(shop, forge, who.inventory, _at(who.inventory, ore)) == 1 and forge.items.made_of(0) == ["materials:copper_bar", 4],
		"with another in a chest near it does")


## What nothing is made of but the fire burns goes on the fire, and lights a cold one; what the station neither makes
## anything of nor burns stays.
func _test_fuel() -> void:
	var who := Who.new()
	var by := _by("tools:forge", who)
	var forge: Dictionary = by[1]
	var shop: Workshop = by[2]
	var coal := "materials:charcoal"
	forge.lit = false
	forge.fuel = 0.0
	var room := floori(float(Items.get_item("tools:forge").fire.most) / Items.fuel_time(coal))
	_check(_lay(shop, forge, coal, 20) == mini(20, room) and forge.lit and is_equal_approx(forge.fuel, mini(20, room) * Items.fuel_time(coal))
		and forge.items.works.is_empty(), "charcoal dropped into a cold forge lights and feeds it: %.0f s" % forge.fuel)
	who.said.clear()
	_check(_lay(shop, forge, "resources:branch", 1) == 0 and who.inventory.count("resources:branch") == 1 and who.said.size() == 1,
		"a branch does not go into a forge: %s" % [who.said])
	var kiln: Dictionary = by[0].put("tools:kiln", Vector3i(20, 1, 24), {"fuel": 100.0})
	_check(StationLoads.lay(shop, kiln, who.inventory, _at(who.inventory, "resources:branch")) == 1 and kiln.fuel > 100.0, "but burns in a kiln")
	_check(_lay(shop, kiln, "resources:log", 4) == 4 and kiln.items.made_of(0) == [coal, 8], "a log, which burns too, becomes charcoal there")
	# Cold, a kiln is laid full too: the work waits for its fire.
	kiln.lit = false
	_check(_lay(shop, kiln, CLAY, 5) == 5 and kiln.items.works.size() == 2, "a cold kiln takes clay in")


## One thing makes several: the station makes what it made last, a touch turns what lies there into another, and what was
## near for the old and not needed for the new comes back.
func _test_turn() -> void:
	var who := Who.new()
	var by := _by("tools:kiln", who)
	var kiln: Dictionary = by[1]
	var shop: Workshop = by[2]
	var raw := "tools:raw_pot"
	var made: Array = StationLoads.picks(shop, kiln, raw).map(func(r: Dictionary) -> String: return r.makes)
	_check(made.size() >= 3 and made[0] == "tools:pot", "a raw pot makes a pot first, then other things: %s" % [made])
	_lay(shop, kiln, raw, 5)
	var cups: Dictionary = StationLoads.picks(shop, kiln, raw).filter(func(r: Dictionary) -> bool: return r.makes.ends_with("table_cups"))[0]
	kiln.items.work(shop.alone_days(Crafting.get_recipe("tools:pot")) * 0.25)
	var done: float = kiln.items.brewing(0)
	var had: float = kiln.items.work_left(0)
	_check(StationLoads.turn(shop, kiln, 0, cups) and kiln.items.made_of(0)[0] == cups.makes and kiln.items.slots[0][0] == raw,
		"raw pots under way are turned into cups: %s" % [kiln.items.made_of(0)])
	_check(kiln.items.slots[0][1] == shop.times_a_slot(cups) and who.inventory.count(raw) == 5 - shop.times_a_slot(cups),
		"as many as a stack of cups takes, the rest is back in the bag")
	_check(kiln.items.brewing(0) > 0.0 and done > 0.0 and had > 0.0, "the days it has had count on")
	who.inventory.slots.fill(null)
	_check(_lay(shop, kiln, raw, 2) == 2 and kiln.items.made_of(1) == [cups.makes, 2], "the next raw pots become cups by themselves")
	# What another product takes besides comes from the bag, and goes back when it is turned away from.
	who.inventory.add("plants:honey", 4)
	_lay(shop, kiln, "plants:flour", 6)
	var k: int = kiln.items.works.keys()[-1]
	var plain: String = kiln.items.made_of(k)[0]
	var others: Array = StationLoads.picks(shop, kiln, "plants:flour").filter(func(r: Dictionary) -> bool: return r.needs.has("plants:honey"))
	_check(not others.is_empty() and StationLoads.turn(shop, kiln, k, others[0]) and kiln.items.works[k].with.size() == 1
		and who.inventory.count("plants:honey") < 4, "flour is turned into gingerbread with the honey of the bag: %s" % [kiln.items.works[k]])
	_check(StationLoads.turn(shop, kiln, k, StationLoads.picks(shop, kiln, "plants:flour").filter(func(r: Dictionary) -> bool: return r.makes == plain)[0])
		and who.inventory.count("plants:honey") == 4, "and back into bread, the honey into the bag again")
	# Tar asks for a pot in the bag.
	_lay(shop, kiln, "resources:log", 4)
	k = kiln.items.works.keys()[-1]
	var tar: Dictionary = Crafting.made_at("tools:kiln").filter(func(r: Dictionary) -> bool: return r.tools.has("pot"))[0]
	who.said.clear()
	_check(not StationLoads.turn(shop, kiln, k, tar) and kiln.items.made_of(k)[0] == "materials:charcoal" and who.said.size() == 1,
		"without a pot logs stay charcoal: %s" % [who.said])
	who.inventory.add("tools:pot", 1)
	_check(StationLoads.turn(shop, kiln, k, tar) and kiln.items.made_of(k)[0] == tar.makes, "with one they become tar")


## Taken back into a slot of the bag's own choosing the raw thing leaves room for what went in with it: nothing is lost, and
## with no room for all of it nothing comes back.
func _test_taken_back() -> void:
	var who := Who.new()
	var by := _by("tools:forge", who)
	var forge: Dictionary = by[1]
	var shop: Workshop = by[2]
	var ore := "materials:copper_ore"
	var coal := "materials:charcoal"
	var inv = who.inventory
	inv.add(coal, 20)
	_lay(shop, forge, ore, 8)
	var burns := 20 - int(inv.count(coal))
	for i in inv.slots.size():
		inv.slots[i] = ["resources:stone", 1]
	inv.slots[0] = [ore, 1]
	_check(burns > 0 and StationLoads.take_back(shop, forge.items, 0, inv, 3) == 0 and inv.count(ore) == 1 and forge.items.works.has(0),
		"with no slot for the charcoal the ore stays in the forge: %s" % [who.said])
	inv.slots[3] = null
	_check(StationLoads.take_back(shop, forge.items, 0, inv, 3) == 8 and inv.slots[0] == [ore, 9] and inv.slots[3] == [coal, burns] and forge.items.is_empty(),
		"the one slot free is the charcoal's, the ore joins its like: %s, %s" % [inv.slots[0], inv.slots[3]])
	inv.slots[3] = null
	inv.slots[4] = null
	inv.slots[0] = ["resources:stone", 1]
	inv.slots[5] = [coal, 20]
	_check(_lay(shop, forge, ore, 8) == 8 and StationLoads.take_back(shop, forge.items, 0, inv, 4) == 8 and inv.slots[4] == [ore, 8] and inv.count(coal) == 20,
		"with room for both it lies in the slot asked for: %s" % [inv.slots[4]])


## What goes in only beside another thing goes in with that thing out of the bag.
func _test_beside() -> void:
	var who := Who.new()
	var by := _by("tools:forge", who)
	var forge: Dictionary = by[1]
	var shop: Workshop = by[2]
	var tin := "materials:tin_bar"
	_check(_lay(shop, forge, tin, 1) == 0 and who.said.size() == 1, "tin alone makes nothing: %s" % [who.said])
	for id: String in ["materials:copper_bar", "materials:charcoal"]:
		who.inventory.add(id, 6)
	who.inventory.add("materials:crucible", 1)
	_check(StationLoads.lay(shop, forge, who.inventory, _at(who.inventory, tin)) == 1 and forge.items.slots[0][0] == "materials:copper_bar"
		and forge.items.made_of(0) == ["materials:bronze_bar", 3], "tin dropped into a forge goes in with the copper of the bag, for bronze")
	_check(StationLoads.fits(shop, forge, tin) and StationLoads.fits(shop, forge, "materials:charcoal") and not StationLoads.fits(shop, forge, CLAY),
		"the window knows tin and charcoal fit a forge and clay does not")


## A recipe of any of a group: what is laid in is what lies in the slot, the rest of one time may be of another kind.
func _test_groups() -> void:
	var who := Who.new()
	var by := _by("tools:drying_rack", who)
	var rack: Dictionary = by[1]
	var shop: Workshop = by[2]
	var berries: PackedStringArray = Items.in_group("berries")
	who.inventory.add(berries[1], 10)
	_check(_lay(shop, rack, berries[0], 7) == 6 and rack.items.slots[0][0] == berries[0] and rack.items.slots[0][1] == 6
		and who.inventory.count(berries[1]) == 10, "seven berries of a kind: six are hung up, those of the slot, not the kind there is most of")
	var k := _at(who.inventory, berries[0])
	_check(StationLoads.lay(shop, rack, who.inventory, k) == 1 and rack.items.slots[0][1] == 7 and rack.items.works[0].with.size() == 1
		and who.inventory.count(berries[1]) == 8, "one left is filled up with two of another kind: %s" % [rack.items.works[0]])


## Done: what is made lies in the slot, by-products beside it, what finds no slot is spilt; the maker is owed the points.
func _test_done() -> void:
	var who := Skilled.new()
	var by := _by("tools:kiln", who)
	var placed: Placed = by[0]
	var kiln: Dictionary = by[1]
	var shop: Workshop = by[2]
	kiln.items.lay_work(0, Inventory.stack("resources:log", 10), {"days": 1.0, "recipe": "tools:charcoal", "times": 10,
		"gives": [["materials:charcoal", 4, 1.0], [CLAY, 1, 0.5]], "with": [], "was": 0, "q": 70, "text": "", "by": 7})
	for i in range(1, 6):
		kiln.items.slots[i] = [BRICK, 1]
	Dice.reseed(5)
	var told := []
	placed.worked.connect(func(e: Dictionary) -> void: told.append(e))
	placed.spoil(1.0, false)
	var spilt: Array = kiln.items.slots
	_check(kiln.items.slots[0][0] == "materials:charcoal" and kiln.items.slots[0][1] == 20 and Inventory.quality(kiln.items.slots[0]) == 70,
		"a stack of what is made lies where the work was: %s" % [spilt])
	var lying := {}
	for key: Vector2i in placed.world.drops:
		for d: Array in placed.world.drops[key]:
			lying[d[0]] = int(lying.get(d[0], 0)) + 1
	_check(lying.has("materials:charcoal") and lying.has(CLAY), "what finds no slot lies on the ground beside the kiln: %s" % [lying])
	_check(told == [kiln] and kiln.items.finished == [[7, "tools:charcoal", 10]], "the maker is owed ten times: %s" % [kiln.items.finished])
	who.skills.points.clear()
	StationLoads.reward(shop, "tools:charcoal", 10)
	_check(not who.skills.points.is_empty() and who.said.size() == 1, "and gets the points and a word: %s, %s" % [who.skills.points, who.said])


## What a level keeps closed is not made, and the player is told which skill it asks for.
func _test_closed() -> void:
	var who := Skilled.new()
	var by := _by("tools:kiln", who)
	var kiln: Dictionary = by[1]
	var shop: Workshop = by[2]
	_check(_lay(shop, kiln, CLAY, 4) == 0 and who.inventory.count(CLAY) == 4 and who.said.size() == 1, "clay is not fired without the skill: %s" % [who.said])


## A work is the same after a save, one of a save from before lies there as it did (what it makes, with its days alone).
func _test_saved() -> void:
	var who := Skilled.new()
	who.skills = null
	var by := _by("tools:forge", who)
	var forge: Dictionary = by[1]
	var shop: Workshop = by[2]
	who.inventory.add("materials:charcoal", 20)
	_lay(shop, forge, "materials:copper_ore", 20)
	forge.items.work(0.02)
	forge.items.finished.append([7, "tools:copper_bar", 3])
	forge.items.last_made["tools:raw_pot"] = "tools:pot"
	var saved: Dictionary = JSON.parse_string(JSON.stringify(forge.items.to_dict()))
	var back := Inventory.new(6)
	back.from_dict(saved)
	_check(back.to_dict() == forge.items.to_dict() and back.brewing(0) == forge.items.brewing(0) and back.made_of(0) == ["materials:copper_bar", 10]
		and back.works[0].by == 7, "a work comes back as it was: %s" % [back.to_dict()])
	back.from_dict(Inventory.nameless(forge.items.to_dict()))
	_check(back.works[0].by == -1 and back.works[0].text == "" and back.finished.is_empty() and back.made_of(0) == ["materials:copper_bar", 10]
		and forge.items.works[0].by == 7, "the players near it are told what is made, not whose it is: %s" % [back.to_dict()])
	var old := Inventory.new(6)
	old.from_dict({"slots": [["materials:copper_bar", 20, 5000], null, null, null, null, null], "works": [[0, 0.5]]})
	_check(old.made_of(0) == ["materials:copper_bar", 20] and is_equal_approx(old.work_left(0), 0.25) and old.work_stacks(0).is_empty(), "an old work holds what it makes")
	old.work(0.26)
	_check(old.works.is_empty() and old.slots[0] == ["materials:copper_bar", 20] and old.finished.is_empty(), "and is done as it would have been")
	var junk := Inventory.new(6)
	junk.from_dict({"slots": [[CLAY, 5], [CLAY, 5], null, null, null, null], "works": [[0, 1.0, "x", INF, [], [], 0, 50, "", 0], [1, "a"], [9, 1.0], [2, 1.0], "x"],
		"finished": [[1, 2, 3], "x", [1, "tools:brick", 1e18]], "last_made": {"nothing:here": "x", CLAY: 5}})
	_check(junk.works.is_empty() and junk.finished.size() == 1 and junk.finished[0][2] == 1000 and junk.last_made.is_empty(),
		"nonsense in a save is left out: %s %s" % [junk.works, junk.finished])


## A station with no slot free, one's own work in it not full yet, takes more of the same. The game's copy of it is not told
## whose the works are and says the same (the craft tab), though the character there has their number too; another's
## work the server tells apart.
func _test_told() -> void:
	var who := Skilled.new()
	who.skills = null
	var by := _by("tools:kiln", who)
	var kiln: Dictionary = by[1]
	var shop: Workshop = by[2]
	var brick := Crafting.get_recipe("tools:brick")
	_lay(shop, kiln, CLAY, 5)
	for i in kiln.items.slots.size():
		if kiln.items.slots[i] == null:
			kiln.items.slots[i] = [BRICK, 1]
	_check(kiln.items.works.size() == 1 and kiln.items.works[0].by == 7 and StationLoads.has_room(shop, kiln, brick, CLAY),
		"a full kiln takes more clay to one's own")
	var told := Inventory.new(kiln.items.slots.size())
	told.from_dict(Inventory.nameless(kiln.items.to_dict()))
	_check(told.works[0].by == -1 and StationLoads.has_room(shop, {"item": kiln.item, "items": told}, brick, CLAY), "the game's copy of it does too")
	kiln.items.works[0].by = 8
	_check(not StationLoads.has_room(shop, kiln, brick, CLAY), "to another's clay it takes none")


## One by a burning kiln, a burning forge and a workbench who knows every recipe: [placed, the kiln, the forge, the workshop].
func _smithy(who) -> Array:
	var by := _by("tools:kiln", who)
	var placed: Placed = by[0]
	var forge := placed.put("tools:forge", Vector3i(23, 1, 20), {"fuel": 3000.0})
	placed.put("tools:workbench", Vector3i(20, 1, 23))
	who.position = Vector3(22.0, 1.0, 22.5) * WorldData.CELL
	for id: String in Items.IDS:
		by[2].knowledge.seen[id] = true
	by[2].knowledge.learn(false)
	return [placed, by[1], forge, by[2]]


## The parts of a thing that a station makes by itself (Workshop.start with PARTS_WITH, PARTS_ONLY; decision 273) are laid
## into it; the thing waits till they are ready there, and nothing is laid in twice.
func _test_parts() -> void:
	var who := Who.new()
	var smithy := _smithy(who)
	var placed: Placed = smithy[0]
	var forge: Dictionary = smithy[2]
	var shop: Workshop = smithy[3]
	var pick := Crafting.get_recipe("tools:copper_pickaxe")
	var bar := Crafting.get_recipe("tools:copper_bar")
	var bars: int = pick.needs[bar.makes]
	for id: String in pick.needs:
		if id != bar.makes:
			who.inventory.add(id, pick.needs[id] * 2)
	who.inventory.add("materials:copper_ore", bar.needs["materials:copper_ore"] * bars * 2)
	who.inventory.add("materials:charcoal", bars * 2)
	var chain := shop.parts_plan(pick)
	_check(chain.size() == bars + 1 and chain[0].id == bar.id and chain[-1].id == pick.id and not shop.parts_coming(chain),
		"a copper pickaxe is planned with its bars out of the forge: %s" % [chain.map(func(k: Dictionary) -> String: return k.id)])
	_check(shop.start(pick, 1) == 0, "asked for by itself, it lacks them")
	_check(shop.start(pick, 1, "", Workshop.PARTS_ONLY) == bars and shop.queue.jobs.is_empty() and shop.getting_ready() == {bar.makes: bars},
		"only its parts: the ore goes into the forge, nothing is queued: %s" % [shop.getting_ready()])
	_check(shop.parts_coming(shop.parts_plan(pick)) and shop.lacking_jobs({pick.makes: 1}).is_empty(), "its bars on their way, it is not asked for again")
	placed.spoil(1.0, false)
	_check(shop.why_not(pick) == "" and shop.lacking_jobs({pick.makes: 1}) == [[pick.id, 1]] and shop.start(pick, 1, "", Workshop.PARTS_WITH) == 1
		and shop.queue.jobs.size() == 1 and forge.items.count(bar.makes) == 0, "the bars ready, the pickaxe is made straight of what lies in the forge")
	placed.put_out(forge)
	shop.cancel_all()
	who.inventory.remove(bar.makes, who.inventory.count(bar.makes))
	_check(shop.parts_plan(pick).is_empty(), "no bars are planned out of a forge gone cold")


## Parts two stations deep are laid in one after another; beside a part made by hand, that one is queued at once.
func _test_deep_parts() -> void:
	var who := Who.new()
	var smithy := _smithy(who)
	var placed: Placed = smithy[0]
	var forge: Dictionary = smithy[2]
	var shop: Workshop = smithy[3]
	var bar := Crafting.get_recipe("tools:copper_bar")
	who.inventory.add("materials:copper_ore", 8)
	who.inventory.add("resources:log", 4)
	_check(shop.start(bar, 2, "", Workshop.PARTS_WITH) > 0 and shop.getting_ready().keys() == ["materials:charcoal"] and shop.queue.jobs.is_empty()
		and forge.items.works.is_empty(), "bars with no charcoal: the logs go into the kiln, the ore waits: %s" % [shop.getting_ready()])
	_check(shop.lacking_jobs({bar.makes: 2}).is_empty(), "asked for again, nothing more is laid in")
	placed.spoil(1.0, false)
	_check(shop.lacking_jobs({bar.makes: 2}) == [[bar.id, 2]] and shop.start(bar, 2, "", Workshop.PARTS_WITH) == 2 and shop.getting_ready() == {bar.makes: 2},
		"the charcoal burnt, the ore is laid in with it: %s" % [shop.getting_ready()])
	var window := Crafting.get_recipe("tools:window")
	who.inventory.add("resources:sand", 20)
	who.inventory.add("materials:charcoal", 10)
	who.inventory.add("resources:log", 8)
	who.inventory.add("tools:stone_axe", 1)
	var n := shop.start(window, 1, "", Workshop.PARTS_WITH)
	var queued := shop.queue.jobs.map(func(j: Dictionary) -> String: return Crafting.get_recipe(j.recipe).makes)
	_check(n > 0 and shop.getting_ready().get("materials:glass", 0) == int(window.needs["materials:glass"]) and queued == ["materials:planks"],
		"a window's glass is laid into the forge, its plank queued, the window waits for both: %s, %s" % [shop.getting_ready(), queued])
	_check(shop.lacking_jobs({window.makes: 1}).is_empty() and shop.parts_coming(shop.parts_plan(window)), "and is not asked for before they are there")
	placed.spoil(1.0, false)
	for i in 40:
		shop.update(1.0)
	_check(shop.start(window, 1, "", Workshop.PARTS_WITH) == 1 and shop.queue.jobs.size() == 1 and shop.queue.jobs[0].recipe == window.id,
		"then it is made: %s" % [who.said.slice(-2)])
