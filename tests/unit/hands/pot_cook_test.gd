extends "res://tests/unit/test_case.gd"
## Cooking out of anything (Dishes, PotCook, decision 401): what a pot of whatever there is makes, what a bowl of it gives,
## and how it is cooked on the fire, kept, stacked and eaten.

const Dishes := preload("res://src/shared/content/dishes.gd")
const PotCook := preload("res://src/shared/game/placed/pot_cook.gd")
const StationLoads := preload("res://src/shared/game/placed/station_loads.gd")
const Character := preload("res://src/shared/game/player/character.gd")
const SkillSet := preload("res://src/shared/game/player/skill_set.gd")

const MEAT := "animals:raw_meat"
const CARROT := "plants:carrot"
const POTATO := "plants:potato"
const HONEY := "plants:honey"
const BERRY := "plants:raspberry"
const FULL := "tools:waterskin_full"
const EMPTY := "tools:waterskin"


class Skilled extends Who:
	var skills := SkillSet.new()
	var player_name := "Olga"
	var id := 7


func run() -> void:
	_test_dishes()
	_test_worth()
	_test_ids()
	_test_cook()
	_test_known()
	_test_closed()
	_test_eaten()
	_test_saved()


## A world with a burning campfire and `who` by it with a pot: [the fire, the workshop].
func _by(who) -> Array:
	var placed := _placed(_flat(48))
	var e := placed.put("core:campfire", Vector3i(20, 1, 20), {"fuel": 3000.0})
	who.position = Placed.center(e) + Vector3(0.0, 0.0, 1.0)
	who.inventory.add("tools:pot", 1)
	return [e, Workshop.new(who, placed, Rules.new())]


func _of(ids: Array) -> String:
	return Dishes.made_of(ids).get("id", "")


func _full(ids: Array) -> String:
	return _of(ids) + Dishes.OF + Dishes.text_of(ids)


func _test_dishes() -> void:
	_check(Dishes.check().is_empty(), "every product makes a dish and feeds: %s" % [Dishes.check()])
	var egg := "animals:egg"
	var made := [[[MEAT, POTATO], "tools:pot_roast"], [["animals:roach", CARROT], "tools:pot_fish"], [[MEAT, "animals:roach"], "tools:pot_mixed"],
		[["plants:grain", BERRY], "tools:pot_porridge"], [[BERRY, HONEY], "tools:pot_compote"], [["plants:mushroom", POTATO], "tools:pot_mushroom"],
		[["animals:milk"], "tools:pot_milk"], [[CARROT, egg], "tools:pot_vegetable"], [[egg], "tools:pot_egg"], [[MEAT, BERRY], "tools:pot_odd"],
		[[HONEY, CARROT, "plants:grain"], "tools:pot_odd"]]
	for m: Array in made:
		_check(_of(m[0]) == m[1], "%s make %s: %s" % [m[0], m[1], _of(m[0])])
	_check(_of([]) == "", "nothing makes nothing")
	for id: String in Dishes.PRODUCTS:
		_check(Items.sickens(id) < 0.5, "what poisons is no product: %s" % id)


func _test_worth() -> void:
	var worth := func(ids: Array) -> Dictionary: return Items.get_item(_full(ids))
	var plain: Dictionary = worth.call([POTATO, POTATO])
	var mixed: Dictionary = worth.call([POTATO, MEAT])
	_check(plain.food == 5.0 and mixed.food > plain.food and mixed.fortify > 0.0 and plain.fortify == 0.0, "meat feeds more and gives golden health: %s, %s" % [plain.food, mixed.food])
	_check(worth.call([MEAT, MEAT, MEAT, MEAT]).fortify == Dishes.FORTIFY_MOST, "but no more than so much")
	_check(worth.call([MEAT, HONEY]).food < worth.call([MEAT, POTATO]).food, "sweet meat feeds poorly")
	_check(worth.call([BERRY, HONEY]).drink > plain.drink and worth.call([BERRY]).wakes > 0.0, "a compote quenches thirst and wakes")
	# Of the same products a recipe's dish feeds more on the whole than one of one's own.
	for r: Dictionary in Crafting.made_at("core:campfire"):
		if not "pot" in r.tools or Items.food(r.makes) <= 0.0 or not r.any.is_empty():
			continue
		var ids := []
		var whole := true
		for id: String in r.needs:
			if StationLoads.poured(r).has(id):
				continue
			whole = whole and Dishes.is_product(id) and int(r.needs[id]) % Dishes.amount(id) == 0
			for k in int(r.needs[id]) / (Dishes.amount(id) if whole else 1):
				ids.append(id)
		if whole and ids.size() <= Dishes.MOST and r.makes in ["animals:meat_stew", "plants:shchi", "plants:borscht", "plants:vegetable_stew", "animals:milk_porridge"]:
			var own: float = worth.call(ids).food * int(Dishes.made_of(ids).meal.bowls)
			_check(own < Items.food(r.makes) * int(r.count), "%s feeds more than an own dish of the same: %s" % [r.id, own])


func _test_ids() -> void:
	_check(Dishes.text_of([POTATO, MEAT, "resources:stone", 5]) == "animals:raw_meat,plants:potato", "a bowl's text is its products in order, nothing else")
	_check(Dishes.text_of([MEAT, MEAT, MEAT, MEAT, MEAT]).split(",").size() == 4, "and four of them at most")
	_check(Dishes.id_of("animals:meat_stew", "animals:raw_meat") == "animals:meat_stew", "another thing's text says nothing of it")
	for bad: String in ["tools:pot_roast#", "tools:pot_roast#x", "tools:pot_fish#animals:raw_meat", "tools:pot_roast#plants:potato,animals:raw_meat", "#", "a#b"]:
		_check(Crafting.get_recipe(bad).is_empty(), "no recipe of %s" % bad)
	_check(Items.get_item("x#animals:raw_meat").is_empty() and Items.get_item("tools:pot_roast#x").food == Items.food("tools:pot_roast"),
		"a bowl of products there are no more is still a bowl")
	for i in Dishes.KEEP * 2:
		Items.get_item("x#%d" % i)
	_check(Dishes._kept.size() <= Dishes.KEEP, "names made up are not kept for ever")


## Laid into a pot, the products stand over the fire raw and come out two bowls, each knowing what it is of.
func _test_cook() -> void:
	var who := Skilled.new()
	who.skills.points[SkillSet.Skills.of_role("cook").id] = 1.0e6
	var by := _by(who)
	var fire: Dictionary = by[0]
	var shop: Workshop = by[1]
	_check(PotCook.takes(fire) and PotCook.open(shop, fire), "a pot hangs over the fire for one who can cook")
	for id: String in [MEAT, POTATO]:
		who.inventory.add(id, 3)
	var ids := [POTATO, MEAT, POTATO]
	_check(not PotCook.cook(shop, fire, ids) and who.inventory.count(MEAT) == 3, "nothing is cooked without water")
	who.inventory.add(FULL, 1)
	_check(PotCook.cook(shop, fire, ids), "with water it is: %s" % [who.said])
	_check(who.inventory.count(MEAT) == 2 and who.inventory.count(POTATO) == 1 and who.inventory.count(FULL) == 0 and who.inventory.count(EMPTY) == 1,
		"what went in left the bag, the empty flask came back")
	_check(fire.items.slots[0][0] == MEAT and fire.items.made_of(0) == ["tools:pot_roast", 2], "the meat lies there to be two bowls: %s" % [fire.items.slots])
	var kept := Inventory.new(3)
	kept.from_dict(fire.items.to_dict())
	_check(kept.works[0].recipe == _full(ids) and kept.made_of(0)[0] == "tools:pot_roast", "a save keeps the work: %s" % [kept.works])
	var was: float = who.skills.points_of(SkillSet.Skills.of_role("cook").id)
	fire.items.work(1000.0)
	StationLoads.reward(shop, _full(ids), 1)
	_check(who.skills.points_of(SkillSet.Skills.of_role("cook").id) > was, "cooking teaches")
	var bowl: Array = fire.items.slots[0]
	_check(bowl[0] == "tools:pot_roast" and bowl[1] == 2 and Inventory.text_of(bowl) == "animals:raw_meat,plants:potato,plants:potato", "the bowls say what they are of: %s" % [bowl])
	var back: Array = [who.inventory.count(MEAT), who.inventory.count(POTATO)]
	who.inventory.add(FULL, 1)
	who.inventory.add(POTATO, 1)
	_check(PotCook.cook(shop, fire, ids) and StationLoads.take_back(shop, fire.items, 1, who.inventory) == 1
		and who.inventory.count(MEAT) == back[0] and who.inventory.count(POTATO) == back[1] + 1, "taken back unfinished all is there again")


func _test_known() -> void:
	var who := Who.new()
	var by := _by(who)
	var stew := PotCook.recipe(by[1], by[0], [CARROT, MEAT, "plants:turnip", MEAT])
	_check(stew.get("id", "") == "animals:meat_stew", "the products of a stew known make that stew: %s" % [stew.get("id")])
	_check(PotCook.recipe(by[1], by[0], ["animals:roach", CARROT, "animals:perch"]).get("makes", "") == "animals:fish_soup", "of any two fish")
	_check(PotCook.recipe(by[1], by[0], [CARROT, MEAT, "plants:turnip"]).get("makes", "") == "tools:pot_roast", "less meat is a dish of one's own")
	_check(PotCook.recipe(by[1], by[0], [BERRY]).get("makes", "") == "tools:pot_compote", "berries make a compote, never a dye")


func _test_closed() -> void:
	var who := Skilled.new()
	var by := _by(who)
	who.inventory.add(MEAT, 2)
	who.inventory.add(FULL, 1)
	_check(not PotCook.open(by[1], by[0]) and not PotCook.cook(by[1], by[0], [MEAT]) and who.inventory.count(MEAT) == 2, "a newcomer to cooking cannot yet")
	var other := Who.new()
	by = _by(other)
	for ids: Array in [[], [MEAT, MEAT, MEAT, MEAT, MEAT], ["resources:stone"], [MEAT, "x"]]:
		_check(PotCook.recipe(by[1], by[0], ids).is_empty() and not PotCook.cook(by[1], by[0], ids), "no pot of %s" % [ids])
	other.inventory.remove("tools:pot", 1)
	other.inventory.add(MEAT, 1)
	other.inventory.add(FULL, 1)
	_check(not PotCook.open(by[1], by[0]) and not PotCook.cook(by[1], by[0], [MEAT]), "nor without a pot")
	_check(not PotCook.takes(by[1].placed.put("tools:kiln", Vector3i(30, 1, 30))), "a kiln is no place for a pot")


func _test_eaten() -> void:
	var c := Character.new()
	c.clock = Clock.new()
	c.inventory.slots[0] = Inventory.stack("tools:pot_roast", 1, 0, null, Inventory.NORMAL, "animals:raw_meat,animals:raw_meat,plants:potato")
	c.vitals.satiety = 20.0
	var worth: Dictionary = Items.get_item("tools:pot_roast#animals:raw_meat,animals:raw_meat,plants:potato")
	_check(c.eat(0) and absf(c.vitals.satiety - 20.0 - worth.food) < 0.01, "a bowl feeds by what is in it: %s of %s" % [c.vitals.satiety - 20.0, worth.food])
	_check(c.inventory.slots[0] == null, "and is eaten up")


func _test_saved() -> void:
	var inv := Inventory.new(4)
	inv.add("tools:pot_roast", 2, 0, null, Inventory.NORMAL, "animals:raw_meat")
	inv.add("tools:pot_roast", 1, 0, null, Inventory.NORMAL, "animals:raw_meat")
	inv.add("tools:pot_roast", 1, 0, null, Inventory.NORMAL, "animals:raw_meat,plants:potato")
	_check(inv.slots[0][1] == 3 and inv.slots[1][1] == 1, "equal bowls stack, others lie apart: %s" % [inv.slots])
	var kept := Inventory.new(4)
	kept.from_dict(inv.to_dict())
	_check(str(kept.slots) == str(inv.slots), "a save keeps what they are of")
	_check(Inventory.read_text("tools:pot_roast", "x,animals:raw_meat,<b>") == "animals:raw_meat", "and nothing else")
