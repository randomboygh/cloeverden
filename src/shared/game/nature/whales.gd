extends RefCounted
## Whales (decision 401, backlog 2аг item 10): once in a very long while one comes up to a boat out on the deep open sea, the rarest
## meeting of the game: the next in this world no sooner than REST seasons after it. It goes by the boat and breathes (a humpback now and
## then with its calf), looks at a quiet one from right beneath it, and leaves with a dive, seldom with a leap. One rowed at it sinks away.
## It hurts nobody and nobody can hurt it: it is no creature of Wildlife but a course (WhaleMoves), which each client draws by itself.
## A sperm whale's dive may leave ambergris on the water. Nothing tells of one and no map marks it.
## Saved with the world is only the day of the last one (to_saved).

const WorldData := preload("res://src/shared/world/world_data.gd")
const Items := preload("res://src/shared/content/items.gd")
const Moves := preload("res://src/shared/game/nature/whale_moves.gd")
const Dice := preload("res://src/shared/game/dice.gd")
const Journal := preload("res://src/shared/log/journal.gd")

const CELL := WorldData.CELL
const KINDS := ["humpback", "sperm"]
const SIZE := 10.0
const CALF := 4.5
## Seconds between two looks at where the players are, and at a whale that is about.
const LOOK_EVERY := 2.0
const WATCH_EVERY := 0.25
## So many days of the game one is out in a boat on the deep sea on the average before one comes, once it may.
const SOON := 1.5
## Seasons between two of them in a world: rarer than a traveller's camp (4), an eclipse (12) and a stone from the sky.
const REST := 16.0
## The sea is this deep (cells) under all of its way, looked at a window of SIDE by SIDE columns STEP apart at a time, a window a step.
const DEEP_CELLS := 5
const STEP := 8
const SIDE := 5
const TRIES := 40
## How far (world units) its spine goes by a boat: beside it for one that goes up or down the screen, for one that goes across it.
const BESIDE := 9.5
const ACROSS := 14.0
## A leap comes out so far to the side and below the boat on the screen (a wide one, a tall one), and falls away from it.
const LEAP_WIDE := Vector2(16.0, 18.0)
const LEAP_TALL := Vector2(9.0, 20.0)
## How far down the screen a unit of depth is drawn, in units of the ground.
const DRAWN_DOWN := 0.8
## A calf goes so much farther off than its mother, on her other side, and so far behind her snout.
const CALF_OFF := 11.0
const CALF_BACK := 9.0
## A boat slower than this (units a second) is quiet; one that comes nearer faster than SHY within SHY_OFF units of it scares it.
const QUIET := 0.5
const SHY := 1.0
const SHY_OFF := 16.0
## Whoever is so near its way is told of it; who is so near it when it is up has met it.
const TOLD_OFF := 90.0
const MET_OFF := 45.0
## Seconds between two of its passes.
const PAUSE := 5.0
const LEAPS := {"humpback": 0.35, "sperm": 0.1}
const WITH_CALF := 0.35
## How often a sperm whale's dive leaves ambergris, and how many days that floats.
const AMBERGRIS := 0.67
const FLOATS := 3.0

## A whale's course for the client of `who` (record).
signal swims(who, w: Dictionary)
## Ambergris came up in the chunk `key`.
signal laid(key: Vector2i)

var world
var gen
var clock
var actions
var players: Array = []
var rng := Dice.fresh()
## The day of the game (Clock.now) of the last one, below 0 for none yet, and its kind.
var last := -1.0
var last_kind := ""
## The one that is about: {kind, who, legs (what it is still to do), shy, wait}; {} for none.
var meeting := {}
## Its courses now: {id, age (seconds), told (player -> true), …a course of WhaleMoves}.
var courses: Array[Dictionary] = []
var _next := 1
var _look_in := 0.0
var _watch_in := 0.0
## The way looked for: {leg, those (courses), spots (windows still to look at), tries}.
var _search := {}
## Player -> [where they were at the last look at the boats, how fast they go (Vector2, eased)].
var _boats := {}
## Player's id -> the kinds they have met of those that are about.
var _met := {}


## Takes the world and its modules (Session).
func setup(s) -> void:
	world = s.world
	gen = s.gen
	clock = s.clock
	actions = s.actions
	players = s.players


func step(delta: float) -> void:
	for w in courses:
		w.age += delta
	if not meeting.is_empty():
		_watch_in -= delta
		if _watch_in <= 0.0:
			_watch(WATCH_EVERY - _watch_in)
			_watch_in = WATCH_EVERY
		_go_on(delta)
		return
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_EVERY
		_look()


## Whether one may come now.
func due() -> bool:
	return gen != null and gen.has_method("lay_out_apart") and left_by_whale() != "" and (last < 0.0 or clock.now() - last >= REST * clock.season_length())


## Whether `who` sits in a boat on deep open water.
func out_at_sea(who) -> bool:
	var riding: Variant = who.get("riding")
	return riding is String and riding != "" and not who.is_dead() and _deep(Vector2i((_at(who) / CELL).floor()) - Vector2i.ONE * (STEP * SIDE / 2))


func _look() -> void:
	for who in players:
		if rng.randf() < clock.days(LOOK_EVERY) / SOON and due() and out_at_sea(who):
			begin(who)
			return


## A whale of `kind` ("" for any) comes to `who`.
func begin(who, kind := "") -> void:
	if not meeting.is_empty() or gen == null or not gen.has_method("lay_out_apart"):
		return
	meeting = {"kind": kind if kind in KINDS else KINDS[rng.randi() % KINDS.size()], "who": who, "legs": ["pass", "under", "leave"], "shy": false,
		"wait": 0.0, "came": false}
	_boats = {}
	_watch_in = 0.0


## The one about goes away at once and nothing comes of it.
func call_off() -> void:
	meeting = {}
	_search = {}
	courses.clear()
	_met.clear()


static func _at(who) -> Vector2:
	return Vector2(who.position.x, who.position.z)


## The next pass is looked for, begun, and the last one ended.
func _go_on(delta: float) -> void:
	for w: Dictionary in courses.duplicate():
		if Moves.over(w, w.age):
			courses.erase(w)
	if not courses.is_empty():
		return
	meeting.wait -= delta
	if meeting.wait > 0.0:
		return
	if not _search.is_empty():
		_seek()
		return
	var who = meeting.who
	if meeting.legs.is_empty() or meeting.shy or not players.has(who) or not out_at_sea(who):
		call_off()
		return
	var leg: String = meeting.legs.pop_front()
	if leg == "under" and _speed(who).length() > QUIET:
		return
	if leg == "leave":
		leg = "leap" if rng.randf() < LEAPS[meeting.kind] else "dive"
	_search = {"leg": leg, "those": [], "spots": [], "tries": 0}


## Looks at one more window of the way tried; with all of them deep the pass begins.
func _seek() -> void:
	if not players.has(meeting.who):
		call_off()
		return
	if _search.spots.is_empty():
		_search.tries += 1
		if _search.tries > TRIES:
			Journal.debug("game", "no way for a whale (%s)" % _search.leg, true)
			_search = {}
			if not meeting.came:
				call_off()
			return
		_search.those = _tried(_search.leg)
		_search.spots = spots_of(_search.those[0])
	if not _deep(_search.spots.pop_back()):
		_search.spots = []
	elif _search.spots.is_empty():
		_set_out(_search.those)
		_search = {}


func _set_out(those: Array) -> void:
	for w: Dictionary in those:
		w.id = _next
		w.age = 0.0
		w.told = {}
		_next += 1
		courses.append(w)
	if not meeting.came:
		meeting.came = true
		last = clock.now()
		last_kind = meeting.kind
		Journal.info("game", "a whale (%s) comes" % meeting.kind)
	meeting.wait = PAUSE
	_tell()


## A way by the boat for pass `leg`: the whale's course and its calf's.
func _tried(leg: String) -> Array[Dictionary]:
	var who = meeting.who
	# Along the longer side of the screen, so more of it is seen at once.
	var half: Vector2 = who.view_half if who.view_half.is_finite() else Vector2(2.0, 1.0)
	var way: float = (PI / 2 if half.y > half.x else 0.0) + (PI if rng.randf() < 0.5 else 0.0) + rng.randf_range(-0.35, 0.35)
	if _search.get("tries", 0) > TRIES / 3:
		# No room for it so: any way there is.
		way = rng.randf() * TAU
	if leg == "leap":
		way = (0.0 if rng.randf() < 0.5 else PI) + rng.randf_range(-0.15, 0.15)
	var c := course(meeting.kind, SIZE, way, leg)
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	var ahead := Vector2.from_angle(way)
	var beside := ahead.orthogonal() * side
	var off := lerpf(BESIDE, ACROSS, absf(ahead.x))
	if leg == "under":
		off = 0.0
	# Where the boat is by then, if it goes on.
	var meets: Vector2 = _at(who) + _speed(who) * minf(6.0, c.meets / Moves.pace_of(c)) + beside * off
	if leg == "leap":
		var to := LEAP_TALL if half.y > half.x else LEAP_WIDE
		meets = _at(who) + Vector2(to.x * signf(ahead.x), to.y)
	elif leg == "under":
		# What is so deep is drawn so much lower down the screen: it goes right beneath the boat to the eye.
		meets.y -= Moves.UNDER_DEEP * SIZE * DRAWN_DOWN
	c.at = meets - Moves.ground(c, c.meets)
	var out: Array[Dictionary] = [c]
	if leg == "pass" and c.kind == "humpback" and rng.randf() < WITH_CALF:
		var calf := course(c.kind, CALF, way, "calf")
		calf.pace = Moves.pace_of(c)
		calf.bend = c.bend
		calf.at = meets + beside * CALF_OFF - ahead * CALF_BACK - Moves.ground(calf, c.meets)
		calf.meets = c.meets
		out.append(calf)
	return out


## A course of a whale of `kind`, `size` times the first one, going `way` (radians) on pass `leg`, beginning at the middle of the map;
## `meets`: how far its snout has gone when it is abreast of the boat.
func course(kind: String, size: float, way: float, leg: String) -> Dictionary:
	var long: float = Moves.LONG[kind] * size
	var c := {"kind": kind, "at": Vector2.ZERO, "way": way, "bend": rng.randf_range(-0.12, 0.12) / long, "size": size, "length": long,
		"pace": Moves.PACE * sqrt(size), "acts": [], "till": 1.8 * long, "meets": 1.1 * long}
	match leg:
		"pass":
			c.acts = [[Moves.BREATH, 0.85 * long]]
		"calf":
			# It breathes more often than its mother, whose way it goes.
			c.acts = [[Moves.BREATH, 1.4 * long], [Moves.BREATH, 2.9 * long]]
			c.till = 4.0 * long
		"under":
			c.acts = [[Moves.UNDER, 1.0 * long]]
			c.meets = 1.3 * long
		"dive":
			c.acts = [[Moves.DIVE, 1.0 * long]]
			c.till = 2.3 * long
		"leap":
			var from := 0.55 * long
			c.acts = [[Moves.LEAP, from]]
			c.meets = from + Moves.LEAP_OUT * sqrt(size) * c.pace
			c.till = from + Moves.LEAP_LONG * sqrt(size) * c.pace + 0.6 * long
	return c


## The windows (their north-west columns) of the sea that course `c` needs deep.
static func spots_of(c: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var span := STEP * SIDE
	var n := ceili(c.till / (span * CELL))
	for i in n + 1:
		out.append(Vector2i((Moves.ground(c, c.till * i / n) / CELL).floor()) - Vector2i.ONE * (span / 2))
	return out


## Whether all of the window with its north-west column at `corner` is deep open sea, free of ice and of anything built.
func _deep(corner: Vector2i) -> bool:
	if gen == null or not gen.has_method("lay_out_apart"):
		return false
	var lay: Dictionary = gen.lay_out_apart(corner.x, corner.y, SIDE, SIDE, STEP)
	for j in SIDE * SIDE:
		if lay.feature[j] != gen.OCEAN or lay.water[j] - lay.heights[j] < DEEP_CELLS:
			return false
	var end := corner + Vector2i.ONE * STEP * SIDE
	if world.frozen_at(corner.x, corner.y) or world.frozen_at(end.x, end.y):
		return false
	for cz in range(corner.y >> WorldData.SHIFT, (end.y >> WorldData.SHIFT) + 1):
		for cx in range(corner.x >> WorldData.SHIFT, (end.x >> WorldData.SHIFT) + 1):
			if not world.built.get(Vector2i(cx, cz), {}).is_empty():
				return false
	return true


func _speed(who) -> Vector2:
	return _boats[who][1] if _boats.has(who) else Vector2.ZERO


## How the boats go, who is near, whom it scares.
func _watch(seconds: float) -> void:
	var were := _boats
	_boats = {}
	for who in players:
		var at := _at(who)
		var fast := Vector2.ZERO
		if were.has(who):
			fast = (were[who][1] as Vector2).lerp((at - were[who][0]) / seconds, 0.5)
		_boats[who] = [at, fast if fast.length() < 20.0 else Vector2.ZERO]
	_tell()
	for w in courses:
		var u: float = w.age * w.pace
		var up: bool = _is_up(w, u)
		for who in players:
			if who.is_dead():
				continue
			var near := nearest(w, u, _at(who))
			var to: Vector2 = near - _at(who)
			var riding: Variant = who.get("riding")
			if up and to.length() < MET_OFF:
				_meet(who, w.kind)
			if not meeting.shy and to.length() < SHY_OFF and riding is String and riding != "" and _speed(who).dot(to.normalized()) > SHY:
				_scare()
	if meeting.kind == "sperm":
		for w in courses:
			if w.acts[0][0] == Moves.DIVE and not w.has("left") and w.age * w.pace > w.acts[0][1] + 0.9 * w.length:
				w.left = true
				if rng.randf() < AMBERGRIS:
					leave_ambergris(Moves.ground(w, w.acts[0][1] - 0.1 * w.length))


## Whether some of the whale of course `w` is out of the water with its snout `u` along it.
static func _is_up(w: Dictionary, u: float) -> bool:
	for a: Array in w.acts:
		if a[0] != Moves.UNDER and u > a[1] and u < a[1] + w.length:
			return true
	return false


## The point of the whale of course `w`, its snout `u` along it, nearest to `p` over the sea.
static func nearest(w: Dictionary, u: float, p: Vector2) -> Vector2:
	return Geometry2D.get_closest_point_to_segment(p, Moves.ground(w, u), Moves.ground(w, u - w.length))


## The whales sink away from a boat that comes at them, and do not come back.
func _scare() -> void:
	meeting.shy = true
	_search = {}
	for w in courses:
		var u: float = w.age * w.pace
		if not w.acts.any(func(a: Array) -> bool: return a[0] == Moves.LEAP and u > a[1]):
			w.till = minf(w.till, maxf(u, 0.0) + Moves.SINKS * w.length)
			for who in w.told:
				swims.emit(who, w)


## Everyone near the way of a whale who does not know of it yet is told.
func _tell() -> void:
	for w in courses:
		for who in players:
			if not w.told.has(who) and nearest(w, w.till, _at(who)).distance_to(_at(who)) < TOLD_OFF + w.length:
				w.told[who] = true
				swims.emit(who, w)


## What a client is told of course `w`: [id, kind, at, way, bend, size, pace, till, acts (what, where… by turns), age].
static func record(w: Dictionary) -> Array:
	var acts := PackedFloat32Array()
	for a: Array in w.acts:
		acts.append_array([a[0], a[1]])
	return [w.id, w.kind, w.at, w.way, w.bend, w.size, w.pace, w.till, acts, w.age]


## The course out of `r` (record), {} for one that is none.
static func from_record(r: Variant) -> Dictionary:
	if not r is Array or r.size() != 10 or not (r[0] is int and r[1] is String and Moves.LONG.has(r[1]) and r[2] is Vector2 and r[2].is_finite() \
			and r[8] is PackedFloat32Array and r[8].size() <= 8 and r[8].size() % 2 == 0):
		return {}
	for i: int in [3, 4, 5, 6, 7, 9]:
		if not r[i] is float or not is_finite(r[i]) or absf(r[i]) > 4096.0:
			return {}
	if r[5] < 0.1 or r[5] > 20.0 or r[6] < 0.1 or r[7] < 0.1:
		return {}
	var c := {"id": r[0], "kind": r[1], "at": r[2], "way": r[3], "bend": r[4], "size": r[5], "length": Moves.LONG[r[1]] * r[5], "pace": r[6],
		"till": r[7], "acts": [], "age": r[9]}
	for i in range(0, r[8].size(), 2):
		if not is_finite(r[8][i + 1]) or not int(r[8][i]) in [Moves.BREATH, Moves.DIVE, Moves.LEAP, Moves.UNDER]:
			return {}
		c.acts.append([int(r[8][i]), r[8][i + 1]])
	return c


func _meet(who, kind: String) -> void:
	if not _met.has(who.id):
		_met[who.id] = {}
	_met[who.id][kind] = true


## The kinds `who` has met of those that are about (Notice, CardDeeds).
func met(who) -> Array:
	return _met.get(who.id, {}).keys() if not _met.is_empty() else []


## What a sperm whale may leave on the water: the first item with `left_by_whale`, "" for none, and then no whales come.
static func left_by_whale() -> String:
	for id: String in Items.IDS:
		if Items.BY_ID[id].get("left_by_whale", false):
			return id
	return ""


## A lump of ambergris comes up at `at` (world units) and floats there.
func leave_ambergris(at: Vector2) -> void:
	var id: String = left_by_whale()
	var col := Vector2i((at / CELL).floor())
	if id == "" or world.chunk_at(col.x, col.y) == null:
		return
	var spot := Vector3(at.x, (world.sea_level + 1) * CELL, at.y)
	if not world.add_drop(id, spot, rng.randf() * TAU, 1, clock.now() + FLOATS).is_empty():
		laid.emit(WorldData.chunk_key(col.x, col.y))


## The day and the kind of the last one, for world.json.
func to_saved() -> Array:
	return [last, last_kind] if last >= 0.0 else []


## What to_saved gave, checked.
func from_saved(saved: Variant) -> void:
	if saved is Array and saved.size() == 2 and (saved[0] is float or saved[0] is int) and is_finite(saved[0]) and saved[1] is String:
		last = clampf(float(saved[0]), 0.0, clock.now())
		last_kind = saved[1]
