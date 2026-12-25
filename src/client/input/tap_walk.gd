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
const Placed := preload("res://src/shared/game/placed.gd")
const Items := preload("res://src/shared/content/items.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Journal := preload("res://src/shared/log/journal.gd")

const CELL := WorldData.CELL
## The farthest goal, in cells from the player (the user's pick: anything on the screen; an upright phone shows
## some 45 cells from top to bottom).
const MOST := 48
## The way is looked for this many cells round the straight line's box, past MOST.
const ROOM := 6
## The same for a long way (to a chest far from the work, WorkLock), which may have to go round a hill or a pond, and the
## most columns looked at for it.
const WIDE := 24
const MOST_WIDE := 12000
## The most columns looked at for one way, and the time a frame spends on it, µs (the phone is ~10×
## slower: its search takes a few frames).
const MOST_NODES := 4000
const FRAME_USEC := 3000
## The highest step up a way takes (jumped; a jump goes ~1.45 cells up) and the deepest drop, in cells.
const CLIMB := 1.2
const DROP := 3.0
## A step up higher than this is jumped (Body.STEP_UP: lower ones are walked up).
const STEP_UP := Body.STEP_UP
## Water deeper than this many cells at the feet is not walked into on the way up to a thing (walk_up) and to a marker
## (MarkerWalk).
const WADE := 1.0
## The goal counts as near at this part of the reach (the body stops a little inside it).
const NEAR := 0.85
## A point of the way is passed this near, in cells (across the ground).
const PASS := 0.35
## The body stands at a point of the way this near, in cells: it walks no nearer.
const AT := 0.05
## Seconds without coming nearer by GAIN cells before the way is looked for again, and how often.
const STUCK_TIME := 1.5
const GAIN := 0.3
const TRIES := 2
## A point of the way left counts as more cells than there are to any point.
const POINT := 1000.0
## The straight distance left weighs this much more than the way walked (a greedier search: far fewer columns
## looked at, a way a little longer at times); of a long way (WIDE) this much.
const GREED := 2.0
const GREED_WIDE := 3.0
## How near the next point, a step up, the body jumps, cells; held up by what stands there from farther (a thick stump is
## wider than its column), once it moves slower than this, cells a second.
const HOP := 1.2
const HOP_HELD := 1.7
const HELD := 1.0
## The body slows down this near the way's last point, cells.
const EASE := 0.5
## The farthest point of a found way a straight line is tried to (_line_on).
const STRAIGHT := 10
## The steps from a column: to its sides first, then across its corners.
const STEPS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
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
## A walk up to what is not stood on (walk_up): what says that the feet at a world point are near enough to it, what is
## done at the place nearest it when there is no way that near, and whether it keeps out of deep water (not when it began in
## it). `_top`: the cursor goes round the top of the cell alone.
var _nearby := Callable()
var _as_near := Callable()
var _dry := false
var _top := false
## A careful walk (the locked button's round ore, WorkLock) steps down no deeper than it climbs back and stands till the way
## is known: straight on meanwhile it would drop off the steps of its pit.
var _careful := false
## The way may go far round (WIDE).
var _wide := false
## The way found last, from column to column (world points of the feet), to be walked again or back (start's `along`).
var trod: Array[Vector3] = []
## A way to the goal known already, and where in it each of its columns is: the search ends where it comes to it.
var _along: Array[Vector3] = []
var _along_at := {}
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
func worth(at: Vector3, reach := 0.0) -> bool:
	if not on() or game.world == null or game.view.first_person or game.character.vessel != 0 \
			or game.character.riding != "":
		return false
	var from: Vector3 = game.player.position + Vector3(0.0, 0.5, 0.0)
	var d := from.distance_to(at)
	return d > reach and d <= MOST * CELL


## Walks to `at` (world units) until within `reach` (world units), the cursor on `cell`, then calls `then` (may be none);
## `quiet`, a way not found says nothing; `careful` and `wide`, see _careful and _wide; `along`, a way there known already (trod).
func start(at: Vector3, reach: float, cell: Vector3i, then: Callable, quiet := false, careful := false, wide := false,
		along: Array[Vector3] = []) -> void:
	stop()
	trod = []
	_quiet = quiet
	_careful = careful
	_wide = wide
	_along = along
	for i in along.size():
		_along_at[_column(along[i])] = i
	goal = at
	_reach = reach * NEAR
	_cell = cell
	_then = then
	_tries = 0
	_find()


## Walks up to `at` (world units), a thing the body does not stand on (a wall, the water, a lake's bed), the cursor on `cell`
## (round its top alone with `top`): until `near` says of the feet's place (a world point) that it is near enough, then
## calls `then`. With no way that near it goes as near as it can and calls `as_near` there.
func walk_up(at: Vector3, cell: Vector3i, near: Callable, then: Callable, as_near: Callable, top := false) -> void:
	stop()
	_quiet = false
	goal = at
	_cell = cell
	_top = top
	_then = then
	_nearby = near
	_as_near = as_near
	_tries = 0
	_dry = _asked().depth_at(game.player.position) <= WADE
	_find()


## The body asked where it would stand (`_probe`).
func _asked() -> Body:
	if _probe == null:
		_probe = Body.new()
	_probe.world = game.world
	return _probe


## Whether there is room for the body on top of `cell`: no bush, no fence, no thing standing there.
func room_on(cell: Vector3i) -> bool:
	return not _asked().blocked((Vector3(cell) + Vector3(0.5, 1.0, 0.5)) * CELL)


## Stops walking, the goal forgotten.
func stop() -> void:
	if walking():
		game.cursor.show_cells([], true)
	goal = Vector3.INF
	_then = Callable()
	_nearby = Callable()
	_as_near = Callable()
	_dry = false
	_top = false
	_careful = false
	_wide = false
	_along = []
	_along_at = {}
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
	if _near(p) or _at_end(p):
		var then := _then
		_reached()
		if then.is_valid():
			then.call()
		return Vector2.ZERO
	if frame_goal:
		game.cursor.show_cells([_cell], true, _top)
	if not _search.is_empty():
		_run_search()
		if not goal.is_finite():
			# (No way there, and the walk is over.)
			return Vector2.ZERO
	if not _search.is_empty() or _way.is_empty():
		# Straight on while the way is looked for (a phone takes a few frames; a long way far longer), as far as the line to the
		# goal is known to be open (_walk_line): not off a ledge, nor into deep water. It stands while the way on from its place
		# is looked at.
		if not frame_goal or _careful or _wide or _search.has("join"):
			return Vector2.ZERO
		var to: Vector3 = _search.get("open", p)
		var ahead := Vector2(to.x - p.x, to.z - p.z)
		return ahead.normalized() if ahead.length() > PASS * CELL else Vector2.ZERO
	_straighten()
	_held = _flat(p, _last) < HELD * CELL * delta
	_last = p
	while _next < _way.size() - 1 and _flat(_way[_next], p) < PASS * CELL:
		_next += 1
	# Stuck (a beast in the way, a door shut): the way is looked for again, a few times. (Told by the points of the way
	# left and how far the next one is: round a house or a hill the body walks away from the goal for a while.)
	var left := (_way.size() - _next) * POINT + _flat(_way[_next], p) / CELL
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
	var to := _way[_next]
	var d := Vector2(to.x - p.x, to.z - p.z)
	if d.length() < AT * CELL:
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
	if _nearby.is_valid():
		return _nearby.call(p)
	return (p + Vector3(0.0, 0.5, 0.0)).distance_to(goal) <= _reach


## Whether a walk up to a thing (walk_up) is at the end of its way: the search took the middle of that column for near, and
## the body stops a hair short of it.
func _at_end(p: Vector3) -> bool:
	return _nearby.is_valid() and _search.is_empty() and not _way.is_empty() and _flat(_way[-1], p) <= 2.0 * AT * CELL


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## How many cells round the straight line's box the way is looked for.
func _room() -> int:
	return WIDE if _wide else ROOM


## No way was found (the search's columns, `_search`, still there while it ends): a walk up to a thing goes on to the
## column found nearest it.
func _fail() -> void:
	if _as_near.is_valid():
		var then := _as_near
		var s := _search
		if s.has("nearest") and s.nearest != s.start:
			var c: Vector3i = s.nearest
			goal = Vector3((c.x + 0.5) * CELL, s.feet[c] + 0.5, (c.z + 0.5) * CELL)
			_reach = PASS * CELL
			_then = then
			_nearby = Callable()
			_as_near = Callable()
			_found(c)
			return
		stop()
		then.call()
		return
	stop()
	if not _quiet:
		game.hud.toast("[cant_get_there]")


## Starts looking for the way from the player's feet to a column within reach of the goal.
func _find() -> void:
	_asked()
	var p: Vector3 = game.player.position
	var start := _column(p)
	var g := Vector2(goal.x / CELL, goal.z / CELL)
	var room := _room()
	var lo := Vector2i(mini(start.x, floori(g.x)), mini(start.z, floori(g.y))) - Vector2i(room, room)
	var hi := Vector2i(maxi(start.x, floori(g.x)), maxi(start.z, floori(g.y))) + Vector2i(room, room)
	_search = {"heap": [[0.0, start, 0.0]], "cost": {start: 0.0}, "from": {}, "feet": {start: p.y}, "lo": lo, "hi": hi,
		"nodes": 0, "start": start, "line": columns_to(start, g), "on_line": 0, "line_feet": p.y,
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
		if top[2] > s.cost[c]:
			# (Come to by a shorter way since, and looked at then.)
			continue
		var feet: float = s.feet[c]
		var here := Vector3((c.x + 0.5) * CELL, feet, (c.z + 0.5) * CELL)
		if _near(here) or _along_at.has(c):
			_found(c)
			_first_line(until)
			return
		var left := _flat(here, goal)
		if left < s.nearest_left:
			s.nearest_left = left
			s.nearest = c
		s.nodes += 1
		if s.nodes > (MOST_WIDE if _wide else MOST_NODES):
			break
		var open := {}
		for step in STEPS:
			var nx := c.x + step.x
			var nz := c.z + step.y
			if nx < s.lo.x or nz < s.lo.y or nx > s.hi.x or nz > s.hi.y:
				continue
			var top_y := _stand(here, nx, nz)
			if top_y == -INF:
				continue
			var to := Vector3((nx + 0.5) * CELL, top_y, (nz + 0.5) * CELL)
			var across := step.x != 0 and step.y != 0
			if not across:
				open[step] = top_y
			else:
				# Past what is at the sides of the corner, unless it stands over both its ends (the body, wider than the
				# corner, is on it then) and leaves no room between (_slips, asked last: it is the dear part).
				var over := maxf(feet, top_y) + STEP_UP * CELL
				if maxf(open.get(Vector2i(step.x, 0), INF), open.get(Vector2i(0, step.y), INF)) > over and not _slips(here, to):
					continue
			var n := Vector3i(nx, floori(top_y / CELL + 0.001), nz)
			var cost: float = s.cost[c] + (1.414 if across else 1.0) + (0.5 if top_y - feet > STEP_UP * CELL else 0.0)
			if cost < s.cost.get(n, INF):
				s.cost[n] = cost
				s.feet[n] = top_y
				s["from"][n] = c
				_push(heap, [cost + to.distance_to(goal) / CELL * (GREED_WIDE if _wide else GREED), n, cost])
	Journal.debug("input", "tap walk: no way, %d columns" % s.nodes)
	_fail()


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
			trod = [Vector3((s.start.x + 0.5) * CELL, s.feet[s.start], (s.start.z + 0.5) * CELL)]
			trod.append_array(_way)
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
		s["open"] = Vector3((c.x + 0.5) * CELL, top, (c.y + 0.5) * CELL)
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
	var top: float = _probe.ground_between(at, here.y - DROP * CELL, here.y + CLIMB * CELL)
	if top == -INF or _probe.blocked(Vector3(at.x, top, at.z)):
		top = _up_slope(here, at)
		if top == -INF or _probe.blocked(Vector3(at.x, top, at.z)):
			return _doorway(here, x, z)
	elif _careful and here.y - top > CLIMB * CELL and _up_slope(Vector3(at.x, top, at.z), here) == -INF:
		return -INF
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


## The column point `at` (world units, the feet) stands in, as the search counts them.
static func _column(at: Vector3) -> Vector3i:
	return Vector3i(floori(at.x / CELL), floori(at.y / CELL + 0.001), floori(at.z / CELL))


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
	if not _near(_way[-1]):
		# On along the way known already.
		_way.append_array(_along.slice(_along_at[_column(_way[-1])] + 1))
	trod = _way.duplicate()
	s["found"] = true


## Looks for the first straight line of the way found, till `until`, and then whether the body, which walked on toward the
## goal meanwhile, goes straight to the end of that line from where it is now (`join`). With something between it goes back by
## the column it stood in first, as it came: set out from the point of the way nearest it, it pushed at a fence whose other
## side the way led to. The lines past the first one are looked for as it walks (_straighten).
func _first_line(until: int) -> void:
	var s := _search
	if not s.has("join"):
		if not _line_on(until):
			return
		if _way.size() < 2:
			_set_out()
			return
		s["join"] = _line_from(game.player.position, _way[1])
	var open := _open_line(s.join, until)
	if open == LATER:
		return
	if open == OPEN:
		_way.pop_front()
		_straight -= 1
	_search = {}
	_next = 0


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


## Begins to try the straight line from the point `_straight` of the way to the point `ahead`.
func _try_line(ahead: int) -> void:
	_tried = _line_from(_way[_straight], _way[ahead])
	_tried["ahead"] = ahead


## The straight line from the feet's place `a` to `b` (world units), to be tried (_open_line): the columns it crosses, how
## many of them are walked and where the feet are then, the feet's height over each, and the next of the places along it
## the body's width is checked at.
func _line_from(a: Vector3, b: Vector3) -> Dictionary:
	var from := Vector3i(floori(a.x / CELL), 0, floori(a.z / CELL))
	return {"a": a, "b": b, "columns": columns_to(from, Vector2(b.x / CELL, b.z / CELL)), "walked": 0,
		"feet": a, "tops": {Vector2i(from.x, from.z): a.y}, "place": 1}


## Whether the body walks line `l` (_line_from), looked at from where it stopped last till `until` (a step at least): every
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


## The way, one straight line, is walked from its point nearest the body (it walked on along it while it was looked for).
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
