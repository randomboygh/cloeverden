extends "res://tests/unit/test_case.gd"
## The content graph (src/shared/content/content_graph.gd): the full set comes to every item
## and recipe from the start by the rules of the hands; on bundles made for the test it finds
## each dead end of section 18 of the TZ (bundles.md): an axe made of logs only an axe gets,
## a workbench that needs a tool made at it, a kiln that needs metal from itself, a station
## that needs a tool only it makes, an item nothing gives, a plant whose seeds cannot be had,
## an animal whose food never grows, a ready blueprint that asks for what no one can make or
## find; and its warnings: dead ends, stations of one recipe,
## twins, a loop of recipes that gives back more than it takes; a station that stands in
## for another, set down with a tool; a station and its recipes opened at skill levels that
## do not meet; what a recipe keeps, its tools and by-products; and the
## eras: derived for each thing, an item written into an era earlier than it can come in, a
## chain too long for its era, two eras of one order.

const ContentGraph := preload("res://src/shared/content/content_graph.gd")
const ContentWays := preload("res://src/shared/content/content_ways.gd")
const Eras := preload("res://src/shared/content/eras.gd")

## The bundles of the test mod, each loaded with core alone: file -> records.
const DEAD := {
	"axe": {
		"materials": "- {id: trunk, title: Ствол, role: trunk, dig: axe, item: wood}\n- {id: crown, title: Крона, role: crown, dig: hand}\n",
		"items": "- {id: wood, title: Wood, weight: 1, stack: 10}\n- {id: axe, title: Axe, weight: 1, stack: 1, tool: axe, power: 1}\n",
		"trees": "- id: big\n  title: Большое\n  leaves: broad\n  trunk: [4, 6]\n  crown: [2.0, 2.0, 2.0]\n  tints: [\"#336633\"]\n  log: wood\n",
		"biomes": "- id: woods\n  title: Forest\n  color: \"#336633\"\n  trees: {big: 1.0}\n  tree_chance: 0.5\n",
		"recipes": "- {id: axe, title: Axe, makes: axe, needs: {wood: 2}}\n",
	},
	"bench": {
		"items": "- {id: rod, title: Прут, weight: 0.5, stack: 20}\n- {id: bench, title: Workbench, weight: 5, stack: 1, prop: workbench}\n"
			+ "- {id: pick, title: Pickaxe, weight: 1, stack: 1, tool: pickaxe, power: 1}\n",
		"recipes": "- {id: bench, title: Workbench, makes: bench, needs: {rod: 2}, tools: [pickaxe]}\n- {id: pick, title: Pickaxe, makes: pick, needs: {rod: 1}, at: bench}\n",
		"starts": "- {id: core:default, patch: true, bag+: {_dead:rod: 10}}\n",
	},
	"kiln": {
		"items": "- {id: clod, title: Ком, weight: 1, stack: 20}\n- {id: oven, title: Печь, weight: 5, stack: 1, prop: kiln}\n- {id: bar, title: Слиток, weight: 1, stack: 10}\n",
		"recipes": "- {id: oven, title: Печь, makes: oven, needs: {clod: 4, bar: 1}}\n- {id: bar, title: Слиток, makes: bar, needs: {clod: 2}, at: oven}\n",
		"starts": "- {id: core:default, patch: true, bag+: {_dead:clod: 10}}\n",
	},
	"anvil": {
		"items": "- {id: chip, title: Щепа, weight: 0.1, stack: 20}\n- {id: anvil, title: Anvil, weight: 9, stack: 1, prop: forge}\n"
			+ "- {id: blade, title: Клинок, weight: 1, stack: 1, tool: sword, power: 1}\n",
		"recipes": "- {id: anvil, title: Anvil, makes: anvil, needs: {chip: 3}, tools: [sword]}\n- {id: blade, title: Клинок, makes: blade, needs: {chip: 1}, at: anvil}\n",
		"starts": "- {id: core:default, patch: true, bag+: {_dead:chip: 10}}\n",
	},
	"ammo": {
		"items": "- {id: powder, title: Порох, weight: 0.1, stack: 50}\n- {id: shot, title: Заряд, weight: 0.1, stack: 50}\n"
			+ "- {id: token, title: Знак, weight: 0.1, stack: 1, source: special}\n- {id: charm, title: Оберег, weight: 0.1, stack: 1, light: 1}\n",
		"recipes": "- {id: shot, title: Заряд, makes: shot, needs: {powder: 1}}\n- {id: charm, title: Оберег, makes: charm, needs: {token: 1}}\n",
	},
	"crop": {
		"items": "- {id: wheat_seed, title: Семя, weight: 0.1, stack: 50, sow: core:grass, crop: wheat}\n- {id: husk, title: Шелуха, weight: 0.1, stack: 50, fuel: true}\n",
		"plants": "- {id: wheat, title: Wheat, kind: ears, gives: {husk: 1}}\n- {id: wild, title: Дикий колос, kind: ears, gives: {husk: 1}}\n",
		"creatures": "- id: goat\n  title: Коза\n  mass: 30\n  diet: [plants]\n  speed: 2\n  sight: 8\n  human_wariness: 0.5\n  active: day\n  likes: [wheat]\n",
	},
	"loop": {
		"items": "- {id: ore2, title: Руда, weight: 1, stack: 10, fuel: true}\n- {id: dust, title: Пыль, weight: 0.1, stack: 50, fuel: true}\n"
			+ "- {id: pebble_a, title: Галька, weight: 0.2, stack: 30}\n- {id: pebble_b, title: Голыш, weight: 0.2, stack: 30}\n"
			+ "- {id: wall, title: Стенка, weight: 2, stack: 10}\n",
		"recipes": "- {id: dust, title: Пыль, makes: dust, count: 3, needs: {ore2: 1}}\n- {id: ore2_from_dust, title: Руда, makes: ore2, needs: {dust: 2}}\n"
			+ "- {id: wall, title: Стенка, makes: wall, needs: {pebble_a: 1, pebble_b: 1}}\n",
		"starts": "- {id: core:default, patch: true, bag+: {_dead:ore2: 1, _dead:pebble_a: 5, _dead:pebble_b: 5}}\n",
	},
	# Not a dead end: the bench needs pegs made only at a bench, but a rack set down (with a
	# knife in the bag) stands in for it.
	"serve": {
		"items": "- {id: rod, title: Прут, weight: 0.5, stack: 20}\n- {id: knife, title: Knife, weight: 0.3, stack: 1, tool: knife}\n"
			+ "- {id: bench, title: Workbench, weight: 5, stack: 1, prop: workbench}\n- {id: peg, title: Колышек, weight: 0.1, stack: 20, fuel: true}\n"
			+ "- {id: rack, title: Стойка, weight: 4, stack: 1, prop: rack, serves: [bench], place_tool: knife}\n",
		"recipes": "- {id: knife, title: Knife, makes: knife, needs: {rod: 1}}\n- {id: rack, title: Стойка, makes: rack, needs: {rod: 2}}\n"
			+ "- {id: peg, title: Колышек, makes: peg, needs: {rod: 1}, at: bench}\n- {id: bench, title: Workbench, makes: bench, needs: {peg: 2}}\n",
		"starts": "- {id: core:default, patch: true, bag+: {_dead:rod: 10}}\n",
	},
	# Not a dead end: a cup is made with a mould (a tool that never wears) and a knife, and gives chips
	# besides, of which rods are made again: a loop that gives back more than it takes.
	"keep": {
		"items": "- {id: rod, title: Прут, weight: 0.5, stack: 20}\n- {id: knife, title: Knife, weight: 0.3, stack: 1, tool: knife}\n"
			+ "- {id: mould, title: Форма, weight: 1, stack: 1, tool: mould}\n- {id: cup, title: Чашка, weight: 0.2, stack: 10}\n"
			+ "- {id: chips, title: Щепа, weight: 0.1, stack: 50}\n",
		"recipes": "- {id: knife, title: Knife, makes: knife, needs: {rod: 1}}\n- {id: mould, title: Форма, makes: mould, needs: {rod: 2}, tools: [knife]}\n"
			+ "- {id: cup, title: Чашка, makes: cup, needs: {rod: 1}, tools: [knife, mould], also: [{item: chips, count: 4, chance: 0.5}]}\n"
			+ "- {id: rod_from_chips, title: Прут, makes: rod, needs: {chips: 1}}\n",
		"starts": "- {id: core:default, patch: true, bag+: {_dead:rod: 10}}\n",
	},
	# A coin needing a die nothing gives, a board needing a saw no item is.
	"kept": {
		"items": "- {id: rod, title: Прут, weight: 0.5, stack: 20}\n- {id: die, title: Штамп, weight: 1, stack: 1}\n"
			+ "- {id: coin, title: Монета, weight: 0.1, stack: 50}\n- {id: board, title: Доска, weight: 1, stack: 10}\n",
		"recipes": "- {id: coin, title: Монета, makes: coin, needs: {rod: 1, die: 1}}\n"
			+ "- {id: board, title: Доска, makes: board, needs: {rod: 1}, tools: [saw]}\n",
		"starts": "- {id: core:default, patch: true, bag+: {_dead:rod: 10}}\n",
	},
	# Ready blueprints: the shrine asks for a relic only a special source gives and for a frame made of one, the arch
	# may have its wall swapped for the relic, the hut asks for pegs made of rods; the hall names a thing of a mod that
	# is not loaded, so it is not offered.
	"blueprint": {
		"items": "- {id: rod, title: Прут, weight: 0.5, stack: 20}\n- {id: peg, title: Колышек, weight: 0.1, stack: 20}\n"
			+ "- {id: relic, title: Реликвия, weight: 1, stack: 1, source: special}\n- {id: frame, title: Рамка, weight: 1, stack: 1}\n",
		"recipes": "- {id: peg, title: Колышек, makes: peg, needs: {rod: 1}}\n- {id: frame, title: Рамка, makes: frame, needs: {relic: 1}}\n",
		"starts": "- {id: core:default, patch: true, bag+: {_dead:rod: 10}}\n",
		"blueprints": "- {id: shrine, title: Святилище, kind: yard, size: [1, 1, 1], things: [{item: _dead:relic, at: [0, 0, 0]}], "
			+ "extras: [{item: _dead:frame, at: [0, 0, 0]}, {item: _dead:peg, at: [0, 0, 0]}]}\n"
			+ "- {id: arch, title: Арка, kind: yard, size: [1, 1, 1], swap: {wall: [_dead:peg, _dead:relic]}, things: [{item: _dead:peg, at: [0, 0, 0]}]}\n"
			+ "- {id: hut, title: Хижина, kind: yard, size: [1, 1, 1], things: [{item: _dead:peg, at: [0, 0, 0]}]}\n"
			+ "- {id: hall, title: Зал, kind: yard, size: [1, 1, 1], things: [{item: other:relic, at: [0, 0, 0]}, {item: _dead:relic, at: [0, 0, 0]}]}\n",
	},
	# Eras after core's: a pot written into the stone era made in an oven of the iron era, a
	# rack of the stone era two steps deep where the era expects one; iron and tin of one order.
	"era": {
		"eras": "- {id: stone, title: Stone, order: 10, depth: 1}\n- {id: iron, title: Iron, order: 11}\n"
			+ "- {id: tin, title: Tin, order: 11}\n",
		"items": "- {id: rod, title: Прут, weight: 0.5, stack: 20}\n- {id: oven, title: Печь, weight: 5, stack: 1, prop: kiln, era: iron}\n"
			+ "- {id: pot, title: Горшок, weight: 1, stack: 5, era: stone}\n- {id: peg, title: Колышек, weight: 0.1, stack: 20, era: stone}\n"
			+ "- {id: rack, title: Решётка, weight: 1, stack: 5}\n",
		"recipes": "- {id: oven, title: Печь, makes: oven, needs: {rod: 2}}\n- {id: pot, title: Горшок, makes: pot, needs: {rod: 1}, at: oven}\n"
			+ "- {id: peg, title: Колышек, makes: peg, needs: {rod: 1}}\n- {id: rack, title: Решётка, makes: rack, needs: {peg: 2}}\n",
		"starts": "- {id: core:default, patch: true, bag+: {_dead:rod: 10}}\n",
	},
	# A smoking hut a crafter builds and only a cook uses; a plate a smith knows long before the block it is
	# beaten on; a rack open to whoever builds it, one of its two things later.
	"levels": {
		"items": "- {id: rod, title: Rod, weight: 0.5, stack: 20}\n- {id: hut, title: Hut, weight: 5, stack: 1, prop: kiln}\n"
			+ "- {id: ham, title: Ham, weight: 1, stack: 10, food: 5}\n- {id: block, title: Block, weight: 9, stack: 1, prop: forge}\n"
			+ "- {id: plate, title: Plate, weight: 1, stack: 5}\n- {id: blade, title: Blade, weight: 1, stack: 5}\n"
			+ "- {id: rack, title: Rack, weight: 2, stack: 1, prop: rack}\n- {id: mat, title: Mat, weight: 1, stack: 5}\n- {id: jar, title: Jar, weight: 1, stack: 5}\n",
		"recipes": "- {id: hut, title: Hut, makes: hut, level: 1, needs: {rod: 2}}\n- {id: ham, title: Ham, makes: ham, skill: cook, level: 3, needs: {rod: 1}, at: hut}\n"
			+ "- {id: block, title: Block, makes: block, skill: smith, level: 7, needs: {rod: 2}}\n- {id: plate, title: Plate, makes: plate, skill: smith, level: 2, needs: {rod: 1}, at: block}\n"
			+ "- {id: blade, title: Blade, makes: blade, skill: smith, level: 7, needs: {rod: 1}, at: block}\n- {id: rack, title: Rack, makes: rack, level: 1, needs: {rod: 1}}\n"
			+ "- {id: mat, title: Mat, makes: mat, level: 1, needs: {rod: 1}, at: rack}\n- {id: jar, title: Jar, makes: jar, skill: cook, level: 2, needs: {rod: 1}, at: rack}\n",
		"starts": "- {id: core:default, patch: true, bag+: {_dead:rod: 10}}\n",
	},
}


func run() -> void:
	_test_links()
	_test_full_set()
	_test_dead_ends()
	_test_ways()


## Every reference field is a link the graph knows how to follow (LINKS).
func _test_links() -> void:
	var unknown := []
	for kind in Content.SCHEMAS:
		for ref: Array in Content.refs(kind):
			if not ContentGraph.LINKS.has("%s.%s" % [kind, ref[0]]):
				unknown.append("%s.%s" % [kind, ref[0]])
	_check(unknown.is_empty(), "the graph knows every reference field: %s" % [unknown])


## The ways the game asks (the knowledge book's «Где взять» and «Во что превращается», the craft search):
## a way of an item field (juice ferments into cider), a field's `way` in the schema (amber washed up on the
## beach's sand, an insect caught with a net), a pan's finds once each; the shared one is kept while the set is.
func _test_ways() -> void:
	var w: RefCounted = ContentWays.shared()
	_check(is_same(w, ContentWays.shared()), "the shared ways are built once for the set")
	var vias := func(id: String) -> Array: return w.to_item(id).map(func(x: Dictionary) -> String: return x.via)
	_check(w.to_item("plants:cider").any(func(x: Dictionary) -> bool:
		return x.via == "ferment" and x.from == "items/plants:apple_juice"), "cider ferments from apple juice")
	_check("plants:cider" in w.from_item("plants:apple_juice"), "apple juice turns into cider")
	_check(not "core:rot" in w.from_item("plants:apple"), "rotting is no way an item leads to")
	_check("wash" in vias.call("materials:amber"), "amber is washed up by a storm (a field's way)")
	_check("net" in vias.call("animals:ladybird"), "a ladybird is caught with a net, from nothing named")
	_check(vias.call("tools:gold_grain").count("pan") == 1, "a pan's rare find is one way: %s" % [vias.call("tools:gold_grain")])
	_check(not "recipe" in vias.call("plants:apple_juice"), "recipes are left to the book's recipes")
	# Made a part at a time (the game does it ahead of the book); asked for in the middle, they are finished.
	ContentWays._shared = null
	var parts: RefCounted = ContentWays.begun()
	for i in 20:
		parts.step()
	_check(parts.ways.size() < w.ways.size(), "twenty parts are not all the ways")
	_check(is_same(ContentWays.shared(), parts) and not parts.step() and parts.ways == w.ways and parts.sources == w.sources
		and parts.leads == w.leads and parts.uses == w.uses, "the ways begun in parts and finished are those made at once")


## The content as it is: everything can be had from the start, and what a tool gets is
## as deep as the tool.
func _test_full_set() -> void:
	var g := ContentGraph.new()
	_check(g.errors.is_empty(), "the full set has no dead end and no cycle that blocks: %s" % [g.errors])
	for id in ["tools:stone_axe", "tools:stone_pickaxe", "tools:wooden_shovel", "tools:wooden_sword", "tools:stone_scythe",
			"tools:stone_sword", "tools:wooden_pickaxe", "tools:wooden_scythe", "tools:workbench", "tools:kiln", "materials:brick",
			"plants:grain", "plants:grass_seeds", "plants:flatbread", "tools:copper_axe", "tools:chest"]:
		_check(g.reached.has("items/" + id), "%s can be had from a new world" % id)
	var axe: int = g.reached.get("items/tools:stone_axe", -1)
	_check(g.reached.get("items/resources:log") == axe and g.how["items/resources:log"].via == "fell"
		and g.reached.get("items/materials:copper_ore") == mini(g.reached.get("items/tools:stone_pickaxe"), g.reached.get("items/tools:wooden_pickaxe"))
		and g.reached.get("items/plants:raspberry_bush") == g.reached.get("items/tools:wooden_shovel"),
		"what a tool gets is as deep as the tool: logs by the axe, ore by the first pickaxe, a bush dug out by the shovel")
	_check(g.reached.get("items/resources:branch") == 0 and g.reached.get("items/resources:stone") == 0
		and g.reached.get("items/materials:cord") == 1 and g.reached.get("tools:workbench", g.reached.get("items/tools:workbench")) == 2
		and g.reached.get("placed/core:campfire") == 0,
		"bare hands get branches and stone off scree, cord is one step and a workbench two; the campfire stands from the start")
	var said := "\n".join(g.warnings)
	_check(not "`plants:acorn` is a dead end" in said and not "`plants:cone` is a dead end" in said
		and not "`tools:forge` is the station of one recipe only" in said and not "is the station of one recipe only" in said,
		"acorns are roasted and cones light fires, every station makes two things or more: %s" % said)
	_check(g.cycles().is_empty(), "no cycle blocks anything in the full set")
	# What stands in the houses of the demo and test worlds goes into a copy of them (Plans.capture; a grave and a
	# collectible card do not).
	var had := {}
	g._settle(had, {}, true, false)
	var never := {}
	for gen in [TestGround.new(), load("res://src/shared/world/demo_world.gd").new(WorldStore.DEMO_SEED, 48, {})]:
		for t: Array in gen.plan_things():
			if not had.has("items/" + str(t[0])) and not Items.get_item(t[0]).get("grave", false) and not Items.get_item(t[0]).get("card", false):
				never[t[0]] = true
	_check(never.is_empty(), "nothing the demo and test worlds set down is a thing no one can make or find: %s" % [never.keys()])
	# Decision 247: a smokehouse was a crafter's at level 2, the smoking a cook's at 3.
	_check(not g.findings.any(func(f: Dictionary) -> bool: return f.check in ["early_station", "early_recipe"]),
		"a station opens together with its first recipe, and no recipe before its station: %s" % said)
	_check(g.findings.size() == g.errors.size() + g.warnings.size() and g.findings.all(func(f: Dictionary) -> bool:
		return ContentGraph.CHECKS.has(f.check) and not f.keys.is_empty() and f.keys.all(func(k: String) -> bool: return g.records.has(k))),
		"each error and warning is a finding of a known check about records of the set")
	var primitive := Eras.rank("core:primitive")
	var bronze := Eras.rank("core:bronze")
	_check(g.era.get("items/resources:branch") == 0 and g.era.get("items/plants:fried_mushrooms") == 0
		and g.era.get("items/materials:cord") == primitive and g.era.get("items/tools:stone_axe") == primitive
		and g.era.get("items/resources:log") == primitive and g.era.get("items/materials:copper_ore") == bronze
		and g.era.get("items/plants:flatbread") == bronze and g.era.get("items/tools:copper_axe") == bronze
		and g.era.keys().size() == g.reached.keys().size() and not g.findings.any(func(f: Dictionary) -> bool:
			return f.check in ["early_era", "long_chain"]),
		"branches come by hand in the first era and the spawn's campfire cooks there; cord opens the primitive era, the stone axe and the logs it fells are in it; ore and what the kiln bakes are bronze; every thing reached has an era")
	var log_from: Array = g.basis("items/resources:log")
	_check(log_from.has("items/tools:stone_axe") and log_from[0].begins_with("trees/")
		and g.basis("items/tools:stone_axe") == ["recipes/tools:stone_axe"]
		and g.basis("recipes/tools:stone_axe").has("placed/tools:workbench") and g.basis("recipes/tools:stone_axe").has("items/materials:cord"),
		"a log comes of a tree and the stone axe that fells it, the axe of its recipe, the recipe of cord and a workbench set down: %s" % [log_from])


## The dead ends of the TZ on bundles of a test mod, each loaded with core alone; core's
## campfire has no recipe there (the resources mod has it), so what is said of it is left out.
func _test_dead_ends() -> void:
	var before := Content.BUNDLES.duplicate()
	var mod := "res://content/_dead"
	_write_file(mod + "/mod.yaml", "id: _dead\ntitle: Тупики\nversion: \"1\"\napi: 1\n")
	for b: String in DEAD:
		_write_file("%s/%s/bundle.yaml" % [mod, b], "title: %s\n" % b)
		for kind: String in DEAD[b]:
			_write_file("%s/%s/data/%s.yaml" % [mod, b, kind], DEAD[b][kind])
	Content.refresh()
	var errors := _errors_with("_dead/axe")
	_expect(errors, ["items: `_dead:wood` can never be had", "felled from tree `_dead:big`, lacking a tool that can fell it (`_dead:axe`)",
		"recipes: `_dead:axe` can never be made", "items: `_dead:axe` can never be had", "a blocking cycle"], 4,
		"an axe made of logs that only an axe gets is a blocking cycle")
	_check(errors.any(func(e: String) -> bool: return e.begins_with("a blocking cycle") and "`_dead:wood`" in e and "recipe `_dead:axe`" in e),
		"the cycle names the logs and the axe's recipe: %s" % [errors])
	_expect(_errors_with("_dead/bench"), ["recipes: `_dead:bench` can never be made: lacking a `pickaxe` tool",
		"recipes: `_dead:pick` can never be made: lacking `_dead:bench` set down", "a blocking cycle"], 5,
		"a workbench that needs a pickaxe made only at it is a blocking cycle")
	_expect(_errors_with("_dead/kiln"), ["recipes: `_dead:oven` can never be made: lacking `_dead:bar`", "a blocking cycle"], 5,
		"a kiln that needs a bar made only in it is a blocking cycle")
	_expect(_errors_with("_dead/anvil"), ["recipes: `_dead:anvil` can never be made: lacking a `sword` tool", "a blocking cycle"], 5,
		"a station that needs a tool made only at it is a blocking cycle")
	errors = _errors_with("_dead/ammo")
	_expect(errors, ["items: `_dead:powder` has no source", "recipes: `_dead:shot` can never be made", "items: `_dead:shot` can never be had"], 3,
		"shot of powder nothing gives can never be made")
	_check(not errors.any(func(e: String) -> bool: return "token" in e or "charm" in e),
		"an item of a special source is had, and what is made of it: %s" % [errors])
	_expect(_errors_with("_dead/crop"), ["items: `_dead:wheat_seed` has no source", "plants: `_dead:wheat` never grows in the world",
		"creatures: `_dead:goat` feeds on `_dead:wheat`, and none of them ever grows"], 3,
		"a crop whose seeds cannot be had never grows, and an animal that eats only it has no food")
	errors = _errors_with("_dead/blueprint")
	_expect(errors, ["blueprints: `_dead:shrine` asks for `_dead:relic`, which no one can make or find: only a special source gives it",
		"blueprints: `_dead:shrine` asks for `_dead:frame`", "blueprints: `_dead:arch` asks for `_dead:relic`"], 3,
		"a ready blueprint may ask only for what can be made or found: what is built with it, its furniture, the blocks its parts may be swapped for")
	Mods.activate(["core", "_dead/loop"])
	var g := ContentGraph.new()
	var said := "\n".join(g.warnings)
	_check(Array(g.errors).all(func(e: String) -> bool: return "`core:campfire`" in e)
		and "gives back ×1.50 of `_dead:ore2`" in said and "`_dead:pebble_a`, `_dead:pebble_b` are alike" in said
		and "gives back ×1.50 of `_dead:dust`" in said and "`_dead:wall` is a dead end" in said and g.reached.get("items/_dead:dust") == 1,
		"a loop of recipes that gives back more than it takes, twins and a dead end are warnings: %s %s" % [g.errors, said])
	var errors_served := _errors_with("_dead/serve")
	g = ContentGraph.new()
	_check(errors_served.is_empty() and g.how["placed/_dead:bench"].via == "serves" and g.how["placed/_dead:rack"].needs == ["tool/knife"]
		and g.reached.get("placed/_dead:rack") == 1 and g.reached.get("items/_dead:peg") == 2 and g.reached.get("items/_dead:bench") == 3,
		"a station set down stands in for those it serves, and is set down with its tool: %s" % [errors_served])
	var errors_kept := _errors_with("_dead/keep")
	g = ContentGraph.new()
	said = "\n".join(g.warnings)
	_check(errors_kept.is_empty() and g.reached.get("items/_dead:mould") == 2 and g.reached.get("items/_dead:cup") == 3
		and g.how["items/_dead:chips"].via == "also" and g.reached.get("items/_dead:chips") == 3
		and g.how["recipes/_dead:cup"].needs.has("tool/mould") and not "`_dead:mould` is a dead end" in said
		and "gives back ×2.00 of `_dead:rod`" in said,
		"a recipe's tools come before it, a tool of its own class is no dead end, a by-product comes with it and counts in a loop: %s %s"
			% [errors_kept, said])
	_expect(_errors_with("_dead/kept"), ["items: `_dead:die` has no source", "recipes: `_dead:coin` can never be made: lacking `_dead:die`",
		"items: `_dead:coin` can never be had", "recipes: `_dead:board`.tools: no item is a `saw`", "items: `_dead:board` can never be had"], 5,
		"a recipe that needs what nothing gives, or needs a class of tool no item is, can never be made")
	_expect(_errors_with("_dead/era"), ["items: `_dead:pot`.era: `_dead:stone`, but it comes no earlier than `_dead:iron`, needing `_dead:oven` set down"], 1,
		"an item written into an era earlier than what it needs is an error")
	g = ContentGraph.new()
	said = "\n".join(g.warnings)
	var iron := Eras.rank("_dead:iron")
	_check(g.era.get("items/_dead:rod") == 0 and g.era.get("items/_dead:oven") == iron and g.era.get("recipes/_dead:pot") == iron
		and g.era.get("items/_dead:pot") == iron and g.era.get("items/_dead:peg") == Eras.rank("_dead:stone")
		and g.era.get("items/_dead:rack") == Eras.rank("_dead:stone") and g.basis("recipes/_dead:pot", true).has("placed/_dead:oven")
		and "items: `_dead:rack` of era `_dead:stone` comes at depth 2, deeper than its era's 1" in said
		and not "`_dead:peg` of era" in said,
		"an era comes from the latest of what a recipe takes and the one written, a chain deeper than its era expects is a warning: %s" % said)
	_check(Array(Eras.check()) == ["eras: `_dead:iron` and `_dead:tin` have the same order 11"] and Eras.title(iron) == "11. Iron",
		"two eras of one order are a problem: %s" % [Eras.check()])
	var errors_levels := _errors_with("_dead/levels")
	var early := ContentGraph.new().findings.filter(func(f: Dictionary) -> bool: return f.check in ["early_station", "early_recipe"])
	_check(errors_levels.is_empty() and early.map(func(f: Dictionary) -> String: return f.text) == [
		"items: `_dead:hut` opens at craft 1, before anything made at it: `_dead:ham` at cook 3",
		"recipes: `_dead:plate` opens at smith 2, before its station `_dead:block` at smith 7"],
		"a station open before its recipes and a recipe open before its station are warnings: %s %s" % [errors_levels, early])
	Mods.activate(before)
	_remove(mod)
	Content.refresh()
	Mods.rescan()
	g = ContentGraph.new()
	_check(Content.problems.is_empty() and g.errors.is_empty(), "the full set loads clean again")
	_check(not Array(g.warnings).any(func(e: String) -> bool: return "`animals:rabbit_fluff` is a dead end" in e),
		"a thing only a recipe of any of its group takes (yarn of any wool) is no dead end")


## The graph's errors with core and `bundle` loaded, but those about core's campfire.
func _errors_with(bundle: String) -> Array:
	Mods.activate(["core", bundle])
	return Array(ContentGraph.new().errors).filter(func(e: String) -> bool: return not "`core:campfire`" in e)


## Checks that each of `wants` is in one of `errors` and that there are `count` errors.
func _expect(errors: Array, wants: Array, count: int, what: String) -> void:
	var missing := wants.filter(func(w: String) -> bool: return not errors.any(func(e: String) -> bool: return w in e))
	_check(missing.is_empty() and errors.size() == count, "%s (%d errors of %d; not said: %s): %s" % [what, errors.size(), count, missing, errors])

