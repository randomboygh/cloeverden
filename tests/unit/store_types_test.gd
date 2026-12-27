extends "res://tests/unit/test_case.gd"
## The types the bag's window parts the storages near by (StoreTypes) and the headings over them (StoreHeads, HeadStrip).

const StoreTypes := preload("res://src/client/ui/bag/store_types.gd")
const StoreHeads := preload("res://src/client/ui/bag/store_heads.gd")
const HeadStrip := preload("res://src/client/ui/kit/head_strip.gd")
const FoldStrip := preload("res://src/client/ui/kit/fold_strip.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Settings := preload("res://src/client/ui/settings/settings.gd")


## What of the game the headings look at.
class Game:
	var settings
	var clock := {"season": 1}
	var character := Hands.new()


## A player with something in the hand.
class Hands:
	var item := ""

	func held() -> String:
		return item


func run() -> void:
	_test_types()
	_test_parted()
	_test_ready()
	_test_heads()
	_test_heads_found()
	_test_ready_in()
	_test_head_strip()


func _store(item: String, things := []) -> Dictionary:
	var e := {"item": item, "items": Inventory.new(maxi(int(Items.get_item(item).storage), 1)), "cell": Vector3i(checks, 0, 0)}
	for i in things.size():
		e.items.slots[i] = Inventory.stack(things[i], 1)
	return e


## Every storage of the game has its type by what it does, one lying in the bag is of the bag, and a new field that makes
## a storage more than a chest (Items.MORE_THAN_CHEST) is not left without one.
func _test_types() -> void:
	var left := Items.MORE_THAN_CHEST.filter(func(field: String) -> bool: return not StoreTypes.BY_FIELD.has(field))
	_check(left.is_empty() and StoreTypes.BY_FIELD.size() == Items.MORE_THAN_CHEST.size(), "each field that makes a storage more than a chest has a type: %s" % [left])
	var types := {}
	for id: String in ["tools:chest", "tools:cupboard", "tools:travel_box", "tools:kiln", "core:campfire", "tools:drying_rack", "plants:compost_bin",
			"plants:fermenting_barrel", "animals:cheese_press", "tools:trap", "tools:snare", "tools:fish_trap", "tools:crayfish_trap", "plants:log_hive",
			"animals:nest", "animals:feeder", "animals:haystack"]:
		if not Items.has(id):
			_check(false, "there is no %s" % id)
			continue
		types.get_or_add(StoreTypes.of({"item": id}), []).append(id.get_slice(":", 1))
	_check(types == {"keep": ["chest", "cupboard", "travel_box"], "make": ["kiln", "campfire", "drying_rack", "compost_bin", "fermenting_barrel", "cheese_press"],
		"catch": ["trap", "snare", "fish_trap", "crayfish_trap"], "yard": ["log_hive", "nest", "feeder", "haystack"]}, "the storages by type: %s" % [types])
	_check(StoreTypes.of({"item": "tools:kiln", "packed": true}) == "bag", "one lying in the bag is of the bag, whatever it is")
	var chests := Array(Items.IDS).filter(func(id: String) -> bool: return Items.is_chest(id) and StoreTypes.of({"item": id}) != "keep")
	_check(chests.is_empty(), "every ordinary chest keeps things: %s" % [chests])
	for type: String in StoreTypes.TYPES:
		_check(UiStyle.has_icon(StoreTypes.TYPES[type][0]) and Lang.t(StoreTypes.TYPES[type][1]) != StoreTypes.TYPES[type][1], "%s has its picture and its name" % type)


func _test_parted() -> void:
	var near := ["tools:kiln", "tools:chest", "animals:nest", "tools:forge", "tools:trap", "tools:cupboard"].map(func(id: String) -> Dictionary: return {"item": id})
	near.append({"item": "tools:chest", "packed": true})
	var got := StoreTypes.parted(near).map(func(e: Dictionary) -> String: return e.item.get_slice(":", 1) + (" in the bag" if e.has("packed") else ""))
	_check(got == ["chest", "cupboard", "kiln", "forge", "trap", "nest", "chest in the bag"], "type by type, in each as they came: %s" % [got])


## What is ready in a storage: made, caught or laid there; never what is put in for it or still worked on.
func _test_ready() -> void:
	var kiln := _store("tools:kiln", ["resources:brick", "resources:clay"])
	kiln.items.works[1] = {}
	_check(StoreTypes.ready(kiln) == [0], "of a kiln what is done, not what is still fired: %s" % [StoreTypes.ready(kiln)])
	for one: Array in [
			["plants:fermenting_barrel", ["plants:apple_juice", "plants:cider", "plants:vinegar", "plants:kvass_wort"], [1, 2]],
			["animals:cheese_press", ["animals:young_cheese", "animals:cheese", "animals:aged_cheese"], [1, 2]],
			["plants:log_hive", ["plants:bee_colony", "plants:honeycomb"], [1]],
			["tools:trap", ["tools:live_rabbit"], [0]], ["tools:trap", ["plants:carrot"], []],
			["tools:snare", ["plants:raspberry"], []], ["tools:snare", ["core:rot"], []],
			["animals:nest", ["animals:egg"], [0]], ["animals:feeder", ["plants:grain"], []], ["animals:haystack", ["resources:fiber"], []],
			["tools:chest", ["animals:egg"], []]]:
		var got := StoreTypes.ready(_store(one[0], one[1]))
		_check(got == one[2], "of %s in %s ready are %s: %s" % [one[1], one[0], one[2], got])


## The headings stand over storages of two types or more; one folded hides its storages, unless they are searched or led
## to, and stays folded.
func _test_heads() -> void:
	var was: String = Settings.path
	Settings.path = "user://test_store_heads.cfg"
	var game := Game.new()
	game.settings = Settings.new(null)
	var own := FoldStrip.new("backpack", "bag")
	var heads := StoreHeads.new(game, own)
	heads.may_take = func(_e: Dictionary) -> bool: return true
	var list := VBoxContainer.new()
	var put := func(stores: Array) -> Array:
		heads.make(stores)
		var over := []
		for e: Dictionary in stores:
			over.append(heads.over(e).size())
			for n: Control in heads.over(e):
				list.add_child(n)
		heads.refresh(false, func(e: Dictionary) -> String: return "chest" if e.item == "tools:chest" else "barrel", {})
		return over
	var ways := func() -> Array: return heads._ways.keys().filter(func(type: String) -> bool: return heads._ways[type].visible)
	var chest := _store("tools:chest")
	var barrel := _store("tools:barrel")
	var kiln := _store("tools:kiln", ["resources:brick"])
	_check(put.call([chest, barrel]) == [0, 0] and ways.call() == [] and not own._buttons.visible, "over storages of one type no heading, no way to it")
	_check(put.call([chest, barrel, kiln]) == [2, 0, 2] and ways.call() == ["keep", "make"], "of two types one over the first of each, and the ways to them")
	_check(heads.heads.keep.take == null and not heads.heads.make.take.disabled and heads._ways.make.get_child(0).visible and not heads._ways.keep.get_child(0).visible,
		"what is ready in the kiln lights its button and the tick of its way")
	var turned := [0]
	heads.turned.connect(func() -> void: turned[0] += 1)
	heads.heads.keep.line.pressed.emit()
	heads.refresh(false, func(e: Dictionary) -> String: return "chest" if e.item == "tools:chest" else "barrel", barrel)
	_check(turned[0] == 1 and not heads.shows(chest, false) and not heads.shows(barrel, false) and heads.shows(kiln, false), "a tap on a heading folds its storages alone")
	_check(not heads.heads.keep.part.open and heads.heads.make.part.open and heads.holder(chest, null) == heads.heads.keep.part.column, "what its strip folds holds theirs")
	_check(heads.heads.keep.line._shown == {"chest": false, "barrel": true} and heads.heads.keep.line._pictures.visible and not heads.heads.make.line._pictures.visible,
		"and shows their pictures, that of the one the buttons work with lit: %s" % [heads.heads.keep.line._shown])
	_check(heads.shows(chest, true), "a search looks into them all the same")
	var led := []
	heads.led.connect(led.append)
	heads._ways.keep.pressed.emit()
	_check(led == ["keep"] and heads.shows(chest, false), "the way to them shows them")
	var next := Settings.new(null)
	next.load()
	_check(next.folds("keep") and not next.folds("make"), "but the device keeps them folded")
	heads.forget()
	_check(not heads.shows(chest, false), "and so they are the next time")
	var took := []
	heads.taken.connect(took.append)
	heads.heads.make.take.pressed.emit()
	_check(took == [[kiln]], "its button asks to empty the storages under it")
	_check(put.call([kiln]) == [0] and list.get_child_count() == 0 and heads.shows(kiln, false), "with one type left the headings go")
	own.free()
	list.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.path))
	Settings.path = was


## A search leaves the storages that hold what it looks for (`found`), those of a folded type too. A heading with none of
## them goes, and the way to it; the number, the pictures and the button of one that stays are of those left. A tap folds
## them till something else is looked for, and the device hears nothing of it.
func _test_heads_found() -> void:
	var was: String = Settings.path
	Settings.path = "user://test_store_found.cfg"
	var game := Game.new()
	game.settings = Settings.new(null)
	game.settings.set_folded("keep", true)
	var own := FoldStrip.new("backpack", "bag")
	var heads := StoreHeads.new(game, own)
	heads.may_take = func(_e: Dictionary) -> bool: return true
	var chest := _store("tools:chest", ["resources:log"])
	var barrel := _store("tools:barrel")
	var kiln := _store("tools:kiln", ["resources:brick"])
	var forge := _store("tools:kiln", ["resources:brick"])
	forge.cell.x += 1
	var kept := [chest, forge]
	heads.found = func(e: Dictionary) -> bool: return kept.any(func(k: Dictionary) -> bool: return is_same(k, e))
	heads.make([chest, barrel, kiln, forge])
	var list := VBoxContainer.new()
	for h: Dictionary in heads.heads.values():
		list.add_child(h.gap)
		list.add_child(h.box)
	var picture := func(e: Dictionary) -> String: return "chest" if e.item == "tools:chest" else "barrel"
	var seen := func(searching: bool) -> Array: return [chest, barrel, kiln, forge].map(func(e: Dictionary) -> bool: return heads.shows(e, searching))
	heads.refresh(false, picture, {})
	_check(seen.call(false) == [false, false, true, true] and heads.heads.make.shown.size() == 2, "with no search all but those folded")
	heads.refresh(true, picture, {})
	_check(seen.call(true) == [true, false, false, true], "a search leaves what holds it, folded or not: %s" % [seen.call(true)])
	_check(heads.heads.make.shown == [forge] and heads.heads.make.box.visible and heads.heads.keep.box.visible, "the headings count those left")
	var took := []
	heads.taken.connect(took.append)
	heads.heads.make.take.pressed.emit()
	_check(took.size() == 1 and took[0].size() == 1 and is_same(took[0][0], forge), "and the button takes out of them alone")
	kept.erase(chest)
	heads.refresh(true, picture, {})
	_check(not heads.head_shows("keep") and not heads.heads.keep.box.visible and not heads._ways.keep.visible and heads._ways.make.visible,
		"a type with none of them has no heading and no way to it")
	heads.heads.make.line.pressed.emit()
	_check(seen.call(true) == [false, false, false, false] and seen.call(false) == [false, false, true, true], "a tap folds what is found")
	var next := Settings.new(null)
	next.load()
	_check(not next.folds("make") and not game.settings.folds("make"), "for the search alone")
	heads._ways.make.pressed.emit()
	_check(heads.shows(forge, true), "the way to them opens them again")
	heads.heads.make.line.pressed.emit()
	heads.search_anew()
	_check(heads.shows(forge, true), "as another search does")
	own.free()
	list.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.path))
	Settings.path = was


## The button of a heading takes no honey that would cost a sting, nor what the land keeps from the player.
func _test_ready_in() -> void:
	var game := Game.new()
	var own := FoldStrip.new("backpack", "bag")
	var heads := StoreHeads.new(game, own)
	var may := [true]
	heads.may_take = func(_e: Dictionary) -> bool: return may[0]
	var hive := _store("plants:log_hive", ["plants:bee_colony", "plants:honeycomb"])
	var got := [heads.ready_in(hive)]
	game.clock.season = Clock.WINTER
	got.append(heads.ready_in(hive))
	game.clock.season = 1
	var smoker := Array(Items.IDS).filter(func(id: String) -> bool: return Items.get_item(id).get("calms_bees", false) and Items.get_item(id).get("light", 0.0) <= 0.0)
	if not smoker.is_empty():
		game.character.item = smoker[0]
		got.append(heads.ready_in(hive))
	_check(got == [[], [1], [1]].slice(0, got.size()), "honey only while its bees sting nobody: %s" % [got])
	may[0] = false
	_check(heads.ready_in(_store("tools:kiln", ["resources:brick"])).is_empty(), "nothing out of another's land")
	own.free()


## The heading's strip (HeadStrip): the pictures of what is folded give way to its name.
func _test_head_strip() -> void:
	# Out of the tree a strip is measured once: one for each width.
	var seen := func(wide: float) -> int:
		var strip := HeadStrip.new("chest", "Storage")
		strip.show_folded({"chest": false, "barrel": true, "sack": false})
		strip.size.x = wide
		strip._fit()
		var n: int = strip._pictures.get_children().filter(func(r: Control) -> bool: return r.visible).size()
		strip.free()
		return n
	var name := ceilf(UiStyle.text_width("Storage"))
	var shown := [400.0, name + 86.0, name + 40.0].map(seen)
	_check(shown == [3, 2, 0], "with less room fewer pictures: %s" % [shown])
	var h := HeadStrip.new("chest", "Storage")
	h.show_done(4)
	_check(h._done.visible and h._done_count.text == "4", "how much is ready stands beside a tick")
	h.show_done(0)
	_check(not h._done.visible, "nothing ready, no tick")
	h.show_folded({"chest": false})
	var there := []
	for how: Callable in [h.show_open.bind(false), h.lean.bind(0.75), h.show_open.bind(true)]:
		how.call()
		there.append([h._pictures.visible, h._pictures.modulate.a])
	_check(there == [[true, 1.0], [true, 0.25], [false, 0.0]], "the pictures of what is folded go as it opens: %s" % [there])
	h.free()
