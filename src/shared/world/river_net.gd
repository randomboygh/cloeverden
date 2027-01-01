extends RefCounted
## The net of rivers of a world (setting nets 1): streams rise on land, join and end in the sea or a lake. The land is
## cut into squares of S cells, each with a node; a node's water goes down to a lower neighbour, the one deepest in a
## valley of a slow noise, so streams gather there and run long. What a node carries is the rain of all the land above
## it, from which come a river's width, its arms, the bends it has left and its delta. All of it is worked out from the
## noises alone and kept, so every window of the world agrees wherever it was asked first. `settle` works it out a
## little at a time for a chunk's job. docs/systems/world-generation.md «The net of rivers».

## The side of a node's square, and of the squares the pieces of rivers are kept by (_near, _square), in cells.
const S := 144.0
const B := 32.0
const FINE := 8.0
const FINE_BITS := 3
## Half a square of FINE cells' diagonal and more, as the net bends it.
const NEAR_MORE := 12.0
## Cells from a river's bank its valley reaches: beyond it `at` tells of no river.
const REACH := 60.0
## The kinds of water of a piece: the river, an arm of it, a bend it has left (still water).
const RIVER := 0
const ARM := 1
const OXBOW := 2
const NONE := Vector2i(0x7fffffff, 0)
## How much the fall of the land counts beside the valleys where a node's water goes.
const VALLEY_FALL := 1.2
## How far the whole net is bent by a noise, in cells, so nothing in it runs straight.
const BEND := 30.0
## A brook rises at a mountain's node where a river would climb this many levels or more.
const BROOK_CLIMB := 4.0
## Nodes kept at most; then all is worked out again as it is asked for.
const KEEP := 40000
## The squares _square keeps at most.
const SQUARES := 20000

## The layout whose rivers these are (LandBase).
var gen
var _rain: FastNoiseLite
var _valley: FastNoiseLite
var _bend_x: FastNoiseLite
var _bend_z: FastNoiseLite
var _pos := {}
var _pot := {}
var _down := {}
var _ups := {}
var _carries := {}
var _shown := {}
var _climb := {}
var _segs := {}
var _nears := {}
var _squares := {}
## The last square `at` read and what _square told of it.
var _last := Vector2i(0x7fffffff, 0)
var _lately := []
var _none := PackedFloat32Array([INF, 0.0, 0.0, 0.0])
## Whether the columns asked for lie far apart (a map): a square is not worked out for one column of it.
var apart := false
## The nodes `settle` has yet to work out, the last first.
var _stack: Array[Vector2i] = []


func _init(g) -> void:
	gen = g
	_valley = g._noise(90, 1.0 / 2200.0, 2)
	_bend_x = g._noise(91, 1.0 / 170.0, 2)
	_bend_z = g._noise(92, 1.0 / 170.0, 2)
	_rain = g._noise(93, 1.0 / 2400.0, 2)


# --- Nodes -----------------------------------------------------------------------


## The place of node `c`, somewhere in its square (the net before it is bent, see BEND).
func pos(c: Vector2i) -> Vector2:
	if not _pos.has(c):
		_pos[c] = Vector2(c.x + 0.15 + 0.7 * gen._chance(c.x, c.y, 94), c.y + 0.15 + 0.7 * gen._chance(c.x, c.y, 95)) * S
	return _pos[c]


## How high node `c` lies for the water, in the continent noise's numbers over the coast's: under zero in the sea. Smoother
## inland than the noise, so that few hollows hold a river back, higher on mountains and the cones of volcanoes.
func pot(c: Vector2i) -> float:
	if not _pot.has(c):
		var p := pos(c)
		var v: float = gen.n_land.get_noise_2d(p.x, p.y) - gen.coast_level
		if v > 0.0:
			var sum := v
			for k in 8:
				var a := TAU * k / 8.0
				sum += gen.n_land.get_noise_2d(p.x + cos(a) * 260.0, p.y + sin(a) * 260.0) - gen.coast_level
			var far := smoothstep(0.02, 0.12, v)
			v = maxf(0.0005, lerpf(v, sum / 9.0, far * 0.9))
			v += 0.05 * far * smoothstep(0.1, 0.6, gen.n_mount.get_noise_2d(p.x, p.y))
			v += 0.012 * far * gen._chance(c.x, c.y, 96)
			if gen.volcano_grid >= 0:
				v += 0.2 * far * clampf(1.3 - gen._cone_at(floori(p.x), floori(p.y)).x, 0.0, 1.0)
		_pot[c] = v
	return _pot[c]


## How far up a valley's side node `c` lies: 0 at its bottom, along the zero lines of a slow noise.
func _side_of(c: Vector2i) -> float:
	var p := pos(c)
	return absf(_valley.get_noise_2d(p.x, p.y)) + VALLEY_FALL * maxf(-0.05, pot(c))


## The node the water of `c` goes to, NONE from the sea and from a hollow (a lake).
func down(c: Vector2i) -> Vector2i:
	if _down.has(c):
		return _down[c]
	var best := NONE
	var here := pot(c)
	if here > 0.0:
		# Of a square's two diagonals one alone is a way, so no two rivers cross; the other only out of what would be a
		# hollow without it.
		for any: bool in [false, true]:
			var least := INF
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					var n := c + Vector2i(dx, dz)
					if n == c or pot(n) >= here:
						continue
					if not any and dx != 0 and dz != 0 and (gen._chance(mini(c.x, n.x), mini(c.y, n.y), 99) < 0.5) != (dx == dz):
						continue
					var v := _side_of(n)
					if v < least:
						least = v
						best = n
			if best != NONE:
				break
	_down[c] = best
	return best


## The nodes whose water comes to `c`.
func ups(c: Vector2i) -> Array:
	if _ups.has(c):
		return _ups[c]
	var out := []
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var n := c + Vector2i(dx, dz)
			if n != c and pot(n) > pot(c) and down(n) == c:
				out.append(n)
	_ups[c] = out
	return out


## What node `c` carries: its own rain and that of all the land above it, about 1 a node.
func carries(c: Vector2i) -> float:
	if not _carries.has(c):
		var p := pos(c)
		var sum := lerpf(0.45, 1.5, smoothstep(-0.5, 0.5, _rain.get_noise_2d(p.x, p.y))) if pot(c) > 0.0 else 0.0
		for u: Vector2i in ups(c):
			sum += carries(u)
		_carries[c] = sum
	return _carries[c]


## The flow a stream starts to show at.
func _source() -> float:
	return gen.net_source[gen.settings.rivers]


## Whether a stream runs from node `c`: enough land drains into it, a brook rises there or comes down to it.
func shown(c: Vector2i) -> bool:
	if not _shown.has(c):
		var yes := false
		if pot(c) > 0.0:
			yes = carries(c) >= _source() or _brook(c)
			for u: Vector2i in ups(c):
				yes = yes or shown(u)
		_shown[c] = yes
	return _shown[c]


func _brook(c: Vector2i) -> bool:
	var p := pos(c)
	return gen.n_mount.get_noise_2d(p.x, p.y) > 0.1 and gen.rise_at(floori(p.x), floori(p.y)) * gen.river_climb >= BROOK_CLIMB


## How many levels up a mountain the water of node `c` runs: never more than that of the streams above it.
func climb(c: Vector2i) -> float:
	if not _climb.has(c):
		var v := 0.0
		if pot(c) > 0.0:
			var p := pos(c)
			v = gen.rise_at(floori(p.x), floori(p.y)) * gen.river_climb
			for u: Vector2i in ups(c):
				if shown(u):
					v = minf(v, climb(u))
		_climb[c] = v
	return _climb[c]


# --- A little at a time ------------------------------------------------------------


## One step of working out the net a window of `w` by `h` columns from x0, z0 asks for: a node with all above it known, or
## the pieces of one; false when all is known. What it does not do is done when it is asked for.
func settle(x0: int, z0: int, w: int, h: int) -> bool:
	if not _stack.is_empty():
		_settle_node()
		return true
	if _pot.size() > KEEP:
		for d: Dictionary in [_pos, _pot, _down, _ups, _carries, _shown, _climb, _segs, _nears, _squares]:
			d.clear()
	var from := Vector2i(floori((x0 - BEND - B) / S) - 2, floori((z0 - BEND - B) / S) - 2)
	var to := Vector2i(floori((x0 + w + BEND + B) / S) + 2, floori((z0 + h + BEND + B) / S) + 2)
	for z in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var c := Vector2i(x, z)
			if _segs.has(c):
				continue
			# A piece's ends turn towards the next node's own way on.
			for n: Vector2i in [c, down(c)]:
				if n != NONE and not _climb.has(n):
					_stack.append(n)
			if _stack.is_empty():
				segs(c)
			else:
				_settle_node()
			return true
	return false


## The last node of the stack, or first those above it that are not known.
func _settle_node() -> void:
	var c: Vector2i = _stack.back()
	var ready := true
	for u: Vector2i in ups(c):
		if not _climb.has(u):
			_stack.append(u)
			ready = false
	if ready:
		_stack.pop_back()
		carries(c)
		if shown(c):
			climb(c)
		else:
			_climb[c] = 0.0


# --- Rivers ------------------------------------------------------------------------


## Half the width of a river that carries `q`, in cells.
func _width(q: float) -> float:
	return clampf(0.2 + 2.2 * sqrt(maxf(0.0, q - _source() + 0.4)), 1.7, 22.0)


## The stream above node `c` that carries most, NONE where a stream rises.
func _main_up(c: Vector2i) -> Vector2i:
	var best := NONE
	var most := 0.0
	for u: Vector2i in ups(c):
		if shown(u) and carries(u) >= most:
			most = carries(u)
			best = u
	return best


## The way the main river passes node `c`.
func _tangent(c: Vector2i) -> Vector2:
	var d := down(c)
	var u := _main_up(c)
	var a := pos(u) if u != NONE else pos(c)
	var b := pos(d) if d != NONE else pos(c)
	return (b - a) * (0.5 if u != NONE and d != NONE else 1.0)


## The pieces of the river from node `c` to the next, each straight: [x, z of its start, of its end, half the width at
## each, the climb at each, the kind of water], its start up the river.
func segs(c: Vector2i) -> Array:
	if _segs.has(c):
		return _segs[c]
	var out := []
	_segs[c] = out
	if not shown(c):
		return out
	var q := carries(c)
	var d := down(c)
	var p0 := pos(c)
	var c0 := climb(c)
	if d == NONE:
		# A hollow: the lake its rivers end in.
		var r := clampf(14.0 + 3.0 * sqrt(q), 14.0, 46.0)
		for k in 3:
			_put(out, p0, p0 + Vector2.from_angle(TAU * gen._chance(c.x, c.y, 100 + k)) * r * 1.1, [r * 0.8, r * 0.5], [c0, c0], OXBOW)
		return out
	var p1 := pos(d)
	var to_sea := pot(d) <= 0.0
	var mine := _main_up(d) == c
	var t0 := _tangent(c)
	var t1 := p1 - p0 if to_sea else _tangent(d) if mine else (p1 - p0) * 0.6 + _tangent(d) * 0.35
	var w0 := _width(q) if _main_up(c) != NONE else 1.3
	var w1 := _width(q) * 1.35 if to_sea else _width(carries(d)) if mine else _width(q)
	var c1 := 0.0 if to_sea else climb(d)
	# It winds, most of all where it is wide and its water slow.
	var calm := 1.0 - smoothstep(0.5, 4.0, c0)
	var turns := clampf(roundf(p0.distance_to(p1) / (6.5 * _width(q) + 40.0)), 1.0, 4.0)
	var swing := 0.0 if to_sea else calm * minf(6.0 + 2.1 * _width(q), 38.0) * (1.0 if gen._chance(c.x, c.y, 97) < 0.5 else -1.0)
	var n := 8 + int(turns) * 5
	var line := PackedVector2Array()
	var side := (p1 - p0).orthogonal().normalized()
	for i in n + 1:
		var t := i / float(n)
		line.append(p0.cubic_interpolate(p1, p1 - 2.0 * t0, p0 + 2.0 * t1, t)
			+ side * swing * sin(t * PI * turns) * minf(1.0, 4.0 * minf(t, 1.0 - t)))
	for i in n:
		var t := i / float(n)
		var u := (i + 1) / float(n)
		_put(out, line[i], line[i + 1], [lerpf(w0, w1, t), lerpf(w0, w1, u)], [lerpf(c0, c1, t), lerpf(c0, c1, u)], RIVER)
	var luck: float = gen._chance(c.x, c.y, 98)
	if to_sea:
		if q >= 16.0:
			_delta(out, line, c, w1)
	elif calm > 0.6:
		var arms := []
		if q >= 12.0 and luck < 0.5:
			arms.append(1.0)
			if q >= 28.0 and luck < 0.3:
				arms.append(-1.0)
		for way: float in arms:
			_arm(out, line, c, w0, [c0, c1], way)
		if q >= 8.0 and luck > 0.3:
			_oxbows(out, line, c, w0, int(turns), [c0, c1], arms)
	return out


static func _put(out: Array, a: Vector2, b: Vector2, wide: Array, climbs: Array, kind: int) -> void:
	out.append(PackedFloat32Array([a.x, a.y, b.x, b.y, wide[0], wide[1], climbs[0], climbs[1], kind]))


## The way across river `line` at its point `i`.
static func _across(line: PackedVector2Array, i: int) -> Vector2:
	return (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).orthogonal().normalized()


## An arm that leaves the river on side `way` and joins it again, with an island between.
func _arm(out: Array, line: PackedVector2Array, c: Vector2i, w: float, climbs: Array, way: float) -> void:
	var n := line.size() - 1
	var from := 1 + int(gen._chance(c.x, c.y, 110) * n * 0.25)
	var to := n - 1 - int(gen._chance(c.x, c.y, 111) * n * 0.25)
	var off: float = (w * 1.7 + 9.0 + 14.0 * gen._chance(c.x, c.y, 112)) * way
	var thin: float = w * lerpf(0.3, 0.65, gen._chance(c.x, c.y, 113)) + 0.6
	var last := line[from]
	for i in range(from + 1, to + 1):
		var t := (i - from) / float(to - from)
		var p := line[i] + _across(line, i) * off * (pow(sin(t * PI), 0.7) if i < to else 0.0)
		_put(out, last, p, [thin, thin], [lerpf(climbs[0], climbs[1], (i - 1.0) / n), lerpf(climbs[0], climbs[1], float(i) / n)], ARM)
		last = p


## The bends the river has left: crescents of still water beside it, outside its turns; to some a narrow channel leads yet.
## None on a side it has an arm on (`arms`).
func _oxbows(out: Array, line: PackedVector2Array, c: Vector2i, w: float, turns: int, climbs: Array, arms: Array) -> void:
	var n := line.size() - 1
	for k in turns:
		if gen._chance(c.x + k * 977, c.y, 120) > 0.6:
			continue
		var t := (k + 0.5) / turns
		var i := clampi(roundi(t * n), 1, n - 1)
		var bulge := line[i] - (line[maxi(0, i - 3)] + line[mini(n, i + 3)]) * 0.5
		var away := _across(line, i) * (1.0 if bulge.dot(_across(line, i)) >= 0.0 else -1.0)
		if arms.has(signf(away.dot(_across(line, i)))):
			continue
		var along := away.orthogonal()
		var r := clampf(w * 2.2 + 5.0, 9.0, 24.0)
		var mid := line[i] + away * (w + 7.0 + r * 0.35)
		var level: float = lerpf(climbs[0], climbs[1], t)
		var last := Vector2.ZERO
		for a in 8:
			var turn := lerpf(-1.9, 1.9, a / 7.0)
			var p := mid + (away * cos(turn) + along * sin(turn)) * r
			if a > 0:
				var wide := w * 0.7 * sin(a / 8.0 * PI) + 0.9
				_put(out, last, p, [wide, wide], [level, level], OXBOW)
			elif gen._chance(c.x + k * 977, c.y, 121) < 0.4:
				_put(out, line[i], p, [1.0, 1.0], [level, level], OXBOW)
			last = p


## The delta: arms that part from the river `line` before its mouth and reach the sea apart. An arm that would come
## nearer to another river's way than to its own is left out.
func _delta(out: Array, line: PackedVector2Array, c: Vector2i, w: float) -> void:
	var n := line.size() - 1
	var others := []
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			var o := c + Vector2i(dx, dz)
			if o != c and shown(o) and down(o) != c and down(o) != NONE:
				# One with the same mouth counts but for its end, where both come together.
				others.append([pos(o), pos(o).lerp(pos(down(o)), 0.7 if down(o) == down(c) else 1.0)])
	var ways := [-1.0, 1.0, -0.5, 0.5] if w > 8.0 else [-1.0, 1.0]
	for k in ways.size():
		var way: float = ways[k]
		var a := line[int(n * (0.1 + 0.3 * gen._chance(c.x + k, c.y, 130)))]
		var along := line[n] - a
		var side := along.orthogonal() * way * lerpf(0.5, 0.75, gen._chance(c.x + k, c.y, 131))
		var bow: float = (gen._chance(c.x + k, c.y, 132) - 0.5) * 0.3
		var arm := PackedVector2Array([a])
		var free := true
		for i in range(1, 11):
			var t := i / 10.0
			var p := a + along * (t + bow * sin(t * PI)) + side * (pow(t, 1.25) + bow * sin(t * TAU))
			arm.append(p)
			for o: Array in others:
				if Geometry2D.get_closest_point_to_segment(p, o[0], o[1]).distance_to(p) - 8.0 \
						< Geometry2D.get_closest_point_to_segment(p, line[0], line[n]).distance_to(p):
					free = false
		if free:
			for i in 10:
				_put(out, arm[i], arm[i + 1], [w * 0.42 + 0.6, w * 0.42 + 0.6], [0.0, 0.0], ARM)


# --- Asked for a column --------------------------------------------------------------


## The pieces of rivers that come within REACH of square `b` of B cells, or of a square of FINE cells with its middle in it.
func _near(b: Vector2i) -> Array:
	if _nears.has(b):
		return _nears[b]
	var out := []
	var mid := (Vector2(b) + Vector2(0.5, 0.5)) * B
	var c := Vector2i((mid / S).floor())
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			for s: PackedFloat32Array in segs(c + Vector2i(dx, dz)):
				var p := Geometry2D.get_closest_point_to_segment(mid, Vector2(s[0], s[1]), Vector2(s[2], s[3]))
				if p.distance_to(mid) < maxf(s[4], s[5]) + REACH + B * 0.71 + NEAR_MORE:
					out.append(s)
	_nears[b] = out
	return out


## Square `sq` of FINE cells of the world as `at` reads it: [the pieces whose bank may be the nearest to a column in it, the few
## a column is measured to, and where its four corners lie in the net before it is bent, x and z of each], or [] with none
## within REACH.
func _square(sq: Vector2i) -> Array:
	if _squares.has(sq):
		return _squares[sq]
	if _squares.size() > SQUARES:
		_squares.clear()
	var c := _corners(sq)
	var mx := (c[0] + c[2] + c[4] + c[6]) * 0.25
	var mz := (c[1] + c[3] + c[5] + c[7]) * 0.25
	var half := 0.0
	for k in range(0, 8, 2):
		half = maxf(half, Vector2(c[k] - mx, c[k + 1] - mz).length())
	var near := _near(Vector2i(floori(mx / B), floori(mz / B)))
	var far := PackedFloat32Array()
	var most := REACH + half
	for s: PackedFloat32Array in near:
		var ax := mx - s[0]
		var az := mz - s[1]
		var bx := s[2] - s[0]
		var bz := s[3] - s[1]
		var t := clampf((ax * bx + az * bz) / maxf(bx * bx + bz * bz, 1e-6), 0.0, 1.0)
		var d := sqrt((ax - bx * t) * (ax - bx * t) + (az - bz * t) * (az - bz * t))
		far.append(d - maxf(s[4], s[5]))
		most = minf(most, d - minf(s[4], s[5]) + half)
	var few := []
	most += half + 0.01
	for i in near.size():
		if far[i] <= most:
			few.append(near[i])
	var out := [] if few.is_empty() else [few, c]
	_squares[sq] = out
	return out


## Where the corners of square `sq` of FINE cells lie in the net before it is bent: x and z of the north-west one, the
## north-east, the south-west, the south-east.
func _corners(sq: Vector2i) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for k in 4:
		var x := (sq.x + (k & 1)) * FINE
		var z := (sq.y + (k >> 1)) * FINE
		out.append(x + BEND * _bend_x.get_noise_2d(x, z))
		out.append(z + BEND * _bend_z.get_noise_2d(x, z))
	return out


## Where point x, z lies in the net before it is bent: the noises are read at the corners of its square, between them the
## bend goes evenly.
func _unbent(x: float, z: float) -> Vector2:
	var sq := Vector2i(floori(x / FINE), floori(z / FINE))
	var c := _corners(sq)
	var u := x / FINE - sq.x
	var v := z / FINE - sq.y
	return Vector2(lerpf(lerpf(c[0], c[2], u), lerpf(c[4], c[6], u), v), lerpf(lerpf(c[1], c[3], u), lerpf(c[5], c[7], u), v))


## The river by column x, z, the one whose bank is nearest: [cells from its middle (INF for none within REACH of its bank),
## half its width there, its climb, its kind of water]; the answer is only to be read.
func at(x: int, z: int) -> PackedFloat32Array:
	var sq := Vector2i(x >> FINE_BITS, z >> FINE_BITS)
	var few: Array
	var c: PackedFloat64Array
	if apart:
		c = _corners(sq)
	else:
		if sq != _last:
			_lately = _square(sq)
			_last = sq
		if _lately.is_empty():
			return _none
		few = _lately[0]
		c = _lately[1]
	var u := x / FINE - sq.x
	var v := z / FINE - sq.y
	var px := lerpf(lerpf(c[0], c[2], u), lerpf(c[4], c[6], u), v)
	var pz := lerpf(lerpf(c[1], c[3], u), lerpf(c[5], c[7], u), v)
	if apart:
		few = _near(Vector2i(floori(px / B), floori(pz / B)))
	var best := REACH
	var far := INF
	var wide := 0.0
	var on := 0.0
	var of: PackedFloat32Array = _none
	for s: PackedFloat32Array in few:
		var ax := px - s[0]
		var az := pz - s[1]
		var bx := s[2] - s[0]
		var bz := s[3] - s[1]
		var t := clampf((ax * bx + az * bz) / maxf(bx * bx + bz * bz, 1e-6), 0.0, 1.0)
		var ex := ax - bx * t
		var ez := az - bz * t
		var d := sqrt(ex * ex + ez * ez)
		var r := s[4] + (s[5] - s[4]) * t
		if d - r < best:
			best = d - r
			far = d
			wide = r
			on = t
			of = s
	return _none if far == INF else PackedFloat32Array([far, wide, of[6] + (of[7] - of[6]) * on, of[8]])


## The running river's middle line nearest to point `p`: {"at": the point on it, "tangent": the way down it}, {} for none
## near. `own` true for the line of the piece whose water `p` is in (an arm's), else the nearest middle.
func line_by(p: Vector2, own := false) -> Dictionary:
	var q := _unbent(p.x, p.y)
	var best := INF
	var found := Vector2.ZERO
	var way := Vector2.ZERO
	for s: PackedFloat32Array in _near(Vector2i((q / B).floor())):
		if s[8] == OXBOW:
			continue
		var a := Vector2(s[0], s[1])
		var b := Vector2(s[2], s[3])
		var m := Geometry2D.get_closest_point_to_segment(q, a, b)
		var d := m.distance_to(q) - (maxf(s[4], s[5]) if own else 0.0)
		if d < best:
			best = d
			found = m
			way = b - a
	if best == INF:
		return {}
	# Back from the net to the world: the bend is taken off by turns.
	return {"at": _bent(found), "tangent": (_bent(found + way.normalized() * 2.0) - _bent(found - way.normalized() * 2.0)).normalized()}


## The point of the world that lies at point `q` of the net before it is bent.
func _bent(q: Vector2) -> Vector2:
	var p := q
	for i in 8:
		p += q - _unbent(p.x, p.y)
	return p
