extends RefCounted
## The way one wild beast came by, for those who read its trail (SkillSet.trail_reach): a point about every STRIDE
## world units, the oldest first. A point's number is `first` and its place in the list, and stays its own while the
## list loses the oldest ones. Where the beast comes back near its own way the loop between is cut out (add), so a
## trail always leads to the beast and never winds round itself. The server keeps the ways (BeastWays), a client has
## the copies it was told of (take, RemoteWildlife).

## World units between two points of a way.
const STRIDE := 0.8
## The most points a way keeps: 160 cells of it, no trail shows farther back (a skill's `trail_reach`).
const MOST := 100
## The points of the way of a limping beast that everybody reads, with no skill of hunting: 60 cells.
const LIMPING := 37
## How near (world units) to an earlier point of its way a beast closes a loop, how far up or down that point may lie,
## and how many of the last points are not looked at: it has only just been there.
const LOOP := 1.8
const LOOP_UP := 1.0
const LATELY := 6

var points := PackedVector3Array()
## The number of points[0]; what is put before the first ones (before) needs room for its numbers.
var first := MOST
## The number of the point where the beast was hurt so that it limps since (BeastWays.limped).
var hurt_from := 0
## Whether what lies before its first points is made up already (BeastWays): only a whole way is told.
var whole := false


## The number after the last point's.
func end() -> int:
	return first + points.size()


## The beast set its foot at `at`: a new point once it is STRIDE from the last one, the loop it closed cut out before
## it. The new point's number, from which on the way is another than before; -1 when none was added.
func add(at: Vector3) -> int:
	var n := points.size()
	if n > 0:
		var last := points[n - 1]
		if Vector2(at.x - last.x, at.z - last.z).length_squared() < STRIDE * STRIDE:
			return -1
	var keep := n
	for i in n - LATELY:
		var p := points[i]
		if absf(p.x - at.x) < LOOP and absf(p.z - at.z) < LOOP and absf(p.y - at.y) < LOOP_UP \
				and Vector2(at.x - p.x, at.z - p.z).length_squared() < LOOP * LOOP:
			keep = i + 1
			break
	var number := first + keep
	points.resize(keep)
	points.append(at)
	_trim()
	return number


## The way the beast had come by before its first point, `back` from there (the newest first).
func before(back: PackedVector3Array) -> void:
	var older := back.slice(0, clampi(MOST - points.size(), 0, first))
	older.reverse()
	first -= older.size()
	older.append_array(points)
	points = older
	whole = true


## The copy of a way: from the point numbered `from` on it is `told` (Protocol.TRAIL). The number from which on its
## points are others than they were: one told anew, longer than before, is the same way.
func take(from: int, told: PackedVector3Array) -> int:
	var same := maxi(from, first)
	while same < mini(end(), from + told.size()) and points[same - first] == told[same - from]:
		same += 1
	if from < first or from > end():
		first = from
		points = told.duplicate()
	else:
		points.resize(from - first)
		points.append_array(told)
	_trim()
	return same


func _trim() -> void:
	var over := points.size() - MOST
	if over > 0:
		points = points.slice(over)
		first += over


## A way made up for a beast, a few points a call (make): the one it would have come by before anyone looked. Its
## heading swings to and fro in two waves, a long one and a short one, so about 0.7 of its length is as the crow flies;
## it goes round what the beast could not walk over, and ends where it finds no way on.
class Past:
	## The headings it tries in turn (radians off the one it goes by), and how much of a turn is left a point later.
	const TURNS: Array[float] = [0.0, 0.35, -0.35, 0.8, -0.8, 1.4, -1.4, 2.1, -2.1]
	const TURN_KEPT := 0.8
	## How far the two waves swing it (radians), and how many points one of each is long.
	const LONG_SWING := 0.95
	const SHORT_SWING := 0.45
	const LONG_WAVE := Vector2(38.0, 64.0)
	const SHORT_WAVE := Vector2(11.0, 19.0)
	## How far off the side it is asked to come from it sets out (radians).
	const ASIDE := 0.7
	## How far off its first one's way a flock's mate goes (world units, each way), and by how many points from its
	## own place it is beside it.
	const BESIDE := 0.55
	const JOINS := 8.0

	## The points made, from the beast back.
	var back := PackedVector3Array()
	var _at: Vector3
	var _count: int
	var _floor_at: Callable
	var _high: float
	var _base := 0.0
	var _dodge := 0.0
	var _waves := Vector2.ZERO
	var _phase := Vector2.ZERO
	var _mates := PackedVector3Array()
	var _off := Vector2.ZERO

	## Of up to `count` points back from `at`, over ground `floor_at.call(x, z)` gives the height of (0 or less where
	## the beast cannot go), no step of it higher than `high`.
	func _init(at: Vector3, count: int, rng: RandomNumberGenerator, floor_at: Callable, high: float) -> void:
		_at = at
		_count = count
		_floor_at = floor_at
		_high = high
		_waves = Vector2(TAU / rng.randf_range(LONG_WAVE.x, LONG_WAVE.y), TAU / rng.randf_range(SHORT_WAVE.x, SHORT_WAVE.y))
		_phase = Vector2(rng.randf(), rng.randf()) * TAU
		_base = rng.randf_range(-ASIDE, ASIDE)
		_off = Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * BESIDE

	## It came from about `side` (x east, y south).
	func from_side(side: Vector2) -> Past:
		_base += side.angle()
		return self

	## It came with the first of its flock, whose way is `way` (the oldest point first, to where that one is now).
	func with(way: PackedVector3Array) -> Past:
		# Its own copy: the first one walks on while this is made.
		_mates = way.duplicate()
		_count = mini(_count, way.size() - 1)
		return self

	## Makes up to `most` more points; whether the way is made.
	func make(most: int) -> bool:
		for n in most:
			if back.size() >= _count or not (_step() if _mates.is_empty() else _step_beside()):
				return true
		return back.size() >= _count

	func _step() -> bool:
		var i := back.size()
		var way := _base + LONG_SWING * sin(i * _waves.x + _phase.x) + SHORT_SWING * sin(i * _waves.y + _phase.y) + _dodge
		_dodge *= TURN_KEPT
		for turn in TURNS:
			var d := Vector2.from_angle(way + turn) * STRIDE
			var y: float = _floor_at.call(_at.x + d.x, _at.z + d.y)
			if y > 0.0 and absf(y - _at.y) <= _high:
				_dodge += turn
				_at = Vector3(_at.x + d.x, y, _at.z + d.y)
				back.append(_at)
				return true
		return false

	## The next point beside the first one's way: now nearer to it, now farther off.
	func _step_beside() -> bool:
		var i := back.size() + 1
		var last := _mates.size() - 1
		var p := _mates[last - i]
		var off := _off * (1.0 + 0.5 * sin(i * 0.11 + _phase.x)) + Vector2(sin(i * 0.23 + _phase.x), cos(i * 0.19 + _phase.y)) * 0.25
		off += Vector2(_at.x - _mates[last].x, _at.z - _mates[last].z) * maxf(0.0, 1.0 - i / JOINS)
		var y: float = _floor_at.call(p.x + off.x, p.z + off.y)
		back.append(Vector3(p.x + off.x, y, p.z + off.y) if y > 0.0 and absf(y - p.y) <= _high else p)
		return true
