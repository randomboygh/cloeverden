extends "res://src/shared/game/beasts/way_in.gd"
## The ways of a flock a dog drives home (WildlifeDrive), all in one search: from their yard outwards over the ground, till the
## last of them is come to, so each walks its own chain of cells to the same yard (Lane). A shut wicket or gate of its owner's
## counts as open ground (WayIn.pushes): the dog pushes it. One not come to has no way.


## The way of one animal of the flock over the cells of the search.
class Lane extends "res://src/shared/game/beasts/way_in.gd":
	var _ways
	## The gates on it: [the place among its cells, the gate's key], in order; and key -> thing of those not passed.
	var _on_way := []
	var _ahead_of := {}

	func _init(ways, from: Vector3, to: Vector3) -> void:
		_ways = ways
		super(ways._wildlife, ways._spec, from, to)

	func _begin(from: Vector3) -> void:
		_then = -1
		_at = 0
		_floors = _ways._floors
		var start: Variant = _ways.near_done(from)
		state = LOST if start == null else OPEN
		_path = []
		if start != null:
			_path = _ways._chain(start)
			_path.append(_prey)
		_on_way = []
		_ahead_of = {}
		for i in _path.size():
			var e: Dictionary = _ways.gates.get(_cell(_path[i]), {})
			if not e.is_empty():
				_on_way.append([i, e.key])
				_ahead_of[e.key] = e

	func anew(from: Vector3) -> void:
		_begin(from)

	## Where it goes now, asked by another: next() counts how often it is asked from one spot.
	func heading() -> Vector3:
		return _path[mini(_at, _path.size() - 1)] if not _path.is_empty() else _prey

	func first() -> Vector3:
		return _path[0]

	func _floor(c: Vector2i, from: float) -> float:
		return _ways._floor(c, from)

	## The shut and open gates on the way that is left: key -> thing.
	func gates_ahead() -> Dictionary:
		while not _on_way.is_empty() and _on_way[0][0] < _at:
			_ahead_of.erase(_on_way.pop_front()[1])
		return _ahead_of


## The cells the flock stands on that were not come to yet, and the least square round them.
var _left := {}
var _box := Rect2i()


func _init(wildlife, spec: Dictionary, to: Vector3, flock: Array, owner) -> void:
	pushes = owner
	_spec = spec
	_wildlife = wildlife
	for a in flock:
		_left[_stands_on(a.pos)] = true
	_boxed()
	super(wildlife, spec, to, to)


func _begin(_from: Vector3) -> void:
	state = LOOKING
	_least = 0
	var start := _cell(_prey)
	_cost[start] = 0
	_floors[start] = _prey.y
	_put(start, _ahead(start))


func _level(c: Vector2i, from: float) -> float:
	return _wildlife.level_for_tame(_spec, (c.x + 0.5) * CELL, (c.y + 0.5) * CELL, from)


func _boxed() -> void:
	var first := true
	for c: Vector2i in _left:
		_box = Rect2i(c, Vector2i.ZERO) if first else _box.expand(c)
		first = false


## Toward the square round those left.
func _ahead(c: Vector2i) -> int:
	var d := Vector2i(maxi(0, maxi(_box.position.x - c.x, c.x - _box.end.x)), maxi(0, maxi(_box.position.y - c.y, c.y - _box.end.y)))
	return 2 * maxi(d.x, d.y) + mini(d.x, d.y)


func _end(c: Vector2i) -> Variant:
	if not _left.erase(c):
		return null
	if _left.is_empty():
		return c
	_boxed()
	return null


## Nothing is forgotten: the lanes are read off what was looked at.
func _found(_c: Vector2i) -> void:
	state = OPEN


func _shut() -> void:
	state = OPEN


## The cell come to nearest `at` (world units; up against a fence it stands in the fence's own cell), null for none about.
func near_done(at: Vector3) -> Variant:
	var c := _cell(at)
	if _done.has(c):
		return c
	var best: Variant = null
	var least := INF
	for z in range(-3, 4):
		for x in range(-3, 4):
			var n := c + Vector2i(x, z)
			var off := Vector2(at.x, at.z).distance_squared_to((Vector2(n) + Vector2(0.5, 0.5)) * CELL)
			if off < least and _done.has(n):
				best = n
				least = off
	return best


## How far (world units over the ground) it is home from `at`; INF where no way is known.
func far(at: Vector3) -> float:
	var c: Variant = near_done(at)
	return INF if c == null else _cost[c] * 0.5 * CELL
