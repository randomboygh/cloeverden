extends "res://tests/unit/test_case.gd"
## The whetstone (backlog 2т item 3, decision 235; Whetstone): which tools it takes, what one use gives back and grinds
## off, how many strokes a tool gives with it, which tool of the bag it goes to, when it refuses, that what is ground off
## goes with the tool everywhere, and that only a workbench gives it back.

const Whetstone := preload("res://src/shared/game/craft/whetstone.gd")
const Marks := preload("res://src/shared/game/craft/marks.gd")
const SeaPost := preload("res://src/shared/game/placed/sea_post.gd")

const STONE := "tools:whetstone"
const AXE := "tools:stone_axe"
const PICKAXE := "tools:stone_pickaxe"


func run() -> void:
	_test_takes()
	_test_sharpen()
	_test_lasts()
	_test_refuses()
	_test_stone_wears()
	_test_worst()
	_test_order()
	_test_bench()
	_test_kept()
	_test_odd_saves()
	_test_bottle()


## One with a stone in the first slot of the bag and tool `id` worn by `worn`, made by Аня, in the second.
func _bag_with(id := AXE, worn := 0, q := Inventory.NORMAL) -> Who:
	var who := Who.new()
	who.inventory.slots[0] = Inventory.stack(STONE, 1)
	who.inventory.slots[1] = Inventory.stack(id, 1, worn, null, q, Marks.join(id, "", "Аня"))
	return who


func _lasts(id: String) -> int:
	return int(Items.get_item(id).durability)


## Every blade and point that wears, whatever it is made of, but not glass (obsidian), nor what has no edge.
func _test_takes() -> void:
	_check(Whetstone.is_stone(STONE) and not Whetstone.is_stone("resources:stone") and not Whetstone.is_stone(""), "a whetstone is one, a stone is not")
	for id: String in [AXE, "tools:iron_pickaxe", "tools:iron_sword", "tools:flint_spear", "tools:iron_knife", "tools:bone_needle"]:
		_check(Items.has(id) and Whetstone.takes(STONE, id), "it sharpens %s" % id)
	for id: String in ["tools:obsidian_knife", "tools:obsidian_sword", "tools:wooden_bow", "tools:watering_can_full", "resources:stone", STONE]:
		_check(Items.has(id) and not Whetstone.takes(STONE, id), "it does not sharpen %s" % id)
	for kind: String in Items.get_item(STONE).sharpens:
		_check(Array(Items.IDS).any(func(id: String) -> bool: return Items.get_item(id).tool == kind and Whetstone.takes(STONE, id)),
			"there is a tool of class %s it sharpens" % kind)


## One use gives every stroke back and grinds a fifth of them off; the maker, the quality and the strip know of it.
func _test_sharpen() -> void:
	var d := _lasts(AXE)
	var who := _bag_with(AXE, 200)
	var inv := who.inventory
	_check(Whetstone.sharpen(who, 1), "a worn axe is sharpened far from any workbench")
	_check(inv.worn(1) == 0 and Inventory.ground_of(inv.slots[1]) == 40, "its strokes are back, a fifth of them ground off: %s" % [inv.slots[1]])
	_check(inv.worn(0) == 1 and who.said == [Lang.t(Lang.line("[sharpened]", [Items.title(AXE)]))], "for one use of the stone, and the player is told: %s" % [who.said])
	_check(Inventory.maker_of(inv.slots[1]) == "Аня" and Inventory.dye_of(inv.slots[1]) == "", "it keeps its maker")
	_check(is_equal_approx(inv.durability_left(1), 1.0 - 40.0 / d) and is_equal_approx(inv.ground_share(1), 40.0 / d)
		and is_equal_approx(inv.ground_share_of(AXE), 40.0 / d), "the strip shows what is left of a new axe and what is ground off")
	for i in 100:
		inv.wear_tool(AXE, d)
	_check(inv.worn(1) == 100 and Inventory.ground_of(inv.slots[1]) == 40 and Inventory.maker_of(inv.slots[1]) == "Аня",
		"at work it keeps both: %s" % [inv.slots[1]])
	_check(Whetstone.sharpen(who, 1) and Inventory.ground_of(inv.slots[1]) == 60, "the next use grinds off more: %s" % [inv.slots[1]])
	var strokes := 0
	while inv.count(AXE) > 0 and strokes < d * 2:
		inv.wear_tool(AXE, d)
		strokes += 1
	_check(strokes == d - 60, "it breaks sooner by what is ground off: %d strokes of %d" % [strokes, d])
	# A better axe has more strokes, and the stone gives them all back too.
	var fine := _bag_with(AXE, 400, 100)
	_check(Whetstone.sharpen(fine, 1) and Inventory.whole_of(fine.inventory.slots[1]) == roundi(d * 1.5)
		and Inventory.ground_of(fine.inventory.slots[1]) == 80 and Inventory.quality(fine.inventory.slots[1]) == 100,
		"a fine axe is sharpened as fine: %s" % [fine.inventory.slots[1]])


## However often it is used, a tool gives five times the strokes of one never sharpened: early is as good as late.
func _test_lasts() -> void:
	var d := _lasts(AXE)
	var given := []
	for at: float in [0.1, 0.5, 0.95]:
		var who := _bag_with()
		var inv := who.inventory
		var strokes := 0
		while inv.count(AXE) > 0 and strokes < d * 10:
			var i := inv.next_of(AXE)
			if inv.worn(i) >= at * (d - Inventory.ground_of(inv.slots[i])):
				Whetstone.sharpen(who, i)
				if inv.count(STONE) == 0:
					inv.add(STONE, 1)
			inv.wear_tool(AXE, d)
			strokes += 1
		given.append(strokes)
	_check(given.all(func(n: int) -> bool: return n > d * 4.5 and n <= d * 5), "sharpened at a tenth, at half and at the very end, it gives about five times its %d strokes: %s" % [d, given])


## Nothing changes and nothing is spent when there is nothing to do or nothing to do it with.
func _test_refuses() -> void:
	var cases := [
		["a tool worn too little", _bag_with(AXE, 20), 1, "[still_keen]"],
		["a new one", _bag_with(), 1, "[still_keen]"],
		["glass", _bag_with("tools:obsidian_knife", 100), 1, "[a_whetstone_does_not_take_it]"],
		["the stone itself", _bag_with(), 0, "[a_whetstone_does_not_take_it]"],
		["an empty slot", _bag_with(AXE, 200), 5, "[nothing_to_sharpen]"],
		["a slot out of the bag", _bag_with(AXE, 200), 9999, "[nothing_to_sharpen]"],
		["a slot before the first", _bag_with(AXE, 200), -1, "[nothing_to_sharpen]"],
	]
	for c: Array in cases:
		var who: Who = c[1]
		var before := str(who.inventory.slots)
		_check(not Whetstone.sharpen(who, c[2]) and who.said == [Lang.t(c[3])] and str(who.inventory.slots) == before,
			"%s is not sharpened, and nothing changes: %s" % [c[0], who.said])
	var bare := _bag_with(AXE, 200)
	bare.inventory.slots[0] = null
	_check(not Whetstone.sharpen(bare, 1) and bare.inventory.worn(1) == 200 and bare.said[0].contains(Lang.t(Items.title(STONE))),
		"with no whetstone it says what is missing: %s" % [bare.said])


## The stone lasts twenty uses, and the last breaks it; one in a chest is no help.
func _test_stone_wears() -> void:
	var who := _bag_with()
	var inv := who.inventory
	var uses := 0
	while inv.count(STONE) > 0 and uses < 100:
		inv.slots[1] = Inventory.stack(AXE, 1, 200)
		uses += int(Whetstone.sharpen(who, 1))
	_check(uses == 20 and uses == _lasts(STONE), "a stone sharpens twenty times: %d" % uses)
	_check(who.said[-1] == Lang.t(Lang.line("[broke]", [Items.title(STONE)])), "and the player is told it broke: %s" % who.said[-1])
	_check(inv.worn(1) == 0, "its last use is a use too")


## In the hand and by its button in the bag the stone goes to the tool nearest to breaking of those it takes.
func _test_worst() -> void:
	var inv := Inventory.new()
	inv.slots[0] = Inventory.stack(STONE, 1)
	inv.slots[1] = Inventory.stack(AXE, 1, roundi(_lasts(AXE) * 0.5))
	inv.slots[2] = Inventory.stack(PICKAXE, 1, roundi(_lasts(PICKAXE) * 0.8))
	inv.slots[3] = Inventory.stack("tools:wooden_bow", 1, roundi(_lasts("tools:wooden_bow") * 0.95))
	inv.slots[4] = Inventory.stack("tools:iron_knife", 1, 5)
	_check(Whetstone.worst(inv, STONE) == 2, "the pickaxe first, not the bow, which it does not take")
	inv.mend(2)
	_check(Whetstone.worst(inv, STONE) == 1, "then the axe")
	inv.mend(1)
	_check(Whetstone.worst(inv, STONE) == -1, "a knife hardly used needs nothing")


## Of two axes the one with fewer strokes left is worn first and lies first in the order of what is about to break,
## what is ground off it counted.
func _test_order() -> void:
	var inv := Inventory.new()
	inv.slots[0] = Inventory.stack(AXE, 1, 100)
	inv.slots[1] = Inventory.stack(AXE, 1, 50, null, Inventory.NORMAL, Marks.join(AXE, "", "", 90))
	_check(inv.next_of(AXE) == 1 and is_equal_approx(inv.durability_left_of(AXE), 1.0 - 140.0 / _lasts(AXE)), "140 strokes gone come before 100")
	inv.sort("life")
	_check(Inventory.ground_of(inv.slots[0]) == 90 and inv.worn(1) == 100, "in the bag's order too: %s" % [inv.slots.slice(0, 2)])
	inv.slots[0] = Inventory.stack(AXE, 1, 0, null, Inventory.NORMAL, Marks.join(AXE, "", "", 90))
	inv.slots[1] = Inventory.stack(AXE, 1)
	inv.sort("kind")
	_check(inv.slots[0] == [AXE, 1] and Inventory.ground_of(inv.slots[1]) == 90, "a whole axe before one ground down: %s" % [inv.slots.slice(0, 2)])


## A workbench makes a tool whole again for the same materials, a sharpened one with no wear on it too.
func _test_bench() -> void:
	var placed := _placed(_flat(32))
	var who := _bag_with(AXE, 200)
	who.position = Vector3(10.5, 1.0, 10.5) * WorldData.CELL
	var inv := who.inventory
	var shop := Workshop.new(who, placed, Rules.new())
	Whetstone.sharpen(who, 1)
	for id: String in Items.get_item(AXE).repair:
		inv.add(id, 5)
	_check(not shop.repair(1) and Inventory.ground_of(inv.slots[1]) == 40, "far from a workbench it stays ground")
	placed.put("tools:workbench", Vector3i(12, 1, 10))
	_check(shop.why_not_repair(1) == "" and shop.repair(1), "by one it is mended, though it is not worn")
	_check(inv.worn(1) == 0 and Inventory.ground_of(inv.slots[1]) == 0 and inv.durability_left(1) < 0.0 and Inventory.maker_of(inv.slots[1]) == "Аня",
		"as good as new, its maker's still: %s" % [inv.slots[1]])
	for id: String in Items.get_item(AXE).repair:
		_check(inv.count(id) == 5 - int(Items.get_item(AXE).repair[id]), "for what a repair takes: %s" % id)
	_check(shop.why_not_repair(1) == "[nothing_to_repair]", "then there is nothing to mend")


## What is ground off goes with the tool: into a save, a chest, onto the ground and back, through a sort.
func _test_kept() -> void:
	var who := _bag_with(AXE, 200)
	Whetstone.sharpen(who, 1)
	var inv := who.inventory
	inv.wear_tool(AXE, _lasts(AXE))
	var copy := Inventory.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(inv.to_dict())))
	_check(copy.slots[1] == inv.slots[1] and Inventory.ground_of(copy.slots[1]) == 40 and copy.worn(1) == 1, "a save keeps it: %s" % [copy.slots[1]])
	var chest := Inventory.new(4)
	_check(copy.move_slot(1, chest) == 1 and Inventory.ground_of(chest.slots[0]) == 40, "and a chest")
	_check(chest.move_slot(0, copy) == 1 and Inventory.ground_of(copy.slots[1]) == 40, "and the bag again")
	var data: Dictionary = Inventory.drop_data(copy.slots[1])
	var other := Who.new()
	_check(other.give(AXE, 1, int(data.worn), int(data.get("q", Inventory.NORMAL)), str(data.text)) == 1
		and other.inventory.slots[0] == inv.slots[1], "and the ground, for whoever picks it up: %s" % [other.inventory.slots[0]])
	copy.sort("quality")
	_check(copy.slots.any(func(s) -> bool: return Inventory.ground_of(s) == 40), "and a sort")


## A save or a client cannot say of a slot what cannot be.
func _test_odd_saves() -> void:
	var d := _lasts(AXE)
	for c: Array in [["\u0019999999999999", d - 1], ["\u0019-50", 0], ["\u0019many", 0], ["\u0019", 0], ["\u001cАня\u001930", 30]]:
		var inv := Inventory.new()
		inv.from_dict({"slots": [[AXE, 1, 0, null, 50, c[0]], ["resources:stone", 3, 0, null, 50, c[0]]]})
		_check(Inventory.ground_of(inv.slots[0]) == c[1], "%s: %d strokes ground off, not %d" % [c[0].c_escape(), c[1], Inventory.ground_of(inv.slots[0])])
		_check(inv.slots[1] == ["resources:stone", 3], "%s: a stone never has any: %s" % [c[0].c_escape(), inv.slots[1]])
	# Ground down to its last stroke it is a tool still, and the stroke breaks it.
	var last := Inventory.new()
	last.slots[0] = Inventory.stack(AXE, 1, 0, null, Inventory.NORMAL, Marks.join(AXE, "", "", d * 2))
	_check(Inventory.ground_of(last.slots[0]) == d - 1 and last.wear_tool(AXE, d) and last.is_empty(), "one stroke is always left, and no more")


## A knife sent by sea comes out as worn and as ground as it went in; a bottle sealed by an older version opens too.
func _test_bottle() -> void:
	var knife := "tools:stone_knife" if Items.has("tools:stone_knife") else "tools:iron_knife"
	var held := {"slots": [Inventory.stack(knife, 1, 30, null, 70, Marks.join(knife, "", "Аня", 12))]}
	var thing: Array = SeaPost.unseal(SeaPost.seal(held)).thing
	_check(thing.size() == 4 and thing[0] == knife and thing[1] == 70 and thing[3] == 30 and Marks.ground(thing[2]) == 12 and Marks.maker(thing[2]) == "Аня",
		"what went into the bottle is what comes out: %s" % [thing])
	var old := SeaPost.GS + SeaPost.US.join(PackedStringArray([knife, "70", "", "Аня"]))
	thing = SeaPost.unseal(old).thing
	_check(thing == [knife, 70, Marks.join(knife, "", "Аня"), 0], "a bottle sealed before the whetstone opens as it did: %s" % [thing])
