extends "res://tests/unit/test_case.gd"
## The line on where a thing never had comes from (WayWords.hint, backlog 2ш item 3), what the knowledge book tells beside
## a «?»: every thing a recipe nearly known may lack has words of its own; those of the first day are the guide's; only
## what is in the world by itself is told of; the way that can be gone now comes first, and so do the places met; a thing
## of a few lands is told with them.

const WayWords := preload("res://src/client/ui/book/way_words.gd")
const ContentWays := preload("res://src/shared/content/content_ways.gd")
const FirstDay := preload("res://src/client/game/first_day.gd")


func run() -> void:
	_test_every_thing()
	_test_first_things()
	_test_kinds_of_ways()
	_test_who_asks()
	_test_lands()


static func _who(seen: Array, met := {}) -> Knowledge:
	var k := Knowledge.new()
	k.from_dict({"seen": seen, "creatures": met.get("creatures", {}), "plants": met.get("plants", {})})
	return k


static func _title(kind: String, id: String) -> String:
	return Lang.t(Content.find(kind, id).title)


## No «?» is left without an answer: whatever a recipe nearly known may lack that no recipe known makes.
func _test_every_thing() -> void:
	var ways := ContentWays.shared()
	var made := {}
	for r: Dictionary in Crafting.RECIPES:
		made[r.makes] = true
	var k := _who(["resources:branch"])
	var last := Lang.t("[step_missing]")
	var asked := {}
	var bad := []
	for r: Dictionary in Crafting.RECIPES:
		for key: String in Crafting.takes(r):
			if asked.has(key) or Crafting.takes(r).size() < 2 or Crafting.items_for(key).all(func(id: String) -> bool: return made.has(id) and not ways.given(id)):
				continue
			asked[key] = WayWords.hint(key, k)
			if asked[key] in ["", last] or "%" in asked[key] or "[" in asked[key]:
				bad.append([key, asked[key]])
	_check(asked.size() > 60 and bad.is_empty(), "every one of the %d things a recipe may lack is told of: %s" % [asked.size(), bad])


func _test_first_things() -> void:
	var k := _who([])
	for id: String in ["resources:branch", "resources:fiber", "resources:flint", "resources:log"]:
		var said := Lang.t(FirstDay.where(id))
		var line := WayWords.hint(id, k)
		_check(said != "" and line.to_lower() == said.to_lower() and line[0] == line[0].to_upper(), "%s is told in the guide's words: %s" % [id, line])


func _test_kinds_of_ways() -> void:
	var ways := ContentWays.shared()
	_check(ways.given("resources:fiber") and ways.given("resources:flint") and ways.given("materials:seashell"),
		"grass, the ground and the sea give of themselves")
	_check(not ways.given("materials:planks") and not ways.given("materials:cord") and not ways.given("plants:cider"),
		"a block dug back, a thing made and one that turns into another are not the world's")
	var k := _who(["resources:branch"])
	var hide := WayWords.hint("animals:hide", k)
	_check(hide == Lang.f("[way_hunt_s]", [", ".join([_title("creatures", "animals:deer"), _title("creatures", "animals:sheep"), _title("creatures", "animals:goat"), "…"])]),
		"a hide comes of the hunt, off the beasts whose carcass gives it, the commonest first, those of many lands before those of the mountains: %s" % hide)
	_check(WayWords.hint("plants:carrot", k) == Lang.f("[way_bed_s]", [Lang.t(Items.title("plants:carrot_seeds"))]),
		"a crop is grown of its seeds: %s" % WayWords.hint("plants:carrot", k))
	_check(WayWords.hint("animals:pearl", k) == Lang.f("[way_out_of_s]", [Lang.t(Items.title("animals:mussel"))]),
		"a by-product comes out of what its recipe takes: %s" % WayWords.hint("animals:pearl", k))
	_check(WayWords.hint("plants:moss", k) == Lang.f("[way_gather_s]", [_title("plants", "plants:moss")]),
		"what hands pull up is gathered, not mown: %s" % WayWords.hint("plants:moss", k))
	var fish := WayWords.hint("group/fish", k)
	_check(fish.ends_with("…") and fish.count(",") == WayWords.NAMES, "a group is told in %d names: %s" % [WayWords.NAMES, fish])


## The same thing for one with another bag and other meetings.
func _test_who_asks() -> void:
	var bare := WayWords.hint("resources:stone", _who([]))
	var armed := WayWords.hint("resources:stone", _who(["tools:stone_pickaxe"]))
	var rock := _title("materials", "core:stone")
	_check(not rock in bare and bare != "" and armed.begins_with(Lang.f("[way_dig_s]", [rock])),
		"bare hands are sent to loose stone, one with a pickaxe to the rock: %s; %s" % [bare, armed])
	var met := WayWords.hint("animals:hide", _who([], {"creatures": {"animals:wolf": ["seen"]}}))
	_check(met.begins_with(Lang.f("[way_hunt_s]", [_title("creatures", "animals:wolf")])), "a beast met is named first: %s" % met)
	var bear := WayWords.hint("animals:bear_hide", _who([]))
	_check(_title("creatures", "animals:bear") in bear and not "," in bear.get_slice("(", 0), "a bear's hide is told to come off a bear: %s" % bear)


func _test_lands() -> void:
	var k := _who([])
	var chalk := WayWords.hint("materials:chalk", k)
	var only: Array = Items.get_item("materials:chalk").found.lands
	_check(only.size() > 1 and only.all(func(b: String) -> bool: return _title("biomes", b) in chalk) and chalk.ends_with(")"),
		"a find of some lands alone is told with them: %s" % chalk)
	var ways := ContentWays.shared()
	_check(ways.lands("trees/plants:cherry").size() in range(1, WayWords.LANDS + 1) and WayWords.hint("plants:cherry", k).ends_with(")"),
		"so is the fruit of a tree of a few lands: %s" % WayWords.hint("plants:cherry", k))
	_check(ways.lands("trees/plants:oak").size() > WayWords.LANDS and not WayWords.hint("plants:acorn", k).ends_with(")"),
		"one that grows in many is told without: %s" % WayWords.hint("plants:acorn", k))
	_check(ways.lands("materials/core:sand").is_empty(), "sand is anywhere")
