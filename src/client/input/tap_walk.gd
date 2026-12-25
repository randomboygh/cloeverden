extends RefCounted
## Walking to what was tapped (backlog 2м item 7, decision 223): a tap on a tree, a bush, a thing on the
## ground or set down, or a cell the hand works, beyond the hands' reach, makes the body walk there by
## itself and do what the tap does once it is near (Controls.tap). The way is found over the columns
## round the player (A*, a probe body asked where it stands: a step of up to a cell up is jumped, a drop
## of up to DROP cells walked off), a few hundred columns a frame; while walking the cursor frames the
## goal. The stick, the walking keys, a jump or another tap stop it; the setting «Дойти по касанию»
## (`tap_walk`, on by default) turns it off. The client's own: the body walks as the stick would walk
## it (Main sets its move_input from Controls.read_move). `game` is the Main node.

const Body := preload("res://src/shared/game/body.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Journal := preload("res://src/shared/log/journal.gd")

const CELL := WorldData.CELL
## The farthest goal, in cells from the player (the user's pick: anything on the screen; an upright phone shows
## some 45 cells from top to bottom).
const MOST := 48
## The way is looked for this many cells round the straight line's box, past MOST.
const ROOM := 6
## The most columns looked at for one way, and the time a frame spends on it, µs (the phone is ~10×
## slower: its search takes a few frames).
const MOST_NODES := 4000
const FRAME_USEC := 3000
## The highest step up a way takes (jumped; a jump goes ~1.45 cells up) and the deepest drop, in cells.
const CLIMB := 1.2
const DROP := 3.0
## A step up higher than this is jumped (Body.STEP_UP: lower ones are walked up).
const STEP_UP := Body.STEP_UP
## The goal counts as near at this part of the reach (the body stops a little inside it).
const NEAR := 0.85
## A point of the way is passed this near, in cells (across the ground).
const PASS := 0.35
## Seconds without coming nearer by GAIN cells before the way is looked for again, and how often.
const STUCK_TIME := 1.5
const GAIN := 0.3
const TRIES := 2
## The straight distance left weighs this much more than the way walked (a greedier search: far fewer columns
## looked at, a way a little longer at times).
const GREED := 1.5
## How near the next point, a step up, the body jumps, cells; held up by what stands there from farther (a thick stump is
## wider than its column), once it moves slower than this, cells a second.
const HOP := 1.2
const HOP_HELD := 1.7
const HELD := 1.0
## The body slows down this near the way's last point, cells.
const EASE := 0.5
## The farthest point of a found way a straight line is tried to (_line_on).
const STRAIGHT := 10
## What a line tried comes to (_open_line): something is in the way, the body walks it, or the frame's time is up.
enum { SHUT, OPEN, LATER }

var game
## The goal: where it is (world units), how near it must be (world units), the cell the cursor frames, and
## what is done there.
var goal := Vector3.INF
var _reach := 0.0
var _cell := Vector3i.ZERO
var _then := Callable()
## The way, world points of the feet over the middles of columns, and the one walked to now.
var _way: Array[Vector3] = []
var _next := 0
## Up to which point the way goes by straight lines (past it, from column to column), and the line tried from there now
## ({} for none, _try_line).
var _straight := 0
var _tried := {}
## What the probe found in the columns looked at for this way (_stand).
var _seen := {}
## The search going on ({} for none): the open heap, costs, where each column came from, its feet; `found`, the way is
## there and its first straight line is looked for.
var _search := {}
var _probe = null
var _best := INF
var _since := 0.0
var _tries := 0
## Whether a way not found ends the walk without a word (a finger followed, Controls.follow: it looks again soon).
var _quiet := false
## A careful walk (the locked button's round ore, WorkLock) steps down no deeper than it climbs back and stands till the way
## is known: straight on meanwhile it would drop off the steps of its pit.
var _careful := false
## The cursor frames the goal's cell while walking, and the body walks straight at it while the way is looked
## for (a walk to a marker far off, MarkerWalk, does neither: it waits for the way, which keeps out of deep water).
var frame_goal := true
## Where the body was a frame ago, and whether something holds it up: it walks and hardly moves.
var _last := Vector3.INF
var _held := false


func _init(g) -> void:
	game = g


## Whether the setting is on.
func on() -> bool:
	return game.settings == null or bool(game.settings.value("tap_walk", true))


func walking() -> bool:
	return goal.is_finite()


## Whether `at` (world units) is beyond `reach` (world units) of the player but no farther than MOST cells:
## worth walking to. False when the setting is off or the body cannot walk now (a vessel, a horse, the
## first-person view).
func worth(at: Vector3, reach: float) -> bool:
	if not on() or game.world == null or game.view.first_person or game.character.vessel != 0 \
			or game.character.riding != "":
		return false
	var from: Vector3 = game.player.position + Vector3(0.0, 0.5, 0.0)
	var d := from.distance_to(at)
	return d > reach and d <= MOST * CELL


## Walks to `at` (world units) until within `reach` (world units), the cursor on `cell`, then calls `then`; `quiet`,
## a way not found says nothing; `careful`, see _careful.
func start(at: Vector3, reach: float, cell: Vector3i, then: Callable, quiet := false, careful := false) -> void:
	stop()
	_quiet = quiet
	_careful = careful
	goal = at
	_reach = reach * NEAR
	_cell = cell
	_then = then
	_tries = 0
	_find()


## Stops walking, the goal forgotten.
func stop() -> void:
	if walking():
		game.cursor.show_cells([], true)
	goal = Vector3.INF
	_then = Callable()
	_careful = false
	_way.clear()
	_search = {}
	_seen = {}


## The way the body walks this frame (x, z across the ground, length 1), ZERO when not walking; reached,
## the goal's deed is done. Called once a frame by Controls.read_move.
func move(delta: float) -> Vector2:
	if not walking():
		return Vector2.ZERO
	if game.character.is_dead():
		stop()
		return Vector2.ZERO
	var p: Vector3 = game.player.position
	if _near(p):
		var then := _then
		_reached()
		then.call()
		return Vector2.ZERO
	if frame_goal:
		game.cursor.show_cells([_cell], true)
	if not _search.is_empty():
		_run_search()
	if not _search.is_empty() or _way.is_empty():
		# Straight on while the way is looked for (a phone takes a few frames).
		if not frame_goal or _careful:
			return Vector2.ZERO
		var ahead := Vector2(goal.x - p.x, goal.z - p.z)
		return ahead.normalized() if ahead.length() > 0.05 * CELL else Vector2.ZERO
	_straighten()
	_held = _flat(p, _last) < HELD * CELL * delta
	_last = p
	# Stuck (a beast in the way, a door shut): the way is looked for again, a few times.
	var left := Vector2(goal.x - p.x, goal.z - p.z).length() / CELL
	_since += delta
	if left < _best - GAIN:
		_best = left
		_since = 0.0
	elif _since > STUCK_TIME:
		if _tries >= TRIES:
			_fail()
			return Vector2.ZERO
		_tries += 1
		_find()
		return Vector2.ZERO
	while _next < _way.size() - 1 and _flat(_way[_next], p) < PASS * CELL:
		_next += 1
	var to := _way[_next]
	var d := Vector2(to.x - p.x, to.z - p.z)
	if d.length() < 0.05 * CELL:
		return Vector2.ZERO
	# The last point is come to slower and slower: a whole frame's step on a phone goes past it and back again, and at the
	# brink of a pit the body never fell in.
	return d.normalized() * (clampf(d.length() / (EASE * CELL), 0.2, 1.0) if _next == _way.size() - 1 else 1.0)


## Whether the way is still being looked for.
func looking() -> bool:
	return not _search.is_empty()


## Whether the body jumps this frame: the next point of the way stands a step higher than the feet, near.
func jump() -> bool:
	if not walking() or _way.is_empty() or not _search.is_empty():
		return false
	var p: Vector3 = game.player.position
	var to := _way[_next]
	return to.y - p.y > STEP_UP * CELL and _flat(to, p) < (HOP_HELD if _held else HOP) * CELL


## The goal is reached, before its deed is done: the walk ends.
func _reached() -> void:
	stop()


func _near(p: Vector3) -> bool:
	return (p + Vector3(0.0, 0.5, 0.0)).distance_to(goal) <= _reach


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## How many cells round the straight line's box the way is looked for.
func _room() -> int:
	return ROOM


## No way was found (the search's columns, `_search`, still there while it ends).
func _fail() -> void:
	stop()
	if not _quiet:
		game.hud.toast("[cant_get_there]")


## Starts looking for the way from the player's feet to a column within reach of the goal.
func _find() -> void:
	if _probe == null:
		_probe = Body.new()
	_probe.world = game.world
	var p: Vector3 = game.player.position
	var start := Vector3i(floori(p.x / CELL), floori(p.y / CELL + 0.001), floori(p.z / CELL))
	var g := Vector2(goal.x / CELL, goal.z / CELL)
	var room := _room()
	var lo := Vector2i(mini(start.x, floori(g.x)), mini(start.z, floori(g.y))) - Vector2i(room, room)
	var hi := Vector2i(maxi(start.x, floori(g.x)), maxi(start.z, floori(g.y))) + Vector2i(room, room)
	_search = {"heap": [[0.0, start]], "cost": {start: 0.0}, "from": {}, "feet": {start: p.y}, "lo": lo, "hi": hi,
		"nodes": 0, "start": start, "line": _line(start, g), "on_line": 0, "line_feet": p.y,
		"nearest": start, "nearest_left": _flat(p, goal)}
	_way.clear()
	_next = 0
	_straight = 0
	_tried = {}
	_seen = {}
	_best = INF
	_since = 0.0
	_run_search()


## Goes on with the search for FRAME_USEC: a way found is walked, none found fails.
func _run_search() -> void:
	var s := _search
	var until := Time.get_ticks_usec() + FRAME_USEC
	if s.has("found"):
		_first_line(until)
		return
	if s.has("line") and _walk_line(s, until):
		return
	var heap: Array = s.heap
	while not heap.is_empty():
		if Time.get_ticks_usec() > until:
			return
		var top: Array = _pop(heap)
		var c: Vector3i = top[1]
		var feet: float = s.feet[c]
		var here := Vector3((c.x + 0.5) * CELL, feet, (c.z + 0.5) * CELL)
		if _near(here):
			_found(c)
			_first_line(until)
			return
		var left := _flat(here, goal)
		if left < s.nearest_left:
			s.nearest_left = left
			s.nearest = c
		s.nodes += 1
		if s.nodes > MOST_NODES:
			break
		var open := {}
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				if dx == 0 and dz == 0:
					continue
				if dx != 0 and dz != 0 and not (open.has(Vector2i(dx, 0)) and open.has(Vector2i(0, dz))):
					continue
				var nx := c.x + dx
				var nz := c.z + dz
				if nx < s.lo.x or nz < s.lo.y or nx > s.hi.x or nz > s.hi.y:
					continue
				var top_y := _stand(here, nx, nz)
				if top_y == -INF:
					continue
				if dx == 0 or dz == 0:
					open[Vector2i(dx, dz)] = true
				var n := Vector3i(nx, floori(top_y / CELL + 0.001), nz)
				var cost: float = s.cost[c] + (1.0 if dx == 0 or dz == 0 else 1.414) \
					+ (0.5 if top_y - feet > STEP_UP * CELL else 0.0)
				if cost < s.cost.get(n, INF):
					s.cost[n] = cost
					s.feet[n] = top_y
					s["from"][n] = c
					var to := Vector3((nx + 0.5) * CELL, top_y, (nz + 0.5) * CELL)
					_push(heap, [cost + to.distance_to(goal) / CELL * GREED, n])
	Journal.debug("input", "tap walk: no way, %d columns" % s.nodes)
	_fail()


## The columns of the straight line from column `from` to point `to` (cells, x and z), one step at a time.
static func _line(from: Vector3i, to: Vector2) -> Array[Vector2i]:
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


## The search's first try, for FRAME_USEC: the straight line to the goal, column by column. True while it goes on
## or when it is the way (walked); false once it is stopped (the search over the columns goes on).
func _walk_line(s: Dictionary, until: int) -> bool:
	var line: Array[Vector2i] = s.line
	var at := Vector3i(s.start.x, 0, s.start.z)
	if s.on_line > 0:
		var c: Vector2i = line[s.on_line - 1]
		at = Vector3i(c.x, 0, c.y)
	while true:
		var feet: float = s.line_feet
		var here := Vector3((at.x + 0.5) * CELL, feet, (at.z + 0.5) * CELL)
		if _near(here):
			for i in s.on_line:
				_way.append(Vector3((line[i].x + 0.5) * CELL, s.line_feet_at[i], (line[i].y + 0.5) * CELL))
			_straight = maxi(0, _way.size() - 1)
			_set_out()
			return true
		if s.on_line >= line.size() or Time.get_ticks_usec() > until:
			if s.on_line >= line.size():
				s.erase("line")
				return false
			return true
		var c: Vector2i = line[s.on_line]
		# A step across a corner needs both sides open, as the search's.
		if c.x != at.x and c.y != at.z and (_stand(here, c.x, at.z) == -INF or _stand(here, at.x, c.y) == -INF):
			s.erase("line")
			return false
		var top := _stand(here, c.x, c.y)
		if top == -INF:
			s.erase("line")
			return false
		if not s.has("line_feet_at"):
			s["line_feet_at"] = []
		s.line_feet_at.append(top)
		s.line_feet = top
		s.on_line += 1
		at = Vector3i(c.x, 0, c.y)
	return false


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
	var top: float = _probe.ground_between(at, here.y - (CLIMB if _careful else DROP) * CELL, here.y + CLIMB * CELL)
	if top == -INF or _probe.blocked(Vector3(at.x, top, at.z)):
		return -INF
	return top


## The way to column `c` is there, from column to column, the one the body stood in first: walked once its first
## straight line is known (_first_line).
func _found(c: Vector3i) -> void:
	var s := _search
	_way.clear()
	while true:
		_way.append(Vector3((c.x + 0.5) * CELL, s.feet[c], (c.z + 0.5) * CELL))
		if not s["from"].has(c):
			break
		c = s["from"][c]
	_way.reverse()
	s["found"] = true


## Looks for the first straight line of the way found, till `until`; the body then sets out along it, and the lines past
## it are looked for as it walks (_straighten).
func _first_line(until: int) -> void:
	if not _line_on(until):
		return
	# The first point is the column the body stood in.
	if _way.size() > 1:
		_way.pop_front()
		_straight -= 1
	_set_out()


## Goes on for FRAME_USEC with leaving out of the way the points straight lines can skip: the body walks across, on a
## slant too (the user's ask 2026-12-20), not in steps from column to column. The whole way in one frame stopped a phone
## for 0.1 s (2026-12-23).
func _straighten() -> void:
	if _next > _straight:
		# The body came to the end of the last line before the next one was known: on from the column it goes to.
		_straight = _next
		_tried = {}
	var until := Time.get_ticks_usec() + FRAME_USEC
	while _straight < _way.size() - 1 and _line_on(until) and Time.get_ticks_usec() < until:
		pass


## Looks for the next straight line of the way, till `until`: from the point `_straight` to the farthest one of the
## STRAIGHT after it that the body walks straight to; the points between are left out. True once it is there.
func _line_on(until: int) -> bool:
	if _straight >= _way.size() - 1:
		return true
	if _tried.is_empty():
		_try_line(mini(_way.size() - 1, _straight + STRAIGHT))
	while _tried.ahead > _straight + 1:
		var open := _open_line(_tried, until)
		if open == LATER:
			return false
		if open == OPEN:
			break
		_try_line(_tried.ahead - 1)
	_straight += 1
	for i in _tried.ahead - _straight:
		_way.remove_at(_straight)
	_tried = {}
	return true


## Begins to try the straight line from the point `_straight` of the way to the point `ahead`: the columns it crosses, how
## many of them are walked and where the feet are then, the feet's height over each, and the next of the places along it
## the body's width is checked at.
func _try_line(ahead: int) -> void:
	var a := _way[_straight]
	var b := _way[ahead]
	var from := Vector3i(floori(a.x / CELL), 0, floori(a.z / CELL))
	_tried = {"ahead": ahead, "a": a, "b": b, "columns": _line(from, Vector2(b.x / CELL, b.z / CELL)), "walked": 0,
		"feet": a, "tops": {Vector2i(from.x, from.z): a.y}, "place": 1}


## Whether the body walks line `l` (_try_line), looked at from where it stopped last till `until` (a step at least): every
## column the line crosses stood on, both sides of a corner open, the feet coming to its end's height; and, the body being
## wider than the line, its sides catching no corner along it (a step's height over the ground).
func _open_line(l: Dictionary, until: int) -> int:
	while l.walked < l.columns.size():
		var c: Vector2i = l.columns[l.walked]
		var here: Vector3 = l.feet
		var at := Vector2i(floori(here.x / CELL), floori(here.z / CELL))
		if c.x != at.x and c.y != at.y and (_stand(here, c.x, at.y) == -INF or _stand(here, at.x, c.y) == -INF):
			return SHUT
		var top := _stand(here, c.x, c.y)
		# (A step up ends its line: the body jumps as it comes to the next point, `jump`, and would stand before a stump in
		# the middle of one.)
		if top == -INF or top - here.y > STEP_UP * CELL and l.walked < l.columns.size() - 1:
			return SHUT
		l.feet = Vector3((c.x + 0.5) * CELL, top, (c.y + 0.5) * CELL)
		l.tops[c] = top
		l.walked += 1
		if Time.get_ticks_usec() > until:
			return LATER
	var a: Vector3 = l.a
	var b: Vector3 = l.b
	if absf(l.feet.y - b.y) >= 0.3 * CELL:
		return SHUT
	var n := ceili(Vector2(b.x - a.x, b.z - a.z).length() / CELL * 4.0)
	while l.place < n:
		var q := a.lerp(b, float(l.place) / n)
		var col := Vector2i(floori(q.x / CELL), floori(q.z / CELL))
		if _probe.blocked(Vector3(q.x, float(l.tops.get(col, q.y)) + STEP_UP * CELL, q.z)):
			return SHUT
		l.place += 1
		if Time.get_ticks_usec() > until:
			return LATER
	return OPEN


## The way is walked from its point nearest the body (it walked on straight while the way was looked for).
func _set_out() -> void:
	_search = {}
	_next = 0
	var p: Vector3 = game.player.position
	var best := INF
	for i in _way.size():
		# (Up and down counts too: a way winding up out of a pit goes over the body's head.)
		var d := _way[i].distance_to(p)
		if d < best:
			best = d
			_next = i
	if _way.is_empty():
		_way = [goal]


## A binary heap of [priority, column] (the lowest first).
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
