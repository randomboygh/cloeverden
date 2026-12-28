extends "res://tests/unit/test_case.gd"
## Mastery of a kind of thing (backlog 2х item 9): what kind a thing is; a work teaches the hand by its recipe's level,
## less for the same thing again; each level makes the next things better, past 100 into masterpieces, never past a
## recipe's own limit; the hallmark of the hand goes with the maker's name; no land for its levels, no fading.

const Skills := preload("res://src/shared/content/skills.gd")
const SkillSet := preload("res://src/shared/game/player/skill_set.gd")
const Marks := preload("res://src/shared/game/craft/marks.gd")
const Mastery := preload("res://src/shared/game/craft/mastery.gd")
const StationLoads := preload("res://src/shared/game/placed/station_loads.gd")
const RemotePlaced := preload("res://src/client/net/remote_placed.gd")

const AXE := "tools:stone_axe"
const HAT := "tools:fiber_hat"
const STOOL := "tools:stool"


## One who makes: a character with skills and a name (Marks.name_of reads it).
class Maker extends Survivor:
	var player_name := "Аня"


func run() -> void:
	_test_kinds()
	_test_sample()
	_test_learning()
	_test_better()
	_test_hallmark()
	_test_at_work()
	_test_given_back()
	_test_station()
	_test_set_down()
	_test_set_down_anew()


func _test_kinds() -> void:
	for t: Array in [["tools", AXE], ["tools", "tools:bone_needle"], ["tools", "tools:fishing_rod"], ["arms", "tools:stone_sword"],
			["arms", "tools:wooden_bow"], ["clothes", HAT], ["clothes", "tools:leather_bag"], ["clothes", "animals:wool_scarf"],
			["ornaments", "tools:gold_ring"], ["ornaments", "tools:hair_feather"], ["furniture", STOOL], ["furniture", "tools:chest"], ["furniture", "tools:pipe"]]:
		_check(Mastery.kind_of(t[1]) == t[0], "%s is of the %s" % [t[1], t[0]])
	for id: String in ["resources:stone", "tools:pot", "materials:crucible", "tools:torch", "animals:roasted_meat", "tools:sign", ""]:
		_check(Mastery.kind_of(id) == "", "no hand masters %s" % id)
	for kind: String in Mastery.KINDS:
		_check(Skills.is_hand(Skills.of_role(kind)), "%s has a mastery" % kind)


## A mastery is shown by the thing its record names; in a world without it by another of its kind, by none where there is none.
func _test_sample() -> void:
	var by_id: Dictionary = Items.BY_ID
	var ids: PackedStringArray = Items.IDS
	var hands := Skills.ALL.filter(func(s: Dictionary) -> bool: return Skills.is_hand(s))
	_check(hands.all(func(s: Dictionary) -> bool: return Mastery.sample(s) == s.item), "each by its own thing")
	Items.BY_ID = by_id.duplicate()
	for s: Dictionary in hands:
		Items.BY_ID.erase(s.item)
	Items.IDS = PackedStringArray(Items.BY_ID.keys())
	var others := hands.map(func(s: Dictionary) -> String: return Mastery.sample(s))
	var right := range(hands.size()).all(func(i: int) -> bool:
		return others[i] != "" and others[i] != hands[i].item and Mastery.kind_of(others[i]) == hands[i].role)
	Items.BY_ID = {}
	Items.IDS = PackedStringArray()
	var none := hands.all(func(s: Dictionary) -> bool: return Mastery.sample(s) == "")
	Items.BY_ID = by_id
	Items.IDS = ids
	_check(right, "without them by others of their kinds: %s" % [others])
	_check(none, "with nothing of the kind by none")


func _test_learning() -> void:
	var sk := SkillSet.new()
	var r := Crafting.get_recipe(AXE)
	Mastery.learn(sk, r, 1.0)
	_check(is_equal_approx(sk.points_of(Skills.of_role("tools").id), 1.0), "a stone axe is a point")
	var steel := Crafting.get_recipe("tools:steel_axe")
	Mastery.learn(sk, steel, 0.5)
	_check(is_equal_approx(sk.points_of(Skills.of_role("tools").id), 1.0 + 0.5 * (1.0 + Mastery.PER_LEVEL * steel.level)), "a steel one more, half of it when repeated")
	Mastery.learn(sk, Crafting.get_recipe("materials:cord"), 1.0)
	_check(sk.points.size() == 1, "planks teach the hand nothing: %s" % [sk.points])
	sk.gain("tools", 1000.0)
	_check(sk.level_of("tools") == 5 and sk.total() == 0, "the last level adds no land")
	var had := sk.points_of(Skills.of_role("tools").id)
	sk.rest(500.0)
	_check(sk.points_of(Skills.of_role("tools").id) == had, "the hand never forgets")
	var copy := SkillSet.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(sk.to_dict())))
	_check(copy.level_of("tools") == 5, "a save keeps it")


func _test_better() -> void:
	var w := _flat(32)
	var placed := _placed(w)
	var who := Maker.new()
	who.at = Vector3(10.5, 1.0, 10.5) * WorldData.CELL
	placed.put("tools:workbench", Vector3i(12, 1, 10))
	var shop := Workshop.new(who, placed, Rules.of({"instant_craft": true}))
	var q := _make(shop, HAT, 60)
	_check(q == 50, "a hand not practised makes it plain: %d" % q)
	_check(who.skills.points_of(Skills.of_role("clothes").id) > 0.0, "and learns")
	who.skills.gain("clothes", Skills.need(Skills.of_role("clothes"), 2))
	q = _make(shop, HAT, 60)
	_check(q == 58, "two hallmarks on, 8 better: %d" % q)
	who.skills.gain("clothes", 1000.0)
	who.skills.gain("craft", Skills.need(Skills.of_role("craft"), 10))
	q = _make(shop, HAT, 100)
	_check(q == Quality.BEST and Quality.grade(q) == Quality.GRADES.size() - 1, "the best hand of the best things makes a masterpiece: %d" % q)
	_check(is_equal_approx(Quality.lasts(q), 1.7), "it warms and lasts 1.7 times a plain one")
	_check(Quality.faster(q) == Quality.faster(Quality.MAX), "but swings no faster than one of 100")
	who.skills.gain("tools", 1000.0)
	q = _make(shop, "tools:wooden_pickaxe", 100)
	_check(q == int(Crafting.get_recipe("tools:wooden_pickaxe").quality_cap), "a wooden pickaxe stays a poor one: %d" % q)
	q = _make(shop, "materials:cord", 100)
	_check(q == Quality.MAX, "a cord is never past 100: %d" % q)


## Makes recipe `id` in `shop` of materials of quality `of`: the quality of the thing it makes. The bag is emptied.
func _make(shop, id: String, of: int) -> int:
	var inv = shop.who.inventory
	inv.take_all()
	var r := Crafting.get_recipe(id)
	for n: String in r.needs:
		inv.add(n, r.needs[n], 0, null, of)
	_check(shop.start(r) == 1, "%s started: %s" % [id, shop.why_not(r)])
	shop.update(0.01)
	var i := _slot(inv, r.makes)
	return inv.quality_at(i) if i >= 0 else -1


func _test_hallmark() -> void:
	var w := _flat(32)
	var placed := _placed(w)
	var who := Maker.new()
	who.at = Vector3(10.5, 1.0, 10.5) * WorldData.CELL
	var shop := Workshop.new(who, placed, Rules.of({"instant_craft": true}))
	_make(shop, HAT, 50)
	var by := Inventory.maker_of(who.inventory.slots[_slot(who.inventory, HAT)])
	_check(Marks.name_in(by) == "Аня" and Marks.hallmark_in(by) == 0, "a hand not practised signs its name alone")
	who.skills.gain("clothes", Skills.need(Skills.of_role("clothes"), 3))
	_make(shop, HAT, 50)
	var hat := _slot(who.inventory, HAT)
	by = Inventory.maker_of(who.inventory.slots[hat])
	_check(Marks.name_in(by) == "Аня" and Marks.hallmark_in(by) == 3, "three levels on, the hallmark stands by the name: %s" % by.c_escape())
	who.inventory.set_dye(hat, "plants:dye_red")
	_check(who.inventory.wear(hat) == "" and Marks.hallmark_in(who.inventory.gear_by.get("head", "")) == 3, "worn, it keeps the hallmark")
	var copy := Inventory.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(who.inventory.to_dict())))
	_check(Marks.hallmark_in(copy.gear_by.get("head", "")) == 3, "a save keeps it")
	who.inventory.add(STOOL, 1, 0, null, 110, Marks.join(STOOL, "", Marks.signature("Аня", 5)))
	_check(placed.put_from_bag(who, STOOL, 0, 40), "a hallmarked stool set down")
	var e: Dictionary = placed.things[-1]
	_check(Marks.hallmark_in(e.get("mark", "")) == 5 and Marks.name_in(e.mark) == "Аня", "it keeps the hallmark: %s" % [e])
	_check(Marks.signature("Аня" + Marks.HALLMARK + "9", 99) == "Аня 9" + Marks.HALLMARK + "5" and Marks.signature(" ", 3) == ""
		and Marks.hallmark_in("Аня" + Marks.HALLMARK + "77") == 5 and Marks.hallmark_in("Аня" + Marks.HALLMARK + "x") == 0, "a hallmark is made safe")


## A tool of a master's hand keeps its hallmark at work, sharpened, mended and from a save; a bag of one opened and closed too.
func _test_at_work() -> void:
	const BAG := "tools:leather_bag"
	var inv := Inventory.new()
	inv.add(AXE, 1, 0, null, 115, Marks.join(AXE, "", Marks.signature("Аня", 5)))
	inv.add(BAG, 1, 0, null, 104, Marks.join(BAG, "", Marks.signature("Аня", 5)))
	var kept := func(what: String) -> void:
		for i in 2:
			var by := Inventory.maker_of(inv.slots[i])
			_check(Marks.name_in(by) == "Аня" and Marks.hallmark_in(by) == 5 and inv.quality_at(i) == [115, 104][i], "%s, it keeps the hallmark: %s" % [what, inv.slots[i]])
	for k in 20:
		inv.wear_tool(AXE, int(Items.get_item(AXE).durability))
	var inside := Inventory.new(4)
	inside.add("resources:log", 1)
	inv.close(1, inside)
	_check(inv.worn(0) == 20 and Inventory.held(inv.slots[1]) != null, "an axe is worn by its strokes, a bag holds a log: %s" % [inv.slots.slice(0, 2)])
	kept.call("at work")
	inv.sharpen(0, 4)
	_check(inv.worn(0) == 0 and Inventory.ground_of(inv.slots[0]) == 4, "a whetstone grinds four strokes off it")
	kept.call("sharpened")
	inv.from_dict(JSON.parse_string(JSON.stringify(inv.to_dict())))
	_check(Inventory.ground_of(inv.slots[0]) == 4, "a save keeps what is ground off")
	kept.call("from a save")
	inv.mend(0)
	_check(Inventory.ground_of(inv.slots[0]) == 0, "mended, it is whole")
	kept.call("mended")


## A job cancelled gives back another's masterpiece it took as it was: as good, in its dye, by its own maker, not by the
## one who took it; kept so in a save.
func _test_given_back() -> void:
	var placed := _placed(_flat(32))
	var who := Maker.new()
	who.at = Vector3(10.5, 1.0, 10.5) * WorldData.CELL
	who.skills.gain("arms", 1000.0)
	who.skills.gain("craft", 1000000.0)
	placed.put("tools:workbench", Vector3i(12, 1, 10))
	var shop := Workshop.new(who, placed, Rules.new())
	var r := Crafting.get_recipe("tools:composite_bow")
	const BOW := "tools:wooden_bow"
	var text := Marks.join(BOW, "", Marks.signature("Лёва", 5))
	for saved: bool in [false, true]:
		who.inventory.take_all()
		for id: String in r.needs:
			if id != BOW:
				who.inventory.add(id, r.needs[id])
		who.inventory.add(BOW, 1, 7, null, 113, text)
		_check(shop.start(r) == 1 and _slot(who.inventory, BOW) < 0, "a bow is taken for a better one: %s" % [Lang.t(shop.why_not(r))])
		if saved:
			shop.from_dict(JSON.parse_string(JSON.stringify(shop.to_dict())))
		shop.cancel(0)
		var slot := _slot(who.inventory, BOW)
		_check(slot >= 0 and who.inventory.slots[slot] == [BOW, 1, 7, null, 113, text], "cancelled%s, it is given back as it was: %s" % [", from a save" if saved else "", who.inventory.slots])
	var queue := CraftQueue.new()
	for bad: Variant in [["tools:wooden_bow", 1, 0, 50, 5], ["tools:wooden_bow", 1, 0, 50, "", ""], ["tools:wooden_bow", 1, 0, "", ""]]:
		queue.from_dict({"jobs": [{"recipe": r.id, "left": 1.0, "n": 1, "took": [bad]}]})
		_check(not queue.jobs[0].has("took"), "a save's odd stack is not read: %s" % [bad])
	queue.from_dict({"jobs": [{"recipe": r.id, "left": 1.0, "n": 1, "took": [["resources:stone", 2, 0, 50, "x" + Marks.MARK + "Лёва"]]}]})
	_check(queue.jobs[0].took == [["resources:stone", 2, 0, 50, "x"]], "a stone bears no maker's name: %s" % [queue.jobs[0].took])


## What a station makes by itself is as much better for the hand that laid it in, bears its hallmark, and teaches it once
## it is done; what comes beside it is no work of the hand. No station of the game makes such a thing by itself: clay turns
## into hats here instead of bricks.
func _test_station() -> void:
	const CLAY := "resources:clay"
	var r := Crafting.get_recipe("tools:brick")
	var was: String = r.makes
	r.makes = HAT
	var placed := _placed(_flat(48))
	var who := Maker.new()
	who.at = Vector3(10.5, 1.0, 10.5) * WorldData.CELL
	var kiln := placed.put("tools:kiln", Vector3i(12, 1, 10), {"fuel": 3000.0})
	var shop := Workshop.new(who, placed, Rules.new())
	var clothes: String = Skills.of_role("clothes").id
	who.skills.gain("clothes", Skills.need(Skills.of_role("clothes"), 2))
	who.skills.gain("craft", Skills.need(Skills.of_role("craft"), r.level))
	var had := who.skills.points_of(clothes)
	who.inventory.add(CLAY, int(r.needs[CLAY]) * 3)
	_check(StationLoads.lay(shop, kiln, who.inventory, _slot(who.inventory, CLAY)) > 0 and who.skills.points_of(clothes) == had,
		"laid into a station, it teaches nothing yet: %s" % [Lang.t(shop.why_not(r))])
	kiln.items.work(1000.0)
	var hat := _slot(kiln.items, HAT)
	var by: String = Inventory.maker_of(kiln.items.slots[hat]) if hat >= 0 else ""
	_check(hat >= 0 and kiln.items.quality_at(hat) == 58 and Marks.name_in(by) == "Аня" and Marks.hallmark_in(by) == 2,
		"done, it is 8 better and bears two hallmarks: %s" % [kiln.items.slots])
	StationLoads.reward(shop, r.id, 3)
	_check(who.skills.points_of(clothes) > had + 1.0, "and the hand learns by it: %s" % (who.skills.points_of(clothes) - had))
	kiln.items.take_all()
	kiln.items.lay_work(0, Inventory.stack(CLAY, 1), {"days": 1.0, "recipe": r.id, "times": 1, "gives": [[HAT, 1, 1.0], [CLAY, 1, 1.0]],
		"with": [], "was": 0, "q": 113, "text": "", "by": 0})
	kiln.items.work(1000.0)
	_check(kiln.items.quality_at(_slot(kiln.items, HAT)) == 113 and kiln.items.quality_at(_slot(kiln.items, CLAY)) == Quality.MAX,
		"a masterpiece has plain things beside it: %s" % [kiln.items.slots])
	r.makes = was


## A thing set down keeps how good it came out beside its maker's hallmark: in the save, moved and dyed, and back in the
## bag; one that carries no maker's name, or a plain one, says nothing of it.
func _test_set_down() -> void:
	var placed := _placed(_flat(48))
	var who := Who.new()
	who.position = Vector3(10.5, 1.0, 10.5) * WorldData.CELL
	var by := Marks.signature("Аня", 5)
	who.inventory.add(STOOL, 1, 0, null, 114, Marks.join(STOOL, "", by))
	_check(placed.put_from_bag(who, STOOL, 0, 40), "a masterpiece of a stool set down")
	var e: Dictionary = placed.things[-1]
	_check(e.get("quality", 0) == 114 and e.get("mark", "") == by, "it keeps its quality: %s" % [e])
	var rec: Dictionary = JSON.parse_string(JSON.stringify(Placed.record(e)))
	var again := _placed(_flat(48))
	var back := again.put(STOOL, Vector3i(4, 1, 4), Placed.more_of(rec))
	_check(back.get("quality", 0) is int and back.get("quality", 0) == 114, "a save keeps it: %s" % [rec])
	_check(placed.dye(who, e, "plants:dye_blue"), "it is dyed")
	e = placed.at(e.cell)
	var at: Vector3i = e.cell
	_check(placed.move(who, e, at, posmod(e.turn + 1, 4)), "and turned")
	e = placed.at(at)
	_check(e.get("quality", 0) == 114 and e.get("mark", "") == by and e.get("text", "") == "plants:dye_blue", "still as good: %s" % [e])
	_check(placed.take_up(who, e), "taken up")
	var slot := _slot(who.inventory, STOOL)
	_check(who.inventory.quality_at(slot) == 114 and Inventory.maker_of(who.inventory.slots[slot]) == by, "it is as good in the bag: %s" % [who.inventory.slots])
	who.inventory.take_all()
	who.inventory.add("tools:chest", 1, 0, {"slots": [["resources:stone", 3]]}, 81, Marks.join("tools:chest", "", "Аня"))
	_check(placed.put_from_bag(who, "tools:chest", 0, 40), "a full chest set down")
	e = placed.things[-1]
	_check(e.get("quality", 0) == 81 and e.items.count("resources:stone") == 3 and placed.take_up(who, e)
		and who.inventory.quality_at(_slot(who.inventory, "tools:chest")) == 81, "and taken up full, it is as good: %s" % [who.inventory.slots])
	var x := 2
	for t: Array in [["tools:wooden_chair", 50, false], ["tools:wooden_chair", 900, true], ["tools:wooden_chair", -5, true], ["tools:sign", 90, false]]:
		x += 4
		var one := placed.put(t[0], Vector3i(x, 1, 30), {"quality": t[1]})
		_check(one.has("quality") == t[2] and Placed.record(one).has("quality") == t[2], "%s of quality %d says so: %s" % t)
		_check(not one.has("quality") or one.quality >= Quality.MIN and one.quality <= Quality.BEST, "within its bounds: %s" % [one])


## What is done to a table where it stands leaves its quality and its hallmark as they were; another's game is told of
## both, and forgets them when a plain table takes its place.
func _test_set_down_anew() -> void:
	var placed := _placed(_flat(48))
	var who := Who.new()
	who.position = Vector3(12.5, 1.0, 21.5) * WorldData.CELL
	var by := Marks.signature("Аня", 2)
	var table := placed.put("tools:table", Vector3i(10, 1, 20), {"mark": by, "quality": 88})
	who.inventory.add("tools:table_vase", 1)
	who.item = "tools:table_vase"
	_check(placed.tap_top(who, table, Vector3i(11, 1, 21)), "a vase is set on a table")
	table = placed.at(Vector3i(10, 1, 20))
	_check(table.get("mark", "") == by and table.get("quality", 0) == 88, "the table is as good, and says whose it is: %s" % [table])
	var copy := RemotePlaced.new()
	copy.world = _flat(48)
	copy.read_footprints()
	copy.take_prop(Placed.record(table))
	_check(copy.at(Vector3i(10, 1, 20)).get("quality", 0) == 88 and copy.at(Vector3i(10, 1, 20)).get("mark", "") == by, "another's game is told of it")
	copy.take_prop({"item": "tools:table", "cell": [10, 1, 20]})
	_check(not copy.at(Vector3i(10, 1, 20)).has("quality") and not copy.at(Vector3i(10, 1, 20)).has("mark"), "and of a plain one in its place")


## The slot of `inv` holding `id`, -1 for none.
func _slot(inv, id: String) -> int:
	for i: int in inv.slots.size():
		if inv.slots[i] != null and inv.slots[i][0] == id:
			return i
	return -1
