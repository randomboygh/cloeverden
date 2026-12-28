extends "res://src/client/input/pilot/way_finder.gd"
## Walking to what was tapped (backlog 2м item 7, decision 223): a tap on a tree, a bush, a thing on the
## ground or set down, or a cell the hand works, beyond the hands' reach, makes the body walk there by
## itself and do what the tap does once it is near (Controls.tap). The way is found over the columns
## round the player (A*, WayFinder tells where the body gets from one: steps, drops, leaps over what is in the way),
## a few hundred columns a frame, farther round where none is near (_widen); the points straight lines skip are left
## out, so the body walks at any slant, and while it walks it cuts what corners it can (_cut). With no way there it is not
## left in the water or where it is hurt (_give_up). While walking the cursor frames the goal. The stick, the walking keys, a jump or another tap stop it; the setting «Дойти по касанию»
## (`tap_walk`, on by default) turns it off. The client's own: the body walks as the stick would walk
## it (Main sets its move_input from Controls.read_move). `game` is the Main node.

const Journal := preload("res://src/shared/log/journal.gd")

## The farthest goal, in cells from the player (the user's pick: anything on the screen; an upright phone shows
## some 45 cells from top to bottom).
const MOST := 48
## The way is looked for this many cells round the straight line's box, past MOST.
const ROOM := 6
## The same for a long way (to a chest far from the work, WorkLock), which may have to go round a hill or a pond, and the
## most columns looked at for it.
const WIDE := 24
const MOST_WIDE := 12000
## The most columns looked at for one way.
const MOST_NODES := 4000
## Where no way is found in that, the search goes on (_widen): how many cells round, and the most columns looked at in all.
const WIDER := [[24, 12000], [56, 30000]]
## A body in the water or where it is hurt does not stand there longer than this for the way to be found (_out_first).
const OUT_FIRST_MS := 1200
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
## The first straight line tried from a point of a found way goes to the one so many after it, each next one twice as far
## up to STRAIGHT (_line_on).
const FIRST_LINE := 4
const STRAIGHT := 48
## Seconds between the tries to cut the corner the body walks to (_cut).
const CUT_EVERY := 0.1
## What a line tried comes to (_open_line): something is in the way, the body walks it, or the frame's time is up.
enum { SHUT, OPEN, LATER }

## The time a frame spends on the search, µs (the phone is ~10× slower: its search takes a few frames). A test sets its own.
var frame_usec := 3000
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
## The line tried from the body to the point after the next ({} for none), and the seconds till the next try (_cut).
var _short := {}
var _short_wait := 0.0
## The points of the way leapt to (WayFinder._leap), and whether the body is in the air to the next one.
var _leaps := {}
var _flying := false
## How many times the search under way was given more room (_widen).
var _wider := 0
## The search under way goes on from the way's end while the body still walks the way (MarkerWalk: the next leg).
var _ahead := false
## The body is on its way out of danger, there being no way to the goal (_to_safety).
var _refuge := false
## When the search from the body's place began (Time.get_ticks_msec).
var _looks_from := 0
## The search going on ({} for none): the open heap, costs, where each column came from, its feet; `found`, the way is
## there and its first straight line is looked for.
var _search := {}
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
	_ahead = false
	_refuge = false
	_forget_way()
	_seen = {}
	_soaked = {}
	_leapt_from = {}


## Forgets what goes with the points of the way.
func _forget_way() -> void:
	_next = 0
	_straight = 0
	_tried = {}
	_short = {}
	_short_wait = 0.0
	_leaps = {}
	_flying = false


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
		if not _refuge and not _ahead and Time.get_ticks_msec() - _looks_from > OUT_FIRST_MS and _in_danger(p):
			_out_first()
		else:
			_run_search()
	if not walking():
		return Vector2.ZERO
	if not _search.is_empty() and not _ahead or _way.is_empty():
		# Straight on while the way is looked for (a phone takes a few frames; a long way far longer), as far as the line to the
		# goal is known to be open (_walk_line): not off a ledge, nor into deep water. It stands while the way on from its place
		# is looked at.
		if not frame_goal or _careful or _wide or _search.has("join"):
			return Vector2.ZERO
		var to: Vector3 = _search.get("open", p)
		var ahead := Vector2(to.x - p.x, to.z - p.z)
		return ahead.normalized() if ahead.length() > PASS * CELL else Vector2.ZERO
	_held = _flat(p, _last) < HELD * CELL * delta
	_last = p
	while _next < _way.size() - 1 and _flat(_way[_next], p) < PASS * CELL and not _leaps.has(_way[_next]):
		_next += 1
	# (After the point come to is passed, so that the body never heads for a frame to the next column of a line known.)
	if not _ahead or _next >= _straight:
		_straighten()
	if _leaps.has(_way[_next]):
		var flown: Variant = _fly(p)
		if flown != null:
			return flown
	elif not _ahead:
		_cut(p, delta)
	# Stuck (a beast in the way, a door shut): the way is looked for again, a few times. (Told by the points of the way
	# left and how far the next one is: round a house or a hill the body walks away from the goal for a while.)
	var left := (_way.size() - _next) * POINT + _flat(_way[_next], p) / CELL
	_since += delta
	if _ahead and _next == _way.size() - 1:
		# (At the end of the way, the rest of it not known yet.)
		_since = 0.0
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
	if not walking() or _way.is_empty() or not _search.is_empty() and not _ahead:
		return false
	var p: Vector3 = game.player.position
	var to := _way[_next]
	if _leaps.has(to):
		return not _flying
	return to.y - p.y > STEP_UP * CELL and _flat(to, p) < (HOP_HELD if _held else HOP) * CELL


## The body at `p` leaps to the next point of the way: how it moves this frame, so that it comes down there; null once it
## stands again (the leap is over; short of its end, the way is looked for anew by TapWalk.move, stuck).
func _fly(p: Vector3) -> Variant:
	var to := _way[_next]
	var body = _own_body()
	if body.on_ground and _flying:
		_leaps.erase(to)
		_flying = false
		if _flat(p, to) > CELL or absf(p.y - to.y) > STEP_UP * CELL:
			# Fell short.
			_since = STUCK_TIME
		return null
	if body.on_ground:
		_reach_now = _leap_reach()
		if _flat(p, to) / CELL > _reach_now + PASS + 0.1:
			# Out of breath, or slower than it was: another way.
			_since = STUCK_TIME
			_leaps.erase(to)
			return null
	else:
		_flying = true
	var time := _air_time(Body.JUMP_SPEED if body.on_ground else body.velocity_y, (to.y - p.y) / CELL)
	var d := Vector2(to.x - p.x, to.z - p.z) / CELL
	return d.normalized() * minf(1.0, d.length() / maxf(time, 0.02) / maxf(_pace(), 0.1))


## Leaves the next point of the way out once the body at `p` walks straight to the one after it, tried every CUT_EVERY
## seconds: found over the middles of columns the way bends at them, a body between them need not.
func _cut(p: Vector3, delta: float) -> void:
	_short_wait -= delta
	if _short.is_empty():
		if _short_wait > 0.0 or _next + 1 > _straight or _leaps.has(_way[_next + 1]):
			return
		_short_wait = CUT_EVERY
		_short = _line_from(p, _way[_next + 1])
		_short["to"] = _way[_next + 1]
	elif _next + 1 >= _way.size() or _way[_next + 1] != _short.to:
		_short = {}
		return
	var open := _open_line(_short, Time.get_ticks_usec() + frame_usec)
	if open == LATER:
		return
	_short = {}
	if open == OPEN:
		_next += 1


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
		_to_safety()
		return
	if _quiet:
		stop()
	else:
		_give_up("[cant_get_there]")


## There is no way to the goal: the walk ends, saying `text`, and the body is not left where it is in danger.
func _give_up(text: String) -> void:
	stop()
	game.hud.toast(text)
	_to_safety()


## The way is long to find and the body is in danger: it gets out of it.
func _out_first() -> void:
	_give_up("[cant_get_there]")


## Goes to the nearest ground out of the water and out of what hurts, if the body stands in either.
func _to_safety() -> void:
	var p: Vector3 = game.player.position
	# (In the air over the water, pulling itself out, the body may come down into it again.)
	var body = _own_body()
	var lands := p if body == null or body.on_ground else p - Vector3(0.0, CELL, 0.0)
	if walking() or not _in_danger(p) and not _in_danger(lands):
		return
	stop()
	_quiet = true
	_refuge = true
	frame_goal = false
	goal = p
	_nearby = func(at: Vector3) -> bool:
		# (Pulling itself out at the water's edge it is not out yet.)
		return not _in_danger(at) and (looking() or _own_body() == null or _own_body().on_ground)
	_tries = 0
	_find()
	if walking():
		game.hud.toast("[walk_to_safe_ground]")


func _swims() -> bool:
	return not (_careful or _wide)


## Starts looking for the way from the player's feet to a column within reach of the goal.
func _find() -> void:
	_way.clear()
	_forget_way()
	_ahead = false
	_best = INF
	_since = 0.0
	_looks_from = Time.get_ticks_msec()
	_look(game.player.position)
	_run_search()


## Begins a search from the feet's place `p`.
func _look(p: Vector3) -> void:
	_asked()
	_forget()
	_wider = 0
	if _swims() and _probe.depth_at(p) >= Body.STAND_DEPTH:
		var swum := _afloat(p)
		p.y = swum if swum > -INF else p.y
	var start := _column(p)
	var g := Vector2(goal.x / CELL, goal.z / CELL)
	var room := _room()
	var lo := Vector2i(mini(start.x, floori(g.x)), mini(start.z, floori(g.y))) - Vector2i(room, room)
	var hi := Vector2i(maxi(start.x, floori(g.x)), maxi(start.z, floori(g.y))) + Vector2i(room, room)
	_search = {"heap": [[0.0, start, 0.0]], "cost": {start: 0.0}, "from": {}, "feet": {start: p.y}, "lo": lo, "hi": hi,
		"nodes": 0, "most": MOST_WIDE if _wide else MOST_NODES, "edge": {}, "room": room, "leaps": {}, "start": start, "line": columns_to(start, g), "on_line": 0, "line_feet": p.y,
		"nearest": start, "nearest_left": _flat(p, goal)}


## The search found no way in the room it had: it goes on in more, from where it came to the edge (false: no more room for
## it, or nothing left to look at).
func _widen(s: Dictionary) -> bool:
	if _wider >= _widest():
		return false
	if s.heap.is_empty() and s.edge.is_empty():
		return false
	var room: Array = WIDER[_wider]
	_wider += 1
	var more := Vector2i.ONE * maxi(0, room[0] - s.room)
	s.room = maxi(s.room, room[0])
	s.lo = Vector2i(s.lo) - more
	s.hi = Vector2i(s.hi) + more
	s.most = room[1]
	for c: Vector3i in s.edge:
		var left := _flat(Vector3((c.x + 0.5) * CELL, 0.0, (c.z + 0.5) * CELL), goal) / CELL
		_push(s.heap, [s.cost[c] + left * _greed(), c, s.cost[c]])
	s.edge = {}
	return true


## How many times a search may be given more room (WIDER): one for a finger followed or a chest gone to does without.
func _widest() -> int:
	return WIDER.size() if _refuge else 0 if _quiet or _wide else 1


## How much more the straight distance left weighs than the way walked.
func _greed() -> float:
	return 0.0 if _refuge else GREED_WIDE if _wide or _wider > 0 else GREED


## Goes on with the search for frame_usec: a way found is walked, none found fails.
func _run_search() -> void:
	var s := _search
	var until := Time.get_ticks_usec() + frame_usec
	if s.has("found"):
		_first_line(until)
		return
	if s.has("line") and _walk_line(s, until):
		return
	var heap: Array = s.heap
	while true:
		if heap.is_empty() or s.nodes > s.most:
			if not _widen(s):
				break
			continue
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
			if not _search.is_empty():
				_first_line(until)
			return
		var left := _flat(here, goal)
		if left < s.nearest_left and _depth(here) <= Body.ANKLES:
			s.nearest_left = left
			s.nearest = c
		s.nodes += 1
		var open := {}
		for step in STEPS:
			var nx := c.x + step.x
			var nz := c.z + step.y
			if nx < s.lo.x or nz < s.lo.y or nx > s.hi.x or nz > s.hi.y:
				s.edge[c] = true
				continue
			var top_y := _stand(here, nx, nz)
			if _reach_now > 0.0 and (top_y < feet - CLIMB * CELL or _depth(Vector3((nx + 0.5) * CELL, top_y, (nz + 0.5) * CELL)) > WADE):
				var far := _leap(here, step)
				if far.is_finite():
					_reach_column(s, c, far, s.cost[c] + _flat(here, far) / CELL + LEAP_COST, true)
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
			_reach_column(s, c, to, s.cost[c] + (1.414 if across else 1.0) * _toil(to) + (0.5 if top_y - feet > STEP_UP * CELL else 0.0))
	Journal.debug("input", "tap walk: no way, %d columns" % s.nodes)
	_fail()


## The search `s` comes from column `c` to the point `to` (world units, the feet) at `cost`, by a leap or not.
func _reach_column(s: Dictionary, c: Vector3i, to: Vector3, cost: float, leapt := false) -> void:
	var n := _column(to)
	if cost >= s.cost.get(n, INF):
		return
	s.cost[n] = cost
	s.feet[n] = to.y
	s["from"][n] = c
	if leapt:
		s.leaps[n] = true
	else:
		s.leaps.erase(n)
	_push(s.heap, [cost + to.distance_to(goal) / CELL * _greed(), n, cost])


## The search's first try, for frame_usec: the straight line to the goal, column by column. True while it goes on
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
			var on: Array[Vector3] = []
			for i in s.on_line:
				on.append(Vector3((line[i].x + 0.5) * CELL, s.line_feet_at[i], (line[i].y + 0.5) * CELL))
			if _ahead:
				_go_on(on)
				return true
			trod = [Vector3((s.start.x + 0.5) * CELL, s.feet[s.start], (s.start.z + 0.5) * CELL)]
			trod.append_array(on)
			_line_known(on, until)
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
		if top == -INF or _wades_in(here, Vector3((c.x + 0.5) * CELL, top, (c.y + 0.5) * CELL)):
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


## The way to column `c` is there, from column to column, the one the body stood in first: walked once its first
## straight line is known (_first_line).
func _found(c: Vector3i) -> void:
	var s := _search
	var found: Array[Vector3] = []
	while true:
		found.append(Vector3((c.x + 0.5) * CELL, s.feet[c], (c.z + 0.5) * CELL))
		if s.leaps.has(c):
			_leaps[found[-1]] = true
		if not s["from"].has(c):
			break
		c = s["from"][c]
	found.reverse()
	if _ahead:
		_go_on(found.slice(1))
		return
	_way = found
	if not _near(_way[-1]):
		# On along the way known already.
		_way.append_array(_along.slice(_along_at[_column(_way[-1])] + 1))
	trod = _way.duplicate()
	s["found"] = true


## The way goes on by `points`, found from its end while the body walked it (_ahead).
func _go_on(points: Array[Vector3]) -> void:
	_way.append_array(points)
	_best += POINT * points.size()
	_search = {}
	_ahead = false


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


## Goes on for frame_usec with leaving out of the way the points straight lines can skip: the body walks across, on a
## slant too (the user's ask 2026-12-20), not in steps from column to column. The whole way in one frame stopped a phone
## for 0.1 s (2026-12-23).
func _straighten() -> void:
	if _next > _straight:
		# The body came to the end of the last line before the next one was known: on by the best known so far.
		if not _tried.is_empty() and _next == _straight + 1 and _tried.good > _next:
			_settle()
		else:
			_straight = _next
			_tried = {}
	var until := Time.get_ticks_usec() + frame_usec
	while _straight < _way.size() - 1 and _line_on(until) and Time.get_ticks_usec() < until:
		pass


## Looks for the next straight line of the way, till `until`: from the point `_straight` to the farthest one after it (up to
## STRAIGHT) that the body walks straight to, twice as far each time while the line is open, then between the last open one
## and the first shut; the points between are left out. A leap ends a line and is one itself. True once it is there.
func _line_on(until: int) -> bool:
	if _straight >= _way.size() - 1:
		return true
	if _leaps.has(_way[_straight + 1]):
		_straight += 1
		_tried = {}
		return true
	if _tried.is_empty():
		var last := _straight + 1
		while last < _way.size() - 1 and last < _straight + STRAIGHT and not _leaps.has(_way[last + 1]):
			last += 1
		_try_line(mini(last, _straight + FIRST_LINE), _straight + 1, last + 1)
	while _tried.shut - _tried.good > 1:
		var open := _open_line(_tried, until)
		if open == LATER:
			return false
		var good: int = _tried.ahead if open == OPEN else _tried.good
		var shut: int = _tried.shut if open == OPEN else _tried.ahead
		var on := (good + shut) / 2 if _tried.met or open == SHUT else mini(shut - 1, _straight + (good - _straight) * 2)
		_try_line(on, good, shut, _tried.met or open == SHUT)
	_settle()
	return true


## The line to the farthest point known to be open is the next one: the points between are left out.
func _settle() -> void:
	var skipped: int = _tried.good - _straight - 1
	_straight += 1
	for i in skipped:
		_way.remove_at(_straight)
	_tried = {}


## Begins to try the straight line from the point `_straight` of the way to the point `ahead`: the line to `good` is known
## to be open, the one to `shut` not (or it is past the last one to try); `met`, one was shut.
func _try_line(ahead: int, good: int, shut: int, met := false) -> void:
	_tried = _line_from(_way[_straight], _way[ahead])
	_tried.merge({"ahead": ahead, "good": good, "shut": shut, "met": met})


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
		var on := Vector3((c.x + 0.5) * CELL, top, (c.y + 0.5) * CELL)
		if _wades_in(here, on):
			return SHUT
		l.feet = on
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


## The way is the straight line over the columns `on`, walked once its first line from where the body is now is known
## (_first_line): column by column it is a stair across the ground, which a phone was seen to walk till then.
func _line_known(on: Array[Vector3], until: int) -> void:
	var p: Vector3 = game.player.position
	# (The body walked on along it while it was looked for: on from the point past the one nearest to it. Up and down counts
	# too: a way winding up out of a pit goes over the body's head.)
	var past := 0
	var best := p.distance_to(trod[0])
	for i in on.size():
		if on[i].distance_to(p) < best:
			best = on[i].distance_to(p)
			past = mini(i + 1, on.size() - 1)
	_way = [p]
	_way.append_array(on.slice(past))
	_search["found"] = true
	if _way.size() > 2:
		var last := mini(_way.size() - 1, STRAIGHT)
		_try_line(last, 1, last + 1)
	_first_line(until)


## The way of a point at most is walked: the body is as good as there.
func _set_out() -> void:
	_search = {}
	_next = 0
	_straight = 0
	if _way.is_empty():
		_way = [goal]


