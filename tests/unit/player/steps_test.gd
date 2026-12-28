extends "res://tests/unit/test_case.gd"
## The nearest steps of the knowledge book (NearestSteps, decision 237): the things never had that are one link
## short, those that open the most first; what each says is left; and that no character, whatever it had, is told
## a step two links away.

const ContentWays := preload("res://src/shared/content/content_ways.gd")
const NearestSteps := preload("res://src/shared/game/player/nearest_steps.gd")
const Skills := preload("res://src/shared/content/skills.gd")
const SkillSet := preload("res://src/shared/game/player/skill_set.gd")

## What characters farther and farther on have had.
const FIRST := ["resources:fiber", "resources:branch", "resources:stone"]
static var DAY: Array = FIRST + ["resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe"]
static var STONE: Array = DAY + ["tools:stone_pickaxe", "tools:flint_knife", "materials:planks", "resources:clay", "resources:sand"]
static var COPPER: Array = STONE + ["tools:kiln", "materials:brick", "materials:charcoal", "materials:copper_ore", "tools:forge", "materials:copper_bar"]


func run() -> void:
	_test_road()
	_test_level()
	_test_nothing()
	_test_anyone()


## What a character knows that has had the things `seen`, its skills at `levels` (role -> level).
static func _who(seen: Array, levels := {}) -> Knowledge:
	var k := Knowledge.new()
	k.skills = SkillSet.new()
	for role: String in levels:
		k.skills.gain(role, Skills.need(Skills.of_role(role), levels[role]))
	for id: String in seen:
		k.seen[id] = true
	k.learn(false)
	return k


static func _items(steps: Array) -> Array:
	return steps.map(func(s: Dictionary) -> String: return s.item)


## The first steps of a new character follow the road of the game: a cord, then the workbench it is for, then
## stations and tools; what is missing is named only when a recipe known makes it.
func _test_road() -> void:
	var steps := NearestSteps.of(_who(FIRST))
	_check(_items(steps).slice(0, 2) == ["materials:cord", "tools:workbench"], "fibre, a branch and a stone: a cord, then a workbench: %s" % [_items(steps)])
	_check(steps[0].missing == "" and steps[0].skill.is_empty(), "the cord is only to be made")
	_check(steps[1].missing == "materials:cord" and steps[1].named, "the workbench waits for the cord, named as its recipe is known")
	_check(steps[0].opens > steps[1].opens and steps[1].opens > 0, "the cord opens all the workbench does and more")
	var start := NearestSteps.of(_who(["resources:branch"]))
	_check(not start.is_empty() and start[0].item == "core:campfire" and start[0].missing == "resources:fiber" and not start[0].named,
		"with branches alone the first step is the campfire, a thing off the grass missing: %s" % [start])
	var day := NearestSteps.of(_who(DAY, {"craft": 3}), 100)
	var kiln: Array = day.filter(func(s: Dictionary) -> bool: return s.item == "tools:kiln")
	_check(kiln.size() == 1 and kiln[0].missing == "resources:clay" and not kiln[0].named,
		"a kiln with no clay yet: one thing is missing, and it is not told what")
	_check("tools:kiln" in _items(NearestSteps.of(_who(STONE, {"craft": 3}))), "a kiln whose recipe is known, never made, is a step still")
	_check(not "tools:kiln" in _items(NearestSteps.of(_who(COPPER), 100)), "a thing had is no step")
	_check(not "materials:copper_bar" in _items(NearestSteps.of(_who(STONE + ["materials:copper_ore", "materials:charcoal"]), 100)),
		"nor one whose station was never had: the forge is a step of its own")
	var opens: Array = day.filter(func(s: Dictionary) -> bool: return s.waits < 0).map(func(s: Dictionary) -> int: return s.opens)
	var sorted := opens.duplicate()
	sorted.sort()
	sorted.reverse()
	_check(opens == sorted, "those that open more come first: %s" % [opens])


## A skill's level short is a link too, told with the level, as long as it is not far.
func _test_level() -> void:
	var need := int(Crafting.get_recipe("tools:copper_pickaxe").level)
	_check(need > 1, "a copper pickaxe asks for a level of the smith's")
	var near: Array = NearestSteps.of(_who(COPPER, {"smith": need - 1}), 100).filter(func(s: Dictionary) -> bool: return s.item == "tools:copper_pickaxe")
	_check(near.size() == 1 and near[0].skill == ["smith", need] and near[0].missing == "", "a level short, it is a step with the level: %s" % [near])
	var there: Array = NearestSteps.of(_who(COPPER, {"smith": need}), 100).filter(func(s: Dictionary) -> bool: return s.item == "tools:copper_pickaxe")
	_check(there.size() == 1 and there[0].skill.is_empty(), "the level reached, it is only to be made")
	var steps := NearestSteps.of(_who(COPPER), 100)
	_check(steps.all(func(s: Dictionary) -> bool: return s.skill.is_empty() or s.skill[1] <= NearestSteps.LEVELS), "a level far off is no step")


## No steps for one who had nothing or everything; asking for them changes nothing one knows; the tables are
## made once for the set loaded.
func _test_nothing() -> void:
	_check(NearestSteps.of(_who([])).is_empty(), "who had nothing has no step yet")
	_check(NearestSteps.of(_who(Array(Items.IDS), {"smith": 10})).is_empty(), "who had everything has none left")
	var k := _who(STONE)
	var before := str(k.to_dict())
	NearestSteps.of(k)
	_check(str(k.to_dict()) == before, "the steps are only told: what is known stays as it was")
	var was: RefCounted = NearestSteps._of
	NearestSteps.prepare()
	_check(is_same(NearestSteps._of, was) and is_same(was, ContentWays.shared()), "the tables are made once for the set loaded")
	# The game makes them a part a frame ahead of the book (HudMenus._process); a look in the middle finishes them.
	var all := [NearestSteps._keys, NearestSteps._gives, NearestSteps._kind, NearestSteps._count, NearestSteps._takes,
		NearestSteps._taken, NearestSteps._free, NearestSteps._recipe]
	var told := NearestSteps.of(k)
	ContentWays._shared = null
	var parts := 0
	while NearestSteps._of == was and NearestSteps.prepare_part():
		parts += 1
	_check(parts > 20 and NearestSteps._gives.size() < all[1].size(), "the ways first, then the tables of them, a part at a time (%d parts)" % parts)
	_check(NearestSteps.of(k) == told and not NearestSteps.prepare_part(), "a look at a character finishes what is begun")
	_check(all == [NearestSteps._keys, NearestSteps._gives, NearestSteps._kind, NearestSteps._count, NearestSteps._takes,
		NearestSteps._taken, NearestSteps._free, NearestSteps._recipe], "the tables made in parts are those made at once")


## Characters of every kind, who had things at random: each is told at most MOST steps, no thing twice, none it
## had, none that opens nothing, each one link short as it says, its station and tools had.
func _test_anyone() -> void:
	reseed("steps_test._test_anyone")
	var wrong := []
	for i in 60:
		var share := randf() * randf()
		var levels := {}
		for s: Dictionary in Skills.ALL:
			levels[s.role] = randi_range(0, 9)
		var k := _who(Array(Items.IDS).filter(func(_id: String) -> bool: return randf() < share), levels)
		var steps := NearestSteps.of(k)
		var items := _items(steps)
		for s: Dictionary in steps:
			if k.seen.has(s.item) or items.count(s.item) > 1 or s.opens <= 0 or steps.size() > NearestSteps.MOST or not _one_link(s, k):
				wrong.append(s)
	_check(wrong.is_empty(), "a step is one link short, whoever is told: %s" % [wrong.slice(0, 3)])


## Whether step `s` lacks just what it says, for a character who knows `k`.
static func _one_link(s: Dictionary, k: Knowledge) -> bool:
	var r := Crafting.get_recipe(s.recipe)
	var had: Array = k.seen.keys()
	var short: Array = r.needs.keys().filter(func(id: String) -> bool: return not id in had)
	for g: String in r.get("any", {}):
		if not Items.in_group(g).any(func(id: String) -> bool: return id in had):
			short.append(Crafting.GROUP + g)
	var at: String = r.at
	var stood: bool = at == "" or Starts.START.camp.any(func(c: Dictionary) -> bool: return c.item == at) \
		or had.any(func(id: String) -> bool: return id == at or at in Items.get_item(id).serves)
	var tools: bool = r.tools.all(func(kind: String) -> bool: return had.any(func(id: String) -> bool: return Items.get_item(id).tool == kind))
	return r.makes == s.item and short == ([s.missing] if s.missing != "" else []) and stood and tools \
		and s.skill.is_empty() == Crafting.level_reached(r, k.skills) and (s.missing == "" or s.skill.is_empty())
