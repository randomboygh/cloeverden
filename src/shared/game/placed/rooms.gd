extends RefCounted
## The rooms people are in and the warmth they hold (plan/backlog.md 2з item 8, "the warmth of a home"). A room is the
## air shut in round a body: walls, floor, ceiling, doors, windows and hatches shut, nowhere open to the sky
## (WorldCells.roof_level: leaves keep no warmth in), MAX_COLUMNS columns of cells at most: a hall bigger than that and
## a cave open to the day are none. Any shut room is a little warmer than a mere roof (Warmth.ROOM_SHUT); the fires in it (Warmth.strength)
## warm it on, up to HEAT in one of COZY cells, less in a bigger one, slowly (WARMS); with the fires out it cools slower
## still (COOLS), and with a door open fast (LEAKS). What is told of a place is read by Character._warm (Warmth.room_gain).
##
## A room is looked for a few columns a step (COLUMNS_A_STEP), one at a time: as a body under a roof asks (ask), and again
## while somebody is in it or it is warm, at once when a door, a window or a hatch near changes (touched), every LOOK_HOME or
## LOOK_AWAY seconds for the walls. The server's session has it, and a client one of its own for
## its hanging flowers in winter (HangingFlowers); it is not saved: in a session just begun
## (YOUNG) a room is found as warm as its fires make it.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Warmth := preload("res://src/shared/game/player/warmth.gd")

## The most degrees a full fire gives a room of COZY cells of air.
const HEAT := 14.0
const COZY := 160.0
## Seconds in which the held warmth goes most (1 - 1/e) of the way: up by a fire, down with the doors shut, down with
## one open.
const WARMS := 90.0
const COOLS := 600.0
const LEAKS := 20.0
const MAX_COLUMNS := 400
const COLUMNS_A_STEP := 10
const LOOK_HOME := 3.0
const LOOK_AWAY := 8.0
## A room nobody asked about for this many seconds, with no fire and less than FAINT degrees held, is forgotten.
const ASKED := 5.0
const FAINT := 0.5
## Seconds between the looks for a room where none is known (`lost_wait`), and how many may wait.
const LOST_WAIT := 1.0
const MOST_ASKS := 16
const WARM_STEP := 0.5
const YOUNG := 60.0
const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


## A room known: its air as bits of levels by column, the columns' bounds, how many cells, the degrees held, whether it is
## shut now, the seconds to the next look at its walls and since somebody was in it.
class Room:
	var cols := {}
	var bounds := Rect2i()
	var size := 0
	var heat := 0.0
	var shut := true
	var look := 0.0
	var idle := 0.0

	func has(c: Vector3i) -> bool:
		return c.y >= 0 and int(cols.get(Vector2i(c.x, c.z), 0)) & (1 << c.y) != 0


## A look going on: the air reached so far by column, the columns to go on from, the levels shut doors, windows and hatches
## take by column, and the room looked at again (null for a new one).
class Look:
	var cols := {}
	var queue: Array[Vector2i] = []
	var walls := {}
	var room: Room


var world
var placed
var rooms: Array[Room] = []
var lost_wait := LOST_WAIT
var _look: Look
var _asks: Array[Vector3i] = []
var _lost := 0.0
var _wait := 0.0
var _age := 0.0


## The room known round a body with its feet at world point `p`, null for none: looked for where none is known.
func ask(p: Vector3) -> Room:
	var c := Vector3i((p / WorldData.CELL + Vector3(0.0, 0.01, 0.0)).floor())
	# Feet on a slope or a step are in its cell: the air is the one over it.
	if world.air_col(c.x, c.z) & (1 << maxi(c.y, 0)) == 0:
		c.y += 1
	for r in rooms:
		if r.has(c):
			r.idle = 0.0
			return r
	if _asks.size() < MOST_ASKS and not _asks.has(c):
		_asks.append(c)
	return null


## A door, a window or a hatch `e` came, went, opened or shut: the rooms round it are looked at again at once.
func touched(e: Dictionary) -> void:
	if not Placed.is_opening(e.item):
		return
	var at := Vector2i(e.cell.x, e.cell.z)
	for r in rooms:
		if r.bounds.grow(Placed.widest + 1).has_point(at):
			r.look = 0.0
	_lost = 0.0
	# What was reached with the door as it was is no more.
	_look = null


## The session's step over `delta` seconds.
func step(delta: float) -> void:
	_age += delta
	_lost -= delta
	_wait += delta
	for r in rooms:
		r.look -= delta
		r.idle += delta
	if _wait >= WARM_STEP:
		_warm(_wait)
		_wait = 0.0
	if _look == null:
		_begin()
	if _look != null:
		_go_on()


## Every room goes towards the warmth its fires give it, or loses it.
func _warm(seconds: float) -> void:
	for i in range(rooms.size() - 1, -1, -1):
		var r := rooms[i]
		var fires := _fires(r)
		var want := _wanted(r, fires) if r.shut else 0.0
		var pace := WARMS if want > r.heat else (COOLS if r.shut else LEAKS)
		r.heat = lerpf(want, r.heat, exp(-seconds / pace))
		if r.idle > ASKED and r.heat < FAINT and fires <= 0.0:
			rooms.remove_at(i)


## How strongly the fires in room `r` burn together (Warmth.strength of each).
func _fires(r: Room) -> float:
	var out := 0.0
	for e: Dictionary in placed.near_role("fires", r.bounds.position, r.bounds.end - Vector2i.ONE):
		if placed.cells_of(e).any(r.has):
			out += Warmth.strength(placed, e)
	return out


func _wanted(r: Room, fires: float) -> float:
	return HEAT * minf(1.0, fires * minf(1.0, COZY / maxf(r.size, 1.0)))


## Begins the next look: for a room a body asked about, once in LOST_WAIT, else at the known room longest due.
func _begin() -> void:
	while _lost <= 0.0 and not _asks.is_empty():
		var c: Vector3i = _asks.pop_front()
		if world.roof_level(c.x, c.z) > c.y and not rooms.any(func(r: Room) -> bool: return r.has(c)):
			_lost = lost_wait
			_start(c, null)
			return
	var due: Room
	for r in rooms:
		if r.look <= 0.0 and (due == null or r.look < due.look):
			due = r
	if due != null:
		due.look = LOOK_HOME if due.idle < ASKED else LOOK_AWAY
		var col: Vector2i = due.cols.keys()[0]
		_start(Vector3i(col.x, WorldData.top_level(due.cols[col]), col.y), due)


func _start(c: Vector3i, room: Room) -> void:
	_look = Look.new()
	_look.room = room
	var lo := Vector2i(c.x, c.z)
	# No room reaches farther than its columns in a row.
	var far := Vector2i.ONE * int(sqrt(MAX_COLUMNS) * 2.0)
	for e: Dictionary in placed.near_role("openings", lo - far, lo + far):
		if e.get("open", false):
			continue
		for o: Vector3i in placed.opening_cells(e):
			var col := Vector2i(o.x, o.z)
			_look.walls[col] = int(_look.walls.get(col, 0)) | (1 << o.y)
	if _free(lo) & (1 << c.y) == 0:
		# The cell the look was to begin at is filled now: the room is found anew by those in it.
		_look = null
		if room != null:
			room.cols.erase(lo)
			room.look = 0.0
			if room.cols.is_empty():
				rooms.erase(room)
		return
	_look.cols[lo] = 1 << c.y
	_look.queue.append(lo)


## The levels of column `col` air goes through, as bits: air and leaves, but for what is shut in it (Look.walls).
func _free(col: Vector2i) -> int:
	return (world.air_col(col.x, col.y) | world.leaf_col(col.x, col.y)) & ~int(_look.walls.get(col, 0)) & world.all_bits


## Goes on with the look by COLUMNS_A_STEP columns: from each the air spreads up and down and to those beside it.
func _go_on() -> void:
	for n in COLUMNS_A_STEP:
		if _look.queue.is_empty():
			_end(true)
			return
		var col: Vector2i = _look.queue.pop_front()
		if world.chunk_at(col.x, col.y) == null:
			# Land not made yet or forgotten: nothing is known of the room, it stays as it was.
			_look = null
			return
		var free := _free(col)
		var bits := _spread(_look.cols[col], free)
		_look.cols[col] = bits
		if bits >> (WorldData.top_level(~free & world.all_bits) + 1) != 0 or _look.cols.size() > MAX_COLUMNS:
			_end(false)
			return
		for s in SIDES:
			var to := col + s
			var had: int = _look.cols.get(to, 0)
			var more := bits & _free(to) & ~had
			if more != 0:
				_look.cols[to] = had | more
				if not _look.queue.has(to):
					_look.queue.append(to)


## The levels of `free` that `bits` reach up and down through it.
static func _spread(bits: int, free: int) -> int:
	while true:
		var next := (bits | bits << 1 | bits >> 1) & free
		if next == bits:
			return bits
		bits = next
	return bits


## The look is done: `shut` with the room's air in it, else the air goes out into the open.
func _end(shut: bool) -> void:
	var look := _look
	_look = null
	if not shut:
		if look.room != null:
			look.room.shut = false
		return
	var room := Room.new()
	room.cols = look.cols
	room.look = LOOK_HOME
	room.idle = look.room.idle if look.room != null else 0.0
	var first := true
	for col: Vector2i in look.cols:
		room.size += _count(look.cols[col])
		room.bounds = Rect2i(col, Vector2i.ONE) if first else room.bounds.merge(Rect2i(col, Vector2i.ONE))
		first = false
	# The warmth of the rooms this air was in is shared out over it; what is left of them on the other side of a wall or a
	# door shut keeps its own.
	var known := false
	var held := 0.0
	for i in range(rooms.size() - 1, -1, -1):
		var r := rooms[i]
		if not r.bounds.intersects(room.bounds):
			continue
		var same := 0
		for col: Vector2i in r.cols.keys():
			var both := int(r.cols[col]) & int(look.cols.get(col, 0))
			if both == 0:
				continue
			same += _count(both)
			r.cols[col] = int(r.cols[col]) & ~both
			if r.cols[col] == 0:
				r.cols.erase(col)
		if same == 0:
			continue
		known = true
		held += r.heat * same
		room.idle = minf(room.idle, r.idle)
		r.size -= same
		r.look = 0.0
		if r.cols.is_empty():
			rooms.remove_at(i)
	room.heat = held / room.size
	if not known and _age < YOUNG:
		room.heat = _wanted(room, _fires(room))
	rooms.append(room)


static func _count(bits: int) -> int:
	var n := 0
	while bits != 0:
		bits &= bits - 1
		n += 1
	return n
