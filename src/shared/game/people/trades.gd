extends RefCounted
## Trading between two players (queue 2ж item 7, decision 218): one asks another standing
## near (the player's card, TRADE_ASK), the other agrees (TRADE_ANSWER); then each offers
## stacks of their own bag (TRADE_PUT: a slot and how many of it), sees what the other
## offers, and says they agree (TRADE_READY). When both agree the server swaps the things
## at once, whole or not at all: both offers are checked against the bags again and both
## bags must take what comes (else nothing moves and both are told who lacks the room). Nothing
## leaves a bag before that: an offer names slots, so nothing is lost when a trade breaks
## off. Any change of an offer (put, taken back, the stack in its slot changed or gone)
## takes back both agreements. The trade ends when either cancels (TRADE_CANCEL), dies,
## leaves the world or goes out of reach (SLACK). A rule of the server: it takes the one
## acting as `who` and tells what changed by `changed`.

const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Items := preload("res://src/shared/content/items.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## The farthest one may ask another to trade (world units), and how far they may part
## before the trade breaks off.
const REACH := 12.0
const SLACK := 16.0
## Seconds an asking waits for its answer, and the most stacks a side offers.
const ASK_TIME := 30.0
const MOST := 8
## Seconds before one turned down may ask the same player again.
const DECLINE_WAIT := 20.0

## The trade or the askings of players `ids` changed: their TRADE event is due.
signal changed(ids: Array)
## Players `ids` traded.
signal swapped(ids: Array)

## The askings waiting: asked id → {asker id: [asker's name, until (session seconds)]}.
var asks := {}
## Who was turned down by whom lately: "asker:asked" → until (session seconds).
var declined := {}
## The trades going on, each under both ids (one Dictionary): {"ids": [a, b], "names": {id: name},
## "offer": {id: [[slot, count, key]…]}, "ready": {id: bool}}. `key` is what the slot held
## (_key_of): when it no longer holds that, the entry goes.
var trades := {}


## `who` asks `other` (characters) to trade. Refused (false) when either is dead or in a
## trade, `other` is `who`, out of REACH, or turned `who` down lately.
func ask(who, other, now: float) -> bool:
	if other == null or other == who or who.is_dead() or other.is_dead() or trades.has(who.id) or trades.has(other.id):
		return false
	if who.position.distance_to(other.position) > REACH:
		who.nag("trade", "[come_closer_to_trade]")
		return false
	if float(declined.get("%d:%d" % [who.id, other.id], 0.0)) > now:
		who.nag("trade", Lang.line("[turned_down_your_trade_ask]", [other.player_name]))
		return false
	var mine: Dictionary = asks.get(other.id, {})
	mine[who.id] = [str(who.player_name), now + ASK_TIME]
	asks[other.id] = mine
	changed.emit([who.id, other.id])
	return true


## `who` answers the asking of player `from_id` (`from`, null when gone): `yes` starts the trade.
func answer(who, from, from_id: int, yes: bool, now: float) -> bool:
	var mine: Dictionary = asks.get(who.id, {})
	if not mine.has(from_id) or float(mine[from_id][1]) < now:
		return false
	mine.erase(from_id)
	if mine.is_empty():
		asks.erase(who.id)
	if not yes:
		declined["%d:%d" % [from_id, who.id]] = now + DECLINE_WAIT
		if from != null:
			from.say(Lang.line("[declined_to_trade]", [who.player_name]))
		changed.emit([who.id, from_id])
		return true
	if from == null or from.is_dead() or who.is_dead() or trades.has(who.id) or trades.has(from_id) \
			or who.position.distance_to(from.position) > SLACK:
		changed.emit([who.id, from_id])
		return false
	var t := {"ids": [from_id, who.id], "names": {from_id: str(from.player_name), who.id: str(who.player_name)},
		"offer": {from_id: [], who.id: []}, "ready": {from_id: false, who.id: false}}
	trades[from_id] = t
	trades[who.id] = t
	# Their other askings are void now: everyone in them is told.
	var told := [from_id, who.id]
	for id: int in [from_id, who.id]:
		told.append_array(asks.get(id, {}).keys())
		asks.erase(id)
		for to: int in asks.keys():
			if asks[to].erase(id):
				told.append(to)
			if asks[to].is_empty():
				asks.erase(to)
	changed.emit(told)
	return true


## `who` offers `count` of slot `slot` of their bag (0 takes the slot back out of the offer).
## Refused when not trading, the slot is empty or busy (Inventory.works), or MOST are offered.
func put(who, slot: int, count: int) -> bool:
	var t: Dictionary = trades.get(who.id, {})
	var bag = who.inventory
	if t.is_empty() or slot < 0 or slot >= bag.slots.size() or count < 0:
		return false
	var list: Array = t.offer[who.id]
	var at := -1
	for i in list.size():
		if list[i][0] == slot:
			at = i
	if count == 0:
		if at < 0:
			return false
		list.remove_at(at)
		_unready(t)
		return true
	var s = bag.slots[slot]
	if s == null or bag.works.has(slot):
		return false
	count = mini(count, int(s[1]))
	if at >= 0:
		if list[at][1] == count:
			return true
		list[at][1] = count
	else:
		if list.size() >= MOST:
			return false
		list.append([slot, count, _key_of(s)])
	_unready(t)
	return true


## `who` agrees to the trade as it stands (or takes it back, `on` false). When both agree,
## the things are swapped (swap).
func ready(who, on: bool, players: Array) -> bool:
	var t: Dictionary = trades.get(who.id, {})
	if t.is_empty():
		return false
	if not on:
		t.ready[who.id] = false
		changed.emit(t.ids)
		return true
	var other = _of(players, _other(t, who.id))
	if other == null:
		return false
	_check(t, players)
	if t.offer[t.ids[0]].is_empty() and t.offer[t.ids[1]].is_empty():
		return false
	t.ready[who.id] = true
	if t.ready[t.ids[0]] and t.ready[t.ids[1]]:
		swap(t, players)
	else:
		changed.emit(t.ids)
	return true


## `who` breaks the trade or their asking off (`why` the line the other is told, "" none).
func cancel(who, players: Array) -> bool:
	if trades.has(who.id):
		_end(trades[who.id], players, Lang.line("[cancelled_the_trade]", [who.player_name]), who.id)
		return true
	var ids := [who.id]
	for to: int in asks.keys():
		if asks[to].erase(who.id):
			ids.append(to)
		if asks[to].is_empty():
			asks.erase(to)
	if ids.size() > 1:
		changed.emit(ids)
		return true
	return false


## Every step: an asking past its time goes; a trade with one dead, gone or out of SLACK
## ends; offers whose slots changed are put right (_check).
func step(players: Array, now: float) -> void:
	for to: int in asks.keys():
		var gone := []
		for from: int in asks[to]:
			if float(asks[to][from][1]) < now or _of(players, from) == null or _of(players, to) == null:
				gone.append(from)
		for from: int in gone:
			asks[to].erase(from)
		if asks[to].is_empty():
			asks.erase(to)
		if not gone.is_empty():
			changed.emit(gone + [to])
	for k: String in declined.keys():
		if float(declined[k]) < now:
			declined.erase(k)
	var seen := {}
	for id: int in trades.keys():
		var t: Dictionary = trades.get(id, {})
		if t.is_empty() or seen.has(t):
			continue
		seen[t] = true
		var a = _of(players, t.ids[0])
		var b = _of(players, t.ids[1])
		if a == null or b == null or a.is_dead() or b.is_dead():
			_end(t, players, "[the_trade_broke_off]")
		elif a.position.distance_to(b.position) > SLACK:
			_end(t, players, "[too_far_apart_to_trade]")
		else:
			_check(t, players)


## `who` leaves the world: their trade and askings end.
func forget(who, players: Array) -> void:
	if not (who.get("id") is int):
		return
	cancel(who, players)
	if asks.erase(who.id):
		changed.emit([who.id])


## Swaps the offers of trade `t`, whole or not at all: each offer checked against its bag
## again, then tried on copies of both bags; when one has no room, nothing moves and both
## are told. True when the things went.
func swap(t: Dictionary, players: Array) -> bool:
	var a = _of(players, t.ids[0])
	var b = _of(players, t.ids[1])
	if a == null or b == null:
		_end(t, players, "[the_trade_broke_off]")
		return false
	if _check(t, players):
		# What was agreed to is not what is offered now: both look again.
		return false
	var short := ""
	var dry_a = _copy(a.inventory)
	var dry_b = _copy(b.inventory)
	var gives_a := _take(dry_a, t.offer[a.id])
	var gives_b := _take(dry_b, t.offer[b.id])
	if not _fits(dry_a, gives_b):
		short = a.player_name
	elif not _fits(dry_b, gives_a):
		short = b.player_name
	if short != "":
		t.ready[a.id] = false
		t.ready[b.id] = false
		for p in [a, b]:
			p.say(Lang.line("[no_room_in_the_bag_to_trade]", [short]))
		changed.emit(t.ids)
		return false
	gives_a = _take(a.inventory, t.offer[a.id])
	gives_b = _take(b.inventory, t.offer[b.id])
	_fits(a.inventory, gives_b)
	_fits(b.inventory, gives_a)
	trades.erase(a.id)
	trades.erase(b.id)
	for p in [a, b]:
		p.say("[the_trade_is_done]")
	changed.emit(t.ids)
	swapped.emit(t.ids)
	return true


## What player `id` is told of their trade (Protocol.TRADE): [askings waiting for them [[id,
## name]…], the trade ([] none: [other's id, other's name, own offer [[slot, count]…], the
## other's offer as stacks (Inventory.slots entries, each of the count offered), own
## agreement, the other's]), the player they asked and wait for (0 none)].
func view(id: int, players: Array) -> Array:
	var waiting := []
	for from: int in asks.get(id, {}):
		waiting.append([from, asks[id][from][0]])
	waiting.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var asked := 0
	for to: int in asks:
		if asks[to].has(id):
			asked = to
	var t: Dictionary = trades.get(id, {})
	if t.is_empty():
		return [waiting, [], asked]
	var other := _other(t, id)
	var mine := []
	for e: Array in t.offer[id]:
		mine.append([e[0], e[1]])
	var theirs := []
	var them = _of(players, other)
	if them != null:
		for e: Array in t.offer[other]:
			var s = them.inventory.slots[e[0]]
			if s != null:
				var part: Array = s.duplicate(true)
				part[1] = e[1]
				theirs.append(part)
	return [waiting, [other, t.names[other], mine, theirs, t.ready[id], t.ready[other]], asked]


## Whether player `id` trades now (their bag's slots shown in an offer stay put).
func trading(id: int) -> bool:
	return trades.has(id)


## Puts the offers of trade `t` right against the bags: an entry whose slot no longer holds
## what it did goes, one whose stack shrank offers what is left. True (and both agreements
## taken back) when anything changed.
func _check(t: Dictionary, players: Array) -> bool:
	var any := false
	for id: int in t.ids:
		var p = _of(players, id)
		if p == null:
			continue
		var bag = p.inventory
		var list: Array = t.offer[id]
		for i in range(list.size() - 1, -1, -1):
			var e: Array = list[i]
			var s = bag.slots[e[0]] if e[0] < bag.slots.size() else null
			if s == null or bag.works.has(e[0]) or _key_of(s) != e[2]:
				list.remove_at(i)
				any = true
			elif int(s[1]) < e[1]:
				e[1] = int(s[1])
				any = true
	if any:
		_unready(t)
	return any


## Both agreements of trade `t` taken back: an offer changed.
func _unready(t: Dictionary) -> void:
	for id: int in t.ids:
		t.ready[id] = false
	changed.emit(t.ids)


## Ends trade `t`, each of its two told `why` (but `quiet`, the one who cancelled).
func _end(t: Dictionary, players: Array, why: String, quiet := 0) -> void:
	for id: int in t.ids:
		trades.erase(id)
		var p = _of(players, id)
		if p != null and id != quiet and why != "":
			p.say(why)
	changed.emit(t.ids)


## What a stack is for an offer: the thing, its quality, words or dye, a copy of what it holds
## (a chest or a bag with something taken out of it is another offer; what lies in one keeps),
## and the wear of a tool (food going off changes no offer).
static func _key_of(s: Array) -> Array:
	var worn := Inventory.worn_of(s) if Items.spoils(s[0]) <= 0.0 else 0
	var inside: Variant = Inventory.held(s)
	return [s[0], Inventory.quality(s), Inventory.text_of(s), inside.duplicate(true) if inside != null else null, worn]


## A bag like `bag` to try a swap on: its slots and busy slots copied.
static func _copy(bag) -> Variant:
	var c := Inventory.new(bag.slots.size())
	c.slots = bag.slots.duplicate(true)
	c.works = bag.works.duplicate()
	c.nests = bag.nests
	return c


## Takes offer `list` out of `bag`: the stacks taken.
static func _take(bag, list: Array) -> Array:
	var out := []
	for e: Array in list:
		var part = bag.take_slot(e[0], e[1])
		if part != null:
			out.append(part)
	return out


## Puts stacks `parts` into `bag`; false when some did not go in.
static func _fits(bag, parts: Array) -> bool:
	var all := true
	for s: Array in parts:
		var n := int(s[1])
		if bag.add(s[0], n, Inventory.worn_of(s), Inventory.held(s), Inventory.quality(s), Inventory.text_of(s)) < n:
			all = false
	return all


static func _other(t: Dictionary, id: int) -> int:
	return t.ids[1] if t.ids[0] == id else t.ids[0]


static func _of(players: Array, id: int) -> Variant:
	for p in players:
		if p.get("id") == id:
			return p
	return null
