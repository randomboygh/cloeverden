extends RefCounted
## The ways things come about in the loaded set (docs/specifications/BUNDLE_SYSTEM.md, section 11): every
## record's reference fields (Content.refs, by LINKS) and the fields that say an item comes some other way
## (a field's `way` in the schema: washed up by a storm, caught with a net), each a way to the thing it gives.
## The first part of the content graph (content_graph.gd extends it with what the start comes to and the
## checks); the game asks it alone, for where an item comes from (`of`, the knowledge book, the craft window's
## search): `new()` builds it for the set loaded now, `shared()` keeps one for the set while it is the same.

const Content := preload("res://src/shared/content/content.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Items := preload("res://src/shared/content/items.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Starts := preload("res://src/shared/content/starts.gd")
const Tools := preload("res://src/shared/content/tools.gd")

## What each reference field ("kind.field", see Content.refs) is to the graph: `gives` —
## what it names comes from the record by the field's action (`via`, under its rule of the
## hands, see can_do); `makes` — what it names comes into the world from the item had (set
## down, planted, sown) or from the animal (its young, what that grows up into); `grows` — a biome grows it; `lives` — the record lives in the
## world when one of what it names is there; `made`, `also`, `needs`, `station` — a
## recipe's product, by-products, what it uses up and station; `start`,
## `camp` — the start's bag and the things it sets
## down by the spawn; `serves` — a station set down stands for the ones it names; `rots` —
## what food turns into when it spoils (and a berry picked after the frost, `frosted`); `empties`, `fills` — what a vessel becomes drunk
## from, filled at water; `writes` — what a blank book becomes written in; `wears` — what ground becomes walked over often (a path); `burns` —
## what ground becomes after a forest fire, stage by stage; `hives` — what a beehive set down
## fills with, `settles` — the colony that settles in it by itself (and lives there: its use); `taps` — a tree's sap
## runs into a cup hung on its trunk; `milks` — milked off a tame animal with an empty pail in the hand; `use` — a
## use only (mending, an animal's food); `era` — the era of an item (see era). A field not
## here fails graph_test: the graph must know every link.
const LINKS := {
	"materials.item": "gives", "materials.bonus": "gives", "materials.finds": "gives", "materials.mow": "gives", "materials.mow_gives": "gives", "materials.tread": "wears", "materials.scorch": "burns", "materials.regrow": "burns",
	"items.place": "makes", "items.plant": "makes", "items.sow": "makes", "items.crop": "makes", "items.tree": "makes", "items.pips": "gives", "items.repair": "use", "items.found.lands": "use", "items.washes": "use", "items.ashes": "gives", "items.melts_to": "gives", "items.ammo": "use", "items.stands_for": "picture", "items.quiver_of": "picture", "items.shot.bursts": "picture", "items.shot.spent": "empties", "items.fish_trap.bait": "use", "items.night_catch.item": "gives", "items.night_catch.bait": "use", "items.refill_with": "use", "items.photo_needs": "use",
	"items.serves": "serves", "items.bellows.stations": "use", "items.rots_to": "rots", "items.ferments.to": "ferments", "items.ferments.inside": "use", "items.burns_to": "rots", "items.refills_to": "fills", "items.gnawed": "rots", "items.empties_to": "empties", "items.fills_to": "fills", "items.fills_salty_to": "fills", "items.catches_to": "fills", "items.draws_with": "use",
	"items.wilts_to": "rots", "items.frosted": "rots", "items.cleared_to": "empties", "items.hangs_as": "empties", "items.statue_longer": "empties", "items.lies_as": "empties", "items.sticks_as": "empties",
	"items.opens.to": "gives", "items.opens.other": "gives", "items.casts_to": "gives", "items.sky_lantern.lands_as": "gives", "items.buries_to": "gives", "items.treasure": "treasure", "items.loot": "use", "items.pan.finds": "pans", "items.pan.lode": "pans",
	"items.web.gives": "gives",
	"items.vine.makes": "vines", "items.tub.fruit": "tubs", "items.vine.cutting": "use", "items.hedge.bush": "use", "items.hedge.leaf": "use", "items.hedge.gives": "gives",
	"items.music_box": "use",
	"items.writes_to": "writes", "items.note.to": "writes",
	"items.hive.comb": "hives", "items.hive.bees": "settles", "items.hive.stung": "use", "items.swarm.stung": "use",
	"creatures.likes": "use", "creatures.loves": "use", "creatures.garden_plants": "use", "creatures.garden_bushes": "use", "creatures.garden_trees": "use", "creatures.biomes": "lives", "creatures.strays_to": "lives", "creatures.wild_breeds.biome": "lives", "plants.biomes": "lives", "plants.on": "lives", "plants.over_ore": "lives", "creatures.carcass": "gives", "creatures.catch": "gives", "creatures.wool": "gives", "creatures.milk": "milks", "creatures.lays": "gives", "creatures.digs_up.item": "gives", "creatures.touch_ill": "use", "creatures.sheds": "gives", "creatures.trophy": "gives", "creatures.casts": "gives", "creatures.dung": "gives", "creatures.bite_ill": "use", "creatures.brings.item": "gives", "creatures.roots.item": "gives", "creatures.mate": "use", "creatures.young": "makes", "creatures.grows_to": "makes", "creatures.raised": "makes", "creatures.tames_to": "makes", "creatures.den": "use", "creatures.trapped": "gives", "creatures.tame_food": "use", "creatures.trap_in": "use", "creatures.trap_bait": "use",
	"trees.seed": "gives", "trees.log": "gives", "trees.twig": "gives", "trees.fruit": "gives", "trees.sap": "taps",
	"bushes.fruit": "gives", "bushes.twig": "gives", "bushes.item": "gives",
	"biomes.trees": "grows", "biomes.bushes": "grows", "biomes.cave_floor": "grows", "biomes.cave_walls": "grows", "biomes.pools": "grows", "biomes.crystals": "grows", "biomes.by_water": "grows", "biomes.ground": "grows", "biomes.ground_below": "grows", "biomes.ground_above": "grows", "biomes.moss": "grows", "biomes.crater": "grows", "biomes.instead_of": "lives", "biomes.under": "lives",
	"recipes.makes": "made", "recipes.also.item": "also", "recipes.needs": "needs",
	"recipes.at": "station",
	"starts.bag": "start", "starts.camp.item": "camp",
	"plants.gives": "gives", "plants.finds": "gives", "plants.root": "gives", "plants.breaks_to": "gives", "plants.tree": "grows", "plants.giant": "grows",
	"plants.crosses.makes": "grows", "plants.crosses.with": "use",
	"camps.biomes": "lives", "camps.things.item": "use", "camps.cells.block": "use", "camps.lies.item": "use", "camps.loot": "use", "camps.note": "use",
	"phenomena.biomes": "lives", "phenomena.drifts.plant": "grows", "phenomena.drifts.mixed": "grows", "phenomena.runs": "use", "phenomena.flocks": "use",
	"items.era": "era",
	# A book article, its tips and its milestones only show the thing's icon: no way of the graph.
	"guide.item": "picture", "guide.tips.item": "picture", "guide.steps.item": "picture", "guide.finds.item": "picture",
	"guide.phenomena": "use",
	# A collectible card is a picture of what earns it, or of the thing of a collection: nothing comes of it.
	"cards.of": "picture",
	"cards.ways.biome": "picture", "cards.ways.creature": "picture", "cards.ways.item": "picture",
	"cards.ways.tree": "picture", "cards.ways.plant": "picture", "cards.ways.phenomenon": "picture", "cards.ways.blueprint": "picture",
	"skills.item": "picture",
	# What a pot takes and makes is told by `meal.made` (its `way`).
	"items.pot.kind": "use", "items.meal.has": "use", "items.meal.at": "use", "items.meal.water": "use",
}
## The links by which a record uses an item (see uses).
const USED_BY := ["consumes", "requires", "requires_station", "repaired_with"]

## How each way is told in a message (see _why).
const TOLD := {"world": "the world", "start": "the start", "special": "a special source", "craft": "made",
	"recipe": "made by", "also": "a by-product of", "spawns": "grown by", "lives": "living in", "is": "being", "place": "set down from",
	"plant": "planted from", "sow": "sown from", "dig": "dug from", "mow": "mown from", "fell": "felled from",
	"gather": "gathered from", "dig_out": "dug out of", "hunt": "hunted", "fish": "fished from", "shear": "shorn from", "milk": "milked from", "eat": "left of eating", "trap": "trapped from", "lay": "laid by", "shed": "shed by", "bring": "brought by", "root": "rooted up by", "tap": "tapped from", "leave": "left by", "hatch": "the young of", "grow": "grown up from", "serves": "stood in for by", "spoil": "spoiled from", "ferment": "fermented from", "ripen": "ripened from", "hive": "gathered in",
	"empty": "emptied from", "write": "written in", "fill": "filled from", "burn": "left by the fire of", "melt": "left by the melting of",
	"wash": "washed up by a storm on", "open": "opened from", "cast": "sent by sea in", "fly": "let go into the sky as", "bury": "got by burying", "treasure": "dug up by", "tread": "trodden from", "net": "caught with a net from",
	"pan": "washed out of a river with", "cook": "cooked out of anything with"}

## How many records of a kind one part of the making goes over (_ref_ways).
const PART := 250

## Every way a thing comes about: {"to": key, "via": how ("world", "start", "special", an
## action of ContentLinks.ACTIONS, "wash" for one a storm washes up on the sand, "craft" for a recipe made, "recipe" for its product, "also"
## for a by-product, "spawns", "lives", "is" for a tool of a kind, "serves" for a station
## another stands in for),
## "from": the key it comes from or "", "needs": the keys it takes besides (a recipe's
## materials, station and tools; the tool a thing is set down with), "act":
## the action whose rule of the hands a tool had must keep, "" for none, "step": 1 for a
## recipe's product or by-product}.
## Keys: "kind/id" for a record in the world or had (`items/` in the bag), "placed/<item>"
## for a thing standing in the world, "tool/<kind>" for a tool of that kind in the bag, "group/<word>"
## for any item of a group (an item's `groups`, a recipe's `any`: Crafting.GROUP).
var ways: Array = []
## Key -> the ways that give it (see ways), reached or not.
var sources := {}
## Key -> the ways that come from it (see ways): what juice ferments into, what a waterskin is filled.
var leads := {}
## The one kept for the game while the loaded set is the same (see shared).
static var _shared: RefCounted = null
static var _shared_of: Dictionary = {}
## Item key -> [link, key of the record that uses it] for each link of USED_BY, a group of a recipe's `any` it is one
## of, and an animal's food (`feeds_on`).
var uses := {}
## Records of the set by key ("items/resources:log"), "placed/" keys by their item's.
var records := {}
## The parts of the making still to do, in their order (step).
var _parts: Array[Callable] = []


## `whole` false: nothing is made yet, `step` makes a part at a time.
func _init(whole := true) -> void:
	_parts = [_take_records, _world_ways, _item_ways, _field_ways, _recipe_ways]
	for kind: String in Content.SCHEMAS:
		for ref: Array in Content.refs(kind):
			for from in range(0, Content.records(kind).size(), PART):
				_parts.append(_ref_ways.bind(kind, ref, from))
	if whole:
		_build()


## The ways of the set loaded now, built once while it is the same (a hot reload of the mods builds them anew):
## the knowledge book and the craft window's search ask it (~50 ms on a PC the first time, unless made ahead: begun).
static func shared() -> RefCounted:
	var w := begun()
	while w.step():
		pass
	return w


## The shared ways as far as they are made: the game makes them ahead a part a frame (NearestSteps.prepare_part).
static func begun() -> RefCounted:
	if _shared == null or not is_same(_shared_of, Items.BY_ID):
		_shared_of = Items.BY_ID
		_shared = load("res://src/shared/content/content_ways.gd").new(false)
	return _shared


## Makes the next part of the ways; false with none left.
func step() -> bool:
	if _parts.is_empty():
		return false
	_parts.pop_front().call()
	return true


## The ways to item `id` (see ways) but its recipes (the knowledge book tells them whole), the record it
## comes from in each ("" for none, a key as in ways).
func to_item(id: String) -> Array:
	return (sources.get("items/" + id, []) as Array).filter(func(w: Dictionary) -> bool:
		return not w.via in ["recipe", "craft", "is", "special", "start"])


## Whether the world gives item `id` of itself, by whatever way: out of a cell it lays, off a plant or a tree that grows
## in it, from a beast that lives there, washed up by the sea.
func given(id: String) -> bool:
	return to_item(id).any(func(w: Dictionary) -> bool: return in_world(w.from) if w.from != "" else true)


## Whether the record of key `key` is in the world as the generator makes it, not only set down or sown by a player.
func in_world(key: String) -> bool:
	return (sources.get(key, []) as Array).any(func(w: Dictionary) -> bool: return w.via in ["world", "spawns", "lives"])


## The biomes the record of key `key` is found in, their keys; [] for anywhere (or nowhere: see in_world).
func lands(key: String) -> Array:
	var out := []
	for w: Dictionary in sources.get(key, []):
		# (Every plant of a picture of its own is told to be in the world, its lands besides.)
		if w.via == "world" and not key.begins_with("plants/"):
			return []
		if w.via in ["spawns", "lives"] and w.from.begins_with("biomes/") and not w.from in out:
			out.append(w.from)
	return out


## The ways from item `id` to other items (juice ferments into cider, a waterskin is filled, a lamp burns
## empty, a bottle opened, milk turns sour), rotting (`rots_to` what is no food), which every food does, left out.
func item_leads(id: String) -> Array:
	var out := []
	var rots_to := str(Items.get_item(id).get("rots_to", ""))
	for w: Dictionary in leads.get("items/" + id, []):
		var to: String = w.to
		if to.begins_with("items/") and not (w.via == "spoil" and to.substr(6) == rots_to and Items.food(rots_to) <= 0.0):
			out.append(w)
	return out


## The items of item_leads, each once.
func from_item(id: String) -> Array:
	var out := []
	for w: Dictionary in item_leads(id):
		if not str(w.to).substr(6) in out:
			out.append(str(w.to).substr(6))
	return out


## The keys way `w` takes: where it comes from and what it needs besides.
static func takes(w: Dictionary) -> Array:
	return ([w.from] if w.from != "" else []) + w.needs


## Whether tool `t` does action `act` to the record of key `from`, by the rules of the
## hands (Tools, as WorldActions asks them): a cell is dug by what digs it (what comes of it, `to`, may need a stronger
## tool: its `found.power`), a deposit broken off by what breaks it; its own top is
## cut only by what cuts low (Tools.mows_low), a plant on it by what mows at all, low grass
## (a tuft) again only low; a tree is felled, a bush dug out, seeds, twigs and berries
## gathered by hand.
func can_do(act: String, t: Dictionary, from: String, to := "") -> bool:
	var r: Dictionary = records.get(from, {})
	match act:
		"dig":
			if from.begins_with("plants/"):
				return Tools.can_break(t, r)
			return Tools.can_dig(t, Mat.index(r.id)) and int(t.get("power", 0)) >= int(records.get(to, {}).get("found", {}).get("power", 0))
		"mow":
			if from.begins_with("materials/"):
				return r.mow != "" and Tools.mows_low(t)
			return Tools.mows_low(t) if r.get("kind", "") == Plants.KINDS.TUFT else Tools.mows(t)
		"fell":
			return Tools.can_fell(t, r)
		"gather":
			return Tools.can_gather(t)
		"dig_out":
			return Tools.can_dig_out(t)
		"fish":
			return Tools.can_fish(t)
	return true


## Whether bare hands do the action of way `w` (or it has none).
func by_hand(w: Dictionary) -> bool:
	return w.act == "" or can_do(w.act, Tools.HAND, w.from, w.to)


## Builds the ways whole (the content graph adds what the start comes to and its checks).
func _build() -> void:
	while step():
		pass


func _take_records() -> void:
	for kind: String in ["materials", "items", "trees", "bushes", "plants", "creatures", "biomes", "recipes", "starts",
			"blueprints"]:
		for r: Dictionary in Content.records(kind):
			records["%s/%s" % [kind, r.id]] = r


## What the world has of itself.
func _world_ways() -> void:
	_way("starts/" + Starts.START.id, "world")
	# The world as the generator makes it: every biome; the cells it lays (core's and those
	# of the roles, every ore; a trunk's and a crown's are a tree's, felled rather than dug); the plant
	# of each kind and every plant of its own picture (Grass).
	for r: Dictionary in Content.records("biomes"):
		_way("biomes/" + r.id, "world")
	for id: String in Mat.KNOWN.values():
		_way("materials/" + id, "world")
	for role: String in Mat.ROLES:
		var m := Mat.of_role(role, -1)
		if m >= 0 and not role in ["trunk", "crown"]:
			_way("materials/" + Mat.IDS[m], "world")
	# Every ore with a share of the veins (Mat.ORES), not only the last.
	for m: int in Mat.ORES:
		_way("materials/" + Mat.IDS[m], "world")
	# Every coral of the reefs round far islands.
	for m: int in Mat.CORALS:
		_way("materials/" + Mat.IDS[m], "world")
	# What falls from the sky lies in the lands it comes down in.
	for r: Dictionary in Content.records("phenomena"):
		for role: String in Phenomena.FALLEN if Phenomena.falls(r) else []:
			var m := Mat.of_role(role, -1)
			for biome: String in r.biomes if m >= 0 else []:
				_way("materials/" + Mat.IDS[m], "lives", "biomes/" + biome)
	for kind: String in Plants.KINDS.values():
		if kind != Plants.KINDS.CUSTOM and Plants.of_kind(kind) != "":
			_way("plants/" + Plants.of_kind(kind), "world")
	for c: Dictionary in Plants.CUSTOM:
		_way("plants/" + c.id, "world")
	# A kind without biomes lives anywhere, but one that only hatches or is born (no `count`, another's `young`).
	var young := {}
	for r: Dictionary in Content.records("creatures"):
		if r.young != "":
			young[r.young] = true
	for r: Dictionary in Content.records("creatures"):
		if r.biomes.is_empty() and not (int(r.count) == 0 and young.has(r.id)):
			_way("creatures/" + r.id, "world")


## What an item is besides: set down, a tool of its class, one of a group.
func _item_ways() -> void:
	var cases := []
	for id: String in Items.IDS:
		if int(Items.get_item(id).get("pins", 0)) > 0:
			cases.append("placed/" + id)
	# Each item of a group a recipe takes any of (`any`) is of use to it.
	for r: Dictionary in Content.records("recipes"):
		for g: String in r.any:
			for id: String in Items.in_group(g):
				if not uses.has("items/" + id):
					uses["items/" + id] = []
				uses["items/" + id].append(["consumes", "recipes/" + r.id])
	for id: String in Items.IDS:
		var item := Items.get_item(id)
		# Its use: pinned in a case on a wall (an item with `pins`, Placed.tap_pin).
		if item.get("insect", {}).get("here", false):
			for case: String in cases:
				if not uses.has("items/" + id):
					uses["items/" + id] = []
				uses["items/" + id].append(["pinned_in", case])
		if item.prop != "none":
			_way("placed/" + id, "place", "items/" + id, ["tool/" + item.place_tool] if item.place_tool != "none" else [])
			records["placed/" + id] = item
		if item.tool != "none":
			_way("tool/" + item.tool, "is", "items/" + id)
		for g: String in item.groups:
			_way(Crafting.GROUP + g, "is", "items/" + id)


## What each recipe takes.
func _recipe_ways() -> void:
	for r: Dictionary in Crafting.RECIPES:
		var needs := []
		for id: String in r.needs.keys():
			if not needs.has("items/" + id):
				needs.append("items/" + id)
		if r.at != "":
			needs.append("placed/" + r.at)
		for kind: String in r.tools:
			needs.append("tool/" + kind)
		for g: String in r.any:
			needs.append(Crafting.GROUP + g)
		_way("recipes/" + r.id, "craft", "", needs)


## The ways that references `ref` (Content.refs) of the records of `kind` name: of PART of them, from record `first` on.
func _ref_ways(kind: String, ref: Array, first: int) -> void:
	var spec: Dictionary = ref[1]
	var of := Content.target(spec)
	var link: String = LINKS.get("%s.%s" % [kind, ref[0]], "")
	var top: String = str(ref[0]).get_slice(".", 0)
	for r: Dictionary in Content.records(kind).slice(first, first + PART):
		# Most records leave most fields empty: skipped before their ids are read.
		var v: Variant = r.get(top)
		if v == null or (v is String and v == "") or ((v is Array or v is Dictionary) and v.is_empty()) \
				or (v is Dictionary and v.is_read_only()):
			continue
		var from := "%s/%s" % [kind, r.id]
		for id: String in Content.named(r, ref[0]):
			var to := "%s/%s" % [of, id]
			match link:
				"taps":
					_way(to, spec.via, from, _with("taps"))
				"vines":
					# A vine bears on a trellis (Vines).
					_way(to, spec.via, from, _with("trellis"))
				"tubs":
					# A little tree bears in a tub (TubTrees).
					_way(to, spec.via, from, _with("tub.here"))
				"gives":
					_way(to, spec.via, from, [], spec.via)
				"milks":
					_way(to, spec.via, from, _with("milks", "items/"))
				"makes":
					_way(to, spec.via, from)
				"grows":
					# A tree stands on cells of the trunk and crown roles (Trees.check).
					if of != "trees" or Mat.LOG >= 0 and Mat.LEAVES >= 0:
						_way(to, "spawns", from)
				"lives":
					_way(from, "lives", to)
				"made":
					_way(to, "recipe", from, [], "", 1)
				"also":
					_way(to, "also", from, [], "", 1)
				"start":
					_way(to, "start", from)
				"camp":
					_way("placed/" + id, "start", from)
				"serves":
					_way("placed/" + id, "serves", "placed/" + r.id)
				"rots":
					_way(to, "spoil", from)
				"ferments":
					if r.ferments.inside == "":
						_way(to, "ferment", from, _with("brews"))
					else:
						_way(to, "ripen", from, ["placed/" + str(r.ferments.inside)])
				"hives":
					_way(to, "hive", "placed/" + r.id)
				"settles":
					# The colony comes by itself and lives in the hive: that is its use.
					_way(to, "hive", "placed/" + r.id)
					if not uses.has(to):
						uses[to] = []
					uses[to].append(["lives_in", from])
				"empties":
					_way(to, "empty", from)
				"writes":
					_way(to, "write", from)
				"fills":
					_way(to, "fill", from)
				"wears":
					_way(to, "tread", from)
				"burns":
					_way(to, "burn", from)
				"treasure":
					# Dug up where a piece of a map shows, with the map in the bag (Treasure).
					_way(to, "treasure", from)
				"pans":
					# A pan (a tool of its class) washes it out of a river's sand (ActionsWater.pan_wash).
					_way(to, "pan", "", ["tool/" + str(r.get("tool", "none"))])
			if spec.rel in USED_BY or spec.rel == "feeds_on":
				if not uses.has(to):
					uses[to] = []
				uses[to].append([spec.rel, from])


## What a way takes that goes on only in a thing set down: the first item whose `field` is set (what ferments
## turns in a store that `brews`, not one that is picky; a tree's sap runs into a cup that `taps`); with `had` "items/",
## in the hand (a pail that `milks`).
func _with(field: String, had := "placed/") -> Array:
	for r: Dictionary in Content.records("items"):
		if Content.value(r, field) and not r.get(field + "_picky", false):
			return [had + r.id]
	return []


## The ways of the fields that are no references but say an item comes some other way (a field's `way`
## in the schema, see content_schema.gd): for each record whose field is set (not its default), a way to the record
## by `via`, from each record `from` names, with the tool class `tool` in the bag and the action `act`.
func _field_ways() -> void:
	for kind: String in Content.SCHEMAS:
		for field: String in Content.fields(kind):
			var spec: Dictionary = Content.fields(kind)[field]
			if not spec.has("way"):
				continue
			var way: Dictionary = spec.way
			var needs := ["tool/" + str(way.tool)] if way.has("tool") else []
			for r: Dictionary in Content.records(kind):
				var v: Variant = Content.value(r, field, spec.get("default"))
				if v == spec.get("default") or v == null:
					continue
				var to := "%s/%s" % [kind, r.id]
				var froms := _way_from(str(way.get("from", "")), r)
				if froms.is_empty() and str(way.get("from", "")) == "":
					froms = [""]
				for from: String in froms:
					_way(to, str(way.via), from, needs, str(way.get("act", "")))


## The keys a field's `way.from` names for record `r` (see content_schema.gd): "" none; "<kind>.<field>:<value>"
## every record of that kind whose field is that value (a dead tree left out); "<kind>.@<field>" the record of
## that kind `r`'s own field names ("", from nothing, when it names none).
static func _way_from(from: String, r: Dictionary) -> Array:
	var out := []
	if from == "":
		return out
	var kind := from.get_slice(".", 0)
	var rest := from.trim_prefix(kind + ".")
	if rest.begins_with("@"):
		var id := str(Content.value(r, rest.substr(1), ""))
		out.append("%s/%s" % [kind, id] if id != "" else "")
		return out
	var field := rest.get_slice(":", 0)
	var value := rest.get_slice(":", 1)
	for rec: Dictionary in Content.records(kind):
		if str(Content.value(rec, field, "")) == value and not rec.get("dead", false):
			out.append("%s/%s" % [kind, rec.id])
	return out


func _way(to: String, via: String, from := "", needs: Array = [], act := "", step := 0) -> void:
	var w := {"to": to, "via": via, "from": from, "needs": needs, "act": act, "step": step}
	if not sources.has(to):
		sources[to] = []
	# The same way twice (a pan's rare find is one of its finds too) is one way.
	if sources[to].has(w):
		return
	ways.append(w)
	sources[to].append(w)
	if from != "":
		if not leads.has(from):
			leads[from] = []
		leads[from].append(w)
