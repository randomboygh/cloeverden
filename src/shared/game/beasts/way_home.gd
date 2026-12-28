extends "res://src/shared/game/beasts/way_in.gd"
## The way of a tame animal that sleeps in a fold (its species' `roost`: Yard) over the ground it walks: at dusk to the
## nearest place under a roof with room to lie down, round the haystack and in by the doorway; in the morning `out` again,
## to the open round the place it was told to stay at. Looked for as a beast's way in is, a few cells a step (look), but
## from the animal outwards, toward the nearest roof first, and no farther than REACH from where it stays. SHUT: there is no such place.

## How far (cells) from where it stays a place is looked for; and, come to one too narrow for its body (a doorway, the
## roof's edge), how many cells more for a better one.
const REACH := 16
const BETTER := 60
## A roof counts over a floor this many levels lower or higher than the animal stands at most; every ROOF_STEP-th cell is
## looked at for one.
const LEVELS := 3
const ROOF_STEP := 2
## How much farther (world units) the edge of a roof counts as than a place with roof all round it.
const EDGE := 100.0

## Whether it leads out into the open; where it ends (the middle of a cell), INF till it is found.
var out := false
var place := Vector3.INF
var _yard
var _animal
var _within: Rect2i
## The nearest place too narrow for its body (a cell, null: none yet), and the cells still looked at for a better one.
var _narrow: Variant = null
var _more := BETTER


func _init(yard, animal, to_the_open: bool) -> void:
	_yard = yard
	_animal = animal
	out = to_the_open
	var stays := Rect2i(_cell(animal.stay), Vector2i.ONE).grow(REACH)
	_within = stays.merge(Rect2i(_cell(animal.pos), Vector2i.ONE))
	super(yard.wildlife, {}, animal.pos, animal.stay)


func _begin(from: Vector3) -> void:
	if state != LOOKING:
		# Something stands in the way now: what was known of the floors is no more.
		_yard.floors = {}
	state = LOOKING
	place = Vector3.INF
	_narrow = null
	_more = BETTER
	_path.clear()
	_floors = _yard.floors
	_then = -1
	_least = 0
	_goal = _cell(_animal.stay)
	if not out and not _sees_roof(from):
		state = SHUT
		return
	var start := _stands_on(from)
	_cost[start] = 0
	_put(start, 0)


## Whether there is a roof within REACH with a place free under it: the way is looked for toward the nearest, one with roof
## all round it first.
func _sees_roof(from: Vector3) -> bool:
	var world = _yard.world
	var low := maxi(0, floori(from.y / CELL + 0.01) - LEVELS)
	var levels := ((1 << (2 * LEVELS + 1)) - 1) << low
	var best := INF
	for z in range(_within.position.y, _within.end.y, ROOF_STEP):
		for x in range(_within.position.x, _within.end.x, ROOF_STEP):
			var floors: int = world.roofed_floors(x, z) & levels
			if floors == 0:
				continue
			var at := Vector3((x + 0.5) * CELL, world.top_level(floors) * CELL, (z + 0.5) * CELL)
			var off := _flat(at, from)
			for i in 4:
				if off < EDGE and world.roofed_floors(x + WAYS[i].x, z + WAYS[i].y) & levels == 0:
					off += EDGE
			if off < best and _yard.is_free(_animal, at):
				best = off
				_goal = Vector2i(x, z)
	return best < INF


## How long the way is (world units).
func length() -> float:
	var far := 0.0
	for i in range(1, _path.size()):
		far += _flat(_path[i - 1], _path[i])
	return far


func _floor(c: Vector2i, from: float) -> float:
	return super(c, from) if _within.has_point(c) else 0.0


func _level(c: Vector2i, from: float) -> float:
	return _wildlife.stands(_animal, (c.x + 0.5) * CELL, (c.y + 0.5) * CELL, from)


func _end(c: Vector2i) -> Variant:
	if _narrow != null:
		_more -= 1
		if _more <= 0:
			return _narrow
	var at := _middle(c)
	if _yard.roofed(at) != out and (_flat(at, _animal.stay) <= _wildlife.TAME_ROAM if out else _yard.is_free(_animal, at)):
		if _wildlife.has_room(_animal, at) and (out or _covers(at)):
			return c
		if _narrow == null:
			_narrow = c
	return null


## Whether the whole body of the animal lying at `at` is under the roof, not its middle alone.
func _covers(at: Vector3) -> bool:
	for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		if not _yard.roofed(at + side * _animal.radius):
			return false
	return true


func _found(c: Vector2i) -> void:
	state = OPEN
	place = _middle(c)
	_path = _chain(c)
	_path.reverse()
	if _path.is_empty():
		_path.append(place)
	_at = 0
	_forget()


func _shut() -> void:
	if _narrow != null:
		_found(_narrow)
		return
	state = SHUT
	_forget()
