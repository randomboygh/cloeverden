extends RefCounted
## PROTOTYPE. The net of rivers of a world (setting nets 1): a node per square of S cells on land flows to its lowest
## neighbour, so streams join into rivers and every river ends in the sea or a lake. What a node carries is the rain of all
## above it, from which come a river's width, its arms, its oxbows and its delta. Any node is worked out from the noises
## alone, so every window of the world agrees.

const S := 144.0
const B := 32.0
## How much the fall of the land counts beside the valleys.
const VALLEY_FALL := 1.2
## Cells from a river's bank its valley reaches.
const REACH := 60.0
const RIVER := 0
const ARM := 1
const OXBOW := 2
const NONE := Vector2i(0x7fffffff, 0)

var gen
## The flow a stream starts to show at.
var source := 6.0
var n_rain: FastNoiseLite
var n_valley: FastNoiseLite
var n_wx: FastNoiseLite
var n_wz: FastNoiseLite
var _pos := {}
var _pot := {}
var _down := {}
var _q := {}
var _lev := {}
var _shown := {}
var _segs := {}
var _buckets := {}


func _init(g) -> void:
	gen = g
	if OS.has_environment("NET_SOURCE"):
		source = float(OS.get_environment("NET_SOURCE"))
	n_valley = g._noise(90, 1.0 / 2200.0, 2)
	n_wx = g._noise(91, 1.0 / 170.0, 2)
	n_wz = g._noise(92, 1.0 / 170.0, 2)
	n_rain = g._noise(93, 1.0 / 2400.0, 2)


func pos(c: Vector2i) -> Vector2:
	if not _pos.has(c):
		_pos[c] = Vector2(c.x + 0.15 + 0.7 * gen._chance(c.x, c.y, 94), c.y + 0.15 + 0.7 * gen._chance(c.x, c.y, 95)) * S
	return _pos[c]


## How high a node lies over the coast's level, in the noise's numbers; under zero in the sea.
func pot(c: Vector2i) -> float:
	if not _pot.has(c):
		var p := pos(c)
		gen.n_land.offset = Vector3.ZERO
		gen.n_mount.offset = Vector3.ZERO
		var v: float = gen.n_land.get_noise_2d(p.x, p.y) - gen.coast_level
		if v > 0.0:
			# Smoother inland, so few hollows hold a river back.
			var sum := 0.0
			for k in 8:
				var a := TAU * k / 8.0
				sum += gen.n_land.get_noise_2d(p.x + cos(a) * 260.0, p.y + sin(a) * 260.0) - gen.coast_level
			var far := smoothstep(0.02, 0.12, v)
			v = maxf(0.0005, lerpf(v, (v + sum) / 9.0, far * 0.9))
			v += 0.05 * far * smoothstep(0.1, 0.6, gen.n_mount.get_noise_2d(p.x, p.y))
			v += 0.012 * far * gen._chance(c.x, c.y, 96)
		_pot[c] = v
	return _pot[c]


## How far up a valley's side a node lies: 0 at its bottom, along the zero lines of a slow noise.
func valley(c: Vector2i) -> float:
	var p := pos(c)
	return absf(n_valley.get_noise_2d(p.x, p.y)) + VALLEY_FALL * maxf(-0.05, pot(c))


## The node this one flows to, NONE in the sea and in a hollow (a lake).
func down(c: Vector2i) -> Vector2i:
	if not _down.has(c):
		var best := NONE
		var low := pot(c)
		if low > 0.0:
			# Any lower neighbour takes the water down, so the one deepest in a valley is taken: streams gather there
			# and run long. Of a square's two diagonals one alone is a way, so no two rivers cross.
			var least := INF
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					var n := c + Vector2i(dx, dz)
					if n == c or pot(n) >= low:
						continue
					if dx != 0 and dz != 0:
						var sq := Vector2i(mini(c.x, n.x), mini(c.y, n.y))
						if (gen._chance(sq.x, sq.y, 99) < 0.5) != (dx == dz):
							continue
					var v := valley(n)
					if v < least:
						least = v
						best = n
			if best == NONE:
				for dz in range(-2, 3):
					for dx in range(-2, 3):
						var n := c + Vector2i(dx, dz)
						if pot(n) < low:
							low = pot(n)
							best = n
		_down[c] = best
	return _down[c]


func ups(c: Vector2i) -> Array:
	var out := []
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			var n := c + Vector2i(dx, dz)
			if n != c and pot(n) > pot(c) and down(n) == c:
				out.append(n)
	return out


## What a node carries: its own rain and that of all above it.
func carries(c: Vector2i) -> float:
	if not _q.has(c):
		var p := pos(c)
		var sum := 0.0
		if pot(c) > 0.0:
			sum = lerpf(0.45, 1.5, smoothstep(-0.5, 0.5, n_rain.get_noise_2d(p.x, p.y)))
		for u: Vector2i in ups(c):
			sum += carries(u)
		_q[c] = sum
	return _q[c]


## How many levels of a mountain the water has climbed there: never more than above it.
func climb(c: Vector2i) -> float:
	if not _lev.has(c):
		var v := 0.0
		if pot(c) > 0.0:
			var p := pos(c)
			v = gen.rise_at(floori(p.x), floori(p.y)) * gen.river_climb
			for u: Vector2i in ups(c):
				if shown(u):
					v = minf(v, climb(u))
		_lev[c] = v
	return _lev[c]


func _width(q: float) -> float:
	return clampf(0.2 + 2.2 * sqrt(maxf(0.0, q - source + 0.4)), 1.7, 22.0)


## Whether a stream runs from node `c`: enough land drains into it, a brook rises there in the mountains, or one comes down to it.
func shown(c: Vector2i) -> bool:
	if not _shown.has(c):
		var yes := false
		if pot(c) > 0.0:
			yes = carries(c) >= source or _brook(c)
			if not yes:
				for u: Vector2i in ups(c):
					if shown(u):
						yes = true
						break
		_shown[c] = yes
	return _shown[c]


func _brook(c: Vector2i) -> bool:
	var p := pos(c)
	return gen._chance(c.x, c.y, 89) < 0.7 and gen.n_mount.get_noise_2d(p.x, p.y) > 0.25 and gen.rise_at(floori(p.x), floori(p.y)) * gen.river_climb > 5.0


func _main_up(c: Vector2i) -> Vector2i:
	var best := NONE
	var most := 0.0
	for u: Vector2i in ups(c):
		if shown(u) and carries(u) >= most:
			most = carries(u)
			best = u
	return best


func _tangent(c: Vector2i) -> Vector2:
	var d := down(c)
	var u := _main_up(c)
	var a := pos(u) if u != NONE else pos(c)
	var b := pos(d) if d != NONE else pos(c)
	return (b - a) * (0.5 if u != NONE and d != NONE else 1.0)


## The pieces of the river from node `c` to the next: [ax, az, bx, bz, half-width a, b, climb a, b, kind] each.
func segs(c: Vector2i) -> Array:
	if _segs.has(c):
		return _segs[c]
	var out := []
	_segs[c] = out
	var q := carries(c)
	var d := down(c)
	if not shown(c):
		return out
	var p0 := pos(c)
	if d == NONE:
		# A hollow: a lake the rivers end in.
		var r := clampf(14.0 + 3.0 * sqrt(q), 14.0, 46.0)
		for k in 3:
			var a: float = TAU * gen._chance(c.x, c.y, 100 + k)
			_put(out, p0, p0 + Vector2.from_angle(a) * r * 1.1, r * 0.8, r * 0.5, climb(c), climb(c), OXBOW)
		return out
	var p1 := pos(d)
	var t0 := _tangent(c)
	var t1 := _tangent(d)
	var mine := _main_up(d) == c
	if not mine:
		t1 = (p1 - p0) * 0.6 + t1 * 0.35
	var to_sea := pot(d) <= 0.0
	if to_sea:
		t1 = p1 - p0
	var w0 := _width(q) if _main_up(c) != NONE else 1.3
	var w1 := _width(carries(d)) if mine and not to_sea else _width(q) * (1.35 if to_sea else 1.0)
	var c0 := climb(c)
	var c1 := 0.0 if to_sea else climb(d)
	var long := p0.distance_to(p1)
	# Meanders: wide slow rivers of the plain wind the most.
	var calm := 1.0 - smoothstep(0.5, 4.0, c0)
	var turns := clampf(roundf(long / (6.5 * _width(q) + 40.0)), 1.0, 4.0)
	var amp := calm * clampf(6.0 + 2.1 * _width(q), 0.0, 38.0) * (0.0 if to_sea else 1.0)
	var flip := 1.0 if gen._chance(c.x, c.y, 97) < 0.5 else -1.0
	var n := 8 + int(turns) * 5
	var line := PackedVector2Array()
	for i in n + 1:
		var t := i / float(n)
		var p := p0.cubic_interpolate(p1, p1 - 2.0 * t0, p0 + 2.0 * t1, t)
		var side := (p1 - p0).orthogonal().normalized()
		line.append(p + side * flip * amp * sin(t * PI * turns) * minf(1.0, 4.0 * minf(t, 1.0 - t)))
	var arms := to_sea and q >= 16.0
	for i in n:
		var t := i / float(n)
		var u := (i + 1) / float(n)
		_put(out, line[i], line[i + 1], lerpf(w0, w1, t), lerpf(w0, w1, u), lerpf(c0, c1, t), lerpf(c0, c1, u), RIVER)
	if arms:
		_delta(out, line, c, w1)
	elif calm > 0.6 and not to_sea:
		var x: float = gen._chance(c.x, c.y, 98)
		if q >= 12.0 and x < 0.5:
			_arm(out, line, c, w0, c0, c1, 1.0)
			if q >= 28.0 and x < 0.3:
				_arm(out, line, c, w0, c0, c1, -1.0)
		if q >= 8.0 and x > 0.3:
			_oxbow(out, line, c, w0, turns, flip, amp, c0, c1)
	return out


func _put(out: Array, a: Vector2, b: Vector2, wa: float, wb: float, ca: float, cb: float, kind: int) -> void:
	out.append(PackedFloat32Array([a.x, a.y, b.x, b.y, wa, wb, ca, cb, kind]))


## An arm that leaves the river and joins it again, with an island between.
func _arm(out: Array, line: PackedVector2Array, c: Vector2i, w: float, c0: float, c1: float, way: float) -> void:
	var n := line.size() - 1
	var from := 1 + int(gen._chance(c.x, c.y, 110) * n * 0.25)
	var to := n - 1 - int(gen._chance(c.x, c.y, 111) * n * 0.25)
	var off: float = (w * 1.7 + 9.0 + 14.0 * gen._chance(c.x, c.y, 112)) * way
	var thin: float = w * lerpf(0.3, 0.65, gen._chance(c.x, c.y, 113)) + 0.6
	var last := line[from]
	for i in range(from + 1, to + 1):
		var t := (i - from) / float(to - from)
		var side := (line[mini(i + 1, n)] - line[i - 1]).orthogonal().normalized()
		var p := line[i] + side * off * pow(sin(t * PI), 0.7)
		if i == to:
			p = line[i]
		_put(out, last, p, thin, thin, lerpf(c0, c1, (i - 1.0) / n), lerpf(c0, c1, float(i) / n), ARM)
		last = p


## A bend the river has left: a crescent of still water beside it, some with a narrow channel to it yet.
func _oxbow(out: Array, line: PackedVector2Array, c: Vector2i, w: float, turns: float, flip: float, amp: float, c0: float, c1: float) -> void:
	var n := line.size() - 1
	for k in int(turns):
		if gen._chance(c.x + k * 977, c.y, 120) > 0.6:
			continue
		var t := (k + 0.5) / turns
		var i := clampi(roundi(t * n), 1, n - 1)
		var along := (line[i + 1] - line[i - 1]).normalized()
		var bulge := (line[i] - (line[maxi(0, i - 3)] + line[mini(n, i + 3)]) * 0.5)
		var out_way := bulge.normalized() if bulge.length() > 0.5 else along.orthogonal()
		var r := clampf(w * 2.2 + 5.0, 9.0, 24.0)
		var mid := line[i] + out_way * (w + 7.0 + r * 0.35)
		var last := Vector2.INF
		for a in 8:
			var ang := lerpf(-1.9, 1.9, a / 7.0)
			var p := mid + out_way * cos(ang) * r + along * sin(ang) * r
			if last != Vector2.INF:
				var wide := w * 0.7 * sin(clampf(a / 8.0, 0.1, 0.9) * PI) + 0.9
				_put(out, last, p, wide, wide, lerpf(c0, c1, t), lerpf(c0, c1, t), OXBOW)
			elif gen._chance(c.x + k * 977, c.y, 121) < 0.4:
				_put(out, line[i], p, 1.0, 1.0, lerpf(c0, c1, t), lerpf(c0, c1, t), ARM)
			last = p


## The river parts into arms that reach the sea apart.
func _delta(out: Array, line: PackedVector2Array, c: Vector2i, w: float) -> void:
	var n := line.size() - 1
	var end := line[n]
	var ways := [-1.0, 1.0, -0.5, 0.5] if w > 8.0 else [-1.0, 1.0]
	for k in ways.size():
		var at := int(n * (0.12 + 0.3 * absf(ways[k]) * gen._chance(c.x + k, c.y, 130)))
		var a := line[at]
		var along := end - a
		var side: Vector2 = along.orthogonal() * ways[k] * 0.62
		var last := a
		for i in range(1, 9):
			var t := i / 8.0
			var p: Vector2 = a + along * t * 1.1 + side * pow(t, 1.25)
			_put(out, last, p, w * 0.42 + 0.6, w * 0.42 + 0.6, 0.0, 0.0, ARM)
			last = p


func _bucket(b: Vector2i) -> Array:
	if _buckets.has(b):
		return _buckets[b]
	if _buckets.size() > 20000:
		_buckets.clear()
	var out := []
	var mid := (Vector2(b) + Vector2(0.5, 0.5)) * B
	var c := Vector2i((mid / S).floor())
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			for s: PackedFloat32Array in segs(c + Vector2i(dx, dz)):
				var p := Geometry2D.get_closest_point_to_segment(mid, Vector2(s[0], s[1]), Vector2(s[2], s[3]))
				if p.distance_to(mid) < maxf(s[4], s[5]) + REACH + B * 0.71:
					out.append(s)
	_buckets[b] = out
	return out


## The river by column x, z: [cells from its middle (INF for none near), its half-width, climb, kind, way x, way z].
func at(x: int, z: int) -> PackedFloat32Array:
	var p := Vector2(x + 30.0 * n_wx.get_noise_2d(x, z), z + 30.0 * n_wz.get_noise_2d(x, z))
	var list := _bucket(Vector2i((p / B).floor()))
	var best := INF
	var d_best := INF
	var out := PackedFloat32Array([INF, 0.0, 0.0, 0.0, 0.0, 0.0])
	for s: PackedFloat32Array in list:
		var ax := p.x - s[0]
		var az := p.y - s[1]
		var bx := s[2] - s[0]
		var bz := s[3] - s[1]
		var t := clampf((ax * bx + az * bz) / maxf(bx * bx + bz * bz, 1e-6), 0.0, 1.0)
		var ex := ax - bx * t
		var ez := az - bz * t
		var d := sqrt(ex * ex + ez * ez)
		var r := s[4] + (s[5] - s[4]) * t
		if d - r < best:
			best = d - r
			out[0] = d
			out[1] = r
			out[2] = s[6] + (s[7] - s[6]) * t
			out[3] = s[8]
			out[4] = bx
			out[5] = bz
	return out
