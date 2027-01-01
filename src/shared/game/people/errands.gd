extends RefCounted
## The team's list of needs (backlog 2аг item 23; docs/systems/territory/errands.md): «planks, 40» with how much of it lies in
## the chests of the team's land, and errands in words with a tick. A player in no team, or alone in their world, has a
## list of their own, which waits while they are in one. What is gathered is counted by itself (`step`): what the ordinary
## chests (Items.is_chest) hold on the land of the team, or with no land round the bed of who asked. A line that had
## all it needs once is done and stays so, whatever is taken out later. Kept in the world's save.

const Items := preload("res://src/shared/content/items.gd")
const HomeChores := preload("res://src/shared/game/people/home_chores.gd")

## The most lines of a list, things in one ask and of one thing asked by one player; letters of an errand and of a name.
const MOST := 30
const MOST_KINDS := 16
const MOST_ASKED := 9999
const WORDS := 48
const NAME_MOST := 64
## The most lists a world keeps: past it the oldest of a player alone goes.
const MOST_LISTS := 2000
## Seconds between two counts, a list each.
const COUNT_EVERY := 1.0

## The list of players `ids` changed.
signal changed(ids: Array)

var teams
var placed
var territory
## The lists by whose they are (key_of), the lines of each in their order: {"id" (its number, growing), "item" ("" for words),
## "text", "asks": [[player, their name, how many (0 for words)]…] the first who asked first, "have" (in the chests as last
## counted, not saved), "done"}.
var lists := {}
var _next := 1
var _wait := 0.0
var _turn := 0
## Whether the thing is an ordinary chest, by its item.
var _chests := {}


## Whose list player `id` has: the number of their team, or theirs alone (below nothing).
func key_of(id: int) -> int:
	var t: int = teams.team_of(id)
	return t if t > 0 else -id


## The players who see list `key`.
func _of(key: int) -> Array:
	return teams.members(key) if key > 0 else [-key]


## How many line `l` needs in all.
static func need(l: Dictionary) -> int:
	var n := 0
	for a: Array in l.asks:
		n += a[2]
	return n


## Player `who` asks for things ([[item, how many in the chests]…]): a line each; of what is asked for already the line takes
## theirs in, in place of what they asked before. True when any was taken.
func ask(who, wants: Array) -> bool:
	if not who.id is int or who.id == 0 or wants.size() > MOST_KINDS:
		return false
	var key := key_of(who.id)
	var any := false
	for w: Variant in wants:
		if not (w is Array and w.size() == 2 and w[0] is String and w[1] is int and Items.has(Items.canon(w[0])) and w[1] > 0):
			continue
		var item := Items.canon(w[0])
		var n := mini(w[1], MOST_ASKED)
		var had: Array = lists.get(key, []).filter(func(l: Dictionary) -> bool: return l.item == item)
		var line: Dictionary = {} if had.is_empty() or had[0].done else had[0]
		if line.is_empty():
			if not had.is_empty():
				lists[key].erase(had[0])
			line = _add(who, key)
			if line.is_empty():
				break
			line.item = item
			line.asks = []
		var mine: Array = line.asks.filter(func(a: Array) -> bool: return a[0] == who.id)
		if mine.is_empty():
			line.asks.append([who.id, _name(who), n])
		else:
			mine[0][2] = n
		any = true
	if any:
		_count(key)
		changed.emit(_of(key))
	return any


## Player `who` puts an errand in words down; `text` is cleaned by who asks (Protocol.clean_text).
func say(who, text: String) -> bool:
	var line_text := text.strip_edges().left(WORDS)
	if not who.id is int or who.id == 0 or line_text == "":
		return false
	var key := key_of(who.id)
	if lists.get(key, []).any(func(l: Dictionary) -> bool: return l.text == line_text and not l.done):
		return false
	var line := _add(who, key)
	if line.is_empty():
		return false
	line.text = line_text
	changed.emit(_of(key))
	return true


## Player `who` ticks errand in words `id` off, or takes the tick back: anybody of the list may.
func tick(who, id: int, on: bool) -> bool:
	var l := line(key_of(who.id), id)
	if l.is_empty() or l.item != "" or l.done == on:
		return false
	l.done = on
	changed.emit(_of(key_of(who.id)))
	return true


## Player `who` takes line `id` off: the lead of the team the whole of it, another only what they asked for themselves.
func drop(who, id: int) -> bool:
	var key := key_of(who.id)
	var l := line(key, id)
	if l.is_empty():
		return false
	var left: Array = [] if leads(key, who.id) else l.asks.filter(func(a: Array) -> bool: return a[0] != who.id)
	if left.size() == l.asks.size():
		return false
	if left.is_empty():
		lists[key].erase(l)
		if lists[key].is_empty():
			lists.erase(key)
	else:
		l.asks = left
		_count(key)
	changed.emit(_of(key))
	return true


## Whether player `id` may take any line of list `key` off.
func leads(key: int, id: int) -> bool:
	return key < 0 or teams.teams.get(key, {}).get("lead", 0) == id


## Line `id` of list `key`, {} for none.
func line(key: int, id: int) -> Dictionary:
	for l: Dictionary in lists.get(key, []):
		if l.id == id:
			return l
	return {}


## What player `id` is told: [[number, item, text, [[player, name, how many]…], in the chests, done]…].
func view(id: int) -> Array:
	return lists.get(key_of(id), []).map(func(l: Dictionary) -> Array:
		return [l.id, l.item, l.text, l.asks.map(func(a: Array) -> Array: return [a[0], str(teams.names.get(a[0], a[1])), a[2]]),
			mini(l.have, need(l)), l.done])


## A new line of `who` in list `key`, in the place of the oldest done where the list is full; {} when nothing there is done.
func _add(who, key: int) -> Dictionary:
	var list: Array = lists.get(key, [])
	if list.size() >= MOST:
		var over := list.filter(func(l: Dictionary) -> bool: return l.done)
		if over.is_empty():
			who.nag("errands", "[errands_full]")
			return {}
		list.erase(over[0])
	if not lists.has(key):
		_make_room()
		lists[key] = list
	var l := {"id": _next, "item": "", "text": "", "asks": [[who.id, _name(who), 0]], "have": 0, "done": false}
	_next += 1
	list.append(l)
	return l


func _make_room() -> void:
	if lists.size() < MOST_LISTS:
		return
	for key: int in lists:
		if key < 0:
			lists.erase(key)
			return


static func _name(who) -> String:
	return str(who.get("player_name")).left(NAME_MOST) if who.get("player_name") != null else ""


## Counts what the chests hold, a list each COUNT_EVERY seconds: those with a thing still to gather and somebody of theirs in
## the world (`players`).
func step(delta: float, players: Array) -> void:
	_wait -= delta
	if _wait > 0.0 or lists.is_empty():
		return
	_wait = COUNT_EVERY
	var due := {}
	for who in players:
		var key: int = key_of(who.id) if who.get("id") is int else 0
		if lists.get(key, []).any(func(l: Dictionary) -> bool: return l.item != "" and not l.done):
			due[key] = true
	if due.is_empty():
		return
	_turn += 1
	var key: int = due.keys()[_turn % due.size()]
	if _count(key):
		changed.emit(_of(key))


## Counts the things of list `key` still to gather in the chests; true when anything changed.
func _count(key: int) -> bool:
	var open: Array = lists.get(key, []).filter(func(l: Dictionary) -> bool: return l.item != "" and not l.done)
	if open.is_empty() or placed == null:
		return false
	var found := {}
	for l: Dictionary in open:
		found[l.id] = 0
	var ids := _of(key)
	# With no land of theirs, the chests they set down round the beds of those of the list.
	var land := {}
	for id: int in territory.claims:
		if ids.any(func(m: int) -> bool: return territory.claims[id].by == m):
			land[id] = true
	var beds := _beds(ids) if land.is_empty() else []
	# Whether the first who asked for a line may open the chests of a claim: "line claim" -> true.
	var lets := {}
	for e: Dictionary in placed.stores:
		if not _is_chest(e.item):
			continue
		var claim: Dictionary = territory.claim_at(e.cell)
		if land.is_empty():
			if not claim.is_empty() or not ids.has(int(e.get("by", 0))) or not beds.any(func(b: Vector3i) -> bool:
				return maxi(absi(b.x - e.cell.x), absi(b.z - e.cell.z)) <= HomeChores.ROUND):
				continue
		elif claim.is_empty() or not land.has(claim.id):
			continue
		for l: Dictionary in open:
			if not claim.is_empty():
				var may := Vector2i(l.id, claim.id)
				if not lets.has(may):
					lets[may] = territory.allowed(claim, l.asks[0][0], "chests")
				if not lets[may]:
					continue
			found[l.id] += e.items.count(l.item)
	var any := false
	for l: Dictionary in open:
		if l.have != found[l.id]:
			l.have = found[l.id]
			any = true
		if l.have >= need(l):
			l.done = true
			any = true
	return any


func _is_chest(id: String) -> bool:
	if not _chests.has(id):
		_chests[id] = Items.is_chest(id)
	return _chests[id]


## The cell of the last bed each of players `ids` set down.
func _beds(ids: Array) -> Array:
	var out := {}
	for b: Dictionary in placed.beds:
		if ids.has(int(b.get("by", 0))) and not placed.is_shelter(b):
			out[b.by] = b.cell
	return out.values()


## The teams changed for players `ids`: each has the list of the team they are in now; what was asked in a team that is no
## more goes back to who asked it.
func on_teams(ids: Array) -> void:
	var told := {}
	for id: int in ids:
		told[id] = true
	for id: int in _settle():
		told[id] = true
	changed.emit(told.keys())


## Gives the lists of the teams there are no more back; the players it gave to.
func _settle() -> Array:
	var told := {}
	for key: int in lists.keys():
		if key < 0 or teams.teams.has(key):
			continue
		for l: Dictionary in lists[key]:
			for a: Array in l.asks:
				var own: Array = lists.get_or_add(-a[0], [])
				var asked := own.any(func(o: Dictionary) -> bool: return o.item == l.item and o.text == l.text)
				if own.size() < MOST and not asked:
					own.append({"id": _next, "item": l.item, "text": l.text, "asks": [a], "have": 0, "done": l.done})
					_next += 1
				told[a[0]] = true
		lists.erase(key)
	return told.keys()


func to_saved() -> Dictionary:
	var out := []
	for key: int in lists:
		out.append([key, lists[key].map(func(l: Dictionary) -> Dictionary:
			return {"id": l.id, "item": l.item, "text": l.text, "asks": l.asks, "done": l.done})])
	return {"lists": out, "next": _next}


## Takes what a save holds (to_saved), after the teams; what does not fit is left out.
func from_saved(saved: Variant) -> void:
	lists.clear()
	_next = 1
	if not saved is Dictionary:
		return
	for e: Variant in saved.lists if saved.get("lists") is Array else []:
		if not (e is Array and e.size() == 2 and _number(e[0]) and int(e[0]) != 0 and e[1] is Array) or lists.size() >= MOST_LISTS:
			continue
		var list := []
		for l: Variant in (e[1] as Array).slice(0, MOST):
			var good := _line_of(l)
			if not good.is_empty():
				list.append(good)
				_next = maxi(_next, good.id + 1)
		if not list.is_empty():
			lists[int(e[0])] = list
	if _number(saved.get("next")):
		_next = maxi(_next, int(saved.next))
	_settle()


## A line as a save holds it; {} when it is none.
static func _line_of(l: Variant) -> Dictionary:
	if not (l is Dictionary and _number(l.get("id")) and l.get("item") is String and l.get("text") is String and l.get("asks") is Array):
		return {}
	var asks := []
	for a: Variant in l.asks:
		if a is Array and a.size() == 3 and _number(a[0]) and int(a[0]) != 0 and a[1] is String and _number(a[2]):
			asks.append([int(a[0]), a[1].left(NAME_MOST), clampi(int(a[2]), 0, MOST_ASKED)])
	var item := Items.canon(l.item) if l.item != "" else ""
	# (A thing of a mod put away is asked for no more.)
	if asks.is_empty() or item == "" and l.text == "" or item != "" and not Items.has(item):
		return {}
	return {"id": int(l.id), "item": item, "text": l.text.left(WORDS), "asks": asks, "have": 0, "done": l.get("done") == true}


static func _number(v: Variant) -> bool:
	return v is int or v is float and is_finite(v)
