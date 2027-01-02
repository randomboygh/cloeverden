extends "res://tests/scene_case.gd"
## The way from bare hands to the first tools, played through in a new world: the
## character starts with an empty bag and gets every material from the world (branches
## off bushes and trees, grass cut by hand, flint dug from the ground, logs felled, stone
## and clay dug with the tools it made), sets down every station and makes every recipe
## of the mods, through the same calls the game's taps, action button and craft tab
## make (Controls, Gathering, WorldActions, Placed, Workshop). It fails on the first
## thing it cannot get or make and says why, so a change to tools, materials, stations
## or recipes that cuts the way is caught in CI. Run:
## timeout 1200 godot --headless --path . --script res://tests/progress_test.gd [-- --part hunting|metal|other]
##
## The animals are hunted the same way: the player is carried up to one and strikes it with
## the action button until it falls, then takes its carcass. Fish are caught with a rod from
## the nearest shore where they bite.
##
## The player is carried to what it works on instead of walking there, its stamina is
## topped up and the crafting clock runs fast: walking, tiredness and waiting are not
## what is tested here.

const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Skills := preload("res://src/shared/content/skills.gd")
const Items := preload("res://src/shared/content/items.gd")
const ContentWays := preload("res://src/shared/content/content_ways.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const Bushes := preload("res://src/shared/content/bushes.gd")
const Grass := preload("res://src/shared/world/grass.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const WorldGen := preload("res://src/shared/world/world_gen.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const CraftQueue := preload("res://src/shared/game/craft/craft_queue.gd")
const Workshop := preload("res://src/shared/game/craft/workshop.gd")
const SpriteSheet := preload("res://src/client/view/figures/sprite_sheet.gd")
const CELL := WorldData.CELL
const CHUNK := WorldData.CHUNK
## Columns searched around the player for what is wanted, before going further.
const SEARCH := 32
## How deep under the top of a column a material is dug for.
const DEPTH := 6
## Swings of the hands for the whole way: a way that leads nowhere ends.
const MAX_SWINGS := 6000
## How many recipes not made yet, the next in order, keep what they need in the bag.
const WANT_AHEAD := 4
## Trips further out when nothing wanted is near.
const MAX_TRIPS := 16
## Rounds of trips to the places of a plant, bush or tree species (see _to_next_place). The
## rounds of one thing are counted over the whole way: cranberries sought for the jam took 5
## of a bank plant's 8 trips of 4 rounds, so for the dyes late in the run the last 3 found
## none and the spiral of _trip missed the water (CI of #1416 twice); 8 rounds go on to
## places farther out (the last ring starting ~2900 cells away).
const PLACE_ROUNDS := 8
## Trips out for the whole way, with room for more recipes that send it out: the "other" part took 88 to 94
## while it dug on along the spiral each time, and takes 4 since it goes back to where it dug (see _back_to).
const ALL_TRIPS := 128
## Slots of the bag here (see _run).
const BAG := 24
## The parts the recipes can be made in, side by side (see _part).
const PARTS := ["hunting", "metal", "other"]
## Frames a wait by the clock lasts at least: a loaded runner's frame can take seconds.
const WAIT_FRAMES := 30

var main: Node
var swings := 0
var trips := 0
## Where each kind of thing sought by hand (grass for an item, branches, a tree) was last
## found, a world point: the next search starts there (see _back_to).
var _found := {}
## The bushes and trees bare hands took no branch from though `useful` said they would (see _branch):
## passed over after that.
var _no_branch := {}
## Where the stations stand; the player comes back here to make things.
var camp := Vector3.ZERO
## [the index of the next of its places, the round] for each plant, bush or tree species
## (see _to_next_place).
var _place_trips := {}
## How many times each grass cell was cut for a plant: one cut UNCUT_TRIES times keeps it
## (out of the hands' reach: on a ledge, over water) and is not tried again.
var _uncut := {}
const UNCUT_TRIES := 4
## The recipes in the order they become possible, and the ones made.
var order: Array = []
## The recipes of `order` this run sets out to make (see _part); what they need is made too.
var targets: Array = []
var made := {}
## The placed things the player set down (the camp starts with a chest and a campfire).
var set_down := {}
## The items being got now, with how many calls of _obtain want each.
var seeking := {}
## The recipes being made now, the outermost first (see _wanted).
var crafting: Array[Dictionary] = []
## What the world gives (see _raw).
var raw := {}
## What only luck gives while digging (a cell's `finds`, actions_dig.gd; see _raw): put
## in the bag rather than dug for, a seashell in 30 cells of sand is no test of the walk.
var lucky := {}
## What the world gives in a way this run does not play out, with how (`_raw`): the ash a
## fire leaves when it burns down, the root dug up under a plant (tests/unit/hands/actions_test.gd
## plays both), what a storm washes up (clock_test); given when needed.
var given := {}
## Of those, what only comes now and then on the side of a recipe that makes something else (a
## pearl in a mussel): given rather than got by making that recipe over and over.
var by_luck := {}
## The empty vessel of each filled one (see _vessel_of).
var vessels := {}
## The part of the recipes made, "" for all (see _part).
var part := ""
## Wood of a tree not every axe fells (mahogany): the log -> the least power of an axe that does (Trees `hardness`).
var hard_wood := {}
## The offsets of _round, by its reach.
var _rounds := {}


func _initialize() -> void:
	_test_settings()
	main = load("res://scenes/main.tscn").instantiate()
	main.skip_setup = true
	root.add_child(main)
	_run()


func _fail(what: String) -> bool:
	_check(false, what)
	return false


func _run() -> void:
	while not main.ready_to_play:
		await process_frame
	# The test swings faster than the hands' pace a socket keeps (Requests.paced).
	main.host.link.requests.paced = false
	var t0 := Time.get_ticks_msec()
	print("world %d, spawn %s" % [main.world_seed, main.controls.feet()])
	# Only what is wanted is taken off the ground (see _pick_up), so the bag keeps room.
	main.settings.values.pickup = 3
	main.settings.set_tool_wear(false)
	var inv = main.host.player.inventory
	inv.slots.fill(null)
	# A backpack's room (plan/design/character.md): with hides, bones, glue and the tools
	# that work them the long chains no longer fit 16 slots, and what is tested here is
	# that every recipe can be made, not how a bag is packed.
	# Grown by the bag's own rule, which the copy on the client follows (Inventory.grow,
	# kept as `grown`): slots added past it by hand were left out of the copy, and the
	# client emptied a hand holding a tool that lay in them (Controls._check_hands, main
	# red twice on 2026-11-27, an axe made late in a crowded bag).
	inv.grow(BAG - inv.base)
	inv.changed.emit()
	main.controls.hands[0] = ""
	main.controls.hands[1] = ""
	for i in 3:
		await process_frame
	_check(main.character.inventory.slots.size() == inv.slots.size(), "the client's copy of the bag has its %d slots, not %d" % [
			inv.slots.size(), main.character.inventory.slots.size()])
	camp = main.player.position
	for species: Dictionary in Trees.SPECIES:
		if int(species.hardness) > 0:
			hard_wood[species.log] = int(species.hardness)
	raw = _raw()
	order = _order()
	_check(order.size() == Crafting.RECIPES.size(), "every recipe can be made from what the world gives")
	targets = _part(order)
	if targets.size() < order.size():
		print("part %s: %d of %d recipes and what they need" % [part, targets.size(), order.size()])
	var took := {}
	for r: Dictionary in targets:
		var at := Time.get_ticks_msec()
		if not made.has(r.id) and not await _craft(r, 1):
			break
		took[r.id] = (Time.get_ticks_msec() - at) / 1000.0
	for r: Dictionary in targets:
		_check(made.has(r.id), "made: %s" % r.title)
	var props := {}
	for r: Dictionary in targets:
		if Items.get_item(r.makes).get("prop", "none") != "none" and not Items.get_item(r.makes).get("hatch", false):
			props[r.makes] = true
	for id in props:
		_check(set_down.has(id), "set down: %s" % Items.title(id))
	print("%d swings, %d trips out, %.1f s" % [swings, trips, (Time.get_ticks_msec() - t0) / 1000.0])
	# What took longest, with what it needed first: where to split the parts again (see _part).
	var slow := took.keys()
	slow.sort_custom(func(a: String, b: String) -> bool: return took[a] > took[b])
	print("slowest: %s" % ", ".join(slow.slice(0, 8).map(func(id: String) -> String: return "%s %.0f s" % [id, took[id]])))
	_check(Lang.missed.is_empty(), "every text shown has its English: %s" % [Lang.missed])
	_finish()


# --- The plan ---------------------------------------------------------------------------

## The recipes of `all` this run makes: all of them, or those of one part. With
## `-- --part hunting` those that need what only an animal gives (a beast's carcass, and so
## hides, fur, bones, tallow; a fish caught), with `-- --part metal` of the rest those that
## need ore (the bars, the metal tools, what is made of them), with `-- --part other` the
## rest. Each part makes what its recipes need, the camp, the stations and the tools, from
## an empty bag in a new world; the parts together make every recipe, side by side on
## machines of their own in CI (`progress` job). The parts are chosen by the time they take
## (docs/testing/CI_PIPELINE.md); a run ends by naming the recipes that took longest, and
## tests/run_all.sh warns of a part past 3/4 of its limit: then split it again.
func _part(all: Array) -> Array:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--part")
	part = args[i + 1] if i >= 0 and i + 1 < args.size() else ""
	if part == "":
		return all
	if not part in PARTS:
		_fail("--part is one of %s, not `%s`" % [PARTS, part])
		return []
	var animal := {}
	for k: String in AiRules.SPECIES:
		var spec: Dictionary = AiRules.SPECIES[k]
		for field in ["carcass", "catch"]:
			if k != AiRules.HUMAN and spec.get(field, "") != "":
				animal[Items.get_item(spec[field]).get("id", spec[field])] = true
	var ore := {}
	for rec: Dictionary in Mat.RECORDS:
		if rec.role == "ore" and rec.item != "":
			ore[Items.get_item(rec.item).get("id", rec.item)] = true
	# Wood only a metal axe fells goes with the metals.
	ore.merge(hard_wood)
	return all.filter(func(r: Dictionary) -> bool:
		var needs := {r.makes: true}
		_needs_of(r, needs)
		if needs.keys().any(func(id: String) -> bool: return animal.has(id)):
			return part == "hunting"
		if needs.keys().any(func(id: String) -> bool: return ore.has(id)):
			return part == "metal"
		return part == "other")

## What the world gives a player (the content graph, src/shared/content/content_graph.gd,
## finds the same and which tool each takes): what cells, the plants on them, trees and
## bushes give, and what luck finds in a cell dug (`lucky`).
func _raw() -> Dictionary:
	var have := {}
	# A cave's crystals grow only in the halls of a cave of their kind (WorldGen `crystals`), which the
	# camp's digging seldom meets: given, as what is broken off them (a crystal), unless the world gives it
	# some other way too.
	var cave_grown := {}
	for b: Dictionary in Biomes.RECORDS:
		if str(b.get("crystals", "")) != "":
			cave_grown[Mat.index(b.crystals)] = str(b.id)
	# Volcanic land and the glaciers lie thousands of cells from the start, past the trips of this run: what their grounds
	# give (basalt, blue ice) is given too, unless the world gives it some other way (tests/unit/world/volcanic_test.gd and
	# northern_test.gd dig them with the tools they take).
	var far := {}
	for b: Dictionary in Biomes.RECORDS:
		if str(b.where) == "volcanic":
			for field in ["ground", "ground_below", "ground_above"]:
				far[Mat.index(str(b.get(field, "")))] = "volcanic land"
		elif str(b.where) == "glacier":
			far[Mat.of_role("ice", -1)] = "the ice of a glacier"
	# A stone from the sky comes down once a game year (tests/unit/nature/meteor_test.gd lets one fall and breaks it): given too.
	for role: String in Phenomena.FALLEN:
		far[Mat.of_role(role, -1)] = "a meteorite's crater"
	for i in Mat.RECORDS.size():
		var rec: Dictionary = Mat.RECORDS[i]
		if cave_grown.has(i) or far.has(i):
			if rec.item != "":
				given[Items.get_item(rec.item).get("id", rec.item)] = "broken off in a cave (%s)" % cave_grown[i] if cave_grown.has(i) else "dug in %s" % far[i]
			continue
		for id in [rec.item, rec.bonus] + rec.mow_gives.keys():
			if id != "":
				have[Items.get_item(id).get("id", id)] = true
		for id in rec.get("finds", {}):
			lucky[Items.get_item(id).get("id", id)] = true
	for p: Dictionary in Plants.BY_ID.values():
		# A plant of some grounds only (`on`: morels on an old burn, fireweed on a greening
		# one) grows where a forest fire burnt, which a new world has not: clock_test grows a
		# burn back with them. Given, unless the world gives it some other way too.
		var grounds: Array = p.get("on", [])
		# What grows in the polar lands only (cloudberries): they lie farther than the trips go too (_trip_to_place).
		var lands: Array = p.get("biomes", [])
		var polar := not lands.is_empty() and lands.all(func(b: String) -> bool:
			return b in Biomes.IDS and str(Biomes.RECORDS[Biomes.IDS.find(b)].get("zone", "")) == "polar")
		# Nor do they reach an oasis (the wild lemon; tub_trees_test finds it there): thousands of cells off, in the deserts of new worlds.
		var oasis := not lands.is_empty() and lands.all(func(b: String) -> bool:
			return b in Biomes.IDS and str(Biomes.RECORDS[Biomes.IDS.find(b)].where) == "by_water")
		for id in p.gives:
			# A giant (four beds of a crop grown together) grows only of its crop.
			if p.kind == "weed":
				# Weeds come up only on beds, after days (ActionsFarm.weed): the bot farms nothing.
				given[Items.get_item(id).get("id", id)] = "weeded off a bed"
			elif polar:
				given[Items.get_item(id).get("id", id)] = "picked in the polar lands"
			elif oasis:
				given[Items.get_item(id).get("id", id)] = "picked in an oasis"
			elif not p.kind in ["crop", "giant"] and grounds.is_empty():
				have[Items.get_item(id).get("id", id)] = true
			elif not grounds.is_empty():
				given[Items.get_item(id).get("id", id)] = "picked on %s" % ", ".join(grounds)
		for id in p.get("root", {}):
			given[Items.get_item(id).get("id", id)] = "dug up under %s" % p.get("title", p.id)
		# A crop grows only on a garden bed (tests/unit/hands/farming_test.gd sows and reaps one):
		# given, unless the world gives it some other way too.
		if p.kind == "crop":
			for id in p.gives:
				given[Items.get_item(id).get("id", id)] = "reaped on a garden bed"
	# What only now and then comes out on the side of a recipe and is made by none (a pearl in a mussel,
	# content_test checks the chance): given, as luck. Got by making the recipe over and over, six
	# pearls took forty mussel chowders and the run timed out (CI 2026-12-17, #1398).
	for r: Dictionary in Crafting.RECIPES:
		for a: Dictionary in r.also:
			if float(a.chance) < 0.5 and not Crafting.RECIPES.any(func(o: Dictionary) -> bool: return o.makes == a.item):
				given[a.item] = "now and then on the side of %s" % r.title
				by_luck[a.item] = true
	# A fruit tree's fruit is ripe only late in summer (Trees.fruit_ripeness; actions_test picks it):
	# given, unless the world gives it some other way too.
	for s: Dictionary in Trees.SPECIES:
		if str(s.get("fruit", "")) != "":
			given[s.fruit] = "picked off a %s" % s.get("title", s.id)
		for id in [s.seed, s.log, s.twig]:
			if id != "":
				have[id] = true
	for b: Dictionary in Bushes.TYPES:
		for id in [b.fruit, b.item, b.twig]:
			if id != "":
				have[id] = true
	for kind: String in AiRules.SPECIES:
		var spec: Dictionary = AiRules.SPECIES[kind]
		if kind != AiRules.HUMAN and spec.health > 0 and spec.carcass != "" and Items.has(spec.carcass):
			have[spec.carcass] = true
		if kind != AiRules.HUMAN and spec.swims and spec.get("catch", "") != "" and Items.has(spec.catch):
			have[spec.catch] = true
		if kind != AiRules.HUMAN and spec.get("wool", "") != "" and Items.has(spec.wool):
			have[spec.wool] = true
		if kind != AiRules.HUMAN and spec.get("trapped", "") != "" and Items.has(spec.trapped):
			have[spec.trapped] = true
	# Whatever else the world gives in a way of its own and no recipe makes (ContentWays: the ash a fire leaves,
	# food rotted, juice fermented in a barrel, combs bees bring, what a storm washes up, a crayfish trap's catch,
	# a pan's rare find; the unit tests play each), which this run does not play out: given, so a new way of
	# the world needs no line here.
	var made_by := {}
	for r: Dictionary in Crafting.RECIPES:
		made_by[r.makes] = true
	var ways: RefCounted = ContentWays.shared()
	for it: String in Items.IDS:
		if have.has(it) or given.has(it) or lucky.has(it) or made_by.has(it):
			continue
		# What a recipe gives on the side and an empty vessel filled at water this run gets itself (_order).
		var by: Array = ways.to_item(it).filter(func(w: Dictionary) -> bool: return not w.via in ["also", "fill"])
		if not by.is_empty():
			var w: Dictionary = by[0]
			var from: String = str(ways.records.get(w.from, {}).get("title", w.from))
			given[it] = ("%s %s" % [ContentWays.TOLD.get(w.via, w.via), from]).strip_edges()
	for id: String in lucky.keys():
		if have.has(id):
			lucky.erase(id)
		else:
			have[id] = true
	for id: String in given.keys():
		if have.has(id):
			given.erase(id)
		else:
			have[id] = true
	return have


## The recipes in the order they become possible from what the world gives.
func _order() -> Array:
	var have := raw.duplicate()
	var out: Array = []
	var grew := true
	while grew:
		grew = false
		for r: Dictionary in Crafting.RECIPES:
			if out.has(r) or (r.at != "" and not have.has(r.at)):
				continue
			if r.needs.keys().any(func(id: String) -> bool: return hard_wood.has(id) and not have.keys().any(func(axe: String) -> bool:
					return _fells(axe, hard_wood[id]))):
				continue
			if not r.tools.all(func(kind: String) -> bool:
					return have.keys().any(func(id: String) -> bool: return Items.get_item(id).get("tool", "none") == kind)):
				continue
			if r.needs.keys().all(func(id: String) -> bool: return have.has(id)) \
					and (r.any.keys() as Array).all(func(g: String) -> bool:
						return Items.in_group(g).any(func(id: String) -> bool: return have.has(id))):
				out.append(r)
				have[r.makes] = true
				for e: Dictionary in r.also:
					have[e.item] = true
				grew = true
		# An empty vessel had is filled at water: fresh, or the sea's.
		for id: String in have.keys():
			for full: String in [_filled(id, "fills_to"), _filled(id, "fills_salty_to")]:
				if full != "" and not have.has(full):
					have[full] = true
					grew = true
	return out


## What empty vessel `id` becomes filled by its `field` (fills_to, fills_salty_to), "" for none.
func _filled(id: String, field: String) -> String:
	var full: String = Items.get_item(id).get(field, "")
	return Items.get_item(full).get("id", full) if full != "" else ""


## The empty vessel that becomes `id` filled at water, "" for none.
func _vessel_of(id: String) -> String:
	if vessels.is_empty():
		vessels[""] = ""
		for e: String in Items.IDS:
			for full: String in [_filled(e, "fills_to"), _filled(e, "fills_salty_to")]:
				if full != "" and not vessels.has(full):
					vessels[full] = e
	return vessels.get(id, "")


## Whether item `id` is still wanted: it is being got now, a recipe being made or one
## of the next WANT_AHEAD not made yet needs it, it is a thing to set down, or it is the
## first tool of its kind in the bag. (Keeping what every later recipe needs fills the
## bag once the chains are long; what is thrown away is got again.)
func _wanted(id: String) -> bool:
	if seeking.has(id):
		return true
	# Needed by such a recipe, or by the recipe of something such a recipe needs (ore for
	# the bars the copper tools are made of, once a bar has been made).
	var needed := {}
	for r: Dictionary in crafting:
		_needs_of(r, needed)
	var ahead := 0
	for r: Dictionary in targets:
		if ahead >= WANT_AHEAD:
			break
		if not made.has(r.id):
			_needs_of(r, needed)
			ahead += 1
	if needed.has(id):
		return true
	# The empty vessel of what is filled (a waterskin, for the dyes boiled with water): it
	# comes back empty and is filled again, rather than made anew from a carcass each time.
	if needed.keys().any(func(n: String) -> bool: return _vessel_of(n) == id):
		return true
	var item := Items.get_item(id)
	# A thing to set down is kept until it is; one made and left in the bag (a hatch, a painting) goes once no
	# recipe needs it, and so does what only luck in digging gives and nobody sets down (fossils, amber): they filled
	# the bag, and peas given for a stew found no room (CI 2026-12-16, #1395).
	if item.get("prop", "none") != "none":
		var ways := Crafting.RECIPES.filter(func(r: Dictionary) -> bool: return r.makes == id)
		return not ways.is_empty() and not ways.any(func(r: Dictionary) -> bool: return made.has(r.id))
	# The strongest tool of each kind is kept (a copper pickaxe digs what the stone one
	# does not, and the stone one goes), of two as strong the one earlier in the bag.
	var kind: String = item.get("tool", "none")
	if kind == "none":
		return false
	# A sword, a knife and the like only while a recipe being made or not made yet asks for
	# one (a carcass cut up again for its hide): the bag has room for the tools that get
	# things from the world.
	if not kind in ["axe", "pickaxe", "shovel", "scythe", "rod"] and not (crafting + targets).any(func(r: Dictionary) -> bool:
			return (not made.has(r.id) or r in crafting) and kind in r.tools):
		return false
	var slots: Array = main.host.player.inventory.slots
	var mine := slots.find(slots.filter(func(s) -> bool: return s != null and s[0] == id).front()) \
		if slots.any(func(s) -> bool: return s != null and s[0] == id) else slots.size()
	for i in slots.size():
		var s = slots[i]
		if s == null or s[0] == id or Items.get_item(s[0]).get("tool", "none") != kind:
			continue
		var power: int = Items.get_item(s[0]).get("power", 0)
		if power > item.get("power", 0) or (power == item.get("power", 0) and i < mine):
			return false
	return true


## Adds to `out` what recipe `r` needs, and what the recipes of those need, and so on.
func _needs_of(r: Dictionary, out: Dictionary) -> void:
	for id: String in _materials(r).keys():
		if out.has(id):
			continue
		out[id] = true
		# A vessel filled at water (a full waterskin) is filled, not made (as _obtain_more
		# does): a recipe that also makes it (snow melted into a waterskin, #1486) does not
		# pull what needs it into the part of that recipe's needs.
		var sub := {} if _vessel_of(id) != "" else _recipe_for(id)
		if not sub.is_empty():
			_needs_of(sub, out)


## What recipe `r` uses up, item id -> how many: its `needs`, and each group of its `any` as one item of
## it (_group_pick).
func _materials(r: Dictionary, inv = null) -> Dictionary:
	var out: Dictionary = r.needs.duplicate()
	var any: Dictionary = r.get("any", {})
	for g: String in any:
		var id := _group_pick(g, inv)
		out[id] = int(out.get(id, 0)) + int(any[g])
	return out


## The item of group `g` the bot gets for a recipe that takes any of it: the one bag `inv` holds most of,
## else the first the world gives or a recipe makes, else the first.
func _group_pick(g: String, inv = null) -> String:
	var items := Items.in_group(g)
	var best := ""
	for id: String in items:
		if inv != null and inv.count(id) > 0 and (best == "" or inv.count(id) > inv.count(best)):
			best = id
	if best != "":
		return best
	for id: String in items:
		if raw.has(id) or not _recipe_for(id).is_empty():
			return id
	return items[0] if not items.is_empty() else ""


# --- Making -------------------------------------------------------------------------------

## Makes recipe `r` `times` times at the camp: its station set down, its tools and its
## materials got first.
## More than the queue holds (CraftQueue.MAX_JOBS: 24 cord for the six cloth of the large rug) is
## made in batches, as a player queues it again.
func _craft(r: Dictionary, times: int) -> bool:
	crafting.append(r)
	var ok := true
	var left := times
	while ok and left > 0:
		var batch := mini(left, CraftQueue.MAX_JOBS)
		ok = await _craft_now(r, batch)
		left -= batch
	crafting.pop_back()
	return ok


## Raises the skill recipe `r` opens at to its level (decision 202), as the stamina is
## topped up: the hours of practice a level takes are not what is tested here.
func _learn_level(r: Dictionary) -> void:
	var sk = main.host.player.skills
	var role := Crafting.skill_role(r)
	var s := Skills.of_role(role)
	if s.is_empty() or Crafting.level_reached(r, sk):
		return
	sk.gain(role, (Skills.need(s, int(r.level)) - sk.points_of(s.id)) / sk.rate + 0.01)


func _craft_now(r: Dictionary, times: int) -> bool:
	if r.at != "" and _placed_count(r.at) == 0:
		# A station is set down as soon as it is made.
		var station := _recipe_for(r.at)
		if station.is_empty() or not await _craft(station, 1):
			return false
	for kind: String in r.tools:
		if _tool_of_kind(kind) == "":
			if not await _get_tool(kind):
				return false
	# What is made first, then what is gathered: making bricks would use the clay got for
	# the recipe itself.
	var mats := _materials(r, main.host.player.inventory)
	var needs: Array = mats.keys()
	needs.sort_custom(func(a: String, b: String) -> bool: return not _recipe_for(a).is_empty() and _recipe_for(b).is_empty())
	# Twice: getting one thing can use up another got before (copper bars made into the
	# copper pickaxe that digs the tin for the bronze).
	for round_i in 2:
		for id: String in needs:
			if not await _obtain(id, mats[id] * times):
				return false
	await _go(camp)
	if r.at != "" and not main.host.workshop.stations().has(r.at):
		# Set down far round a crowded camp, the station can be out of reach of its
		# middle (CI, 2026-11-01): the player walks over to it.
		for e: Dictionary in main.session.placed.things:
			if e.item == r.at:
				print("%s is %.1f from the body at the camp: going to it" % [Items.title(r.at),
					main.session.placed.center(e).distance_to(main.host.player.position)])
				await _stand_by(e.cell)
				break
	if r.at != "":
		# A campfire burns on fuel and goes out: lit again, or fed, for a branch (a forge, a
		# bloomery for charcoal: Items.feeds).
		var fuel := "resources:branch"
		if not Items.feeds(fuel, r.at):
			for id: String in Items.IDS:
				if Items.feeds(id, r.at):
					fuel = id
					break
		for e: Dictionary in main.session.placed.things:
			if e.item == r.at and main.session.placed.is_fire(e) and (not e.lit or float(e.get("fuel", 1e9)) < 120.0):
				if await _obtain(fuel, 1):
					await _go(camp)
					main.session.placed.feed(main.host.player, e)
					# The branch fed can be one the recipe needs (bone glue, CI 2026-11-02):
					# get what is short again.
					for id: String in needs:
						if not await _obtain(id, mats[id] * times):
							return false
					await _go(camp)
	var inv = main.host.player.inventory
	var before: int = inv.count(r.makes)
	# A recipe of some seasons only (a snowman in winter, Crafting.in_season) is started in
	# the first of them, as a player waits for it: the clock is set to it for the start.
	var clock = main.session.clock
	var own_season: int = clock.season
	if not Crafting.in_season(r, own_season):
		clock.season = Crafting.SEASON_IDS.find(r.seasons[0])
	_learn_level(r)
	_make_room(r, times)
	var why: String = main.host.workshop.why_not(r)
	var started: int = main.host.workshop.start(r, times)
	clock.season = own_season
	if started < times:
		return _fail("%s cannot be started at the camp: %s" % [r.title, why])
	if main.host.workshop.works_alone(r):
		# Left at a station that works by itself (Workshop.leave): game time goes by on it
		# and what is ready is taken out of its slots into the bag.
		for e: Dictionary in main.session.placed.things:
			if e.items != null and not e.items.works.is_empty():
				e.items.work(1000.0)
				e.items.move_all(inv)
	var frames := 0
	while not main.host.workshop.queue.jobs.is_empty() and frames < 600:
		# The crafting clock runs fast; the rule that the station must be near still holds.
		main.host.workshop.update(r.time / 4.0)
		await process_frame
		frames += 1
	# What found the bag full lies in a chest near or, with no room there, at the player's feet
	# (Workshop._receive; on the client a frame or two later): by-products, or the thing itself.
	if not r.also.is_empty() or inv.count(r.makes) - before < r.count * times:
		seeking[r.makes] = seeking.get(r.makes, 0) + 1
		_tidy()
		_take_made(r)
		for i in 3:
			await process_frame
		await _pick_up(main.player.position, 2)
		seeking[r.makes] -= 1
		if seeking[r.makes] == 0:
			seeking.erase(r.makes)
	var got: int = inv.count(r.makes) - before
	if got < r.count * times:
		return _fail("%s: made %d of %d (%s)" % [r.title, got, r.count * times,
			"waits for its station" if main.host.workshop.waiting() else "the bag: %s" % [_in_bag()]])
	print("made %s ×%d" % [r.title, got])
	# A thing to set down that goes into the one being made (a feather bed into the canopy bed) stays in the bag for it, and
	# is made again to be set down when its own turn comes.
	if Items.get_item(r.makes).get("prop", "none") != "none" and crafting.size() > 1 and _materials(crafting[-2]).has(r.makes):
		return true
	made[r.id] = true
	# A hatch goes into a floor of blocks (tests/unit/hands/fences_test.gd), not on the camp's ground.
	if Items.get_item(r.makes).get("prop", "none") != "none" and not Items.get_item(r.makes).get("hatch", false) \
			and not await _place(r.makes):
		return false
	_tidy()
	return true


## Takes out of the chests near what recipe `r` made with the bag full, itself or a by-product still wanted.
func _take_made(r: Dictionary) -> void:
	var who = main.host.player
	for e: Dictionary in main.session.placed.stores_near(who.position + Vector3(0.0, 0.5, 0.0), Workshop.CHEST_REACH, who, true):
		for i in e.items.slots.size():
			var s = e.items.slots[i]
			if s != null and _wanted(s[0]) and (s[0] == r.makes or r.also.any(func(by: Dictionary) -> bool: return by.item == s[0])):
				e.items.move_slot(i, who.inventory)


## Gets `n` of item `id` into the bag: from the world, or made by its recipe.
func _obtain(id: String, n: int) -> bool:
	seeking[id] = seeking.get(id, 0) + 1
	var ok: bool = await _obtain_more(id, n)
	seeking[id] -= 1
	if seeking[id] == 0:
		seeking.erase(id)
	return ok


func _obtain_more(id: String, n: int) -> bool:
	var inv = main.host.player.inventory
	var tries := 0
	while inv.count(id) < n:
		if swings > MAX_SWINGS:
			return _fail("out of swings while getting %s" % Items.title(id))
		# A full bag takes nothing up: the four needles of a bar had filled its last slots, and the sand dug for the next
		# crucible stayed on the ground (#1840's run, 2026-12-26).
		if inv.room_for(id) == 0:
			_make_room({"makes": id, "count": 1}, 1)
		# Made by a recipe if there is one (planks lie in the world only where someone
		# built with them), else got from the world.
		var r := _recipe_for(id)
		var vessel := _vessel_of(id)
		if vessel != "":
			# Filled at water (fresh or the sea's, WorldActions.drink: actions_water_test walks
			# to the water for it); here the empty vessel is filled where it lies.
			if not await _obtain(vessel, 1):
				return false
			var at: int = inv.slots.find_custom(func(st) -> bool: return st != null and st[0] == vessel)
			if at < 0 or inv.pour(at, id, 1 << 20) <= 0:
				return _fail("%s is not filled" % Items.title(vessel))
		elif not r.is_empty() and not by_luck.has(id):
			if not await _craft(r, ceili(float(n - inv.count(id)) / _yield(r, id))):
				return false
		elif lucky.has(id):
			inv.add(id, n - inv.count(id))
		elif given.has(id):
			print("given %s ×%d (%s)" % [Items.title(id), n - inv.count(id), given[id]])
			inv.add(id, n - inv.count(id))
		elif raw.has(id):
			if not await _gather(id):
				return false
		else:
			return _fail("no way known to get %s" % Items.title(id))
		tries += 1
		if tries > 2000:
			return _fail("%s does not come; the bag: %s" % [Items.title(id), _in_bag()])
	return true


## What lies in the bag, slot by slot, for a message.
func _in_bag() -> Array:
	return main.host.player.inventory.slots.map(func(s): return "%s×%d" % [s[0], s[1]] if s != null else "")


## The recipe that makes item `id`, else the one that gives the most of it on the side
## (hide and bone from cutting up a carcass), {} for none. A thing the world gives (`raw`) is not
## made of what the bot is only handed (`given`: fibre twisted of pulled weeds would skip cutting grass).
func _recipe_for(id: String) -> Dictionary:
	var best := {}
	for r: Dictionary in order:
		if r.makes == id:
			if raw.has(id) and r.needs.keys().any(func(n: String) -> bool: return given.has(n)):
				continue
			return r
		if not best.is_empty() and _yield(best, id) >= _yield(r, id):
			continue
		for e: Dictionary in r.also:
			if e.item == id:
				best = r
	return best


## How many of item `id` recipe `r` gives a time, by-products counted at their chance.
func _yield(r: Dictionary, id: String) -> float:
	if r.makes == id:
		return r.count
	var n := 0.0
	for e: Dictionary in r.also:
		if e.item == id:
			n += e.count * e.chance
	return n


## Whether item `id` is an axe of power `power` at least.
static func _fells(id: String, power: int) -> bool:
	return Items.get_item(id).get("tool", "none") == "axe" and int(Items.get_item(id).get("power", 0)) >= power


## The first axe in the bag that fells a tree of `hardness` (Trees), "" for none.
func _axe_for(hardness: int) -> String:
	for s in main.host.player.inventory.slots:
		if s != null and _fells(s[0], hardness):
			return s[0]
	return ""


## Makes an axe that fells a tree of `hardness`, the first recipe for one.
func _get_axe(hardness: int) -> bool:
	for r: Dictionary in order:
		if _fells(r.makes, hardness):
			return await _craft(r, 1)
	return _fail("no recipe makes an axe that fells a tree of hardness %d" % hardness)


## Makes a tool of kind `kind` (axe, pickaxe...), the first recipe for one.
func _get_tool(kind: String) -> bool:
	for r: Dictionary in order:
		if Items.get_item(r.makes).get("tool", "none") == kind:
			return await _craft(r, 1)
	return _fail("no recipe makes a tool of kind %s" % kind)


## The first item in the bag that is a tool of kind `kind`, "" for none.
func _tool_of_kind(kind: String) -> String:
	for s in main.host.player.inventory.slots:
		if s != null and Items.get_item(s[0]).get("tool", "none") == kind:
			return s[0]
	return ""


## Sets placed thing `id` down from the bag in front of the player at the camp, with
## the action button, turning round until there is room; with many things set down
## already, farther out round the camp.
func _place(id: String) -> bool:
	var before := _placed_count(id)
	var shifts := [Vector3.ZERO]
	for r in [3, 6, 9]:
		for d in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, -1)]:
			shifts.append(d * r)
	# Twice: a round that finds no room may have met the view's cut still moving or
	# the player out of breath after a long chain of work; a short rest, then again.
	if Placed.rest_of(id) == Placed.IN_WATER:
		# A fish trap goes into water a cell deep: a pond dug round a spot off the camp.
		shifts = [Vector3(0, 0, -14), Vector3(14, 0, 0)]
	if Placed.rest_of(id) == Placed.OVER_PIT:
		# The cover of a trap: over a pit dug beside a spot off the camp.
		shifts = [Vector3(0, 0, -20), Vector3(20, 0, 0), Vector3(-20, 0, 0)]
	if Placed.rest_of(id) == Placed.ON_TRUNK:
		# A cup for sap hangs on a tree that has some, one a tree: each on a tree of its own grown off the camp, on the
		# other side of it.
		shifts = [Vector3(0, 0, 14), Vector3(0, 0, 22), Vector3(14, 0, 14), Vector3(-14, 0, 0)]
	if Items.get_item(id).get("banner", false):
		_claim_camp()
	for attempt in 2:
		if attempt > 0:
			print("no room for %s yet: %s" % [Items.title(id), _camp_report()])
			var until := Time.get_ticks_msec() + 4000
			var frames := 0
			while Time.get_ticks_msec() < until or frames < WAIT_FRAMES:
				frames += 1
				await process_frame
		for shift in shifts:
			await _go(camp + shift * CELL)
			if Placed.rest_of(id) == Placed.ON_WALL:
				_wall_beside(camp + shift * CELL, Placed.size_of(id))
			if Placed.rest_of(id) == Placed.IN_WATER:
				_pond_round(camp + shift * CELL)
			if Placed.rest_of(id) == Placed.OVER_PIT:
				_pit_by(camp + shift * CELL)
			if Placed.rest_of(id) == Placed.ON_TRUNK:
				_sap_tree_by(camp + shift * CELL)
			for facing in SpriteSheet.COMPASS:
				main.player.facing = facing
				# Set down in front as the bag's old button did (the build mode sets things down
				# where tapped, by the same rules).
				main.props.put_from_bag(id)
				await process_frame
				if _placed_count(id) > before:
					set_down[id] = true
					print("set down %s" % Items.title(id))
					return true
	return _fail("%s cannot be set down at the camp: %s" % [Items.title(id), _camp_report()])


## Claims the land round the camp for the player, as a player would with a boundary post and painted squares, for a
## banner (it stands only on land claimed, Placed._set_down): every square within the shifts _place tries.
func _claim_camp() -> void:
	var t = main.session.territory
	var c := Vector3i((camp / CELL).floor())
	if t == null or not t.claim_at(c).is_empty():
		return
	var who = main.host.player
	var id: int = t.add_claim(who.get("id") if who.get("id") is int else 0, {"cell": c}, "camp")
	var sq: Vector2i = t.square_of(c)
	var all := []
	for dz in range(-7, 8):
		for dx in range(-7, 8):
			all.append(sq + Vector2i(dx, dz))
	t._assign(all, id)


## Builds a stone wall two cells high two cells east of `at` (world units) where the
## ground is open, as a player would for a thing hung on a wall (a notice board, a canvas):
## the camp of a world on open plains has no cliff or trunk beside it. A thing `wide` cells
## wide needs the wall behind all of them, whichever way along it it goes: the wall runs
## `wide` - 1 cells north and south of the post.
func _wall_beside(at: Vector3, wide := 1) -> void:
	var w = main.session.world
	var foot := Vector3i(floori(at.x / CELL) + 2, floori(at.y / CELL + 0.01), floori(at.z / CELL))
	for dz in range(1 - wide, wide):
		var c := foot + Vector3i(0, 0, dz)
		if not w.is_solid(c.x, c.y - 1, c.z):
			continue
		for dy in 2:
			if w.get_cell(c.x, c.y + dy, c.z) == Mat.AIR:
				main.session.actions.build_cell(c + Vector3i(0, dy, 0), Mat.STONE)


## A pond a cell deep round the spot `at` (the column under the feet left dry), for a thing
## set down in water (Placed.IN_WATER).
func _pond_round(at: Vector3) -> void:
	var w = main.session.world
	var foot := Vector3i(floori(at.x / CELL), floori(at.y / CELL + 0.01), floori(at.z / CELL))
	for dz in range(-4, 5):
		for dx in range(-4, 5):
			if dx == 0 and dz == 0:
				continue
			var c := foot + Vector3i(dx, -1, dz)
			if w.is_solid(c.x, c.y - 1, c.z) and w.get_cell(c.x, c.y + 1, c.z) == Mat.AIR:
				main.session.actions.build_cell(c, Mat.WATER)


## A pit for a trap's cover (Placed.OVER_PIT) two cells east of the spot `at`, the ground round it made level.
func _pit_by(at: Vector3) -> void:
	var w = main.session.world
	var foot := Vector3i(floori(at.x / CELL), 0, floori(at.z / CELL))
	foot.y = w.surface_y(foot.x, foot.z)
	for dz in range(-2, 3):
		for dx in range(1, 6):
			var in_pit: bool = absi(dz) < 2 and dx in [2, 3, 4]
			for dy in range(-3, 3):
				var c := foot + Vector3i(dx, dy, dz)
				var to: int = Mat.AIR if dy >= 0 or in_pit and dy >= -Placed.PIT_DEEP else Mat.STONE
				if w.get_cell(c.x, c.y, c.z) != to:
					main.session.actions.build_cell(c, to)


## A grown tree that gives sap two cells east of the spot `at`, for a cup hung on its trunk (Placed.ON_TRUNK): the camp
## may lie far from the land such trees grow in.
func _sap_tree_by(at: Vector3) -> void:
	var w = main.session.world
	var foot := Vector3i(floori(at.x / CELL) + 2, floori(at.y / CELL + 0.01), floori(at.z / CELL))
	foot.y = w.surface_y(foot.x, foot.z)
	if w.get_cell(foot.x, foot.y, foot.z) != Mat.AIR:
		# Water: the camp may lie on a shore.
		return
	for i in Trees.SPECIES.size():
		if Trees.SPECIES[i].sap != "" and main.session.placed.sap_trunks(foot).is_empty():
			Growth.place(w, foot.x, foot.y, foot.z, i)


## The camp as the placing sees it, for a failure's message: the view's cut, the feet,
## the things set down and a map of the ground round the camp (surface level above the
## feet, T a tree, b a bush, # a thing, . a cell not loaded).
func _camp_report() -> String:
	var w = main.world
	var feet: Vector3i = main.controls.feet()
	var ch = main.chunks
	var out := "cut %d (target %d, manual %d, ground %d, level %d, on ground %s, indoor %s, hidden by %d), feet %s, step %s, things %d" % [
		ch.cut_level, ch.cut_target, ch.manual_level, ch.ground_level, main.player.level(), main.player.body.on_ground,
		ch.indoor, ch.hidden_by, feet, main.controls.step(), main.session.placed.things.size()]
	var who = main.host.player
	var now := Time.get_ticks_msec() / 1000.0
	var said := []
	for reason: String in who._nagged:
		said.append("%s %.0f s ago" % [reason, now - who._nagged[reason]])
	out += ", stamina %.1f, said: %s" % [who.vitals.stamina, ", ".join(said)]
	var taken := {}
	for e in main.session.placed.things:
		for dz in 2:
			for dx in 2:
				taken[Vector2i(e.cell.x + dx, e.cell.z + dz)] = true
	for z in range(feet.z - 6, feet.z + 7):
		var row := ""
		for x in range(feet.x - 6, feet.x + 7):
			var y: int = w.surface_y(x, z)
			var c := str(clampi(y + 1 - feet.y, 0, 9)) if y > 0 else "."
			if taken.has(Vector2i(x, z)):
				c = "#"
			elif w.trees.has(Vector2i(x, z)):
				c = "T"
			elif w.bushes.has(Vector2i(x, z)):
				c = "b"
			row += c
		out += "\n" + row
	return out


func _placed_count(id: String) -> int:
	return main.session.placed.things.filter(func(e: Dictionary) -> bool: return e.item == id).size()


## Throws away what is no longer wanted, so the bag keeps room. What only a recipe ahead
## needs (not the one being made, nor what is being got) keeps one stack: the wolves
## hunted for hides left six stacks of meat kept for a stew four recipes on, and the bag
## had no room for flint (2026-12-12).
func _tidy() -> void:
	var inv = main.host.player.inventory
	var kept := {}
	for i in inv.slots.size():
		var s = inv.slots[i]
		if s == null:
			continue
		if not _wanted(s[0]) or (kept.has(s[0]) and _only_ahead(s[0])):
			main.host.player.throw_away(i, s[1])
		kept[s[0]] = true


## Room in the bag for what recipe `r` makes `times` over: where slots are short, what lies in several of them goes down
## to one, but for what the recipes being made take themselves. Logs alone fill up to nine of the bag's slots, and once
## three were left for the four needles of one bar (main after #1813, 2026-12-25).
func _make_room(r: Dictionary, times: int) -> void:
	var inv = main.host.player.inventory
	var slots := ceili(float(r.count * times) / Items.stack_size(r.makes))
	var takes := {}
	for c: Dictionary in crafting:
		takes.merge(_materials(c, inv))
	var kept := {}
	for i in inv.slots.size():
		var s = inv.slots[i]
		if s == null or takes.has(s[0]) or inv.slots.count(null) >= slots:
			continue
		if kept.has(s[0]):
			main.host.player.throw_away(i, s[1])
		kept[s[0]] = true


## Whether item `id` is wanted only by a recipe ahead: not being got, not needed by a
## recipe being made, not a thing to set down or a tool.
func _only_ahead(id: String) -> bool:
	if seeking.has(id) or Items.get_item(id).get("prop", "none") != "none" or Items.get_item(id).get("tool", "none") != "none":
		return false
	var needed := {}
	for r: Dictionary in crafting:
		_needs_of(r, needed)
	return not needed.has(id) and not needed.keys().any(func(n: String) -> bool: return _vessel_of(n) == id)


# --- Getting things from the world ------------------------------------------------------

## One go at getting item `id` from the world. False when there is no way.
func _gather(id: String) -> bool:
	for s: Dictionary in Trees.SPECIES:
		if id == s.seed:
			return await _tree_seed(id)
	for b: Dictionary in Bushes.TYPES:
		if b.fruit != "" and Items.get_item(b.fruit).get("id", b.fruit) == id:
			return await _berries(id)
		if Items.get_item(b.item).get("id", b.item) == id:
			# Dug up whole with a shovel: given here, the run is about what is made of it.
			print("given %s ×2 (a bush dug up)" % Items.title(id))
			main.host.player.give(id, 2)
			return true
	for s: Dictionary in Trees.SPECIES:
		if id == s.twig:
			return await _branch()
		if id == s.log:
			# Hard wood off its own tree, the other logs off the nearest.
			return await _fell(s.seed if hard_wood.has(id) else "")
	# A wild plant that grows anywhere first (reeds), then one of some biomes only (cactus,
	# flax), then a sown one.
	for pass_ in 3:
		for p: Dictionary in Plants.BY_ID.values():
			if p.kind in ["giant", "weed"]:
				# Never wild: four ripe beds of its crop grow together into it, now and then; weeds come up on beds.
				continue
			var sown: bool = p.kind in ["crop", "sapling"]
			var anywhere: bool = p.get("biomes", []).is_empty()
			if [not sown and anywhere, not sown and not anywhere, sown][pass_] and (p.gives.has(id) or p.gives.has(id.get_slice(":", 1))):
				return await _mow(id, p.id)
	for m in Mat.RECORDS.size():
		var rec: Dictionary = Mat.RECORDS[m]
		if rec.mow_gives.has(id) or rec.mow_gives.has(id.get_slice(":", 1)):
			return await _mow(id, "")
	var snow := Mat.of_role("snow", -1)
	if snow >= 0 and Items.get_item(Mat.RECORDS[snow].item).get("id", "") == id:
		# Gathered by hand where snow lies (WorldActions.snow_gathered): a snowfall has
		# covered the land, on the server's clock and the copy's.
		main.session.clock.snow = 1.0
		if main.actions.clock != null and main.actions.clock != main.session.clock:
			main.actions.clock.snow = 1.0
		var got: bool = await _mow(id, "")
		# Out of winter the snow would lie a game day (Clock.SNOW_MELT), the grass under it
		# not mown: it is gone at once, as it came.
		main.session.clock.snow = 0.0
		if main.actions.clock != null and main.actions.clock != main.session.clock:
			main.actions.clock.snow = 0.0
		return got
	var mats: Array[int] = []
	for m in Mat.RECORDS.size():
		var rec: Dictionary = Mat.RECORDS[m]
		if Items.dug[m] == id or Items.get_item(rec.bonus).get("id", rec.bonus) == id:
			mats.append(m)
	if not mats.is_empty():
		return await _dig_for(id, mats)
	for kind: String in AiRules.SPECIES:
		if kind != AiRules.HUMAN and AiRules.SPECIES[kind].get("carcass", "") == id:
			return await _hunt(id)
	for kind: String in AiRules.SPECIES:
		if kind != AiRules.HUMAN and AiRules.SPECIES[kind].get("catch", "") == id:
			return await _fish(id)
	for kind: String in AiRules.SPECIES:
		if kind != AiRules.HUMAN and AiRules.SPECIES[kind].get("wool", "") == id:
			# Shorn off a tame animal (tests/unit/beasts/wildlife_test.gd tames and shears one):
			# here it is given, the run is about what is made of it.
			print("given %s ×8 (shorn off a tame %s)" % [Items.title(id), AiRules.SPECIES[kind].title])
			main.host.player.give(id, 8)
			return true
		if kind != AiRules.HUMAN and AiRules.SPECIES[kind].get("trapped", "") == id:
			# Caught in a baited trap (tests/unit/beasts/wildlife_test.gd catches one): given here.
			print("given %s (caught in a trap)" % Items.title(id))
			main.host.player.give(id, 1)
			return true
	return _fail("no way known to get %s from the world" % Items.title(id))


## A carcass `id`: the nearest animal on the ground that leaves one is struck with the
## action button, the strongest sword or knife in the bag in hand, until it falls (the
## player carried up to it after each blow, as it flees), and its carcass taken. One is
## let into the world by the player when none of them lives near: how animals come is
## not what is tested here. What only a bird leaves (a goose) comes off one let in with so
## little health left that it falls at the first blow: struck, a bird is gone into the air.
## A wild one's young is no prey, though it may be the nearest: no blow takes it (AiRules.BORN).
func _hunt(id: String) -> bool:
	var life = main.session.wildlife
	var kinds: Array = AiRules.SPECIES.keys().filter(func(k: String) -> bool:
		var spec: Dictionary = AiRules.SPECIES[k]
		return k != AiRules.HUMAN and spec.carcass == id and spec.health > 0 and not AiRules.BORN.has(k))
	var walk := kinds.filter(func(k: String) -> bool: return not AiRules.SPECIES[k].flies and not AiRules.SPECIES[k].swims)
	if kinds.is_empty():
		return _fail("no animal leaves %s" % Items.title(id))
	if not walk.is_empty():
		kinds = walk
	var inv = main.host.player.inventory
	var before: int = inv.count(id)
	var weapon := ""
	for s in inv.slots:
		if s != null and Tools.hunts(Tools.weapon(s[0])) and (weapon == "" or Tools.weapon(s[0]).power > Tools.weapon(weapon).power):
			weapon = s[0]
	main.controls.put_in_hand(weapon, -1, false)
	var prey = null
	for blow in 400:
		if prey == null or prey.gone or prey.aloft():
			prey = null
			var best := INF
			for a in life.animals:
				var d: float = a.pos.distance_to(main.player.position)
				if a.kind in kinds and not a.gone and not a.aloft() and d < best:
					prey = a
					best = d
			if prey == null or best > 40.0:
				var at: Vector3 = main.player.position + Vector3(2.0, 0.0, 0.0)
				at.y = life.ground(at.x, at.z)
				# The weakest kind: animals are rare now, so one is let in nearly every time,
				# and a bear each time makes the run last for ever.
				var weakest: String = kinds[0]
				for k: String in kinds:
					if AiRules.SPECIES[k].health < AiRules.SPECIES[weakest].health:
						weakest = k
				prey = life._add(weakest, at)
				if walk.is_empty():
					prey.health = 1
		# Close by, it is struck whichever way the player faces.
		await _go(prey.pos + Vector3(0.0, 0.0, 0.15))
		_rest()
		swings += 1
		main.controls.act_in_front()
		await process_frame
		if prey.gone and prey.health > 0:
			# It left the world unhurt to death (wandered off past the players' range).
			prey = null
			continue
		if prey.gone:
			# Room in the bag for it first: the wild plants' seeds and spores picked up with
			# what was mown take a slot a kind until the next tidy (CI 2026-12-16: a wolf's
			# carcass left on the ground with one slot free).
			_tidy()
			# What it leaves lies where it fell, which a running animal may have
			# reached past the player in the frames of the blow.
			# The client's world gets the drop from the host a few frames later: wait
			# by the clock, not by frames.
			var fell: Vector3 = prey.pos
			# By the clock and by frames both: on a loaded runner a frame of streaming
			# can take two seconds, and three seconds would then be a frame or two.
			var until := Time.get_ticks_msec() + 3000
			var frames := 0
			while Time.get_ticks_msec() < until or frames < WAIT_FRAMES:
				frames += 1
				# The carcass before what lies round it: a second stack of what only a recipe ahead needs is taken with
				# its whole heap, fills the bag and is thrown away again, at every try (main's run of #2075).
				await _tap_drop(id, fell)
				if inv.count(id) <= before:
					await _pick_up(main.player.position, 4)
				if inv.count(id) <= before:
					await _pick_up(fell, 4)
				if inv.count(id) <= before:
					# It fell where it was struck, down to the floor under it (into water,
					# off a ledge): the player goes to the carcass nearest that column.
					var lying := _drop_near(id, fell)
					if lying != Vector3.INF:
						await _go(lying)
						await _pick_up(lying, 4)
				if inv.count(id) > before:
					print("hunted %s: %s" % [AiRules.SPECIES[prey.kind].title, Items.title(id)])
					return true
				await process_frame
			return _fail("%s fell at %s, but its %s is not on the ground or the bag is full (%d slots free); nearest %s on the client %s, on the host %s, after %d frames" % [
				AiRules.SPECIES[prey.kind].title, fell, Items.title(id), inv.slots.count(null), Items.title(id), _drop_near(id, fell),
				_drop_near(id, fell, main.session.world), frames])
	return _fail("%s cannot be hunted down: %s at %s, the player at %s" % [Items.title(id), prey.kind if prey != null else "none",
		prey.pos if prey != null else Vector3.ZERO, main.host.player.position])


## The fishing window round the camp and where it was laid out (`_fish`).
var _fish_lay := {}
var _fish_lay_at := Vector2i.ZERO


## Fish `id`: from the layout of the land round the camp, the nearest shore by water of a
## biome where a fish that is caught as it lives, the player carried there, bait on the
## hook, and the rod cast into the water with the action button; once a fish bites at
## the float the button pulls it out. A fish is let into the water by the float when none
## of its kind swims near: how animals come is not what is tested here.
func _fish(id: String) -> bool:
	if _tool_of_kind("rod") == "" and not await _get_tool("rod"):
		return false
	var kinds: Array = AiRules.SPECIES.keys().filter(func(k: String) -> bool:
		return k != AiRules.HUMAN and AiRules.SPECIES[k].swims and AiRules.SPECIES[k].get("catch", "") == id)
	if kinds.is_empty():
		return _fail("no fish is caught as %s" % Items.title(id))
	var spec: Dictionary = AiRules.SPECIES[kinds[0]]
	var bait: String = Items.get_item(_tool_of_kind("rod")).get("ammo", "")
	var inv = main.host.player.inventory
	if bait != "" and inv.count(bait) == 0 and not await _obtain(bait, 2):
		return false
	var before: int = inv.count(id)
	var life = main.session.wildlife
	const STEP := 4
	const N := 400
	var x0 := floori(camp.x / CELL) - N * STEP / 2
	var z0 := floori(camp.z / CELL) - N * STEP / 2
	# The window round the camp is laid out once a run: 3-4 s a lay-out on CI, and the
	# hunting part fishes some 40 times (#1416 timed out at 1500 s).
	if _fish_lay.is_empty() or _fish_lay_at != Vector2i(x0, z0):
		_fish_lay = main.gen.lay_out(x0, z0, N, N, STEP)
		_fish_lay_at = Vector2i(x0, z0)
	var lay: Dictionary = _fish_lay
	var shores := []
	for j in N * N:
		if lay.water[j] >= 0:
			continue
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var i := j % N + d.x
			var k := j / N + d.y
			if i >= 0 and i < N and k >= 0 and k < N and lay.water[k * N + i] >= 0:
				var land := Vector2i(x0 + (j % N) * STEP, z0 + (j / N) * STEP)
				# Water of the fish's own biomes first; any other after (the fish let in).
				var far := 0.0 if _lives_in(spec, lay.biome[k * N + i]) else 1e9
				shores.append([far + Vector2(land).distance_to(Vector2(camp.x, camp.z) / CELL), land, d, far == 0.0])
				break
	shores.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var tried := 0
	for s: Array in shores:
		var land: Vector2i = s[1]
		tried += 1
		if tried > 4:
			break
		# Carried there, the land round made, then a dry cell with water ahead in reach.
		await _carry_to(land)
		_make_land(SEARCH)
		var spot := _shore_near(land, spec if s[3] else {})
		if spot.is_empty():
			print("no shore near %s for %s" % [land, Items.title(id)])
			continue
		await _go(spot[0])
		main.player.facing = SpriteSheet.direction_of(spot[1])
		# Into the hotbar's first slot: the client's bag shows only its own slots, and a
		# hand holding what it does not show is emptied.
		var rod := 0
		for i in inv.slots.size():
			if inv.slots[i] != null and inv.slots[i][0] == _tool_of_kind("rod"):
				rod = i
		var first = inv.slots[0]
		inv.slots[0] = inv.slots[rod]
		inv.slots[rod] = first
		inv.changed.emit()
		await process_frame
		await process_frame
		main.controls.put_in_hand(_tool_of_kind("rod"), -1, false)
		var angler = main.host.player
		var fishing = main.session.fishing
		for cast in 12:
			_rest()
			var water: Vector3 = main.session.actions.water_ahead(angler.position, spot[1], 5)
			if water == Vector3.INF:
				break
			# Other fish by the float would come to it first: let only this kind be near.
			# After a cast with no bite, those of this kind go too and one is put by the
			# float: the one near may be in other water within reach (a pond beside), lured
			# again and again and never coming.
			var ours := false
			for a in life.animals.duplicate():
				if a.gone or fishing.catch_of(a) == "" \
						or Vector2(a.pos.x - water.x, a.pos.z - water.z).length() > fishing.LURE_REACH + 2.0 * CELL:
					continue
				if a.kind in kinds and cast == 0:
					ours = true
				else:
					life.take(a)
			if not ours:
				var at := water + Vector3(spot[1].x, 0.0, spot[1].y) * 1.5
				if life.water_top(at.x, at.z) == -INF:
					at = water
				at.y = life.water_top(at.x, at.z) - life.DIP * CELL
				life._add(kinds[0], at)
			swings += 1
			main.controls.act_in_front()
			await process_frame
			await process_frame
			if not fishing.has_line(angler):
				continue
			var t0 := Time.get_ticks_msec()
			while not angler.bite and fishing.has_line(angler) and Time.get_ticks_msec() - t0 < 40000:
				await process_frame
			main.controls.act_in_front()
			await process_frame
			await process_frame
			if inv.count(id) > before:
				print("fished %s at %s after %d casts" % [Items.title(id), spot[0], cast + 1])
				return true
		print("no catch in 12 casts at %s for %s" % [spot[0], Items.title(id)])
	return _fail("no shore found where %s is caught (%d tried)" % [Items.title(id), tried])


## Whether a species of `spec` lives in biome `b` (any, without `biomes`, or `spec` empty).
static func _lives_in(spec: Dictionary, b: int) -> bool:
	return spec.get("biomes", []).is_empty() or (b >= 0 and b < Biomes.IDS.size() and Biomes.IDS[b] in spec.biomes)


## A dry standing spot within 16 cells of `col` with open water a few cells ahead in one of
## the four ways, of a biome fish of `spec` live in (any, `spec` empty): [world point,
## way], [] for none.
func _shore_near(col: Vector2i, spec: Dictionary) -> Array:
	var w = main.world
	var actions = main.session.actions
	for r in range(0, 17):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var x := col.x + dx
				var z := col.y + dz
				if w.water_col(x, z) != 0:
					continue
				var y: int = w.surface_y(x, z)
				if y <= 0 or w.get_cell(x, y, z) != Mat.AIR or w.get_cell(x, y + 1, z) != Mat.AIR or w.blocker_top(x, y, z) > 0.0:
					continue
				var at := (Vector3(x, y, z) + Vector3(0.5, 0.0, 0.5)) * CELL
				for way: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
					var water: Vector3 = actions.water_ahead(at, way, 5)
					if water != Vector3.INF and _lives_in(spec, main.gen.biome_of(floori(water.x / CELL), floori(water.z / CELL))):
						return [at, way]
	return []


## A branch off the nearest bush or tree crown that has one, by hand.
func _branch() -> bool:
	main.controls.put_in_hand("", -1, false)
	var who = main.character
	var w = main.world
	await _back_to("branch")
	for attempt in MAX_TRIPS:
		var best := {}
		var feet: Vector3i = main.controls.feet()
		for reach: int in _steps(SEARCH):
			_make_land(reach)
			var best_d := float(reach)
			for cell: Vector3i in w.bushes:
				var d := Vector2(cell.x - feet.x, cell.z - feet.z).length()
				if d < best_d and not _no_branch.has(cell) and main.actions.useful(who, {"bush": cell}):
					best = {"bush": cell}
					best_d = d
			for col: Vector2i in w.trees:
				var d := Vector2(col.x - feet.x, col.y - feet.z).length()
				if d < best_d and not _no_branch.has(col) and w.log_col(col.x, col.y) != 0 and main.actions.useful(who, {"tree": col}):
					best = {"tree": col}
					best_d = d
			if not best.is_empty():
				break
		if not best.is_empty():
			var at: Vector3i = best.bush if best.has("bush") else _foot(best.tree)
			await _stand_by(at)
			_rest()
			swings += 1
			if not main.gathering.gather(best):
				_tidy()
				if not main.gathering.gather(best):
					# Seen on CI (2026-12-18, -19) at one tree near (620, -830) of the hunting part: say what stood in the
					# way and try another rather than fail the run.
					var p: Vector3 = main.host.player.position / CELL
					print("hands take nothing from %s at %s (the body at %s, %.1f cells off, stamina %.0f), the bag: %s; another is tried" % [
						"a bush" if best.has("bush") else "a tree", at, p, Vector2(at.x + 0.5 - p.x, at.z + 0.5 - p.z).length(),
						float(who.get("stamina")) if who.get("stamina") != null else -1.0,
						main.host.player.inventory.slots.filter(func(sl) -> bool: return sl != null).map(func(sl) -> String: return str(sl))])
					_no_branch[best.bush if best.has("bush") else best.tree] = true
					continue
			await process_frame
			_found["branch"] = (Vector3(at) + Vector3(0.5, 1.0, 0.5)) * CELL
			return true
		if not await _trip():
			break
	return _fail("no bush or tree with branches found")


## Berries `id` picked by hand off the nearest bush that bears them ripe; when none is near,
## a trip to the biomes such bushes grow in, the one where they grow most first.
func _berries(id: String) -> bool:
	main.controls.put_in_hand("", -1, false)
	var w = main.world
	var kinds: Array[int] = []
	for i in Bushes.TYPES.size():
		var f: String = Bushes.TYPES[i].fruit
		if f != "" and Items.get_item(f).get("id", f) == id:
			kinds.append(i)
	var shares := {}
	for rec: Dictionary in Biomes.RECORDS:
		for pair: Array in rec.get("bush_shares", []):
			if pair[0] in kinds:
				shares[rec.id] = maxf(shares.get(rec.id, 0.0), float(pair[1]))
	var biomes: Array = shares.keys()
	biomes.sort_custom(func(a: String, b: String) -> bool: return shares[a] > shares[b])
	var inv = main.host.player.inventory
	await _back_to("bush " + id)
	for attempt in MAX_TRIPS:
		var best := Vector3i.MAX
		var feet: Vector3i = main.controls.feet()
		for reach: int in _steps(SEARCH * 3):
			_make_land(reach)
			var best_d := float(reach)
			for cell: Vector3i in w.bushes:
				var d := Vector2(cell.x - feet.x, cell.z - feet.z).length()
				if d < best_d and int(w.bushes[cell]) in kinds and main.actions.ripe(cell, Bushes.TYPES[w.bushes[cell]]):
					best = cell
					best_d = d
			if best != Vector3i.MAX:
				break
		if best != Vector3i.MAX:
			var before: int = inv.count(id)
			await _stand_by(best)
			_rest()
			swings += 1
			if not main.gathering.gather({"bush": best}):
				_tidy()
				if not main.gathering.gather({"bush": best}):
					return _fail("hands pick nothing off the bush at %s for %s" % [best, Items.title(id)])
			await process_frame
			_found["bush " + id] = (Vector3(best) + Vector3(0.5, 1.0, 0.5)) * CELL
			if inv.count(id) > before:
				return true
			continue
		if await _to_next_place(id, biomes, SEARCH * 3):
			continue
		if not await _trip():
			break
	return _fail("no bush found with ripe %s" % Items.title(id))


## Gathers by hand from the nearest tree whose seed is `id` (an acorn off an oak) while
## it has seeds left (in autumn); out of season fells such a tree for the seeds it leaves.
func _tree_seed(id: String) -> bool:
	if not _seeds_on_trees(id):
		return await _fell(id)
	main.controls.put_in_hand("", -1, false)
	var who = main.character
	var w = main.world
	for attempt in MAX_TRIPS:
		var best := Vector2i.MAX
		var best_d := INF
		var feet: Vector3i = main.controls.feet()
		_make_land(SEARCH)
		for col: Vector2i in w.trees:
			if Trees.SPECIES[w.trees[col]].seed != id:
				continue
			var d := Vector2(col.x - feet.x, col.y - feet.z).length()
			if d < best_d and d < SEARCH and w.log_col(col.x, col.y) != 0 and main.actions.useful(who, {"tree": col}) \
					and main.actions._gives(who, {"tree": col}) == [id]:
				best = col
				best_d = d
		if best != Vector2i.MAX:
			await _stand_by(_foot(best))
			_rest()
			swings += 1
			if not main.gathering.gather({"tree": best}):
				return _fail("hands take no %s from the tree at %s" % [Items.title(id), best])
			await process_frame
			return true
		if not await _trip():
			break
	return _fail("no tree with %s found" % Items.title(id))


## Whether a tree within reach of the player holds seeds `id` to gather by hand now.
func _seeds_on_trees(id: String) -> bool:
	var w = main.world
	var feet: Vector3i = main.controls.feet()
	for col: Vector2i in w.trees:
		if Trees.SPECIES[w.trees[col]].seed == id and Vector2(col.x - feet.x, col.y - feet.z).length() < SEARCH \
				and main.actions._gives(main.character, {"tree": col}) == [id]:
			return true
	return false


## Fells the nearest tree with an axe and takes up its logs (with `seed`, the nearest
## tree of the species with that seed, for the seeds it leaves).
func _fell(seed := "") -> bool:
	var hardness := 0
	for s: Dictionary in Trees.SPECIES:
		if seed != "" and s.seed == seed:
			hardness = int(s.hardness)
	if _axe_for(hardness) == "" and not await _get_axe(hardness):
		return false
	main.controls.put_in_hand(_axe_for(hardness), -1, false)
	var w = main.world
	# A tree of one species is rarer than any tree: it is looked for in the chunks held
	# (3x the reach) and with twice the trips, a felled one that left nothing (by the water)
	# spending one (main eecb5e4, 2026-12-16: 16 trips ran out, no other apple within SEARCH).
	var reach := SEARCH * (3 if seed != "" else 1)
	await _back_to("tree " + seed)
	for attempt in MAX_TRIPS * (2 if seed != "" else 1):
		var feet: Vector3i = main.controls.feet()
		var best := Vector2i.MAX
		for r: int in _steps(reach):
			_make_land(r)
			var best_d := float(r)
			for col: Vector2i in w.trees:
				var species: Dictionary = Trees.SPECIES[w.trees[col]]
				if seed != "" and species.seed != seed or not _fells(_axe_for(hardness), int(species.hardness)):
					continue
				var d := Vector2(col.x - feet.x, col.y - feet.z).length()
				if d < best_d and w.log_col(col.x, col.y) != 0 and Vector2(col.x, col.y).distance_to(
						Vector2(camp.x, camp.z) / CELL) > 6:
					best = col
					best_d = d
			if best != Vector2i.MAX:
				break
		if best != Vector2i.MAX:
			await _stand_by(_foot(best))
			var missed := 0
			for hit in 120:
				if not w.trees.has(best) or w.log_col(best.x, best.y) == 0:
					break
				_rest()
				swings += 1
				var before: int = main.actions.chops.get(best, 0)
				var trunk: Vector3i = main.actions.trunk_cell(main.host.player, best)
				main.controls.dig_at(trunk, Vector3i.UP)
				if not w.trees.has(best) or w.log_col(best.x, best.y) == 0 or main.actions.chops.get(best, 0) > before:
					missed = 0
					await process_frame
					continue
				# The blow did not reach the tree: refused (the body the server knows not
				# beside it yet on a busy machine, or pushed off; the axe gone from the
				# hand), or taken by an animal standing at the trunk (a tap there strikes
				# it, WorldActions._tap_animal). Main went red on this, 2026-11-14.
				missed += 1
				if missed % 5 == 0:
					var near := []
					for an in main.session.wildlife.animals:
						if Vector2(an.pos.x / CELL - best.x - 0.5, an.pos.z / CELL - best.y - 0.5).length() < 2.0:
							near.append(an)
					var axe := _axe_for(hardness)
					print("chopping %s missed %d times: body at %s, trunk %s, hand %s (on the client %s), %s in the bag (%d on the client), animals at the trunk %s" % [
							best, missed, main.host.player.position / CELL, trunk, main.host.player.held(), main.controls.held(),
							axe, main.character.inventory.count(axe), near.map(func(an) -> String: return an.kind)])
					# How animals come is not tested here: those at the trunk are let go.
					for an in near:
						main.session.wildlife._remove(an)
					if axe == "":
						return _fail("the axe broke chopping the tree at %s" % best)
					main.controls.put_in_hand(axe, -1, false)
					await _stand_by(_foot(best))
				await process_frame
			if w.trees.has(best) and w.log_col(best.x, best.y) != 0:
				return _fail("a tree at %s does not fall to the axe (body at %s)" % [best, main.host.player.position / CELL])
			if await _pick_up(Vector3(best.x + 0.5, feet.y, best.y + 0.5) * CELL, 14) == 0:
				# A tree by the water drops its logs into it: the next one, then.
				print("a felled %s at %s left nothing wanted" % [Trees.SPECIES[w.trees.get(best, 0)].id if w.trees.has(best) else "tree", best])
				continue
			_found["tree " + seed] = Vector3(best.x + 0.5, feet.y, best.y + 0.5) * CELL
			return true
		# A tree of one species (an apple for its apples) is looked for in a biome it grows in,
		# farther out each time, before the spiral of trips: an apple, only in meadows, by the
		# water at the camp dropped its apples into it and the spiral missed every meadow
		# (main after #1373, 2026-12-15).
		if seed != "" and await _to_next_place("tree " + seed, _tree_biomes(seed), SEARCH):
			continue
		if not await _trip():
			break
	return _fail("no tree found to fell")


## The biomes whose trees count the species with seed `seed`, ids.
func _tree_biomes(seed: String) -> Array:
	var out := []
	for b: Dictionary in Biomes.RECORDS:
		for t: String in b.get("trees", {}):
			var i: int = Trees.index(t)
			if i >= 0 and Trees.SPECIES[i].seed == seed and not b.id in out:
				out.append(b.id)
	return out


## Cuts grass by hand where it gives `id`: on grass with plant `plant` on it when given. One that comes up only in
## autumn's wave (Plants `autumn`: honey fungus, porcini) is looked for in the middle of autumn, the season put back after;
## one a rare phenomenon brings (`phenomenon`: feather grass of the steppe in bloom) with that one held at its height from
## then on (Calendar.pin).
func _mow(id: String, plant: String) -> bool:
	if Plants.BY_ID.get(plant, {}).get("phenomenon", false):
		var calendar = main.session.clock.calendar
		for r: Dictionary in Phenomena.ALL:
			if r.drifts.any(func(d: Dictionary) -> bool: return plant in [d.plant, d.mixed]):
				calendar.pin = r.id
		main.session.clock.look_at_calendar()
		return await _mow_now(id, plant)
	if not Plants.BY_ID.get(plant, {}).get("autumn", false):
		return await _mow_now(id, plant)
	var clock = main.session.clock
	var was := [clock.season, clock.season_clock]
	clock.season = clock.AUTUMN
	clock.season_clock = clock.season_days * 0.5
	var ok: bool = await _mow_now(id, plant)
	clock.season = was[0]
	clock.season_clock = was[1]
	return ok


func _mow_now(id: String, plant: String) -> bool:
	main.controls.put_in_hand("", -1, false)
	var w = main.world
	if Plants.BY_ID.get(plant, {}).get("after_rain", false):
		# It comes up only after rain (Clock.shrooms): the day after one.
		main.session.clock.shrooms = 1.0
		main.session.clock.soak = main.session.clock.SOAK_DAYS
	var hand := Tools.HAND
	await _back_to("grass " + id)
	for attempt in MAX_TRIPS:
		var feet: Vector3i = main.controls.feet()
		var best := Vector3i.MAX
		# A plant of some biomes only (a sundew in clumps by the bog pools) or of the banks
		# (cranberries in clumps by the water) is looked for farther, in the chunks held.
		var rec: Dictionary = Plants.BY_ID.get(plant, {})
		var far: bool = not rec.get("biomes", []).is_empty() or rec.get("grows", "") == "bank"
		var reach := SEARCH * (3 if far else 1)
		var biomes: Array = rec.get("biomes", []).map(func(b: String) -> int: return Biomes.IDS.find(b))
		var from := 0
		for r: int in _steps(reach):
			_make_land(r)
			var cols := _round(r)
			for i in range(from, cols.size()):
				var x := feet.x + cols[i].x
				var z := feet.z + cols[i].y
				if w.chunk_at(x, z) == null:
					continue
				var y: int = w.surface_y(x, z) - 1
				if y < 1 or _near_camp(x, z):
					continue
				# What grows in some biomes only is looked for in them (on water by the shore's, Grass.shore_biome).
				if far and not biomes.is_empty() and w.get_cell(x, y, z) != Mat.WATER and not w.biome_at(x, z) in biomes:
					continue
				var cell := Vector3i(x, y, z)
				if _uncut.get(cell, 0) >= UNCUT_TRIES or not main.actions.can_mow(cell, hand):
					continue
				if plant != "" and not main.actions.in_season(Grass.plants_on(w, x, y, z), cell).has(plant):
					continue
				best = cell
				break
			if best != Vector3i.MAX:
				break
			from = cols.size()
		if best != Vector3i.MAX:
			await _stand_by(best)
			_rest()
			swings += 1
			if not main.controls.dig_at(best, Vector3i.UP):
				return _fail("hands do not cut the grass at %s for %s" % [best, Items.title(id)])
			await process_frame
			# A cell cut again and again keeps its plant: out of reach, tried no more.
			_uncut[best] = _uncut.get(best, 0) + 1
			await _pick_up((Vector3(best) + Vector3(0.5, 1.0, 0.5)) * CELL, 3)
			_found["grass " + id] = (Vector3(best) + Vector3(0.5, 1.0, 0.5)) * CELL
			return true
		if plant != "":
			# A plant of the banks is looked for by a lake or a river too, after its biomes
			# (cranberries grow on any bank: the spiral of _trip, far out late in the run,
			# can miss the water 16 times, CI 2026-12-13).
			var places: Array = rec.get("biomes", []).duplicate()
			if rec.get("grows", "") == "bank":
				places.append_array(["river", "lake"])
			if await _to_next_place(plant, places, reach):
				continue
		if not await _trip():
			break
	return _fail("no grass found that gives %s" % Items.title(id))



## A trip to the next of `places` (biomes or LandLayout places, see _trip_to_place) for
## `key`, the search round the spot having reached `searched` cells; when every place was gone
## to, round again from the first, twice as far out each round, PLACE_ROUNDS rounds: a need
## that comes again late in the run (cranberries for the dyes after the jam, apples after
## an apple tree's fruit fell into water) found every place of its first round used up and
## was left to the spiral of _trip, which missed them (#1373, #1377). False when none is left.
func _to_next_place(key: String, places: Array, searched: int) -> bool:
	var at: Array = _place_trips.get(key, [0, 0])
	while at[1] < PLACE_ROUNDS:
		var next: int = await _trip_to_place(places, at[0], searched * (1 + 2 * at[1]))
		if next >= 0:
			_place_trips[key] = [next, at[1]]
			return true
		at = [0, at[1] + 1]
		_place_trips[key] = at
		if at[0] >= places.size():
			break
	return false

## A trip to the nearest place of the `k`-th of `biomes` (a plant that grows only there,
## a sundew of the bogs: its first biome is where it grows most; or a place of
## LandLayout.find_place without a mod's prefix, "river") twice as far from the
## camp as the search round it reached (`searched` cells), on fresh ground; a biome with no
## such place is passed over for the next. The index after the place gone to, -1 when none is left.
## (It used to stop at the first biome when the camp stood in it: find_place gave the camp
## itself, the trip was refused and its count never moved on, so mint of the meadows, the
## camp's biome, was sought only on the spiral of _trip, CI 2026-12-13 and 2026-12-15.)
func _trip_to_place(biomes: Array, k: int, searched: int) -> int:
	var from := Vector2i(floori(camp.x / CELL), floori(camp.z / CELL))
	var best := Vector2i.MAX
	while k < biomes.size() and best == Vector2i.MAX:
		var what: String = biomes[k].get_slice(":", 1) if ":" in biomes[k] else biomes[k]
		for r in range(ceili(searched * 2 / 16.0), 3000 / 16):
			var found: Array = main.gen.find_on_ring(what, from, r)
			if not found.is_empty():
				best = found[0]
				break
		k += 1
	if best == Vector2i.MAX:
		return -1
	await _carry_to(best)
	print("trip to %s at %s" % [biomes[k - 1], best])
	return k


## The columns within `reach` cells of one, as offsets, the nearest first, so a search takes the first that
## suits; those of a shorter reach come first in the same number (a search going on past it starts there).
func _round(reach: int) -> Array[Vector2i]:
	if not _rounds.has(reach):
		var out: Array[Vector2i] = []
		for dz in range(-reach, reach + 1):
			for dx in range(-reach, reach + 1):
				if dx * dx + dz * dz <= reach * reach:
					out.append(Vector2i(dx, dz))
		out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.length_squared() < b.length_squared())
		_rounds[reach] = out
	return _rounds[reach]


## Digs for `id` in the cells of materials `mats` (their item or their bonus), with the
## tool in the bag that digs them, a few cells down if need be.
func _dig_for(id: String, mats: Array[int]) -> bool:
	var w = main.world
	await _back_to("dig " + id)
	for attempt in MAX_TRIPS:
		var feet: Vector3i = main.controls.feet()
		var best := Vector3i.MAX
		var best_cost := INF
		# What digs each material met (_digger looks through the whole bag).
		var diggers := {}
		var from := 0
		for r: int in _steps(SEARCH):
			_make_land(r)
			var cols := _round(r)
			for i in range(from, cols.size()):
				var dist := cols[i].length()
				if dist >= best_cost:
					break
				var x := feet.x + cols[i].x
				var z := feet.z + cols[i].y
				var top: int = w.surface_y(x, z) - 1
				# Nor under a thing set down (WorldActions.dig_targets): one at the camp's corner stands past _near_camp.
				if top < 1 or _near_camp(x, z) or w.trees.has(Vector2i(x, z)) or w.blocker_top(x, top + 1, z) > 0.0:
					continue
				for depth in DEPTH:
					var y := top - depth
					var m: int = w.get_cell(x, y, z)
					if not diggers.has(m):
						diggers[m] = _digger(m)
					# Water holds the ground under it and along its shore (WorldActions.water_holds).
					if y < 1 or m == Mat.WATER or m == Mat.AIR or diggers[m] == "-" \
							or main.session.actions.water_holds(Vector3i(x, y, z)):
						break
					if mats.has(m):
						var cost := dist + depth * 6.0
						if cost < best_cost:
							best = Vector3i(x, top, z)
							best_cost = cost
						break
			if best_cost <= r:
				break
			from = cols.size()
		if best == Vector3i.MAX:
			# Nothing the tools in the bag dig: make one that digs these materials, unless one does
			# already (a stone pickaxe was made 21 times beside the copper one, #1645's metal part).
			var tool := _tool_recipe_for(mats)
			if tool != "" and mats.all(func(m: int) -> bool: return _digger(m) in ["-", ""]):
				if not await _obtain(tool, 1):
					return false
				continue
			if not await _trip():
				break
			continue
		# Down the column to the first cell of the materials wanted.
		await _stand_by(best)
		var y := best.y
		while y >= 1:
			var m: int = w.get_cell(best.x, y, best.z)
			if m == Mat.AIR:
				y -= 1
				continue
			var tool := _digger(m)
			if tool == "-" or m == Mat.WATER or main.session.actions.water_holds(Vector3i(best.x, y, best.z)):
				break
			main.controls.put_in_hand(tool, -1, false)
			if main.actions.too_far(main.host.player, Vector3i(best.x, y, best.z), Tools.of(tool).reach):
				# Too deep to reach from the hole's edge: down into it.
				await _go(Vector3(best.x + 0.5, y + 1, best.z + 0.5) * CELL)
			_rest()
			swings += 1
			if not main.controls.dig_at(Vector3i(best.x, y, best.z), Vector3i.UP):
				return _fail("%s does not dig %s at %s" % [Items.title(tool) if tool != "" else "Hands", Mat.RECORDS[m].title,
					Vector3i(best.x, y, best.z)])
			await process_frame
			await _pick_up((Vector3(best.x, y, best.z) + Vector3(0.5, 0.0, 0.5)) * CELL, 3)
			if mats.has(m):
				_found["dig " + id] = (Vector3(best) + Vector3(0.5, 1.0, 0.5)) * CELL
				return true
			if swings > MAX_SWINGS:
				return false
		return true
	return _fail("nothing found to dig for %s" % Items.title(id))


## The item in the bag that digs material `m` best ("" for bare hands), "-" for none: a
## shovel or a pickaxe before the hands, never an axe.
func _digger(m: int) -> String:
	var found := "-"
	for s in main.host.player.inventory.slots:
		if s != null and Tools.is_tool_item(s[0]) and Tools.can_dig(Tools.of(s[0]), m) and Tools.of(s[0]).tool != "axe":
			if found == "-" or found == "" or Tools.of(s[0]).tool == "shovel":
				found = s[0]
	if found == "-" and Tools.can_dig(Tools.HAND, m):
		found = ""
	return found


## The weakest tool a recipe makes that digs one of `mats`, "" for none. The first of them by the recipes' order
## would not do: that order asks no tool of the ore, so a steel pickaxe could be sent for to dig the iron it is made of.
func _tool_recipe_for(mats: Array[int]) -> String:
	var best := ""
	for r: Dictionary in order:
		var t := Tools.of(r.makes)
		if t != Tools.HAND and t.tool != "axe" and mats.any(func(m: int) -> bool: return Tools.can_dig(t, m)) \
				and (best == "" or t.power < Tools.of(best).power):
			best = r.makes
	return best


## Taps the `id` lying nearest the column of `at`, walked up to; nothing where none lies.
func _tap_drop(id: String, at: Vector3) -> void:
	var lying := _drop_near(id, at)
	if lying == Vector3.INF:
		return
	if lying.distance_to(main.host.player.position + Vector3(0.0, 0.5, 0.0)) > main.gathering.REACH:
		await _go(lying)
	_rest()
	var key := WorldData.chunk_key(floori(lying.x / CELL), floori(lying.z / CELL))
	var list: Array = main.world.drops.get(key, [])
	for i in list.size():
		if list[i][1] == lying and Items.get_item(list[i][0]).get("id", list[i][0]) == id:
			main.gathering.gather({"drop": [key, i]})
			return


## Takes up the wanted things lying within `radius` cells of `at` (world units), each
## with a tap as the game does; returns how many were taken.
## Where the nearest thing `id` lies on the ground in the chunks round `at`, measured
## across the ground (any height), or INF for none.
func _drop_near(id: String, at: Vector3, world = null) -> Vector3:
	if world == null:
		world = main.world
	var best := Vector3.INF
	var home := WorldData.chunk_key(floori(at.x / CELL), floori(at.z / CELL))
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			for d: Array in world.drops.get(home + Vector2i(dx, dz), []):
				var p: Vector3 = d[1]
				if Items.get_item(d[0]).get("id", d[0]) == id and (best == Vector3.INF
						or Vector2(p.x - at.x, p.z - at.z).length() < Vector2(best.x - at.x, best.z - at.z).length()):
					best = p
	return best


func _pick_up(at: Vector3, radius: float) -> int:
	var w = main.world
	var took := 0
	var home := WorldData.chunk_key(floori(at.x / CELL), floori(at.z / CELL))
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var key := home + Vector2i(dx, dz)
			var i: int = w.drops.get(key, []).size() - 1
			while i >= 0:
				var list: Array = w.drops.get(key, [])
				if i < list.size():
					var d: Array = list[i]
					if d[1].distance_to(at) <= radius * CELL and _wanted(Items.get_item(d[0]).get("id", d[0])):
						_rest()
						var before: int = main.host.player.inventory.count(d[0])
						if d[1].distance_to(main.host.player.position + Vector3(0.0, 0.5, 0.0)) > main.gathering.REACH:
							# Walked up to, as a tap on it does (what a felled tree leaves lies wide).
							await _go(d[1])
							i = mini(i, w.drops.get(key, []).size() - 1)
						# (The body takes some by itself on the way: the list may be another now.)
						if i >= 0 and w.drops[key][i] == d:
							main.gathering.gather({"drop": [key, i]})
						took += main.host.player.inventory.count(d[0]) - before
				i -= 1
	_tidy()
	return took


# --- Moving about ------------------------------------------------------------------------

## Carries the player to `at` (world units) and lets the game run two frames.
func _go(at: Vector3) -> void:
	main.player.position = at
	main.host.place(main.player.position)
	await process_frame
	# The server has the body where it was carried a frame later: a swing at once
	# could still be judged from where it stood before.
	await process_frame
	# On a busy machine it can take longer (a station at the camp not yet near, 2026-11-01).
	var until := Time.get_ticks_msec() + 3000
	while Vector2(main.host.player.position.x - at.x, main.host.player.position.z - at.z).length() > 0.5 \
			and Time.get_ticks_msec() < until:
		await process_frame


## Puts the player on open ground beside `cell`, facing it.
func _stand_by(cell: Vector3i) -> void:
	var w = main.world
	# Level with it first: from the top of a cliff over a tree's foot no blow reaches the trunk.
	for off: int in [1, 4]:
		for r in range(1, 5):
			for dz in range(-r, r + 1):
				for dx in range(-r, r + 1):
					if maxi(absi(dx), absi(dz)) != r or off == 1 and r > 1:
						continue
					var x := cell.x + dx
					var z := cell.z + dz
					var y := _stand_y(x, z, cell.y, off)
					if y <= 0 or w.trees.has(Vector2i(x, z)) or w.blocker_top(x, y, z) > 0.0:
						continue
					await _go((Vector3(x, y, z) + Vector3(0.5, 0.0, 0.5)) * CELL)
					main.player.facing = SpriteSheet.direction_of(Vector2(-dx, -dz))
					return
	await _go((Vector3(cell) + Vector3(0.5, 1.0, 0.5)) * CELL)


## The level a body stands on in column (`x`, `z`) within `off` of level `near`, under a low crown's leaves too (walked
## through; the axe reaches the cells next to the body only): ground with two cells of air or leaves over it. 0 for none.
func _stand_y(x: int, z: int, near: int, off := 4) -> int:
	var w = main.world
	var open := [Mat.AIR, Mat.LEAVES]
	for y in range(mini(near + off, w.size_y - 2), maxi(near - off, 1) - 1, -1):
		if w.get_cell(x, y, z) in open and w.get_cell(x, y + 1, z) in open and not w.get_cell(x, y - 1, z) in open \
				and w.get_cell(x, y - 1, z) != Mat.WATER:
			return y
	return 0


## Goes to where `key` (what is sought, see _found) was last found, when that is farther off than the search
## round the player: each search starts there rather than at the camp, where things are made and which is soon
## mown, felled and dug bare. With nothing left there a trip further out follows. (Digging went on along the
## spiral from the camp each time: the sand of the glass took 46 of the "other" part's 88 trips, 2026-12-22.)
func _back_to(key: String) -> void:
	var at: Vector3 = _found.get(key, Vector3.INF)
	_found.erase(key)
	if at != Vector3.INF and Vector2(at.x - main.player.position.x, at.z - main.player.position.z).length() >= SEARCH * CELL * 0.5:
		await _carry_to(Vector2i(floori(at.x / CELL), floori(at.z / CELL)))


## Carries the player to column `col`, its chunk made first, and sets them down on its ground.
func _carry_to(col: Vector2i) -> void:
	_make_chunk(WorldData.chunk_key(col.x, col.y))
	await _go(Vector3(col.x + 0.5, maxi(main.world.surface_y(col.x, col.y), 1), col.y + 0.5) * CELL)


## Makes the land within `reach` cells of the player, of the chunks the session makes round one. The rest of
## the zone and the client's meshes come a step a frame meanwhile, as in the game, and are not waited for: a
## trip used to wait for all 121 chunks of them, most of the test's time, and a search looks at 9 to 25.
func _make_land(reach: int) -> void:
	var at := Vector2i(floori(main.player.position.x / CELL), floori(main.player.position.z / CELL))
	var home := WorldData.chunk_key(at.x, at.y)
	var zone: Vector2i = Vector2i.ONE * int(main.session.reach())
	var from := WorldData.chunk_key(at.x - reach, at.y - reach).max(home - zone)
	var to := WorldData.chunk_key(at.x + reach, at.y + reach).min(home + zone)
	for z in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			_make_chunk(Vector2i(x, z))


## Makes chunk `key` at once if it is not made yet: its cells, trees and bushes (WorldGen.SHAPED), all that a
## search looks at.
func _make_chunk(key: Vector2i) -> void:
	if main.gen.stages.get(key, 0) < WorldGen.SHAPED:
		main.session.make_chunk(key)


## How far round the player a search looks, step by step up to `reach` cells: what is near is found without
## waiting for the far land to be made (see _make_land).
func _steps(reach: int) -> Array:
	return [CHUNK, SEARCH, reach] if reach > SEARCH else [CHUNK, SEARCH]


## Goes further out from the camp, along a spiral of chunks.
func _trip() -> bool:
	trips += 1
	if trips > ALL_TRIPS:
		return false
	var turn := trips * 2.4
	var r := (2.0 + trips * 1.5) * CHUNK
	var col := Vector2i((Vector2(camp.x, camp.z) / CELL + Vector2(cos(turn), sin(turn)) * r).round())
	await _carry_to(col)
	print("trip %d to %s" % [trips, col])
	return true


## The lowest log of the tree with its trunk in `col`.
func _foot(col: Vector2i) -> Vector3i:
	var logs: int = main.world.log_col(col.x, col.y)
	return Vector3i(col.x, WorldData.level_of(logs & -logs), col.y)


## Whether column (x, z) is among the things set down at the camp (rings of 3, 6 and 9
## cells round it, see _place, and a station is two cells wide): not dug there.
func _near_camp(x: int, z: int) -> bool:
	return Vector2(x + 0.5, z + 0.5).distance_to(Vector2(camp.x, camp.z) / CELL) < 12.0


## Tiredness, hunger, thirst and sleep are not tested here.
func _rest() -> void:
	var v = main.host.player.vitals
	v.stamina = v.MAX
	v.health = v.MAX
	v.satiety = v.MAX
	v.water = v.MAX
	v.energy = v.MAX
