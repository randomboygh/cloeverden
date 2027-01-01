extends "res://src/client/input/pilot/pilot_house.gd"
## The eighth part of the autopilot: what is worth carrying. With the bag nearly full what is of no use goes into the chests by
## the camp or, with no room there, on the ground; what was thrown away is not picked up again until it is wanted.

## The free slots under which the bag is emptied, and how many are made free then.
const FREE_SLOTS := 2
const FREE_WANTED := 5
## How much a slot is worth: nothing, more of what there is a stack of already, of use, not to be parted with.
enum {JUNK, SPARE, OF_USE, KEPT}
## The kinds of food carried, and how many makings deep what an aim takes is of use.
const FOODS := 3
const USE_DEEP := 4
## How long what is of use is taken for known, ms.
const USES_MS := 15000

## The things aimed for (Autopilot._next), and what of use for them: id -> true (_uses_now).
var _ahead: Array = []
var _uses := {}
var _uses_until := 0
## What was thrown away as junk: id -> true (spurned).
var _spurned := {}


## The ids not to be picked up by the way (Gathering.update), `most` at the most: none while the autopilot is off.
func spurned(most: int) -> Array:
	return _spurned.keys().slice(0, maxi(0, most)) if on else []


## What the things aimed for take, made of what: id -> true.
func _uses_now() -> Dictionary:
	if Time.get_ticks_msec() >= _uses_until:
		_uses_until = Time.get_ticks_msec() + USES_MS
		_uses = {}
		var stock = game.workshop.stock()
		for id: String in _ahead:
			_use(id, stock, 0)
		for id: String in _uses:
			_spurned.erase(id)
	return _uses


func _use(id: String, stock, deep: int) -> void:
	if _uses.has(id) or deep > USE_DEEP:
		return
	_uses[id] = true
	var best := {}
	var best_cost := INF
	for r: Dictionary in _ways_to(id):
		var cost := _cost(r, 1, stock, [])
		if cost < best_cost or best.is_empty():
			best = r
			best_cost = cost
	if best.is_empty():
		return
	for key: String in Crafting.takes(best):
		for of: String in Crafting.items_for(key):
			_use(_canon(of), stock, deep + 1)
	if best.at != "":
		_use(_canon(best.at), stock, deep + 1)


## What each slot of the bag is worth (JUNK…), by its number; the free ones are not there.
func _worths() -> Dictionary:
	var uses := _uses_now()
	var slots: Array = game.character.slots()
	var out := {}
	var had := {}
	var foods := []
	for s: Variant in slots:
		if s is Array and Items.food(s[0]) > 0.0 and not _harms(s[0]) and not foods.has(s[0]):
			foods.append(s[0])
	foods.sort_custom(func(a: String, b: String) -> bool: return Items.food(a) > Items.food(b))
	foods = foods.slice(0, FOODS)
	for i in slots.size():
		if not slots[i] is Array:
			continue
		var id := _canon(slots[i][0])
		var item := Items.get_item(id)
		var kind := str(item.get("tool", "none"))
		var worth := JUNK
		if _bag().contents(i) != null or _bag().works.has(i):
			worth = KEPT
		elif kind != "none" and slots[i][0] in [Tools.best_of(_bag(), kind), _weapon()] and not had.has(id):
			worth = KEPT
		elif uses.has(id) or foods.has(slots[i][0]) or _is_bed(id) or _wanted.has(id) \
				or _wears(id) \
				or Crafting.works_at(id):
			worth = SPARE if had.has(id) else OF_USE
		had[id] = true
		out[i] = worth
	return out


## Whether `id` is a garment for a part of the body with nothing on it.
func _wears(id: String) -> bool:
	return not Items.wear_on(id) in ["", "none"] and _bag().gear.get(Items.wear_on(id)) == null


## The slot that is parted with first: the least worth, of those the heaviest; -1 when all that is left is of use.
func _worst_slot(worths: Dictionary, most: int) -> int:
	var worst := -1
	var least := INF
	var slots: Array = game.character.slots()
	for i: int in worths:
		if worths[i] > most:
			continue
		var rank: float = worths[i] * 10000.0 - Items.weight(slots[i][0]) * int(slots[i][1])
		if rank < least:
			least = rank
			worst = i
	return worst


## The bag is nearly full or too heavy: what is of no use goes into the chests by the camp; with none there or no room in them, out
## of the bag, a stack at a time, until FREE_WANTED slots are free.
func _empties_bag() -> bool:
	var free: int = game.character.slots().count(null)
	var heavy: bool = _bag().overloaded()
	if free >= (FREE_WANTED if _emptying else FREE_SLOTS) and not heavy:
		_emptying = false
		return false
	if _left_alone("bag"):
		return false
	_emptying = true
	var worths := _worths()
	# What is of use goes too, when nothing else makes the room.
	var worst := _worst_slot(worths, SPARE if free >= FREE_SLOTS and not heavy else OF_USE)
	if worst < 0:
		_emptying = false
		_leave_alone("bag", 20000)
		return false
	var slots: Array = game.character.slots()
	var chest := _placed_near(func(e: Dictionary) -> bool:
		return str(Items.get_item(e.item).get("prop", "")) == "chest" and game.placed.lets(game.character, e, "chests", true), STATION_FAR)
	if not chest.is_empty() and Items.category(slots[worst][0]) != "tools":
		_think("[pilot_th_bag_chest]")
		var stays := []
		for i: int in worths:
			if worths[i] > maxi(SPARE, worths[worst]) and not stays.has(slots[i][0]):
				stays.append(slots[i][0])
		_take_up({"what": "stow", "at": Placed.center(chest), "cell": chest.cell, "stays": stays.slice(0, _bag().FAVOURITES_MAX)})
		return true
	var id := _canon(slots[worst][0])
	_think("[pilot_th_bag]")
	if _opens_bag("bag", worst):
		return true
	_tell("[pilot_throws]", id)
	Journal.info("game", "autopilot: throws away %s, worth %d" % [id, worths[worst]], true)
	if worths[worst] == JUNK:
		_spurned[id] = true
	_leave_alone("take " + id, 60000)
	_heaps.append(_feet())
	if _heaps.size() > HEAPS:
		_heaps.pop_front()
	game.net.request(Protocol.THROW, [worst, int(slots[worst][1])])
	_wait = 0.5
	return true


## The bag is being emptied: on until FREE_WANTED slots are free.
var _emptying := false


## Whether a thing lying about is worth a slot: with the bag filling up only what is of use is.
func _worth_taking(id: String) -> bool:
	if _spurned.has(id):
		return false
	return game.character.slots().count(null) > FREE_WANTED or _uses_now().has(id) or _wanted.has(id) or Items.food(id) > 0.0 and not _harms(id)
