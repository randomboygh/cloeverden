extends "res://src/client/input/work/work_base.gd"
## The second part of the lock on the action button (WorkLock): what the work leaves lying about, walked to for the pickup
## to take it, and a bag that takes no more: what the work brought is carried to the nearest chest of one's own, put into it
## and those round it, each thing to its like (Protocol.BAG_SPREAD, as the button «Разложить по сундукам»), and the body
## comes back to the work. What the bag held before the work stays in it, the favourites its own lock keeps there too.

const Inventory := preload("res://src/shared/game/player/inventory.gd")
const WorldActions := preload("res://src/shared/game/hands/world_actions.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Phrases := preload("res://src/client/common/phrases.gd")
const TapWalk := preload("res://src/client/input/pilot/tap_walk.gd")

## The farthest chest gone to, cells.
const CHEST_FAR := 96.0
## Seconds the server is waited for as the bag is emptied.
const ANSWER := 5.0
## How near the middle of the body comes back to where it left its work, cells.
const BY_WORK := 2.0
## The body's middle over its feet, world units (as WorldActions.too_far).
const BODY_MIDDLE := Vector3(0.0, 0.5, 0.0)
## What the server says of a full bag, left unsaid while the lock is shut: it says itself what it does about it (speaks_for).
const FULL := ["[the_bag_is_full]", "[the_bag_is_heavy_things]"]

## How many of each thing the bag held as the lock was shut: what there is more of the work brought.
var _had := {}
## The things lying by the work that the bag takes no more of (_fallen), as a set of ids.
var _over := {}
## The column the work leaves its things lying round, and how many cells round it they are walked to.
var _litter := Vector2i.ZERO
var _litter_far := 0.0
## The bag is being emptied (_carry): where the body left the work for it, why the last chest tried did not take it, and
## how long ago the server was asked, seconds (-1 for not yet).
var _carrying := false
var _left_at := Vector3.ZERO
var _why_not := ""
var _asked := -1.0
## The way walked to a chest last (TapWalk.trod) and the chest's cell: back by it, and on to it the next time.
var _trail: Array[Vector3] = []
var _trail_to := Vector3i.ZERO


## Whether what the work brought is on its way to a chest.
func carrying() -> bool:
	return on and _carrying


## Whether the word `key` of the server is of what the lock says itself: a full bag.
func speaks_for(key: String) -> bool:
	return on and kind != HOLD and key in FULL


## Notes what the bag holds as the work begins.
func _begin_bag() -> void:
	_carrying = false
	_over = {}
	_had = {}
	var inv = game.character.inventory
	for s in inv.slots:
		if s != null:
			_had[s[0]] = _had.get(s[0], 0) + s[1]


## Whether the bag takes no more of thing `id`, or of what lies as drop `d`: there is no room, or it is too heavy (the
## pickup's rule).
func _takes_no_more(id: String, d := []) -> bool:
	var inv = game.character.inventory
	var past_limit: bool = game.settings.value("pickup_heavy", false)
	var room: int = inv.room_for(id) if d.is_empty() else inv.room_like(WorldActions.stack_of(d))
	return room == 0 or not past_limit and WorldActions._light_enough(inv, id) == 0


## The nearest thing lying within `far` cells of column `middle` that the pickup takes, {} for none left; what of it the bag
## takes no more of is known then (_over).
func _fallen(middle: Vector2i, far: float) -> Dictionary:
	_over = {}
	var v: Dictionary = game.settings.values
	var inv = game.character.inventory
	var from: Vector3 = game.player.position
	var trunk := (Vector2(middle) + Vector2(0.5, 0.5)) * CELL
	var best := {}
	var best_way := INF
	var home := WorldData.chunk_key(middle.x, middle.y)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			for d: Array in game.world.drops_at(home + Vector2i(dx, dz)):
				var at: Vector3 = d[1]
				if Vector2(at.x, at.z).distance_to(trunk) > far * CELL or _skip.has(_cell_of(at)):
					continue
				var id: String = Items.get_item(d[0]).get("id", d[0])
				if d[0] == Items.SACK or WorldActions.is_body(d) or not WorldActions._wanted(inv, id, int(v.pickup)) \
						or v.pickup_skip.has(id):
					continue
				if _takes_no_more(id, d):
					_over[id] = true
					continue
				var way := at.distance_to(from)
				if way < best_way:
					best_way = way
					best = {"what": "lying", "cell": _cell_of(at), "at": at}
	return best


## The nearest of what lies by the work now, as _fallen.
func _lying_about() -> Dictionary:
	return _fallen(_litter, _litter_far)


## On to what lies about, or, when the bag takes no more of it, to a chest. False with nothing left lying.
func _takes_up() -> bool:
	_job = _lying_about()
	if _job.is_empty() and not _over.is_empty():
		_carry()
	return not _job.is_empty() or not on


# --- The bag carried to a chest -----------------------------------------------------------


## The bag takes no more: on to the nearest chest there is; with none left the lock opens.
func _carry() -> void:
	var walk = game.controls.tap_walk
	var begins := not _carrying
	if begins:
		_carrying = true
		_why_not = "[lock_bag_full]"
		_left_at = game.player.position
	var e := _chest() if walk.can_walk() else {}
	if e.is_empty():
		open(_why_not)
		return
	if begins:
		game.hud.toast("[lock_to_chest]")
		changed.emit()
	_asked = -1.0
	walk.trod = [] as Array[Vector3]
	_job = {"what": "chest", "cell": e.cell, "at": Placed.center(e)}


## The nearest chest of the player's own within CHEST_FAR with room for something the work brought, {} for none.
func _chest() -> Dictionary:
	var stays := _stays()
	var inv = game.character.inventory
	var goes: Dictionary = inv.going(0, stays)
	if goes.is_empty() or stays.size() > Inventory.FAVOURITES_MAX:
		return {}
	for e: Dictionary in game.placed.stores_near(game.player.position, CHEST_FAR * CELL, game.character, true):
		if not _skip.has(e.cell) and not game.placed.strangers(game.character, e) \
				and goes.keys().any(func(id: String) -> bool: return e.items.room_for(id) > 0):
			return e
	return {}


## The ids of what stays in the bag as it is emptied: all the work did not bring, and the favourites the bag's own lock
## keeps there.
func _stays() -> Array:
	var inv = game.character.inventory
	var out: Array = game.settings.bag_liked().duplicate()
	for s in inv.slots:
		if s != null and not out.has(s[0]) and not _over.has(s[0]) and inv.count(s[0]) <= int(_had.get(s[0], 0)):
			out.append(s[0])
	return out


## A frame by the chest: what the work brought goes from the bag into it and those round it, and its answer is waited for.
func _empty_bag(delta: float) -> void:
	if _asked >= 0.0:
		_asked += delta
		if _asked > ANSWER:
			_emptied(null, _job.cell)
		return
	_asked = 0.0
	var walk = game.controls.tap_walk
	_trail = walk.trod
	_trail_to = _job.cell
	game.net.request(Protocol.BAG_SPREAD, [0, _stays(), false]).then(_emptied.bind(_job.cell))


## The server's answer (`v`: what went, id -> how many, and what found no room) to _empty_bag at the chest at `cell`.
func _emptied(v: Variant, cell: Vector3i) -> void:
	if not on or _job.get("what", "") != "chest" or _job.cell != cell:
		return
	_job = {}
	if not v is Array or v[0].is_empty():
		_skip[cell] = true
		_why_not = "[lock_chests_full]"
		return
	game.hud.toast(Phrases.naming(["[put_away]", "[put_away_two]", "[put_away_and_more]"],
		v[0].keys().map(func(id: String) -> Array: return [Items.title(id), v[0][id]])))
	_carrying = false
	_over = {}
	_job = {"what": "back", "cell": _cell_of(_left_at), "at": _left_at + BODY_MIDDLE}
	changed.emit()


## The way to the chest from its end, [] where it goes down deeper than the body climbs, or does not begin by the work: the
## stick led the body off on the way, and it was looked for anew from there.
func _way_back() -> Array[Vector3]:
	if _trail.is_empty() or _trail[0].distance_to(_left_at) > BY_WORK * CELL:
		return []
	for i in range(1, _trail.size()):
		if _trail[i - 1].y - _trail[i].y > TapWalk.CLIMB * CELL:
			return []
	var back := _trail.duplicate()
	back.reverse()
	return back
