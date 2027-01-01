extends "res://tests/unit/test_case.gd"
## The data: yaml, the schemas, mods and patches, items, tools, recipes, the layer rule
## and the hot reload.

const ContentLinks := preload("res://src/shared/content/content_links.gd")
const ContentNames := preload("res://src/shared/content/content_names.gd")
const ModGoes := preload("res://src/client/ui/menu/mod_goes.gd")
const ContentWatch := preload("res://src/shared/content/content_watch.gd")
const Pictures := preload("res://src/shared/content/pictures.gd")
const Music := preload("res://src/client/audio/music.gd")


func run() -> void:
	_test_yaml()
	_test_content()
	_test_parsed_cache()
	_test_parsed_packed()
	_test_parsed_released()
	_test_pictures_imported()
	_test_schemas()
	_test_mods()
	_test_old_worlds()
	_test_past_worlds()
	_test_bad_mod()
	_test_records()
	_test_renames()
	_test_starts()
	_test_items()
	_test_tools()
	_test_crafting()
	_test_recipe_groups()
	_test_recipe_mistakes()
	_test_layers()
	_test_content_beside()
	_test_hot_reload()
	_test_records_of()
	_test_test_world_plan()
	_test_demo_world_plan()


func _test_yaml() -> void:
	var yaml := Yaml.new()
	var doc: Variant = yaml.parse("""
# a comment
id: core
version: "0.1"
deps: [a, 'b c', 3, 2.5, true, ~]
colors:
  - "#aabbcc"   # not a comment
items:
  - id: grass
    title: Grass
    spread: {x: 1, y: -2.5}
  - id: dirt
    nested:
      - 1
      - 2
  -
    id: stone
empty:
flat:
- a
- "b: c"
""", "test.yaml")
	_check(yaml.error == "", "yaml parses: " + yaml.error)
	_check(doc is Dictionary and doc.get("id") == "core" and doc.get("version") == "0.1", "yaml reads scalars")
	_check(doc.get("deps") == ["a", "b c", 3, 2.5, true, null], "yaml reads flow lists")
	_check(doc.get("colors") == ["#aabbcc"], "yaml keeps # inside quotes")
	var items: Array = doc.get("items", [])
	_check(items.size() == 3 and items[0] == {"id": "grass", "title": "Grass", "spread": {"x": 1, "y": -2.5}},
		"yaml reads mappings in a list")
	_check(items.size() == 3 and items[1].get("nested") == [1, 2] and items[2] == {"id": "stone"},
		"yaml reads nested lists and items on their own line")
	_check(doc.get("empty") == null and doc.has("empty"), "an empty value is null")
	_check(doc.get("flat") == ["a", "b: c"], "a list may sit at its key's indent")
	doc = yaml.parse("- {item: x, count: 1}\n- {item: y, at: [4, 2]}\n", "entries.yaml")
	_check(yaml.error == "" and doc == [{"item": "x", "count": 1}, {"item": "y", "at": [4, 2]}],
		"yaml reads flow mappings in a list (the entries of a field)")
	doc = yaml.parse("d: Wolf's den  # a note\ne: 'it''s'\n", "apostrophe.yaml")
	_check(yaml.error == "" and doc.get("d") == "Wolf's den", "an apostrophe inside a plain value leaves the comment cut: %s" % [doc])
	for bad in ["a: [1, 2", "a: 1\n\tb: 2", "a: 1\na: 2", "- 1\n  - 2", "x: \"abc", "a: 1\n b: 2", "a: {x: 1, x: 2}"]:
		yaml.parse(bad, "bad.yaml")
		_check(yaml.error.begins_with("bad.yaml:"), "yaml rejects %s" % bad.c_escape())


func _test_content() -> void:
	_check(Content.problems.is_empty(), "core content loads without problems")
	_check(Mat.check().is_empty() and AiRules.check().is_empty() and Trees.check().is_empty() and Bushes.check().is_empty(),
		"core content satisfies the engine")
	_check(Mat.AIR == 0 and Mat.IDS[Mat.GRASS] == "core:grass" and Lang.t(Mat.NAMES[Mat.GRASS]) == "Grass", "materials get their indices")
	var planks := Mat.index("materials:planks")
	_check(Mat.PLACEABLE == [Mat.STONE, Mat.DIRT, planks, Mat.index("materials:brick"), Mat.BEACH, Mat.BANK, Mat.LOG,
			Mat.index("materials:log_wall"), Mat.index("materials:wattle"), Mat.index("materials:cut_stone"), Mat.index("materials:roof_tiles"),
			Mat.index("materials:roof_slate"), Mat.index("materials:roof_green")],
		"hotbar order comes from the data across the mods: %s" % [Mat.PLACEABLE])
	_check(Mat.IDS[Mat.BEACH] == "resources:sand" and Mat.IDS[Mat.BANK] == "resources:clay" and Mat.IDS[Mat.SCREE] == "resources:scree"
		and Mat.IDS[Mat.ORE] == "materials:copper_ore" and Mat.IDS[Mat.LOG] == "plants:log" and Mat.IDS[Mat.LEAVES] == "plants:leaves"
		and Mat.of_role("beach", Mat.DIRT) == Mat.BEACH and Mat.IDS[Mat.SNOW] == "resources:snow" and Mat.IDS[Mat.PEAT] == "resources:peat" and Mat.IDS[Mat.SALT] == "resources:salt" and Mat.IDS[Mat.ICE] == "resources:ice" and Mat.COUNT == 60 and Mat.TILED == 52
		and Mat.ORES == PackedInt32Array([Mat.ORE, Mat.index("materials:iron_ore"), Mat.index("materials:tin_ore"),
			Mat.index("materials:gold_ore"), Mat.index("materials:platinum_ore"), Mat.index("materials:silver_ore")])
		and Mat.vein_at(0.0, -1) == Mat.ORE and Mat.vein_at(0.3, -1) == Mat.ORE and Mat.vein_at(0.5, -1) == Mat.index("materials:iron_ore")
		and Mat.vein_at(0.7, -1) == Mat.index("materials:tin_ore") and Mat.vein_at(0.8, -1) == Mat.index("materials:gold_ore")
		and Mat.vein_at(0.87, -1) == Mat.index("materials:platinum_ore") and Mat.vein_at(0.95, -1) == Mat.index("materials:silver_ore")
		and Mat.vein_at(0.5, 7) != 7,
		"the engine finds materials by their roles, the first ore as ORE, every ore by its share of the veins")
	_check(Mat.shader_bits[Mat.GRASS] == 6 | Mat._border_bits(Mat.BORDERS.find("tufts")) | (2 << Mat.SIDE_FRAY_SHIFT) | (Mat.MARKS.find("turf") << Mat.MARKS_SHIFT)
		and Mat.shader_bits[Mat.BEACH] == 3 | Mat.DRAINS | (2 << Mat.GROUND_SHIFT) | Mat._border_bits(Mat.BORDERS.find("grains")) | (2 << Mat.SIDE_FRAY_SHIFT) | (Mat.MARKS.find("sand") << Mat.MARKS_SHIFT)
		and Mat.shader_bits[Mat.STONE] == 1 | (3 << Mat.GROUND_SHIFT) | (3 << Mat.SIDE_FRAY_SHIFT) | (Mat.MARKS.find("rock") << Mat.MARKS_SHIFT)
		and Mat.shader_bits[Mat.index("materials:brick")] >> Mat.SIDE_FRAY_SHIFT & 7 == 0
		and Mat.shader_bits[Mat.index("materials:brick")] >> Mat.WEAR_SHIFT & 3 == Mat.WEARS.find("stone")
		and Mat.shader_bits[Mat.GRASS] >> Mat.WEAR_SHIFT & 3 == 0
		and Mat.shader_bits[Mat.index("materials:brick")] >> Mat.MARKS_SHIFT & 31 == 0, "the shader's word per material comes from the data")
	_check(Mat.texture_path(Mat.BEACH) == "res://content/resources/soil/textures/sand.png" and ResourceLoader.exists(Mat.texture_path(Mat.LOG)),
		"a material's texture is a PNG of its mod")
	var old: PackedStringArray = ["core:air", "core:stone", "materials:sand", "nobody:glass"]
	_check(Mat.remap(old) == PackedByteArray([Mat.AIR, Mat.STONE, Mat.BEACH, Mat.STONE]) and Mat.remap(Mat.IDS).is_empty(),
		"cells of a save numbered in another order are translated, renamed ones by their new names, unknown ones to stone")
	_check(Mat.is_solid(Mat.STONE) and not Mat.is_solid(Mat.WATER) and not Mat.is_roof(Mat.LEAVES) and Mat.can_slope(Mat.BEACH),
		"material flags come from the data")
	_check(Trees.SPECIES[Trees.first(Trees.NEEDLES)].leaves == Trees.NEEDLES and Trees.SPECIES[Trees.first(Trees.BROAD)].tints[0] is Color, "trees get their looks")
	_check(Bushes.TYPES[Bushes.first(false)].berries == Color.BLACK and Bushes.TYPES[Bushes.first(true, 1)].spread is Vector3, "bushes get their looks")
	_check(AiRules.SPECIES["animals:wolf"].diet == ["meat"] and AiRules.SPECIES["animals:wolf"].sprite == "wolf", "creatures get their properties")
	# The checks catch what a mod author gets wrong.
	var before := Content.BUNDLES.duplicate()
	var mod := "res://content/_test"
	DirAccess.make_dir_recursive_absolute(mod + "/data")
	_write_file(mod + "/mod.yaml", "id: _test\ntitle: Test\nversion: \"1\"\napi: 1\n")
	_write_file(mod + "/data/materials.yaml", "- id: Bad Id\n  title: x\n- id: glass\n  title: Glass\n  solid: maybe\n  weight: 3\n- id: glass\n  title: again\n")
	_write_file(mod + "/data/creatures.yaml", "- id: bear\n  title: Bear\n  mass: -1\n  diet: [stones]\n  speed: 1\n  sight: 1\n  human_wariness: 2\n  active: dusk\n")
	_write_file(mod + "/data/trees.yaml", "- id: pine\n  title: Pine\n  leaves: needles\n  trunk: [1]\n  crown: [1, 2, 3]\n  tints: []\n")
	_write_file(mod + "/data/recipes.yaml", "- id: rope\n  title: x\n  makes: materials:cord\n  needs: {resources:fiber: 0}\n- id: dust\n  title: y\n  makes: materials:cord\n  needs: {stone_dust: 1}\n")
	Content.BUNDLES.append("_test")
	Content.refresh()
	var found := {}
	for p in Content.problems:
		for what in ["Bad Id", "glass.solid", "glass.weight", "duplicate id", "bear.mass", "bear.diet",
				"bear.human_wariness", "bear.active", "pine.trunk", "pine.tints", "rope.needs", "`_test:stone_dust`"]:
			if what in p:
				found[what] = true
	_check(found.size() == 12, "the loader reports every kind of mistake (%d of 12): %s" % [found.size(), Content.problems])
	_check(Content.find("materials", "_test:glass").title == "Glass", "a duplicate id within a mod is skipped")
	Content.BUNDLES.assign(before)
	for f in ["data/materials.yaml", "data/creatures.yaml", "data/trees.yaml", "data/recipes.yaml", "mod.yaml"]:
		DirAccess.remove_absolute(mod + "/" + f)
	DirAccess.remove_absolute(mod + "/data")
	DirAccess.remove_absolute(mod)
	Content.refresh()
	_check(Content.problems.is_empty(), "core content loads clean again")
	var found_all := true
	var count := 0
	for kind: String in Content.SCHEMAS:
		for r: Dictionary in Content.records(kind):
			found_all = found_all and is_same(Content.find(kind, r.id), r)
			count += 1
	_check(found_all and Content.find("items", "nobody:thing").is_empty() and Content.find("nothing", "core:grass").is_empty()
		and Content.record_count() == count and Content.read_ms > 0.0 and Content.load_ms > 0.0,
		"each record is found by its id, and the load tells how many there are and how long reading and loading them took")


## Mods are folders of bundles; a bundle loads after what its records refer to, a hard
## reference to a bundle left out leaves it out too, a soft one is dropped, patches wait
## for their records, and a world's set can leave bundles out (see content.gd, mods.gd).
## Whether every bundle of `order` comes after the bundles it depends on.
func _ordered(order: Array) -> bool:
	for i in order.size():
		for need in Content.deps(order[i]):
			if order.find(need) > i or order.find(need) < 0:
				return false
	return true


## What the parts of _test_mods() share, set as they run.
var all: Array
var before: Array
var bare_gen: WorldGen


func _test_mods() -> void:
	_test_mods_closure()
	_test_mods_test_mods()
	_test_mods_old_names()
	_test_mods_bare_world()
	_test_mods_biomes()
	_test_mods_dropped()
	# The parts' state let go, as a local would be (lambdas on signals hold this file).
	bare_gen = null


func _test_mods_closure() -> void:
	var mods := Content.available()
	all = Content.all_bundles()
	_check(mods.size() >= 3 and mods[0] == "core" and "animals" in mods and not "birds" in mods, "the mods under content/ are found, core first: %s" % [mods])
	_check(all[0] == "core" and "animals/wolf" in all and "animals/sparrow" in all and "plants/oak" in all and "music" in all and "tools/axe" in all and "sounds/ui" in all
		and Content.mod_of("animals/wolf") == "animals" and Content.mod_of("music") == "music" and not "sounds" in all,
		"a mod's bundles are its folders with a bundle.yaml, a mod without them is one bundle: %s" % [all])
	_check(Lang.t(Mods.title("animals/wolf")) == "Wolf" and Lang.t(Mods.title("plants/oak")) == "Oak" and Lang.t(Mods.title("music")) == "Music" and Lang.t(Mods.title("tools/kiln")) == "Kiln"
		and Lang.t(Mods.mod_title("plants")) == "Plants" and _counted("animals") and _counted("plants")
		and Mods.bundles("resources") == ["resources/bottle", "resources/caves", "resources/fiber", "resources/flotsam", "resources/peat", "resources/salt", "resources/snow", "resources/soil", "resources/stone", "resources/volcanic", "resources/wood"]
		and _counted("materials") and _counted("tools") and Mods.bundles("sounds") == ["sounds/nature", "sounds/player", "sounds/ui"], "bundles have titles")
	var after_needs := Content.loaded.size() == all.size()
	for i in Content.loaded.size():
		for need in Content.deps(Content.loaded[i]):
			after_needs = after_needs and Content.loaded.find(need) < i
	_check(after_needs and Content.loaded[0] == "core"
		and Content.loaded.find("materials/cord") < Content.loaded.find("tools/workbench") and Content.loaded.find("tools/kiln") < Content.loaded.find("plants/ears")
		and Content.loaded.find("plants/wood") < Content.loaded.find("plants/oak") and Content.loaded.find("resources/wood") < Content.loaded.find("tools/workbench"),
		"every bundle loads after what its records refer to: %s" % [Content.loaded])
	_check(Content.dropped.is_empty() and Content.problems.is_empty(), "the full set loads whole")
	var ears := Mods.closure("plants/ears")
	_check(Mods.closure("animals/sparrow") == ["core", "animals/sparrow"] and Mods.closure("plants/oak") == ["core", "plants/wood", "plants/oak"]
		and Mods.closure("resources/soil") == ["core", "resources/soil"] and Mods.closure("materials/cord") == ["core", "resources/fiber", "materials/cord"]
		and _ordered(ears) and ears[0] == "core" and ears[-1] == "plants/ears" and "tools/kiln" in ears and "tools/workbench" in ears and "resources/wood" in ears and not "plants/oak" in ears,
		"a bundle's closure is it with what it cannot do without, in load order (a soft reference binds nothing, `requires` does): %s" % [ears])
	_check(Mods.expand(["core", "birds", "plants", "animals/wolf", "nobody"]) == ["core", "animals/sparrow", "animals/wolf"] + Mods.bundles("plants"),
		"a list of mods and bundles expands to bundles, a renamed mod to what it became: %s" % [Mods.expand(["core", "birds", "plants", "animals/wolf", "nobody"])])
	_check(Lang.t(Mods.summary(["core", "animals/wolf"] + Mods.bundles("plants"))) == "Animals (1 of %d), Plants" % Mods.bundles("animals").size() and Lang.t(Mods.summary(["core"])) == "core only"
		and Lang.t(Mods.summary(["core", "plants/oak"])) == "Plants (1 of %d)" % Mods.bundles("plants").size(), "a set is summed up by mods")
	var leaving: Dictionary = ModGoes.leaving(Mods.all())
	for b: String in ["resources/fiber", "resources/caves", "animals/wolf", "tools/kiln"]:
		var left: Array = Mods.resolve(Mods.all().filter(func(o: String) -> bool: return o != b)).order
		_check(leaving[b].size() == Mods.all().size() - left.size() and not left.any(func(o: String) -> bool: return leaving[b].has(o)),
			"with %s go out the %d told" % [b, leaving[b].size()])
	var dropped: Dictionary = Mods.resolve(Mods.all().filter(func(o: String) -> bool: return o != "resources/fiber")).dropped
	var out := ModGoes.new(Mods.all().filter(func(o: String) -> bool: return o != "resources/fiber" and not dropped.has(o)), dropped)
	_check(ModGoes.new(Mods.all(), {}).named("F", ["resources/fiber"]) == "F (+%d)" % (leaving["resources/fiber"].size() - 1)
		and out.named("F", ["resources/fiber"]) == "F (+%d)" % dropped.size() and out.named("R", Mods.bundles("resources")) == "R"
		and out.named("M", ["music"]) == "M", "the number stands after the name, on or off, but not of a mod partly on or of what none needs")
	var name := Label.new()
	name.text = "Fibre (+2)"
	ModGoes.pale([{"name": name}])
	_check(name.visible_characters == 5 and name.get_child(0).text == "(+2)", "the number is a paler label of its own in the name's room")
	name.free()


## Whether mod `mod` has as many bundles as folders with a bundle.yaml.
func _counted(mod: String) -> bool:
	var dir := "res://content/" + mod
	var folders := Array(DirAccess.get_directories_at(dir)).filter(func(d: String) -> bool: return FileAccess.file_exists("%s/%s/bundle.yaml" % [dir, d]))
	return folders.size() > 1 and Mods.bundles(mod).size() == folders.size()


func _test_mods_test_mods() -> void:
	before = Content.BUNDLES.duplicate()
	for m in ["_a", "_b", "_c", "_d"]:
		DirAccess.make_dir_recursive_absolute("res://content/%s/data" % m)
	_write_file("res://content/_a/mod.yaml", "id: _a\ntitle: A\nversion: \"1\"\napi: 1\nrequires: [_b]\n")
	_write_file("res://content/_b/mod.yaml", "id: _b\ntitle: B\nversion: \"1\"\napi: 1\nrequires: [core]\n")
	_write_file("res://content/_c/mod.yaml", "id: _c\ntitle: C\nversion: \"1\"\napi: 1\nrequires: [_missing]\n")
	_write_file("res://content/_d/mod.yaml", "id: _d\ntitle: D\nversion: \"1\"\napi: 1\n")
	_write_file("res://content/_b/data/creatures.yaml",
		"- id: animals:wolf\n  patch: true\n  speed: 1.5\n  diet+: [plants]\n- id: core:nobody\n  patch: true\n  speed: 1\n- id: animals:rabbit\n  patch: true\n  diet+: 3\n- id: animals:deer\n  patch: true\n  speed: 9\n")
	_write_file("res://content/_a/data/creatures.yaml", "- id: animals:wolf\n  patch: true\n  sight: 99\n")
	_write_file("res://content/_c/data/creatures.yaml", "- id: ghost\n  title: x\n  mass: 1\n  diet: [meat]\n  speed: 1\n  sight: 1\n  human_wariness: 0\n  active: any\n")
	# A recipe out of grain (a hard reference to the plants bundle) and a tree that gives
	# a cone (soft).
	_write_file("res://content/_d/data/recipes.yaml", "- id: porridge\n  title: x\n  makes: resources:fiber\n  needs: {plants:grain: 2}\n")
	_write_file("res://content/_d/data/trees.yaml", "- id: fir\n  title: x\n  leaves: needles\n  trunk: [1, 1]\n  crown: [2, 3, 4]\n  tints: [\"#224422\"]\n  seed: plants:cone\n  picture: tree/look.yaml\n")
	# And a bush whose fruit (soft) is a record nobody has.
	_write_file("res://content/_d/data/bushes.yaml", "- id: thorn\n  title: x\n  tint: \"#224422\"\n  cards: 3\n  rise: 0.3\n  spread: [0.2, 0.2, 0.2]\n  fruit: plants:nothing\n")
	Content.refresh()
	Mods.activate(["core", "animals/wolf", "animals/rabbit", "animals/sparrow", "_a", "_c", "_d", "_b"])
	_check(Content.loaded.filter(func(b: String) -> bool: return b != "_d") == ["core", "animals/rabbit", "animals/sparrow", "animals/wolf", "_b", "_a"],
		"a bundle loads after what it requires and patches, one missing its requirement is left out: %s" % [Content.loaded])
	_check(Content.loaded.find("_b") > Content.loaded.find("animals/wolf") and Content.loaded.find("_a") > Content.loaded.find("_b"), "patches load after their records")
	var wolf: Dictionary = AiRules.SPECIES["animals:wolf"]
	_check(wolf.speed == 1.5 and wolf.diet == ["meat", "plants"] and wolf.sight == 99 and wolf.mod == "animals" and wolf.bundle == "animals/wolf",
		"patches change only the fields they give, `+` adds to a list, and stack: %s" % [wolf])
	_check(not AiRules.SPECIES.has("_c:ghost") and not AiRules.SPECIES.has("animals:cat") and Content.dropped.get("_c") == "_missing",
		"records of bundles left out are not loaded: %s" % [Content.dropped])
	_check(Mods.resolve(Content.BUNDLES).dropped.get("_d") == "resources/fiber",
		"a bundle whose hard reference names a record of a bundle not in a new world's set is left out with that bundle as the reason")
	_check(not Content.dropped.has("_d") and Crafting.get_recipe("_d:porridge").is_empty() and Content.unmade.get("_d:porridge") == "resources/fiber" and Trees.index("_d:fir") >= 0,
		"a set that loads with it all the same (a saved world's) leaves out the recipe alone: %s %s" % [Content.dropped, Content.unmade])
	var sparrow: Dictionary = AiRules.SPECIES["animals:sparrow"]
	_check(sparrow.likes.is_empty() and Trees.SPECIES.size() == 1, "a soft reference to a record not loaded is dropped: the sparrow lives without ears or trees")
	var found := {}
	for p in Content.problems:
		for what in ["requires `_missing`", "core:nobody: patches", "rabbit.diet: `+`"]:
			if what in p:
				found[what] = true
	_check(found.size() == 3, "the loader reports a missing requirement, a patch of nothing and a bad `+` (%d of 3): %s" % [found.size(), Content.problems])
	_check(not Array(Content.problems).any(func(p: String) -> bool: return "deer" in p or "likes" in p or "cone" in p),
		"a patch of a record not loaded and a soft reference dropped are no problems: %s" % [Content.problems])
	# (the marinade of "Plants" needs the salting and the fish of "Animals", its poppy-seed rolls the steppe's poppies, the bear cloak of "Tools" the bear).
	var with_d := Mods.expand(["core", "plants", "tools", "materials", "resources", "animals/game", "animals/fish", "animals/salting", "animals/bear", "biomes/steppe"]) + ["_d"]
	Mods.activate(with_d)
	_check(Content.dropped.is_empty() and Content.problems.is_empty() and Crafting.get_recipe("_d:porridge").needs == {"plants:grain": 2}
		and Trees.SPECIES[Trees.index("_d:fir")].seed == "plants:cone" and Bushes.TYPES[Bushes.index("_d:thorn")].fruit == "",
		"with the bundle it needs in the set, the bundle loads whole, a soft reference to nothing dropped in silence: %s %s" % [Content.dropped, Content.problems])
	var d_closure := Mods.closure("_d", with_d)
	_check(_ordered(d_closure) and d_closure[0] == "core" and d_closure[-1] == "_d" and "plants/ears" in d_closure and "tools/kiln" in d_closure
		and "resources/fiber" in d_closure and not "plants/spruce" in d_closure,
		"a bundle's closure follows hard references through the bundles they lead to: %s" % [d_closure])
	Content.strict = true
	Mods.activate(Mods.all() + ["_d"])
	_check(Array(Content.problems).any(func(p: String) -> bool: return "thorn.fruit" in p and "plants:nothing" in p), "strict, a soft reference to nothing is a problem too: %s" % [Content.problems])
	Content.strict = false
	for m in ["_a", "_b", "_c", "_d"]:
		for f in DirAccess.get_files_at("res://content/%s/data" % m):
			DirAccess.remove_absolute("res://content/%s/data/%s" % [m, f])
		DirAccess.remove_absolute("res://content/%s/data" % m)
		DirAccess.remove_absolute("res://content/%s/mod.yaml" % m)
		DirAccess.remove_absolute("res://content/%s" % m)
	Content.refresh()


## An item's fields that went into groups: a mod that names them as before (`hive_reach`, `hive: 0.5`) loads and
## patches the same as one that writes the groups.
func _test_mods_old_names() -> void:
	var lacks := []
	for kind: String in Content.SCHEMAS:
		for key: String in Content.SCHEMAS[kind]:
			var spec: Dictionary = Content.SCHEMAS[kind][key]
			for sub: String in spec.fields if spec.type == "group" else {}:
				if not spec.fields[sub].has("default") or not spec.fields[sub].has("old"):
					lacks.append("%s.%s.%s" % [kind, key, sub])
	_check(lacks.is_empty(), "every field of a group has its default and its flat name: not %s" % [lacks])
	var head := "- id: thing\n  title: x\n  weight: 1\n  stack: 1\n  prop: thing\n  model: thing\n"
	_write_mod("_old", head + "  hive: 0.5\n  hive_reach: 3\n  fire: true\n  fuel_max: 90\n  hot_fuel: true\n  night_bait: [animals:perch]\n  provisional: [hive, fuel_max]\n"
		+ "- id: plants:log_hive\n  patch: true\n  hive: 0.5\n  hive_reach: 3\n- id: tools:crayfish_trap\n  patch: true\n  night_bait+: [resources:stone]\n")
	_write_mod("_new", head + "  hive: {days: 0.5, reach: 3}\n  fire: {here: true, most: 90, hot: true}\n  night_catch: {bait: [animals:perch]}\n  provisional: [hive.days, fire.most]\n"
		+ "- id: plants:log_hive\n  patch: true\n  hive: {days: 0.5, reach: 3}\n- id: tools:crayfish_trap\n  patch: true\n  night_catch: {bait+: [resources:stone]}\n")
	Content.refresh()
	var got := []
	for mod: String in ["_old", "_new"]:
		Mods.activate(Mods.all().filter(func(b: String) -> bool: return not b in ["_old", "_new"]) + [mod])
		_check(Content.problems.is_empty(), "%s loads with no problem: %s" % [mod, Content.problems])
		var own := Items.get_item(mod + ":thing").duplicate(true)
		for key: Variant in ["id", "mod", "bundle"]:
			own.erase(key)
		got.append([own, Items.get_item("plants:log_hive").hive.duplicate(true), Items.get_item("tools:crayfish_trap").night_catch.duplicate(true)])
	_check(got[0][0].hive.days == 0.5 and got[0][0].fire.here and got[0][0].fire.most == 90.0 and got[0][0].provisional == ["hive.days", "fire.most"],
		"the old names are put into the groups: %s" % [got[0][0].hive])
	_check(got[0][1].days == 0.5 and got[0][1].reach == 3 and got[0][1].comb != "" and got[0][2].bait.size() > 1 and "resources:stone" in got[0][2].bait,
		"a patch by an old name changes its field alone: %s %s" % [got[0][1], got[0][2]])
	_check(got[0] == got[1], "the old names and the groups make the same records")
	for mod: String in ["_old", "_new"]:
		DirAccess.remove_absolute("res://content/%s/data/items.yaml" % mod)
		DirAccess.remove_absolute("res://content/%s/data" % mod)
		DirAccess.remove_absolute("res://content/%s/mod.yaml" % mod)
		DirAccess.remove_absolute("res://content/%s" % mod)
	Content.refresh()


## A mod of one bundle under content/ with these items.
func _write_mod(mod: String, items: String) -> void:
	DirAccess.make_dir_recursive_absolute("res://content/%s/data" % mod)
	_write_file("res://content/%s/mod.yaml" % mod, "id: %s\ntitle: x\nversion: \"1\"\napi: 1\n" % mod)
	_write_file("res://content/%s/data/items.yaml" % mod, items)


func _test_mods_bare_world() -> void:
	# Without the plants mod the world knows no tree, bush or plant and grows nothing.
	Mods.activate(["core"])
	var bare := WorldData.new(8, Vector2i(8, 8))
	for x in 8:
		for z in 8:
			bare.set_cell(x, 0, z, Mat.GRASS)
	var bare_rng := RandomNumberGenerator.new()
	_check(Trees.SPECIES.is_empty() and Bushes.TYPES.is_empty() and Biomes.RECORDS.is_empty() and Biomes.tree(Biomes.pick(0.5, 0.5), 0.5) == -1 and Plants.TUFT == ""
		and Grass.kinds(bare, 3, 0, 3, Mat.GRASS, true, bare_rng).is_empty() and Grass.plants_on(bare, 3, 0, 3).is_empty(),
		"with core alone no tree, bush or plant is picked and grass grows nothing")
	# Nor any material but the engine's five: the generator lays dirt and stone for the roles.
	bare_gen = WorldGen.new(20261018, 48)
	_check(Mat.COUNT == 5 and Mat.BEACH == -1 and Mat.LOG == -1 and bare_gen.beach == Mat.DIRT and bare_gen.scree == Mat.STONE
		and Mat.check().is_empty() and Trees.check().is_empty(), "with core alone the landscape roles fall back to dirt and stone")


func _test_mods_biomes() -> void:
	Mods.activate(before)
	var forest := Biomes.named("forest")
	var taiga := Biomes.named("taiga")
	_check(Biomes.pick(0.5, 0.5) == Biomes.named("meadow") and Biomes.pick(0.7, 0.75) == forest
		and Biomes.pick(0.5, 0.7) == Biomes.named("maple_wood") and Biomes.pick(0.5, 0.9) == Biomes.named("floodplain") and Biomes.pick(0.25, 0.6) == taiga
		and Biomes.pick(0.1, 0.9) == Biomes.named("tundra") and Biomes.pick(0.8, 0.45) == Biomes.named("desert") and Biomes.SWAMP >= 0 and Biomes.ROCK >= 0
		and Biomes.pick(0.4, 0.4) == Biomes.named("pine_wood") and Biomes.pick(0.45, 0.6) == Biomes.named("birch_grove")
		and Biomes.pick(0.6, 0.2) == Biomes.named("steppe") and Biomes.pick(0.03, 0.9) == Biomes.named("ice_waste")
		and Biomes.pick(0.15, 0.3) == Biomes.named("stony_tundra") and Biomes.pick(0.3, 0.9) == Biomes.named("peat_bog")
		and Biomes.pick(0.7, 0.3) == Biomes.named("salt_flat") and Biomes.pick(0.6, 0.47) == Biomes.named("forest_steppe")
		and Biomes.pick(0.85, 0.6) == Biomes.named("savanna") and Biomes.pick(0.95, 0.4) == Biomes.named("red_rocks")
		and Biomes.pick(0.85, 0.8) == Biomes.named("jungle"),
		"a column's climate picks the biome whose windows hold it, the most specific first")
	_check(Biomes.by_water(Biomes.named("desert")) == Biomes.named("oasis") and Biomes.named("oasis") >= 0
		and not Biomes.named("oasis") in Biomes.CLIMATE and Biomes.by_water(forest) == -1
		and Biomes.pick(0.75, 0.54) == Biomes.named("rocky_desert") and Biomes.mist(Biomes.SWAMP) > 0.0,
		"a desert greens into an oasis by water, which no climate picks; a rocky desert lies by the savanna; a swamp has its mist")
	var gen := WorldGen.new(20261018, 48)
	_check(Biomes.top(Biomes.named("ice_waste"), gen.grounds) == Mat.SNOW and Mat.SNOW >= 0
		and Biomes.top(Biomes.named("ice_waste"), bare_gen.grounds) == Mat.STONE and bare_gen.snow == Mat.STONE
		and Biomes.top(Biomes.named("peat_bog"), gen.grounds) == Mat.GRASS and Biomes.clay_as(Biomes.named("peat_bog"), gen.grounds) == Mat.PEAT
		and Biomes.clay_as(Biomes.named("taiga"), gen.grounds) == Mat.BANK and bare_gen.peat == Mat.DIRT
		and Biomes.top(Biomes.named("salt_flat"), gen.grounds) == Mat.SALT and bare_gen.salt == Mat.DIRT
		and Biomes.ALPINE == Biomes.named("alpine_meadow") and Biomes.GLACIER == Biomes.named("glacier") and not Biomes.GLACIER in Biomes.CLIMATE
		and gen.grounds.ice == Mat.ICE and bare_gen.ice == Mat.STONE,
		"the ice waste lies under the snow of the mods, stone without them; the peat bog shows peat where others show clay")
	var beach := Biomes.named("tropical_beach")
	var mangrove := Biomes.named("mangrove")
	_check(Biomes.BEACH == Biomes.named("beach") and Biomes.SWAMP == Biomes.named("swamp") and beach >= 0 and mangrove >= 0
		and not beach in Biomes.CLIMATE and Biomes.relief(Biomes.BEACH, 0.8, 0.5) == beach and Biomes.relief(Biomes.BEACH, 0.5, 0.5) == Biomes.BEACH
		and Biomes.relief(Biomes.SWAMP, 0.8, 0.9) == mangrove and Biomes.relief(Biomes.SWAMP, 0.4, 0.9) == Biomes.SWAMP
		and Biomes.relief(Biomes.ROCK, 0.9, 0.9) == Biomes.ROCK and Biomes.where(beach) == "beach" and Biomes.check().is_empty()
		and Mat.BEACH in Biomes.tree_grounds(beach, gen.grounds) and not Mat.BEACH in Biomes.tree_grounds(Biomes.BEACH, gen.grounds)
		and Trees.SPECIES[Trees.index("plants:palm")].shape == "palm" and Trees.check().is_empty(),
		"a relief biome with a window of its own stands for its relief where the window holds the climate; palms grow on its sand")
	_check(AiRules.SPECIES["animals:cod"].catch == "animals:cod" and AiRules.SPECIES["animals:perch"].catch == "animals:perch"
		and "biomes:sea" in AiRules.SPECIES["animals:cod"].biomes and AiRules.SPECIES["animals:duck"].catch == ""
		and Tools.can_fish(Items.get_item("tools:fishing_rod")) and not Tools.can_fish(Items.get_item("tools:stone_axe"))
		and Items.get_item("tools:fishing_rod").ammo == "tools:bait",
		"a fish that swims is caught as an item of its own (cod in the sea), a duck not; a rod casts, bait on its hook")
	_check(Biomes.tree(forest, 0.0) == Trees.index("plants:oak") and Biomes.tree(taiga, 0.0) == Trees.index("plants:spruce")
		and Biomes.tree(forest, 0.85) == Trees.index("plants:spruce") and Biomes.tree(forest, 0.99) == Trees.index("plants:deadwood") and Biomes.tree(Biomes.named("desert"), 0.0) == -1
		and Biomes.bush(taiga, 0.1) == Bushes.index("plants:blueberry") and Biomes.bush(taiga, 0.95) == Bushes.index("plants:shrub")
		and Biomes.bush(Biomes.named("meadow"), 0.1) == Bushes.index("plants:raspberry") and Plants.of_kind(Plants.KINDS.EARS) == Plants.EARS,
		"a biome grows its trees and bushes by their shares, nothing where the roll misses; plants are picked by kind")
	_check(Content.problems.is_empty() and AiRules.SPECIES.has("animals:sparrow") and AiRules.SPECIES["animals:wolf"].speed != 1.5,
		"the full set loads clean again")


func _test_mods_dropped() -> void:
	# Without fibre the wood of the resources is left out, the workbench for want of it,
	# and the chest for want of the workbench.
	var dropped: Dictionary = Mods.resolve(all.filter(func(b: String) -> bool: return b != "resources/fiber")).dropped
	_check(Mods.why("tools/chest", dropped) == ["tools/workbench", "resources/wood", "resources/fiber"]
		and Mods.why("materials/cord", dropped) == ["resources/fiber"] and Mods.why("animals/wolf", dropped).is_empty(),
		"a bundle left out tells what it needs, and what that one needs in turn: %s" % [dropped])


## Old worlds and the bundles that come later (decision 4А): one that only adds things to
## make joins a world that has its mod, unless the world knew it and left it out, or lacks
## what it needs; one with cells, trees or creatures never joins; a world of every
## `content` mark gets the mods split out since.
func _test_old_worlds() -> void:
	var all := Mods.all()
	_check(Mods.additive("tools/torch") and Mods.additive("sounds/ui") and Mods.additive("materials/cord") and Mods.additive("tools/chest")
		and not Mods.additive("materials/copper") and not Mods.additive("plants/oak") and not Mods.additive("animals/wolf")
		and not Mods.additive("core") and not Mods.additive("nothing"),
		"a bundle of items, recipes, eras, starts and sounds only adds things to make; one with cells, trees or creatures does not")
	# world.json keeps the bundles a world knew since the end of October; what came later is known by it.
	var days := _bundle_days()
	var adds := all.filter(func(b: String) -> bool: return Mods.additive(b) and days.get(b, "now") <= "2026-10-31")
	_check(adds == Mods.OLD_ADDITIVE, "OLD_ADDITIVE lists the bundles that only add things to make, but those that came later: %s" % [adds])
	var without := func(out: Array) -> Array: return all.filter(func(b: String) -> bool: return not b in out)
	var at_8 := Mods.of_world({"content": 8, "mods": without.call(["tools/torch", "tools/sword"])})
	_check(at_8 == without.call(["tools/sword"]), "a world saved before the torch gets it; a bundle it had left out stays out: %s" % [at_8])
	_check(Mods.of_world({"content": 9, "mods": without.call(["tools/torch"])}) == without.call(["tools/torch"])
		and Mods.of_world({"content": 9, "mods": without.call(["tools/torch"]), "known": all}) == without.call(["tools/torch"]),
		"a world that knew the torch and left it out stays without it")
	var later := Mods.of_world({"content": 9, "mods": without.call(["tools/torch", "tools/chest", "tools/workbench", "animals/wolf"]),
		"known": without.call(["tools/torch", "tools/chest", "animals/wolf"])})
	_check(later == without.call(["tools/chest", "tools/workbench", "animals/wolf"]),
		"a bundle of things to make that came later joins; one with creatures does not, nor one that needs a bundle the world left out: %s"
			% [all.filter(func(b: String) -> bool: return not b in later)])
	var no_wolf: Array = without.call(["animals/wolf"])
	Content.universe()["animals/wolf"].info.joins = true
	_check(Mods.of_world({"content": 9, "mods": no_wolf, "known": no_wolf}) == all and Mods.of_world({"content": 9, "mods": no_wolf, "known": all}) == no_wolf,
		"one with creatures that says it `joins` comes into a world that did not know it, and stays out of one begun without it on purpose")
	Content.universe()["animals/wolf"].info.erase("joins")
	var bare := Mods.of_world({"content": 9, "mods": ["core", "animals/wolf"], "known": ["core"]})
	_check("animals/bat" in bare and not "animals/horse" in bare and not "animals/rabbit" in bare
		and bare.all(func(b: String) -> bool: return b in ["core", "animals/wolf"] or Mods.mod_of(b) == "animals" and Mods.additive(b))
		and Mods.resolve(bare).dropped.is_empty(), "a bundle joins only a world that has its mod and all it needs: %s" % [bare])
	# A world of each mark had every mod there was then (bundles from 6 on, the torch from 9).
	var fine := true
	for content in range(1, 10):
		var had := ["core", "animals"]
		for split: Array in Mods.SPLITS:
			if split[0] <= content and not split[1] in had:
				had.append(split[1])
		var mods: Array = had if content < 6 else Mods.expand(had).filter(func(b: String) -> bool: return content >= 9 or b != "tools/torch")
		var listed := Mods.of_world({"content": content, "mods": mods})
		fine = fine and listed == all and Mods.resolve(listed).dropped.is_empty()
	_check(fine and Mods.of_world({}) == all, "a world of every `content` mark from 1 to 9 has every bundle there is")
	# A world whose bundle is gone is not opened (audit DATA-3): the names of the ones not
	# here, a renamed mod's old name or a mod of present bundles is not one of them.
	_check(Mods.missing({"mods": ["core", "birds", "plants", "animals/wolf"]}).is_empty() and Mods.missing({}).is_empty(),
		"a world of bundles and mods there are misses none")
	var gone := Mods.missing({"mods": ["core", "animals/unicorn", "my_mod", "animals/unicorn", 7]})
	_check(gone == ["animals/unicorn", "my_mod"], "a bundle and a mod not here are missing, each once: %s" % [gone])


## The day each bundle came into the game (bundle_dates.yaml, tools/bundle_dates.py); one not there is newer than all.
func _bundle_days() -> Dictionary:
	var out := {}
	var days: Dictionary = Yaml.new().parse(FileAccess.get_file_as_string("res://tests/unit/content/bundle_dates.yaml"))
	for day: String in days:
		for b: String in days[day]:
			out[b] = day
	return out


## A world made on any day of the past keeps every bundle it was made with: a bundle with cells or trees that came
## later never joins it, so a recipe that needs one goes alone, not with its whole bundle and the things of it in the
## world (the hives went with the jam of pears, the stone walls with the whitewash).
func _test_past_worlds() -> void:
	var all := Mods.all()
	var days := _bundle_days()
	var lost := {}
	var dates := {}
	for b: String in days:
		dates[days[b]] = true
	for day: String in dates:
		var had := all.filter(func(b: String) -> bool: return days.get(b, "now") <= day)
		var opened := Mods.of_world({"content": 9, "mods": had, "known": had})
		for b: String in Mods.resolve(opened, opened).dropped:
			lost[b] = day
	_check(dates.size() > 40 and lost.is_empty(), "a world of each of %d days past keeps its bundles: lost %s" % [dates.size(), lost])
	var was := Content.BUNDLES.duplicate()
	var hives := all.filter(func(b: String) -> bool: return days.get(b, "now") <= "2026-12-18")
	hives = Mods.of_world({"content": 9, "mods": hives, "known": hives})
	_check(not "plants/pear" in hives and Mods.resolve(hives).dropped.has("plants/beekeeping"), "a new world without pears has no hives")
	var problems := Mods.activate(hives)
	_check(problems.is_empty() and Content.dropped.is_empty() and Items.has("plants:log_hive") and not Crafting.get_recipe("plants:log_hive").is_empty()
		and Crafting.get_recipe("plants:pear_jam").is_empty() and Content.unmade.get("plants:pear_jam") == "plants/pear"
		and Crafting.RECIPES.all(func(r: Dictionary) -> bool: return Content.find("recipes", r.id) == r),
		"a world of hives begun before the pears keeps them and lacks the jam alone: %s %s %s" % [problems, Content.dropped, Content.unmade])
	Mods.activate(was)


## A mod with mistakes in it harms nothing but itself: the rest of the content loads whole.
func _test_bad_mod() -> void:
	before = Content.BUNDLES.duplicate()
	var count := Content.record_count()
	var wolf: Dictionary = Content.find("creatures", "animals:wolf").duplicate()
	DirAccess.make_dir_recursive_absolute("res://content/_bad/data")
	DirAccess.make_dir_recursive_absolute("res://content/_id")
	_write_file("res://content/_bad/mod.yaml", "id: _bad\ntitle: Bad\nversion: \"1\"\napi: 1\n")
	_write_file("res://content/_id/mod.yaml", "id: 5\ntitle: Bad\nversion: \"1\"\napi: 1\n")
	_write_file("res://content/_bad/data/creatures.yaml", "- id: animals:wolf\n  patch: true\n  health: lots\n  biomes: 7\n  diet+: [5]\n  sight: 99\n  wings: 2\n")
	_write_file("res://content/_bad/data/items.yaml", "- id: gem\n  title: x\n  weight: 1\n  stack: 1\n- id: a\n  title: x\n  patch: \"yes\"\n- id: b\n  title: x\n  replaces: 1\n")
	_write_file("res://content/_bad/data/recipes.yaml", "- id: gem\n  title: x\n  makes: gem\n  needs: {materials:corrd: 1}\n")
	_write_file("res://content/_bad/data/weapons.yaml", "- id: gem\n  title: x\n")
	Content.refresh()
	var problems := Mods.activate(before + ["_bad", "_id"])
	var now: Dictionary = Content.find("creatures", "animals:wolf")
	_check(Content.record_count() == count + 1 and Content.dropped.is_empty() and not Content.find("items", "_bad:gem").is_empty(),
		"a mod with mistakes adds what is right in it and takes nothing away: %d records, %d before" % [Content.record_count(), count])
	_check(now.health == wolf.health and now.biomes == wolf.biomes and now.diet == wolf.diet and now.sight == 99,
		"a field a patch writes wrong stays as it was, the others change: %s" % [[now.health, now.biomes, now.diet, now.sight]])
	_check(Crafting.get_recipe("_bad:gem").is_empty() and Content.unmade.get("_bad:gem") == "", "a recipe of a thing no mod has is left out")
	for what: String in ["id must be `_id`", "`_bad:a`.patch", "`_bad:b`.replaces", "wolf.health", "wolf.biomes", "wolf.diet", "wolf.wings", "weapons.yaml", "materials:corrd"]:
		_check(Array(problems).filter(func(p: String) -> bool: return what in p).size() == 1, "the loader says `%s` once: %s" % [what, problems])
	for f in DirAccess.get_files_at("res://content/_bad/data"):
		DirAccess.remove_absolute("res://content/_bad/data/" + f)
	for f in ["_bad/data", "_bad/mod.yaml", "_bad", "_id/mod.yaml", "_id"]:
		DirAccess.remove_absolute("res://content/" + f)
	Content.refresh()
	Mods.activate(before)


## Every reference field names its link and the action behind it from the lists the
## content graph knows; the fields every record may have clash with no kind's own.
## The YAML parsed when the game was built gives the same records as parsing it, and a
## file whose text is not in it is parsed.
func _test_parsed_cache() -> void:
	var kept: Variant = Content._parsed
	var shut := Content._shut
	Content._shut = {}
	var cache := Content.parsed_cache()
	Content._parsed = {}
	Content.refresh()
	var plain := var_to_str(Content.universe())
	var plain_problems := Content.problems.duplicate()
	var key: String = cache.keys()[0]
	cache.erase(key)
	Content._parsed = cache
	Content.refresh()
	_check(var_to_str(Content.universe()) == plain and Content.problems == plain_problems
		and Content.cached_files > 300 and Content.parsed_files == 1,
		"the mods' YAML parsed at the build reads as parsed at the start: %d files from it, %d parsed" % [
			Content.cached_files, Content.parsed_files])
	# An exported game takes a built-in file's value by its path (Content.PATHS), its text not read.
	var probe: String = cache[Content.PATHS].keys()[0]
	var its: String = cache[Content.PATHS][probe]
	cache["probe"] = {"probe": true}
	cache[Content.PATHS][probe] = "probe"
	var by_text: Variant = Content.parsed(probe)
	Content.built_parsed = true
	var by_path: Variant = Content.parsed(probe)
	cache[Content.PATHS][probe] = its
	Content.refresh()
	_check(by_path == {"probe": true} and by_text != by_path and Content.parsed_files == 1
		and var_to_str(Content.universe()) == plain,
		"an exported game takes the built-in files by their paths: %s, %d parsed" % [by_path, Content.parsed_files])
	# A file the pack leaves out (the web's volume.yaml) is still there when PARSED holds its value by its path.
	Content._parsed = cache
	var gone := Content.ROOT + "/zz_left_out/volume.yaml"
	cache[Content.PATHS][gone] = "probe"
	Content.built_parsed = false
	var seen_off := Content.exists(gone) or Content.file_exists(gone)
	Content.built_parsed = true
	var seen_on := Content.exists(gone) and Content.file_exists(gone)
	cache[Content.PATHS].erase(gone)
	var seen_unknown := Content.exists(gone)
	_check(not seen_off and seen_on and not seen_unknown,
		"a built-in file left out of the pack exists by its path in PARSED, only in an exported game (%s %s %s)" % [
			seen_off, seen_on, seen_unknown])
	Content.built_parsed = OS.has_feature("template")
	Content._parsed = kept
	Content._shut = shut
	Mods.rescan()


## The parsed files as they lie in the build (pack_parsed): each reads as it was parsed, a start unpacks only the groups
## it reads (the records, its two languages), a 3D tree's volume is not kept, and a file of another make is passed over.
func _test_parsed_packed() -> void:
	var kept: Variant = Content._parsed
	var shut := Content._shut
	var plain := {}
	var paths := {}
	for rel in ["core/mod.yaml", "core/data/eras.yaml", "core/lang/en.yaml", "core/lang/ru.yaml", "plants/oak/tree/volume.yaml"]:
		var path := Content.BUILT_IN.path_join(rel)
		var text := FileAccess.get_file_as_string(path)
		plain[text.md5_text()] = Content.parse_text(text, rel)
		paths[path] = text.md5_text()
	plain[Content.PATHS] = paths
	var tree: String = Content.BUILT_IN.path_join("plants/oak/tree/volume.yaml")
	Content._take_parsed(bytes_to_var(var_to_bytes(Content.pack_parsed(plain, [paths[tree]]))))
	Content.built_parsed = true
	var parsed := Content.parsed_files
	var manifest: Dictionary = Content.parsed(Content.BUILT_IN.path_join("core/mod.yaml"))
	var two_shut: bool = Content._shut.has("lang/en") and Content._shut.has("lang/ru")
	manifest.id = "changed by its reader"
	var wrong := []
	for path: String in paths:
		if Content.parsed(path) != plain[paths[path]]:
			wrong.append(path)
	_check(plain[paths[tree]] is Dictionary and wrong.is_empty() and Content.parsed_files == parsed,
		"the packed files read as they were parsed: %s differ, %d parsed" % [wrong, Content.parsed_files - parsed])
	_check(two_shut and not Content._shut.has("lang/en") and not Content._parsed.has(paths[tree]) and Content._shut.has(paths[tree]),
		"a language is unpacked by its first read, a tree's volume for its reader alone")
	Content._take_parsed(plain)
	_check(Content._parsed == {} and Content._shut == {}, "a cache of another make is passed over")
	Content.built_parsed = OS.has_feature("template")
	Content._parsed = kept
	Content._shut = shut


## The parsed files let go after the start (release_parsed) are read again from disk by a later read, which lets them
## go at the end of its frame: the same values, no file parsed anew.
func _test_parsed_released() -> void:
	var kept: Variant = Content._parsed
	var shut := Content._shut
	var probe := Content.ROOT.path_join("core/mod.yaml")
	var held: Variant = Content.parsed(probe)
	Content.release_parsed()
	var reads := Content.parsed_reads
	var parsed := Content.parsed_files
	var again: Variant = Content.parsed(probe)
	_check(held is Dictionary and again == held and Content.parsed_reads == reads + 1 and Content.parsed_files - parsed <= 1,
		"the parsed files are read again after they are let go: %s, %d parsed" % [again, Content.parsed_files - parsed])
	# Let go at the end of the frame when there is one (the tests run before the first).
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		_check(tree.process_frame.is_connected(Content.release_parsed), "a read after the start lets them go at the end of its frame")
		tree.process_frame.disconnect(Content.release_parsed)
	Content._keep_parsed = true
	Content._parsed = kept
	Content._shut = shut


## An exported game has only the imports of its pictures: they are unpacked from the import's own file (Pictures), as a
## texture has them, whatever the PNG was (colours with and without alpha, a palette, data in low alphas).
func _test_pictures_imported() -> void:
	var wrong := []
	for path: String in ["res://content/core/sprites/held/lump.png", "res://content/biomes/beach/picture.png",
			"res://assets/ui/card_palette.png", "res://content/core/textures/ground_marks.png"]:
		var tex: Texture2D = load(path)
		var img := Pictures.imported(path)
		var same := img != null and img.get_format() == tex.get_image().get_format() and img.get_data() == tex.get_image().get_data()
		if not same or Pictures.image_of(tex).get_data() != img.get_data():
			wrong.append(path)
	_check(wrong.is_empty(), "a picture unpacked from its import is the texture's to the byte: %s" % [wrong])
	_check(Pictures.imported("res://content/no_such.png") == null and Pictures.imported("res://assets/fonts/none.ttf") == null, "none where there is no import")
	var made := Image.create_empty(3, 2, false, Image.FORMAT_RGBA8)
	made.fill(Color.RED)
	_check(Pictures.image_of(ImageTexture.create_from_image(made)).get_data() == made.get_data(), "a texture made in the game gives its own")


func _test_schemas() -> void:
	var unnamed := []
	var refs := 0
	for kind in Content.SCHEMAS:
		for key in Content.SCHEMAS[kind]:
			var spec: Dictionary = Content.SCHEMAS[kind][key]
			if Content.COMMON.has(key):
				unnamed.append("%s.%s is a common field" % [kind, key])
			# A reference anywhere in a field, its entries' too, is among Content.refs.
			if str(spec.get("of", spec.type)).begins_with("ref:") or spec.type in ["entries", "group"] \
					and spec.fields.values().any(func(f: Dictionary) -> bool: return Content.target(f) != ""):
				refs += 1
		for ref: Array in Content.refs(kind):
			var spec: Dictionary = ref[1]
			if not ContentLinks.RELATIONS.has(spec.get("rel", "")):
				unnamed.append("%s.%s: no link" % [kind, ref[0]])
			if spec.has("via") and not spec.via in ContentLinks.ACTIONS:
				unnamed.append("%s.%s: no action `%s`" % [kind, ref[0], spec.via])
	_check(unnamed.is_empty(), "every reference field names its link: %s" % [unnamed])
	var listed := 0
	for kind in Content.SCHEMAS:
		var fields := {}
		for ref: Array in Content.refs(kind):
			fields[ref[0].get_slice(".", 0)] = true
		listed += fields.size()
	_check(refs == listed and Content.refs("starts").has(["camp.item", Content.SCHEMAS.starts.camp.fields.item]),
		"Content.refs lists every reference field, those of entries too (%d of %d)" % [listed, refs])
	var oak := Content.find("trees", "plants:oak")
	_check(oak.description == "" and oak.tags == [] and oak.provisional == [], "a record without the common fields gets them empty")


## The rules a bundle's records keep beside their kind's schema: common fields, the same id
## again only with `replaces: true` (which loads after what it replaces), and names that
## break the naming rules only warn.
func _test_records() -> void:
	var before := Content.BUNDLES.duplicate()
	var mod := "res://content/_e"
	DirAccess.make_dir_recursive_absolute(mod + "/data")
	_write_file(mod + "/mod.yaml", "id: _e\ntitle: E\nversion: \"1\"\napi: 1\n")
	_write_file(mod + "/data/items.yaml", "- id: club\n  title: Дубинка\n  description: Тяжёлая палка.\n  tags: [heavy, Heavy Wood]\n"
		+ "  provisional: [weight, power, colour]\n  weight: 1.5\n  stack: 1\n  tool: axe\n  power: 1\n  durability: 10\n")
	var beast := "  mass: 30\n  diet: [meat]\n  speed: 3\n  sight: 9\n  human_wariness: 0.5\n  active: night\n"
	_write_file(mod + "/data/creatures.yaml", "- id: animals:wolf\n  title: Другой волк\n  replaces: true\n" + beast
		+ "- id: animals:rabbit\n  title: Другой кролик\n" + beast + "- id: ghost\n  title: Призрак\n  replaces: true\n" + beast)
	_write_file(mod + "/data/recipes.yaml", "- id: odd_name\n  title: x\n  makes: materials:cord\n  needs: {resources:fiber: 3}\n"
		+ "- id: cord_from_bark\n  title: y\n  makes: materials:cord\n  needs: {resources:fiber: 2}\n")
	Content.refresh()
	Mods.activate(Mods.all() + ["_e"])
	var club := Content.find("items", "_e:club")
	_check(club.description == "Тяжёлая палка." and club.tags == ["heavy", "Heavy Wood"] and club.provisional == ["weight", "power", "colour"],
		"a record keeps its description, tags and provisional fields: %s" % [club])
	var found := {}
	for p in Content.problems:
		for what in ["club.provisional: `colour`", "animals:rabbit: animals/rabbit has it already", "_e:ghost: replaces a record no mod has"]:
			if what in p:
				found[what] = true
	_check(found.size() == 3 and Content.problems.size() == 3,
		"a provisional field the kind lacks, the same id again without `replaces` and a replacement of nothing are problems, and a patch adds to a field the replacement leaves at its default: %s" % [Content.problems])
	_check(AiRules.SPECIES["animals:wolf"].title == "Другой волк" and AiRules.SPECIES["animals:wolf"].bundle == "_e"
		and Content.loaded.find("_e") > Content.loaded.find("animals/wolf"),
		"a record with `replaces: true` replaces the other bundle's, loading after it: %s" % [Content.loaded])
	_check(AiRules.SPECIES["animals:rabbit"].bundle == "animals/rabbit" and AiRules.SPECIES["animals:rabbit"].title != "Другой кролик",
		"a record of the same id without `replaces` leaves the first one: %s" % [AiRules.SPECIES["animals:rabbit"].bundle])
	found = {}
	for w in ContentNames.warnings():
		for what in ["`_e:odd_name` makes `materials:cord`: name it `cord`", "`_e:cord_from_bark`: `bark` is not among",
				"`_e:club`: a tool is named", "the tag `Heavy Wood` is not a lowercase word", "the tag `heavy` is on nothing else"]:
			if what in w:
				found[what] = true
	_check(found.size() == 5, "names against the rules are warnings (%d of 5): %s" % [found.size(), ContentNames.warnings()])
	_check(not Array(ContentNames.warnings()).any(func(w: String) -> bool: return "`tools:pot`" in w or "`materials:crucible`" in w),
		"a tool that never wears (a vessel: the clay pot, the crucible) is named by itself: %s" % [ContentNames.warnings()])
	Mods.activate(before)
	for f in ["data/items.yaml", "data/creatures.yaml", "data/recipes.yaml", "mod.yaml"]:
		DirAccess.remove_absolute(mod + "/" + f)
	DirAccess.remove_absolute(mod + "/data")
	DirAccess.remove_absolute(mod)
	Content.refresh()
	Mods.rescan()
	_check(Content.problems.is_empty() and ContentNames.warnings().is_empty() and AiRules.SPECIES["animals:wolf"].bundle == "animals/wolf",
		"the full set loads clean again, without warnings: %s" % [ContentNames.warnings()])


## A record that was called otherwise lists its old ids in `was`: a save naming one
## finds it, by the same canon calls the bag and the knowledge use; an old id that is a
## record still, or that two records claim, is a problem. The register knows who defined
## a record and who patched it.
func _test_renames() -> void:
	var before := Content.BUNDLES.duplicate()
	var mod := "res://content/_g"
	DirAccess.make_dir_recursive_absolute(mod + "/data")
	_write_file(mod + "/mod.yaml", "id: _g\ntitle: G\nversion: \"1\"\napi: 1\n")
	_write_file(mod + "/data/items.yaml", "- id: stick\n  title: Палка\n  was: [twig_old, core:old_branch]\n  weight: 0.5\n  stack: 10\n"
		+ "- id: pebble\n  title: Камешек\n  was: [resources:branch]\n  weight: 0.1\n  stack: 20\n"
		+ "- id: shard\n  title: Осколок\n  was: [twig_old]\n  weight: 0.1\n  stack: 20\n")
	_write_file(mod + "/data/recipes.yaml", "- id: stick\n  title: Палка\n  was: [make_stick]\n  makes: stick\n  needs: {resources:branch: 1}\n")
	Content.refresh()
	Mods.activate(Mods.all() + ["_g"])
	_check(Items.canon("_g:twig_old") == "_g:stick" and Items.canon("core:old_branch") == "_g:stick" and Crafting.canon("_g:make_stick") == "_g:stick"
		and Items.canon("core:log") == "resources:log" and Content.canon("items", "resources:branch") == "resources:branch",
		"an old id finds the record whose `was` names it, the older tables go first, a live id stays")
	var inv := Inventory.new()
	inv.from_dict({"slots": [["_g:twig_old", 3]]})
	var knows := Knowledge.new()
	knows.from_dict({"seen": ["core:old_branch"]})
	_check(inv.count("_g:stick") == 3 and knows.seen.has("_g:stick"), "a saved bag and knowledge come back under the new id")
	var found := {}
	for p in Content.problems:
		for what in ["pebble.was: `resources:branch` is a record still", "shard.was: `_g:stick` was `_g:twig_old` already"]:
			if what in p:
				found[what] = true
	_check(found.size() == 2 and Content.problems.size() == 2,
		"an old id that is a record still, or that another record claimed, is a problem: %s" % [Content.problems])
	_check(Content.origin("items", "_g:stick").bundle == "_g" and Content.origin("creatures", "animals:deer").patched.has("biomes/steppe")
		and Content.origin("items", "nobody:nothing").is_empty(), "the register knows who defined a record and who patched it")
	Mods.activate(before)
	for f in ["data/items.yaml", "data/recipes.yaml", "mod.yaml"]:
		DirAccess.remove_absolute(mod + "/" + f)
	DirAccess.remove_absolute(mod + "/data")
	DirAccess.remove_absolute(mod)
	Content.refresh()
	Mods.rescan()
	_check(Content.problems.is_empty() and Items.canon("_g:twig_old") == "_g:twig_old", "the full set loads clean again")


## A new world starts by core's record `default` as the loaded bundles patch it (the chest's
## bundle adds the chest); the entries of a camp are checked like a record's fields, and a
## patch names records as its own mod does.
func _test_starts() -> void:
	var start: Dictionary = Starts.START
	_check(start.id == "core:default" and start.bag.is_empty() and Starts.check().is_empty()
		and start.camp == [{"item": "core:campfire", "at": [-4, 4]}, {"item": "tools:chest", "at": [4, 2]}],
		"a new world starts with an empty bag, the campfire and the chest: %s" % [start])
	var before := Content.BUNDLES.duplicate()
	var mod := "res://content/_s"
	DirAccess.make_dir_recursive_absolute(mod + "/data")
	_write_file(mod + "/mod.yaml", "id: _s\ntitle: S\nversion: \"1\"\napi: 1\n")
	_write_file(mod + "/data/items.yaml", "- id: tent\n  title: Шатёр\n  weight: 5\n  stack: 1\n  prop: chest\n")
	_write_file(mod + "/data/starts.yaml", "- id: core:default\n  patch: true\n  hand_reach: 12\n  bag+: {resources:branch: 3}\n  camp+:\n    - {item: tent, at: [0, -6]}\n"
		+ "- id: long\n  title: a\n  camp: [{item: tent, at: [1, 2, 3]}]\n"
		+ "- id: odd\n  title: b\n  camp: [{item: tent, size: 2, at: [0, 0]}]\n"
		+ "- id: bare\n  title: c\n  camp: [{at: [5, 5]}]\n"
		+ "- id: lost\n  title: d\n  camp:\n    - item: nothing\n      at: [9, 9]\n")
	Content.refresh()
	Mods.activate(Mods.all() + ["_s"])
	_check(Starts.START.bag == {"resources:branch": 3} and Starts.START.camp.size() == 3
		and Starts.START.camp.has({"item": "_s:tent", "at": [0, -6]}) and Starts.check().is_empty(),
		"a bundle adds to the start by a patch, naming its own records as its mod does: %s" % [Starts.START])
	_check(Tools.HAND.reach == 12 and Tools.of("").reach == 12 and Tools.HAND.power == 1,
		"a patch of the start changes what the hands do, the rest stays: %s" % [Tools.HAND])
	var found := {}
	for p in Content.problems:
		for what in ["long.camp: entry 1: `at`: expected 2 items", "odd.camp: entry 1: `size`: unknown field",
				"bare.camp: entry 1: `item`: missing", "lost.camp.item: no items `_s:nothing`"]:
			if what in p:
				found[what] = true
	_check(found.size() == 4 and Content.problems.size() == 4, "the entries of a camp are checked like a record's fields: %s" % [Content.problems])
	Mods.activate(before)
	for f in ["data/items.yaml", "data/starts.yaml", "mod.yaml"]:
		DirAccess.remove_absolute(mod + "/" + f)
	DirAccess.remove_absolute(mod + "/data")
	DirAccess.remove_absolute(mod)
	Content.refresh()
	Mods.rescan()
	_check(Content.problems.is_empty() and Starts.START.bag.is_empty() and Starts.START.camp.size() == 2 and Tools.HAND.reach == 4,
		"the start is core's again, and so are the hands")


func _test_items() -> void:
	_check(Items.check().is_empty(), "core items satisfy the engine")
	var kit := Items.best_kit()
	var classes := {}
	for id in kit:
		var it := Items.get_item(id)
		if it.tool != "none":
			classes[it.tool] = true
			for other in Items.IDS:
				var o := Items.get_item(other)
				_check(o.tool != it.tool or o.power <= it.power, "the kit's %s is the strongest of its class, not %s" % [id, other])
	_check(classes.has("pickaxe") and classes.has("axe") and classes.size() == kit.size() - 2
		and Items.get_item(kit[kit.size() - 2]).light > 0.0 and Items.bag_slots(kit[kit.size() - 1]) == 24,
		"the playtest kit: a tool of each class, a light and the biggest bag: %s" % [kit])
	_check(Items.dug[Mat.GRASS] == "resources:dirt" and Items.dug[Mat.STONE] == "resources:stone" and Items.dug[Mat.LEAVES] == "",
		"dug cells give their items")
	for m in Mat.PLACEABLE:
		_check(Items.get_item(Items.placed_by[m]).place == Mat.IDS[m], "an item places hotbar block %s" % Mat.IDS[m])
	_check(Items.get_item("campfire").id == "core:campfire" and Lang.t(Items.title("resources:branch")) == "Branch" and Items.canon("core:branch") == "resources:branch"
		and Items.canon("plants:acorn") == "plants:acorn", "a bare name is a core item, an old id is renamed")
	_check(Trees.SPECIES[Trees.first(Trees.BROAD)].seed == "plants:acorn" and Items.has(Trees.SPECIES[Trees.first(Trees.NEEDLES)].seed), "tree seeds are items")
	_check(Bushes.TYPES[Bushes.index("plants:raspberry")].fruit == "plants:raspberry" and Items.food(Bushes.TYPES[Bushes.first(true, 1)].fruit) > 0.0,
		"berries are food")
	_check(Bushes.TYPES[Bushes.first(false)].fruit == "" and Bushes.TYPES[Bushes.first(false)].twigs > 0, "a plain bush gives branches only")


func _test_tools() -> void:
	var hand := Tools.of("")
	var axe := Tools.of("tools:stone_axe")
	var pick := Tools.of("tools:stone_pickaxe")
	var shovel := Tools.of("tools:wooden_shovel")
	_check(hand == Tools.HAND and Tools.of("resources:branch") == Tools.HAND and axe.tool == "axe", "items that are no tools are bare hands")
	_check(hand.power == 1 and hand.area == 1 and is_equal_approx(hand.swing, 0.45) and hand.reach == 4 and hand.mows == "all"
		and is_equal_approx(Tools.swing_time(hand, Mat.DIRT), hand.swing * 2.0) and is_equal_approx(Tools.swing_time(hand, Mat.LEAVES), hand.swing),
		"the hands do what the start gives them: power 1, a cell a swing of 0.45 s, 8 cells' reach, all grass cut, soft ground twice as slow: %s" % [hand])
	_check(Tools.can_dig(hand, Mat.DIRT) and Tools.can_dig(hand, Mat.LEAVES) and not Tools.can_dig(hand, Mat.STONE),
		"hands dig soft ground and leaves, not stone")
	_check(Tools.swing_time(hand, Mat.DIRT) > Tools.swing_time(shovel, Mat.DIRT), "a shovel digs faster than hands")
	_check(Tools.can_dig(pick, Mat.STONE) and Tools.can_dig(pick, Mat.ORE) and not Tools.can_dig(shovel, Mat.STONE),
		"stone and ore only with a pickaxe")
	_check(Tools.can_dig(axe, Mat.index("materials:planks")) and not Tools.can_dig(pick, Mat.LOG) and not Tools.can_dig(hand, Mat.WATER),
		"wood with an axe, water never")
	_check(Tools.why_not(hand, Mat.STONE) != "" and Tools.why_not(pick, Mat.STONE) == "", "a reason when a tool cannot dig")
	_check(Tools.step_of(Vector2(0, 1)) == Vector2i(0, 1) and Tools.step_of(Vector2(-0.7, -0.7)) == Vector2i(-1, -1),
		"facing snaps to 8 steps")
	var f := Vector3i(5, 3, 5)
	var order := Tools.front_cells(f, Vector2i(1, 0))
	_check(Tools.ring(Vector2i(1, 0), 1) == [Vector3i(1, 0, 0), Vector3i(1, 0, 1), Vector3i(1, 0, -1), Vector3i(0, 0, 1),
		Vector3i(0, 0, -1), Vector3i(-1, 0, 1), Vector3i(-1, 0, -1), Vector3i(-1, 0, 0)],
		"round the body: the one it faces, left and right of it, further left and right, the one behind last")
	var far := Tools.ring(Vector2i(1, 0), 2)
	_check(far.size() == 16 and far[0] == Vector3i(2, 0, 0) and far[1] == Vector3i(2, 0, 1) and far[2] == Vector3i(2, 0, -1)
		and far[15] == Vector3i(-2, 0, 0), "the ring beyond in the same order")
	_check(order[0] == Vector3i(6, 4, 5)
		and order[1] == Vector3i(6, 4, 6) and order[7] == Vector3i(4, 4, 5), "the action button digs the near ring at the head's level first")
	_check(order[8] == Vector3i(6, 3, 5) and order[16] == Vector3i(6, 2, 5) and order[24] == Vector3i(7, 4, 5) and order.size() == 24 + 48 + 1,
		"then at the waist, then the ground, then the ring beyond")
	_check(order[-1] == f + Vector3i(0, 2, 0) and not f + Vector3i.DOWN in order, "last over the head, not under the feet")
	var diagonal := Tools.ring(Vector2i(1, 1), 1)
	_check(diagonal[0] == Vector3i(1, 0, 1) and diagonal[7] == Vector3i(-1, 0, -1) and Vector3i(1, 0, 0) in diagonal.slice(1, 3) \
		and Vector3i(0, 0, 1) in diagonal.slice(1, 3), "facing a diagonal, the sides are the columns touching both")
	var place := Tools.place_cells(f, Vector2i(1, 0))
	_check(place[0] == Vector3i(6, 2, 5) and place[8] == Vector3i(6, 3, 5) and place[24] == Vector3i(7, 2, 5),
		"a block goes in the near ring from the bottom up, then the ring beyond")
	_check(Tools.sweep(Vector3i(6, 2, 5), Vector2i(1, 0)) == [Vector3i(6, 2, 5), Vector3i(6, 2, 6), Vector3i(6, 2, 4)],
		"a scythe sweeps an arc in front")
	var sector := Tools.sector(Vector2i(0, 1))
	_check(sector[0] == Vector2i(0, 1) and sector.size() == 24 and sector[7] == Vector2i(0, -1) and sector[8] == Vector2i(0, 2),
		"trees and bushes are found round the body in the same order, the near ring first")
	_check(Tools.use_of("") == "hand" and Tools.use_of("tools:stone_axe") == "tool" and Tools.use_of("resources:stone") == "place" \
		and Tools.use_of("plants:raspberry_bush") == "plant" and Tools.use_of("plants:grass_seeds") == "sow" \
		and Tools.use_of("core:campfire") == "prop" and Tools.use_of("plants:raspberry") == "eat" and Tools.use_of("resources:branch") == "hand",
		"what a held item is used for")
	var scythe := Tools.of("tools:stone_scythe")
	_check(Tools.mown(Mat.GRASS) == Mat.DIRT and Tools.mown(Mat.DIRT) == -1, "cutting grass leaves dirt")
	_check(Tools.mows(hand) and Tools.mows(scythe) and Tools.mows(Tools.of("tools:wooden_sword")) and not Tools.mows(shovel),
		"hands, a sword and a scythe cut grass")
	_check(Tools.mows_low(hand) and Tools.mows_low(scythe) and not Tools.mows_low(Tools.of("tools:wooden_sword")),
		"a sword cuts only what grows tall on grass, hands and a scythe the grass too")
	_check(shovel.area == 1 and pick.area == 1, "a tool digs one cell a swing")
	_check(scythe.area > 1 and not Tools.can_dig(scythe, Mat.DIRT), "a scythe mows wide and does not dig")
	_check(Items.has(Mat.RECORDS[Mat.GRASS].mow_gives.keys()[0]), "cut grass gives fibre")
	var rng := RandomNumberGenerator.new()
	# A fixed seed: the seeds found in wild grass are rare, unseeded the check failed now and then.
	rng.seed = 7
	_check(Plants.check().is_empty() and Plants.harvest([Plants.EARS, Plants.EARS], rng).get("plants:grain", 0) == 4,
		"ears give grain")
	_check(Tools.use_of("plants:grain") == "sow" and Items.get_item("plants:grain").crop == "plants:wheat" and Plants.is_crop("plants:wheat"),
		"grain is sown on a bed into wheat")
	for seed: String in ["plants:turnip_seeds", "plants:carrot_seeds", "plants:peas", "plants:flax_seeds"]:
		var crop: String = Items.get_item(seed).get("crop", "")
		_check(Tools.use_of(seed) == "sow" and Plants.is_crop(crop) and Plants.custom(crop).frames == 4
			and Plants.BY_ID[crop].gives.has(seed), "%s is sown into a crop that gives it back" % seed)
	var found := {}
	for i in 200:
		found.merge(Plants.harvest([Plants.TALL, Plants.HERBS, Plants.FLOWERS, "plants:flax"], rng))
	_check(found.has("plants:turnip_seeds") and found.has("plants:carrot_seeds") and found.has("plants:peas")
		and found.has("plants:flax_seeds"), "cutting wild grass, herbs, flowers and flax now and then finds seeds")
	_check(Plants.BY_ID[Plants.TALL].finds.get("plants:turnip_seeds", 0.0) < 0.1, "the seeds are found seldom")
	_check(Plants.harvest(["core:nothing"], rng).is_empty(), "an unknown plant gives nothing")
	_check(Trees.SPECIES[Trees.first(Trees.BROAD)].twigs > 0 and Trees.SPECIES[Trees.first(Trees.BROAD)].seeds > 0, "a standing oak gives branches and acorns by hand")
	var wall := Tools.area_cells(f, Vector3i(-1, 0, 0))
	_check(wall[0] == f and wall[1] == f + Vector3i.UP and wall.size() == 9, "a swing at a wall takes the cell above next (a passage)")
	for c in wall:
		_check(c.x == f.x, "a swing at a wall stays in the wall")
	var floor_cells := Tools.brush_cells(f, Vector3i.UP, 3)
	_check(floor_cells.size() == 9 and floor_cells[0] == f, "a brush starts at its centre")
	for c in floor_cells:
		_check(c.y == f.y and absi(c.x - f.x) <= 1 and absi(c.z - f.z) <= 1, "a brush on a floor lies flat around its centre")
	_check(Tools.brush_cells(f, Vector3i.BACK, 2).size() == 4 and Tools.brush_cells(f, Vector3i.BACK, 1) == [f], "brush sizes")
	_check(Tools.brush_shape(f, Vector3i.UP, Tools.BRUSHES[3]) == [f, f + Vector3i.UP], "the tall brush is two cells one on another")
	_check(Tools.brush_shape(f, Vector3i.UP, Tools.BRUSHES[4]) == [f], "the line brush places one cell at a time")
	_check(hand.reach < pick.reach and Tools.of("tools:wooden_sword").reach < pick.reach and Tools.PLACE_REACH >= pick.reach,
		"tools reach farther than hands and a sword")
	_check(Items.has(Mat.RECORDS[Mat.GRASS].bonus) and Mat.RECORDS[Mat.GRASS].bonus_chance > 0.0 and Mat.RECORDS[Mat.STONE].bonus == "",
		"grass sometimes gives fibre")
	_check(Trees.SPECIES[Trees.first(Trees.BROAD)].hits > axe.power, "an oak takes more than one swing")
	var b: Dictionary = Bushes.TYPES[Bushes.first(true)]
	_check(Items.get_item(b.item).plant == b.id, "a dug-out bush is an item that plants it again")
	var w := WorldData.new(2, Vector2i(2, 2))
	w.heap_drop("resources:dirt", Vector3(1.0, 1.0, 1.0), 1)
	w.heap_drop("resources:dirt", Vector3(1.1, 1.0, 1.0), 2)
	w.heap_drop("resources:stone", Vector3(1.1, 1.0, 1.0), 1)
	w.heap_drop("resources:dirt", Vector3(3.0, 1.0, 1.0), 1)
	var list: Array = w.drops[Vector2i.ZERO]
	_check(list.size() == 3 and list[0][3] == 3, "what is dug together lies in one heap")


func _test_crafting() -> void:
	_check(Crafting.check().is_empty(), "every recipe is made at a real station: %s" % Crafting.check())
	var works := func(id: String) -> bool: return Crafting.works_at(id)
	_check(["tools:workbench", "tools:fireplace", "plants:dye_vat"].all(works),
		"the craft tab has something to show at a workbench, a fireplace (a campfire's recipes) and a dye vat")
	_check(not ["tools:scarecrow", "plants:pumpkin_scarecrow", "tools:bellows", "tools:greenhouse", "tools:wind_chime"].any(works),
		"and nothing at what only stands")
	_check(Items.get_item(Mat.RECORDS[Mat.DIRT].bonus).id == "resources:flint", "digging soil now and then gives flint for the first tools")
	var cord := Crafting.get_recipe("materials:cord")
	var axe := Crafting.get_recipe("tools:stone_axe")
	var planks := Crafting.get_recipe("tools:planks")
	_check(cord.at == "" and cord.needs == {"resources:fiber": 3} and axe.at == "tools:workbench", "recipes come from the data")
	var inv := Inventory.new()
	var knows := Knowledge.new()
	knows.look_at(inv)
	_check(not knows.knows(cord) and knows.recipes().is_empty(), "nothing is known with an empty bag")
	var heard := []
	knows.learned.connect(func(id: String) -> void: heard.append(id))
	inv.add("resources:fiber", 7)
	knows.look_at(inv)
	_check(knows.knows(cord) and "materials:cord" in heard and heard.size() == 6, "a recipe is learned when its materials have been in the bag: %s" % [heard])
	_check(Lang.t(Workshop.learned_line(PackedStringArray(["materials:cord"]))) == "New recipe: Cord"
		and Lang.t(Workshop.learned_line(PackedStringArray(["materials:cord", "tools:workbench", "resources:campfire", "tools:torch"]))).begins_with("New recipes: Cord, ")
		and Lang.t(Workshop.learned_line(PackedStringArray(["materials:cord", "tools:workbench", "resources:campfire", "tools:torch"]))).ends_with(" and 2 more"),
		"what one look teaches is told in one line, two names and how many more")
	var copy := Knowledge.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(knows.to_dict())))
	_check(copy.knows(cord) and copy.seen.has("resources:fiber"), "knowledge survives a save")
	# «Почти известные» of the knowledge book (decision 200; backlog 2ш item 3): half of the things had at least, a step
	# ahead at most.
	var early := Knowledge.new()
	early.from_dict({"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint",
		"resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "resources:clay"]})
	var almost := early.almost()
	_check(almost.get("plants:bandage") == ["plants:moss"], "a recipe one thing short of known, the thing found in the world, is almost known")
	_check(almost.get("tools:big_chest") == ["materials:planks"], "one short of a thing a known recipe makes is almost known")
	_check(not almost.has("tools:iron_sickle"), "one short of a thing no known recipe makes (an iron bar) is not")
	_check(not almost.has("tools:stone_axe") and not almost.has("tools:brick"), "a known recipe is not almost known")
	_check(almost.keys().all(func(id: String) -> bool: return Crafting.takes(Crafting.get_recipe(id)).size() >= 2),
		"a recipe of one thing is never almost known")
	early.from_dict({"seen": ["resources:branch"], "known": []})
	_check(early.almost().get("resources:campfire") == ["resources:fiber"] and early.almost().get("tools:torch") == ["resources:fiber"],
		"with only branches had a campfire and a torch are: the grass gives fibre, though weeds are made into it too")
	early.from_dict({"seen": ["animals:raw_meat", "tools:waterskin_full"], "known": []})
	_check(early.almost().get("animals:meat_stew") == ["plants:turnip", "plants:carrot"], "of four things two may be missing, told in the recipe's order: %s"
		% [early.almost().get("animals:meat_stew")])
	early.from_dict({"seen": ["animals:raw_meat"], "known": []})
	_check(not early.almost().has("animals:meat_stew"), "three of four missing is too far")
	early.from_dict({"seen": [], "known": []})
	_check(early.almost().is_empty(), "with nothing had nothing is almost known")
	# The animals and plants met (decision 200, stage 2): each way once, any way means seen.
	var met := Knowledge.new()
	var noted := []
	met.noted.connect(func(kind: String, id: String, fact: String) -> void: noted.append(fact))
	_check(met.note("creatures", "animals:boar", "bit") and not met.note("creatures", "animals:boar", "bit")
		and met.creatures["animals:boar"].has("seen") and noted == ["bit"], "a way an animal was met is noted once, and seen with it")
	met.note("plants", "plants:oak", "gathered")
	_check(not met.creature_facts("animals:perch").has("caught"), "an animal never caught is not")
	met.seen["animals:perch"] = true
	_check(met.creature_facts("animals:perch").has("caught") and "animals:perch" in met.creature_ids(),
		"a fish whose catch has been in the bag is known caught")
	var met_copy := Knowledge.new()
	met_copy.from_dict(JSON.parse_string(JSON.stringify(met.to_dict())))
	_check(met_copy.creatures.get("animals:boar", {}).has("bit") and met_copy.plants.get("plants:oak", {}).has("gathered"),
		"the animals and plants met survive a save")
	met_copy.from_dict({"creatures": {"animals:none": ["seen"], "core:human": ["seen"], "animals:boar": ["flew", 3]},
		"plants": {"plants:oak": ["eaten"]}})
	_check(met_copy.creatures.is_empty() and met_copy.plants.is_empty(), "unknown animals, people and unknown ways are left out")
	_check(Knowledge.new().creatures.is_empty(), "an old character knows no animals (decision 200)")
	# The articles on how the world works (stage 3): opened by their events, kept.
	var lived := Knowledge.new()
	_check(lived.opens("start") and not lived.opens("night"), "only the first article is open from the start")
	_check(lived.note("events", "night", "seen") and not lived.note("events", "night", "seen")
		and not lived.note("events", "no_such_event", "seen"), "an event is noted once, an unknown one never")
	var lived_copy := Knowledge.new()
	lived_copy.from_dict(JSON.parse_string(JSON.stringify(lived.to_dict())))
	_check(lived_copy.opens("night"), "the events lived through survive a save")
	var guide := Content.records("guide")
	_check(guide.size() >= 10 and guide.all(func(r: Dictionary) -> bool:
		return r.opens in Knowledge.EVENTS or (r.opens == "phenomenon" and not r.phenomena.is_empty())),
		"the book's articles open on events the server notes, or on a rare phenomenon met")
	_check(guide.any(func(r: Dictionary) -> bool: return r.opens == "start"), "one article is open from the start")
	_check(Crafting.why_not(cord, inv, {}) == "" and Lang.t(Crafting.why_not(axe, inv, {})).begins_with("Needs a station"),
		"by hand anywhere, at a station only near it")
	_check(Lang.t(Crafting.why_not(planks, inv, {"tools:workbench": true})).begins_with("Needs a tool"), "planks need an axe in the bag")
	var q := CraftQueue.new()
	_check(q.add(cord, inv) and q.add(cord, inv) and not q.add(cord, inv), "the queue takes the materials of each job")
	_check(inv.count("resources:fiber") == 1, "materials are gone while queued")
	var stacks := q.cancel(1)
	for st in stacks:
		inv.add(st[0], st[1])
	_check(inv.count("resources:fiber") == 4 and q.jobs.size() == 1, "a cancel gives the materials back")
	var made := q.step(cord.time * 0.5, func(_r: Dictionary) -> bool: return false)
	_check(made.is_empty() and q.progress() == 0.0, "a job waits while it cannot be worked on")
	q.step(cord.time * 0.5, func(_r: Dictionary) -> bool: return true)
	_check(is_equal_approx(q.progress(), 0.5), "a job takes its time")
	made = q.step(cord.time, func(_r: Dictionary) -> bool: return true)
	_check(made.size() == 1 and made[0].recipe.makes == "materials:cord" and made[0].n == 0 and q.jobs.is_empty(),
		"a job is done when its time is up, with the serial it was queued with")
	var q2 := CraftQueue.new()
	q2.add(cord, inv)
	q2.step(0.5, func(_r: Dictionary) -> bool: return true)
	var q3 := CraftQueue.new()
	q3.from_dict(JSON.parse_string(JSON.stringify(q2.to_dict())))
	_check(q3.jobs.size() == 1 and is_equal_approx(q3.jobs[0].left, cord.time - 0.5) and q3.jobs[0].n == 0 and q3.serial == 1,
		"the queue survives a save, serials too")
	var format_1 := {"format": 1, "crafting": {"jobs": [{"recipe": "materials:cord", "left": 1.0}], "serial": 5}}
	q3.from_dict(WorldStore.SaveMigrations.player(format_1).crafting)
	_check(q3.jobs[0].n == 5 and q3.serial == 6, "a job saved before serials gets the next one")
	# A recipe that needs a tool of a class no item of the world is cannot be made there:
	# it is never known, so never shown; with such a tool in the world it is.
	var before := Content.BUNDLES.duplicate()
	_write_file("res://content/_h/mod.yaml", "id: _h\ntitle: H\nversion: \"1\"\napi: 1\n")
	_write_file("res://content/_h/data/recipes.yaml",
		"- id: carving\n  title: Резьба\n  makes: resources:branch\n  needs: {resources:fiber: 1}\n  tools: [chisel]\n")
	_write_file("res://content/_i/mod.yaml", "id: _i\ntitle: I\nversion: \"1\"\napi: 1\n")
	_write_file("res://content/_i/data/items.yaml", "- id: chisel\n  title: Долото\n  weight: 0.5\n  stack: 1\n  tool: chisel\n")
	Content.refresh()
	Mods.activate(before + ["_h"])
	var fibre := Inventory.new()
	fibre.add("resources:fiber", 1)
	var learner := Knowledge.new()
	learner.look_at(fibre)
	var carving := Crafting.get_recipe("_h:carving")
	_check(not carving.is_empty() and not Crafting.possible(carving) and not learner.knows(carving)
		and Crafting.possible(cord) and Crafting.possible(planks),
		"a recipe that needs a tool no item of the world is is not made there, nor known, nor shown")
	Mods.activate(before + ["_h", "_i"])
	learner = Knowledge.new()
	learner.look_at(fibre)
	carving = Crafting.get_recipe("_h:carving")
	_check(Crafting.possible(carving) and learner.knows(carving), "with a chisel in the world it is known")
	Mods.activate(before)
	_remove("res://content/_h")
	_remove("res://content/_i")
	Content.refresh()
	Mods.rescan()
	_check(Content.problems.is_empty() and Crafting.get_recipe("_h:carving").is_empty(), "the full set loads clean again")


## The world model and the rules under src/shared are what the server will run, so
## What the validator (tools/validate.gd) says of the mistakes a recipe can hold, each by the
## recipe's id and field: a count of none, a share over one, a negative time, an amount that
## is not whole, a station that is no station, wear with no tool, a class of tool no item is,
## a by-product nobody knows.
## A recipe's `any` (plan crafting-simplify item 1): one recipe takes any items of a group (two fish of any
## kind, mixed too) in place of a recipe for each kind; the old recipes' ids lead to it.
func _test_recipe_groups() -> void:
	var fish := Items.in_group("fish")
	_check(fish.size() == 16 and fish.has("animals:roach") and fish.has("animals:perch") and Items.in_group("berries").has("plants:rowan")
		and Items.in_group("mushrooms").has("plants:porcini") and not Items.in_group("mushrooms").has("plants:fly_agaric"),
		"the groups come from the items' `groups`: %s" % [fish])
	var salted := Crafting.get_recipe("animals:salted_fish")
	_check(salted.any == {"fish": 2} and salted.needs == {"resources:salt": 1}, "salting takes any two fish: %s" % [salted.any])
	_check(Crafting.canon("animals:salted_fish_from_pike") == "animals:salted_fish"
		and Crafting.canon("plants:salted_fish_from_perch") == "plants:salted_fish_from_vinegar"
		and Crafting.canon("plants:dried_mushrooms_from_porcini") == "plants:dried_mushrooms",
		"the recipes of each kind lead to the one of the group")
	var none := Array(Crafting.RECIPES).filter(func(r: Dictionary) -> bool:
		return r.makes in ["animals:roasted_fish", "animals:smoked_fish", "animals:fish_soup", "plants:dried_berries",
			"plants:fried_mushrooms", "plants:mushroom_stew", "plants:pickled_mushrooms", "plants:dried_mushrooms"])
	_check(none.size() == 8, "one recipe a dish: %s" % [none.map(func(r: Dictionary) -> String: return r.id)])
	var inv := Inventory.new()
	inv.add("resources:salt", 1)
	inv.add("animals:roach", 1)
	_check(Crafting.missing(salted, inv) == {"group/fish": 1}
		and Lang.t(Crafting.amounts_text(Crafting.missing(salted, inv))) == "1 Fish (any)",
		"a group short is told by its name: %s" % [Crafting.missing(salted, inv)])
	inv.add("animals:pike", 3)
	var took := []
	_check(Crafting.take(salted, inv, took) and inv.count("animals:pike") == 1 and inv.count("animals:roach") == 1
		and inv.count("resources:salt") == 0, "the kind held most goes first")
	inv.add("resources:salt", 1)
	_check(Crafting.take(salted, inv) and inv.count("animals:pike") == 0 and inv.count("animals:roach") == 0,
		"two kinds make up the two fish")
	# One kept back (the salmon run's, wanted for its roe or its size) only once the others are gone, however many there are.
	inv.add("resources:salt", 2)
	inv.add("animals:roe_sockeye", 5)
	inv.add("animals:roach", 3)
	_check(Crafting.take(salted, inv) and inv.count("animals:roe_sockeye") == 5 and inv.count("animals:roach") == 1,
		"a kind kept back is not taken while there is another: %d salmon with roe left" % inv.count("animals:roe_sockeye"))
	_check(Crafting.take(salted, inv) and inv.count("animals:roe_sockeye") == 4 and inv.count("animals:roach") == 0,
		"and makes up what the others lack: %d salmon with roe left" % inv.count("animals:roe_sockeye"))
	_check(Crafting.is_known(salted, {"resources:salt": true, "animals:tench": true})
		and not Crafting.is_known(salted, {"resources:salt": true}), "known once salt and some fish have been had")
	var early := Knowledge.new()
	early.from_dict({"seen": ["resources:salt"]})
	_check(early.almost().get("animals:salted_fish") == ["group/fish"], "a group never had is the thing missing: %s"
		% [early.almost().get("animals:salted_fish")])
	var q := CraftQueue.new()
	q.from_dict({"serial": 3, "jobs": [{"recipe": "animals:smoked_fish_from_cod", "left": 4.0, "n": 2,
		"took": [["animals:cod", 2, 0, 50]]}]})
	_check(q.jobs.size() == 1 and q.jobs[0].recipe == "animals:smoked_fish" and q.lost.is_empty(),
		"a job of an old recipe of a kind goes on as the group's: %s" % [q.jobs])


func _test_recipe_mistakes() -> void:
	var before := Content.BUNDLES.duplicate()
	var mod := "res://content/_rbad"
	_write_file(mod + "/mod.yaml", "id: _rbad\ntitle: Ошибки рецептов\nversion: \"1\"\napi: 1\n")
	_write_file(mod + "/data/items.yaml", "- {id: twig, title: Прут, weight: 0.1, stack: 20}\n")
	_write_file(mod + "/data/recipes.yaml", "- {id: none, title: a, makes: twig, count: 0, needs: {twig: 1}}\n"
		+ "- {id: share, title: b, makes: twig, needs: {twig: 1}, also: [{item: twig, chance: 2}]}\n"
		+ "- {id: slow, title: c, makes: twig, needs: {twig: 1}, time: -1}\n"
		+ "- {id: half, title: d, makes: twig, needs: {twig: 1.5}}\n"
		+ "- {id: bench, title: e, makes: twig, needs: {twig: 1}, at: twig}\n"
		+ "- {id: worn, title: f, makes: twig, needs: {twig: 1}, wear: 2}\n"
		+ "- {id: saw, title: g, makes: twig, needs: {twig: 1}, tools: [saw]}\n"
		+ "- {id: ghost, title: h, makes: twig, needs: {twig: 1}, also: [{item: nothing_here}]}\n")
	Content.refresh()
	var problems := Mods.activate(before + ["_rbad"])
	problems.append_array(Crafting.check())
	problems.append_array(preload("res://src/shared/content/content_graph.gd").new().errors)
	var said := "\n".join(problems)
	var missing := []
	for what in ["none.count", "share.also", "slow.time", "half.needs", "bench.at", "worn.wear", "`_rbad:saw`.tools: no item is a `saw`", "`_rbad:nothing_here`"]:
		if not what in said:
			missing.append(what)
	_check(missing.is_empty(), "the validator names the recipe and field of each mistake (not said: %s): %s" % [missing, said])
	Mods.activate(before)
	_remove(mod)
	Content.refresh()
	Mods.rescan()
	_check(Content.problems.is_empty(), "the full set loads clean again after the broken recipes")


## nothing there may load a script from src/client. Inside it the layers go one way:
## the content loads neither the world nor the rules, the world not the rules.
func _test_layers() -> void:
	var bad: Array = []
	for path: String in _scripts("res://src/shared"):
		var text := FileAccess.get_file_as_string(path)
		if text.contains("res://src/client/") or text.contains("res://src/server/"):
			bad.append(path)
	_check(bad.is_empty(), "src/shared loads nothing from src/client or src/server: %s" % [bad])
	bad = []
	for path: String in _scripts("res://src/client"):
		if path != "res://src/client/net/local_host.gd" and FileAccess.get_file_as_string(path).contains("res://src/server/"):
			bad.append(path)
	_check(bad.is_empty(), "src/client loads src/server only from net/local_host.gd (the server in the game): %s" % [bad])
	bad = []
	for layer in [["content", ["world", "game", "net"]], ["world", ["game", "net"]], ["net", ["world", "game"]]]:
		for path: String in _scripts("res://src/shared/" + layer[0]):
			for above: String in layer[1]:
				if FileAccess.get_file_as_string(path).contains("res://src/shared/%s/" % above):
					bad.append("%s loads from %s" % [path, above])
	_check(bad.is_empty(), "inside src/shared, content loads neither world, game nor net, world not game or net, net only content: %s" % [bad])
	bad = []
	for path: String in _scripts("res://src/server"):
		if FileAccess.get_file_as_string(path).contains("res://src/client/"):
			bad.append(path)
	_check(bad.is_empty(), "src/server loads nothing from src/client: %s" % [bad])
	_test_client_layers()


## The folders of src/client/ in their order (ARCH-1): a folder loads only from itself and the folders
## before it; "" is the root (main.gd, start.gd, ...). common/ holds the helpers every folder takes.
const CLIENT_LAYERS := ["common", "world", "view", "net", "game", "input", "audio", "ui", ""]


func _test_client_layers() -> void:
	const ROOT := "res://src/client/"
	var re := RegEx.create_from_string("res://src/client/([\\w/]+\\.gd)")
	var back: Array = []
	var unknown: Array = []
	for path: String in _scripts(ROOT.trim_suffix("/")):
		var from := path.trim_prefix(ROOT)
		var from_layer := CLIENT_LAYERS.find(_client_folder(from))
		if from_layer < 0:
			unknown.append(from)
			continue
		var seen := {}
		for m in re.search_all(FileAccess.get_file_as_string(path)):
			var to := m.get_string(1)
			if seen.has(to):
				continue
			seen[to] = true
			var to_layer := CLIENT_LAYERS.find(_client_folder(to))
			if to_layer > from_layer:
				back.append("%s -> %s" % [from, to])
	_check(unknown.is_empty(), "every folder of src/client has its place in CLIENT_LAYERS: %s" % [unknown])
	_check(back.is_empty(), "a src/client folder loads only from itself and folders before it %s: %s" % [CLIENT_LAYERS, back])


static func _client_folder(rel: String) -> String:
	var cut := rel.find("/")
	return "" if cut < 0 else rel.left(cut)


func _scripts(dir: String) -> Array:
	var out: Array = []
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d: String in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir.path_join(d)))
	return out


## The hot reload (ModReload): the watch over the files sees one added and one taken
## The mods beside an exported game on a computer (decision 186): found only there and
## with the core mod in them; read from there, the same records load, and the pictures,
## sounds and translations come from the plain files.
func _test_content_beside() -> void:
	var exe := ProjectSettings.globalize_path("user://beside_test")
	var dir := exe.path_join("content")
	_copy_mods("res://content", dir)
	_check(Content.find_root(exe, true) == dir, "the mods are read from content/ beside an exported game")
	_check(Content.find_root(exe, false) == Content.BUILT_IN, "but not in the editor, the browser or on a phone")
	_check(Content.find_root(ProjectSettings.globalize_path("user://"), true) == Content.BUILT_IN,
		"and not without the core mod there")
	var ids := Mat.IDS.duplicate()
	var items := Items.IDS.duplicate()
	var was: String = Content.ROOT
	Content.ROOT = dir
	var problems := Mods.rescan()
	var spec: Dictionary = AiRules.SPECIES.values().filter(func(sp: Dictionary) -> bool: return sp.get("sprite", "") != "")[0]
	var pic_path := Content.asset(spec, "sprites/creatures/%s.png" % spec.get("sprite", ""))
	var pic := Content.picture(pic_path)
	var sounds := Content.records("sounds")
	var snd: AudioStream = Content.sound(Content.sound_files(sounds[0])[0]) if not sounds.is_empty() else null
	_check(problems.is_empty() and Mat.IDS == ids and Items.IDS == items and Content.beside(),
		"the mods beside load the same as the ones built in: %s" % [problems])
	_check(pic_path.begins_with(dir) and pic != null and not pic.is_empty(), "a picture is read from its file there: %s" % pic_path)
	_check(snd != null and not sounds.is_empty(), "and a sound")
	Content.ROOT = was
	Mods.rescan()
	_check(not Content.beside(), "the built-in mods again")


## Copies the mods' own files (no imports) of `from` into `to`, emptied first.
func _copy_mods(from: String, to: String) -> void:
	if DirAccess.dir_exists_absolute(to):
		_remove_tree(to)
	DirAccess.make_dir_recursive_absolute(to)
	for f in DirAccess.get_files_at(from):
		if f.get_extension() in ["yaml", "png", "wav"]:
			DirAccess.copy_absolute(from.path_join(f), to.path_join(f))
	for d in DirAccess.get_directories_at(from):
		_copy_mods(from.path_join(d), to.path_join(d))


func _remove_tree(dir: String) -> void:
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_remove_tree(dir.path_join(d))
	DirAccess.remove_absolute(dir)


## away, and a reload in a world being played keeps its cells' materials.
func _test_hot_reload() -> void:
	var dir := "user://watch_test"
	DirAccess.make_dir_recursive_absolute(dir + "/a")
	for f in DirAccess.get_files_at(dir + "/a"):
		DirAccess.remove_absolute("%s/a/%s" % [dir, f])
	var write := func(path: String) -> void:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string("id: x\n")
		f.close()
	write.call(dir + "/a/one.yaml")
	write.call(dir + "/a/skip.txt")
	var watch := ContentWatch.new(dir)
	var found := []
	for i in 4:
		while true:
			var passes := watch.passes
			var changed := watch.step(1)
			if watch.passes > passes:
				found.append(changed)
				break
		if i == 1:
			write.call(dir + "/a/two.png")
		elif i == 2:
			DirAccess.remove_absolute(dir + "/a/two.png")
	_check(found == [false, false, true, true], "the watch over the mods' files sees a file added and one removed, a pass at a time: %s" % [found])
	write.call(dir + "/a/skip2.txt")
	var quiet := true
	for i in 20:
		quiet = quiet and not watch.step()
	_check(quiet, "and not files of other kinds")
	var timed := ContentWatch.new(dir)
	var done := timed.passes
	var ended := false
	var end := Time.get_ticks_msec() + 5000
	while timed.passes == done and Time.get_ticks_msec() < end:
		timed.step_timed(1000)
	_check(timed.passes == done + 1 and not ended, "a timed step ends a pass within a few calls and stops there")
	var ids := Mat.IDS.duplicate()
	var problems := Mods.rescan(true)
	_check(problems.is_empty() and not Mods.cells_kept and Mat.IDS == ids and Content.live,
		"a hot reload of the same data keeps the materials and reads pictures from their files: %s" % [problems])
	var spec: Dictionary = AiRules.SPECIES.values()[0]
	_check(Content.picture(Content.asset(spec, "sprites/creatures/%s.png" % spec.get("sprite", ""))) != null or spec.get("sprite", "") == "",
		"a picture is read from its file after a hot reload")
	Content.live = false
	Mods.rescan()


## The biomes of a set not played (the map of «New world»): those of bundles not loaded
## are read from their files, the loaded set and its registries stay as they were.
func _test_records_of() -> void:
	var before: Array = Mods.all()
	var without: Array = before.filter(func(b: String) -> bool: return not b.begins_with("biomes/"))
	Mods.activate(without)
	var loaded_n: int = Content.records("biomes").size()
	var gen := Content.generation
	var all_of: Array = Content.records_of("biomes", before)
	var desert: Array = all_of.filter(func(r: Dictionary) -> bool: return r.bundle == "biomes/desert")
	_check(loaded_n == 0 and all_of.size() > 10 and desert.size() == 1 and desert[0].warmth is Array
		and Content.generation == gen and Content.records("biomes").is_empty(),
		"a set's biomes are read without loading it: %d of none loaded" % all_of.size())
	Mods.activate(before)
	gen = Content.generation
	var in_order: Array = Content.loaded.duplicate()
	Mods.activate(in_order)
	_check(in_order != before and Content.generation == gen and Content.BUNDLES == in_order,
		"the set there is, asked for in the order it loaded (a new world's), is not loaded again")
	Mods.activate(before)


## The test world's plan (content/core/test_world.yaml, audit DATA-10): every id it names is
## a record of some bundle, and the test world's code names no thing of a mod but the core's.
func _test_test_world_plan() -> void:
	var known := {}
	for kind: String in ["items", "trees", "bushes", "plants", "creatures", "materials"]:
		for r: Dictionary in Content.records_of(kind, Mods.all()):
			known[r.id] = true
	var ids := []
	_ids_in(TestGround.plan(), ids)
	var unknown := ids.filter(func(id: String) -> bool: return not known.has(id))
	_check(ids.size() > 100 and unknown.is_empty(),
		"the test world's plan names %d ids, all known (unknown: %s)" % [ids.size(), unknown])
	var named := []
	var re := RegEx.create_from_string("\"([a-z0-9_]+):[a-z0-9_]+\"")
	for part: String in ["test_ground", "test_showcase", "test_manor"]:
		var text := FileAccess.get_file_as_string("res://src/shared/world/%s.gd" % part)
		for m in re.search_all(text):
			if m.get_string(1) != "core":
				named.append(m.get_string())
	_check(named.is_empty(), "the test world's code names no thing of a mod but the core's: %s" % [named])


## The demo world's plan (content/core/demo_world.yaml): every id it names is a record of
## some bundle, and its code names none (generation_test builds it and checks where each thing
## stands).
func _test_demo_world_plan() -> void:
	var known := {}
	for kind: String in ["items", "trees", "bushes", "plants", "creatures", "materials"]:
		for r: Dictionary in Content.records_of(kind, Mods.all()):
			known[r.id] = true
	var ids := []
	_ids_in(load("res://src/shared/world/demo_world.gd").plan(), ids)
	var unknown := ids.filter(func(id: String) -> bool: return not known.has(id))
	_check(ids.size() > 100 and unknown.is_empty(),
		"the demo world's plan names %d ids, all known (unknown: %s)" % [ids.size(), unknown])
	var named := []
	var re := RegEx.create_from_string("\"[a-z0-9_]+:[a-z0-9_]+\"")
	for part: String in ["demo_land", "demo_build", "demo_world"]:
		for m in re.search_all(FileAccess.get_file_as_string("res://src/shared/world/%s.gd" % part)):
			named.append(m.get_string())
	_check(named.is_empty(), "the demo world's code names no thing of a mod: %s" % [named])


## The strings `mod:name` in `v` (the plan's lists and mappings), into `out`.
func _ids_in(v: Variant, out: Array) -> void:
	if v is String and v.contains(":"):
		out.append(v)
	elif v is Array:
		for x in v:
			_ids_in(x, out)
	elif v is Dictionary:
		for x in v.values():
			_ids_in(x, out)
