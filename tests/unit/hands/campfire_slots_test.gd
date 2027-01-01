extends "res://tests/unit/test_case.gd"
## What is laid on a campfire and into a fireplace (StationLoads at a quick station, Items.quick): it is roasted or boiled
## by itself while the fire burns, in seconds of play near a player; the water of a stew goes into the pot and its flask
## back into the bag at once.

const StationLoads := preload("res://src/shared/game/placed/station_loads.gd")
const Skills := preload("res://src/shared/content/skills.gd")
const SkillSet := preload("res://src/shared/game/player/skill_set.gd")

const FIRE := "core:campfire"
const HEARTH := "tools:fireplace"
const MEAT := "animals:raw_meat"
const ROAST := "animals:roasted_meat"
const STEW := "animals:meat_stew"
const BRANCH := "resources:branch"
const FULL := "tools:waterskin_full"
const EMPTY := "tools:waterskin"
const SEA := "tools:waterskin_sea"
const POT := "tools:pot"
const TURNIP := "plants:turnip"
const CARROT := "plants:carrot"
const ONION := "plants:onion"


func run() -> void:
	_test_slots()
	_test_roast()
	_test_seconds()
	_test_group()
	_test_stew()
	_test_water_alone()
	_test_turn()
	_test_sea()
	_test_fuel()
	_test_out()
	_test_taken_up()
	_test_old_fire()
	_test_old_queue()
	_test_saved()


## A world with fire `item` burning at its middle and `who` standing by it: [placed, the fire, the workshop].
func _by(item: String, who) -> Array:
	var placed := _placed(_flat(48))
	var e := placed.put(item, Vector3i(20, 1, 20), {"fuel": 2000.0})
	who.position = Placed.center(e) + Vector3(0.0, 0.0, 1.0)
	return [placed, e, Workshop.new(who, placed, Rules.new())]


func _bag(who, things: Array) -> void:
	for t: Array in things:
		who.inventory.add(t[0], t[1])


func _at(inv, id: String) -> int:
	return inv.slots.find_custom(func(s) -> bool: return s != null and s[0] == id)


## Lays the stack of `id` in the bag on fire `e`; how many of it went in.
func _lay(shop, e: Dictionary, id: String) -> int:
	shop.who.said.clear()
	return StationLoads.lay(shop, e, shop.who.inventory, _at(shop.who.inventory, id))


## The game days of `seconds` of play at the clock's usual pace.
func _days(seconds: float) -> float:
	return seconds * 0.1 / Clock.DAY_LENGTH


func _test_slots() -> void:
	var placed := _placed(_flat(48))
	var fire := placed.put(FIRE, Vector3i(20, 1, 20), {"fuel": 100.0})
	var hearth := placed.put(HEARTH, Vector3i(30, 1, 20), {"fuel": 100.0})
	_check(fire.items.slots.size() == 3 and hearth.items.slots.size() == 5, "a campfire has three slots, a fireplace five")
	_check(StationLoads.takes(fire) and StationLoads.takes(hearth) and Items.quick(FIRE) and Items.quick(HEARTH) and not Items.quick("tools:kiln")
		and not Items.quick("tools:drying_rack"), "both work by themselves and quickly, a kiln and a drying rack by the hour")
	_check(placed.chest_items == null and not Items.is_chest(FIRE) and not Items.is_chest(HEARTH), "neither is a chest")
	var bad := Array(Crafting.RECIPES).filter(func(r: Dictionary) -> bool: return r.main != "" and not r.any.has(r.main))
	_check(bad.is_empty(), "`main` names a group of `any`: %s" % [bad.map(func(r: Dictionary) -> String: return r.id)])


## Meat laid on the fire is roasted by itself, each piece on a branch, and lies there done.
func _test_roast() -> void:
	var who := Who.new()
	var by := _by(FIRE, who)
	var placed: Placed = by[0]
	var fire: Dictionary = by[1]
	var shop: Workshop = by[2]
	var roast := Crafting.get_recipe("animals:roasted_meat")
	_bag(who, [[MEAT, 5]])
	_check(_lay(shop, fire, MEAT) == 0 and who.inventory.count(MEAT) == 5 and who.said.size() == 1, "no roast without a branch: %s" % [who.said])
	_bag(who, [[BRANCH, 6]])
	_check(_lay(shop, fire, MEAT) == 5 and who.inventory.count(BRANCH) == 1 and fire.items.made_of(0) == [ROAST, 5],
		"five pieces go on, each on its branch")
	var secs := StationLoads.days_of(shop, roast, 5) / _days(1.0)
	_check(is_equal_approx(secs, 20.0) and is_equal_approx(StationLoads.days_of(shop, roast, 1) / _days(1.0), 20.0)
		and is_equal_approx(StationLoads.days_of(shop, roast, 20) / _days(1.0), 80.0), "five are done in twenty seconds, a full slot in eighty: %.1f" % secs)
	for k in 10:
		placed.step_quick(_days(1.0), 1.0, [who])
	_check(absf(fire.items.brewing(0) - 0.5) < 0.06, "after ten seconds they are half done: %.2f" % fire.items.brewing(0))
	for k in 11:
		placed.step_quick(_days(1.0), 1.0, [who])
	_check(fire.items.works.is_empty() and fire.items.slots[0][0] == ROAST and fire.items.count(ROAST) >= 5, "after twenty they lie there roasted")


## The seconds a quick station has had near a player are not had again when the chests' turn comes; with nobody near it
## gets on at that turn alone.
func _test_seconds() -> void:
	var who := Who.new()
	var by := _by(FIRE, who)
	var placed: Placed = by[0]
	var fire: Dictionary = by[1]
	var shop: Workshop = by[2]
	_bag(who, [[MEAT, 20], [BRANCH, 20]])
	# An empty fire has its seconds too: what is laid on it later had none of them.
	for k in 30:
		placed.step_quick(_days(1.0), 1.0, [who])
	_lay(shop, fire, MEAT)
	placed.step_spoil(_days(30.0), false, 30.0, [who])
	_check(fire.items.brewing(0) < 0.03, "meat just laid on has not been there the half minute before: %.2f" % fire.items.brewing(0))
	for k in 20:
		placed.step_quick(_days(1.0), 1.0, [who])
	placed.step_spoil(_days(20.0), false, 20.0, [who])
	_check(absf(fire.items.brewing(0) - 0.25) < 0.04, "twenty seconds of eighty are a quarter, once: %.2f" % fire.items.brewing(0))
	who.position = Vector3(2.5, 1.0, 2.5) * WorldData.CELL
	var far := Who.new()
	far.position = Vector3(500.0, 1.0, 500.0)
	for k in 20:
		placed.step_quick(_days(1.0), 1.0, [far])
	_check(absf(fire.items.brewing(0) - 0.25) < 0.04, "nobody near: not each second")
	placed.spoil(_days(20.0), false)
	_check(absf(fire.items.brewing(0) - 0.5) < 0.05, "but at the chests' turn: %.2f" % fire.items.brewing(0))


## A fish of any kind is what a roasted fish is made of, not the branch it is roasted on (a recipe's `main`).
func _test_group() -> void:
	var who := Who.new()
	var by := _by(FIRE, who)
	var fire: Dictionary = by[1]
	var shop: Workshop = by[2]
	_bag(who, [["animals:perch", 2], [BRANCH, 2]])
	_check(_lay(shop, fire, "animals:perch") == 2 and fire.items.slots[0][0] == "animals:perch" and fire.items.made_of(0) == ["animals:roasted_fish", 2],
		"perch become roasted fish")
	_bag(who, [["plants:mushroom", 4]])
	_check(_lay(shop, fire, "plants:mushroom") == 4 and fire.items.made_of(1)[0] == "plants:fried_mushrooms", "mushrooms are fried")


## Water goes into every stew and is none of them: laid on alone it is told so, not what the first recipe lacks (three eggs),
## for a beginner, to whom only that one is open, as for a cook.
func _test_water_alone() -> void:
	for item: String in [FIRE, HEARTH]:
		for points: float in [0.0, 1.0e6]:
			var who := Who.new()
			var by := _by(item, who)
			by[2].knowledge.skills = SkillSet.new()
			by[2].knowledge.skills.from_dict({"points": {Skills.of_role("cook").id: points}})
			_bag(who, [[FULL, 1], [POT, 1]])
			_check(_lay(by[2], by[1], FULL) == 0 and who.inventory.count(FULL) == 1 and who.said.size() == 1
				and str(who.said[0])== Lang.f("[goes_in_beside_another]", [Lang.t(Items.title(FULL))]), "water alone at %s, %d points: %s" % [item, points, who.said])


## A stew: the meat is laid on, the roots and the water come out of the bag; the empty flask is back at once and what lies
## at the fire taken back is without the water.
func _test_stew() -> void:
	var who := Who.new()
	var by := _by(FIRE, who)
	var placed: Placed = by[0]
	var fire: Dictionary = by[1]
	var shop: Workshop = by[2]
	var stew := Crafting.get_recipe(STEW)
	_bag(who, [[MEAT, 4], [TURNIP, 2], [CARROT, 2], [FULL, 2], [POT, 1]])
	_check(StationLoads.poured(stew) == {FULL: 1} and StationLoads.poured(Crafting.get_recipe("animals:roasted_meat")).is_empty(),
		"a stew takes the water of a flask")
	_check(_lay(shop, fire, MEAT) == 4 and fire.items.made_of(0) == [STEW, 4], "with no branch the meat becomes a stew: %s" % [fire.items.made_of(0)])
	_check(who.inventory.count(FULL) == 0 and who.inventory.count(EMPTY) == 2 and who.inventory.count(POT) == 1, "both flasks are back, empty, the pot stays in the bag: %s" % [who.inventory.slots.filter(func(x) -> bool: return x != null)])
	_check(fire.items.work_stacks(0).map(func(s: Array) -> Array: return [s[0], s[1]]) == [[MEAT, 4], [TURNIP, 2], [CARROT, 2]],
		"food alone lies there: %s" % [fire.items.work_stacks(0)])
	StationLoads.take_back(shop, fire.items, 0, who.inventory)
	_check(who.inventory.count(MEAT) == 4 and who.inventory.count(TURNIP) == 2 and who.inventory.count(CARROT) == 2 and who.inventory.count(FULL) == 0
		and who.inventory.count(EMPTY) == 2, "taken back, the water is gone, nothing else")
	who.inventory.remove(EMPTY, 2)
	_bag(who, [[FULL, 1]])
	_check(_lay(shop, fire, MEAT) == 2 and who.inventory.count(MEAT) == 2 and who.inventory.count(EMPTY) == 1, "with one flask one stew, the rest of the meat stays")
	placed.spoil(1.0, false)
	_check(fire.items.count(STEW) >= 2 and fire.items.count(EMPTY) == 0 and who.inventory.count(EMPTY) == 1, "the stew lies there done, no flask beside it: %s" % [fire.items.slots])


## Another dish of the same meat: the roots come back, the water in the pot serves the next stew.
func _test_turn() -> void:
	var who := Who.new()
	var by := _by(FIRE, who)
	var fire: Dictionary = by[1]
	var shop: Workshop = by[2]
	_bag(who, [[MEAT, 2], [TURNIP, 1], [CARROT, 1], [ONION, 1], [FULL, 1], [POT, 1], [BRANCH, 2]])
	_check(_lay(shop, fire, MEAT) == 2 and fire.items.made_of(0) == [ROAST, 2], "a roast is the plainest")
	_check(StationLoads.turn(shop, fire, 0, Crafting.get_recipe(STEW)) and fire.items.made_of(0) == [STEW, 2] and who.inventory.count(BRANCH) == 2
		and who.inventory.count(FULL) == 0 and who.inventory.count(EMPTY) == 1 and who.inventory.count(TURNIP) == 0, "made a stew: the branches are back, the flask empty")
	_check(StationLoads.turn(shop, fire, 0, Crafting.get_recipe("animals:meat_stew_from_onion")) and fire.items.works[0].recipe == "animals:meat_stew_from_onion"
		and who.inventory.count(EMPTY) == 1 and who.inventory.count(FULL) == 0 and who.inventory.count(TURNIP) == 1 and who.inventory.count(ONION) == 0,
		"of onions in the same water: no flask more, none less")
	_check(StationLoads.turn(shop, fire, 0, Crafting.get_recipe("animals:roasted_meat")) and fire.items.made_of(0) == [ROAST, 2]
		and who.inventory.count(EMPTY) == 1 and who.inventory.count(FULL) == 0 and who.inventory.count(ONION) == 1 and who.inventory.count(BRANCH) == 0,
		"and a roast again: the water is poured away")
	_check(StationLoads.picks(shop, fire, MEAT)[0].makes != STEW, "with no water left meat is a roast first: %s" % [StationLoads.picks(shop, fire, MEAT)[0].id])


## Sea water on the fire is fresh with half of it boiled off, a tenth in a pot; snow fills an empty flask.
func _test_sea() -> void:
	var who := Who.new()
	var by := _by(FIRE, who)
	var placed: Placed = by[0]
	var fire: Dictionary = by[1]
	var shop: Workshop = by[2]
	var full := Items.holds(FULL)
	_bag(who, [[SEA, 1]])
	_check(_lay(shop, fire, SEA) == 1 and fire.items.made_of(0) == [FULL, 1], "a flask of sea water goes on")
	placed.spoil(1.0, false)
	_check(fire.items.slots[0][0] == FULL and Inventory.water_left(fire.items.slots[0]) == roundi(full * 0.5), "half of it is left, fresh: %s" % [fire.items.slots[0]])
	_bag(who, [[SEA, 1], [POT, 1]])
	_lay(shop, fire, SEA)
	_check(fire.items.works[1].recipe == "tools:waterskin_full_from_pot", "with a pot at hand it is boiled in the pot")
	placed.spoil(1.0, false)
	_check(fire.items.slots[1][0] == FULL and Inventory.water_left(fire.items.slots[1]) == roundi(full * 0.9), "and nine tenths are left: %s" % [fire.items.slots[1]])
	fire.items.take_all()
	_bag(who, [["resources:snow", 6], [EMPTY, 1]])
	_check(_lay(shop, fire, "resources:snow") == 6 and who.inventory.count(EMPTY) == 0 and fire.items.made_of(0) == [FULL, 1], "snow goes on with an empty flask")
	placed.spoil(1.0, false)
	_check(Inventory.water_left(fire.items.slots[0]) == full, "which it fills: %s" % [fire.items.slots[0]])


## What burns goes on the fire: a branch, with raw meat in the bag too; charcoal unless a dye can be boiled of it now.
func _test_fuel() -> void:
	var who := Who.new()
	var by := _by(FIRE, who)
	var fire: Dictionary = by[1]
	var shop: Workshop = by[2]
	fire.fuel = 100.0
	_bag(who, [[BRANCH, 3], [MEAT, 3]])
	_check(_lay(shop, fire, BRANCH) == 3 and fire.fuel > 100.0 and fire.items.works.is_empty(), "branches feed the fire")
	_bag(who, [["materials:charcoal", 3]])
	fire.fuel = 100.0
	_check(_lay(shop, fire, "materials:charcoal") > 0 and fire.fuel > 100.0 and fire.items.works.is_empty(), "so does charcoal with no water by for a black dye")


## A fire put out cooks nothing; destroyed, it leaves what lay on it beside.
func _test_out() -> void:
	var who := Who.new()
	var by := _by(FIRE, who)
	var placed: Placed = by[0]
	var fire: Dictionary = by[1]
	var shop: Workshop = by[2]
	_bag(who, [[MEAT, 5], [BRANCH, 5]])
	_lay(shop, fire, MEAT)
	placed.put_out(fire)
	for k in 30:
		placed.step_quick(_days(1.0), 1.0, [who])
	_check(fire.items.brewing(0) == 0.0, "a fire that is out roasts nothing")
	var world: WorldData = placed.world
	_check(placed.destroy(fire) and placed.things.is_empty(), "it is taken apart")
	var lie := _lying(world)
	_check(lie.has(MEAT) and lie.has(BRANCH), "and the meat and its branches lie beside: %s" % [lie])


## The items that lie on the ground of `world`.
func _lying(world: WorldData) -> Array:
	var out := []
	for key: Vector2i in world.drops:
		for d in world.drops[key]:
			if not out.has(d[0]):
				out.append(d[0])
	return out


## A fireplace put out goes into the bag empty: what cooked in it lies beside, unlike the things of a chest.
func _test_taken_up() -> void:
	var who := Who.new()
	var by := _by(HEARTH, who)
	var placed: Placed = by[0]
	var hearth: Dictionary = by[1]
	_bag(who, [[MEAT, 5], [BRANCH, 5]])
	_lay(by[2], hearth, MEAT)
	placed.put_out(hearth)
	var world: WorldData = placed.world
	_check(placed.take_up(who, hearth) and who.inventory.count(HEARTH) == 1, "a fireplace put out is taken up")
	var i := _at(who.inventory, HEARTH)
	_check(Inventory.held(who.inventory.slots[i]) == null, "with nothing in it")
	var lie := _lying(world)
	_check(lie.has(MEAT) and lie.has(BRANCH), "the meat and its branches lie where it stood: %s" % [lie])


## A campfire of a world saved before it had slots has them as it is read, burning on.
func _test_old_fire() -> void:
	var placed := _placed(_flat(48))
	placed.put(FIRE, Vector3i(20, 1, 20), {"fuel": 500.0})
	var list := placed.to_list()
	_check(list.size() == 1 and list[0].has("items"), "a campfire is saved with its slots")
	list[0].erase("items")
	var read := _placed(_flat(48))
	read.from_list(JSON.parse_string(JSON.stringify(list)))
	_check(read.things.size() == 1 and read.things[0].items != null and read.things[0].items.slots.size() == 3 and read.things[0].lit,
		"one saved without them is read with three: %s" % [read.things])


## A roast queued before a campfire had slots, its meat taken, is roasted as then: standing by the fire.
func _test_old_queue() -> void:
	var who := Who.new()
	var by := _by(FIRE, who)
	var fire: Dictionary = by[1]
	var shop: Workshop = by[2]
	_bag(who, [[MEAT, 2], [BRANCH, 2]])
	var roast := Crafting.get_recipe("animals:roasted_meat")
	_check(shop.queue.add(roast, who.inventory) and shop.queue.add(roast, who.inventory), "two roasts of an older save")
	for k in 30:
		shop.update(1.0)
	_check(shop.queue.jobs.is_empty() and who.inventory.count(ROAST) >= 2 and fire.items.is_empty(), "are done by the fire: %s" % [who.inventory.slots.filter(
		func(x) -> bool: return x != null)])


## A work at a fire is saved and read as it was, the water of a flask too.
func _test_saved() -> void:
	var who := Who.new()
	var by := _by(FIRE, who)
	var fire: Dictionary = by[1]
	var shop: Workshop = by[2]
	_bag(who, [[SEA, 1]])
	_lay(shop, fire, SEA)
	var read := Inventory.new(3)
	read.from_dict(JSON.parse_string(JSON.stringify(fire.items.to_dict())))
	_check(read.works[0].gives == fire.items.works[0].gives and read.works[0].gives[0].size() == 4, "the work is read as it was: %s" % [read.works[0].gives])
	read.work(10.0)
	_check(Inventory.water_left(read.slots[0]) == roundi(Items.holds(FULL) * 0.5), "and its flask is half full")
