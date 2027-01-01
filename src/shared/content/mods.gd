extends RefCounted
## The set of bundles the game plays with. A world remembers its bundles (WorldStore, the
## `mods` of world.json; `of_world` reads them back, with the bundles that joined it since)
## and a new one takes the set chosen on «Новый мир»; `activate`
## makes that set the one loaded and fills the registries from it again, so
## `Mat.GRASS`, `Items.BY_ID`, `AiRules.SPECIES` and the rest describe the bundles of
## the world being played. Materials are numbered in load order, so a world's cells
## keep their meaning as long as its set does. `rescan` reads everything under content/
## again (hot reload of the data; the meshes and sprites already built stay as they
## were until they are built again). A mod is a folder of bundles, see Content.

const Content := preload("res://src/shared/content/content.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Items := preload("res://src/shared/content/items.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const Bushes := preload("res://src/shared/content/bushes.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const Starts := preload("res://src/shared/content/starts.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Eras := preload("res://src/shared/content/eras.gd")
const Illnesses := preload("res://src/shared/content/illnesses.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")
const Blueprints := preload("res://src/shared/content/blueprints.gd")
const Cards := preload("res://src/shared/content/cards.gd")
const Camps := preload("res://src/shared/content/camps.gd")
const Natures := preload("res://src/shared/content/natures.gd")
const Dishes := preload("res://src/shared/content/dishes.gd")
const Skills := preload("res://src/shared/content/skills.gd")
const Terrain := preload("res://src/shared/content/terrain.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Journal := preload("res://src/shared/log/journal.gd")
const TableLock := preload("res://src/shared/content/table_lock.gd")

## Mods of older saves and settings that live on as bundles of another mod (the old sounds
## mod held the notes too).
const RENAMED := {"birds": ["animals/sparrow"], "sounds": ["sounds/nature", "sounds/player", "sounds/ui", "music"]}
## Mods split out of the base game: a world saved before the `content` mark of its
## world.json reached the number had their things in the base game, so it gets the mod.
const SPLITS := [[2, "plants"], [3, "tools"], [4, "sounds"], [4, "music"], [5, "materials"], [7, "resources"],
	[7, "materials"], [8, "biomes"]]
## The kinds of records a bundle may hold to join a world saved without it (`additive`):
## things to make and their sounds, nothing that changes the land or the numbers of its cells; `creatures` too
## when its bundle.yaml says it `joins`.
const ADDITIVE := ["items", "recipes", "eras", "starts", "sounds", "music", "skills", "guide", "melodies", "illnesses", "blueprints", "phenomena", "cards", "camps", "natures", "pot_kinds"]
## The bundles that may join a world (`additive`) there were before world.json kept the
## bundles a world knew (`known`): a world saved before knew them all, the torch only
## from `content` 9 on.
const OLD_ADDITIVE := ["materials/charcoal", "materials/cord", "music", "resources/fiber", "resources/wood",
	"sounds/nature", "sounds/player", "sounds/ui", "tools/axe", "tools/chest", "tools/forge", "tools/kiln",
	"tools/pickaxe", "tools/scythe", "tools/shovel", "tools/sword", "tools/torch", "tools/workbench"]


## Every mod found under `content/`, core first (see Content.available).
static func available() -> Array:
	return Content.available()


## The bundles of mod `mod` (the mod itself when it has no bundle folders).
static func bundles(mod: String) -> Array:
	return Content.bundles_of(mod)


## Every bundle of every mod.
static func all() -> Array:
	return Content.all_bundles()


static func mod_of(bundle: String) -> String:
	return Content.mod_of(bundle)


## The load of Content (Content.generation) the registries were last refreshed from;
## activate refreshes them again after a Content.refresh of its own. Each fills itself as it is
## compiled, all of them before this script: at the start of the game that load is the one there is.
static var _built := Content.generation if is_same(Mat.RECORDS, Content.records("materials")) else -1


## Loads `bundles` (and nothing else) and refreshes the registries; returns a copy of the problems
## found. Does nothing when `bundles` is the set already loaded: the one asked for last, or what came
## of it with nothing left out (every bundle there is, in the order they loaded: a new world's set).
static func activate(bundles: Array) -> PackedStringArray:
	var here := bundles == Content.BUNDLES or (bundles == Content.loaded and Content.dropped.is_empty())
	if here and _built == Content.generation and Content.records("materials").size() > 0:
		Content.BUNDLES = bundles.duplicate()
		return _problems()
	Content.BUNDLES = bundles.duplicate()
	Content.load_all()
	if not Content.unmade.is_empty():
		Journal.info("mods", "%d recipes left out, this world lacks what they need: %s" % [Content.unmade.size(), ", ".join(Content.unmade.keys())])
	_refresh_registries()
	return _problems()


## Reads everything under content/ again and refreshes the registries; returns a copy of the
## problems found (a copy: the loader makes a new list with every set, and a method called on
## the list a static func returns crashes the engine). Not `reload`: Script.reload shadows it.
## `live`: a hot reload in a world being played (ModReload, the server's `reload`): its
## pictures and sounds are read from their files from now on (Content.live), and when the
## materials of the cells are not the ones they were (another id, or another order) the
## registry of materials keeps the old ones, so the cells made keep their meaning
## (`cells_kept`); a new world takes the new ones.
static func rescan(live := false) -> PackedStringArray:
	Content.refresh()
	if live:
		Content.live = true
	var ids: Array = []
	for r: Dictionary in Content.records("materials"):
		ids.append(r.id)
	cells_kept = live and Mat.IDS.size() > 0 and ids != Array(Mat.IDS)
	_refresh_registries(cells_kept)
	return _problems()


## The loader's problems, and what makes the materials unfit for the cells (Mat.engine_problems).
static func _problems() -> PackedStringArray:
	var out := Content.problems.duplicate()
	out.append_array(Mat.engine_problems())
	return out


## The last `rescan(true)` found the materials of the cells changed and kept the old ones.
static var cells_kept := false


## Every registry of the content (their `refresh` fills them from the records loaded), in
## the order they are filled: materials first, the others name their cells. A new registry
## is added here only: activate, rescan and the validator (check_registries) go by it.
const REGISTRIES := [Mat, Items, Trees, Bushes, Biomes, Plants, AiRules, Crafting, Starts, Tools, Eras, Skills, Terrain, Illnesses,
	Blueprints, Phenomena, Cards, Camps, Natures, Dishes]
## The registries that have no `check` of their records.
const UNCHECKED := [Tools, Skills]


## The problems every registry finds in its records (their `check`), in one list for the
## validator and the tests.
static func check_registries() -> PackedStringArray:
	var out := PackedStringArray()
	for r: Script in REGISTRIES:
		if not r in UNCHECKED:
			out.append_array(r.check())
	return out


static func _refresh_registries(keep_cells := false) -> void:
	_built = Content.generation
	# No worker thread reads the tables while they are replaced (TableLock).
	TableLock.begin_change()
	for r: Script in REGISTRIES:
		if r != Mat or not keep_cells:
			r.refresh()
	TableLock.end_change()


## Makes `bundles` the set the next `rescan` (or `activate`) loads, without loading it: the
## server and the client that take another set read the files again first (Content.refresh,
## a mod put or fetched). The one place outside `activate` that sets Content.BUNDLES.
static func choose(bundles: Array) -> void:
	Content.BUNDLES = bundles.duplicate()


## `bundle` with everything it cannot do without, in load order, out of `all` (every
## bundle unless given); see Content.closure.
static func closure(bundle: String, all: Array = []) -> Array:
	return Content.closure(bundle, all)


## Which of `on` load and which are left out and why; `owned` are the bundles of a saved
## world, which a recipe alone does not leave out (see Content.resolve).
static func resolve(on: Array, owned: Array = []) -> Dictionary:
	return Content.resolve(on, owned)


## What goes out of the set `on` with each bundle of it: bundle -> {bundle: true}, itself too (see Content.leaving).
static func leaving(on: Array) -> Dictionary:
	return Content.leaving(on)


## Why `bundle` is left out of a set, out of `dropped` of `resolve`: what it needs, then
## what that one needs in turn while it is left out too, to the one not in the set at all
## (switched off, or not there): ["materials/cord", "resources/fiber"]. Empty when it is in.
static func why(bundle: String, dropped: Dictionary) -> Array:
	var out := []
	var b := bundle
	while dropped.has(b) and not dropped[b] in out and dropped[b] != bundle:
		b = dropped[b]
		out.append(b)
	return out


## Whether `bundle` only adds things to make (its records and patches all of ADDITIVE
## kinds): no cells, trees, bushes, plants (but a diver's on the bed, `dive`) or biomes, and no creatures but in one that
## `joins`, so it may join a world saved without it and the land stays the same.
static func additive(bundle: String) -> bool:
	var u: Dictionary = Content.universe().get(bundle, {})
	if u.is_empty():
		return false
	var joins: Variant = u.info.get("joins", false)
	for kind: String in u.records:
		if kind == "plants" and u.records[kind].all(func(r: Dictionary) -> bool: return r.get("dive", false) is bool and r.get("dive", false)):
			# What lies on the bed under the water for a diver changes nothing of the land.
			continue
		if not (kind in ADDITIVE or (kind == "creatures" and joins is bool and joins)) and not u.records[kind].is_empty():
			return false
	return true


## The bundles of a world saved with world.json `meta`, in the order of `all` (decision
## 4А, docs/specifications/BUNDLE_SYSTEM.md, section 14): the mods and bundles it lists (a
## mod stands for all its bundles, see expand; one from before mods were kept had every
## mod), a mod split out of the base game since (SPLITS), and a bundle new to it that only
## adds things to make (`additive`), when the world has a bundle of its mod and what the
## new one needs. A bundle the world knew (`known`, every bundle there was when it was
## saved; OLD_ADDITIVE before it kept them) and left out stays out; one with cells or trees
## never joins, so the land and the numbers of its cells stay, nor one with creatures that
## does not say it `joins`.
static func of_world(meta: Dictionary) -> Array:
	var content := int(meta.get("content", 1))
	var mods: Array = Array(meta.get("mods", available())).filter(func(m) -> bool: return m is String)
	for split: Array in SPLITS:
		if content < split[0] and not split[1] in mods and split[1] in available():
			mods.insert(1, split[1])
	var bundles := expand(mods)
	var listed: Variant = meta.get("known")
	var known: Array = expand(listed) if listed is Array \
		else OLD_ADDITIVE.filter(func(b: String) -> bool: return content >= 9 or b != "tools/torch")
	var theirs := {}
	for b: String in bundles:
		theirs[mod_of(b)] = true
	var new := all().filter(func(b: String) -> bool:
		return theirs.has(mod_of(b)) and not b in bundles and not b in known and additive(b))
	if new.is_empty():
		return bundles
	var kept: Array = resolve(bundles + new, bundles).order
	return expand(bundles + new.filter(func(b: String) -> bool: return b in kept))


## The mods and bundles world.json `meta` lists that are not here: no folder under
## content/ (or the own mods') of that name, nor a mod renamed. A world with one is not
## opened (audit DATA-3, the owner's pick): its cells, trees and creatures of the bundle
## would be lost at the first save, so the game names them and leaves the save alone.
## Each once, in the order listed.
static func missing(meta: Dictionary) -> Array:
	var listed: Variant = meta.get("mods")
	if not listed is Array:
		return []
	var every := all()
	var mods := available()
	var out := []
	for name in listed:
		if name is String and not name in every and not name in mods and not RENAMED.has(name) and not name in out:
			out.append(name)
	return out


## Bundles out of a list of mods and bundles (a saved world's or the settings'): a mod
## stands for all its bundles, a renamed mod for what it became, the unknown are left
## out; in load order, each once.
static func expand(list: Array) -> Array:
	var every := all()
	var want := {}
	for name in list:
		if not name is String:
			continue
		if name in every:
			want[name] = true
		elif RENAMED.has(name):
			for b in RENAMED[name]:
				want[b] = true
		else:
			for b in every:
				if mod_of(b) == name:
					want[b] = true
	return every.filter(func(b: String) -> bool: return want.has(b))


## The title of mod `mod` from its mod.yaml.
static func mod_title(mod: String) -> String:
	return str(Content.info(mod).get("title", mod))


## The title of `bundle` from its bundle.yaml (or its mod's).
static func title(bundle: String) -> String:
	return str(Content.bundle_info(bundle).get("title", bundle))


## The mods of `bundles` for the player: the title of each mod besides core, with
## «(N из M)» when only some of its bundles are in; «только основа» when none.
static func summary(bundles: Array) -> String:
	var parts: PackedStringArray = []
	for mod in available():
		if mod == "core":
			continue
		var mine := Content.bundles_of(mod)
		var on := mine.filter(func(b: String) -> bool: return b in bundles).size()
		if on == 0:
			continue
		parts.append(mod_title(mod) if on == mine.size() else Lang.line("[of]", [mod_title(mod), on, mine.size()]))
	if parts.is_empty():
		return "[core_only]"
	# Each part a phrase of its own, so a list of lines (Lang.line) is a line too.
	var out: String = parts[0]
	for i in range(1, parts.size()):
		out = Lang.line("%s, %s", [out, parts[i]])
	return out
