extends "res://tests/unit/test_case.gd"
## Maker's marks (backlog 2о item 5): tools, clothes, instruments and furniture made by hand carry their maker's
## name; it goes with the thing into a chest, onto the ground, into a save, onto the body and back, through a
## dye, set down in the world and taken up again; things of two makers do not join; other things never keep one.

const Marks := preload("res://src/shared/game/craft/marks.gd")

const HAT := "tools:fiber_hat"
const STOOL := "tools:stool"


## One who makes: a player's name (Marks.name_of reads it).
class Maker extends Who:
	var player_name := "Аня"


func run() -> void:
	_test_kinds()
	_test_made()
	_test_bag()
	_test_worn()
	_test_placed()


func _test_kinds() -> void:
	for id: String in [HAT, STOOL, "tools:stone_axe", "tools:pipe", "tools:chest"]:
		_check(Marks.marked(id), "%s carries its maker's name" % id)
	for id: String in ["resources:stone", "plants:blueberry", "tools:sign", "tools:canvas_small", "tools:torch", "tools:blank_book"]:
		_check(not Marks.marked(id), "%s does not" % id)
	var text := Marks.join(HAT, "plants:dye_red", "Аня\u001c\n")
	_check(Marks.own(text) == "plants:dye_red" and Marks.maker(text) == "Аня", "a name is kept after the dye, made safe: %s" % text.c_escape())
	_check(Marks.join("resources:stone", "", "Аня") == "" and Marks.join(HAT, "", "  ") == "", "no mark on a plain thing, nor of no name")


func _test_made() -> void:
	var w := _flat(32)
	var placed := _placed(w)
	var who := Maker.new()
	who.position = Vector3(10.5, 1.0, 10.5) * WorldData.CELL
	placed.put("tools:workbench", Vector3i(12, 1, 10))
	var shop := Workshop.new(who, placed, Rules.of({"instant_craft": true}))
	who.inventory.add("resources:fiber", 4)
	who.inventory.add("materials:planks", 2)
	_check(shop.start(Crafting.get_recipe(HAT)) == 1 and shop.start(Crafting.get_recipe(STOOL)) == 1, "a hat and a stool started")
	shop.update(0.01)
	shop.update(0.01)
	var hat := _slot(who.inventory, HAT)
	var stool := _slot(who.inventory, STOOL)
	_check(hat >= 0 and Inventory.maker_of(who.inventory.slots[hat]) == "Аня", "the hat is signed by its maker: %s" % [who.inventory.slots])
	_check(stool >= 0 and Inventory.maker_of(who.inventory.slots[stool]) == "Аня" and Inventory.dye_of(who.inventory.slots[stool]) == "",
		"so is the stool, of its own colours")


func _test_bag() -> void:
	var inv := Inventory.new()
	inv.add(STOOL, 1, 0, null, Inventory.NORMAL, Marks.join(STOOL, "", "Аня"))
	inv.add(STOOL, 1, 0, null, Inventory.NORMAL, Marks.join(STOOL, "", "Лёва"))
	inv.add(STOOL, 1, 0, null, Inventory.NORMAL, Marks.join(STOOL, "", "Аня"))
	_check(inv.slots[0][1] == 2 and inv.slots[1][1] == 1 and Inventory.maker_of(inv.slots[1]) == "Лёва",
		"stools of one maker join, of two makers lie apart: %s" % [inv.slots])
	inv.set_dye(1, "plants:dye_blue")
	_check(Inventory.dye_of(inv.slots[1]) == "plants:dye_blue" and Inventory.maker_of(inv.slots[1]) == "Лёва", "dyed, it keeps its maker")
	inv.set_dye(1, "")
	_check(Inventory.dye_of(inv.slots[1]) == "" and Inventory.maker_of(inv.slots[1]) == "Лёва", "washed, too")
	var copy := Inventory.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(inv.to_dict())))
	_check(Inventory.maker_of(copy.slots[0]) == "Аня" and Inventory.maker_of(copy.slots[1]) == "Лёва", "a save keeps the makers")
	var data: Variant = Inventory.drop_data(inv.slots[1])
	_check(data is Dictionary and Marks.maker(str(data.get("text", ""))) == "Лёва", "and the ground")
	var chest := Inventory.new(4)
	_check(inv.move_slot(1, chest) == 1 and Inventory.maker_of(chest.slots[0]) == "Лёва", "and a chest")
	# At work a tool keeps its maker, the last stroke of one of a stack too.
	var axe := "tools:stone_axe"
	var tools := Inventory.new()
	tools.add(axe, 1, 0, null, Inventory.NORMAL, Marks.join(axe, "", "Аня"))
	tools.wear_tool(axe, Items.get_item(axe).durability)
	_check(tools.worn(0) == 1 and Inventory.maker_of(tools.slots[0]) == "Аня" and tools.tool_maker(axe) == "Аня", "an axe at work keeps its maker: %s" % [tools.slots[0]])
	# A bag looked into where it lies keeps its maker and its dye, whether something was put in or not.
	var basket := "tools:wicker_bag"
	var held := Inventory.new()
	held.add(basket, 1, 0, null, 70, Marks.join(basket, "plants:dye_red" if Items.dyeable(basket) else "", "Аня"))
	var was: Array = held.slots[0].duplicate()
	var inside = held.open(0)
	held.close(0, inside)
	_check(held.slots[0] == was, "a bag opened and closed is the same bag: %s" % [held.slots[0]])
	inside.add("resources:stone", 2)
	held.close(0, inside)
	_check(Inventory.maker_of(held.slots[0]) == "Аня" and Inventory.text_of(held.slots[0]) == Inventory.text_of(was) and held.contents(0) != null,
		"and with stones put into it: %s" % [held.slots[0]])
	var odd := Inventory.new()
	odd.from_dict({"slots": [["resources:stone", 3, 0, null, 50, "\u001cАня"]]})
	_check(Inventory.text_of(odd.slots[0]) == "" and odd.slots[0].size() == 2, "a stone of a save never keeps a mark: %s" % [odd.slots])


func _test_worn() -> void:
	var inv := Inventory.new()
	inv.add(HAT, 1, 0, null, 70, Marks.join(HAT, "plants:dye_red", "Аня"))
	_check(inv.wear(0) == "" and inv.gear_by.get("head", "") == "Аня" and inv.gear_dye.get("head", "") == "plants:dye_red",
		"worn, the hat keeps its maker and dye")
	var copy := Inventory.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(inv.to_dict())))
	_check(copy.gear_by.get("head", "") == "Аня", "and a save keeps it")
	_check(Inventory.maker_of(copy.gear_stack("head")) == "Аня", "its description names the maker")
	_check(copy.take_off("head") == "" and Inventory.maker_of(copy.slots[0]) == "Аня" and Inventory.dye_of(copy.slots[0]) == "plants:dye_red"
		and copy.gear_by.is_empty(), "taken off, it is signed and dyed in the bag: %s" % [copy.slots])


func _test_placed() -> void:
	var w := _flat(32)
	var placed := _placed(w)
	var who := Who.new()
	who.position = Vector3(10.5, 1.0, 12.5) * WorldData.CELL
	who.inventory.add(STOOL, 1, 0, null, Inventory.NORMAL, Marks.join(STOOL, "plants:dye_green", "Аня"))
	_check(placed.put_from_bag(who, STOOL, 0, 40), "a signed stool set down")
	var e: Dictionary = placed.things[-1]
	_check(e.get("mark", "") == "Аня" and e.get("text", "") == "plants:dye_green", "it keeps its maker apart from its dye: %s" % [e])
	var rec: Dictionary = JSON.parse_string(JSON.stringify(placed.record(e)))
	var again := _placed(_flat(32))
	again.put(STOOL, Vector3i(4, 1, 4), Placed.more_of(rec))
	_check(again.things[-1].get("mark", "") == "Аня", "a save keeps the maker of a thing set down")
	placed.dye(who, e, "plants:dye_blue")
	e = placed.at(e.cell)
	_check(e.get("mark", "") == "Аня" and e.get("text", "") == "plants:dye_blue", "dyed where it stands, it keeps its maker")
	_check(placed.take_up(who, e) and Inventory.maker_of(who.inventory.slots[0]) == "Аня"
		and Inventory.dye_of(who.inventory.slots[0]) == "plants:dye_blue", "taken up, it is signed in the bag again: %s" % [who.inventory.slots])
	var plain: Dictionary = placed.put("tools:wooden_chair", Vector3i(20, 1, 20), {"mark": "Аня\n"})
	_check(plain.get("mark", "") == "Аня", "a mark is made safe")
	var sign: Dictionary = placed.put("tools:sign", Vector3i(24, 1, 24), {"mark": "Аня"})
	_check(not sign.has("mark"), "a sign keeps no mark")


func _slot(inv: Inventory, id: String) -> int:
	for i in inv.slots.size():
		if inv.slots[i] != null and inv.slots[i][0] == id:
			return i
	return -1
