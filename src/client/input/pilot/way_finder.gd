extends RefCounted
## What a way over the columns is made of (part 1 of the walks, TapWalk goes on from here): where the body stands in a
## column and whether it gets there from the one beside it, asked of a probe body: a step of up to a cell up is jumped, a
## drop of up to DROP cells walked off, what stands across the way is leapt over with a gap no wider than the jump
## (_leap), deep water is swum only where the walk may (_swims), and nothing that burns is stood on (_harms).

const Body := preload("res://src/shared/game/player/body.gd")
const WayProbe := preload("res://src/client/input/pilot/way_probe.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Items := preload("res://src/shared/content/items.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")

const CELL := WorldData.CELL
## The highest step up a way takes (jumped; a jump goes ~1.45 cells up) and the deepest drop, in cells.
const CLIMB := 1.2
const DROP := 3.0
## A step up higher than this is jumped (Body.STEP_UP: lower ones are walked up).
const STEP_UP := Body.STEP_UP
## Water deeper than this many cells at the feet is not walked into on the way up to a thing (walk_up) and to a marker
## (MarkerWalk).
const WADE := 1.0
## Where the bed is deeper a body swims: its feet are taken for this deep there, deeper than waded (Body.SWIM_DEPTH, a hair
## less, is where they are).
const SWUM := 1.05
## The steps from a column: to its sides first, then across its corners.
const STEPS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
## The farthest leap, in cells from the middle of a column to another's (a gap of two cells), what is left of the jump's
## own reach beyond it, and the deepest gap of two (a jump that fell short there would hurt, Vitals.FALL_SAFE).
const LEAP := 3.0
const LEAP_SPARE := 0.5
const LEAP_DEEP := 5.0
## A leap counts as so many cells more than its length: the way goes round what is gone round in a few steps.
const LEAP_COST := 2.0
## A cell waded and a cell swum count as so many dry ones (Body.WADE, SWIM, and swimming tires).
const WADE_COST := 1.5
const SWIM_COST := 4.0

var game
var _probe = null
## What the probe found in the columns looked at for this way (_stand), and how deep the water is there (_depth).
var _seen := {}
var _soaked := {}
## The leaps looked at for this way (_leap), and how far the body leaps now, cells (0: not at all, _leap_reach).
var _leapt_from := {}
var _reach_now := 0.0
## A careful walk (the locked button's round ore, WorkLock) steps down no deeper than it climbs back and stands till the way
## is known: straight on meanwhile it would drop off the steps of its pit.
var _careful := false


## The body asked where it would stand (`_probe`).
func _asked() -> Body:
	if _probe == null:
		_probe = WayProbe.new()
	_probe.world = game.world
	return _probe


## Whether there is room for the body on top of `cell`: no bush, no fence, no thing standing there.
func room_on(cell: Vector3i) -> bool:
	return not _asked().blocked((Vector3(cell) + Vector3(0.5, 1.0, 0.5)) * CELL)


## Where the body standing at `here` (world units, the feet) stands in column (`x`, `z`) a step away: the
## feet's height (world units), -INF when it cannot (a wall, a cliff, too deep a drop, no head room to jump).
func _stand(here: Vector3, x: int, z: int) -> float:
	var key := Vector3i(x, floori(here.y / CELL * 4.0), z)
	if _seen.has(key):
		var known: float = _seen[key]
		if known == -INF or known - here.y <= STEP_UP * CELL or not _probe.blocked(Vector3(here.x, known, here.z)):
			return known
		return -INF
	var top := _stand_new(here, x, z)
	_seen[key] = top
	if top != -INF and top - here.y > STEP_UP * CELL and _probe.blocked(Vector3(here.x, top, here.z)):
		return -INF
	return top


func _stand_new(here: Vector3, x: int, z: int) -> float:
	var at := Vector3((x + 0.5) * CELL, here.y, (z + 0.5) * CELL)
	var most := CLIMB
	if _swims() and _depth(here) >= Body.STAND_DEPTH:
		# A swimmer pulls itself out onto ground a cell over the water's (Body._move_flat).
		most = maxf(CLIMB, ceilf(_probe._water_surface(here / CELL)) + 1.0 - here.y / CELL)
	var top: float = _probe.ground_between(at, here.y - DROP * CELL, here.y + most * CELL)
	if top == -INF or _probe.blocked(Vector3(at.x, top, at.z)):
		top = _up_slope(here, at)
		if top == -INF or _probe.blocked(Vector3(at.x, top, at.z)):
			top = _doorway(here, x, z)
			if top == -INF and _swims():
				top = _afloat(at)
			return top
	elif _careful and here.y - top > CLIMB * CELL and _up_slope(Vector3(at.x, top, at.z), here) == -INF:
		return -INF
	if _harms(Vector3(at.x, top, at.z)):
		return -INF
	if _swims() and _depth(Vector3(at.x, top, at.z)) > SWUM:
		return _afloat(Vector3(at.x, top, at.z))
	return top


## The ground at `to`, a column from `from` (world units), up a slope of wild ground steeper than CLIMB, as the steps of a
## pit dug in it are: the body walks up it, STEP_UP at a time. -INF for none.
func _up_slope(from: Vector3, to: Vector3) -> float:
	var w = game.world
	var c := _column(to)
	var y := floori(from.y / CELL + 0.001) + 1
	if not [y, y + 1].any(func(up: int) -> bool: return Mat.can_slope(w.get_cell(c.x, up, c.z)) and w.slope_mask(c.x, up, c.z) != WorldData.FULL):
		return -INF
	var feet := from.y
	for part in [0.25, 0.5, 0.75, 1.0]:
		var q := from.lerp(to, part)
		feet = _probe.ground_between(Vector3(q.x, feet, q.z), feet - STEP_UP * CELL, feet + STEP_UP * CELL)
		if feet == -INF:
			break
	return feet


## The foot of a shut door in column (`x`, `z`) that opens by itself as the body walks into it (Placed.walk_open), a step
## up or down at most: the way goes through it as through an open one. -INF for none.
func _doorway(here: Vector3, x: int, z: int) -> float:
	var things = game.get("placed")
	if things == null:
		return -INF
	var y := floori(here.y / CELL + 0.001)
	for e: Dictionary in things.near(Vector2i(x, z), Vector2i(x, z)):
		if absi(e.cell.y - y) <= 1 and Placed.is_door(e) and not e.get("open", true) \
				and Placed.is_wall_door(Items.get_item(e.item)) and things.lets(game.character, e, "doors", true) \
				and things.cells_of(e).any(func(c: Vector3i) -> bool: return c.x == x and c.z == z):
			return e.cell.y * CELL
	return -INF


## Whether the body slips from `a` to `b` (world units, the feet), a step across a corner with something at a side of it:
## between two trunks, round and narrower than their columns, there is room, past the corner of a wall there is none.
func _slips(a: Vector3, b: Vector3) -> bool:
	if absf(b.y - a.y) > STEP_UP * CELL:
		return false
	for part in [0.25, 0.5, 0.75]:
		var q := a.lerp(b, part)
		if _probe.blocked(Vector3(q.x, maxf(a.y, b.y) + STEP_UP * CELL, q.z)):
			return false
	return true


## Forgets what was found for the last way.
func _forget() -> void:
	_seen = {}
	_soaked = {}
	_leapt_from = {}
	_asked().forget()
	_reach_now = _leap_reach()


## Whether a way swims where the bed is out of reach: else such water is no way at all.
func _swims() -> bool:
	return false


## How deep the water is over the feet at `at` (world units), cells.
func _depth(at: Vector3) -> float:
	var key := Vector3i(floori(at.x / CELL), floori(at.y / CELL * 4.0), floori(at.z / CELL))
	if not _soaked.has(key):
		_soaked[key] = _probe.depth_at(at)
	return _soaked[key]


## Whether the step from `a` to `b` (world units, the feet) goes from where one stands into water one swims in: a straight
## line does not take it, the search weighs it (_toil).
func _wades_in(a: Vector3, b: Vector3) -> bool:
	return _depth(b) > WADE and _depth(a) <= WADE


## How many dry cells one at `at` counts as.
func _toil(at: Vector3) -> float:
	var deep := _depth(at)
	return 1.0 if deep <= 0.3 else WADE_COST if deep < Body.STAND_DEPTH else SWIM_COST


## Whether what is at `at` (world units, the feet) hurts who stands there: lava and the like, a fire set down, a wood on
## fire (Character._touch_hot, _touch_fire, _touch_wildfire).
func _harms(at: Vector3) -> bool:
	var c := Vector3i(floori(at.x / CELL), floori(at.y / CELL - 0.01), floori(at.z / CELL))
	var m: int = game.world.get_cell(c.x, c.y, c.z)
	if m >= 0 and m < Mat.burns.size() and Mat.burns[m] > 0.0:
		return true
	var things = game.get("placed")
	if things != null and things.has_method("burning") and not things.burning(at).is_empty():
		return true
	var fire = game.character.get("wildfire")
	return fire != null and fire.burning.has(Vector2i(c.x, c.z))


## Whether the body cannot be left standing at `at` (world units): in water over its ankles, or where it is hurt.
func _in_danger(at: Vector3) -> bool:
	return _asked().depth_at(at) > Body.ANKLES or _harms(at)


## The body at `at` (world units) over water whose bed is out of reach: the height it swims at there (world units), -INF for
## no water there.
func _afloat(at: Vector3) -> float:
	for down in 3:
		var surface: float = _probe._water_surface(at / CELL - Vector3(0.0, down, 0.0))
		if surface > -INF:
			var top := (surface - SWUM) * CELL
			return -INF if _probe.blocked(Vector3(at.x, top, at.z)) else top
	return -INF


## The player's own body, null where the game has none (the tests' stand-ins).
func _own_body():
	return game.player.get("body")


## The pace the body flies at now, cells a second.
func _pace() -> float:
	var body = _own_body()
	return Body.SPEED * body.speed_scale * body.load_scale * body.weather_scale if body != null else 0.0


## How far the body leaps over a gap now (cells, from a column's middle to another's): not at all when it cannot jump
## (overloaded, out of breath), on skates, or where it must come back the same way.
func _leap_reach() -> float:
	var body = _own_body()
	if body == null or _careful or body.skate > 0.0 or game.character.has_method("can_jump") and not game.character.can_jump():
		return 0.0
	return minf(LEAP, _pace() * _air_time(Body.JUMP_SPEED, 0.0) - LEAP_SPARE)


## Seconds a body going up at `speed` (cells a second) is in the air till it comes down on what is `up` cells higher than
## the feet, 0 when it does not get so high.
static func _air_time(speed: float, up: float) -> float:
	var left := speed * speed - 2.0 * Body.GRAVITY * up
	return maxf(0.0, (speed + sqrt(left)) / Body.GRAVITY) if left >= 0.0 else 0.0


## Where the body standing at `here` (world units, the middle of a column) comes down leaping the way `step` over the column
## beside it, one it cannot stand in or would not get out of; INF when it does not leap there.
func _leap(here: Vector3, step: Vector2i) -> Vector3:
	if _reach_now < 2.0 * Vector2(step).length():
		return Vector3.INF
	var key := [_column(here), step]
	if not _leapt_from.has(key):
		_leapt_from[key] = _leap_new(here, step)
	return _leapt_from[key]


func _leap_new(here: Vector3, step: Vector2i) -> Vector3:
	var over := Vector3(here.x + step.x * CELL, here.y, here.z + step.y * CELL)
	# (A wall or a trunk, most of what is asked about: the jump's top is in it.)
	if _probe.blocked(over + Vector3(0.0, CLIMB * CELL, 0.0)) or _depth(here) > 0.3 or _probe.on_ice(here / CELL):
		return Vector3.INF
	var n := 2
	while n * Vector2(step).length() <= _reach_now + 0.01:
		var to := Vector3(here.x + step.x * n * CELL, here.y, here.z + step.y * n * CELL)
		var top: float = _probe.ground_between(to, here.y - CLIMB * CELL, here.y + CELL)
		if top > -INF and not _probe.blocked(Vector3(to.x, top, to.z)):
			to.y = top
			if _depth(to) <= 0.3 and not _harms(to) and _flies(here, to, n):
				return to
		n += 1
	return Vector3.INF


## Whether the body flies from `a` to `b` (world units), `n` columns on, with nothing in its way; not over what burns, nor
## over a deep gap wider than one column.
func _flies(a: Vector3, b: Vector3, n: int) -> bool:
	var time := _air_time(Body.JUMP_SPEED, (b.y - a.y) / CELL)
	if time <= 0.0 or _flat(a, b) / CELL > _pace() * time - LEAP_SPARE:
		return false
	for i in range(1, 8):
		var t := time * i / 8.0
		var q := a.lerp(b, i / 8.0)
		q.y = a.y + (Body.JUMP_SPEED * t - 0.5 * Body.GRAVITY * t * t) * CELL
		if _probe.blocked(q):
			return false
	for i in range(1, n):
		var q := a.lerp(b, float(i) / n)
		var bed: float = _probe.ground_between(q, a.y - LEAP_DEEP * CELL, a.y + CELL)
		if bed == -INF and n > 2 and _afloat(q) == -INF or bed > -INF and _harms(Vector3(q.x, bed, q.z)):
			return false
	return true


## The column point `at` (world units, the feet) stands in, as the search counts them.
static func _column(at: Vector3) -> Vector3i:
	return Vector3i(floori(at.x / CELL), floori(at.y / CELL + 0.001), floori(at.z / CELL))


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## The columns of the straight line from column `from` to point `to` (cells, x and z), one step at a time.
static func columns_to(from: Vector3i, to: Vector2) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var a := Vector2(from.x + 0.5, from.z + 0.5)
	var n := ceili(a.distance_to(to) * 2.0)
	var last := Vector2i(from.x, from.z)
	for i in range(1, n + 1):
		var q := a.lerp(to, float(i) / n)
		var c := Vector2i(floori(q.x), floori(q.y))
		if c != last:
			out.append(c)
			last = c
	return out


## A binary heap of [priority, column, the way walked to it] (the lowest priority first).
static func _push(heap: Array, item: Array) -> void:
	heap.append(item)
	var i := heap.size() - 1
	while i > 0:
		var up := (i - 1) >> 1
		if heap[up][0] <= heap[i][0]:
			break
		var t: Array = heap[up]
		heap[up] = heap[i]
		heap[i] = t
		i = up


static func _pop(heap: Array) -> Array:
	var first: Array = heap[0]
	var last: Array = heap.pop_back()
	if heap.is_empty():
		return first
	heap[0] = last
	var i := 0
	var n := heap.size()
	while true:
		var l := i * 2 + 1
		var r := l + 1
		var m := i
		if l < n and heap[l][0] < heap[m][0]:
			m = l
		if r < n and heap[r][0] < heap[m][0]:
			m = r
		if m == i:
			break
		var t: Array = heap[m]
		heap[m] = heap[i]
		heap[i] = t
		i = m
	return first
