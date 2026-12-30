extends "res://tests/unit/test_case.gd"
## Outfits (decision 437): remembered, found in the bag and the chests, put on whole or not at all, saved.

const Outfits := preload("res://src/shared/game/player/outfits.gd")
const Character := preload("res://src/shared/game/player/character.gd")
const OutfitList := preload("res://src/client/ui/bag/outfit_list.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")

const HAT := "tools:fur_hat"
const COAT := "tools:fur_coat"
const STRAW := "tools:straw_hat"
const SHIRT := "tools:linen_shirt"
const QUIVER := "tools:hide_quiver"


func run() -> void:
	_test_change()
	_test_missing()
	_test_full()
	_test_stores()
	_test_dyes()
	_test_quivers()
	_test_kept()
	_test_pictures()


func _of(gear: Dictionary) -> Dictionary:
	var out := {}
	for on: String in gear:
		out[on] = [gear[on], ""]
	return {"name": "", "pic": "snow", "gear": out}


## Everything there is in `bags`, worn or not: id → how many.
func _all(bags: Array) -> Dictionary:
	var out := {}
	for bag in bags:
		for s: Array in bag.stacks():
			out[s[0]] = out.get(s[0], 0) + s[1]
		for id: String in bag.gear.values():
			out[id] = out.get(id, 0) + 1
	return out


func _test_change() -> void:
	var inv := Inventory.new()
	for id: String in [HAT, COAT, "tools:leather_bag"]:
		inv.put_on([id, 1])
	inv.add(STRAW, 1)
	inv.add("tools:bronze_ring", 1)
	var was := _all([inv])
	var done := Outfits.put_on(inv, [], _of({"head": STRAW}))
	_check(done == {"lacks": [], "from": []} and inv.gear == {"head": STRAW, "back": "tools:leather_bag"},
		"what the outfit does not have comes off, the bag on the back stays: %s" % [inv.gear])
	_check(inv.slots[0] == [HAT, 1] and inv.count(COAT) == 1 and _all([inv]) == was, "the hat lies where the other lay, nothing is lost")
	_check(Outfits.is_on(inv, _of({"head": STRAW})) and not Outfits.is_on(inv, _of({"head": STRAW, "body": COAT})), "and it is on")
	Outfits.put_on(inv, [], _of({"head": HAT, "body": COAT}))
	_check(inv.gear == {"head": HAT, "body": COAT, "back": "tools:leather_bag"} and _all([inv]) == was, "and back")


func _test_missing() -> void:
	var inv := Inventory.new()
	inv.put_on([HAT, 1])
	inv.add(COAT, 1)
	var done := Outfits.put_on(inv, [], _of({"head": STRAW, "body": COAT}))
	_check(done.lacks == [STRAW] and inv.gear == {"head": HAT, "body": COAT}, "with a thing nowhere the rest goes on, and its slot stays as it is")


func _test_full() -> void:
	var inv := Inventory.new()
	inv.put_on([HAT, 1])
	inv.put_on([COAT, 1])
	inv.add(STRAW, 1)
	for i in inv.slots.size():
		if inv.slots[i] == null:
			inv.slots[i] = ["resources:stone", 1]
	var was := str(inv.to_dict())
	_check(Outfits.put_on(inv, [], _of({"head": STRAW})).is_empty() and str(inv.to_dict()) == was, "with no room for the coat nothing changes at all")
	_check(Outfits.put_on(inv, [], _of({"head": STRAW, "body": COAT})).lacks == [] and inv.gear.head == STRAW, "one for one needs no room")


func _test_stores() -> void:
	var inv := Inventory.new()
	var near := Inventory.new()
	var far := Inventory.new()
	near.add(HAT, 1)
	far.add(HAT, 1)
	far.add(COAT, 1)
	inv.add(COAT, 1)
	var was := _all([inv, near, far])
	var done := Outfits.put_on(inv, [near, far], _of({"head": HAT, "body": COAT}))
	_check(done.from.size() == 1 and is_same(done.from[0], near) and near.is_empty() and far.count(HAT) == 1 and far.count(COAT) == 1
		and inv.gear == {"head": HAT, "body": COAT} and _all([inv, near, far]) == was, "the bag first, then the nearest chest")


func _test_dyes() -> void:
	var dyes: Array = Array(Items.IDS).filter(func(id: String) -> bool: return Items.is_dye(id))
	var inv := Inventory.new()
	inv.add(SHIRT, 1, 0, null, Inventory.NORMAL, dyes[0])
	inv.add(SHIRT, 1, 0, null, Inventory.NORMAL, dyes[1])
	var o := {"name": "", "pic": "sun", "gear": {"body": [SHIRT, dyes[1]]}}
	Outfits.put_on(inv, [], o)
	_check(inv.gear_dye.get("body") == dyes[1] and Outfits.is_on(inv, o), "the shirt of the very dye")
	inv.strip()
	_check(Outfits.put_on(inv, [], o).lacks == [] and inv.gear_dye.get("body") == dyes[0], "without it, one of another")
	_check(Outfits.find(inv, [], o) == {"body": []}, "which then stays on")
	inv.strip()
	inv.add(SHIRT, 1, 0, null, Inventory.NORMAL)
	inv.add(SHIRT, 1, 0, null, Inventory.MAX_QUALITY)
	Outfits.put_on(inv, [], {"name": "", "pic": "sun", "gear": {"body": [SHIRT, ""]}})
	_check(inv.gear_quality().body == Inventory.MAX_QUALITY, "of two alike the better made")


func _test_quivers() -> void:
	var arrow := "tools:arrow"
	var inv := Inventory.new()
	inv.put_on([QUIVER, 1])
	inv.add(arrow, 25)
	var chest := Inventory.new()
	chest.add("tools:leather_quiver", 1)
	Outfits.put_on(inv, [chest], _of({"quiver": "tools:leather_quiver"}))
	_check(inv.quiver.count(arrow) == 25 and inv.slots.has([QUIVER, 1]), "another quiver takes the arrows over: %s" % [inv.slots.slice(0, 2)])
	Outfits.put_on(inv, [], _of({"head": HAT}))
	_check(inv.quiver == null and inv.gear.is_empty(), "an outfit with none takes it off")
	Outfits.put_on(inv, [], _of({"quiver": "tools:leather_quiver"}))
	_check(inv.quiver.count(arrow) == 25, "with its arrows in it")


func _test_kept() -> void:
	var who := Character.new()
	who.inventory.put_on([HAT, 1])
	who.inventory.put_on(["tools:leather_bag", 1])
	_check(Outfits.save(who, 0, "Winter", "snow", true) and who.outfits == [{"name": "Winter", "pic": "snow", "gear": {"head": [HAT, ""]}}],
		"remembered without the bag on the back: %s" % [who.outfits])
	who.inventory.put_on([COAT, 1])
	_check(Outfits.save(who, 0, "Frost", "moon", false) and who.outfits[0].gear.size() == 1 and who.outfits[0].name == "Frost", "named anew")
	_check(Outfits.save(who, 0, "Frost", "moon", true) and who.outfits[0].gear.size() == 2, "what is worn now in its place")
	var again := Character.new()
	again.from_dict(JSON.parse_string(JSON.stringify(who.to_dict())))
	_check(again.outfits == who.outfits, "and saved: %s" % [again.outfits])
	_check(Outfits.forget(who, 0) and who.outfits.is_empty() and not Outfits.forget(who, 0), "forgotten")
	var junk := [null, 5, {}, {"gear": 1}, {"name": 5, "pic": "no", "gear": {"head": COAT, "body": [HAT, ""], "back": ["tools:leather_bag", ""],
		"feet": ["no:such", ""], "legs": [1, 2], "neck": null}}]
	_check(Outfits.clean(junk) == [{"name": "", "pic": "snow", "gear": {}}] and Outfits.clean("x") == [], "junk of a save is left out: %s" % [Outfits.clean(junk)])


func _test_pictures() -> void:
	_check(OutfitList.NAMES.keys() == Outfits.PICTURES and Outfits.PICTURES.all(func(p: String) -> bool: return UiStyle.icon(p) != null),
		"every picture has a name and is drawn")
