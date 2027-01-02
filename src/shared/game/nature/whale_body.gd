extends RefCounted
## What of a whale (Whales, WhaleMoves) is solid to a boat and to a swimmer: its body and its flukes where they are as high as the one who meets them.
## One that dives deep under a keel, or holds its flukes up over the boat, is in nobody's way. Nothing stops a whale: what it meets
## is put off its side (Body._off_whales), a little each step, and it hurts nobody.

const Moves := preload("res://src/shared/game/nature/whale_moves.gd")

const PXU := 1.0 / 16.0
## By kind its body in pixels of the picture, drawn by these too (WhaleModel): [from the snout, half its width, how high its back and how deep
## its belly lie from the spine, how square it is (2 round)].
const RINGS := {
	"humpback": [[0, 1.6, 0.8, 1.0, 2.0], [2, 4.2, 1.6, 3.0, 2.2], [6, 6.6, 2.6, 5.6, 2.4], [12, 8.2, 3.8, 8.6, 2.5], [20, 9.8, 5.6, 11.2, 2.4],
		[30, 11.2, 7.6, 12.2, 2.2], [40, 11.2, 8.8, 11.6, 2.1], [50, 10.2, 8.8, 10.0, 2.0], [60, 8.3, 7.8, 7.8, 2.0],
		[70, 5.9, 6.2, 5.6, 2.0], [80, 3.6, 4.6, 3.8, 1.9], [88, 2.2, 3.3, 2.7, 1.8], [95, 1.5, 2.0, 1.7, 1.8], [100, 0.9, 0.9, 0.8, 2.0]],
	"sperm": [[0, 5.2, 5.6, 3.6, 3.4], [1.5, 7.2, 7.6, 5.2, 3.4], [8, 8.4, 9.0, 6.0, 3.2], [20, 9.2, 9.6, 6.8, 2.9], [32, 9.8, 9.4, 8.6, 2.5],
		[44, 10.4, 9.0, 10.4, 2.2], [56, 9.8, 8.8, 9.8, 2.0], [68, 8.2, 8.2, 8.0, 2.0], [80, 5.8, 6.6, 6.0, 2.0],
		[92, 3.4, 4.6, 4.0, 1.9], [102, 1.9, 2.8, 2.4, 1.8], [112, 0.1, 0.1, 0.1, 2.0]],
}
## And its flukes: half their spread, how long they are from their root, how thick.
const FLUKES := {"humpback": [18.5, 13.5, 1.1], "sperm": [18.0, 14.0, 1.1]}

## Stretches of the body its outline is laid through.
const STATIONS := 56

## By kind [half width, back, belly, how square] at each station.
static var _girths := {}


static func _girth(kind: String) -> PackedVector4Array:
	if not _girths.has(kind):
		var rings: Array = RINGS[kind]
		var out := PackedVector4Array()
		var i := 0
		for n in STATIONS + 1:
			var z: float = float(rings[-1][0]) * n / STATIONS
			while i < rings.size() - 2 and rings[i + 1][0] < z:
				i += 1
			var a: Array = rings[i]
			var b: Array = rings[i + 1]
			var f: float = (z - a[0]) / (b[0] - a[0])
			out.append(Vector4(lerpf(a[1], b[1], f), lerpf(a[2], b[2], f) + relief(kind, z, 0.0), lerpf(a[3], b[3], f), lerpf(a[4], b[4], f)))
		_girths[kind] = out
	return _girths[kind]


## How far the skin stands out from the smooth body at `z`, `w` round from the back (radians): the guard before the blowholes, the ridge
## along a humpback's snout, the knuckles down the stock of the tail.
static func relief(kind: String, z: float, w: float) -> float:
	var a := absf(wrapf(w, -PI, PI))
	if kind == "humpback":
		var out := 0.4 * exp(-pow(a / 0.14, 2.0)) * smoothstep(1.0, 4.0, z) * smoothstep(19.0, 15.0, z)
		out += 1.5 * exp(-pow(a / 0.34, 2.0)) * smoothstep(15.0, 18.0, z) * smoothstep(23.5, 20.0, z)
		return out + 0.8 * exp(-pow(a / 0.3, 2.0)) * smoothstep(70.0, 72.5, z) * smoothstep(95.0, 92.0, z) * (0.5 + 0.5 * cos((z - 72.6) * TAU / 3.2))
	return 1.0 * exp(-pow(a / 0.32, 2.0)) * smoothstep(81.0, 83.5, z) * smoothstep(106.0, 103.0, z) * (0.5 + 0.5 * cos((z - 83.5) * TAU / 2.5))


## How everything of the whale of course `w` is at its `age` (WhaleMoves.state, its heights from the water), worked out once for each age.
static func pose(w: Dictionary) -> Dictionary:
	if w.get("posed_at", NAN) != w.age:
		w.posed_at = w.age
		w.pose = Moves.state(w, w.age)
		w.edges = {}
	return w.pose


## How what stands at `p` over the sea (world units), `round_it` about it and from `low` to `high` over the water, must go to be out of the whales `near`
## (courses with their `age`): the farthest any of them asks for, ZERO for none.
static func off(near: Array, p: Vector2, round_it: float, low: float, high: float) -> Vector2:
	var most := Vector2.ZERO
	for w: Dictionary in near:
		var middle := Moves.ground(w, w.age * Moves.pace_of(w) - w.length * 0.5)
		if middle.distance_to(p) > w.length + round_it:
			continue
		for edge: PackedVector2Array in edges(w, low, high):
			var one := _off_edge(edge, p, round_it)
			if one.length_squared() > most.length_squared():
				most = one
		var flukes := _off_flukes(w, p, round_it, low, high)
		if flukes.length_squared() > most.length_squared():
			most = flukes
	return most


## The outlines over the sea of all that is of the body of the whale of course `w` between `low` and `high` over the water: one for each stretch of it
## that is there, kept while its age is the same.
static func edges(w: Dictionary, low: float, high: float) -> Array:
	var spine: PackedVector4Array = pose(w).spine
	var key := Vector2(low, high)
	if w.edges.has(key):
		return w.edges[key]
	var out := []
	w.edges[key] = out
	var way: Vector2 = w.pose.way
	var aside := way.orthogonal()
	var right := PackedVector2Array()
	var left := PackedVector2Array()
	var was := INF
	var last := Vector4.ZERO
	for n in STATIONS + 1:
		var f := float(n) / STATIONS
		var at := _station(w, spine, f, low, high)
		var along := Vector2(at.x, at.y).dot(way)
		if at.z <= 0.0 or along > was:
			if last.z > 0.0 and at.z <= 0.0:
				last = _brink(w, spine, f - 1.0 / STATIONS, f, low, high)
				_lay(right, left, last, aside, way * -last.w)
			_close(out, right, left)
		if at.z > 0.0:
			if right.is_empty():
				var first := _brink(w, spine, f, f - 1.0 / STATIONS, low, high) if n > 0 and last.z <= 0.0 else at
				_lay(right, left, first, aside, way * first.w)
			_lay(right, left, at, aside)
		was = along
		last = at
	if last.z > 0.0:
		_lay(right, left, last, aside, way * -last.w)
	_close(out, right, left)
	return out


## The body `f` of the way from its snout: [where what is met of it lies over the sea (x, y), half its width between `low` and `high`, how far its thickness reaches
## before and behind that as it stands steep].
static func _station(w: Dictionary, spine: PackedVector4Array, f: float, low: float, high: float) -> Vector4:
	var girth := _girth(w.kind)
	var g := girth[mini(int(f * STATIONS), STATIONS)].lerp(girth[mini(int(f * STATIONS) + 1, STATIONS)], fposmod(f * STATIONS, 1.0))
	var k: float = PXU * w.size
	var i := mini(int(f * (spine.size() - 1)), spine.size() - 2)
	var c := spine[i].lerp(spine[i + 1], f * (spine.size() - 1) - i)
	var ahead := spine[i] - spine[i + 1]
	var rises := ahead.y / maxf(Vector3(ahead.x, ahead.y, ahead.z).length(), 0.001)
	# Its rings stand across it: where it goes down, its back lies before its middle, where it comes up, behind.
	var upright := maxf(sqrt(1.0 - rises * rises), 0.3)
	var v := clampf(0.0, (low - c.y) / upright, (high - c.y) / upright)
	var by := Vector2(ahead.x, ahead.z).normalized() * (-rises * v)
	return Vector4(c.x + by.x, c.z + by.y, _wide(Vector4(g.x * k, g.y * k, g.z * k, g.w), v),
		(g.y + g.z) * 0.5 * k * maxf(absf(rises) - 0.7, 0.0) / 0.3)


## Where the body goes under between `wet`, where it is met, and `dry`, where it is not (shares of its length).
static func _brink(w: Dictionary, spine: PackedVector4Array, wet: float, dry: float, low: float, high: float) -> Vector4:
	for i in 4:
		var f := (wet + dry) * 0.5
		if _station(w, spine, f, low, high).z > 0.0:
			wet = f
		else:
			dry = f
	return _station(w, spine, wet, low, high)


static func _lay(right: PackedVector2Array, left: PackedVector2Array, at: Vector4, aside: Vector2, by := Vector2.ZERO) -> void:
	right.append(Vector2(at.x, at.y) + by + aside * at.z)
	left.append(Vector2(at.x, at.y) + by - aside * at.z)


## Puts the outline between the sides `right` and `left` into `out` and empties them for the next.
static func _close(out: Array, right: PackedVector2Array, left: PackedVector2Array) -> void:
	if right.size() > 1:
		var edge := right.duplicate()
		var other := left.duplicate()
		other.reverse()
		edge.append_array(other)
		out.append(edge)
	right.clear()
	left.clear()


static func _off_edge(edge: PackedVector2Array, p: Vector2, round_it: float) -> Vector2:
	var nearest := Vector2.INF
	var least := INF
	var a := edge[-1]
	for b in edge:
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		var d := q.distance_squared_to(p)
		if d < least:
			least = d
			nearest = q
		a = b
	var far := sqrt(least)
	var inside := Geometry2D.is_point_in_polygon(p, edge)
	if not inside and far >= round_it or far < 0.0001:
		return Vector2.ZERO
	return (nearest - p) / far * (far + round_it) if inside else (p - nearest) / far * (round_it - far)


## Off the flukes to the side one is the nearer to, never along before them.
static func _off_flukes(w: Dictionary, p: Vector2, round_it: float, low: float, high: float) -> Vector2:
	var s := pose(w)
	var tail: Vector4 = s.spine[-1]
	var d: Array = FLUKES[w.kind]
	var k: float = PXU * w.size
	if tail.y - d[2] * k >= high or tail.y + d[2] * k <= low:
		return Vector2.ZERO
	var to := p - Vector2(tail.x, tail.z)
	var aside: Vector2 = (s.way as Vector2).orthogonal()
	var far := to.dot(aside)
	var ahead := to.dot(s.way) / k
	# Swept back: the farther out, the farther behind their fore edge lies.
	var spread: float = d[0] * clampf((d[1] * 0.7 - ahead) / d[1], 0.0, 1.0) * k
	var deep := spread + round_it - absf(far)
	if spread <= 0.0 or ahead < -d[1] * 0.5 or deep <= 0.0:
		return Vector2.ZERO
	return aside * (signf(far) if far != 0.0 else 1.0) * deep


## Half the width of a body of `g` [half width, back, belly, how square] `v` up from its spine.
static func _wide(g: Vector4, v: float) -> float:
	var share := absf(v) / maxf(g.y if v > 0.0 else g.z, 0.001)
	return g.x * pow(1.0 - pow(share, g.w), 1.0 / g.w) if share < 1.0 else 0.0
