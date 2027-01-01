extends "res://tests/unit/test_case.gd"
## The character: the bag, tool wear, vitals, the change log and death.

const DeathWords := preload("res://src/client/common/death_words.gd")
const BodyState := preload("res://src/client/ui/character/body_state.gd")
const Illnesses := preload("res://src/shared/content/illnesses.gd")
const Warmth := preload("res://src/shared/game/player/warmth.gd")
const Looks := preload("res://src/shared/content/looks.gd")
const Marks := preload("res://src/shared/game/craft/marks.gd")
const LooksLife := preload("res://src/shared/game/player/looks_life.gd")
const Gestures := preload("res://src/shared/game/people/gestures.gd")
const CraftPlan := preload("res://src/shared/game/craft/craft_plan.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const VitalsPanel := preload("res://src/client/ui/hud/vitals_panel.gd")


func run() -> void:
	_test_inventory()
	_test_carried()
	_test_bag_orders()
	_test_bag_going()
	_test_bag_spread()
	_test_wear()
	_test_endless()
	_test_snowshoes()
	_test_tarred_cloak()
	_test_bear_cloak()
	_test_down_jacket()
	_test_straw_hat()
	_test_worn_glow()
	_test_gear()
	_test_quiver()
	_test_worn_from_back()
	_test_grow()
	_test_parts()
	_test_lacking()
	_test_torch()
	_test_spoil()
	_test_vitals()
	_test_warmth()
	_test_crown_rain()
	_test_fireside()
	_test_dance_warms()
	_test_warm_room()
	_test_thirst()
	_test_good_food()
	_test_sleep()
	_test_rested()
	_test_table()
	_test_changes()
	_test_death()
	_test_death_loss()
	_test_fall()
	_test_sack_ends()
	_test_graves()
	_test_bed_respawn()
	_test_tent()
	_test_poultice()
	_test_visions()
	_test_calm()
	_test_herbal_tea()
	_test_illness()
	_test_cold()
	_test_fermenting()
	_test_effects()
	_test_looks()
	_test_looks_life()
	_test_dyed()
	_test_fakes()
	_test_quiet()


func _test_inventory() -> void:
	var inv := Inventory.new(3)
	var log_stack := Items.stack_size("resources:log")
	_check(inv.add("resources:branch", 5) == 5 and inv.count("resources:branch") == 5, "items go into the bag")
	_check(inv.add("resources:branch", 3) == 3 and inv.slots[1] == null, "a stack is topped up before a new slot")
	_check(inv.add("resources:log", log_stack * 3) == log_stack * 2, "only what fits goes in")
	_check(inv.room_for("resources:log") == 0 and inv.room_for("resources:branch") == Items.stack_size("resources:branch") - 8, "room is counted by stacks")
	var w := 8 * Items.weight("resources:branch") + log_stack * 2 * Items.weight("resources:log")
	_check(is_equal_approx(inv.weight(), w), "the bag weighs its items")
	_check(inv.remove("resources:log", 1) == 1 and inv.count("resources:log") == log_stack * 2 - 1, "items come out of the bag")
	var heavy := Inventory.new()
	_check(heavy.speed_factor() == 1.0, "an empty bag does not slow")
	heavy.add("resources:stone", ceili(Inventory.WEIGHT_LIMIT * 1.25 / Items.weight("resources:stone")))
	var f := heavy.speed_factor()
	_check(heavy.overloaded() and f < 1.0 and f > Inventory.OVERLOAD_PACE, "overload slows the pace")
	heavy.add("resources:stone", 200)
	_check(heavy.speed_factor() == Inventory.OVERLOAD_PACE, "heavy overload almost stops")
	heavy.heavy = false
	_check(heavy.speed_factor() == 1.0 and not heavy.overloaded(), "with overload off a full bag does not slow")
	var copy := Inventory.new(3)
	copy.from_dict(JSON.parse_string(JSON.stringify(inv.to_dict())))
	_check(copy.count("resources:branch") == 8 and copy.count("resources:log") == inv.count("resources:log"), "the bag survives a save as JSON")
	copy.from_dict({"slots": [["core:nothing", 3], ["resources:branch", 2]]})
	_check(copy.slots[0] == null and copy.count("resources:branch") == 2, "unknown items are left out on load")
	var all := inv.take_all()
	_check(inv.is_empty() and all.size() == 3, "a death empties the bag into a sack")
	_check(Items.category("tools:stone_axe") == "tools" and Items.category("tools:workbench") == "stations"
		and Items.category("plants:raspberry") == "food" and Items.category("plants:grain") == "plants"
		and Items.category("resources:stone") == "blocks" and Items.category("resources:fiber") == "materials",
		"an item's kind follows from what it does")
	_check(Items.category("tools:stool") == "furniture" and Items.category("tools:chest") == "furniture"
		and Items.category("tools:rug") == "decor" and Items.category("tools:sign") == "decor"
		and Items.category("tools:door") == "building" and Items.category("tools:fence") == "building"
		and Items.category("core:campfire") == "stations",
		"a thing set down is a station, furniture, decor or a part of a building")
	_check(Items.category("tools:trap") == "stations" and Items.category("tools:bookcase") == "furniture",
		"an item's category field overrides its derived kind")
	_check(Items.category("tools:table_vase") == "decor" and Items.category("tools:door_wreath") == "decor",
		"a thing only for its looks (set on a table, hung on a door) is decor")
	_check(Items.of_category("building") == "tools:door", "the item marked tab_icon stands for its kind")
	for k: String in ["tools", "stations", "materials", "food", "gear", "plants", "furniture", "decor", "music"]:
		_check(Items.IDS.has(Items.of_category(k)) and Items.get_item(Items.of_category(k)).get("tab_icon", false),
			"a picture is picked for the tab of %s, not the first item's" % k)
		var picked := Array(Items.IDS).filter(func(id: String) -> bool: return Items.category(id) == k and Items.get_item(id).get("tab_icon", false))
		_check(picked.size() == 1, "one item stands for %s: %s" % [k, picked])
	for id: String in ["tools:waterskin", "tools:waterskin_full", "tools:watering_can", "tools:bucket", "tools:boat", "tools:canoe", "tools:grapple"]:
		_check(Items.category(id) == "tools" and not Marks.marked(id), "%s is a tool, unsigned: it comes back new from its use" % id)
	_check(Items.category("tools:compass") == "tools" and Marks.marked("tools:compass"), "a compass is a tool and is signed")
	var mess := Inventory.new(8)
	mess.slots = [["resources:fiber", 1], null, ["resources:stone", 3], ["resources:fiber", 2], null, ["tools:stone_axe", 1, 5],
		["plants:raspberry", 4], ["resources:fiber", 4]]
	mess.sort("kind", 1)
	_check(mess.slots[0] == ["resources:fiber", 1] and mess.slots[1] == ["tools:stone_axe", 1, 5]
		and mess.slots[2] == ["resources:fiber", 6] and mess.slots[3] == ["plants:raspberry", 4]
		and mess.slots[4] == ["resources:stone", 3] and mess.slots[5] == null and mess.slots[7] == null,
		"sorting by kind tops up stacks, keeps a worn tool apart and leaves the first slots alone")
	mess.sort("weight")
	_check(mess.slots[0] == ["resources:stone", 3] and mess.slots[1] == ["tools:stone_axe", 1, 5] and mess.count("resources:fiber") == 7,
		"sorting by weight puts the heaviest stacks first")
	mess.sort("weight", 0, ["plants:raspberry", "resources:fiber"])
	_check([mess.slots[0][0], mess.slots[1][0]].has("plants:raspberry") and [mess.slots[0][0], mess.slots[1][0]].has("resources:fiber") and mess.slots[2][0] == "resources:stone",
		"the favourites' stacks go first, sorted the same way among themselves")
	var box := Inventory.new(2)
	mess.slots = [["resources:fiber", 7], ["resources:stone", 3], null]
	mess.put_into(0, mess, 2)
	_check(mess.slots[0] == null and mess.slots[2] == ["resources:fiber", 7], "a stack moves to an empty slot")
	mess.put_into(1, mess, 2)
	_check(mess.slots[1] == ["resources:fiber", 7] and mess.slots[2] == ["resources:stone", 3], "two stacks swap")
	box.slots = [["resources:fiber", Items.stack_size("resources:fiber") - 2], null]
	mess.put_into(1, box, 0)
	_check(box.count("resources:fiber") == Items.stack_size("resources:fiber") and mess.slots[1] == ["resources:fiber", 5],
		"onto a stack of the same item, as much as it takes")
	# A chest taken up with things in it keeps them and weighs them.
	var chest := Inventory.new(4)
	chest.nests = false
	chest.add("resources:stone", 5)
	var bag := Inventory.new(4)
	_check(bag.add("tools:chest", 1, 0, chest.to_dict()) == 1 and bag.contents(0) != null, "a chest goes into the bag with what it holds")
	_check(is_equal_approx(bag.weight(), Items.weight("tools:chest") + 5 * Items.weight("resources:stone")), "and weighs it too")
	_check(bag.add("tools:chest", 1) == 1 and bag.slots[1] != null and bag.slots[1].size() == 2, "an empty chest takes a slot of its own")
	_check(bag.remove("tools:chest", 2) == 1 and bag.contents(0) != null, "a chest with things in it is not used up")
	_check(bag.move_slot(0, chest) == 0, "a chest with things in it does not go into a chest")
	var kept := Inventory.new(4)
	kept.from_dict(JSON.parse_string(JSON.stringify(bag.to_dict())))
	var inner := Inventory.new(4)
	inner.from_dict(kept.contents(0))
	_check(inner.count("resources:stone") == 5, "the chest's things survive a save")
	var old_bag := Inventory.new(4)
	old_bag.from_dict({"slots": [["core:branch", 3], ["core:stone", 2, 0], ["nobody:thing", 1]]})
	_check(old_bag.count("resources:branch") == 3 and old_bag.count("resources:stone") == 2 and old_bag.slots[2] == null,
		"a bag saved with the old ids of the base items comes back with the new ones")
	_check(not bag.put_into(0, chest, 1) and bag.contents(0) != null and chest.slots[1] == null,
		"nor is it moved into a chest's slot")
	var put = bag.take_slot(0, 1)
	_check(put.size() == 4 and put[3] is Dictionary and bag.is_empty(), "a chest taken out of the bag brings its things")
	var spread := Inventory.new(4)
	spread.slots = [["resources:fiber", 3], ["resources:stone", 2], ["resources:fiber", 4], null]
	var into := Inventory.new(4)
	_check(spread.move_all(into, 1) == 6 and spread.slots[0] == ["resources:fiber", 3] and spread.slots[1] == null
		and into.count("resources:fiber") == 4 and into.count("resources:stone") == 2, "«all into the chest» leaves the first slots be")


## The weight carried (Inventory.carried: the pace, the sweat and the bars ask it every frame) is summed only when the bag
## changes, and is what the bag weighs whatever was done to it.
func _test_carried() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261224
	var inv := Inventory.new()
	var chest := Inventory.new(12)
	var wrong := {}
	var weights := {}
	for n in 600:
		var id: String = ["resources:stone", "resources:branch", "plants:rowan", "tools:straw_hat", "tools:canvas_backpack"][rng.randi_range(0, 4)]
		var i := rng.randi_range(0, inv.slots.size() - 1)
		var act := rng.randi_range(0, 9)
		match act:
			0, 1, 2:
				inv.add(id, rng.randi_range(1, 9))
			3:
				inv.remove(id, rng.randi_range(1, 5))
			4:
				inv.move_slot(i, chest)
			5:
				chest.move_slot(rng.randi_range(0, 11), inv)
			6:
				inv.wear(i)
			7:
				inv.take_slot(i, 2)
			8:
				inv.spoil(Items.spoils("plants:rowan") * 0.3)
			9:
				if n % 5 == 0:
					inv.strip()
				else:
					inv.sort("name")
		weights[snappedf(inv.carried(), 0.01)] = true
		if not is_equal_approx(inv.carried(), inv.weight()) or not is_equal_approx(chest.carried(), chest.weight()):
			wrong[act] = wrong.get(act, 0) + 1
	_check(wrong.is_empty() and weights.size() > 50, "the weight kept is the bag's after every change: %s, %d weights" % [wrong, weights.size()])


## The orders a bag is sorted in (Inventory.SORTS): by kind, weight, quality, how many and how little is left of what
## spoils or wears; one item's stacks stay together in the first, and an order asked for by a name there is none of is by kind.
func _test_bag_orders() -> void:
	var axe := "tools:iron_axe"
	var berry := "plants:raspberry"
	var stone := "resources:stone"
	var fiber := "resources:fiber"
	var heap := [[stone, 2], Inventory.stack(axe, 1, 0, null, 90), [fiber, 9], [berry, 4, 40], Inventory.stack(axe, 1, 30, null, 20), null]
	var orders := {}
	for by: String in Inventory.SORTS.keys() + ["nonsense"]:
		var bag := Inventory.new(heap.size())
		bag.slots = heap.duplicate(true)
		bag.sort(by)
		orders[by] = bag.slots.map(func(s: Variant) -> Variant: return null if s == null else [s[0].get_slice(":", 1), bag.quality(s)] if s[0] == axe else s[0].get_slice(":", 1))
		_check(bag.slots[-1] == null and bag.count(axe) == 2 and bag.count(fiber) == 9, "sorted %s nothing is lost and the free slot is last" % by)
	var whole := ["iron_axe", 90]
	var worn := ["iron_axe", 20]
	_check(orders.kind == [whole, worn, "fiber", "raspberry", "stone", null], "by kind, of one item the less worn first: %s" % [orders.kind])
	_check(orders.nonsense == orders.kind, "an order there is none of is by kind")
	_check(orders.weight.slice(0, 2) == ["stone", whole] or orders.weight.slice(0, 2) == [whole, worn], "by weight the heaviest stack first: %s" % [orders.weight])
	_check(orders.quality[0] == whole and orders.quality[4] == worn, "by quality the best first: %s" % [orders.quality])
	_check(orders.count.slice(0, 3) == ["fiber", "raspberry", "stone"], "by count the largest stack first: %s" % [orders.count])
	_check([orders.life[0], orders.life[1]].has("raspberry") and [orders.life[0], orders.life[1]].has(worn) and orders.life[2] == whole,
		"by what is left the berries going off and the worn axe first, then the whole one, then what lasts: %s" % [orders.life])


## What the bag would put to its like (Inventory.going): not the slots before the one asked, the favourites, the tools but
## with `tools`, nor a bag with things in it; and whether a chest has any of it.
func _test_bag_going() -> void:
	var bag := Inventory.new(6)
	var full := Inventory.new(4)
	full.add("resources:stone", 1)
	bag.slots = [["resources:stone", 1], ["resources:fiber", 2], ["tools:stone_axe", 1], ["plants:raspberry", 3],
		Inventory.stack("tools:wicker_bag", 1, 0, full.to_dict()), null]
	_check(bag.going(1, ["plants:raspberry"]) == {"resources:fiber": true}, "of the slots past the first the fiber goes: %s" % [bag.going(1, ["plants:raspberry"])])
	_check(bag.going(0, [], true).keys() == ["resources:stone", "resources:fiber", "tools:stone_axe", "plants:raspberry"],
		"asked for all, with the tools, all but the bag with things in it: %s" % [bag.going(0, [], true).keys()])
	_check(bag.going(99) == {} and bag.going(-5).size() == bag.going(0).size(), "a slot there is none of asks for none, one before the first for all")
	_check(full.has_any({"resources:stone": true}) and not full.has_any({"resources:fiber": true}) and not full.has_any({}), "a chest has some of it or none")


## Where the bag's things go, spread over the chests near (Inventory.spread_to): to their like, else to things of their
## kind, the chest most given over to it first, else into the nearest with room; what finds none in any is told and stays.
func _test_bag_spread() -> void:
	var potato := "plants:potato"
	var berry := "plants:raspberry"
	var stone := "resources:stone"
	var torch := "tools:torch"
	var holds := func(ids: Array, most := 9) -> Inventory:
		var b := Inventory.new(most)
		for id: String in ids:
			b.add(id, 1)
		return b
	# Nearest first: one berry alone, a heap of all sorts with four foods, a larder of three, an empty one.
	var chests := [holds.call([berry]), holds.call(["plants:carrot", "plants:beet", "plants:cabbage", berry, stone, "resources:fiber",
		"resources:clay", "materials:cord"]), holds.call(["plants:blueberry", "plants:currant", "plants:cranberry"]), holds.call([])]
	var lying := chests.map(Inventory._lying)
	var way := func(id: String) -> Array: return Inventory._way(id, chests, lying).map(func(b) -> int: return chests.find(b))
	_check(way.call(berry) == [0, 1, 2, 3], "a berry goes to the nearest berries, then to the farther, then to food: %s" % [way.call(berry)])
	_check(way.call(potato) == [2, 1, 0, 3], "a potato, with none near, into the larder, then the heap, then to the one berry: %s" % [way.call(potato)])
	_check(way.call(torch) == [0, 1, 2, 3] and way.call(stone) == [1, 0, 2, 3], "a torch, with nothing of its kind near, into the nearest")
	var bag := Inventory.new(6)
	bag.slots = [[torch, 1], [potato, 3], [stone, 5], [torch, 2], ["tools:stone_axe", 1], null]
	_check(bag.spread_to(chests, 1) == [{potato: 3, stone: 5, torch: 2}, []] and chests[2].count(potato) == 3 and chests[1].count(stone) == 6
		and chests[0].count(torch) == 2 and bag.slots == [[torch, 1], null, null, null, ["tools:stone_axe", 1], null],
		"all of it goes, but the first slot and the tool: %s" % [bag.slots])
	# With no room by its like a thing goes on to its kind and then anywhere; with no room at all it stays.
	var size: int = Items.stack_size(stone)
	var full := [holds.call([torch], 2), holds.call([stone], 1), holds.call(["resources:clay"], 2)]
	bag.slots = [[stone, size], [stone, size], [stone, size], [potato, 1], null, null]
	var told := bag.spread_to(full)
	_check(told == [{stone: 3 * size - 1}, [stone, potato]] and full.map(func(b) -> int: return b.count(stone)) == [size, size, size] and bag.count(stone) == 1
		and bag.count(potato) == 1, "what its like has no room for goes on, what no chest has room for stays and is told: %s" % [told])
	bag.slots = [[stone, 1], [potato, 2], [berry, 1], null, null, null]
	var one: Inventory = holds.call([berry])
	_check(bag.spread_to([one], 0, [], false, true) == [{berry: 1}, []] and one.count(berry) == 2 and bag.count(stone) == 1 and bag.count(potato) == 2,
		"into one chest named goes only what lies there already")
	_check(bag.spread_to([]) == [{}, []] and bag.count(stone) == 1, "with no chest near nothing goes, and nothing is told")


func _test_wear() -> void:
	var inv := Inventory.new(4)
	var d: int = Items.get_item("tools:stone_axe").durability
	_check(d > 0 and Items.get_item("tools:stone_axe").repair.has("resources:flint"), "tools wear and are repaired with materials")
	inv.add("tools:stone_axe", 1)
	for i in d - 1:
		inv.wear_tool("tools:stone_axe", d)
	_check(inv.worn(0) == d - 1 and inv.count("tools:stone_axe") == 1, "a tool wears with each swing")
	var copy := Inventory.new(4)
	copy.from_dict(JSON.parse_string(JSON.stringify(inv.to_dict())))
	_check(copy.worn(0) == d - 1, "wear survives a save")
	var chest := Inventory.new(4)
	_check(copy.move_slot(0, chest) == 1 and chest.worn(0) == d - 1, "a worn tool keeps its wear in the chest")
	inv.add("tools:stone_axe", 1)
	_check(inv.slots[1] != null and inv.worn(1) == 0, "a new tool does not join a worn one")
	_check(inv.wear_tool("tools:stone_axe", d) and inv.count("tools:stone_axe") == 1, "a worn-out tool breaks")
	inv.wear_tool("tools:stone_axe", d)
	var at := inv.slots.find(inv.slots.filter(func(x) -> bool: return x != null)[0])
	inv.mend(at)
	_check(inv.worn(at) == 0, "a repaired tool is as good as new")


## «Бесконечные ресурсы» (Inventory.endless): what is spent stays in the bag, with what remove
## notes as taken still told (the quality of what is made of it); moving away still takes.
func _test_endless() -> void:
	var inv := Inventory.new(4)
	inv.endless = true
	inv.add("resources:stone", 3)
	var took := []
	_check(inv.remove("resources:stone", 2, took) == 2 and inv.count("resources:stone") == 3 and took.size() == 1 and took[0][1] == 2,
		"endless: the stones are spent, noted, and still there")
	_check(inv.remove("resources:fiber", 1) == 0, "endless: what is not in the bag is not spent")
	var d: int = Items.get_item("tools:stone_axe").durability
	inv.add("tools:stone_axe", 1)
	var axe := inv.slots.find_custom(func(st) -> bool: return st != null and st[0] == "tools:stone_axe")
	for i in d + 1:
		inv.wear_tool("tools:stone_axe", d)
	_check(inv.worn(axe) == 0 and inv.count("tools:stone_axe") == 1, "endless: a tool does not wear")
	var one = inv.use_slot(0, 1)
	_check(one != null and one[0] == "resources:stone" and inv.count("resources:stone") == 3, "endless: a thing used out of a slot stays")
	var chest := Inventory.new(4)
	_check(inv.move_slot(0, chest) == 3 and inv.count("resources:stone") == 0, "endless: moving to a chest still takes")
	var w := Survivor.new()
	w.inventory.endless = true
	w.vitals.water = 20.0
	w.vitals.satiety = 20.0
	w.give("tools:waterskin_full", 1)
	w.give("animals:roasted_meat", 1)
	var at := w.inventory.slots.find_custom(func(st) -> bool: return st != null and st[0] == "tools:waterskin_full")
	var meat := w.inventory.slots.find_custom(func(st) -> bool: return st != null and st[0] == "animals:roasted_meat")
	_check(w.eat(at) and w.vitals.water > 20.0 and w.inventory.count("tools:waterskin_full") == 1 and w.inventory.count("tools:waterskin") == 0,
		"endless: the waterskin is drunk from and stays full")
	_check(w.eat(meat) and w.vitals.satiety > 20.0 and w.inventory.count("animals:roasted_meat") == 1, "endless: the meat is eaten and stays")


## A tarred cloak worn keeps most of the rain off (Items `rain_guard`, Character.rain_guard):
## the same downpour wets the body in it far slower than bare; in the bag it does nothing.
func _test_tarred_cloak() -> void:
	var wet := {}
	for worn: bool in [false, true]:
		var ch := Survivor.new()
		ch.world = WorldData.new(8, Vector2i(16, 16))
		ch.clock = Clock.new()
		for i in ch.clock.WEATHERS.size():
			if ch.clock.WEATHERS[i].id == "downpour":
				ch.clock.set_weather(i)
		ch.body = Body.new()
		ch.at = Vector3(4.5, 1.0, 5.5) * WorldData.CELL
		ch.give("tools:tarred_cloak", 1)
		if worn:
			ch.inventory.wear(ch.inventory.slots.find_custom(func(s) -> bool: return s != null and s[0] == "tools:tarred_cloak"))
		_check(is_equal_approx(ch.rain_guard(), 0.85 if worn else 0.0), "the cloak guards only worn (%s)" % worn)
		ch._warm(ch.at, 0.01)
		wet[worn] = ch.vitals.wet
	_check(wet[false] > 0.0 and is_equal_approx(wet[true], wet[false] * 0.15),
		"a downpour wets through the tarred cloak 0.15 as fast (%.3f, %.3f)" % [wet[false], wet[true]])


## The bear cloak is the warmest thing worn on the body, and no way of making it goes round a killed bear.
func _test_bear_cloak() -> void:
	var cloak: Dictionary = Items.get_item("tools:bear_cloak")
	for item: Dictionary in Items.BY_ID.values():
		if item.get("wear_on", "") == "body" and item.id != cloak.id:
			_check(cloak.warmth > item.warmth, "the bear cloak is warmer than %s" % item.id)
	var bear: Dictionary = AiRules.SPECIES["animals:bear"]
	for r: Dictionary in Crafting.RECIPES:
		var gives: bool = r.makes == "animals:bear_hide" or r.get("also", []).any(func(a) -> bool: return a.item == "animals:bear_hide")
		_check(not gives or r.needs.has(bear.carcass), "a bear's hide comes off a bear alone: %s" % r.id)


## A down jacket worn takes up the rain (`rain_guard` below 0): the same downpour wets the body half as fast again; over it
## a tarred cloak keeps the rain off as over anything.
func _test_down_jacket() -> void:
	var wet := []
	for worn: Array in [[], ["animals:down_jacket"], ["animals:down_jacket", "tools:tarred_cloak"]]:
		var ch := Survivor.new()
		ch.world = WorldData.new(8, Vector2i(16, 16))
		ch.clock = Clock.new()
		ch.clock.set_weather(ch.clock.WEATHERS.find_custom(func(w: Dictionary) -> bool: return w.id == "downpour"))
		ch.body = Body.new()
		ch.at = Vector3(4.5, 1.0, 5.5) * WorldData.CELL
		for id: String in worn:
			ch.give(id, 1)
			ch.inventory.wear(ch.inventory.slots.find_custom(func(s) -> bool: return s != null and s[0] == id))
		ch._warm(ch.at, 0.01)
		wet.append(ch.vitals.wet)
	_check(wet[0] > 0.0 and is_equal_approx(wet[1], wet[0] * 1.5) and is_equal_approx(wet[2], wet[0] * 0.15),
		"a downpour wets 1.5 as fast through a down jacket, 0.15 as fast under a cloak over it: %s" % [wet])


## A tree crown overhead weakens the rain: the same downpour wets the body under leaves
## CROWN_RAIN as fast as in the open.
func _test_crown_rain() -> void:
	var wet := {}
	for crown: bool in [false, true]:
		var ch := Survivor.new()
		ch.world = WorldData.new(8, Vector2i(16, 16))
		ch.clock = Clock.new()
		for i in ch.clock.WEATHERS.size():
			if ch.clock.WEATHERS[i].id == "downpour":
				ch.clock.set_weather(i)
		ch.body = Body.new()
		ch.at = Vector3(4.5, 1.0, 5.5) * WorldData.CELL
		if crown:
			ch.world.set_cell(4, 6, 5, Mat.LEAVES)
		_check(ch.world.crown_over(4, 1, 5) == crown, "crown_over sees the leaves (%s)" % crown)
		ch._warm(ch.at, 0.01)
		wet[crown] = ch.vitals.wet
	_check(wet[false] > 0.0 and is_equal_approx(wet[true], wet[false] * Survivor.CROWN_RAIN),
		"under a crown rain wets CROWN_RAIN as fast (%.3f, %.3f)" % [wet[false], wet[true]])


## A warm room (Warmth.warm_room; no breath steams, no prints stay there): a roof over the
## head that goes on round it and a burning fire under it near; not in the open, not by a
## fire gone out or one far off, not under a roof one cell wide.
func _test_warm_room() -> void:
	var w := WorldData.new(8, Vector2i(16, 16))
	var camp := Placed.new()
	camp.world = w
	camp.read_footprints()
	camp.put("core:campfire", Vector3i(5, 1, 5), {"lit": true})
	var at := Vector3(8.5, 1.0, 8.5) * WorldData.CELL
	_check(not Warmth.warm_room(w, camp, at), "no room under the open sky")
	for x in range(1, 14):
		for z in range(1, 14):
			w.set_cell(x, 6, z, Mat.STONE)
	_check(Warmth.warm_room(w, camp, at), "a room with a burning fire is warm")
	_check(not Warmth.warm_room(w, camp, Vector3(8.5, 1.0, 26.5) * WorldData.CELL), "a fire far off warms no room")
	camp.fires[0].lit = false
	_check(not Warmth.warm_room(w, camp, at), "a fire gone out warms no room")
	camp.fires[0].lit = true
	for x in range(1, 14):
		for z in range(1, 14):
			if x != 8:
				w.set_cell(x, 6, z, Mat.AIR)
	_check(not Warmth.warm_room(w, camp, at), "a beam overhead is no room")


## Sitting by a burning fire (backlog 2н item 3, Vitals.fireside): warmth and drying go
## FIRESIDE_PACE times as fast, the body heals hungry (not starving), golden health grows
## FIRESIDE_GOLD a second up to FIRE_SLEEP_GOLD; standing by it, or sitting far off, none of it.
## Dancing in the cold is felt Survivor.DANCE_WARMTH degrees warmer, never past comfort; over it a dance changes nothing.
func _test_dance_warms() -> void:
	var w := WorldData.new(8, Vector2i(16, 16))
	for cold: bool in [true, false]:
		var feel := []
		for dance: String in ["", "dance_spin"]:
			var ch := Survivor.new()
			ch.world = w
			ch.clock = Clock.new()
			ch.body = Body.new()
			ch.at = Vector3(6.5, 1.0, 5.5) * WorldData.CELL
			ch.build_warmth = -30.0 if cold else 0.0
			if dance != "":
				_check(Gestures.make(ch, dance, Time.get_ticks_msec() / 1000.0), "a dance begins")
			ch._warm(ch.at, 0.01, 6.0)
			feel.append(ch.felt[4])
		if cold:
			_check(feel[0] < Vitals.COMFY_LOW - Survivor.DANCE_WARMTH and is_equal_approx(feel[1], feel[0] + Survivor.DANCE_WARMTH),
				"a dance warms in the cold: %s" % [feel])
		else:
			_check(is_equal_approx(feel[1], maxf(feel[0], minf(Vitals.COMFY_LOW, feel[0] + Survivor.DANCE_WARMTH))), "never past comfort: %s" % [feel])


func _test_fireside() -> void:
	var w := WorldData.new(8, Vector2i(16, 16))
	var camp := Placed.new()
	camp.world = w
	camp.read_footprints()
	camp.put("core:campfire", Vector3i(5, 1, 5), {"lit": true})
	var wet := {}
	var warm := {}
	for sit: bool in [false, true]:
		var ch := Survivor.new()
		ch.world = w
		ch.clock = Clock.new()
		ch.body = Body.new()
		ch.placed = camp
		ch.at = Vector3(6.5, 1.0, 5.5) * WorldData.CELL
		_check(Warmth.fire_heat(camp, ch.at) > 0.0, "the fire warms the spot beside it")
		if sit:
			_check(Gestures.make(ch, "sit", Time.get_ticks_msec() / 1000.0), "the body sits down by the fire")
		ch.vitals.wet = 1.0
		ch.vitals.warmth = 20.0
		ch._warm(ch.at, 0.01, 6.0)
		_check(ch.vitals.fireside == sit and ch.sources.has("fireside") == sit, "only sitting is by the fire (%s)" % sit)
		wet[sit] = 1.0 - ch.vitals.wet
		warm[sit] = ch.vitals.warmth - 20.0
		_check(is_equal_approx(ch.vitals.extra, Survivor.FIRESIDE_GOLD * 6.0) == sit and (ch.vitals.extra > 0.0) == sit,
			"golden health grows only sitting (%.2f)" % ch.vitals.extra)
		for i in 60:
			ch._warm(ch.at, 0.001, 6.0)
		_check(is_equal_approx(ch.vitals.extra, Survivor.FIRE_SLEEP_GOLD if sit else 0.0), "up to FIRE_SLEEP_GOLD (%.2f)" % ch.vitals.extra)
		ch.vitals.satiety = 10.0
		ch.vitals.health = 50.0
		ch.vitals.step(0.0, 0.1, false)
		_check((ch.vitals.health > 50.0) == sit, "hungry, the body heals only sitting by the fire (%.1f)" % ch.vitals.health)
		ch.vitals.satiety = 0.0
		ch.vitals.extra = 0.0
		ch.vitals.health = 50.0
		ch.vitals.step(0.0, 0.1, false)
		_check(ch.vitals.health < 50.0, "starving hurts even by the fire (%s)" % sit)
	_check(is_equal_approx(wet[true], wet[false] * Vitals.FIRESIDE_PACE), "sitting dries twice as fast (%.3f, %.3f)" % [wet[false], wet[true]])
	_check(warm[true] > warm[false] * 1.5, "and warms faster (%.2f, %.2f)" % [warm[false], warm[true]])
	var frost := Vitals.new()
	frost.fireside = true
	frost.warmth = 5.0
	frost.warm(0.5, -30.0, 0.0, 0.0, false, false, 2.0)
	_check(frost.warmth >= Vitals.COLD - 0.5 and frost.health == Vitals.MAX, "sitting by a fire in a hard frost the body is not left cold (%.1f)" % frost.warmth)
	frost.fireside = false
	frost.warm(0.5, -30.0, 0.0, 0.0, false, false, 2.0)
	_check(frost.warmth < Vitals.COLD, "standing up it cools again")
	var big := Survivor.new()
	big.world = w
	big.clock = Clock.new()
	big.body = Body.new()
	big.placed = camp
	big.at = Vector3(6.5, 1.0, 5.5) * WorldData.CELL
	big.vitals.fortify(20.0, 30.0)
	Gestures.make(big, "sit", Time.get_ticks_msec() / 1000.0)
	big._warm(big.at, 0.01, 6.0)
	_check(big.vitals.extra == 20.0 and big.vitals.extra_time == 30.0, "a bigger golden health of a meal is left as it is")


## A straw hat worn shades the body from the sun (Items `sun_guard`, Warmth.sun_shade): in
## the heat of a clear noon the feel is its degrees lower, never below comfort, and it does
## nothing at night, under clouds less, in the bag nothing.
func _test_straw_hat() -> void:
	var ch := Survivor.new()
	ch.give("tools:straw_hat", 1)
	_check(ch.sun_guard() == 0.0, "a straw hat in the bag gives no shade")
	ch.inventory.wear(ch.inventory.slots.find_custom(func(s) -> bool: return s != null and s[0] == "tools:straw_hat"))
	var guard := ch.sun_guard()
	_check(guard >= 5.0, "a straw hat worn shades (%.1f)" % guard)
	var clock := Clock.new()
	clock.time_of_day = 0.5
	clock.clouds = 0.0
	var day := Warmth.sun_shade(clock, guard, 40.0)
	_check(is_equal_approx(day, 40.0 - guard * clock.daylight()) and day < 40.0 - guard * 0.9,
		"a clear noon's heat is the hat's degrees less (%.1f)" % day)
	_check(Warmth.sun_shade(clock, guard, Vitals.COMFY_HIGH + 2.0) == Vitals.COMFY_HIGH, "the shade never cools below comfort")
	_check(Warmth.sun_shade(clock, guard, 10.0) == 10.0, "the shade does nothing in the cold")
	clock.clouds = 1.0
	_check(Warmth.sun_shade(clock, guard, 40.0) > day, "under clouds the shade helps less")
	clock.time_of_day = 0.0
	_check(Warmth.sun_shade(clock, guard, 40.0) == 40.0, "at night the hat gives no shade")


## A crystal pendant glows only worn (Items `worn_light`, Character.light_worn), in its own cold colour;
## a ring worn beside it does not glow.
func _test_worn_glow() -> void:
	var ch := Survivor.new()
	ch.give("tools:crystal_pendant", 1)
	ch.give("tools:gold_ring", 1)
	_check(ch.light_worn() == "", "a pendant in the bag does not glow")
	for id: String in ["tools:gold_ring", "tools:crystal_pendant"]:
		ch.inventory.wear(ch.inventory.slots.find_custom(func(s) -> bool: return s != null and s[0] == id))
	_check(ch.light_worn() == "tools:crystal_pendant" and Items.worn_light("tools:crystal_pendant") > 0.0
		and Items.cold_light("tools:crystal_pendant") is Color, "a worn crystal pendant glows in its colour")
	_check(Items.worn_glow({"wrists": "tools:gold_ring"}) == "" and Items.worn_glow({}) == "", "nothing else worn glows")


## Snowshoes worn on the feet set the body's grip on deep snow (Items `snow_walk`); taken off, none.
func _test_snowshoes() -> void:
	var w := WorldData.new(8, Vector2i(16, 16))
	var ch := Survivor.new()
	ch.world = w
	ch.clock = Clock.new()
	ch.body = Body.new()
	ch.at = Vector3(4.5, 1.0, 5.5) * WorldData.CELL
	ch.give("tools:snowshoes", 1)
	ch.update(0.1)
	_check(ch.body.snow_grip == 0.0, "snowshoes in the bag do nothing")
	ch.inventory.wear(ch.inventory.slots.find_custom(func(s) -> bool: return s != null and s[0] == "tools:snowshoes"))
	ch.update(0.1)
	_check(ch.inventory.gear.get("feet", "") == "tools:snowshoes" and is_equal_approx(ch.body.snow_grip, 0.75),
		"snowshoes worn grip the deep snow")
	ch.inventory.take_off("feet")
	ch.update(0.1)
	_check(ch.body.snow_grip == 0.0, "taken off, they do not")
	ch.give("tools:skates", 1)
	ch.inventory.wear(ch.inventory.slots.find_custom(func(s) -> bool: return s != null and s[0] == "tools:skates"))
	ch.update(0.1)
	_check(is_equal_approx(ch.body.skate, 1.8) and is_equal_approx(ch.body.skate_land, 0.6) and ch.body.snow_grip == 0.0,
		"skates worn set the body's pace on ice and on the ground")
	ch.inventory.take_off("feet")
	ch.update(0.1)
	_check(ch.body.skate == 0.0 and ch.body.skate_land == 1.0, "taken off, the feet walk as ever")


## A quiver worn beside the bag: arrows go into it first and out of it first, nothing else does; it is taken off with
## them, changed for another and saved.
func _test_quiver() -> void:
	var arrow := "tools:arrow"
	var fire := "tools:fire_arrow"
	var inv := Inventory.new()
	inv.add(arrow, 20)
	inv.add("tools:wicker_quiver", 1)
	_check(inv.wear(1) == "" and inv.quiver.slots == [[arrow, 20]] and inv.slots[0] == null and inv.count(arrow) == 20,
		"put on, it takes the arrows of the bag: %s" % [inv.quiver.slots])
	var kg := Items.weight("tools:wicker_quiver") + 20.0 * Items.weight(arrow)
	_check(is_equal_approx(inv.weight(), kg) and inv.gear_shown().shots == arrow and not inv.gear.has("shots"), "the arrows weigh as before and are seen")
	_check(inv.add(arrow, 25) == 25 and inv.quiver.count(arrow) == 30 and inv.slots[0] == [arrow, 15], "a full quiver leaves the rest to the bag")
	_check(inv.add("resources:stone", 1) == 1 and inv.quiver.count("resources:stone") == 0
		and not inv.put_into(1, inv.quiver, 0) and not inv.quiver.put_into(0, inv, 1), "nothing but arrows goes into it, not by a swap either")
	_check(inv.remove(arrow, 32) == 32 and inv.quiver.is_empty() and inv.count(arrow) == 13 and inv.gear_shown() == inv.gear,
		"arrows are taken out of the quiver first; an empty one shows none")
	inv.quiver.add(arrow, 10)
	_check(inv.quiver.move_slot(0, inv) == 10 and inv.quiver.is_empty() and inv.slots[0] == [arrow, 23], "taken out by hand they stay in the bag")
	_check(inv.move_slot(0, inv.quiver) == 23 and inv.quiver.room_for(fire) == 0 and inv.room_for("resources:stone") > 0, "and go back by hand")
	inv.add("tools:leather_quiver", 1)
	var at := inv.slots.find(["tools:leather_quiver", 1])
	_check(inv.wear(at) == "" and inv.quiver.slots.size() == 3 and inv.quiver.count(arrow) == 23 and inv.slots[at] == ["tools:wicker_quiver", 1],
		"another quiver put on takes the arrows over: %s" % [inv.slots[at]])
	inv.add(fire, 7)
	var copy := Inventory.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(inv.to_dict())))
	_check(copy.quiver.slots == [[arrow, 23], [fire, 7], null] and str(copy.to_dict()) == str(inv.to_dict()), "fire arrows go in too, and all is saved")
	var same = copy.quiver
	copy.from_dict(inv.to_dict())
	_check(copy.quiver == same, "told anew, the quiver stays the same bag")
	copy.from_dict({"slots": [], "gear": {"quiver": "tools:wicker_quiver"}, "gear_out": true, "quiver": {"slots": [["resources:stone", 5], [arrow, 3]]}})
	_check(copy.quiver.is_empty() and copy.quiver.slots.size() == 1, "a save cannot put a stone into it nor widen it")
	copy.from_dict({"slots": []})
	_check(copy.quiver == null and not copy.gear.has("quiver"), "nothing worn: no quiver")
	_check(inv.take_off("quiver") == "" and inv.quiver == null and inv.count(arrow) == 0, "taken off, it keeps its arrows")
	at = inv.slots.find_custom(func(s: Variant) -> bool: return s != null and s[0] == "tools:leather_quiver")
	_check(inv.wear(at) == "" and inv.count(arrow) == 23 and inv.count(fire) == 7, "and brings them back")
	_check(inv.take_all().any(func(s: Array) -> bool: return s[0] == arrow) and inv.gear.has("quiver") and inv.quiver.is_empty(),
		"a death takes the arrows and leaves the quiver")
	inv.add(arrow, 5)
	var knows := Knowledge.new()
	knows.look_at(inv, false)
	_check(knows.seen.has(arrow), "arrows in the quiver are seen")


## Bags worn on the back: more slots, taken off with what they hold, swapped, saved.
func _test_gear() -> void:
	var inv := Inventory.new()
	_check(Items.wear_on("tools:wicker_bag") == "back" and Items.bag_slots("tools:wicker_bag") == 8
		and Items.bag_slots("tools:leather_bag") == 16 and Items.bag_slots("tools:canvas_backpack") == 24,
		"the bags add 8, 16 and 24 slots")
	_check(Items.category("tools:wicker_bag") == "gear", "a thing worn is of its own kind")
	inv.add("tools:wicker_bag", 1)
	_check(inv.wear(1) == "empty" and inv.wear(0) == "" and inv.slots.size() == Inventory.SLOTS + 8
		and inv.gear.back == "tools:wicker_bag" and inv.slots[0] == null and inv.count("tools:wicker_bag") == 0,
		"a bag put on adds its slots and leaves the bag's slot empty")
	_check(is_equal_approx(inv.weight(), Items.weight("tools:wicker_bag")), "what is worn weighs once")
	inv.slots[Inventory.SLOTS + 2] = ["resources:fiber", 5]
	var copy := Inventory.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(inv.to_dict())))
	_check(copy.slots.size() == Inventory.SLOTS + 8 and copy.gear.back == "tools:wicker_bag" and copy.slots[0] == null
		and copy.slots[Inventory.SLOTS + 2] == ["resources:fiber", 5], "the bag worn and its slots survive a save")
	inv.add("tools:leather_bag", 1)
	_check(inv.slots[0] == ["tools:leather_bag", 1] and inv.wear(0) == "" and inv.slots.size() == Inventory.SLOTS + 16
		and inv.gear.back == "tools:leather_bag" and inv.slots[0][0] == "tools:wicker_bag" and inv.contents(0) != null
		and inv.count("resources:fiber") == 0, "a new bag goes on in place of the old, which comes off into its slot with what it held")
	inv.slots[Inventory.SLOTS + 15] = ["tools:wicker_bag", 1]
	_check(inv.wear(Inventory.SLOTS + 15) == "inside", "a bag is not put on from its own slots")
	inv.slots[Inventory.SLOTS + 15] = null
	_check(inv.wear(0) == "" and inv.gear.back == "tools:wicker_bag" and inv.slots[Inventory.SLOTS + 2] == ["resources:fiber", 5]
		and inv.slots.size() == Inventory.SLOTS + 8 and inv.slots[0] == ["tools:leather_bag", 1], "a bag put on again brings back what it held")
	inv.slots[3] = ["resources:stone", 1]
	_check(inv.take_off("back") == "" and inv.slots.size() == Inventory.SLOTS and not inv.gear.has("back")
		and inv.slots[1][0] == "tools:wicker_bag" and inv.contents(1) != null and inv.count("resources:fiber") == 0,
		"a bag taken off goes into the first free slot and takes its things with it")
	# A backpack worn holding a bag that holds things: taken off, all of it weighs as before.
	var pack := Inventory.new()
	pack.add("tools:canvas_backpack", 1)
	pack.wear(0)
	pack.slots[Inventory.SLOTS + 3] = ["tools:wicker_bag", 1, 0, {"slots": [["resources:stone", 3], ["resources:fiber", 2]]}]
	var kg := pack.weight()
	_check(pack.take_off("back") == "" and pack.contents(0) != null and is_equal_approx(pack.weight(), kg)
		and kg > Items.weight("tools:canvas_backpack") + 3.0 * Items.weight("resources:stone"),
		"a bag taken off weighs as it did worn, with a bag in it and what that holds: %.2f, %.2f" % [kg, pack.weight()])
	var full := Inventory.new(1)
	full.add("tools:wicker_bag", 1)
	full.wear(0)
	full.slots[0] = ["resources:stone", 1]
	_check(full.take_off("back") == "full" and full.gear.has("back") and full.slots.size() == 9,
		"what is worn is not taken off with no free slot for it")
	var caps := Inventory.new(2)
	caps.add("tools:grass_cape", 1, 0, null, 70)
	caps.slots[1] = ["resources:stone", 1]
	caps.wear(0)
	caps.add("tools:grass_cape", 1)
	_check(caps.slots[0] == ["tools:grass_cape", 1] and caps.wear(0) == "" and caps.gear_quality().body == Inventory.NORMAL
		and Inventory.quality(caps.slots[0]) == 70, "with the bag full a cape swaps places with the one worn, each keeping its quality")
	var old := Inventory.new()
	old.from_dict({"slots": [["resources:stone", 1], ["tools:grass_cape", 1, 0, null, 80], ["tools:grass_cape", 1]],
		"gear": {"body": "tools:grass_cape", "head": "tools:fiber_hat"}})
	_check(old.slots[1] == null and old.slots[2] == ["tools:grass_cape", 1] and old.gear.body == "tools:grass_cape"
		and old.gear_quality().body == 80 and old.gear.head == "tools:fiber_hat" and old.count("tools:fiber_hat") == 0,
		"a save of when the worn stayed in the bag gives up the first stack of it; one worn apart stays worn")
	var again := Inventory.new()
	again.from_dict(JSON.parse_string(JSON.stringify(old.to_dict())))
	_check(again.slots[2] == ["tools:grass_cape", 1] and again.gear_quality().body == 80 and again.gear.body == "tools:grass_cape",
		"a new save is not taken out of the slots twice; the quality worn is kept")
	_check(old.take_off("body") == "" and old.slots[1] == ["tools:grass_cape", 1, 0, null, 80], "taken off, it comes back with its quality")
	var w := Survivor.new()
	w.inventory.add("tools:canvas_backpack", 1)
	w.inventory.add("tools:grass_cape", 1)
	_check(w.wear(0) and w.wear(1) and w.inventory.slots.size() == Inventory.SLOTS + 24, "the character puts a backpack and a cape on")
	w.inventory.slots[30] = ["resources:fiber", 3]
	w.inventory.slots[5] = ["resources:stone", 3]
	var lost := w.inventory.take_all()
	_check(w.inventory.gear.back == "tools:canvas_backpack" and w.inventory.gear.body == "tools:grass_cape"
		and lost.size() == 2 and w.inventory.count("resources:stone") == 0 and w.inventory.is_empty(),
		"what is worn stays on through a death")


## Clothes put on and taken off with the character's own slots full and free ones in the backpack: a player's cloak was
## gone so, the shirt over which it went would not come off (2026-12-24). What comes off goes into any free slot, but the
## backpack itself only into one of the character's own.
func _test_worn_from_back() -> void:
	var w := Survivor.new()
	var inv := w.inventory
	inv.add("tools:canvas_backpack", 1)
	inv.wear(0)
	inv.add("tools:linen_shirt", 1)
	inv.wear(0)
	for i in inv.base:
		inv.slots[i] = ["resources:stone", 1]
	var at := inv.base + 3
	inv.slots[at] = ["tools:tarred_cloak", 1, 0, null, 70]
	var told := [0]
	inv.changed.connect(func() -> void: told[0] += 1)
	_check(w.wear(at) and inv.gear.body == "tools:tarred_cloak" and inv.gear_quality().body == 70
		and inv.slots[at] == ["tools:linen_shirt", 1] and told[0] > 0 and w.said.is_empty(),
		"a cloak out of the backpack goes on with the character's own slots full, the shirt comes off into its slot")
	_check(w.take_off("body") and not inv.gear.has("body") and inv.slots[inv.base] == ["tools:tarred_cloak", 1, 0, null, 70],
		"taken off, it goes into the backpack's first free slot")
	_check(not w.take_off("back") and inv.gear.has("back") and inv.count("tools:tarred_cloak") == 1
		and w.said.map(Lang.t) == ["Nowhere to put the bag you take off: free one of the first 16 slots"],
		"the backpack itself does not come off into its own slots, and says where a slot is needed (%s)" % [w.said])
	inv.slots[5] = null
	_check(w.take_off("back") and inv.slots.size() == inv.base and inv.slots[5][0] == "tools:canvas_backpack"
		and inv.contents(5).slots[0][0] == "tools:tarred_cloak" and inv.contents(5).slots[3][0] == "tools:linen_shirt",
		"with one of the first slots free it does, both in it")
	w.said.clear()
	_check(w.wear(5) and w.wear(inv.base), "both go on again")
	for i in inv.slots.size():
		inv.slots[i] = ["resources:stone", 1]
	told[0] = 0
	_check(not w.take_off("body") and inv.gear.body == "tools:tarred_cloak" and told[0] == 0
		and w.said == ["[no_free_slot_in_the]"], "with every slot full nothing comes off (%s)" % [w.said])


## The playtest's «Бесплатные предметы»: a bag made wider for one of every thing, kept in a
## save, and back to its own slots.
func _test_grow() -> void:
	var inv := Inventory.new()
	inv.add("tools:wicker_bag", 1)
	inv.wear(0)
	inv.slots[Inventory.SLOTS + 2] = ["resources:fiber", 5]
	inv.grow(24)
	_check(inv.base == Inventory.SLOTS + 24 and inv.slots.size() == Inventory.SLOTS + 32
		and inv.slots[Inventory.SLOTS + 26] == ["resources:fiber", 5] and inv.gear.back == "tools:wicker_bag",
		"a bag made wider keeps the slots of the bag on the back after its own")
	inv.slots[Inventory.SLOTS + 20] = ["resources:stone", 2]
	var copy := Inventory.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(inv.to_dict())))
	_check(copy.grown == 24 and copy.slots.size() == inv.slots.size() and copy.slots[Inventory.SLOTS + 20] == ["resources:stone", 2],
		"and it stays so through a save")
	copy.from_dict({"slots": [], "grown": 1e12})
	_check(copy.grown == Inventory.MOST_GROWN, "a save's width is bounded")
	_check(inv.grow(0) == 0 and inv.base == Inventory.SLOTS and inv.slots.size() == Inventory.SLOTS + 8
		and inv.count("resources:stone") == 2 and inv.slots[Inventory.SLOTS + 2] == ["resources:fiber", 5],
		"narrowed back, what it held goes into free slots")
	var w := Survivor.new()
	var shop := Workshop.new(w, null, Rules.new())
	_check(shop.give_all() == 0 and w.inventory.grown == 0, "every thing is not given while the rules do not allow it")
	shop.rules.free_items = true
	var n: int = shop.give_all()
	_check(n == Items.IDS.size() and w.inventory.base % 8 == 0 and w.inventory.slots.slice(0, w.inventory.base).count(null) < 8,
		"with them on, one of every thing goes in, the bag wider by rows of 8: %d of %d in %d slots" % [n, Items.IDS.size(), w.inventory.base])
	shop.take_back_all()
	_check(w.inventory.base == Inventory.SLOTS and w.inventory.slots.size() == Inventory.SLOTS, "and the bag goes back to its own")


## A thing made with its parts (decision 217, the switch «Делать вместе с заготовками»):
## the cord a scythe lacks is queued before it from the fibre there, the scythe takes its
## materials when it comes first, and is cancelled when they were spent meanwhile.
func _test_parts() -> void:
	var w := Survivor.new()
	var shop := Workshop.new(w, Placed.new(), Rules.new())
	for id in ["resources:branch", "resources:fiber", "materials:cord"]:
		shop.knowledge.seen[id] = true
	shop.knowledge.learn(false)
	var scythe := Crafting.get_recipe("tools:wooden_scythe")
	var cord := Crafting.get_recipe("materials:cord")
	var ids := func(chain: Array) -> Array: return chain.map(func(k: Dictionary) -> String: return k.id)
	w.inventory.add("resources:branch", 3)
	w.inventory.add("resources:fiber", 7)
	_check(shop.start(scythe) == 0 and shop.queue.jobs.is_empty(), "with its cord short a scythe is not started alone")
	_check(ids.call(shop.parts_plan(scythe, 5)) == [cord.id, cord.id, scythe.id],
		"its two cords would be made first, once: the branches are there for one scythe")
	_check(shop.parts_plan(cord).is_empty(), "a recipe whose own materials are there needs no parts")
	_check(shop.start(scythe, 1, "", Workshop.PARTS_WITH) == 1 and shop.queue.jobs.size() == 3 and shop.queue.jobs[2].get("wait", false)
		and not shop.queue.jobs[0].has("wait") and w.inventory.count("resources:fiber") == 1 and w.inventory.count("resources:branch") == 3,
		"with the parts it is queued after them: the cords' fibre taken now, the scythe's branches when it comes first")
	var copy := CraftQueue.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(shop.queue.to_dict())))
	_check(copy.jobs.size() == 3 and copy.jobs[2].get("wait", false) and not copy.jobs[1].has("wait"), "a job waiting for its parts stays so through a save")
	shop.rules.instant_craft = true
	for i in 4:
		shop.update(0.1)
	_check(shop.queue.jobs.is_empty() and w.inventory.count(scythe.makes) == 1 and w.inventory.count("materials:cord") == 0
		and w.inventory.count("resources:branch") == 0 and w.inventory.count("resources:fiber") == 1, "the cords made, the scythe takes them and is made")
	w.inventory.add("resources:branch", 3)
	w.inventory.add("resources:fiber", 5)
	_check(shop.start(scythe, 1, "", Workshop.PARTS_WITH) == 1, "again with the parts")
	w.inventory.remove("resources:branch", 3)
	for i in 4:
		shop.update(0.1)
	_check(shop.queue.jobs.is_empty() and w.inventory.count(scythe.makes) == 1 and w.inventory.count("materials:cord") == 2,
		"its branches spent meanwhile, the scythe is cancelled and the cords stay")
	w.inventory.remove("materials:cord", 2)
	w.inventory.add("resources:branch", 3)
	_check(shop.parts_plan(scythe).is_empty() and shop.start(scythe, 1, "", Workshop.PARTS_WITH) == 0 and shop.queue.jobs.is_empty(),
		"too little fibre for the cords: nothing is queued")
	w.inventory.add("resources:fiber", 6)
	_check(shop.start(scythe, 1, "", Workshop.PARTS_ONLY) == 2 and shop.queue.jobs.size() == 2
		and shop.queue.jobs.all(func(j: Dictionary) -> bool: return j.recipe == cord.id and not j.has("wait")),
		"«>|»: only the two cords are queued, at once")
	for i in 3:
		shop.update(0.1)
	_check(w.inventory.count("materials:cord") == 2 and shop.why_not(scythe) == "", "made, the scythe can be started by itself")
	var crude := CraftPlan.plan(scythe, 1, w.inventory, shop.recipes(), func(_k: Dictionary) -> bool: return false, 20)
	_check(crude.is_empty(), "a part that cannot be started (its station, tool or season) is not planned")
	# What a part takes of a group (yarn is spun of any wool) has to be there too, whichever of the group it is.
	var yarn := Crafting.get_recipe("animals:wool_yarn")
	var cloth := Crafting.get_recipe("animals:cloth_from_wool_yarn")
	var able := func(_k: Dictionary) -> bool: return true
	var spun := ceili(float(cloth.needs[yarn.makes]) / float(yarn.count))
	_check(CraftPlan.plan(cloth, 1, w.inventory, [yarn], able, 20).is_empty(), "no cloth is planned with no wool")
	w.inventory.add("animals:sheep_wool", int(yarn.any.wool) * spun - 1)
	_check(CraftPlan.plan(cloth, 1, w.inventory, [yarn], able, 20).is_empty(), "nor with a tuft too few")
	w.inventory.add("animals:rabbit_fluff", 1)
	var woven := CraftPlan.plan(cloth, 5, w.inventory, [yarn], able, 20)
	_check(woven.size() == spun + 1 and woven[-1].id == cloth.id and woven[0].id == yarn.id,
		"of just enough wool of two kinds one cloth is planned after its yarn: %s" % [ids.call(woven)])


## «Сделать недостающее» for a blueprint (backlog 2з item 5): what is short is asked of the
## recipes that make it now, by themselves or with their parts, the most short first; the
## queue's own work counts as made.
func _test_lacking() -> void:
	var w := Survivor.new()
	var shop := Workshop.new(w, Placed.new(), Rules.new())
	for id in ["resources:branch", "resources:fiber", "materials:cord"]:
		shop.knowledge.seen[id] = true
	shop.knowledge.learn(false)
	var cord := Crafting.get_recipe("materials:cord")
	var scythe := Crafting.get_recipe("tools:wooden_scythe")
	_check(shop.lacking_jobs({cord.makes: 3}).is_empty(), "no fibre: nothing short can be made")
	w.inventory.add("resources:fiber", 20)
	w.inventory.add("resources:branch", 3)
	var jobs := shop.lacking_jobs({scythe.makes: 1, cord.makes: 3})
	_check(jobs == [[cord.id, ceili(3.0 / float(cord.count))], [scythe.id, 1]],
		"the cords (most short) by themselves, the scythe with its parts: %s" % [jobs])
	_check(shop.lacking_jobs({"materials:planks": 4}).is_empty(), "no workbench near: no planks")
	_check(shop.start(cord, 2) == 2 and shop.queued_count(cord.makes) == 2 * int(cord.count), "the queue's cords counted")
	shop.cancel_all()
	# The queue in rows «×N» (the user's pick, 2026-12-20): many jobs of one recipe are one row.
	w.inventory.add("resources:fiber", 600)
	var n: int = shop.start(cord, 1000)
	_check(n == CraftQueue.MAX_RUNS and shop.queue.groups() == [[0, CraftQueue.MAX_RUNS]], "a recipe queued past 20 jobs is one row: %d" % n)
	shop.cancel_row(5)
	_check(shop.queue.jobs.is_empty(), "the row cancelled whole")
	shop.queue.jobs.clear()
	for i in CraftQueue.MAX_JOBS:
		shop.queue.jobs.append({"recipe": cord.id if i % 2 == 0 else scythe.id, "left": 1.0, "n": i})
	_check(not shop.queue.has_room(cord) and shop.queue.has_room(scythe), "20 rows: only the last row's recipe goes on")
	shop.queue.jobs.clear()
	w.inventory.add("resources:branch", 6)
	var chain := CraftPlan.plan(scythe, 3, w.inventory, shop.recipes(), func(_k: Dictionary) -> bool: return true, 50)
	var ids := chain.map(func(k: Dictionary) -> String: return k.id)
	_check(ids == [cord.id, cord.id, cord.id, cord.id, cord.id, cord.id, scythe.id, scythe.id, scythe.id],
		"the parts of three scythes side by side, then the scythes: %s" % [ids])


func _test_torch() -> void:
	var w := WorldData.new(8, Vector2i(16, 16))
	for z in 16:
		for x in 16:
			w.set_cell(x, 0, z, Mat.STONE)
	var ch := Survivor.new()
	ch.world = w
	ch.clock = Clock.new()
	ch.body = Body.new()
	ch.at = Vector3(4.5, 1.0, 5.5) * WorldData.CELL
	# Torches burn for longer than a body lasts without water.
	ch.vitals.thirst = false
	var d := Items.burns("tools:torch")
	_check(Items.get_item("tools:torch").light > 0.0 and d > 0.0 and Items.get_item("tools:torch").durability == 0,
		"a torch gives light and burns for a while, it does not wear")
	_check(Items.category("tools:torch") == "light", "a torch is a light in the bag, not a tool")
	ch.give("tools:torch", 1)
	_check(ch.light_held() == "", "a torch in the bag gives no light")
	ch.hands = ["tools:torch", "tools:torch"]
	_check(ch.lights_held().size() == 1, "one torch in both hands lights once")
	ch.hands = ["tools:torch", ""]
	_check(ch.light_held() == "tools:torch", "a torch in either hand does")
	for i in 30:
		ch.update(0.5)
	_check(is_equal_approx(ch.burning["tools:torch"][0], 15.0) and ch.inventory.slots[0] == ["tools:torch", 1],
		"it burns while held, the bag keeps it whole")
	ch.body.swimming = true
	ch.update(5.0)
	_check(ch.light_held() == "tools:torch" and is_equal_approx(ch.burning["tools:torch"][0], 20.0),
		"in water it is held up and keeps burning")
	ch.body.swimming = false
	ch.hands = ["", ""]
	ch.update(5.0)
	_check(is_equal_approx(ch.burning["tools:torch"][0], 20.0), "put away, it waits with what it has burned")
	var saved := ch.to_dict()
	var copy := Survivor.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(saved)))
	_check(is_equal_approx(copy.burning.get("tools:torch", [0.0])[0], 20.0) and is_equal_approx(copy.burn_left("tools:torch"), 1.0 - 20.0 / d),
		"what has burned is kept in the save")
	ch.give("tools:torch", 1)
	ch.hands = ["tools:torch", "tools:torch"]
	ch.update(1.0)
	_check(ch.lights_held().size() == 2 and is_equal_approx(ch.burning["tools:torch"][0], 21.0)
		and is_equal_approx(ch.burning["tools:torch"][1], 1.0) and ch.inventory.slots[0] == ["tools:torch", 2],
		"two torches, one in each hand, both burn, and they stack")
	ch.hands = ["tools:torch", ""]
	for i in ceili(d):
		ch.update(1.0)
	_check(ch.inventory.count("tools:torch") == 1, "burned out, one of the stack is gone")
	_check(ch.burning["tools:torch"].size() == 1 and ch.burning["tools:torch"][0] < 25.0, "and the next one is lit")
	ch.inventory.remove("tools:torch", 1)
	ch.update(1.0)
	_check(not ch.burning.has("tools:torch"), "thrown away, its burning goes with it")
	var bag := Inventory.new(4)
	bag.add("tools:torch", 5)
	_check(bag.slots[0] == ["tools:torch", 5], "torches stack by five")
	bag.add("tools:torch", 1, 40)
	_check(bag.slots[0] == ["tools:torch", 5] and bag.slots[1] == ["tools:torch", 1], "one burned by wear in an old save comes back whole")
	_test_lantern(ch)


## A lantern is not used up: burned down it becomes an empty one in its slot, empties stack
## apart from the full ones, and tar or fat from the bag refills one.
func _test_lantern(ch) -> void:
	var full := "tools:lantern"
	var empty := "tools:lantern_empty"
	var lasts := Items.burns(full)
	_check(Items.burns_to(full) == empty and Items.refills_to(empty) == full and Items.stack_size(full) > 1
		and Items.category(empty) == "light" and Items.get_item("materials:tar").lamp_oil and Items.get_item("animals:fat").lamp_oil,
		"a lantern burns down into an empty one, which tar or fat refills; they stack")
	for i in ch.inventory.slots.size():
		ch.inventory.slots[i] = null
	ch.burning = {}
	ch.give(full, 2)
	ch.hands = [full, ""]
	ch.update(1.0)
	ch.burning[full][0] = lasts - 1.0
	ch.update(2.0)
	ch.update(1.0)
	_check(ch.inventory.slots[0] == [full, 1] and ch.inventory.count(empty) == 1 and ch.inventory.slots[1] == [empty, 1],
		"burned down, one becomes empty, the next is lit")
	_check(ch.burning[full].size() == 1 and ch.burn_left(full) < 1.0, "the bar shows the one burning")
	ch.burning[full][0] = lasts - 1.0
	ch.update(2.0)
	_check(ch.inventory.slots[0] == null and ch.inventory.slots[1] == [empty, 2] and ch.inventory.count(full) == 0,
		"the last one goes empty too, onto the stack of empties")
	_check(not ch.refuel(1) and ch.inventory.count(empty) == 2, "no refill without tar or fat")
	ch.give("animals:fat", 1)
	_check(ch.refuel(1) and ch.inventory.count(full) == 1 and ch.inventory.count(empty) == 1 and ch.inventory.count("animals:fat") == 0,
		"one fat refills one empty lantern")
	_check(not ch.refuel(2) and not ch.refuel(-1), "nor a slot of no empty light")
	for i in ch.inventory.slots.size():
		ch.inventory.slots[i] = null
	ch.burning = {}
	ch.hands = ["", ""]


func _test_warmth() -> void:
	const Warmth := preload("res://src/shared/game/player/warmth.gd")
	var v := Vitals.new()
	v.warm(1.0, 18.0)
	_check(is_equal_approx(v.warmth, Vitals.COMFORT), "mild air keeps the body comfortable")
	v.warm(1.0, -5.0)
	_check(v.warmth < Vitals.COLD and v.health < Vitals.MAX and v.hurt_by == "cold", "a freezing night chills and then hurts")
	_check(v.stamina_cap() < Vitals.MAX, "the cold lowers stamina")
	var hp := v.health
	v.step(0.0, 0.5, false)
	_check(v.health <= hp, "a cold body does not heal")
	v.warm(1.0, 20.0)
	_check(v.warmth > Vitals.COLD, "warmth comes back by a fire")
	v.warm(1.0, 40.0)
	_check(v.warmth > Vitals.HOT and v.stamina_cap() <= Vitals.HOT_CAP, "heat tires")
	var off := Vitals.new()
	off.cold = false
	off.warm(1.0, -30.0)
	_check(off.warmth == Vitals.COMFORT and off.health == Vitals.MAX, "with the cold off the body feels nothing")
	var w := Vitals.new()
	w.warm(0.1, 15.0, 1.0)
	_check(w.wet > 0.5, "rain wets")
	w.warm(0.0, 15.0, 0.0, 0.0, true)
	_check(w.wet == 1.0, "swimming soaks")
	var by_fire := Vitals.new()
	by_fire.wet = 1.0
	w.warm(0.05, 15.0)
	by_fire.warm(0.05, 30.0, 0.0, 0.0, false, false, 20.0)
	_check(by_fire.wet < w.wet, "a fire dries faster than the air")
	var copy := Vitals.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(v.to_dict())))
	_check(is_equal_approx(copy.warmth, v.warmth), "warmth survives a save")
	_check(Warmth.feel(0.0, 0.0, 10.0, 0.0, false, false) > Warmth.feel(0.0, 0.0, 10.0, 1.0, false, false),
		"wet clothes warm less")
	_check(Warmth.feel(0.0, 20.0, 0.0, 0.0, false, false) == 20.0, "a fire warms")
	_check(Warmth.feel(30.0, 20.0, 10.0, 0.0, false, true) < 30.0, "water chills a swimmer")
	_check(Warmth.clothes({"head": "tools:fiber_hat", "body": "tools:grass_cape"}) == 7.0, "clothes add their warmth")
	var summer := Clock.new()
	var winter := Clock.new()
	winter.season = Clock.WINTER
	_check(Warmth.air(null, winter, Vector3.ZERO) < Warmth.air(null, summer, Vector3.ZERO), "winter is colder")
	var day := Clock.new()
	day.clouds = 0.0
	var hours := {}
	for h: float in [4.0, 7.0, 12.0, 15.0, 20.0]:
		day.time_of_day = h / 24.0
		hours[h] = Warmth.air(null, day, Vector3.ZERO)
	var morning: float = hours[7.0]
	var midday: float = hours[12.0]
	var afternoon: float = hours[15.0]
	var evening: float = hours[20.0]
	_check(morning < midday and midday < afternoon and evening < afternoon and hours[4.0] < evening,
		"the air warms through the morning, is warmest in the afternoon, cools at night: %s %s %s %s" % [morning, midday, afternoon, evening])
	day.clouds = 1.0
	day.time_of_day = 15.0 / 24.0
	var cloudy_afternoon := Warmth.air(null, day, Vector3.ZERO)
	day.time_of_day = 7.0 / 24.0
	_check(afternoon - morning > cloudy_afternoon - Warmth.air(null, day, Vector3.ZERO), "clouds even the day out")
	winter.air_pin = 32.0
	winter.time_of_day = 0.5
	var noon := Warmth.air(null, winter, Vector3.ZERO)
	winter.time_of_day = 0.0
	var night := Warmth.air(null, winter, Vector3.ZERO)
	winter.set_weather(Clock.RAIN)
	_check(noon <= 32.0 and noon > 32.0 - Warmth.DAY_SWING and night < noon and Warmth.air(null, winter, Vector3.ZERO) < night
		and Warmth.air(null, winter, Vector3.ZERO, true) == night,
		"the air the playtest page pins is a clear day's warmest, cooler at night and in rain: %s %s" % [noon, night])


## Good food (roasted meat) heals a little and quenches thirst besides filling; the
## fullness of bags and chests in the bag.
func _test_good_food() -> void:
	var w := Survivor.new()
	w.vitals.satiety = 20.0
	w.vitals.water = 20.0
	w.vitals.health = 50.0
	w.inventory.add("animals:roasted_meat", 1)
	_check(w.eat(0) and w.vitals.satiety > 20.0 and w.vitals.water > 20.0 and w.vitals.health > 50.0,
		"roasted meat fills, heals and quenches thirst")
	var inv := Inventory.new()
	inv.add("tools:wicker_bag", 1)
	inv.add("resources:stone", 1)
	_check(inv.fullness(1) < 0.0 and inv.fullness(0) == 0.0, "a bag shows how full it is, a stone does not")
	inv.wear(0)
	inv.slots[Inventory.SLOTS + 1] = ["resources:fiber", 2]
	inv.slots[Inventory.SLOTS + 5] = ["resources:fiber", 2]
	_check(inv.take_off("back") == "" and is_equal_approx(inv.fullness(0), 2.0 / 8.0), "the bag taken off: its slots taken")
	inv.take_off("back")
	_check(is_equal_approx(inv.fullness(0), 2.0 / 8.0), "taken off, what it holds")


func _test_thirst() -> void:
	var v := Vitals.new()
	v.water = 30.0
	v.step(0.0, 20.0 / Vitals.THIRST_PER_DAY, false)
	_check(is_equal_approx(v.water, 10.0) and v.stamina_cap() < Vitals.MAX, "thirst empties water and tires")
	var hp := v.health
	v.step(0.0, 0.5, false)
	_check(v.water == 0.0 and v.health < hp and v.hurt_by == "thirst", "with no water health goes down")
	_check(v.drink(40.0) and v.water == 40.0, "a drink fills water")
	v.water = Vitals.MAX
	_check(not v.drink(10.0), "a full body does not drink")
	var off := Vitals.new()
	off.thirst = false
	off.step(0.0, 3.0, false)
	_check(off.water == 80.0, "with thirst off water stays")
	var hot := Vitals.new()
	var mild := Vitals.new()
	hot.warmth = Vitals.HOT + 5.0
	hot.step(0.0, 0.1, false)
	mild.step(0.0, 0.1, false)
	_check(hot.water < mild.water, "heat makes thirstier")
	var copy := Vitals.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(v.to_dict())))
	_check(copy.water == Vitals.MAX, "water survives a save")
	var w := Survivor.new()
	w.vitals.water = 20.0
	w.give("tools:waterskin_full", 1)
	var at := w.inventory.slots.find_custom(func(st) -> bool: return st != null and st[0] == "tools:waterskin_full")
	_check(w.eat(at) and w.vitals.water == 80.0 and w.inventory.count("tools:waterskin") == 1 and w.inventory.count("tools:waterskin_full") == 0,
		"a full waterskin is drunk and becomes empty")
	_check(Tools.use_of("tools:waterskin_full") == "eat" and Items.get_item("tools:waterskin").fills_to == "tools:waterskin_full",
		"a full waterskin is drunk from the hand, an empty one is filled")


## A varied table (backlog 2н item 5): TABLE_DISHES different dishes (an item's `dish`)
## within TABLE_DAYS of game time give a hearty table: stamina back TABLE_REST times as
## fast, TABLE_GOLD golden health as it begins; it ends as the first of them drops out.
func _test_table() -> void:
	_check(Items.dish("animals:roasted_meat") and not Items.dish("animals:raw_meat") and not Items.dish("plants:raspberry"),
		"roasted meat is a dish, raw meat and berries are not")
	var v := Vitals.new()
	_check(not v.eat_dish("a", 100.0) and not v.eat_dish("b", 200.0) and v.table == 0.0 and v.table_dishes == 2,
		"two dishes are no table yet")
	_check(not v.eat_dish("a", 300.0) and v.table == 0.0 and v.table_dishes == 2, "the same dish again counts once")
	_check(v.eat_dish("c", 400.0) and is_equal_approx(v.table, 200.0), "a third different one makes it, until the first of them drops out")
	_check(is_equal_approx(v.extra, Vitals.TABLE_GOLD) and v.extra_time >= 200.0, "with a cell of golden health")
	_check(not v.eat_dish("d", 400.0) and is_equal_approx(v.extra, Vitals.TABLE_GOLD) and is_equal_approx(v.table, 300.0),
		"another dish makes it last, gives no more gold")
	var plain := Vitals.new()
	plain.stamina = 10.0
	v.stamina = 10.0
	plain.step(1.0, 0.0, false)
	v.step(1.0, 0.0, false)
	_check(is_equal_approx(v.stamina - 10.0, (plain.stamina - 10.0) * Vitals.TABLE_REST), "stamina comes back faster")
	var copy := Vitals.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(v.to_dict())))
	_check(copy.table_dishes == 4 and is_equal_approx(copy.table, v.table), "the dishes survive a save")
	v.step(300.0, 0.0, false)
	_check(v.table == 0.0 and v.table_dishes == 2, "it ends when fewer than three are remembered")
	var ch := Survivor.new()
	ch.clock = Clock.new()
	for id: String in ["animals:roasted_meat", "plants:raspberry", "animals:smoked_meat", "animals:roasted_meat"]:
		ch.vitals.satiety = 10.0
		ch.inventory.add(id, 1)
		ch.eat(0)
	_check(ch.vitals.table_dishes == 2 and ch.vitals.table == 0.0, "eaten dishes are counted, berries are not")
	ch.vitals.satiety = 10.0
	ch.inventory.add("animals:jerky", 1)
	ch.eat(0)
	var per_second: float = ch.clock.days(1.0)
	_check(ch.vitals.table > 0.0 and ch.vitals.table <= Vitals.TABLE_DAYS / per_second + 0.01, "a third makes a hearty table for a game day")
	var effects := Survivor.new()
	effects.take_effects(ch.effects_now())
	_check(effects.vitals.table > 0.0 and effects.vitals.table_dishes == 3, "the client's copy learns of it")


## A good night (backlog 2н item 4): asleep in a bed under a roof RESTED_SLEEP game days and
## woken by itself, the body has a rested morning (Vitals.rested): work costs RESTED_SHARE
## less stamina for RESTED_DAYS of game time; a bed with no roof or a short nap gives none.
func _test_rested() -> void:
	var v := Vitals.new()
	var plain := Vitals.cost_of("dig") * v._effort()
	v.rested = 10.0
	_check(is_equal_approx(Vitals.cost_of("dig") * v._effort(), plain * (1.0 - Vitals.RESTED_SHARE)), "a rested morning makes work cheaper")
	v.vigor = Vitals.VIGOR_MOST
	v.vigor_time = 10.0
	_check(is_equal_approx(v._effort(), 1.0 - Vitals.VIGOR_MOST), "with a tea of strength, never past VIGOR_MOST")
	v.step(11.0, 0.0, false)
	_check(v.rested == 0.0 and v.vigor == 0.0 and is_equal_approx(v._effort(), 1.0), "it passes")
	v.slept_well = Vitals.RESTED_SLEEP * 0.5
	_check(not v.wake_rested(100.0) and v.rested == 0.0 and v.slept_well == 0.0, "a short nap gives no rested morning")
	v.slept_well = Vitals.RESTED_SLEEP
	_check(v.wake_rested(100.0) and v.rested == 100.0, "a good night does")
	var copy := Vitals.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(v.to_dict())))
	_check(copy.rested == 100.0, "a rested morning survives a save")
	var w := WorldData.new(8, Vector2i(16, 16))
	for z in 16:
		for x in 16:
			w.set_cell(x, 0, z, Mat.STONE)
	var beds := Placed.new()
	beds.world = w
	beds.read_footprints()
	var bed: Dictionary = beds.put("tools:fur_bedroll", Vector3i(8, 1, 8))
	for roofed: bool in [false, true]:
		if roofed:
			for z in 16:
				for x in 16:
					w.set_cell(x, 4, z, Mat.STONE)
		var ch := Survivor.new()
		ch.world = w
		ch.clock = Clock.new()
		ch.clock.time_of_day = 0.0
		ch.body = Body.new()
		ch.placed = beds
		ch.at = Vector3(4.5, 1.0, 5.5) * WorldData.CELL
		ch.vitals.energy = 10.0
		_check(ch.lie_in(bed) and ch.vitals.asleep, "the body lies down in the bed (roof %s)" % roofed)
		ch.at = ch.back_at
		_check(ch.sleeps_well(ch.at) == roofed, "a good night's sleep only under a roof (%s)" % roofed)
		ch.update(1.0)
		_check((ch.vitals.slept_well > 0.0) == roofed, "the good night is counted (%.5f)" % ch.vitals.slept_well)
		if roofed:
			ch.vitals.slept_well = Vitals.RESTED_SLEEP
		ch.vitals.energy = Vitals.MAX
		ch.clock.time_of_day = 0.5
		ch.update(0.1)
		_check(not ch.vitals.asleep, "rested, the body wakes in the day (%s)" % roofed)
		var want: float = Vitals.RESTED_DAYS / ch.clock.days(1.0)
		_check((ch.vitals.rested > want - 1.0) == roofed and ch.vitals.rested <= want, "a rested morning only after a good night (%.1f)" % ch.vitals.rested)
		if roofed:
			var other := Survivor.new()
			other.take_effects(ch.effects_now())
			_check(absf(other.vitals.rested - ch.vitals.rested) <= 1.0, "the client's copy knows the rested morning")
			_check(BodyState.list(other).any(func(s: Dictionary) -> bool: return s.key == "rested"), "the person tab shows it")


func _test_sleep() -> void:
	var v := Vitals.new()
	v.thirst = false
	v.hunger = false
	v.energy = 30.0
	v.step(0.0, 10.0 / Vitals.TIRE_PER_DAY, false)
	_check(is_equal_approx(v.energy, 20.0) and v.stamina_cap() < Vitals.MAX, "awake the body tires and sleepiness lowers stamina")
	_check(v.sleep(true) == "" and v.asleep, "a sleepy body lies down")
	v.step(0.0, 0.1, false)
	_check(is_equal_approx(v.energy, 20.0 + Vitals.SLEEP_GAIN * 0.1), "asleep, energy comes back")
	v.sleep_rate = 2.0
	v.step(0.0, 0.1, false)
	_check(is_equal_approx(v.energy, 20.0 + Vitals.SLEEP_GAIN * 0.3), "bedding rests faster")
	v.sleep(false)
	v.energy = Vitals.MAX
	_check(v.sleep(true) == "rested" and not v.asleep, "a rested body does not sleep")
	v.energy = 0.0
	_check(v.speed_factor() < 1.0, "with no energy the body walks slowly")
	var off := Vitals.new()
	off.fatigue = false
	off.thirst = false
	off.step(0.0, 3.0, false)
	_check(off.energy == 80.0, "with fatigue off energy stays")
	var swimmer := Vitals.new()
	swimmer.fatigue = false
	var health_was := swimmer.health
	var stamina_was := swimmer.stamina
	swimmer.step(600.0, 0.0, true)
	_check(swimmer.stamina == stamina_was and swimmer.health == health_was, "with fatigue off a swimmer neither tires nor drowns")
	_check(swimmer.spend("dig") and swimmer.stamina == stamina_was, "with fatigue off work costs no stamina")
	var copy := Vitals.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(v.to_dict())))
	_check(copy.energy == 0.0, "energy survives a save")
	var w := WorldData.new(8, Vector2i(16, 16))
	for z in 16:
		for x in 16:
			w.set_cell(x, 0, z, Mat.STONE)
	var ch := Survivor.new()
	ch.world = w
	ch.clock = Clock.new()
	ch.body = Body.new()
	ch.at = Vector3(4.5, 1.0, 5.5) * WorldData.CELL
	var plain := ch.sleep_rate(ch.at)
	ch.give("tools:fur_bedroll", 1)
	_check(is_equal_approx(ch.sleep_rate(ch.at), plain), "bedding in the bag does not count")
	var beds := Placed.new()
	beds.world = w
	beds.read_footprints()
	ch.placed = beds
	# A bed with a canopy is lain in on its mattress, under the cloth, and still asks for the room its posts take.
	var canopy := beds.put("tools:canopy_bed", Vector3i(2, 1, 11))
	var lies := beds.lying_spot(canopy)
	_check(lies.y > 1.4 * WorldData.CELL and lies.y < 1.8 * WorldData.CELL and is_same(beds.bed_under(lies), canopy),
		"the body lies on the mattress of a canopy bed, not on its canopy: %s" % (lies / WorldData.CELL))
	_check(beds.volume_of("tools:canopy_bed", Vector3i.ZERO, 0).size() == 12 and beds.volume_of("tools:wooden_bed", Vector3i.ZERO, 0).size() == 4,
		"its posts take three cells up, a plain bed one")
	beds.take_away(canopy)
	var bed: Dictionary = beds.put("tools:fur_bedroll", Vector3i(8, 1, 8))
	_check(Placed.is_bed(bed) and not Placed.is_bed(beds.put("tools:workbench", Vector3i(12, 1, 12))), "a bedroll set down is a bed")
	ch.vitals.energy = Vitals.MAX
	_check(not ch.lie_in(bed) and ch.back_at == Vector3.ZERO and not ch.vitals.asleep and beds.things.has(bed),
		"a rested body does not lie down, and the bed stays (taken up in the build mode)")
	ch.vitals.energy = 10.0
	_check(ch.lie_in(bed) and ch.vitals.asleep, "a sleepy body lies down in the bed")
	var spot := beds.lying_spot(bed)
	_check(ch.back_at == spot and spot.y > 1.0 * WorldData.CELL and spot.y < 1.5 * WorldData.CELL
		and is_equal_approx(spot.x, 9.0 * WorldData.CELL), "the body is put on top of the bed's middle")
	_check(is_equal_approx(ch.sleep_rate(spot), plain * 2.0) and beds.bed_under(ch.at).is_empty(),
		"lying in the bed rests by its bedding, not beside it")
	ch.vitals.sleep(false)
	ch.back_at = Vector3.ZERO
	ch.at = Vector3(4.5, 1.0, 5.5) * WorldData.CELL
	_check(ch.sleep(true) and ch.vitals.asleep and ch.back_at == spot, "the sleep button takes the body to a bed near")
	ch.vitals.sleep(false)
	ch.back_at = Vector3.ZERO
	ch.at = Vector3(0.5, 1.0, 0.5) * WorldData.CELL
	_check(ch.sleep(true) and ch.vitals.asleep and ch.back_at == Vector3.ZERO,
		"a bed further than %d cells is left: the body sleeps where it is" % Survivor.BED_REACH)
	ch.vitals.sleep(false)
	# A wall between: the bed is not reached through it (2026-12-03 audit GAME-102).
	for z in 16:
		for y in [1, 2]:
			w.set_cell(6, y, z, Mat.STONE)
	ch.back_at = Vector3.ZERO
	ch.at = Vector3(4.5, 1.0, 5.5) * WorldData.CELL
	_check(ch.sleep(true) and ch.vitals.asleep and ch.back_at == Vector3.ZERO,
		"with a wall between, the sleep button leaves the body where it is")
	ch.vitals.sleep(false)
	_check(not ch.lie_in(bed) and not ch.vitals.asleep and ch.back_at == Vector3.ZERO, "nor does a bed take it through the wall")
	var stool: Dictionary = beds.put("tools:stool", Vector3i(7, 1, 4))
	_check(not ch.sit_on(stool, 0.0) and ch.back_at == Vector3.ZERO, "nor a seat")
	for z in 16:
		for y in [1, 2]:
			w.set_cell(6, y, z, Mat.AIR)
	_check(ch.sit_on(stool, 0.0) and ch.back_at != Vector3.ZERO, "the wall gone, the seat is sat on")
	ch.gesture = ""
	ch.vitals.sleep(false)
	ch.at = spot
	ch.vitals.energy = Vitals.MAX - 1.0
	ch.vitals.asleep = true
	ch.clock.time_of_day = 0.5
	ch.update(1.0)
	_check(not ch.vitals.asleep, "rested by day, the body wakes")
	var s := Session.new(w, null, Clock.new(), Rules.new(), Placed.new())
	s.players = [ch]
	_check(s.sleep_speed() == 1.0, "awake players keep time")
	ch.vitals.asleep = true
	_check(s.sleep_speed() == Session.SLEEP_SPEED, "with everyone asleep the night goes by fast")
	_check(s.sleepers() == [1, 1, []], "one player asleep of one")
	ch.vitals.asleep = false
	_check(s.sleepers()[0] == 0 and s.sleepers()[1] == 1 and s.sleepers()[2].size() == 1, "an awake player is counted and named")


func _test_vitals() -> void:
	var v := Vitals.new()
	v.thirst = false
	v.satiety = 30.0
	v.step(0.0, 20.0 / Vitals.HUNGER_PER_DAY, false)
	_check(is_equal_approx(v.satiety, 10.0) and v.health == Vitals.MAX, "hunger empties satiety over game days")
	v.hunger = false
	v.step(0.0, 5.0, false)
	_check(is_equal_approx(v.satiety, 10.0), "with hunger off satiety stays")
	v.hunger = true
	v.step(0.0, 0.5, false)
	_check(v.health < Vitals.MAX and v.hurt_by == "hunger", "only starving hurts")
	_check(v.stamina_cap() < Vitals.MAX, "hunger lowers stamina")
	_check(v.eat(40.0) and v.satiety == 40.0, "food fills satiety")
	v.satiety = Vitals.MAX
	_check(not v.eat(5.0), "a full character does not eat")
	v.health = 50.0
	_check(v.heal(Items.heal("plants:bandage")) and v.health > 50.0 and Tools.use_of("plants:bandage") == "heal", "a bandage heals")
	v.health = Vitals.MAX
	_check(not v.heal(10.0), "a bandage is not used up on a healthy body")
	v.health = 60.0
	var h := v.health
	v.step(0.0, 0.2, false)
	_check(v.health > h, "a well fed body heals")
	v.stamina = 2.0
	_check(not v.spend("chop") and v.stamina == 2.0, "a tired body cannot chop a tree")
	v.step(1.0, 0.0, false)
	_check(v.stamina > 2.0 and v.speed_factor() < 1.0 or v.stamina >= Vitals.TIRED, "stamina comes back at rest")
	v.stamina = 0.0
	h = v.health
	v.step(1.0, 0.0, true)
	_check(v.health < h and v.hurt_by == "water", "a swimmer out of breath loses health")
	v.health = 0.0
	_check(v.is_dead(), "no health is death")
	v.revive(0.5)
	_check(v.health == Vitals.MAX * 0.5 and v.stamina == Vitals.MAX, "a revived body starts afresh")
	var copy := Vitals.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(v.to_dict())))
	_check(copy.health == v.health and copy.satiety == v.satiety, "the body survives a save as JSON")


## «Что нового» shows when each change was merged, in the device's time zone.
func _test_changes() -> void:
	var menu: GDScript = load("res://src/client/ui/settings/settings_menu.gd")
	var bias: int = Time.get_time_zone_from_system().get("bias", 0)
	var shown: String = menu.merged_at({"merged": "2026-10-23T18:32:05Z", "date": "2026-10-23"})
	var want := Time.get_datetime_string_from_unix_time(
		Time.get_unix_time_from_datetime_string("2026-10-23T18:32:05") + bias * 60, true).left(16)
	_check(shown == want and shown.length() == 16, "a change shows the date and time it was merged")
	_check(menu.merged_at({"date": "2026-10-22"}) == "2026-10-22", "an older build shows the date alone")
	# A change is shown in the game's language, else in English, else as written first.
	var both := {"text": "Первое", "texts": {"ru": "Первое", "en": "First", "de": "Erstes"}}
	var code := Lang.code
	Lang.code = "de"
	var in_de: String = menu.change_text(both)
	Lang.code = "fr"
	var in_fr: String = menu.change_text(both)
	Lang.code = "ru"
	var in_ru: String = menu.change_text(both)
	Lang.code = code
	_check(in_de == "Erstes" and in_fr == "First" and in_ru == "Первое", "a change shows in the game's language, else English")
	_check(menu.change_text({"text": "Старое"}) == "Старое", "an old change with one text shows it")
	# The page makes its changes a step at a time as it is scrolled, not all 500 at once.
	var screen := Control.new()
	var page: Control = menu.new(null)
	screen.add_child(page)
	page._ready()
	var many := []
	for i in 2 * menu.CHANGES_STEP + 5:
		many.append({"pr": 500 - i / 3, "date": "2026-11-04", "kind": "new", "text": "change %d" % i})
	page.page = "changes"
	page._add_changes(many)
	var made := func() -> int: return page.list.get_children().filter(func(c: Node) -> bool: return c is HBoxContainer).size()
	_check(made.call() == menu.CHANGES_STEP and page._changes_left.size() == menu.CHANGES_STEP + 5,
		"the changes page makes the first step of changes")
	page._more_changes()
	page._more_changes()
	_check(made.call() == many.size() and page._changes_left.is_empty(), "scrolling makes the rest, a step at a time")
	screen.free()


## A character dies without the client: the bag goes into a sack on the ground where
## they fell, the death is kept in the save, and they come back with half their health.
func _test_death() -> void:
	var w := WorldData.new(8, Vector2i(16, 16))
	for z in 16:
		for x in 16:
			w.set_cell(x, 0, z, Mat.STONE)
	var ch := Survivor.new()
	ch.world = w
	ch.clock = Clock.new()
	ch.body = Body.new()
	ch.at = Vector3(4.5, 1.0, 5.5) * WorldData.CELL
	ch.update(0.1)
	ch.clock.time_of_day += 0.25
	ch.at = Vector3(5.5, 1.0, 5.5) * WorldData.CELL
	ch.update(0.1)
	ch.give("resources:branch", 3)
	_check(ch.act("dig") and ch.act("dig"), "the character digs twice")
	ch.vitals.satiety = 0.0
	ch.vitals.health = 0.0
	ch.update(0.1)
	var sack: Array = []
	for d: Array in w.drops.get(WorldData.chunk_key(5, 5), []):
		if d[0] == Items.SACK:
			sack = d
	_check(ch.is_dead() and ch.inventory.count("resources:branch") == 0 and not sack.is_empty()
		and ch.death.lost == [["resources:branch", 3]] and ch.death.cause == "hunger", "a death leaves the bag in a sack where they fell")
	_check(ch.sacks.size() == 1 and ch.sacks[0].is_equal_approx(sack[1]), "the character knows where the sack lies (the maps mark it)")
	WorldActions.new(w, ch.clock, Rules.new()).pick_up_near(ch)
	_check(ch.inventory.is_empty() and w.drops.get(WorldData.chunk_key(5, 5), []).has(sack),
		"the dead do not take their sack back by themselves")
	var again := Survivor.new()
	again.from_dict(JSON.parse_string(JSON.stringify(ch.to_dict())))
	_check(ch.fell_at.is_equal_approx(Vector3(5.5, 1.0, 5.5) * WorldData.CELL) and again.fell_at.is_equal_approx(ch.fell_at),
		"the place of the last death is kept, in the save too")
	_check(again.is_dead() and again.death.lost == [["resources:branch", 3]] and again.sacks.size() == 1
		and again.sacks[0].is_equal_approx(sack[1]), "the death and the sack's place are kept in the save")
	var lived: Dictionary = ch.death.life
	_check(is_equal_approx(lived.walked, WorldData.CELL) and lived.dug == 2.0 and lived.got == 3.0
		and absf(lived.days - 0.25) < 0.01 and ch.death.deaths == 1, "the death screen knows what the life did")
	_check(again.death.life.dug == 2.0 and again.deaths == 1 and absf(again.best_days - 0.25) < 0.01,
		"and the statistics are kept in the save")
	ch.revive(Vector3(2.5, 1.0, 2.5) * WorldData.CELL)
	_check(not ch.is_dead() and is_equal_approx(ch.vitals.health, Vitals.MAX * Survivor.REVIVE_HEALTH) and ch.back_at.x > 0.0,
		"and they come back with half their health at the respawn point")
	_check(ch.life.is_empty() and ch.deaths == 1, "a new life counts from nothing")
	# Between two steps a blow takes the last of the health: well fed, by a fire or with a poultice on, they die of it.
	var struck := Survivor.new()
	struck.clock = ch.clock
	struck.body = Body.new()
	struck.vitals.health = 10.0
	struck.vitals.mend(30.0, 10.0)
	struck.vitals.wound(20.0, "player:x")
	struck.update(0.05)
	_check(struck.is_dead() and struck.death.cause == "player:x", "a blow that takes the last of the health kills the well fed too")
	_check(ch.fell_at.is_finite(), "and the place of the last death is not forgotten")
	ch.at = sack[1]
	WorldActions.new(w, ch.clock, Rules.new()).pick_up_near(ch)
	_check(ch.inventory.count("resources:branch") == 3 and ch.sacks.is_empty(), "the sack taken back is no longer marked")
	# What lies at the feet flies into the bag only as far as the weight limit goes, so
	# digging with the button held does not leave the body too heavy to jump.
	ch.at = ch.back_at
	var heap := Vector3(ch.at.x, 1.0 * WorldData.CELL, ch.at.z)
	w.heap_drop("resources:stone", heap, 30, 0.0)
	WorldActions.new(w, ch.clock, Rules.new()).pick_up_near(ch)
	var left := 0
	for d: Array in w.drops.get(WorldData.chunk_key(floori(heap.x / WorldData.CELL), floori(heap.z / WorldData.CELL)), []):
		left += WorldActions.count(d) if d[0] == "resources:stone" else 0
	_check(ch.inventory.count("resources:stone") > 0 and not ch.inventory.overloaded() and left > 0
		and ch.inventory.count("resources:stone") + left == 30, "things are taken up by themselves only up to the weight limit")
	WorldActions.new(w, ch.clock, Rules.new()).pick_up_near(ch, WorldActions.PICKUP_ALL, true)
	_check(ch.inventory.count("resources:stone") == 30 and ch.inventory.overloaded(), "or past it when the setting says so")
	ch.inventory.take_all()
	var spot := Vector3(ch.at.x, 1.0 * WorldData.CELL, ch.at.z)
	var food := ""
	for id: String in Items.IDS:
		if Items.food(id) > 0.0 and food == "":
			food = id
	w.heap_drop("core:stick", spot, 2, 0.0)
	w.heap_drop("resources:branch", spot, 2, 0.0)
	w.heap_drop(food, spot, 1, 0.0)
	ch.inventory.add("resources:branch", 1)
	var acts := WorldActions.new(w, ch.clock, Rules.new())
	acts.pick_up_near(ch, WorldActions.PICKUP_NONE)
	_check(ch.inventory.count("resources:branch") == 1 and ch.inventory.count(food) == 0, "pickup «ничего» takes nothing")
	acts.pick_up_near(ch, WorldActions.PICKUP_FOOD)
	_check(ch.inventory.count(food) == 1 and ch.inventory.count("resources:branch") == 1, "pickup «еду» takes only food")
	acts.pick_up_near(ch, WorldActions.PICKUP_KNOWN)
	_check(ch.inventory.count("resources:branch") == 3 and ch.inventory.count("core:stick") == 0,
		"pickup «что есть» takes only what the bag already has")
	w.heap_drop("resources:branch", spot, 2, 0.0)
	acts.pick_up_near(ch, WorldActions.PICKUP_ALL, false, ["resources:branch", "core:stick"])
	_check(ch.inventory.count("resources:branch") == 3 and ch.inventory.count("core:stick") == 0,
		"things marked «Не подбирать» are left lying in every mode")
	acts.pick_up_near(ch, WorldActions.PICKUP_ALL)
	_check(ch.inventory.count("core:stick") == 2 and ch.inventory.count("resources:branch") == 5,
		"pickup «всё» takes the rest")
	_test_pickup_full(w, ch)
	_test_pickup_tapped(w, ch)


## The thing tapped in a heap goes into the bag's last free slot, wherever in the heap it lies (main's run of #2036: a
## moose fell on a heap thrown away, which filled the bag before its carcass at every try).
func _test_pickup_tapped(w: WorldData, ch: Survivor) -> void:
	const HEAP := ["resources:branch", "tools:arrow", "tools:stool", "core:stick"]
	var at := Vector3(ch.at.x, 1.0 * WorldData.CELL, ch.at.z)
	var key := WorldData.chunk_key(floori(at.x / WorldData.CELL), floori(at.z / WorldData.CELL))
	var acts := WorldActions.new(w, ch.clock, Rules.new())
	for i in HEAP.size():
		ch.inventory.take_all()
		while ch.inventory.slots.count(null) > 1:
			ch.inventory.add("resources:stone", Items.stack_size("resources:stone"))
		w.drops.erase(key)
		for id: String in HEAP:
			w.add_drop(id, at, 0.0, 1)
		_check(acts.pick_up(ch, key, i) and ch.inventory.count(HEAP[i]) == 1 and w.drops[key].size() == HEAP.size() - 1,
			"thing %d of a heap, tapped, is the one that takes the last slot (%s)" % [i, ch.inventory.slots.back()])
	ch.inventory.take_all()
	w.drops.erase(key)


## What the bag has no room for is left lying without a try at every pickup, and a bag too heavy is told once while the
## thing lies near (user 2026-12-26: arrows lying about).
func _test_pickup_full(w: WorldData, ch: Survivor) -> void:
	const STOOL := "tools:stool"
	const ARROW := "tools:arrow"
	var anns := Marks.join(STOOL, "", "Ann")
	ch.inventory.take_all()
	ch.inventory.add(STOOL, 1, 0, null, Inventory.NORMAL, anns)
	while ch.inventory.slots.has(null):
		ch.inventory.add("resources:stone", Items.stack_size("resources:stone"))
	var at := Vector3(ch.at.x, 1.0 * WorldData.CELL, ch.at.z)
	var key := WorldData.chunk_key(floori(at.x / WorldData.CELL), floori(at.z / WorldData.CELL))
	w.drops.erase(key)
	var bobs := w.add_drop(STOOL, at, 0.0, {"n": 1, "text": Marks.join(STOOL, "", "Bob")})
	w.add_drop(ARROW, at, 0.0, 1)
	var acts := WorldActions.new(w, ch.clock, Rules.new())
	var redrawn := []
	acts.drops_changed.connect(func(k: Vector2i) -> void: redrawn.append(k))
	ch.said.clear()
	ch._nagged.clear()
	for i in 3:
		acts.pick_up_near(ch, WorldActions.PICKUP_ALL, true)
	_check(redrawn.is_empty() and ch.said.is_empty() and is_same(w.drops[key][0], bobs),
		"what joins no stack of a full bag is not tried at every pickup (%s, %s)" % [redrawn, ch.said])
	_check(not acts.pick_up(ch, key, 0) and ch.said.size() == 1, "a tap on it says the bag is full (%s)" % [ch.said])
	w.add_drop(STOOL, at, 0.0, {"n": 1, "text": anns})
	acts.pick_up_near(ch, WorldActions.PICKUP_ALL, true)
	_check(ch.inventory.count(STOOL) == 2 and w.drops[key].size() == 2, "one of the same maker still joins its stack")
	# Room in the slots, but the bag is as heavy as it may be.
	ch.inventory.slots[ch.inventory.slots.size() - 1] = null
	_check(ch.inventory.overloaded(), "the bag is too heavy")
	ch.said.clear()
	for i in 3:
		# As if NAG_INTERVAL had gone by between them.
		ch._nagged.clear()
		acts.pick_up_near(ch)
	_check(ch.said.size() == 1 and ch.inventory.count(ARROW) == 0, "an arrow too heavy for the bag is told of once (%s)" % [ch.said])
	var stood := ch.at
	ch.at += Vector3(5.0, 0.0, 0.0)
	acts.pick_up_near(ch)
	ch.at = stood
	ch._nagged.clear()
	acts.pick_up_near(ch)
	_check(ch.said.size() == 2, "and once more on coming back to it (%s)" % [ch.said])
	ch.inventory.take_all()
	acts.pick_up_near(ch)
	_check(ch.inventory.count(ARROW) == 1, "with room for it the arrow is taken")


## What a death takes is the world's rule (Rules.death_loss, backlog 2р item 4): the bag, nothing at all, or what
## is worn too, which goes back onto its owner as they take their sack.
func _test_death_loss() -> void:
	_check(Rules.new().to_dict().death_loss == "bag" and Rules.of({"death_loss": "all"}).death_loss == "all"
		and Rules.of({"death_loss": "life"}).death_loss == "bag" and Rules.of({"death_loss": 7}).death_loss == "bag",
		"a death takes the bag unless the rule says otherwise; an unknown word changes nothing")
	var w := WorldData.new(8, Vector2i(16, 16))
	for z in 16:
		for x in 16:
			w.set_cell(x, 0, z, Mat.STONE)
	var key := WorldData.chunk_key(5, 5)
	var fallen := func(loss: String) -> Survivor:
		var one := Survivor.new()
		one.world = w
		one.clock = Clock.new()
		one.body = Body.new()
		one.placed = Placed.new()
		one.placed.world = w
		one.placed.read_footprints()
		one.rules = Rules.of({"death_loss": loss})
		one.at = Vector3(5.5, 1.0, 5.5) * WorldData.CELL
		one.inventory.put_on(["tools:canvas_backpack", 1])
		one.inventory.put_on(["tools:grass_cape", 1, 0, null, 70])
		for i in 3:
			one.inventory.slots[i * 12] = ["resources:stone", 20]
		var shop := Workshop.new(one, one.placed, Rules.new())
		one.set_meta("shop", shop)
		one.inventory.add("resources:fiber", 3)
		shop.queue.add(Crafting.get_recipe("materials:cord"), one.inventory)
		one.vitals.satiety = 0.0
		one.vitals.health = 0.0
		one.update(0.1)
		return one
	# Nothing: the bag, what is worn and the queue stay, a cross stands at once.
	var kept: Survivor = fallen.call("nothing")
	_check(kept.is_dead() and kept.inventory.count("resources:stone") == 60 and kept.inventory.gear.size() == 2
		and not kept.get_meta("shop").queue.jobs.is_empty() and w.drops.get(key, []).is_empty() and kept.sacks.is_empty()
		and kept.death.lost.is_empty() and kept.death.loss == "nothing" and kept.death.sack == null,
		"a death that takes nothing leaves the bag, what is worn and the craft queue, and no sack")
	_check(kept.placed.things.any(func(t: Dictionary) -> bool: return Placed.is_grave(t)), "a cross stands there at once")
	# The bag: what is worn stays on, the queue's things are in the sack.
	var bare: Survivor = fallen.call("bag")
	var sack: Array = w.drops[key][0]
	_check(bare.death.loss == "bag" and bare.inventory.is_empty() and bare.inventory.gear.size() == 2 and sack[3].size() == 4
		and bare.get_meta("shop").queue.jobs.is_empty() and not bare.death.has("worn") and not sack[5].has("worn"),
		"by default the bag and the queue go into the sack, what is worn stays on")
	w.take_drop(key, 0)
	# All: what is worn lies first in the sack, the dead are seen in it still.
	var lost: Survivor = fallen.call("all")
	sack = w.drops[key][0]
	_check(lost.death.loss == "all" and lost.inventory.gear.is_empty() and lost.inventory.slots.size() == Inventory.SLOTS
		and sack[3].size() == 6 and sack[3][0] == ["tools:grass_cape", 1, 0, null, 70] and sack[3][1] == ["tools:canvas_backpack", 1]
		and lost.death.lost.slice(0, 2) == [["tools:grass_cape", 1], ["tools:canvas_backpack", 1]]
		and lost.death.worn.gear == {"back": "tools:canvas_backpack", "body": "tools:grass_cape"},
		"a death that takes all puts what is worn into the sack first (%s)" % [sack[3]])
	var again := Survivor.new()
	again.from_dict(JSON.parse_string(JSON.stringify(lost.to_dict())))
	_check(again.death.worn == lost.death.worn and again.death.loss == "all", "what they fell in is kept in the save")
	again.from_dict({"death": {"cause": "cold", "worn": {"gear": 5}}})
	_check(again.is_dead() and not again.death.has("worn"), "and a broken record of it is left out")
	# Another takes them into the bag; their owner is dressed, the backpack first, so all of it fits.
	var acts := WorldActions.new(w, lost.clock, Rules.new())
	var spare: Array = sack.duplicate(true)
	spare[5].by = 7
	var other := Survivor.new()
	other.at = sack[1]
	acts._take(other, spare)
	_check(other.inventory.gear.is_empty() and other.inventory.count("tools:canvas_backpack") == 1, "another's things go into the bag, not on")
	lost.revive(sack[1])
	lost.at = sack[1]
	for i in Inventory.SLOTS:
		lost.inventory.slots[i] = ["resources:branch", 20]
	acts.pick_up_near(lost)
	_check(lost.inventory.gear.get("back") == "tools:canvas_backpack" and lost.inventory.gear_quality().get("body") == 70
		and lost.inventory.count("resources:stone") == 60 and lost.inventory.count("resources:fiber") == 3
		and w.drops.get(key, []).is_empty() and lost.sacks.is_empty(),
		"their owner takes them back onto the body, and with the backpack on again the rest fits a full bag")
	# Put into another's clothes meanwhile, theirs go into the bag; the cross keeps none of it.
	w.add_drop(Items.SACK, sack[1], 0.0, [["tools:grass_cape", 1]], 0.5, {"name": "", "worn": ["tools:grass_cape"], "by": 0})
	lost.inventory.slots[0] = null
	acts.pick_up_near(lost)
	_check(lost.inventory.slots[0] == ["tools:grass_cape", 1], "a body slot taken already leaves the thing to the bag")
	w.add_drop(Items.SACK, sack[1], 0.0, [["tools:grass_cape", 1]], 0.5, {"name": "", "worn": ["tools:grass_cape"], "by": 3, "safe": 0.1})
	_check(acts.expire_sacks(1.0, [lost]) == [[sack[1], {"name": ""}, 3]], "the cross says neither whose the sack was nor what of it was worn")


## Food spoils with game time, stacks of it join at their age together, cold and a roof
## slow it, and what has gone off turns into rot; a tool's wear is not freshness.
func _test_spoil() -> void:
	var meat := "animals:raw_meat"
	var days := Items.spoils(meat)
	_check(days > 0.0 and Items.rots_to(meat) == "core:rot", "raw meat spoils into rot")
	var inv := Inventory.new()
	inv.add(meat, 2)
	_check(inv.freshness(0) == 1.0 and inv.freshness(1) == -1.0, "fresh meat is fresh; an empty slot is no food")
	inv.spoil(days * 0.5)
	_check(absf(inv.freshness(0) - 0.5) < 0.01 and inv.worn(0) == 0, "half its days later it is half fresh, and not worn")
	inv.add(meat, 2)
	_check(inv.slots[0][1] == 4 and absf(inv.freshness(0) - 0.75) < 0.01, "fresh meat joins the stack at the age of both")
	var copy := Inventory.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(inv.to_dict())))
	_check(absf(copy.freshness(0) - 0.75) < 0.01, "how fresh it is is saved")
	var cold := Inventory.new()
	cold.add(meat, 1)
	cold.spoil(days * 0.5, Inventory.spoil_rate(true, true))
	_check(absf(cold.freshness(0) - 1.0 + 0.5 * Inventory.WINTER_RATE * Inventory.ROOF_RATE) < 0.01,
		"in a winter cellar it keeps much longer")
	inv.add("tools:stone_axe", 1)
	inv.spoil(days)
	_check(inv.count(meat) == 0 and inv.count("core:rot") == 4 and inv.count("tools:stone_axe") == 1,
		"gone off, the meat is rot; the axe is untouched")
	var tiny := Inventory.new()
	tiny.add(meat, 1)
	_check(not tiny.spoil(Inventory.SPOIL_STEP * 0.5) and tiny.freshness(0) == 1.0, "a moment is gathered, not put on at once")


## A fall past Vitals.FALL_SAFE levels hurts by its height from the ground last stood on,
## a jump does not add to it, deep water takes it all and shallow water half, and a
## teleport or a new life starts the count again.
func _test_fall() -> void:
	var w := WorldData.new(16, Vector2i(16, 16))
	for z in 16:
		for x in 16:
			w.set_cell(x, 0, z, Mat.STONE)
	for y in range(1, 9):
		w.set_cell(2, y, 2, Mat.STONE)
	w.set_cell(12, 1, 12, Mat.WATER)
	for y in range(1, 3):
		w.set_cell(12, y, 2, Mat.WATER)
	var ch := Survivor.new()
	ch.world = w
	ch.clock = Clock.new()
	ch.body = Body.new()
	ch.body.world = w
	var drop := func(from: Vector3, to: Vector3) -> float:
		ch.vitals.health = Vitals.MAX
		ch.forget_fall()
		ch.at = from * WorldData.CELL
		ch.update(0.05)
		# Off the edge and over in short steps, then down a level a step, as a body
		# falls (not a teleport).
		var over := Vector3(to.x, from.y, to.z)
		for k in range(1, 21):
			ch.at = from.lerp(over, k / 20.0) * WorldData.CELL
			ch.update(0.05)
		var y := from.y
		while y > to.y:
			y = maxf(to.y, y - 1.0)
			ch.at = Vector3(to.x, y, to.z) * WorldData.CELL
			ch.update(0.05)
		ch.update(0.05)
		return Vitals.MAX - ch.vitals.health
	_check(drop.call(Vector3(2.5, 7.0, 2.5), Vector3(4.5, 1.0, 4.5)) == 0.0, "a fall of 6 levels does not hurt")
	var hurt: float = drop.call(Vector3(2.5, 9.0, 2.5), Vector3(4.5, 1.0, 4.5))
	_check(absf(hurt - (8.0 - Vitals.FALL_SAFE) * Vitals.FALL_PER_LEVEL) < 0.5 and ch.vitals.hurt_by == "fall",
		"a fall of 8 levels hurts for the 2 past the safe 6 (%.0f)" % hurt)
	_check(drop.call(Vector3(2.5, 9.0, 2.5), Vector3(12.5, 1.0, 2.5)) == 0.0, "deep water takes the whole fall")
	var soft: float = drop.call(Vector3(2.5, 9.0, 2.5), Vector3(12.5, 1.0, 12.5))
	_check(absf(soft - hurt * 0.5) < 0.5, "shallow water takes half of it (%.0f)" % soft)
	ch.vitals.falls = false
	_check(drop.call(Vector3(2.5, 9.0, 2.5), Vector3(4.5, 1.0, 4.5)) == 0.0, "with the test switch off a fall hurts not")
	ch.vitals.falls = true
	ch.body.noclip = true
	_check(drop.call(Vector3(2.5, 9.0, 2.5), Vector3(4.5, 1.0, 4.5)) == 0.0, "the walk through everything falls nowhere")
	ch.body.noclip = false
	_check(drop.call(Vector3(4.5, 1.0, 4.5), Vector3(5.5, 1.0, 5.5)) == 0.0, "nor does the count it left behind hurt")
	ch.vitals.harm = false
	_check(drop.call(Vector3(2.5, 9.0, 2.5), Vector3(4.5, 1.0, 4.5)) == 0.0, "an invulnerable body is not hurt by a fall")
	ch.vitals.wound(30.0, "player:x")
	ch.vitals.burn()
	_check(ch.vitals.health == Vitals.MAX, "nor by a blow or fire")
	ch.vitals.harm = true
	ch.vitals.health = Vitals.MAX
	ch.vitals.burn(0.0)
	var weak := Vitals.MAX - ch.vitals.health
	ch.vitals.health = Vitals.MAX
	ch.vitals.burn(1.0)
	var full := Vitals.MAX - ch.vitals.health
	_check(weak > 0.0 and full > weak * 4.0, "a fire full of fuel burns harder than a dying one (%.1f, %.1f)" % [weak, full])
	ch.vitals.health = Vitals.MAX
	ch.forget_fall()
	ch.at = Vector3(2.5, 9.0, 2.5) * WorldData.CELL
	ch.update(0.05)
	ch.at = Vector3(4.5, 1.0, 4.5) * WorldData.CELL
	ch.update(0.05)
	_check(ch.vitals.health == Vitals.MAX, "a teleport down is no fall")
	ch.at = Vector3(4.5, 1.0, 4.5) * WorldData.CELL
	ch.update(0.05)
	ch.at = Vector3(4.5, 2.4, 4.5) * WorldData.CELL
	ch.update(0.05)
	ch.at = Vector3(4.5, 1.0, 4.5) * WorldData.CELL
	ch.update(0.05)
	_check(ch.vitals.health == Vitals.MAX, "a jump on flat ground is no fall")
	ch.vitals.health = 10.0
	ch.forget_fall()
	ch.at = Vector3(2.5, 9.0, 2.5) * WorldData.CELL
	ch.update(0.05)
	for y in range(8, 0, -1):
		ch.at = Vector3(4.5, float(y), 4.5) * WorldData.CELL
		ch.update(0.05)
	_check(ch.is_dead() and ch.death.cause == "fall" and Lang.t(Survivor.cause_text("fall")[0]) == "You crashed",
		"a long fall kills, and the death screen says so")


## A death's sack lies Character.SACK_DAYS game days and is then gone from the ground
## and from the maps; its day is kept in the save and stays when part of it is taken.
func _test_sack_ends() -> void:
	var w := WorldData.new(8, Vector2i(16, 16))
	for z in 16:
		for x in 16:
			w.set_cell(x, 0, z, Mat.STONE)
	var ch := Survivor.new()
	ch.world = w
	ch.clock = Clock.new()
	ch.body = Body.new()
	ch.at = Vector3(5.5, 1.0, 5.5) * WorldData.CELL
	ch.give("resources:branch", 3)
	ch.vitals.satiety = 0.0
	ch.vitals.health = 0.0
	ch.update(0.1)
	var key := WorldData.chunk_key(5, 5)
	var sack: Array = w.drops[key][0]
	var start: float = ch.clock.now()
	_check(sack[0] == Items.SACK and sack.size() == 6 and is_equal_approx(sack[4], start + Survivor.SACK_DAYS)
		and ch.sack_ends.size() == 1, "a death's sack knows the day it is gone")
	_check(sack[5] is Dictionary and sack[5].name == "" and sack[5].cause == ch.death.cause and sack[5].day == ch.death.day,
		"and who died there, for the cross (%s)" % [sack[5]])
	_check(ch.death.sack_days == Survivor.SACK_DAYS, "the death screen is told how long it lies")
	var again := Survivor.new()
	again.from_dict(JSON.parse_string(JSON.stringify(ch.to_dict())))
	_check(again.sack_ends.size() == 1 and is_equal_approx(again.sack_ends[0], ch.sack_ends[0]), "the day is kept in the save")
	var old := Survivor.new()
	old.from_dict({"sacks": [[1.0, 2.0, 3.0]]})
	_check(old.sacks.size() == 1 and old.sack_ends == [INF], "a sack of an old save stays")
	var acts := WorldActions.new(w, ch.clock, Rules.new())
	acts.expire_sacks(start + 1.0, [ch])
	_check(w.drops.get(key, []).has(sack) and ch.sacks.size() == 1, "after a day the sack still lies")
	ch.revive(Vector3(5.5, 1.0, 5.5) * WorldData.CELL)
	for i in 40:
		if ch.inventory.room_for("resources:branch") == 0:
			break
		ch.inventory.add("resources:stone", 20)
	ch.inventory.add("resources:branch", Items.get_item("resources:branch").stack - 1)
	ch.at = sack[1]
	ch.said.clear()
	acts.pick_up_near(ch)
	var rest: Array = w.drops.get(key, [[""]])[0]
	_check(ch.sacks.size() == 1 and rest[0] == Items.SACK and rest.size() == 6 and rest[4] == sack[4] and rest[5] == sack[5],
		"a sack taken in part keeps its day and who died there")
	var redrawn := []
	var count_redrawn := func(k: Vector2i) -> void: redrawn.append(k)
	acts.drops_changed.connect(count_redrawn)
	for i in 5:
		acts.pick_up_near(ch)
	acts.drops_changed.disconnect(count_redrawn)
	_check(redrawn.is_empty(), "a sack that does not fit is not taken and put back at every pickup (%s)" % [redrawn])
	_check(ch.said.is_empty(), "standing by a sack that does not fit the bag does not say so at every pickup (%s)" % [ch.said])
	_check(not acts.pick_up(ch, key, 0) and not acts.pick_up(ch, key, 0) and ch.said.map(Lang.t) == ["Not everything was taken: the bag is full"],
		"a tap on it says so, but not twice in a row (%s)" % [ch.said])
	var changed := []
	acts.drops_changed.connect(func(k: Vector2i) -> void: changed.append(k))
	var gone: Array = acts.expire_sacks(start + Survivor.SACK_DAYS + 0.01, [ch])
	_check(w.drops.get(key, []).is_empty() and ch.sacks.is_empty() and ch.sack_ends.is_empty() and changed == [key],
		"after two days the sack is gone, and the maps forget it")
	_check(gone.size() == 1 and gone[0][0] == sack[1] and gone[0][1] == sack[5], "the world is told where it lay and who died there")
	var other := Survivor.new()
	other.clock = ch.clock
	other.sacks.append(Vector3.ONE)
	other.sack_ends.append(start)
	other.vitals.health = Vitals.MAX
	other.world = w
	other.body = Body.new()
	other._forget_old_sacks()
	_check(other.sacks.is_empty(), "a sack in a chunk not made is forgotten by the maps on its day too")


## Where a death's sack was once its days are up a cross stands (Placed.put_grave), in
## its cell or the nearest free one; it keeps who died there in the save and tells it
## (DeathWords.grave_text); taken up in the build mode it is gone, the bag gets nothing.
func _test_graves() -> void:
	var w := WorldData.new(8, Vector2i(16, 16))
	for z in 16:
		for x in 16:
			w.set_cell(x, 0, z, Mat.STONE)
	var camp := Placed.new()
	camp.world = w
	camp.read_footprints()
	_check(Items.graves().size() >= 4, "core has four kinds of graves")
	var g := {"name": "Ёж\u202e", "cause": "cold", "day": 7, "days": 2.25, "life": {"walked": 3200.0, "trees": 14.0, "dug": 3.0, "jumps": 40.0}}
	var at := Vector3(5.5, 1.0, 5.5) * WorldData.CELL
	var e: Dictionary = camp.put_grave(at, g)
	_check(not e.is_empty() and e.cell == Vector3i(5, 1, 5) and Placed.is_grave(e) and not Placed.is_sign(e),
		"a cross stands in the sack's cell")
	_check(e.grave.name == "Ёж" and e.grave.day == 7 and e.grave.life.trees == 14.0, "it keeps who died, the name made safe (%s)" % [e.grave])
	_check(e.item in Items.graves() and e.turn == 0, "a grave of one of the kinds, facing the camera (%s, %s)" % [e.item, e.turn])
	var other: Dictionary = camp.put_grave(at, {})
	_check(not other.is_empty() and other.cell != e.cell and absi(other.cell.x - 5) <= 1 and absi(other.cell.z - 5) <= 1
		and other.cell.y == 1, "a second one stands beside it (%s)" % [other.get("cell")])
	var copy := Placed.new()
	copy.world = WorldData.new(8, Vector2i(16, 16))
	copy.read_footprints()
	copy.from_list(JSON.parse_string(JSON.stringify(camp.to_list())))
	_check(copy.at(e.cell).get("grave", {}).get("name") == "Ёж" and copy.at(other.cell).has("grave"), "the save keeps it")
	var text := DeathWords.grave_text(e.grave)
	_check(text.contains("«Ёж»") and text.contains("cold") and text.contains("2 d 6 h") and text.contains("walked 3")
		and text.contains("jumped") and text.contains("chopped") and not text.contains("dug"),
		"it tells who, why, how long, the way walked and the two largest counts (%s)" % text)
	_check(DeathWords.grave_text(Placed.grave_record({})) == "Here lies a traveller",
		"a cross of an old sack or of a world's plan names no one, and no day, life or cause")
	var ch := Survivor.new()
	ch.world = w
	ch.placed = camp
	_check(camp.take_up(ch, e) and camp.at(e.cell).is_empty() and ch.inventory.is_empty() and ch.said == ["[cross_removed]"],
		"taken up it is gone, nothing in the bag")
	var full := WorldData.new(8, Vector2i(16, 16))
	for z in 16:
		for x in 16:
			full.set_cell(x, 0, z, Mat.STONE)
			full.set_cell(x, 1, z, Mat.STONE)
			full.set_cell(x, 2, z, Mat.STONE)
	camp.world = full
	_check(camp.put_grave(at, g).is_empty(), "no cross where there is no room")
	camp.world = w
	var poor := Survivor.new()
	poor.world = w
	poor.placed = camp
	poor.clock = Clock.new()
	poor.body = Body.new()
	poor.at = Vector3(10.5, 1.0, 10.5) * WorldData.CELL
	poor.vitals.satiety = 0.0
	poor.vitals.health = 0.0
	poor.update(0.1)
	var crosses := camp.things.filter(func(t: Dictionary) -> bool: return Placed.is_grave(t))
	_check(poor.is_dead() and w.drops.get(WorldData.chunk_key(10, 10), []).is_empty() and crosses.size() == 2
		and crosses.any(func(t: Dictionary) -> bool: return absi(t.cell.x - 10) <= 1 and absi(t.cell.z - 10) <= 1),
		"a death with an empty bag leaves no sack but a cross at once")


## Coming back after death: at the last bed the character set down, lying in it, before
## their fire and the spawn's campfire; a bed of someone else is not theirs.
func _test_bed_respawn() -> void:
	var w := WorldData.new(8, Vector2i(16, 16))
	for z in 16:
		for x in 16:
			w.set_cell(x, 0, z, Mat.STONE)
	var camp := Placed.new()
	camp.world = w
	camp.read_footprints()
	var ch := Survivor.new()
	ch.world = w
	ch.placed = camp
	ch.home = Vector3(1.0, 1.0, 1.0)
	camp.put("core:campfire", Vector3i(2, 1, 2), {"by": 0})
	camp.put("tools:fur_bedroll", Vector3i(10, 1, 10), {"by": 7})
	ch.find_respawns(camp, null)
	_check(Lang.t(ch.respawn_points()[0][0]) == "At your campfire", "with no bed of their own they come back at their fire")
	var bed: Dictionary = camp.put("tools:fur_bedroll", Vector3i(8, 1, 8), {"by": 0})
	_check(ch.find_respawns(camp, null) and Lang.t(ch.respawn_points()[0][0]) == "At your bed"
		and ch.respawn_points()[0][1] == camp.lying_spot(bed) and Lang.t(ch.respawn_points()[1][0]) == "At your campfire"
		and Lang.t(ch.respawn_points().back()[0]) == "At the starting campfire", "their bed comes first, lying in it")


## A tent (an item's `shelter`) set down is walked into (only its floor is solid), keeps
## the rain off as a roof does and quickens sleep on its hay, but it is no place to come
## back at after death; the hide tent and the canvas one look apart (props of their own).
func _test_tent() -> void:
	var w := WorldData.new(8, Vector2i(16, 16))
	for z in 16:
		for x in 16:
			w.set_cell(x, 0, z, Mat.STONE)
	var camp := Placed.new()
	camp.world = w
	camp.read_footprints()
	_check(Placed.size_of("tools:tent") == 2 and Placed.size_of("tools:hide_tent") == 2
		and Items.get_item("tools:tent").prop != Items.get_item("tools:hide_tent").prop, "the tents take two by two cells, each of its own look")
	var ch := Survivor.new()
	ch.world = w
	ch.placed = camp
	ch.home = Vector3(1.0, 1.0, 1.0)
	camp.put("core:campfire", Vector3i(2, 1, 2), {"by": 0})
	var tent: Dictionary = camp.put("tools:tent", Vector3i(8, 1, 8), {"by": 0})
	_check(not tent.is_empty() and Placed.is_shelter(tent) and Placed.is_bed(tent), "a tent is a shelter and a bed")
	var spot := camp.lying_spot(tent)
	_check(spot.y < (1.0 + 0.5) * WorldData.CELL, "a body lies on the tent's hay, not on its ridge")
	var inside := Vector3(8.5, 1.0, 8.5) * WorldData.CELL
	var outside := Vector3(5.5, 1.0, 5.5) * WorldData.CELL
	_check(not camp.shelter_at(inside).is_empty() and camp.shelter_at(outside).is_empty(), "a body is in the tent over its square")
	_check(ch._roofed(inside) and not ch._roofed(outside), "inside a tent is under a roof")
	_check(is_equal_approx(ch.sleep_rate(inside), ch.ROOF_SLEEP * 1.5) and is_equal_approx(ch.sleep_rate(outside), 1.0),
		"sleep in the tent is as under a roof, and faster on its hay")
	_check(w.blocker_top(8, 1, 8) < 0.5 and w.blocker_top(9, 1, 9) < 0.5, "a body walks into a tent: only its floor is solid")
	ch.find_respawns(camp, null)
	_check(Lang.t(ch.respawn_points()[0][0]) == "At your campfire", "a tent is no place to come back at")


## A poultice gives its health back over its time, even hungry, one at a time; a bandage
## at once.
func _test_poultice() -> void:
	_check(Items.has("plants:poultice") and Items.heal_time("plants:poultice") > 0.0 and Items.heal_time("plants:bandage") == 0.0,
		"the poultice heals over time, the bandage at once")
	var ch := Survivor.new()
	ch.clock = Clock.new()
	ch.body = Body.new()
	ch.vitals.health = 20.0
	ch.vitals.satiety = 0.0
	ch.vitals.hunger = false
	ch.give("plants:poultice", 2)
	var slot := ch.inventory.slots.find(ch.inventory.slots.filter(func(s: Variant) -> bool: return s != null)[0])
	_check(ch.eat(slot) and ch.inventory.count("plants:poultice") == 1 and ch.vitals.health == 20.0,
		"a poultice put on does not heal at once")
	_check(not ch.eat(slot) and ch.inventory.count("plants:poultice") == 1, "a second waits for the first to finish")
	var heal := Items.heal("plants:poultice")
	var t := Items.heal_time("plants:poultice")
	ch.vitals.step(t * 0.5, 0.0, false)
	_check(absf(ch.vitals.health - (20.0 + heal * 0.5)) < 0.5, "half its time gives half its health back, hungry too")
	var copy := Vitals.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(ch.vitals.to_dict())))
	_check(is_equal_approx(copy.mending, ch.vitals.mending), "what a poultice has left is kept in the save")
	ch.vitals.step(t, 0.0, false)
	_check(absf(ch.vitals.health - (20.0 + heal)) < 0.5 and ch.vitals.mending == 0.0, "and then it is done")


## A glowing mushroom brings visions, even to one who is full; they add up to a cap, pass
## with time, are kept in the save and go to the client with the body's state.
func _test_visions() -> void:
	var t := Items.visions("plants:glow_mushroom")
	_check(t > 0.0 and Items.visions("plants:mushroom") == 0.0, "a glowing mushroom brings visions, a plain one does not")
	var ch := Survivor.new()
	ch.clock = Clock.new()
	ch.body = Body.new()
	ch.vitals.satiety = Vitals.MAX
	ch.give("plants:glow_mushroom", 10)
	var slot := ch.inventory.slots.find(ch.inventory.slots.filter(func(s: Variant) -> bool: return s != null)[0])
	_check(ch.eat(slot) and is_equal_approx(ch.vitals.visions, t), "eaten full, and the visions come")
	for i in 9:
		ch.eat(slot)
	_check(ch.vitals.visions == Vitals.VISIONS_MAX, "however many are eaten, they last at most VISIONS_MAX")
	var copy := Vitals.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(ch.vitals.to_dict())))
	_check(is_equal_approx(copy.visions, ch.vitals.visions), "the visions left are kept in the save")
	ch.vitals.step(Vitals.VISIONS_MAX + 1.0, 0.0, false)
	_check(ch.vitals.visions == 0.0, "and pass with time")
	ch.vitals.see_visions(30.0)
	ch.vitals.revive(1.0)
	_check(ch.vitals.visions == 0.0, "death ends them")


## A primrose tea calms, thirsty or not: asleep in its calm, sleep rests faster; it is
## kept in the save and passes. Sleep inside a fairy ring rests faster too, and dreams.
func _test_calm() -> void:
	var t := Items.calm("plants:primrose_tea")
	_check(t > 0.0, "a primrose tea calms")
	var ch := Survivor.new()
	ch.clock = Clock.new()
	ch.body = Body.new()
	ch.vitals.water = Vitals.MAX
	ch.give("plants:primrose_tea", 1)
	var slot := ch.inventory.slots.find(ch.inventory.slots.filter(func(s: Variant) -> bool: return s != null)[0])
	_check(ch.eat(slot) and is_equal_approx(ch.vitals.calm, t), "drunk not thirsty, and the calm comes")
	var copy := Vitals.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(ch.vitals.to_dict())))
	_check(is_equal_approx(copy.calm, t), "the calm left is kept in the save")
	var a := Vitals.new()
	var b := Vitals.new()
	a.energy = 20.0
	b.energy = 20.0
	a.asleep = true
	b.asleep = true
	b.calm_down(100.0)
	a.step(1.0, 0.01, false)
	b.step(1.0, 0.01, false)
	_check(b.energy - 20.0 > (a.energy - 20.0) * 1.4, "asleep in its calm, sleep rests faster")
	b.step(Vitals.CALM_MAX, 0.0, false)
	_check(b.calm == 0.0, "and the calm passes")
	var ring := Vector3.ZERO
	for i in 4900:
		ring = Grass.fairy_ring((i % 70) * Grass.RING_GRID, (i / 70) * Grass.RING_GRID)
		if ring.z > 0.0:
			break
	var inside := Vector3(ring.x, 5.0, ring.y) * WorldData.CELL
	var outside := Vector3(ring.x + ring.z + 3.0, 5.0, ring.y) * WorldData.CELL
	_check(ch.in_fairy_ring(inside) and not ch.in_fairy_ring(outside)
		and ch.sleep_rate(inside) > ch.sleep_rate(outside), "asleep inside a fairy ring, sleep rests faster")


## What acts on the body for the person tab's state (Protocol.EFFECTS): the server's
## character gives its timed effects, what gave them and the weather's parts; a copy takes
## them, and the state's list shows each, helping or hindering, with nothing for a plain body.
func _test_effects() -> void:
	var ch := Survivor.new()
	ch.clock = Clock.new()
	ch.body = Body.new()
	ch.vitals.water = Vitals.MAX
	ch.vitals.satiety = 10.0
	_check(BodyState.list(ch).filter(func(s: Dictionary) -> bool: return s.kind == BodyState.BAD).size() == 1, "hungry: one thing hinders")
	ch.give("plants:thyme_tea", 1)
	ch.give("animals:roasted_meat", 1)
	for id: String in ["plants:thyme_tea", "animals:roasted_meat"]:
		ch.eat(ch.inventory.slots.find(ch.inventory.slots.filter(func(s: Variant) -> bool: return s != null and s[0] == id)[0]))
	_check(ch.sources.get("warm", "") == "plants:thyme_tea" and ch.sources.get("gold", "") == "animals:roasted_meat",
		"what gave each effect is noted: %s" % [ch.sources])
	ch.felt = [-3.0, 12.4, 4.6, true, 16.0, false, 4.0]
	ch.vitals.wet = 0.5
	var told: Array = ch.effects_now()
	var copy := Survivor.new()
	copy.take_effects(JSON.parse_string(JSON.stringify(told)))
	# Golden health itself comes by VITALS.
	copy.vitals.extra = ch.vitals.extra
	_check(JSON.stringify(copy.effects_now()) == JSON.stringify(told),
		"a copy takes what the server tells: %s / %s" % [copy.effects_now(), told])
	_check(copy.vitals.tea_heat_time > 0.0 and copy.sources.gold == "animals:roasted_meat" and copy.felt.size() == Survivor.FELT_PARTS,
		"the copy has the tea's time, the meat and the weather")
	copy.vitals.wet = 0.5
	var list: Array = BodyState.list(copy)
	var good := list.filter(func(s: Dictionary) -> bool: return s.kind == BodyState.GOOD).map(func(s: Dictionary) -> String: return s.key)
	var bad := list.filter(func(s: Dictionary) -> bool: return s.kind == BodyState.BAD).map(func(s: Dictionary) -> String: return s.key)
	_check(good == ["gold", "warm", "food", "feel", "clothes", "fire", "roof"] and bad == ["wet"], "what helps %s, what hinders %s" % [good, bad])
	# The tea: its name, what it does, how long, what it came from; and the same in the hint of its chip.
	var tea: Dictionary = list[1]
	var warmth := Lang.f("[fx_warm_does]", [roundi(copy.vitals.tea_heat)])
	_check(tea.name == "[fx_warm]" and tea.does == [warmth] and tea.from == "plants:thyme_tea" \
			and tea.left == Lang.f("[time_left_s]", [BodyState._clock(copy.vitals.tea_heat_time)]) \
			and tea.tip == "\n".join([Lang.t("[fx_warm]"), warmth, tea.left]) and tea.letters.ends_with(BodyState._clock(copy.vitals.tea_heat_time)),
		"the tea says what it is, does and how long: %s" % [tea])
	var roof: Dictionary = list.filter(func(s: Dictionary) -> bool: return s.key == "roof")[0]
	_check(roof.name == "[fx_room]" and roof.does == [Lang.f("[fx_room_does]", [7])], "a shut room is told with its roof: %s" % [roof])
	copy.take_effects(["x"])
	copy.take_effects([1, 2, 3])
	_check(copy.felt.size() == Survivor.FELT_PARTS, "a broken message is left out")


## Herbal teas (plants/herbal_tea), drunk thirsty or not: thyme tea makes the cold felt
## less (never past comfortable), mint tea fills stamina, makes work cost less and keeps
## hunger from lowering stamina's most; both are kept in the save, pass, and end with death.
func _test_herbal_tea() -> void:
	_check(Items.warms("plants:thyme_tea") > 0.0 and Items.vigor("plants:mint_tea") > 0.0, "thyme tea warms, mint tea gives strength")
	var ch := Survivor.new()
	ch.clock = Clock.new()
	ch.body = Body.new()
	ch.vitals.water = Vitals.MAX
	ch.vitals.satiety = 10.0
	ch.vitals.stamina = 20.0
	ch.give("plants:thyme_tea", 1)
	ch.give("plants:mint_tea", 1)
	var thyme := ch.inventory.slots.find(ch.inventory.slots.filter(func(s: Variant) -> bool: return s != null and s[0] == "plants:thyme_tea")[0])
	var mint := ch.inventory.slots.find(ch.inventory.slots.filter(func(s: Variant) -> bool: return s != null and s[0] == "plants:mint_tea")[0])
	_check(ch.eat(thyme) and ch.vitals.tea_heat > 0.0 and ch.vitals.tea_heat_time > 0.0, "thyme tea drunk not thirsty, and it warms")
	_check(ch.eat(mint) and ch.vitals.vigor > 0.0 and is_equal_approx(ch.vitals.stamina, Vitals.MAX),
		"mint tea drunk hungry fills stamina to the full, not to the hungry most")
	# A hot stew (plants/stew) is eaten, not drunk: it fills, and it warms like the tea.
	var stewed := Survivor.new()
	stewed.clock = Clock.new()
	stewed.body = Body.new()
	stewed.vitals.satiety = 10.0
	stewed.give("plants:vegetable_stew", 1)
	var bowl := stewed.inventory.slots.find(stewed.inventory.slots.filter(func(s: Variant) -> bool: return s != null and s[0] == "plants:vegetable_stew")[0])
	_check(stewed.eat(bowl) and stewed.vitals.satiety > 10.0 and stewed.vitals.tea_heat > 0.0 and stewed.vitals.tea_heat_time > 0.0,
		"a hot stew fills and warms: %s %s" % [stewed.vitals.satiety, stewed.vitals.tea_heat])
	# Roasts, fried and baked dishes are hot too.
	for hot: String in ["animals:roasted_meat", "animals:roasted_fish", "plants:fried_mushrooms", "animals:baked_clams", "tools:boiled_crayfish"]:
		_check(Items.warms(hot) > 0.0 and Items.warms_time(hot) > 0.0, "%s warms for a while" % hot)
	var copy := Vitals.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(ch.vitals.to_dict())))
	_check(is_equal_approx(copy.tea_heat_time, ch.vitals.tea_heat_time) and is_equal_approx(copy.vigor, ch.vitals.vigor), "kept in the save")
	# Out in the frost the warmed body cools slower; in the heat it is no hotter.
	var cold := Vitals.new()
	var warm := Vitals.new()
	warm.tea_warm(10.0, 600.0)
	cold.warm(0.1, -5.0)
	warm.warm(0.1, -5.0)
	_check(warm.warmth > cold.warmth + 5.0, "warmed by the tea, the frost is felt less")
	var hot := Vitals.new()
	var hot_tea := Vitals.new()
	hot_tea.tea_warm(10.0, 600.0)
	hot.warm(0.1, 34.0)
	hot_tea.warm(0.1, 34.0)
	_check(is_equal_approx(hot.warmth, hot_tea.warmth), "in the heat the tea warms no more")
	var plain := Vitals.new()
	var strong := Vitals.new()
	strong.invigorate(0.4, 600.0)
	plain.spend("chop")
	strong.spend("chop")
	_check(is_equal_approx(Vitals.MAX - strong.stamina, (Vitals.MAX - plain.stamina) * 0.6), "work costs less stamina")
	strong.step(600.0, 0.0, false)
	warm.step(600.0, 0.0, false)
	_check(strong.vigor == 0.0 and warm.tea_heat == 0.0, "and both pass")
	ch.vitals.revive(1.0)
	_check(ch.vitals.vigor == 0.0 and ch.vitals.tea_heat == 0.0, "death ends them")


## Illnesses (decision 210): stale food and raw water may make one ill; ill, satiety goes
## faster and work costs more stamina; a herbal tea takes half the time off; it passes by
## itself, never takes health, is kept in the save and told to the client; off by the
## test switch.
## The fermenting barrel (plants/fermenting): what ferments in a store that brews ages
## there instead of spoiling and turns into what it ferments into, as many and of its
## quality; out of it the same age spoils it; strong drink makes one reel past three mugs.
func _test_fermenting() -> void:
	var wort := "plants:kvass_wort"
	var kvass := Items.ferments_to(wort)
	var days := Items.ferments(wort)
	_check(days > 0.0 and kvass == "plants:kvass" and Items.get_item("plants:fermenting_barrel").get("brews", false), "a wort ferments into kvass in a barrel")
	var barrel := Inventory.new(8)
	barrel.brews = "plants:fermenting_barrel"
	barrel.slots[0] = Inventory.stack(wort, 2, 0, null, 70)
	barrel.spoil(days * 0.5, 0.3)
	_check(barrel.slots[0][0] == wort and is_equal_approx(barrel.brewing(0), 0.5) and barrel.freshness(0) > 0.49,
		"half way it is half fermented: %s" % [barrel.brewing(0)])
	barrel.spoil(days * 0.6, 0.3)
	_check(barrel.slots[0][0] == kvass and barrel.slots[0][1] == 2 and Inventory.quality(barrel.slots[0]) == 70 and barrel.freshness(0) == 1.0,
		"done, it turned into as many kvass of its quality, fresh: %s" % [barrel.slots[0]])
	var chest := Inventory.new(8)
	chest.slots[0] = Inventory.stack(wort, 1)
	chest.spoil(Items.spoils(wort) * 1.1)
	_check(chest.slots[0] == null or chest.slots[0][0] != wort, "out of a barrel a wort spoils")
	_check(chest.brewing(0) < 0.0 and barrel.brewing(0) < 0.0, "only what ferments in a barrel shows the brewing strip")
	# Cider left on in the barrel sours into vinegar.
	barrel.slots[1] = Inventory.stack("plants:cider", 1)
	barrel.spoil(Items.ferments("plants:cider") * 1.01)
	_check(barrel.slots[1][0] == "plants:vinegar", "cider left on turns into vinegar")
	# A store with goods of its own (a cheese press): they ripen there and in no other, and nothing else does there.
	var press := Inventory.new(4)
	press.brews = "animals:cheese_press"
	var young := "animals:young_cheese"
	press.slots[0] = Inventory.stack(young, 2)
	press.slots[1] = Inventory.stack(wort, 1)
	barrel.slots[3] = Inventory.stack(young, 1)
	press.spoil(Items.ferments(young) * 0.5)
	_check(is_equal_approx(press.brewing(0), 0.5) and press.freshness(0) > 0.49 and press.brewing(1) < 0.0, "a young cheese ripens in a press, a wort does not ferment there")
	press.spoil(Items.ferments(young) * 0.51)
	barrel.spoil(Items.ferments(young) * 1.01)
	_check(press.slots[0][0] == "animals:cheese" and press.slots[0][1] == 2 and barrel.slots[3][0] == young and barrel.brewing(3) < 0.0,
		"in two days it is a cheese, and in a barrel it is as young as it was: %s, %s" % [press.slots[0], barrel.slots[3]])
	press.spoil(Items.ferments("animals:cheese") * 1.01)
	_check(press.slots[0][0] == "animals:aged_cheese" and press.brewing(0) < 0.0 and Items.spoils("animals:aged_cheese") == 0.0, "left there it ages into one that never spoils")
	barrel.spoil(Items.spoils(young) * 1.01)
	_check(barrel.slots[3] == null or barrel.slots[3][0] != young, "and out of a press a young one spoils")
	barrel.slots[3] = null
	# Milk left alone turns sour, which is food too.
	var jug := Inventory.new(4)
	jug.slots[0] = Inventory.stack("animals:milk", 3)
	jug.spoil(Items.spoils("animals:milk") * 1.01)
	_check(jug.slots[0][0] == "animals:sour_milk" and jug.slots[0][1] == 3 and Items.get_item("animals:sour_milk").food > 0, "milk turns sour in two days: %s" % [jug.slots[0]])
	# Kept in the save: the age stays.
	var copy := Inventory.new(8)
	barrel.slots[2] = Inventory.stack(wort, 1, 3000)
	copy.from_dict(JSON.parse_string(JSON.stringify(barrel.to_dict())))
	_check(copy.slots[2] != null and int(copy.slots[2][2]) == 3000, "a wort keeps its age in the save")
	# Strong drink: past three mugs the walk sways for a while, then it wears off.
	var v := Vitals.new()
	for n in 3:
		v.drink_strong(Items.strong("plants:beer"))
	_check(v.sway == 0.0, "three mugs: no reeling")
	_check(v.drink_strong(Items.strong("plants:beer")) and is_equal_approx(v.sway, 1.0 / Vitals.DRUNK_FADE), "a fourth: four minutes of reeling")
	var d := Vitals.new()
	d.from_dict(JSON.parse_string(JSON.stringify(v.to_dict())))
	_check(is_equal_approx(d.drunk, v.drunk) and d.sway > 0.0, "kept in the save")
	v.step(v.sway + 1.0, 0.0, false)
	_check(v.sway == 0.0, "it wears off")
	v.revive(1.0)
	_check(v.drunk == 0.0, "gone on revival")
	# Drunk from the bag: a mug quenches and feeds, thirsty or not.
	var ch := Survivor.new()
	ch.clock = Clock.new()
	ch.body = Body.new()
	ch.vitals.water = Vitals.MAX
	ch.vitals.satiety = 10.0
	ch.inventory.slots[0] = Inventory.stack("plants:beer", 4)
	for n in 4:
		ch.eat(0)
	_check(ch.inventory.slots[0] == null and ch.vitals.satiety > 10.0 and ch.vitals.sway > 0.0 and ch.sources.get("drunk", "") == "plants:beer",
		"four beers drunk not thirsty: fed a little, the walk sways")


func _test_illness() -> void:
	var r := Illnesses.get_record("core:upset_stomach")
	_check(not r.is_empty(), "the core has an upset stomach")
	_check(Illnesses.food_chance(r, 1.0) == 0.0 and Illnesses.food_chance(r, 0.6) == 0.0 and Illnesses.food_chance(r, -1.0) == 0.0,
		"fresh food and what does not spoil are safe")
	_check(is_equal_approx(Illnesses.food_chance(r, 0.0), r.stale_chance[1]) and Illnesses.food_chance(r, 0.25) > Illnesses.food_chance(r, 0.49),
		"the staler, the likelier")
	_check(Illnesses.stale(0.3) and not Illnesses.stale(0.9), "stale below half")
	var always := func() -> float: return 0.0
	var never := func() -> float: return 0.999
	_check(Illnesses.from_food(0.2, 0.0, always) == "core:upset_stomach" and Illnesses.from_food(0.2, 0.0, never) == "", "rolled from food")
	_check(Illnesses.from_food(1.0, 0.3, always) == "core:upset_stomach", "raw food (sickens) even fresh")
	var low := func() -> float: return 0.1
	_check(Illnesses.from_water(true, low) != "" and Illnesses.from_water(false, low) == "", "a swamp's water more often than a lake's")
	# A body ill: satiety goes faster, work costs more, health is never taken.
	var plain := Vitals.new()
	var ill := Vitals.new()
	_check(ill.fall_ill(r.id, r.time, r.hunger, r.effort) and ill.sick > 0.0, "falls ill")
	plain.step(0.0, 0.5, false)
	ill.step(0.0, 0.5, false)
	_check(is_equal_approx(80.0 - ill.satiety, (80.0 - plain.satiety) * r.hunger), "satiety goes faster: %s %s" % [ill.satiety, plain.satiety])
	_check(is_equal_approx(ill.health, plain.health), "no health taken")
	plain.stamina = Vitals.MAX
	ill.stamina = Vitals.MAX
	plain.spend("chop")
	ill.spend("chop")
	_check(is_equal_approx(Vitals.MAX - ill.stamina, (Vitals.MAX - plain.stamina) * r.effort), "work costs more stamina")
	var copy := Vitals.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(ill.to_dict())))
	_check(copy.illness == ill.illness and is_equal_approx(copy.sick, ill.sick) and is_equal_approx(copy.sick_effort, ill.sick_effort), "kept in the save")
	var again := ill.sick
	ill.fall_ill(r.id, r.time, r.hunger, r.effort)
	_check(ill.sick > again and ill.sick <= Vitals.SICK_MOST and is_equal_approx(ill.sick_effort, r.effort), "ill again: longer, not stronger")
	ill.step(Vitals.SICK_MOST, 0.0, false)
	_check(ill.sick == 0.0 and ill.illness == "" and ill.sick_effort == 1.0, "passes by itself")
	var off := Vitals.new()
	off.illnesses = false
	_check(not off.fall_ill(r.id, r.time, r.hunger, r.effort) and off.sick == 0.0, "the test switch keeps one well")
	# Stale food eaten: ill sooner or later; a herbal tea drunk not thirsty halves the time.
	var ch := Survivor.new()
	ch.clock = Clock.new()
	ch.body = Body.new()
	var food := ""
	for id: String in Items.IDS:
		if Items.food(id) > 0.0 and Items.spoils(id) > 0.0 and Items.sickens(id) <= 0.0 and Items.visions(id) <= 0.0:
			food = id
			break
	for n in 30:
		if ch.vitals.sick > 0.0:
			break
		ch.vitals.satiety = 0.0
		ch.inventory.slots[0] = Inventory.stack(food, 1, Inventory.ROTTEN - 1)
		ch.eat(0)
	_check(ch.vitals.sick > 0.0 and ch.vitals.illness == r.id, "stale %s made one ill" % food)
	var fresh := Survivor.new()
	fresh.clock = Clock.new()
	fresh.body = Body.new()
	for n in 30:
		fresh.vitals.satiety = 0.0
		fresh.inventory.slots[0] = Inventory.stack(food, 1, 0)
		fresh.eat(0)
	_check(fresh.vitals.sick == 0.0, "fresh food never does")
	_check(Items.cures("plants:thyme_tea") > 0.0, "a herbal tea cures")
	ch.vitals.water = Vitals.MAX
	var left := ch.vitals.sick
	ch.inventory.slots[1] = Inventory.stack("plants:thyme_tea", 1, 0)
	_check(ch.eat(1) and is_equal_approx(ch.vitals.sick, left * (1.0 - Items.cures("plants:thyme_tea"))), "the tea takes half the time off")
	# The client hears of it (Protocol.EFFECTS) and the person tab shows it as hindering.
	var seen := Survivor.new()
	seen.take_effects(JSON.parse_string(JSON.stringify(ch.effects_now())))
	_check(seen.vitals.illness == r.id and absf(seen.vitals.sick - ch.vitals.sick) <= 1.0 and is_equal_approx(seen.vitals.sick_hunger, r.hunger),
		"the client's copy knows the illness")
	_check(BodyState.list(seen).any(func(s: Dictionary) -> bool: return s.key == "ill" and s.kind == BodyState.BAD and s.letters == BodyState._clock(seen.vitals.sick)),
		"the person tab shows it")
	ch.vitals.revive(1.0)
	_check(ch.vitals.sick == 0.0, "death ends it")
	seen.take_effects(JSON.parse_string(JSON.stringify(ch.effects_now())))
	_check(seen.vitals.sick == 0.0, "and the client hears it is over")


## A cold (backlog 2н item 6): wet in the cold long enough catches it, warned at half; drying,
## warmth or a fire eases the chill back; ill, the air feels colder, no health, food or stamina
## taken; it sneezes (a gesture the others see, never asked for by a client), and the client hears
## both the chill and the illness.
func _test_cold() -> void:
	var r := Illnesses.get_record("core:cold")
	_check(not r.is_empty() and Illnesses.of_damp() == r, "the core has a cold caught in the wet")
	_check(Illnesses.from_food(0.0, 1.0, func() -> float: return 0.0) != r.id and Illnesses.from_water(true, func() -> float: return 0.0) != r.id,
		"never from food or water")
	_check(Illnesses.chilling(r, 1.0, 5.0) and not Illnesses.chilling(r, 0.2, 5.0) and not Illnesses.chilling(r, 1.0, 20.0),
		"only wet and in the cold")
	var g := Illnesses.sneeze_gap(r, 0.5)
	_check(g >= float(r.sneeze[0]) and g <= float(r.sneeze[1]) and Illnesses.sneeze_gap(Illnesses.get_record("core:upset_stomach"), 0.5) == 0.0,
		"a cold sneezes, a stomach does not")
	var ch := Survivor.new()
	ch.clock = Clock.new()
	ch.body = Body.new()
	ch.vitals.wet = 1.0
	var need := float(r.damp_time)
	ch._chill_through(5.0, 0.0, need * 0.4)
	_check(ch.vitals.sick == 0.0 and is_equal_approx(ch.vitals.damp, need * 0.4), "a chill is taken, not yet a cold")
	var eased := Survivor.new()
	eased.vitals.damp = need * 0.4
	eased.vitals.wet = 0.0
	eased._chill_through(5.0, 0.0, 10.0)
	var by_fire := Survivor.new()
	by_fire.vitals.damp = need * 0.4
	by_fire.vitals.wet = 0.0
	by_fire._chill_through(5.0, 10.0, 10.0)
	_check(eased.vitals.damp < need * 0.4 and by_fire.vitals.damp < eased.vitals.damp, "dry, the chill eases; faster by a fire")
	var sat := Survivor.new()
	sat.vitals.wet = 1.0
	sat.vitals.fireside = true
	sat._chill_through(5.0, 10.0, need * 2.0)
	_check(sat.vitals.sick == 0.0, "sitting by a fire one never catches it")
	ch._chill_through(5.0, 0.0, need * 0.2)
	_check(VitalsPanel.chilled(ch.vitals) and VitalsPanel.debuffs_of(ch.vitals, false).has("chilled"), "past half the bars show the chill")
	ch._chill_through(5.0, 0.0, need * 0.5)
	_check(ch.vitals.cold_illness == r.id and ch.vitals.cold_sick > 0.0 and ch.vitals.sick == 0.0 and ch.vitals.damp == 0.0
		and is_equal_approx(ch.vitals.sick_chill, r.chill) and ch.vitals.ill(), "long wet in the cold: a cold")
	_check(ch.said.is_empty() or not ch.said.any(func(t: String) -> bool: return t.contains("chilled")), "no line said on the way")
	_check(VitalsPanel.debuffs_of(ch.vitals, false).has(r.icon), "the bars show the cold's own icon")
	# Ill: the air feels colder, nothing else is taken.
	var plain := Vitals.new()
	var ill := Vitals.new()
	ill.fall_ill(r.id, r.time, r.hunger, r.effort, r.chill)
	plain.warm(0.02, 5.0)
	ill.warm(0.02, 5.0)
	_check(ill.warmth < plain.warmth, "the cold makes the air feel colder: %s %s" % [ill.warmth, plain.warmth])
	plain.step(0.0, 0.5, false)
	ill.step(0.0, 0.5, false)
	_check(is_equal_approx(ill.satiety, plain.satiety) and is_equal_approx(ill.health, plain.health), "no food nor health taken")
	var copy := Vitals.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(ill.to_dict())))
	_check(is_equal_approx(copy.sick_chill, ill.sick_chill), "the chill is kept in the save")
	_check(copy.cold_illness == r.id and is_equal_approx(copy.cold_sick, ill.cold_sick), "the cold too")
	# A stomach caught on top: both at once, each its own; a tea takes its share off both.
	var stomach := Illnesses.get_record("core:upset_stomach")
	var left := ill.cold_sick
	ill.fall_ill(stomach.id, stomach.time, stomach.hunger, stomach.effort)
	_check(ill.illness == stomach.id and ill.cold_illness == r.id and is_equal_approx(ill.cold_sick, left) and ill.sick_chill == r.chill
		and is_equal_approx(ill.sick_hunger, stomach.hunger), "a stomach and a cold at once")
	var both := Vitals.new()
	both.from_dict(ill.to_dict())
	both.cure(0.5)
	_check(is_equal_approx(both.sick, ill.sick * 0.5) and is_equal_approx(both.cold_sick, ill.cold_sick * 0.5), "a tea eases both")
	var bars := VitalsPanel.debuffs_of(ill, false)
	_check(bars.has("sick") and bars.has(r.icon), "the bars show both icons")
	ill.step(float(stomach.time) + 1.0, 0.0, false)
	_check(ill.sick == 0.0 and ill.illness == "" and ill.cold_sick > 0.0, "each passes in its own time")
	# It sneezes now and then, standing or walking; the others are told of it as a gesture.
	var now := Time.get_ticks_msec() / 1000.0
	ch._sneeze_in = 0.0
	ch._sneezes(0.5)
	_check(ch._sneeze_in > 0.0 and ch.gesture == "", "the time to the first sneeze is set")
	ch._sneezes(float(r.sneeze[1]) + 1.0)
	_check(Gestures.now_of(ch, now) == "sneeze", "a sneeze")
	_check(not Gestures.make(ch, "sneeze", now), "a sneeze is never asked for")
	ch.vitals.asleep = true
	ch.gesture = ""
	_check(not Gestures.sneeze(ch, now), "nor made asleep")
	ch.vitals.asleep = false
	# The client hears the chill and the cold, and the person tab shows them.
	var seen := Survivor.new()
	seen.take_effects(JSON.parse_string(JSON.stringify(ch.effects_now())))
	_check(seen.vitals.cold_illness == r.id and seen.vitals.sick == 0.0 and is_equal_approx(seen.vitals.sick_chill, r.chill), "the client's copy knows the cold")
	var told := [r.title, [Lang.f("[fx_ill_chill_does]", [roundi(r.chill)])], Lang.f("[passes_in_s]", [BodyState._clock(seen.vitals.cold_sick)])]
	_check(BodyState.list(seen).any(func(s: Dictionary) -> bool: return s.key == "cold" and [s.name, s.does, s.left] == told), "the person tab tells of the chill: %s" % [told])
	var damp := Survivor.new()
	damp.vitals.damp = need * 0.6
	seen.take_effects(JSON.parse_string(JSON.stringify(damp.effects_now())))
	_check(seen.vitals.cold_sick == 0.0 and is_equal_approx(seen.vitals.damp, ceilf(need * 0.6)), "the client hears the chill taken")
	_check(BodyState.list(seen).any(func(s: Dictionary) -> bool: return s.key == "chilled" and s.letters == "60%"), "the person tab shows how far to a cold")


## The looks go with the character's save, through JSON, made sound on the way back; a
## save from before the looks has none (the server gives the player's then).
func _test_looks() -> void:
	var ch := Survivor.new()
	ch.looks = {"build": "stocky", "skin": 6, "hair": "braids", "hair_colour": 4, "eyes": 2, "eye_gap": "close",
		"eye_shape": "lashes", "brows": "thin", "mouth": "smile", "beard": "goatee", "face": "scar", "on_face": "", "tan": 1}
	ch.looks_life = {"weight": 1.7, "home": 1.0, "sun": 0.3, "hair_seen": "braids", "hair_days": 2.5}
	var copy := Survivor.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(ch.to_dict())))
	_check(copy.looks == ch.looks, "the looks come back from the save: %s" % [copy.looks])
	_check(copy.looks_life == ch.looks_life, "the looks' life comes back from the save: %s" % [copy.looks_life])
	# A save of before 2026-12-27 names the body's figure and not how far apart the eyes are.
	var before: Dictionary = JSON.parse_string(JSON.stringify(ch.to_dict()))
	before.looks.erase("eye_gap")
	before.looks.figure = "curvy"
	copy.from_dict(before)
	_check(copy.looks == ch.looks.merged({"eye_gap": "wide"}, true), "an old look is read without its figure, the eyes wide apart: %s" % [copy.looks])
	# And has a beard for its face, no field of its own.
	for field: String in ["eye_shape", "brows", "mouth", "beard"]:
		before.looks.erase(field)
	before.looks.face = "long_beard"
	copy.from_dict(before)
	_check(copy.looks.beard == "long_beard" and copy.looks.face == "" and copy.looks.eye_shape == "plain" and copy.looks.mouth == "",
		"an old look's beard is still worn: %s" % [copy.looks])
	var old := Survivor.new()
	old.from_dict({"deaths": 1})
	_check(old.looks.is_empty(), "a save from before the looks has none")


## The looks follow the life lived (LooksLife, player.yaml `life`): kept hungry the build
## goes thinner, kept full stockier, fed as usual back home; the sun tans and its want
## fades the tan; the hair and a beard grow, a style changed elsewhere restarts the growth;
## a build acts on hunger, jumps and warmth.
func _test_looks_life() -> void:
	var cfg := Looks.life()
	var days: float = cfg.build_days
	var ch := Survivor.new()
	ch.looks = Looks.clean({"build": "normal", "hair": "long", "face": ""})
	ch.vitals.satiety = 10.0
	var said: Array[String] = ch.said
	for i in 9:
		LooksLife.step(ch, days * 0.1, 0.0)
	_check(ch.looks.build == "normal", "most of a step of hunger is not yet thinner (%s)" % [ch.looks_life])
	LooksLife.step(ch, days * 0.1, 0.0)
	_check(ch.looks.build == "thin" and said == ["[looks_thinner]"], "hungry %.1f days: thinner, and told (%s, %s)" % [days, ch.looks.build, said])
	_check(ch.vitals.build_hunger > 1.0 and ch.build_warmth < 0.0 and ch.vitals.build_effort < 1.0,
		"a thin body hungers faster, feels colder, jumps cheaper")
	ch.vitals.satiety = 60.0
	for i in 40:
		LooksLife.step(ch, cfg.return_days * 0.05, 0.0)
	_check(ch.looks.build == "normal", "fed as usual it goes back to the build begun with (%s)" % ch.looks.build)
	ch.vitals.satiety = 95.0
	for i in 40:
		LooksLife.step(ch, days * 0.1, 0.0)
	_check(ch.looks.build == "stocky" and said.back() == "[looks_stockier]", "kept full: stockier (%s)" % ch.looks.build)
	var jump := Vitals.cost_of("jump") * ch.vitals._effort() * ch.vitals.build_effort
	_check(ch.vitals.build_hunger < 1.0 and ch.build_warmth > 0.0 and jump > Vitals.cost_of("jump"),
		"a stocky body hungers slower, feels warmer, jumps dearer")
	# The sun.
	var sun := Survivor.new()
	sun.looks = Looks.clean({"skin": 4})
	for i in 40:
		LooksLife.step(sun, cfg.sun_days * 0.1, 0.6)
	_check(sun.looks.tan == Looks.tan_most(), "long in the sun the skin tans fully (%s)" % [sun.looks])
	for i in 40:
		LooksLife.step(sun, cfg.sun_days * 0.1, 0.0)
	_check(sun.looks.tan == 0, "out of the sun the tan fades (%s)" % [sun.looks])
	# The hair and a beard.
	var hair := Survivor.new()
	hair.looks = Looks.clean({"hair": "buzz", "beard": "stubble"})
	LooksLife.step(hair, 0.01, 0.0)
	LooksLife.step(hair, cfg.hair_days + 0.01, 0.0)
	_check(hair.looks.hair == "short" and hair.looks.beard == "beard",
		"the hair grows a style, the beard grows (%s)" % [hair.looks])
	# A mirror shaves: the chin bare, its time starts again, and the beard comes back.
	hair.looks.beard = ""
	LooksLife.step(hair, cfg.beard_days * 0.9, 0.0)
	_check(hair.looks.beard == "", "just shaven, no beard yet")
	LooksLife.step(hair, cfg.beard_days, 0.0)
	_check(hair.looks.beard == "stubble", "one who wore a beard grows stubble again (%s)" % hair.looks.beard)
	var bare := Survivor.new()
	bare.looks = Looks.clean({"face": "freckles"})
	LooksLife.step(bare, 0.01, 0.0)
	LooksLife.step(bare, cfg.beard_days * 5, 0.0)
	_check(bare.looks.face == "freckles" and bare.looks.beard == "", "freckles grow no beard")


## A thing dyed keeps its dye in its slot (the 6th field) as it moves, is worn, comes
## off, is saved and lies on the ground; of two of one item the one put on is worn.
func _test_dyed() -> void:
	var inv := Inventory.new(6)
	var shirt := "tools:linen_shirt"
	var dye := "plants:dye_black"
	_check(Items.dyeable(shirt) and Items.is_dye(dye) and not Items.dyeable("tools:copper_ring"),
		"a linen shirt can be dyed, black dye is a dye, a copper ring is not dyed")
	inv.add(shirt, 1)
	inv.add(shirt, 1, 0, null, Inventory.NORMAL, dye)
	_check(Inventory.dye_of(inv.slots[0]) == "" and Inventory.dye_of(inv.slots[1]) == dye, "a plain shirt and a dyed one lie apart")
	_check(inv.wear(1) == "" and inv.slots[1] == null and inv.gear_dye.body == dye and Inventory.dye_of(inv.slots[0]) == "",
		"the dyed one put on is the one worn")
	var again := Inventory.new(6)
	again.from_dict(inv.to_dict())
	_check(again.gear_dyes() == {"body": dye} and again.slots[0] != null and again.slots[1] == null, "a save keeps the dye of what is worn")
	inv.slots[1] = ["resources:stone", 1]
	_check(inv.take_off("body") == "" and Inventory.dye_of(inv.slots[2]) == dye and inv.gear_dye.is_empty(), "taken off, it stays dyed")
	inv.put_into(2, inv, 4)
	var d: Variant = Inventory.drop_data(inv.slots[4])
	_check(d is Dictionary and d.get("text", "") == dye, "on the ground it keeps its dye")
	var old := Inventory.new(2)
	old.from_dict({"slots": [[shirt, 1, 0, null, 0, "plants:no_such_dye"], ["resources:branch", 1, 0, null, 0, dye]]})
	_check(Inventory.dye_of(old.slots[0]) == "" and Inventory.dye_of(old.slots[1]) == "", "a dye there is not, or a thing not dyed, shows no dye")
	# The picture in the bag takes the dye by the cloth's own tones (ItemIcons.dyed): a small one may do with two of the three.
	var plain: Array[String] = []
	for id: String in Items.BY_ID:
		if not Items.dyeable(id):
			continue
		var item := Items.get_item(id)
		var img := Image.load_from_file(ProjectSettings.globalize_path(Content.asset(item, "icons/%s.png" % item.icon)))
		var shown := {}
		for y in img.get_height():
			for x in img.get_width():
				shown[img.get_pixel(x, y).to_html(false)] = true
		if Items.cloth(id).filter(func(c: Color) -> bool: return shown.has(c.to_html(false))).size() < 2:
			plain.append(id)
	_check(plain.is_empty(), "the icon of a thing that can be dyed is drawn in the tones of its cloth: %s" % [plain])


## The tests' light fake of the one acting (test_case.gd's Who) follows the real character:
## each of its methods is one the character has (or the client's player, which Survivor
## stands in for), with as many arguments. The rules probe the one acting by has_method, so
## a fake gone out of date takes another branch instead of failing (audit TEST-6).
func _test_fakes() -> void:
	var real := {}
	var s: Script = Survivor
	while s != null:
		for m: Dictionary in s.get_script_method_list():
			if not real.has(m.name):
				real[m.name] = m.args.size()
		s = s.get_base_script()
	var drift: Array[String] = []
	for m: Dictionary in (Who as Script).get_script_method_list():
		if m.name.begins_with("_"):
			continue
		if not real.has(m.name):
			drift.append("%s (no such method)" % m.name)
		elif real[m.name] != m.args.size():
			drift.append("%s (%d arguments, the character's %d)" % [m.name, m.args.size(), real[m.name]])
	_check(drift.is_empty(), "the fake of the one acting has the character's methods: %s" % [drift])


## Stalking: a slow stick (QUIET_PACE or less) or standing makes the character quiet once
## the pace has settled; a full one, a jolt of it, swimming or a vessel do not.
func _test_quiet() -> void:
	var ch := Survivor.new()
	ch.body = Body.new()
	_check(not ch.quiet(), "a new character walks at the full pace, not quietly")
	ch.body.move_input = Vector2(0.3, 0.2)
	for i in 30:
		ch.follow_pace(0.05)
	_check(ch.quiet(), "a slow stick makes the step quiet")
	ch.body.move_input = Vector2(1.0, 0.0)
	ch.follow_pace(0.05)
	_check(ch.quiet(), "a jolt of the stick does not end the quiet at once")
	for i in 30:
		ch.follow_pace(0.05)
	_check(not ch.quiet(), "a full stick is loud")
	ch.body.move_input = Vector2.ZERO
	for i in 30:
		ch.follow_pace(0.05)
	_check(ch.quiet(), "standing is quiet")
	ch.body.swimming = true
	_check(not ch.quiet(), "swimming is not")
	ch.body.swimming = false
	ch.riding = "tools:raft"
	_check(not ch.quiet(), "nor a vessel")
