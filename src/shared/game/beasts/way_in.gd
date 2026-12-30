extends RefCounted
## The way of a beast that a fence stops (its species' `raid_fenced`: a wolf come by night, Yard) to a tame animal asleep
## in the open. It is looked for a few cells a frame (look), from that animal outwards over the ground such a beast walks,
## toward where the beast stands; the beast waits meanwhile, out of everyone's sight. Found, it is walked by its corners
## (next): in by the gap in the fence or the open gate; a gate shut before its nose makes it look anew. With no way in the
## fence holds: the beast goes round outside it till it gives up (Yard.RAID_TIME). Too far round (MOST cells), it has
## nowhere to go (LOST). A sheep's way to its bed is another such (way_home.gd).

const WorldData := preload("res://src/shared/world/world_data.gd")
const CELL := WorldData.CELL

## What is known of the way: still looked for, found, shut by a fence, not found.
enum {LOOKING, OPEN, SHUT, LOST}

## The most cells looked at.
const MOST := 3000
## The highest step it goes up or down (world units, as Wildlife.MAX_STEP).
const STEP := 0.55
## How near (world units) to a corner of the way it turns to the next one, if it can walk there straight, and how near
## it does whether it can or not.
const THERE := 0.35
const AT := 0.02
## The most cells of the way walked at one go in a straight line. Half its body on that line (cells; over
## Wildlife.FENCE_GAP by a half of SAMPLE, so no post between two looks stops it), and how often (cells) the line is
## looked at.
const STRAIGHT := 24
const BODY := 0.35
const SAMPLE := 0.2
## How far (cells) from the last ground inside a fence that holds the beast goes round it: over the fence and a step more.
const ROUND := 2.5
## How many times running it is asked for from the same spot before something counts as standing in the way.
const STUCK := 3
## The eight ways out of a cell with their costs; the four straight ones first.
const WAYS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]

var state := LOOKING
## Who pushes the shut wickets and gates of their own on the way open (null: nobody, they are fences), and those on the ground
## looked at so far: cell -> thing.
var pushes = null
var gates := {}
var _wildlife
var _spec: Dictionary
## Where the animal lies, and the cell the beast stands on.
var _prey: Vector3
var _goal: Vector2i
## Each cell come to: the next one toward the animal and what the way from there costs; the floors looked up.
var _came := {}
var _cost := {}
var _floors := {}
## The cells to go on from by the cost of the way through them, and the least of those.
var _open := {}
var _least := 0
var _done := {}
## Those of the cells gone on from that have something in the way on one of their four sides.
var _rim: Array[Vector2i] = []
## The way: the cells from the beast to the animal, or the corners round the fence; which of them it goes to now, which it
## turns to there (-1: not looked for yet) and, round the fence, which way.
var _path: Array[Vector3] = []
var _at := -1
var _then := -1
var _round := 1
## Where the beast was when last asked, and how many times running it was there.
var _last := Vector3.INF
var _still := 0


## The way of a beast of species `spec` that stands at `from` to the animal at `to` (world units).
func _init(wildlife, spec: Dictionary, from: Vector3, to: Vector3) -> void:
	_wildlife = wildlife
	_spec = spec
	_prey = to
	_begin(from)


func _begin(from: Vector3) -> void:
	state = LOOKING
	_path.clear()
	_floors.clear()
	_goal = _stands_on(from)
	_then = -1
	_least = 0
	var start := _cell(_prey)
	_cost[start] = 0
	_floors[start] = _prey.y
	_put(start, _ahead(start))


## The cell a beast at `from` goes from: its own, or up against a gate, on the edge of the gate's cell, the nearest beside.
func _stands_on(from: Vector3) -> Vector2i:
	var own := _cell(from)
	var best := own
	var least := INF
	for way: Vector2i in [Vector2i.ZERO] + WAYS:
		var c := own + way
		var off := Vector2(from.x, from.z).distance_squared_to((Vector2(c) + Vector2(0.5, 0.5)) * CELL)
		if off < least and absf(_floor(c, from.y) - from.y) <= STEP:
			least = off
			best = c
	return best


## Looks at `cells` more cells.
func look(cells: int) -> void:
	while state == LOOKING and cells > 0:
		cells -= 1
		if _open.is_empty():
			_shut()
			return
		while not _open.has(_least):
			_least += 1
		var list: Array = _open[_least]
		var c: Vector2i = list.pop_back()
		if list.is_empty():
			_open.erase(_least)
		if _done.has(c):
			continue
		_done[c] = true
		var end: Variant = _end(c)
		if end != null:
			_found(end)
			return
		if _done.size() > MOST:
			state = LOST
			return
		_spread(c)


## Where the beast at `pos` goes now, `prey` being where the animal lies.
func next(pos: Vector3, prey: Vector3) -> Vector3:
	_still = _still + 1 if pos == _last and state != LOOKING and _flat(pos, prey) > THERE else 0
	_last = pos
	match state:
		OPEN:
			if _still >= STUCK:
				_still = 0
				_begin(pos)
				return pos
			while not inside() and _turns(pos):
				_at = _then
				_then = -1
			return prey if inside() else _path[_at]
		SHUT:
			if _still >= STUCK:
				_still = 0
				_round = -_round
				_at = posmod(_at + _round, _path.size())
			elif _flat(pos, _path[_at]) < THERE:
				_at = posmod(_at + _round, _path.size())
			return _path[_at]
	return pos


## Whether nothing is left of the way but to walk up to the animal itself.
func inside() -> bool:
	return state == OPEN and _at >= _path.size() - 1


## The cell the way ends on, now that `c` was come to; null: it is looked for on.
func _end(c: Vector2i) -> Variant:
	return c if c == _goal else null


func _spread(c: Vector2i) -> void:
	var y: float = _floors[c]
	var free := 0
	for i in WAYS.size():
		var way := WAYS[i]
		# Slantwise only past two free cells.
		if i >= 4 and (free & (1 if way.x > 0 else 2) == 0 or free & (4 if way.y > 0 else 8) == 0):
			continue
		var n := c + way
		var ny := _floor(n, y)
		if ny <= 0.0 or absf(ny - y) > STEP:
			continue
		if i < 4:
			free |= 1 << i
		var cost: int = _cost[c] + (2 if i < 4 else 3)
		if _done.has(n) or cost >= int(_cost.get(n, 1 << 30)):
			continue
		_cost[n] = cost
		_came[n] = c
		_put(n, cost + _ahead(n))
	if free != 15:
		_rim.append(c)


func _put(c: Vector2i, cost: int) -> void:
	if not _open.has(cost):
		_open[cost] = []
	_open[cost].append(c)
	_least = mini(_least, cost)


## The least the way from cell `c` to the beast can cost.
func _ahead(c: Vector2i) -> int:
	var d := (c - _goal).abs()
	return 2 * maxi(d.x, d.y) + mini(d.x, d.y)


## The floor of cell `c`, come to from height `from`.
func _floor(c: Vector2i, from: float) -> float:
	if not _floors.has(c):
		_floors[c] = _level(c, from)
		if pushes != null and _floors[c] - from > STEP:
			var e: Dictionary = _wildlife.gate_on(c, from, pushes)
			if not e.is_empty():
				gates[c] = e
				_floors[c] = from
	return _floors[c]


func _level(c: Vector2i, _from: float) -> float:
	return _wildlife.walked(_spec, (c.x + 0.5) * CELL, (c.y + 0.5) * CELL)


func _found(c: Vector2i) -> void:
	state = OPEN
	_path = _chain(c)
	_path.append(_prey)
	_at = 0
	_forget()


## The cells from `c` back to the one the way was looked for from, that one left out.
func _chain(c: Vector2i) -> Array[Vector3]:
	var cells: Array[Vector3] = []
	while _came.has(c):
		cells.append(_middle(c))
		c = _came[c]
	return cells


func _middle(c: Vector2i) -> Vector3:
	return Vector3((c.x + 0.5) * CELL, _floors[c], (c.y + 0.5) * CELL)


## Whether the beast at `pos` leaves the corner it goes to for the next one (_then).
func _turns(pos: Vector3) -> bool:
	var off := _flat(pos, _path[_at])
	if off > THERE:
		return false
	if _then == -1:
		_then = _corner(_at)
	return off <= AT or _clear(pos, _path[_then])


## The farthest cell of the way that is gone to in a straight line from cell `i` of it: the next one always is, one
## farther where the ground between is walked over.
func _corner(i: int) -> int:
	var near := i + 1
	var far := mini(i + STRAIGHT, _path.size() - 1)
	if far == near or _clear(_path[i], _path[far]):
		return far
	while far - near > 1:
		var j := (near + far) / 2
		if _clear(_path[i], _path[j]):
			near = j
		else:
			far = j
	return near


## Whether the beast can walk from `a` straight to `b`: each cell its body comes into on the way is one to step on.
func _clear(a: Vector3, b: Vector3) -> bool:
	var from := Vector2(a.x, a.z) / CELL
	var by := Vector2(b.x, b.z) / CELL - from
	var n := maxi(1, ceili(maxf(absf(by.x), absf(by.y)) / SAMPLE))
	var body := Vector2(BODY, BODY)
	var on := a.y
	var was := Rect2i()
	for i in n + 1:
		var p := from + by * i / n
		var low := Vector2i((p - body).floor())
		var cells := Rect2i(low, Vector2i((p + body).floor()) - low)
		if cells == was and i > 0:
			continue
		was = cells
		var y := _floor(Vector2i(p.floor()), on)
		if absf(y - on) > STEP:
			return false
		on = y
		for z in range(cells.position.y, cells.end.y + 1):
			for x in range(cells.position.x, cells.end.x + 1):
				var beside := _floor(Vector2i(x, z), y)
				if beside <= 0.0 or absf(beside - y) > STEP:
					return false
	return true


## Every cell the animal could be come at from was looked at: a fence is round them. The corners of the way round it, from
## the one nearest the beast on.
func _shut() -> void:
	state = SHUT
	var low := _rim[0]
	var high := _rim[0]
	for c in _rim:
		low = low.min(c)
		high = high.max(c)
	var r := Rect2(low, high - low + Vector2i.ONE).grow(ROUND)
	var here := Vector2(_goal) + Vector2(0.5, 0.5)
	var best := INF
	for corner: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		if corner.distance_to(here) < best:
			best = corner.distance_to(here)
			_at = _path.size()
		_path.append(Vector3(corner.x * CELL, _prey.y, corner.y * CELL))
	_forget()


## Looked for no more: only the floors looked up stay, for the way is straightened over them (_clear).
func _forget() -> void:
	_came.clear()
	_cost.clear()
	_open.clear()
	_done.clear()
	_rim.clear()


static func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
