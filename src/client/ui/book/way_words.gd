extends RefCounted
## Where a thing comes from, in words (the ways of ContentWays): how each way is told on a thing's card in the
## knowledge book (TEXTS, ALONE), and the one line for a thing never had (`hint`), what the red «?» of a recipe nearly
## known and of a nearest step tells of itself (backlog 2ш item 3). That line does not name the thing: it says a way the
## character can go now before one that waits for a tool, a sure one before a chance find, and names no more than NAMES
## places, those met and the commonest first, with the lands they are in when these are few.

const ContentWays := preload("res://src/shared/content/content_ways.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Items := preload("res://src/shared/content/items.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const FirstDay := preload("res://src/client/game/first_day.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")

## How each way to an item (ContentWays, its `via`) is told, with the names of where it comes from. The last two are of
## `hint` alone: a crop with its seeds, a by-product with the thing it comes out of.
const TEXTS := {"dig": "[way_dig_s]", "mow": "[way_mow_s]", "fell": "[way_fell_s]", "gather": "[way_gather_s]",
	"dig_out": "[way_dig_out_s]", "hunt": "[way_hunt_s]", "fish": "[way_fish_s]", "shear": "[way_shear_s]", "milk": "[way_milk_s]",
	"lay": "[way_lay_s]", "shed": "[way_shed_s]", "bring": "[way_bring_s]", "root": "[way_root_s]", "leave": "[way_leave_s]",
	"trap": "[way_trap_s]", "net": "[way_net_s]", "eat": "[way_eat_s]", "spoil": "[way_spoil_s]",
	"ferment": "[way_ferment_s]", "ripen": "[way_ripen_s]", "hive": "[way_hive_s]", "tap": "[way_tap_s]", "empty": "[way_empty_s]", "fill": "[way_fill_s]",
	"write": "[way_write_s]", "open": "[way_open_s]", "cast": "[way_cast_s]", "fly": "[way_fly_s]", "bury": "[way_bury_s]", "treasure": "[way_treasure_s]",
	"melt": "[way_melt_s]", "burn": "[way_burn_s]", "also": "[way_also_s]", "bed": "[way_bed_s]", "out_of": "[way_out_of_s]"}
## The ways told in a line of their own: where they come from tells nothing more (a storm's sand, a river's:
## not in TEXTS), or the way names nothing (an insect swept out of the grass).
const ALONE := {"wash": "[washed_up_by_storms]", "pan": "[way_pan]", "net": "[way_net]", "cook": "[way_cook]"}
## The most places the hint names (then «…»), and the most lands it names them in: a thing of more is found widely.
const NAMES := 3
const LANDS := 3
## What a place found in every land weighs in the names' order: more than any number of lands.
const EVERYWHERE := 1000


## The line on where thing `key` comes from (an item's id, or Crafting.GROUP and a group's word) for a character who knows
## `k` (Knowledge) and never had it, in the player's language; no wider than `room` pixels where it can be told shorter.
static func hint(key: String, k, room := 0.0) -> String:
	var ids := Crafting.items_for(key)
	for id: String in ids:
		# The guide's own words for the things of the first day.
		var said := Lang.t(FirstDay.where(id))
		if said != "":
			return said.left(1).to_upper() + said.substr(1)
	var tools: Array = k.seen.keys().filter(Tools.is_tool_item).map(Tools.of)
	var best := []
	var least := 0
	for id: String in ids:
		for w: Dictionary in _ways_to(id, k):
			var rank := _rank(w, id, k, tools)
			if best.is_empty() or rank < least:
				best = [w]
				least = rank
			elif rank == least and w.via == best[0].via:
				best.append(w)
	if best.is_empty():
		return Lang.t("[floats_where_a_sperm_whale_dived]" if ids.any(func(id: String) -> bool: return Items.get_item(id).get("left_by_whale", false)) else "[step_missing]")
	return _line(best, ids, k, room)


## The ways to item `id` as the hint tells them, of ContentWays.to_item: only from what is in the world by itself or is
## had in the bag; what bare hands mow is gathered; a crop comes of its seeds; a by-product, with no other way, of a
## recipe known, or else of what the recipe that gives the most of it takes, one of a single kind's body (a moose's)
## only where no other gives it (a hide of a carcass, so of the hunt).
static func _ways_to(id: String, k) -> Array:
	var ways := ContentWays.shared()
	var out := []
	var most := [0, 0.0]
	var gives := {}
	var known := []
	for w: Dictionary in ways.to_item(id):
		if w.via == "also":
			var r := Crafting.get_recipe(w.from.trim_prefix("recipes/"))
			if k.knows(r):
				known.append(w)
			for e: Dictionary in r.also:
				if e.item != id or r.needs.is_empty():
					continue
				# (Two kinds are enough: past that the amount decides.)
				var hunted: int = mini(ways.to_item(r.needs.keys()[0]).filter(func(way: Dictionary) -> bool: return way.via == "hunt").size(), 2)
				if [hunted, e.chance * e.count] > most:
					most = [hunted, e.chance * e.count]
					gives = r
			continue
		if not (TEXTS.has(w.via) or ALONE.has(w.via)) or w.via == "melt":
			continue
		if w.from == "" or thing_of(w.from) != "":
			out.append(w)
			continue
		var kind := str(ways.records.get(w.from, {}).get("kind", "")) if w.from.begins_with("plants/") else ""
		if kind == Plants.KINDS.CROP:
			for s: Dictionary in ways.sources.get(w.from, []):
				if s.via == "sow":
					out.append(s.merged({"via": "bed"}, true))
		elif ways.in_world(w.from) and not kind in [Plants.KINDS.GIANT, Plants.KINDS.SAPLING]:
			out.append(w.merged({"via": "gather"}, true) if w.via == "mow" and ways.by_hand(w) else w)
	if not out.is_empty() or gives.is_empty():
		return out
	if not known.is_empty():
		return known
	var of: String = gives.needs.keys()[0]
	var hunt: Array = ways.to_item(of).filter(func(w: Dictionary) -> bool: return w.via == "hunt")
	return hunt if not hunt.is_empty() else [{"to": "items/" + id, "via": "out_of", "from": "items/" + of, "needs": [], "act": "", "step": 0}]


## How near way `w` to item `id` is for one who knows `k` and had tools `tools` (records, Tools.of), the least first: one
## that can be gone now before one that waits (for a tool, a thing never had), a sure one before a find among other things,
## the luck of a kept animal (a pig's rooting, a raven's finds) last.
static func _rank(w: Dictionary, id: String, k, tools: Array) -> int:
	var ways := ContentWays.shared()
	var thing := thing_of(w.from)
	var can: bool = k.seen.has(thing) if thing != "" \
		else ways.by_hand(w) or tools.any(func(t: Dictionary) -> bool: return ways.can_do(w.act, t, w.from, w.to))
	for need: String in w.needs:
		var needed := thing_of(need)
		can = can and (k.seen.has(needed) if needed != "" else tools.any(func(t: Dictionary) -> bool: return "tool/" + str(t.tool) == need))
	var from: Dictionary = ways.records.get(w.from, {})
	return (0 if can else 2) + int(id in from.get("finds", {})) + (4 if w.via in ["root", "bring"] else 0)


## Ways `list` (of one `via`) to one of items `ids` in a line: the fullest that is no wider than `room` (0: any width),
## leaving out the lands first, then the names past the first.
static func _line(list: Array, ids: Array, k, room: float) -> String:
	var via: String = list[0].via
	if not TEXTS.has(via):
		return Lang.t(ALONE[via])
	var places := _places(list, k)
	if places.is_empty():
		return Lang.t(ALONE[via]) if ALONE.has(via) else ""
	var said := ""
	for n in range(mini(places.size(), NAMES), 0, -1):
		var names := places.keys().slice(0, n)
		if n < places.size():
			names.append("…")
		said = Lang.f(TEXTS[via], [", ".join(names)])
		var where := _where(places, ids, n < places.size())
		for line: String in ([Lang.f("[way_in_s]", [said, where])] if where != "" else []) + [said]:
			if room <= 0.0 or UiStyle.text_width(line) <= room:
				return line
	return said


## Where ways `list` come from: name -> the keys of the lands it is found in ([] for anywhere), those met first, then the
## commonest.
static func _places(list: Array, k) -> Dictionary:
	var ways := ContentWays.shared()
	var order := []
	for i in list.size():
		var from: String = list[i].from
		var id := from.get_slice("/", 1)
		var many: int = ways.lands(from).size()
		if from.begins_with("creatures/"):
			# As many of a beast as there are where it lives, over all its lands: the deer of five before the sheep of three.
			many = ways.records[from].count * maxi(1, many)
		elif many == 0:
			many = EVERYWHERE
		order.append([int(not (k.creatures.has(id) or k.plants.has(id))), -many, i])
	order.sort()
	var out := {}
	for o: Array in order:
		var from: String = list[o[2]].from
		var name := name_of(from)
		if name == "":
			continue
		var lands: Array = ways.lands(from)
		# Several of one name (the flowers of a colour each) are one, found wherever any of them is.
		if out.has(name):
			lands = [] if lands.is_empty() or out[name].is_empty() \
				else out[name] + lands.filter(func(b: String) -> bool: return not b in out[name])
		out[name] = lands
	return out


## The lands told with places `places` (see _places), "" for none: when they are few and no place goes unnamed (`more`).
## A find that comes in some lands alone (chalk) has them named whatever it is dug from.
static func _where(places: Dictionary, ids: Array, more: bool) -> String:
	var lands := []
	var only: Array = Items.get_item(ids[0]).get("found", {}).get("lands", [])
	if not only.is_empty():
		lands = only.map(func(b: String) -> String: return "biomes/" + b)
	elif more or places.values().any(func(its: Array) -> bool: return its.is_empty()):
		return ""
	else:
		for its: Array in places.values():
			lands.append_array(its.filter(func(b: String) -> bool: return not b in lands))
		if lands.size() > LANDS:
			return ""
	return ", ".join(lands.map(name_of).filter(func(name: String) -> bool: return name != ""))


## The item a way's key `key` is a thing of the bag of ("items/…", a thing set down "placed/…"), "" for
## another record (a cell, a plant, a beast, a recipe).
static func thing_of(key: String) -> String:
	for head: String in ["items/", "placed/"]:
		if key.begins_with(head) and Items.has(key.substr(head.length())):
			return key.substr(head.length())
	return ""


## The title of what a way's key `key` names, in the player's language ("" for none).
static func name_of(key: String) -> String:
	var thing := thing_of(key)
	return Lang.t(Items.title(thing) if thing != "" else str(ContentWays.shared().records.get(key, {}).get("title", "")))
