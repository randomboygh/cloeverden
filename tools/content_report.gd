extends SceneTree
## Writes the reports docs/ keeps of the content, from the data of every mod as the game
## loads it (docs/specifications/BUNDLE_SYSTEM.md, section 13), and checks they are fresh:
##     godot --headless --path . --script res://tools/content_report.gd             writes them
##     godot --headless --path . --script res://tools/content_report.gd -- --check  fails when one is stale
## docs/generated/content-index.md is the register of every record: its kind, category,
## description, the bundle that has it and what replaced or patched it, the era of an item
## and a recipe, how many records it names and how many name it (by the reference fields
## and their links, see ContentLinks.RELATIONS), and what the checks say of it.
## docs/generated/content-graph.md is the content graph (ContentGraph): the start, the items
## by depth, where each comes from and where it goes, the shared resources, what the hands
## and each tool get out of the world, the stations, the chain of each thing made, the map
## of the eras with the branches of progress and a diagram of the recipes.
## docs/generated/content-recipes.md is the register of recipes: by kind of work, what
## each makes and gives besides, uses up, its station, tools, time, depth, era
## and the other recipes of its thing. docs/generated/content-checks.md is what the checks
## found, each check with what it means and how to fix what it finds. CI runs --check;
## run it without arguments after changing the data.

const Content := preload("res://src/shared/content/content.gd")
const ContentNames := preload("res://src/shared/content/content_names.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const Items := preload("res://src/shared/content/items.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Skills := preload("res://src/shared/content/skills.gd")
const Starts := preload("res://src/shared/content/starts.gd")
const Eras := preload("res://src/shared/content/eras.gd")
const ContentGraph := preload("res://src/shared/content/content_graph.gd")
const Lang := preload("res://src/shared/content/lang.gd")

const INDEX := "res://docs/generated/content-index.md"
const GRAPH := "res://docs/generated/content-graph.md"
const RECIPES := "res://docs/generated/content-recipes.md"
const CHECKS := "res://docs/generated/content-checks.md"
## The kinds by their names in the register, in its order; a kind not here comes after
## them under its own name.
const KINDS := {"items": "Items", "recipes": "Recipes", "materials": "Cell materials", "trees": "Trees",
	"bushes": "Bushes", "plants": "Plants", "creatures": "Creatures", "biomes": "Biomes", "starts": "Start", "eras": "Eras",
	"sounds": "Sounds", "guide": "Knowledge book articles", "music": "Music themes", "melodies": "Melodies",
	"cards": "Collectible cards", "camps": "A traveller's camps",
	"natures": "Natures of the tame animals", "pot_kinds": "Kinds of products for a pot"}
## How the ways of the graph are said (ContentGraph.ways: the `via` of each).
const VIA := {"world": "world", "start": "start", "special": "special source", "recipe": "recipe", "also": "by-product", "craft": "make",
	"spawns": "grows in biome", "lives": "lives in biome", "is": "is", "place": "place", "plant": "plant",
	"sow": "sow", "dig": "dig", "mow": "mow", "fell": "fell", "gather": "gather", "dig_out": "dig out", "burn": "left by fire"}
## The kinds of work of recipes (`process`), in the order of the register of recipes.
const PROCESS := {"craft": "Crafting", "refine": "Refining", "smelt": "Smelting and firing", "cook": "Cooking"}
## The checks of the graph (ContentGraph.CHECKS): name, what they find, how to fix it.
const CHECK_TEXT := {
	"no_source": ["No source", "no recipe makes the item, the world does not give it and the start has none",
		"a recipe or a source in the world (a cell's `item`, a tree's or bush's `log`, `seed`, `fruit`, a plant's `gives`); what a quest or trade gives is marked `source: special`"],
	"never_had": ["Out of reach", "there are ways to the item, but each needs something out of reach",
		"by the reason in the message: give what is missing earlier, another station or tool, one more way"],
	"no_tool_item": ["No tool", "a recipe needs a tool class no item belongs to",
		"an item of that class or another class in the recipe"],
	"never_made": ["Recipe never made", "a material, station or tool of the recipe is out of reach",
		"by the reason in the message, as for «Out of reach»"],
	"never_grows": ["Never grows", "a plant, bush or tree grows in no biome, and nothing plants or sows it",
		"put it in a biome (`trees`, `bushes`) or give an item that plants or sows it, and a way to that item"],
	"no_food": ["No food", "nothing an animal eats (`likes`) grows in the world",
		"give the plant a place in the world or fix `likes`"],
	"unbuildable": ["Blueprint never finished", "a ready blueprint asks for a block or a thing no one can make or find (what only a special source gives counts as such): its ghost stays a ghost",
		"another block or thing in the blueprint, or a recipe or a source in the world for what it asks for"],
	"cycle": ["Closed circle", "each thing of the circle needs the next, and the circle cannot be entered from outside",
		"a way to one thing of the circle without the others: another recipe, a source in the world, a tool earlier"],
	"early_era": ["Era before its way", "the item's `era` is earlier than the one it can be had in: a recipe needs a thing of a later era, or only a tool of a later era gets it",
		"raise the item's `era`, give it an earlier way or fix the era of what it needs"],
	"dead_end": ["Dead end", "the thing can be had, but no recipe uses it up, nothing is mended with it, and it is for nothing itself: no tool, station, block, seed, food, cure, fuel or light",
		"a recipe that uses it up, or a use; or take it out of its source"],
	"station": ["Station of one recipe", "the station makes one recipe or none",
		"more recipes at the station, or move the recipe to another"],
	"twins": ["Twins", "the things are alike in all they do and in what needs them",
		"tell their properties or uses apart, or keep one"],
	"loop": ["Profitable circle", "a circle of recipes gives back more of a thing than it took (the other materials of its recipes not counted): an endless source",
		"even out the amounts in the circle's recipes"],
	"never_appears": ["Material never appears", "the generator lays it for no role, and no item places it",
		"a role in a biome or an item with `place`"],
	"long_chain": ["Long chain", "the thing is farther from the start than its era expects (the era's `depth`): a long chain for an early step",
		"a shorter chain, a later `era` for the thing or a larger `depth` for the era"],
	"early_station": ["Station before its recipes", "the station can be made at its skill level, and none of the recipes at it is open then: whoever builds it can do nothing there",
		"the station's `skill` and `level` as those of its first recipe, or that recipe open earlier"],
	"early_recipe": ["Recipe before its station", "the recipe opens at a lower level of the same skill than the station it is made at",
		"the recipe's `level` no lower than its station's, or another station"],
}

## The graph of the full set, and the problems of the loader and the registries in it.
var graph: ContentGraph
var loader_errors: PackedStringArray = []
## The names against the rules (ContentNames).
var names_said: PackedStringArray = []


func _init() -> void:
	# What the validator sees: the full set, a soft reference to nothing a problem too.
	Content.strict = true
	Mods.rescan()
	graph = ContentGraph.new()
	names_said = ContentNames.warnings()
	loader_errors = Content.problems + Crafting.check() + Starts.check() + Eras.check()
	var wanted := {INDEX: _index(), GRAPH: _graph(), RECIPES: _recipes(), CHECKS: _checks()}
	for path: String in wanted:
		wanted[path] = _english(wanted[path])
	Content.strict = false
	var stale := []
	var check := "--check" in OS.get_cmdline_user_args()
	for path: String in wanted:
		if check:
			if FileAccess.get_file_as_string(path) != wanted[path]:
				stale.append(path)
			continue
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(wanted[path])
		f.close()
		print("wrote " + path.trim_prefix("res://"))
	for path: String in stale:
		printerr("%s is stale: run godot --headless --path . --script res://tools/content_report.gd" % path.trim_prefix("res://"))
	if check and stale.is_empty():
		print("content reports OK")
	quit(1 if not stale.is_empty() else 0)


## The register of records (result 2 of the spec): the mods and their bundles, then a
## table per kind.
func _index() -> String:
	var out := ["# Register of records", "",
		"Written by `tools/content_report.gd` from the data of every mod as the game loads it; do not edit by hand.",
		"After changing the data: `godot --headless --path . --script res://tools/content_report.gd`; CI checks that",
		"the register is fresh. The rules of the system: [BUNDLE_SYSTEM.md](../specifications/BUNDLE_SYSTEM.md).", "",
		"Category: for items the one the game works out (for a recipe, its item's), for the rest their role or kind.",
		"Bundle: where the record is defined; «→» who replaced it (`replaces`), «patches» who changed it.",
		"Era: for items and recipes the one the graph works out (the map of the eras is in [content-graph.md](content-graph.md)).",
		"Links: how many records this one names and how many name it (the reference fields with a link type `rel`).",
		"Check: what the loader's and the graph's checks say of the record: «ok», errors or warnings. The graph:",
		"[content-graph.md](content-graph.md), what the checks found: [content-checks.md](content-checks.md).", "",
		"## Mods and bundles", ""]
	for mod: String in Content.available():
		var bundles := Content.bundles_of(mod)
		var line := "- `%s` %s" % [mod, Mods.mod_title(mod)]
		if bundles != [mod]:
			var parts := []
			for b: String in bundles:
				parts.append("`%s` %s" % [b, Mods.title(b)])
			line += ": " + ", ".join(parts)
		out.append(line)
	var links := _links()
	var kinds := KINDS.keys().filter(func(k: String) -> bool: return Content.SCHEMAS.has(k))
	for kind: String in Content.SCHEMAS:
		if not kind in kinds:
			kinds.append(kind)
	for kind: String in kinds:
		var recs := Content.records(kind)
		var dated: bool = kind in ["items", "recipes"]
		out += ["", "## %s (`%s`, %d)" % [KINDS.get(kind, kind), kind, recs.size()], "",
			"| Id | Title | Category | Description | Bundle |%s Links out / in | Check |" % (" Era |" if dated else ""),
			"|---|---|---|---|---|%s---|---|" % ("---|" if dated else "")]
		for r: Dictionary in recs:
			var key := "%s/%s" % [kind, r.id]
			var l: Array = links.get(key, [0, 0])
			out.append("| `%s` | %s | %s | %s | %s |%s %d / %d | %s |" % [r.id, _cell(r.title), _cell(_category(kind, r)),
				_cell(r.description), _origin(kind, r.id), " %s |" % _era(key) if dated else "", l[0], l[1], _status(kind, r.id)])
	return "\n".join(out) + "\n"


## "kind/id" -> [how many records it names, how many name it], by every reference field
## (Content.refs, the entries of a field too).
func _links() -> Dictionary:
	var out := {}
	for kind: String in Content.SCHEMAS:
		for ref: Array in Content.refs(kind):
			for r: Dictionary in Content.records(kind):
				for id: String in Content.named(r, ref[0]):
					var from := "%s/%s" % [kind, r.id]
					var to := "%s/%s" % [Content.target(ref[1]), id]
					out[from] = [out.get(from, [0, 0])[0] + 1, out.get(from, [0, 0])[1]]
					out[to] = [out.get(to, [0, 0])[0], out.get(to, [0, 0])[1] + 1]
	return out


func _category(kind: String, r: Dictionary) -> String:
	match kind:
		"items":
			return Items.CATEGORIES[Items.category(r.id)]
		"recipes":
			return Items.CATEGORIES[Items.category(r.makes)]
		"materials":
			return r.role if r.role != "none" else ""
		"plants":
			return r.kind
		"biomes":
			return r.where
		"trees":
			return r.leaves
		"eras":
			return "order %d" % r.order
	return ""


func _origin(kind: String, id: String) -> String:
	var o := Content.origin(kind, id)
	var text := "`%s`" % o.bundle
	for b: String in o.replaced:
		text += " → `%s`" % b
	if not o.patched.is_empty():
		text += "; patches: " + ", ".join(o.patched.map(func(b: String) -> String: return "`%s`" % b))
	return text


## What the checks say of record `id` of `kind`: "ok", or how many errors and warnings
## name it (the loader's by the id in their text, the graph's by the records they are about).
func _status(kind: String, id: String) -> String:
	var said := func(lines: PackedStringArray) -> int:
		return Array(lines).filter(func(p: String) -> bool:
			return ("`%s`" % id) in p or (" %s." % id) in p or (" %s:" % id) in p).size()
	var errors: int = said.call(loader_errors)
	var warnings: int = said.call(names_said)
	for f: Dictionary in graph.findings:
		if f.keys.has("%s/%s" % [kind, id]):
			if ContentGraph.CHECKS[f.check]:
				errors += 1
			else:
				warnings += 1
	var parts := []
	if errors > 0:
		parts.append("errors: %d" % errors)
	if warnings > 0:
		parts.append("warnings: %d" % warnings)
	return "ok" if parts.is_empty() else ", ".join(parts)


## Text for a table cell: one line, no column bar.
func _cell(text: String) -> String:
	return " ".join(text.split("\n")).replace("|", "\\|")


# --- The content graph --------------------------------------------------------------------

## The content graph (results 4–8 of the spec, section 13 of BUNDLE_SYSTEM.md).
func _graph() -> String:
	var out := ["# Content graph", "",
		"Written by `tools/content_report.gd` from the data of every mod by the graph `src/shared/content/content_graph.gd`;",
		"do not edit by hand, CI checks that the graph is fresh. The rules: section 11 of",
		"[BUNDLE_SYSTEM.md](../specifications/BUNDLE_SYSTEM.md), what the checks found: [content-checks.md](content-checks.md),",
		"every record: [content-index.md](content-index.md).", "",
		"The graph goes from the start by the rules of the hands (`Tools`, the same as in the game): the world gives biomes,",
		"cells, plants, trees and bushes; an action on them with a tool already had gives things; recipes make new ones of",
		"them at the stations set down; what is set down, planted and sown gives its own, until nothing new is added.",
		"Depth: how many steps of making stand between a thing and the start: what the world and the start give to bare",
		"hands is 0, what a tool gets has the depth of the earliest tool that can, a thing made is 1 more than the deepest",
		"of the materials, station and tools of its recipe."]
	out += _start()
	out += _depths()
	out += _items()
	out += _shared()
	out += _harvest()
	out += _stations()
	out += _chains()
	out += _era_map()
	out += _diagram()
	return "\n".join(out) + "\n"


func _start() -> Array:
	var s := Starts.START
	var bag := []
	for id: String in s.bag:
		bag.append("%s ×%d" % [_title("items/" + id), s.bag[id]])
	var out := ["", "## Start", "", "A new world starts by record `%s` «%s»." % [s.id, s.title], "",
		"- Bag: %s." % (", ".join(bag) if not bag.is_empty() else "empty")]
	for e: Dictionary in s.camp:
		out.append("- By the spawn: %s, %s." % [_title("items/" + e.item), _offset(e.at)])
	return out


## Where a thing of the camp stands from the spawn: "4 cells west and 4 south".
static func _offset(at: Array) -> String:
	var parts := []
	if at[0] != 0:
		parts.append("%s %s" % [_cells(absi(at[0]), true), "east" if at[0] > 0 else "west"])
	if at[1] != 0:
		parts.append("%s %s" % [_cells(absi(at[1]), parts.is_empty()), "south" if at[1] > 0 else "north"])
	return " and ".join(parts) if not parts.is_empty() else "on it"


## `n` cells: "1 cell", "3 cells"; the number alone without `noun`.
static func _cells(n: int, noun: bool) -> String:
	if not noun:
		return str(n)
	return "%d %s" % [n, "cell" if n == 1 else "cells"]


## The items by depth, the branches of progress side by side (result 8, until the eras).
func _depths() -> Array:
	var by := {}
	for id: String in Items.IDS:
		var d: int = graph.reached.get("items/" + id, -1)
		if not by.has(d):
			by[d] = []
		by[d].append(_title("items/" + id))
	var depths := by.keys()
	depths.sort()
	if depths.has(-1):
		depths.erase(-1)
		depths.append(-1)
	var out := ["", "## Items by depth", "", "| Depth | Items |", "|---|---|"]
	for d: int in depths:
		out.append("| %s | %s |" % [str(d) if d >= 0 else "out of reach", ", ".join(by[d])])
	return out


## Where each item comes from and where it goes (result 4).
func _items() -> Array:
	var out := ["", "## Where from and where to", "",
		"Where from: every way to the item, first the one that gives it its depth. Where to: the recipes that use it up,",
		"the recipes made at it as a station, what is mended with it, and what it is for itself.", "",
		"| Item | Depth | Where from | Where to |", "|---|---|---|---|"]
	for id: String in Items.IDS:
		var key := "items/" + id
		out.append("| %s | %s | %s | %s |" % [_named(key), _depth(key), _from(key), _to(id)])
	return out


## The ways to `key` by how they go ("fell: Oak, Pine; recipe: Planks"), the one of its
## depth first.
func _from(key: String) -> String:
	var ways: Array = graph.sources.get(key, []).duplicate()
	if graph.how.has(key):
		ways.erase(graph.how[key])
		ways.push_front(graph.how[key])
	var by := {}
	for w: Dictionary in ways:
		var via: String = VIA.get(w.via, w.via)
		if not by.has(via):
			by[via] = []
		if w.from != "" and w.via != "start" and not _title(w.from) in by[via]:
			by[via].append(_title(w.from))
	var parts := []
	for via: String in by:
		parts.append(via + (": " + ", ".join(by[via]) if not by[via].is_empty() else ""))
	return "; ".join(parts) if not parts.is_empty() else "—"


## Where item `id` goes: the recipes that use it up, those made at it, what is mended with
## it, and what it is for itself.
func _to(id: String) -> String:
	var item := Items.get_item(id)
	var by := {}
	for u: Array in graph.uses.get("items/" + id, []):
		var what: String = {"consumes": "into recipes", "requires": "kept in the bag by recipes", "requires_station": "station of recipes",
			"repaired_with": "mends"}.get(u[0], u[0])
		if not by.has(what):
			by[what] = []
		by[what].append(_title(u[1]))
	var parts := []
	for what: String in by:
		parts.append("%s: %s" % [what, ", ".join(by[what])])
	if item.tool != "none":
		parts.append("tool: %s" % Items.tool_title(item.tool))
	if item.storage > 0:
		parts.append("stores things: %d slots" % item.storage)
	elif item.prop != "none" and not by.has("station of recipes"):
		parts.append("station")
	parts += _flags(item)
	for f: String in ["place", "plant", "sow", "crop"]:
		if item[f] != "":
			var of := {"place": "materials", "plant": "bushes", "sow": "materials", "crop": "plants"}[f] as String
			parts.append("%s: %s" % [{"place": "block", "plant": "plants", "sow": "sows", "crop": "grows"}[f], _title("%s/%s" % [of, item[f]])])
	for f: String in ["food", "heal", "fuel", "light"]:
		var v: Variant = item[f]
		if v is bool and v or (v is float or v is int) and v > 0:
			parts.append({"food": "food", "heal": "cures", "fuel": "fuel", "light": "light"}[f])
	return "; ".join(parts) if not parts.is_empty() else "—"


## The items two recipes or more use up, and what stands on each (result 6): what is made
## of it, then of that, along the ways of the depths, stations and tools too.
func _shared() -> Array:
	var on := {}
	for key: String in graph.reached:
		for b: String in graph.basis(key):
			if not on.has(b):
				on[b] = []
			on[b].append(key)
	var out := ["", "## Shared resources", "",
		"Items that two recipes or more use up. Stands on it: everything made of it directly or further along the",
		"chains (by the ways that give the depths), through stations and tools too.", "",
		"| Resource | Used up by recipes | Stands on it |", "|---|---|---|"]
	for id: String in Items.IDS:
		var key := "items/" + id
		var users := Array(graph.uses.get(key, [])).filter(func(u: Array) -> bool: return u[0] == "consumes")
		if users.size() < 2:
			continue
		var held := _closure(key, on).filter(func(k: String) -> bool: return k.begins_with("items/") and k != key)
		out.append("| %s | %s | %s |" % [_named(key), ", ".join(users.map(func(u: Array) -> String: return _title(u[1]))),
			", ".join(held.map(_title)) if not held.is_empty() else "—"])
	return out


## What the hands and the tools get out of the world (result 7): for the cells, trees,
## bushes and plants, each action, what it gives and what does it, by the rules of the
## hands; things alike in all that share a line.
func _harvest() -> Array:
	var rows := {}
	for w: Dictionary in graph.ways:
		if w.act == "" or w.from == "":
			continue
		var k: String = w.from + " " + w.act
		if not rows.has(k):
			rows[k] = {"from": w.from, "act": w.act, "gives": [], "way": w}
		if not _title(w.to) in rows[k].gives:
			rows[k].gives.append(_title(w.to))
	var keys := rows.keys()
	keys.sort_custom(func(a: String, b: String) -> bool:
		var ta := _title(rows[a].from)
		var tb := _title(rows[b].from)
		return ta < tb if ta != tb else a < b)
	var lines := {}
	for k: String in keys:
		var r: Dictionary = rows[k]
		var by := ["hands"] if graph.by_hand(r.way) else []
		by += graph.able(r.way).map(func(id: String) -> String: return _title("items/" + id))
		var line := [r.from.get_slice("/", 0), VIA.get(r.act, r.act), ", ".join(r.gives), ", ".join(by) if not by.is_empty() else "nothing"]
		if not lines.has(line):
			lines[line] = []
		lines[line].append(_title(r.from))
	var out := ["", "## Tools and harvest", "",
		"What the world gives by each action and what does it: the hands or a tool item (by the rules of `Tools`, the",
		"same as in the game). What is the same for several records is one line."]
	for kind: String in ["materials", "trees", "bushes", "plants"]:
		out += ["", "### %s" % {"materials": "Cells", "trees": "Trees", "bushes": "Bushes", "plants": "Plants"}[kind], "",
			"| What | Action | Gives | By |", "|---|---|---|---|"]
		for line: Array in lines:
			if line[0] == kind:
				out.append("| %s | %s | %s | %s |" % [", ".join(lines[line]), line[1], line[2], line[3]])
	return out


## The stations, the recipes made at each and what else each does, the hands' first.
func _stations() -> Array:
	var out := ["", "## Stations", "", "| Station | Class | Depth | Recipes | Also |", "|---|---|---|---|---|"]
	var of := func(at: String) -> String:
		return ", ".join(Array(Crafting.RECIPES).filter(func(r: Dictionary) -> bool: return r.at == at)
			.map(func(r: Dictionary) -> String: return _title("recipes/" + r.id)))
	out.append("| Hands, no station | — | 0 | %s | — |" % of.call(""))
	for id: String in Items.IDS:
		if Items.is_station(id):
			var item := Items.get_item(id)
			var made: String = of.call(id)
			var more := _flags(item)
			out.append("| %s | `%s` | %s | %s | %s |" % [_named("items/" + id), item.prop, _depth("placed/" + id),
				made if made != "" else "—", "; ".join(more) if not more.is_empty() else "—"])
	return out


## What the flags of a thing set down make it do besides (Placed): it burns, tools are
## mended at it, it stands in for other stations, it is set down with a tool.
func _flags(item: Dictionary) -> Array:
	var out := []
	if item.fire.here:
		out.append("burns: put out and lit with fuel")
	if item.repairs:
		out.append("tools are mended here")
	if not item.serves.is_empty():
		out.append("stands in for: " + ", ".join(item.serves.map(func(id: String) -> String: return _title("items/" + id))))
	if item.place_tool != "none":
		out.append("set down with in the bag: %s" % Items.tool_title(item.place_tool))
	return out


## The chain of each thing made (result 5): what it comes of, down to what the world gives,
## along the ways of the depths.
func _chains() -> Array:
	var back := {}
	for key: String in graph.reached:
		back[key] = graph.basis(key)
	var made := Array(Items.IDS).filter(func(id: String) -> bool:
		return graph.how.get("items/" + id, {}).get("via", "") in ["recipe", "also"])
	made.sort_custom(func(a: String, b: String) -> bool:
		var da: int = graph.reached["items/" + a]
		var db: int = graph.reached["items/" + b]
		return da < db if da != db else a < b)
	var out := ["", "## Chains", "",
		"What each thing made comes of, by the ways that give it its depth: raw, what the world and the start give;",
		"intermediate, things made on the way; stations and tools, those this way cannot do without.", "",
		"| Thing made | Depth | Raw | Intermediate | Stations | Tools |", "|---|---|---|---|---|---|"]
	for id: String in made:
		var parts := [[], [], [], []]
		for k: String in _closure("items/" + id, back):
			if not k.begins_with("items/") or k == "items/" + id:
				continue
			var item := Items.get_item(k.substr(6))
			var i := 3 if item.tool != "none" else 2 if item.prop != "none" else 1 if graph.how[k].via in ["recipe", "also"] else 0
			parts[i].append(_title(k))
		var cells := parts.map(func(p: Array) -> String: return ", ".join(p) if not p.is_empty() else "—")
		out.append("| %s | %s | %s | %s | %s | %s |" % ([_named("items/" + id), _depth("items/" + id)] + cells))
	return out


## The recipes as a mermaid diagram: an arrow from each material to what is made of it and
## its by-products, a dotted one from the station, the tools and what is kept; what no
## recipe makes is rounded, stations are framed, a tool of a kind is a hexagon.
func _diagram() -> Array:
	var out := ["", "## Diagram of the recipes", "",
		"A solid arrow: a material of a recipe (to the thing made and the by-products); dotted: what is not used up, a",
		"station, a tool, a thing kept in the bag. Rounded: what no recipe makes (the world or the start gives it);",
		"framed: stations; a hexagon: a tool of any kind.", "", "```mermaid", "flowchart LR"]
	var nodes := {}
	var node := func(key: String) -> String:
		if not nodes.has(key):
			nodes[key] = "n%d" % nodes.size()
			var title := _title(key).replace("\"", "#quot;")
			var item := Items.get_item(key.substr(6)) if key.begins_with("items/") else {}
			var shape := "[\"%s\"]"
			if key.begins_with("tool/") or key.begins_with(Crafting.GROUP):
				shape = "{{\"%s\"}}"
			elif not item.is_empty() and item.prop != "none":
				shape = "[[\"%s\"]]"
			elif not Array(Crafting.RECIPES).any(func(r: Dictionary) -> bool: return key.substr(6) in _made_by(r)):
				shape = "([\"%s\"])"
			out.append("  %s%s" % [nodes[key], shape % title])
		return nodes[key]
	for r: Dictionary in Crafting.RECIPES:
		var to: String = node.call("items/" + r.makes)
		for made: String in _made_by(r):
			for id: String in r.needs:
				out.append("  %s --> %s" % [node.call("items/" + id), node.call("items/" + made)])
			for g: String in r.any:
				out.append("  %s --> %s" % [node.call(Crafting.GROUP + g), node.call("items/" + made)])
		var kept := ["items/" + r.at] if r.at != "" else []
		kept += r.tools.map(func(kind: String) -> String: return "tool/" + kind)
		for k: String in kept:
			out.append("  %s -.-> %s" % [node.call(k), to])
	out.append("```")
	return out


## The map of the eras (result 8 of the spec, in place of a tree of technologies): for each
## era what it opens (the items that name it, `era`) and what comes in it by the kinds of
## items, then the branches of progress (see _branches).
func _era_map() -> Array:
	var out := ["", "## Map of the eras", "",
		"An era is a step of progress (`core/data/eras.yaml`, section 9 of [BUNDLE_SYSTEM.md](../specifications/BUNDLE_SYSTEM.md));",
		"in the game it forbids nothing. A thing's era is the earliest it can be had in: for a thing made, the latest",
		"era of what its recipe needs (materials, a thing in the bag, a station, tools); for one got out of the world,",
		"the era of the earliest tool that can; for one the start sets down, the first; but not before the era the item",
		"names (`era`). In bold: the items that name their era, they open the step. In each era the things by kind,",
		"from the smaller depth to the larger."]
	if Eras.ERAS.is_empty():
		return out + ["", "No eras: no mod sets them."]
	var by := {}
	var ids := Array(Items.IDS).filter(func(id: String) -> bool: return graph.era.has("items/" + id))
	var order := {}
	for i in ids.size():
		order[ids[i]] = i
	ids.sort_custom(func(a: String, b: String) -> bool:
		var da: int = graph.reached["items/" + a]
		var db: int = graph.reached["items/" + b]
		return da < db or (da == db and order[a] < order[b]))
	for id: String in ids:
		var n: int = graph.era["items/" + id]
		if not by.has(n):
			by[n] = {}
		var kind := Items.category(id)
		by[n][kind] = by[n].get(kind, []) + ["**%s**" % _title("items/" + id) if Items.get_item(id).era != "" else _title("items/" + id)]
	for n in Eras.ERAS.size():
		var e: Dictionary = Eras.ERAS[n]
		out += ["", "### %s `%s`" % [Eras.title(n), e.id], ""]
		var about: String = e.description
		if e.depth > 0:
			about += (" " if about != "" else "") + "Chains of up to %d steps from the start." % e.depth
		if about != "":
			out += [about, ""]
		if not by.has(n):
			out.append("No things of this era yet.")
			continue
		for kind: String in Items.CATEGORIES:
			if by[n].has(kind):
				out.append("- %s: %s." % [Items.CATEGORIES[kind], ", ".join(by[n][kind])])
	out += _branches()
	return out


## The branches of progress as a mermaid diagram, an era to a box: the tools, the stations
## and the items that open an era, an arrow to each from those it comes of directly, by the
## ways that give them their eras (through things that are none of these).
func _branches() -> Array:
	var nodes := Array(Items.IDS).filter(func(id: String) -> bool:
		var item := Items.get_item(id)
		return graph.era.has("items/" + id) and (item.tool != "none" or Items.is_station(id) or item.era != ""))
	var back := {}
	for key: String in graph.era:
		back[key] = graph.basis(key, true)
	var under := {}
	for id: String in nodes:
		var seen := _closure("items/" + id, back)
		under[id] = nodes.filter(func(o: String) -> bool: return o != id and seen.has("items/" + o))
	var out := ["", "### Branches", "",
		"Tools, stations and what opens an era, by era; an arrow: what a thing comes of directly (through materials",
		"and the rest not shown). Branches side by side do not depend on each other.", "", "```mermaid",
		"flowchart LR"]
	for n in Eras.ERAS.size():
		var here := nodes.filter(func(id: String) -> bool: return graph.era["items/" + id] == n)
		if here.is_empty():
			continue
		out.append("  subgraph e%d[\"%s\"]" % [n, Eras.title(n)])
		for id: String in here:
			out.append("    b%d[\"%s\"]" % [nodes.find(id), _title("items/" + id)])
		out.append("  end")
	for id: String in nodes:
		var from: Array = under[id]
		for o: String in from:
			if not from.any(func(m: String) -> bool: return m != o and under[m].has(o)):
				out.append("  b%d --> b%d" % [nodes.find(o), nodes.find(id)])
	out.append("```")
	return out


## The items recipe `r` makes: its own, then its by-products.
static func _made_by(r: Dictionary) -> Array:
	var out := [r.makes]
	for e: Dictionary in r.also:
		if not out.has(e.item):
			out.append(e.item)
	return out


## Every key reached from `start` along `edges` (key -> keys), `start` first.
static func _closure(start: String, edges: Dictionary) -> Array:
	var seen := {start: true}
	var queue := [start]
	var i := 0
	while i < queue.size():
		for k: String in edges.get(queue[i], []):
			if not seen.has(k):
				seen[k] = true
				queue.append(k)
		i += 1
	return queue


## The title of the record of `key` ("items/x"; "placed/x", a thing set down; "tool/k", a
## tool of a kind), its id when it has none.
func _title(key: String) -> String:
	var kind := key.get_slice("/", 0)
	var id := key.substr(kind.length() + 1)
	if kind == "placed":
		return _title("items/" + id)
	if kind == "tool":
		return "%s (any)" % Items.tool_title(id)
	if kind + "/" == Crafting.GROUP:
		return Lang.t(Items.group_title(id))
	return graph.records.get(key, {}).get("title", id)


## The title of the record of `key` with its id: "Log `resources:log`".
func _named(key: String) -> String:
	return "%s `%s`" % [_title(key), key.substr(key.find("/") + 1)]


func _depth(key: String) -> String:
	return str(graph.reached[key]) if graph.reached.has(key) else "out of reach"


## The era of `key` by the graph ("1. Primitive tools"), "—" for what is never reached.
func _era(key: String) -> String:
	return Eras.title(graph.era[key]) if graph.era.has(key) else "—"


# --- The register of recipes -------------------------------------------------------------

## The register of recipes (result 3 of the spec): by kind of work, each recipe with what
## it makes and gives besides, uses up, its station and those that serve it, its
## tools and their wear, its time, the depth and the era of its thing by it and the other
## recipes of it.
func _recipes() -> String:
	var out := ["# Register of recipes", "",
		"Written by `tools/content_report.gd` from the data of every mod; do not edit by hand, CI checks that the register is fresh.",
		"The fields of a recipe: [DATA_MODEL.md](../DATA_MODEL.md), the rules: section 6 of",
		"[BUNDLE_SYSTEM.md](../specifications/BUNDLE_SYSTEM.md), what comes of what along the chains: [content-graph.md](content-graph.md).", "",
		"A recipe is learnt once everything it uses up has been in the bag and the skill of its work has reached its",
		"level (decision 202; Opens at: the skill and level, — at once). Uses up: taken from the bag when the work",
		"joins the queue (cancelling gives it back); in the bag: needed while the work goes on, not used up. Station:",
		"where it is made; one that stands in for it (`serves`) does too. Tools: classes, one of each in the bag; wear:",
		"how many blows each thing made takes off the tool when wear is on. By-product: what comes out with the thing",
		"made, by a chance the number of the work decides, not luck. Depth: steps of making from the start to the thing",
		"by this recipe; era: the latest era of what the recipe needs (the map of the eras is in",
		"[content-graph.md](content-graph.md)). Alternatives: the other recipes of the same thing.", "",
		"## Summary", "", "| Process | Recipes | Made at |", "|---|---|---|"]
	var by := {}
	for r: Dictionary in Crafting.RECIPES:
		by[r.process] = by.get(r.process, []) + [r]
	for p: String in PROCESS:
		if by.has(p):
			var at := []
			for r: Dictionary in by[p]:
				var where := _title("items/" + r.at) if r.at != "" else "hands"
				if not where in at:
					at.append(where)
			out.append("| %s (`%s`) | %d | %s |" % [PROCESS[p], p, by[p].size(), ", ".join(at)])
	for p: String in PROCESS:
		if not by.has(p):
			continue
		out += ["", "## %s (`%s`)" % [PROCESS[p], p], "",
			"| Recipe | Makes | Uses up | Station | Tools | Time | Opens at | Depth | Era | Alternatives |",
			"|---|---|---|---|---|---|---|---|---|---|"]
		for r: Dictionary in by[p]:
			var key: String = "recipes/" + r.id
			var makes := "%s ×%d" % [_title("items/" + r.makes), r.count]
			for e: Dictionary in r.also:
				makes += "; by-product: %s ×%d%s" % [_title("items/" + e.item), e.count,
					" (%d%%)" % roundi(e.chance * 100.0) if e.chance < 1.0 else ""]
			var tools: Array = r.tools.map(func(kind: String) -> String: return Items.tool_title(kind))
			var others := Array(Crafting.RECIPES).filter(func(o: Dictionary) -> bool: return o.makes == r.makes and o.id != r.id)
			var opens := "—"
			if int(r.level) > 0:
				var sk := Skills.of_role(Crafting.skill_role(r))
				opens = "%s %d" % [Lang.t(sk.title) if not sk.is_empty() else Crafting.skill_role(r), r.level]
			out.append("| %s | %s | %s | %s | %s | %d s | %s | %s | %s | %s |" % [_named(key), makes, _amounts(r.needs, r.any),
				_station(r.at), (", ".join(tools) + (" (wear %d)" % r.wear if r.wear > 0 else "")) if not tools.is_empty() else "—",
				roundi(r.time), opens, str(graph.reached[key] + 1) if graph.reached.has(key) else "never made", _era(key),
				", ".join(others.map(func(o: Dictionary) -> String: return _named("recipes/" + o.id))) if not others.is_empty() else "—"])
	return "\n".join(out) + "\n"


## "Log ×1, Branch ×2" for a mapping of item ids to how many (and of groups, `groups`), "—" for none.
func _amounts(amounts: Dictionary, groups := {}) -> String:
	var parts := []
	for id: String in amounts:
		parts.append("%s ×%d" % [_title("items/" + id), amounts[id]])
	for g: String in groups:
		parts.append("%s ×%d" % [_title(Crafting.GROUP + g), groups[g]])
	return ", ".join(parts) if not parts.is_empty() else "—"


## Station `at` of a recipe with those that serve it: "Workbench (or Rack)"; "hands" for none.
func _station(at: String) -> String:
	if at == "":
		return "hands"
	var servers := Array(Items.IDS).filter(func(id: String) -> bool: return Items.get_item(id).serves.has(at))
	return _title("items/" + at) + (" (or %s)" % ", ".join(servers.map(func(id: String) -> String: return _title("items/" + id)))
		if not servers.is_empty() else "")


# --- What the checks found ----------------------------------------------------------------

## What the checks found (result 9): every check with what it means, how to fix what it
## finds and how many it found, then each finding.
func _checks() -> String:
	var found := {}
	for f: Dictionary in graph.findings:
		if not found.has(f.check):
			found[f.check] = []
		found[f.check].append(f)
	var out := ["# Content checks", "",
		"Written by `tools/content_report.gd` from the data of every mod; do not edit by hand, CI checks that the report is fresh.",
		"Errors fail CI: the validator `tools/validate.gd` finds them too, and also checks the pictures, sounds, models and",
		"each bundle on its own. Warnings do not fail CI. The rules: section 11 of",
		"[BUNDLE_SYSTEM.md](../specifications/BUNDLE_SYSTEM.md), the graph: [content-graph.md](content-graph.md).", "",
		"## Summary", "", "| Check | Kind | Found | What it finds | How to fix |", "|---|---|---|---|---|",
		"| Loading and schemas | error | %d | broken references, fields against the schema, a repeated id, a recipe's station that is no station, wear without a tool, the start's camp, two eras of one order | by the message |" % loader_errors.size()]
	for check: String in ContentGraph.CHECKS:
		var t: Array = CHECK_TEXT[check]
		out.append("| %s | %s | %d | %s | %s |" % [t[0], "error" if ContentGraph.CHECKS[check] else "warning",
			found.get(check, []).size(), t[1], t[2]])
	out.append("| Names | warning | %d | a name of a recipe, tool, ore or tag against the rules (section 3) | rename, the old name into `was` |" % names_said.size())
	out += ["", "## Found", ""]
	var any := false
	if not loader_errors.is_empty():
		any = true
		out += ["### Loading and schemas (%d)" % loader_errors.size(), ""]
		for e: String in loader_errors:
			out.append("- " + _cell(e))
		out.append("")
	for check: String in ContentGraph.CHECKS:
		if not found.has(check):
			continue
		any = true
		out += ["### %s (%d)" % [CHECK_TEXT[check][0], found[check].size()], ""]
		for f: Dictionary in found[check]:
			out.append("- " + _finding(f))
		out.append("")
	if not names_said.is_empty():
		any = true
		out += ["### Names (%d)" % names_said.size(), ""]
		for w: String in names_said:
			out.append("- " + _cell(w))
		out.append("")
	if not any:
		out += ["Nothing.", ""]
	return "\n".join(out)


## A finding of the graph in a line: the records it is about, and for an error the
## validator's message with what is lacking.
func _finding(f: Dictionary) -> String:
	var names := ", ".join(f.keys.map(_named))
	match f.check:
		"station":
			return "%s: %s" % [names, ", ".join(f.of.map(func(id: String) -> String: return _title("recipes/" + id)))
				if not f.of.is_empty() else "no recipe"]
		"loop":
			return "%s: ×%.2f" % [names, f.of]
		"long_chain":
			var n: int = graph.era[f.keys[0]]
			return "%s: depth %d, era «%s» expects up to %d" % [names, f.of, Eras.ERAS[n].title, Eras.ERAS[n].depth]
		"early_station", "early_recipe":
			return "%s: %s" % [names, _cell(f.text)]
	if ContentGraph.CHECKS[f.check]:
		return "%s: %s" % [names, _cell(f.text)]
	return names


## `text` with every translation key in it (`[core.items.log]`, a title or a description of
## the content) put as its English text, as the docs are read in English (audit DATA-14).
static func _english(text: String) -> String:
	var table := Lang.english()
	var key := RegEx.create_from_string("\\[[a-z0-9_.]+\\]")
	var parts := PackedStringArray()
	var at := 0
	for m in key.search_all(text):
		parts.append(text.substr(at, m.get_start() - at))
		parts.append(table.text_of(m.get_string()))
		at = m.get_end()
	parts.append(text.substr(at))
	return "".join(parts)
