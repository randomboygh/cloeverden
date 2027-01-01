extends RefCounted
## What is laid into a station that works by itself (Items.alone: a kiln, a forge, a drying rack) and what comes of it,
## as juice laid into a barrel does (docs/systems/crafting/station-loads.md). The thing laid into a slot is what a recipe
## of the station is made of above all (Crafting.main_need), as much of it as goes into so many times of the recipe; what
## the recipe takes besides (charcoal, a dye, honey) comes from the bag and the chests near at once and is kept with the
## work (Inventory.works), so what is not ready is taken back whole. The quality, the maker's name with the hallmark of
## their hand (Mastery) and the points are those of the one who laid it in; the points come when it is done (reward).
##
## `shop` is that character's Workshop (on a client RemoteWorkshop, for what the window says beforehand: picks,
## days_of), `e` the station set down (Placed).

const Crafting := preload("res://src/shared/content/crafting.gd")
const Items := preload("res://src/shared/content/items.gd")
const Skills := preload("res://src/shared/content/skills.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Quality := preload("res://src/shared/game/craft/quality.gd")
const Marks := preload("res://src/shared/game/craft/marks.gd")
const Mastery := preload("res://src/shared/game/craft/mastery.gd")
const Stock := preload("res://src/shared/game/placed/stock.gd")

## The least share of a full slot's time a work takes, however little lies in it (share_of), and the times a slot of
## things that do not stack is taken to hold at the least for it.
const LEAST_SHARE := 0.25
const LEAST_FULL := 4


## Whether thing `e` set down is a station things are laid into to be worked on by themselves.
static func takes(e: Dictionary) -> bool:
	return e.get("items") != null and Items.alone(e.get("item", "")) > 0.0


# --- Which recipe ------------------------------------------------------------------

## The recipes made of item `id` above all in station `e` that the character's skills open and the season allows, in the
## order of the data files.
static func made_of(shop, e: Dictionary, id: String) -> Array:
	return Crafting.using_at(e.item, id).filter(func(r: Dictionary) -> bool: return Crafting.is_main(r, id) and is_open(shop, r))


## The same (made_of), the likeliest first: one whose other things and tools are at hand, then the one that boils least
## water off (sea water in a pot), then the one made here last of the same thing (Inventory.last_made), then the plainest:
## of fewer things, of a lower level, of the station's own bundle, first in the data files.
static func picks(shop, e: Dictionary, id: String) -> Array:
	var from = shop.stock()
	var last: String = e.items.last_made.get(id, "")
	var bundle: String = Items.get_item(e.item).get("bundle", "")
	var found := []
	for r: Dictionary in made_of(shop, e, id):
		found.append([[int(not others_at_hand(shop, r, from)), float(r.get("boils_off", 0.0)), int(r.id != last),
			r.needs.size() + r.get("any", {}).size(), int(r.get("level", 0)), int(r.get("bundle", "") != bundle), found.size()], r])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return found.map(func(f: Array) -> Dictionary: return f[1])


## The first recipe of station `e` that takes item `id` beside what it is made of (tin for bronze, fat for leather), that
## is open to the character and lacks nothing else at hand; {} for none.
static func beside(shop, e: Dictionary, id: String) -> Dictionary:
	var from = shop.stock()
	for r: Dictionary in Crafting.using_at(e.item, id):
		if not Crafting.is_main(r, id) and is_open(shop, r) \
				and Crafting.lacks_tool(r, shop.who.inventory) == "" and Crafting.missing(r, from).is_empty():
			return r
	return {}


## Whether item `id` does something in station `e` for the character: something is made of it there, by itself or beside
## another thing, or its fire burns it. What the window shows as going in.
static func fits(shop, e: Dictionary, id: String) -> bool:
	if shop.placed.is_fire(e) and Items.feeds(id, e.item):
		return true
	return Crafting.using_at(e.item, id).any(func(r: Dictionary) -> bool: return is_open(shop, r))


## Why nothing comes of item `id` in station `e`, for the player: that it only goes in beside another thing, the skill the
## first recipe of it asks for, or that nothing is made of it there. What goes in beside one thing alone (tin beside copper)
## is told what it lacks; of what goes in beside many, as water does, none is meant, whatever the skills open of them yet.
static func why_nothing(shop, e: Dictionary, id: String) -> String:
	var using := Crafting.using_at(e.item, id)
	var beside_of := {}
	var first := {}
	for r: Dictionary in using:
		if Crafting.possible(r) and not Crafting.is_main(r, id):
			beside_of[Crafting.main_need(r)] = true
			if first.is_empty() and is_open(shop, r):
				first = r
	if not first.is_empty():
		return why_short(shop, first) if beside_of.size() == 1 else Lang.line("[goes_in_beside_another]", [Items.title(id)])
	for r: Dictionary in using:
		if not Crafting.possible(r):
			continue
		if not Crafting.level_reached(r, shop.knowledge.skills):
			return Lang.line("[needs_skill]", [Skills.of_role(Crafting.skill_role(r)).title, int(r.level)])
		if not Crafting.in_season(r, shop.season()):
			return Lang.line("[not_in_this_season]", [])
	return Lang.line("[nothing_comes_of_it]", [Items.title(id)])


## What recipe `r` lacks to be laid in out of `from` (a Stock; by default all at hand): a tool, or the things it takes;
## "" for nothing.
static func why_short(shop, r: Dictionary, from = null) -> String:
	var kind := Crafting.lacks_tool(r, shop.who.inventory)
	if kind != "":
		return Lang.line("[needs_a_tool]", [Items.tool_title(kind)])
	var short := Crafting.missing(r, from if from != null else shop.stock())
	return Lang.line("[missing]", [Crafting.amounts_text(short)]) if not short.is_empty() else ""


## Whether any recipe of station `e` is open to the character: whether there is anything to lay into it for.
static func any_open(shop, e: Dictionary) -> bool:
	return Crafting.made_at(e.item).any(func(r: Dictionary) -> bool: return is_open(shop, r))


## Whether recipe `r` is open to the character: with the bundles there are, at their skills, in this season.
static func is_open(shop, r: Dictionary) -> bool:
	return Crafting.possible(r) and Crafting.level_reached(r, shop.knowledge.skills) and Crafting.in_season(r, shop.season())


## The vessels recipe `r` empties and gives back (a flask of water for a stew), item id -> how many each time: what is in
## them goes into the pot as they are laid in, and the empty ones are the maker's again at once (_put), so that what lies at
## the fire is food alone. Taken back, the water is not: it is boiling.
static func poured(r: Dictionary) -> Dictionary:
	var out := {}
	for id: String in r.needs:
		var empty: String = Items.get_item(id).get("empties_to", "")
		if empty != "" and _given_back(r, empty):
			out[id] = int(r.needs[id])
	return out


## Whether item `id` is a by-product recipe `r` gives each time.
static func _given_back(r: Dictionary, id: String) -> bool:
	return r.also.any(func(a: Dictionary) -> bool: return a.item == id and float(a.chance) >= 1.0)


## Whether item `id` laid into station `e` goes on its fire: the fire burns it and nothing is made of it there now (`made`:
## picks of it), as a dye is boiled of charcoal only with the rest of it at hand.
static func is_fuel(shop, e: Dictionary, id: String, made: Array) -> bool:
	return shop.placed.is_fire(e) and Items.feeds(id, e.item) and (made.is_empty() or not others_at_hand(shop, made[0], shop.stock()))


## Whether what recipe `r` takes besides what it is made of above all is in `from` (a Stock), and its tools in the bag.
static func others_at_hand(shop, r: Dictionary, from) -> bool:
	var short := Crafting.missing(r, from)
	short.erase(Crafting.main_need(r))
	return short.is_empty() and Crafting.lacks_tool(r, shop.who.inventory) == ""


# --- How long ----------------------------------------------------------------------

## The share of a full slot's time (Workshop.alone_days) that `times` times of recipe `r` in one slot take: as large as
## the share of the slot they fill, LEAST_SHARE at the least.
static func share_of(shop, r: Dictionary, times: int) -> float:
	return clampf(float(times) / maxi(LEAST_FULL, shop.times_a_slot(r)), LEAST_SHARE, 1.0)


## The game days recipe `r` made `times` times takes in one slot of its station, with no bellows blowing.
static func days_of(shop, r: Dictionary, times: int) -> float:
	return shop.alone_days(r) * share_of(shop, r, times)


# --- Laying in ---------------------------------------------------------------------

## Lays what lies in slot `i` of bag `from` into station `e`, slot `to` first (-1: wherever it goes): as much of it as
## makes whole times of the best of its recipes (picks), what lies there too little of one time filled up from the bag
## and the chests near; what the recipe takes besides comes from there too. What nothing is made of but the fire burns
## goes on the fire (is_fuel, Placed.feed_from), what goes in beside another thing (tin for bronze) with that thing. Returns
## how many left the slot; 0 with a word to the player why not.
static func lay(shop, e: Dictionary, from, i: int, to := -1) -> int:
	var s = from.slots[i]
	if s == null or from.works.has(i) or Inventory.held(s) != null:
		return 0
	var id: String = s[0]
	var had: int = s[1]
	var made := picks(shop, e, id)
	if is_fuel(shop, e, id, made):
		return shop.placed.feed_from(shop.who, e, from, i)
	var r: Dictionary = made[0] if not made.is_empty() else beside(shop, e, id)
	if r.is_empty():
		_say_no(shop, why_nothing(shop, e, id))
		return 0
	# What is taken comes from the slot first, then from the bag and the chests.
	var hand = _in_hand(from, i)
	var source = _source(shop, [hand, from])
	var n := 0
	if Crafting.lacks_tool(r, shop.who.inventory) == "":
		var main := id if Crafting.is_main(r, id) else main_of(r, source)
		n = fill(shop, e, r, maxi(1, had / Crafting.uses(r, id)), source, main, "", to)
	from.slots[i] = hand.slots[0]
	from.changed.emit()
	if n == 0:
		var why := why_short(shop, r)
		_say_no(shop, why if why != "" else Lang.line("[station_full]", [Items.title(e.item)]))
		return 0
	var went := maxi(1, had - Inventory.count_of(from.slots[i]))
	hand_empties(shop, r, n)
	return went


## Lays all that slots `first` and on of bag `from` hold and station `e` makes something of at once (never what only
## feeds its fire, nor what lacks something else), but the items of `stay`; returns how many went in.
static func lay_all(shop, e: Dictionary, from, first := 0, stay := []) -> int:
	var n := 0
	for i in range(first, from.slots.size()):
		var s = from.slots[i]
		if s == null or s[0] in stay or from.works.has(i) or Inventory.held(s) != null:
			continue
		var made := picks(shop, e, s[0])
		if not made.is_empty() and int(s[1]) >= Crafting.uses(made[0], s[0]) and others_at_hand(shop, made[0], shop.stock()) \
				and has_room(shop, e, made[0], s[0]):
			n += lay(shop, e, from, i)
	return n


## Tells the player why nothing was laid in, each reason by itself so that one does not keep another unsaid.
static func _say_no(shop, why: String) -> void:
	shop.who.nag("lay " + why, why)


## Makes recipe `r` up to `times` times in station `e` of what `source` (a Stock) holds, `main` the item it is made of
## above all (main_of), dyed with `dye` ("" none), in slot `to` first (-1: wherever it goes): the materials are taken
## now, a slot takes as many times as make a full stack (Workshop.times_a_slot). Returns how many times; the vessels emptied
## are then the caller's to give back (hand_empties).
static func fill(shop, e: Dictionary, r: Dictionary, times: int, source, main: String, dye := "", to := -1) -> int:
	var by := number_of(shop.who)
	# (A dish of a pot says what it is of: Dishes.)
	var text := Marks.join(r.makes, r.get("text", dye), Mastery.signature(shop.who, r.makes))
	var most: int = shop.times_a_slot(r)
	var dyes := 1 + int(r.needs.get(dye, 0))
	var left := times
	while left > 0 and main != "":
		var k := _slot_for(e.items, r, main, by, text, most, to)
		if k < 0:
			break
		var room: int = most - int(e.items.works[k].times) if e.items.works.has(k) else most
		var took := []
		var n := 0
		while n < mini(left, room) and (dye == "" or source.count(dye) >= dyes) and Crafting.take(r, source, took, main):
			if dye != "":
				source.remove(dye, 1, took)
			shop.wear_tools(r)
			n += 1
		if n == 0:
			break
		_put(shop, e, k, r, n, took, main, text, by)
		left -= n
	if left < times:
		shop.left.emit(r)
	return times - left


## The item recipe `r` is made of above all in what `source` holds: of a group the kind there is most of; "" for none.
static func main_of(r: Dictionary, source) -> String:
	var need := Crafting.main_need(r)
	if not need.begins_with(Crafting.GROUP):
		return need
	var best := ""
	var most := 0
	for id: String in Items.in_group(need.trim_prefix(Crafting.GROUP)):
		if source.count(id) > most:
			most = source.count(id)
			best = id
	return best


## Whether a slot of station `e` takes more work: one free, or with recipe `r` ({}: none in mind) one of the same work
## not full yet.
static func has_room(shop, e: Dictionary, r := {}, main := "") -> bool:
	if e.items.slots.has(null):
		return true
	return not r.is_empty() and _slot_for(e.items, r, main, number_of(shop.who), "", shop.times_a_slot(r), -1, true) >= 0


## The slot of station `inv` recipe `r` of item `main` goes into: `to` when it takes it, then one with the same work of the
## same player `by` and of the same dye and maker (`text`; with `alike` whatever they are) with room for more, then a
## free one; -1 for none. In a client's copy, which is not told whose the works are (Inventory.nameless), any may be theirs.
static func _slot_for(inv, r: Dictionary, main: String, by: int, text: String, most: int, to: int, alike := false) -> int:
	var joins := func(k: int) -> bool:
		var w: Dictionary = inv.works.get(k, {})
		return w.get("recipe", "") == r.id and inv.slots[k][0] == main and int(w.times) < most and (by < 0 or w.by < 0 or w.by == by) \
			and (alike or w.text == text)
	if to >= 0 and to < inv.slots.size() and (inv.slots[to] == null or joins.call(to)):
		return to
	for k: int in inv.works:
		if joins.call(k):
			return k
	return inv.slots.find(null)


## The vessels emptied by recipe `r` laid in `n` times (fill, poured) go back to the maker, but `had` of them, item id ->
## how many, whose water was in the pot already (turn).
static func hand_empties(shop, r: Dictionary, n: int, had := {}) -> void:
	var vessels := poured(r)
	for id: String in vessels:
		var back: int = vessels[id] * n - int(had.get(id, 0))
		if back > 0:
			shop.hand_back(Items.get_item(id).empties_to, back)


## Lays recipe `r` made `n` times of the stacks `took` ([id, count, worn, quality] each) into slot `k` of station `e`,
## onto the same work when one is there: what is under way and what comes to it are then as far as both together.
static func _put(shop, e: Dictionary, k: int, r: Dictionary, n: int, took: Array, main: String, text: String, by: int) -> void:
	var inv = e.items
	var w: Dictionary = inv.works.get(k, {})
	var q: int = shop.by_hand(r, r.makes, Quality.made(r, took, shop.quality_cap(r, [e.item])))
	var had: int = w.get("times", 0)
	var done: float = inv.brewing(k) * had / (had + n) if had > 0 else 0.0
	var all: Array = [[main, inv.slots[k][1], int(w.was), Inventory.quality(inv.slots[k])]] + w.with if had > 0 else []
	all = all.duplicate(true)
	var vessels := poured(r)
	# A work keeps no text of what went into it (Inventory.took_text).
	for t: Array in took:
		if not vessels.has(t[0]):
			_join(all, t.slice(0, 4))
	var raw: Array = all.filter(func(t: Array) -> bool: return t[0] == main)[0]
	all.erase(raw)
	var gives := _gives(shop, r, took, n)
	# A vessel's water: as much in each as all of them hold together.
	if had > 0 and gives[0].size() > 3 and w.gives[0].size() > 3:
		gives[0][3] = Inventory.blend(int(w.gives[0][3]), had, gives[0][3], n)
	inv.lay_work(k, Inventory.stack(main, raw[1], 0, null, raw[3]), {"days": days_of(shop, r, had + n), "recipe": r.id,
		"times": had + n, "gives": gives, "with": all, "was": raw[2],
		"q": Inventory.blend(int(w.get("q", q)), had, q, n), "text": text, "by": maxi(by, 0)}, done)
	_remember(e, r, main)


## Stack `t` ([id, count, worn, quality]) put with those of `all`, onto the one of the same item.
static func _join(all: Array, t: Array) -> void:
	for a: Array in all:
		if a[0] == t[0]:
			a[2] = Inventory.blend(a[2], a[1], t[2], t[1])
			a[3] = Inventory.blend(a[3], a[1], t[3], t[1])
			a[1] += t[1]
			return
	all.append(t.duplicate())


## What recipe `r` gives each time it is made by the character, as a work keeps it (Inventory.works): what it makes (a vessel
## with as little water as is left of what was in the stacks `took` of its `n` times, Crafting.water_out), its by-products by
## their chance but the vessels given back already (poured), and one more of what it makes as often as the skill gives it
## (SkillSet.extra_chance).
static func _gives(shop, r: Dictionary, took: Array, n: int) -> Array:
	var out := [[r.makes, int(r.count), 1.0]]
	if Items.holds(r.makes) > 0:
		out[0].append(clampi(Items.holds(r.makes) - Crafting.water_out(r, took, n) / (int(r.count) * n), 0, Items.holds(r.makes)))
	var back := poured(r).keys().map(func(id: String) -> String: return Items.get_item(id).empties_to)
	for a: Dictionary in r.also:
		if not (a.item in back and float(a.chance) >= 1.0):
			out.append([a.item, int(a.count), float(a.chance)])
	var sk = shop.who.get("skills")
	var role: String = shop.yield_role(r)
	if role != "" and sk != null and sk.extra_chance(role) > 0.0:
		out.append([r.makes, 1, sk.extra_chance(role)])
	return out


## Station `e` made recipe `r` of item `main` last, when it can make another thing of it too (Inventory.last_made).
static func _remember(e: Dictionary, r: Dictionary, main: String) -> void:
	if not r.has("dish") and Crafting.using_at(e.item, main).filter(func(k: Dictionary) -> bool: return Crafting.is_main(k, main)).size() > 1:
		e.items.last_made[main] = r.id


## What lies in slot `i` of bag `from`, taken out into a bag of its own, to be spent first (lay).
static func _in_hand(from, i: int):
	var hand = Inventory.new(1)
	hand.slots[0] = from.slots[i]
	hand.endless = from.endless
	from.slots[i] = null
	return hand


## A Stock that takes from the bags of `first` in turn, then from the character's bag and the chests near.
static func _source(shop, first: Array):
	var bags := first.slice(1)
	for b in [shop.who.inventory] + shop.stock().chests:
		if not bags.has(b):
			bags.append(b)
	return Stock.new(first[0], bags)


# --- Taking back, another thing of the same -----------------------------------------

## Takes the work in slot `i` of `from`, the slots of a station (one lying in the bag too), back unfinished into bag `to`,
## what lies in the slot into its slot `j` when it is free (-1: wherever it goes): all that went in, or nothing when there
## is no room for all. Returns how many of what lay in the slot came back.
static func take_back(shop, from, i: int, to, j := -1) -> int:
	var stacks: Array = from.work_stacks(i)
	if stacks.is_empty():
		return 0
	if not to.takes_all(stacks):
		_say_no(shop, "[no_room_in_the_bag]")
		return 0
	from.take_work(i)
	var s: Array = stacks[0]
	var n: int = s[1]
	if j >= 0 and j < to.slots.size() and to.slots[j] == null:
		var k := mini(n, Items.stack_size(s[0]))
		to.slots[j] = Inventory.stack(s[0], k, Inventory.worn_of(s), null, Inventory.quality(s), Inventory.text_of(s))
		s[1] -= k
		# What else went in finds no room beside it there: the raw thing joins its like instead.
		if not to.takes_all(stacks.filter(func(t: Array) -> bool: return t[1] > 0)):
			to.slots[j] = null
			s[1] = n
	for t: Array in stacks:
		if t[1] > 0:
			to.add_stack(t)
	return n


## Makes recipe `r` of the work in slot `i` of station `e` in the place of what is being made of it: as many times as what
## lies there allows, the rest of the materials from the bag and the chests near, what the old work took besides and the
## new does not back into the bag. The days it has had count for the new one. True if it was turned.
static func turn(shop, e: Dictionary, i: int, r: Dictionary) -> bool:
	var inv = e.items
	var w: Dictionary = inv.works.get(i, {})
	if w.get("gives", []).is_empty() or r.is_empty() or w.recipe == r.id:
		return false
	var main: String = inv.slots[i][0]
	if not Crafting.is_made_at(r, e.item) or not Crafting.is_main(r, main) or not is_open(shop, r):
		return false
	var had := {"slot": inv.slots[i], "done": inv.brewing(i)}
	# What went in is spent first, laid out in a bag of its own; the water in the pot serves the new dish too.
	var hand = Inventory.new(inv.slots.size() + 64)
	for s: Array in inv.take_work(i):
		hand.add_stack(s)
	var water := {}
	var old := Crafting.get_recipe(Crafting.canon(w.recipe))
	var before := poured(old) if not old.is_empty() else {}
	for id: String in before:
		if w.with.all(func(t: Array) -> bool: return t[0] != id):
			water[id] = hand.add(id, before[id] * int(w.times))
	var source = _source(shop, [hand])
	var n := 0
	if Crafting.lacks_tool(r, shop.who.inventory) == "":
		n = fill(shop, e, r, clampi(hand.count(main) / Crafting.uses(r, main), 1, shop.times_a_slot(r)), source, main, "", i)
	if n == 0:
		inv.works[i] = w
		inv.slots[i] = had.slot
		inv.changed.emit()
		_say_no(shop, why_short(shop, r, source))
		return false
	var now: Dictionary = inv.works[i]
	if float(now.days) > 0.0:
		inv.lay_work(i, inv.slots[i], now, minf(1.0, float(had.done) * float(w.days) / float(now.days)))
	for s in hand.slots:
		if s != null and not water.has(s[0]):
			Inventory.give_or_lay(shop.who, s[0], s[1], Inventory.worn_of(s), Inventory.quality(s), Inventory.text_of(s), true)
	hand_empties(shop, r, n, water)
	return true


# --- Done --------------------------------------------------------------------------

## The number of `who` as a work keeps it (Player.id); -1 for one that has none.
static func number_of(who) -> int:
	var id = who.get("id")
	return id if id is int else -1


## The character gets what recipe `recipe` made `times` times in station `e` teaches, and is told it is done.
static func reward(shop, recipe: String, times: int) -> void:
	var r := Crafting.get_recipe(Crafting.canon(recipe))
	if r.is_empty():
		return
	var who = shop.who
	who.note("crafted", int(r.count) * times)
	for k in times:
		shop.learn(r)
	shop.made.emit(r)
	var n := int(r.count) * times
	who.say(Lang.line("[done]", [Lang.line("[item_count]", [r.title, n]) if n > 1 else r.title]))
