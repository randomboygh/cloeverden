extends RefCounted
## The rafts and boats on the water (decision 178, answer 4Б): each launched from the bag
## (ActionsBoat) floats where it was left, moored, until it is boarded again or taken back
## up into the bag. Two may sit in one: the first aboard rows it (seat 0, the body moves
## it), the other is carried (seat 1). Who sits where is the characters' (Character.vessel,
## seat), not kept here. A record: {"id", "item" (the vessel's item), "at" (world units,
## the middle of the hull on the water), "turn" (radians, the way it last went: 0 south),
## "by" (the id of the one who rowed it last, NOBODY in a world of before that was kept: whose
## map marks it wherever it is, PlayerLink), "items" (its cargo: an Inventory of its item's
## `cargo` slots, null for none)}.
## Kept in the world's save (to_list); told to the clients by `changed`, `gone` and `loaded`.

const Items := preload("res://src/shared/content/items.gd")
const Body := preload("res://src/shared/game/player/body.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")

## A vessel was launched or moved (a move told once it went TELL_MOVE or turned TELL_TURN).
signal changed(v: Dictionary)
## A vessel was taken up.
signal gone(id: int)
## What vessel `id` carries changed (its "items").
signal loaded(id: int)

## How far (world units) and how much (radians) a vessel moves before it is told again.
const TELL_MOVE := 0.1
const TELL_TURN := 0.3
const NOBODY := -1
## Whose a stranger's vessel is, as a client is told (PlayerLink): not theirs, and no more.
const ANOTHER := -2

## The vessels by id.
var list := {}
var _next := 1


## A new vessel of item `item` floating at `at`, turned `turn`, launched by player `by`: one of NOBODY is told of to
## everybody in the world.
func launch(item: String, at: Vector3, turn: float, by: int) -> Dictionary:
	var v := {"id": _next, "item": item, "at": at, "turn": turn, "told": at, "told_turn": turn, "by": by}
	_next += 1
	list[v.id] = v
	_hold(v)
	changed.emit(v)
	return v


func of(id: int) -> Dictionary:
	return list.get(id, {})


## Moves vessel `v` to `at`, turned `turn`; told when it went far enough.
func move(v: Dictionary, at: Vector3, turn: float) -> void:
	v.at = at
	v.turn = turn
	if at.distance_to(v.told) >= TELL_MOVE or absf(angle_difference(turn, v.told_turn)) >= TELL_TURN:
		v.told = at
		v.told_turn = turn
		changed.emit(v)


## Player `by` took the oars of vessel `v`: it is theirs now.
func take_oars(v: Dictionary, by: int) -> void:
	if v.by != by:
		v.by = by
		changed.emit(v)


func remove(id: int) -> void:
	if list.erase(id):
		gone.emit(id)


## Gives vessel `v` the slots of its item's `cargo` (null for none), told by `loaded` as
## they change; the id is bound, not the record (an inventory holding a callable to the
## record that holds it would never be freed). It takes a laden chest, but no laden raft or boat (Inventory.hulls).
func _hold(v: Dictionary) -> void:
	var n := cargo_of(v.item)
	v["items"] = Inventory.new(n) if n > 0 else null
	if v.items != null:
		v.items.hulls = false
		v.items.changed.connect(loaded.emit.bind(v.id))


## The cargo slots of vessel item `item` (its `cargo`), 0 when it carries nothing.
static func cargo_of(item: String) -> int:
	return int(Items.get_item(item).get("cargo", {}).get("places", 0)) if item != "" and Items.has(item) else 0


## What the vessels carry spoils `days` of game time (Inventory.spoil) at the open air's
## pace of the season (no roof over the water). The session's step; the vessels are few.
func spoil(days: float, winter: bool) -> void:
	for v: Dictionary in list.values():
		if laden(v):
			v.items.spoil(days, Inventory.spoil_rate(winter, false))


## True when vessel `v` carries something.
static func laden(v: Dictionary) -> bool:
	return v.get("items") != null and not v.items.is_empty()


## The seats of vessel `v` (its item's `seats`), 0 when its item is not loaded.
static func seats(v: Dictionary) -> int:
	return Items.get_item(v.get("item", "")).get("vessel", {}).get("seats", 0)


## The hull of vessel item `item` that must lie on open water (Body.hull): its `hull` (half
## the width, half the length, the bow's narrowing, cells), Body.HULL round for none.
static func hull_of(item: String) -> Vector3:
	var h: Array = Items.get_item(item).get("vessel", {}).get("hull", []) if item != "" and Items.has(item) else []
	return Vector3(h[0], h[1], h[2]) if h.size() == 3 else Vector3(Body.HULL, Body.HULL, 0.0)


## The vessel nearest `at` (world units, across the ground) within `reach`, {} for none:
## measured to the edge of its hull (hull_of, turned its way) and Body.HULL past it, so a
## long boat is as near from its bow or its side as a small one from its middle.
func near(at: Vector3, reach: float) -> Dictionary:
	var best := {}
	var best_d := reach
	for v: Dictionary in list.values():
		var far := far_to(v, at)
		if far <= best_d and absf(v.at.y - at.y) < 2.0:
			best_d = far
			best = v
	return best


## How far (world units, across the ground) `at` is from vessel `v`: to the edge of its
## hull (hull_of, turned its way) and Body.HULL past it.
static func far_to(v: Dictionary, at: Vector3) -> float:
	var h := hull_of(v.item)
	var d := Vector2(at.x - v.at.x, at.z - v.at.z) / WorldData.CELL
	var ahead := Vector2(sin(v.turn), cos(v.turn))
	var off := Vector2(maxf(0.0, absf(d.dot(Vector2(ahead.y, -ahead.x))) - h.x), maxf(0.0, absf(d.dot(ahead)) - h.y))
	return (off.length() + Body.HULL if off != Vector2.ZERO else minf(d.length(), Body.HULL)) * WorldData.CELL


## What a client is told of vessel `v`: [id, item, at, turn, by].
static func record(v: Dictionary) -> Array:
	return [v.id, v.item, v.at, v.turn, v.by]


func records() -> Array:
	return list.values().map(func(v: Dictionary) -> Array: return record(v))


## What a client is told of the cargo of vessel `v`: [id, Inventory.to_dict()] ({} for none).
static func cargo_record(v: Dictionary) -> Array:
	return [v.id, v.items.to_dict() if v.get("items") != null else {}]


## The vessels for the world's save (numbers only: it is JSON).
func to_list() -> Array:
	return list.values().map(func(v: Dictionary) -> Dictionary:
		var d := {"id": v.id, "item": v.item, "at": [v.at.x, v.at.y, v.at.z], "turn": v.turn}
		if v.by != NOBODY:
			d["by"] = v.by
		if laden(v):
			d["items"] = v.items.to_dict()
		return d)


## Puts back the vessels of the world's save, each told (`changed`): in single player the
## client's link may have taken the whole list before the save was read (Main restores the
## world once the chunks round the player are made), and would never draw them.
func from_list(saved: Array) -> void:
	for id: int in list.keys():
		remove(id)
	for d: Variant in saved:
		if not d is Dictionary or not d.get("at") is Array or d.at.size() != 3:
			continue
		var item := Items.canon(str(d.get("item", "")))
		if not Items.has(item):
			continue
		var at := Vector3(float(d.at[0]), float(d.at[1]), float(d.at[2]))
		var turn := float(d.get("turn", 0.0))
		var id := int(d.get("id", _next))
		var v := {"id": id, "item": item, "at": at, "turn": turn, "told": at, "told_turn": turn, "by": int(d.get("by", NOBODY))}
		list[id] = v
		_hold(v)
		if v.items != null and d.get("items") is Dictionary:
			v.items.from_dict(d.items)
		_next = maxi(_next, id + 1)
		changed.emit(v)
		if laden(v):
			loaded.emit(id)
