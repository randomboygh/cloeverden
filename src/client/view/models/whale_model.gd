extends RefCounted
## The bodies of the whales (Whales, whale.gdshader): a mesh of rings round a straight spine, in pixels of the picture, its colours a skin
## (assets/whale_<kind>.png, tools/art/whales/make_skins.py). The shader bends it along the spine it is given, turns its flippers and
## its flukes.

## How a kind is built. `rings`: [from the snout, half its width, how high its back and how deep its belly lie from the spine, how
## square it is (2 round)]. `fin`: the fin on its back [from, to, height]. `flipper`: [shoulder aside, up, from the snout, length, width at
## the shoulder, at the tip]. `fluke`: [from the snout, half its spread, how deep it is cut].
const KINDS := {
	"humpback": {
		"length": 100.0,
		"rings": [[0, 1.6, 0.8, 1.0, 2.0], [2, 4.2, 1.6, 3.0, 2.2], [6, 6.6, 2.6, 5.6, 2.4], [12, 8.2, 3.8, 8.6, 2.5], [20, 9.8, 5.6, 11.2, 2.4],
			[30, 11.2, 7.6, 12.2, 2.2], [40, 11.2, 8.8, 11.6, 2.1], [50, 10.2, 8.8, 10.0, 2.0], [60, 8.3, 7.8, 7.8, 2.0],
			[70, 5.9, 6.2, 5.6, 2.0], [80, 3.6, 4.6, 3.8, 1.9], [88, 2.2, 3.3, 2.7, 1.8], [95, 1.5, 2.0, 1.7, 1.8], [100, 0.9, 0.9, 0.8, 2.0]],
		"fin": [59.0, 70.0, 4.6],
		"flipper": [9.0, -6.5, 27.0, 31.0, 8.0, 3.6],
		"fluke": [91.0, 18.5, 4.0],
	},
	"sperm": {
		"length": 112.0,
		"rings": [[0, 5.2, 5.6, 3.6, 3.4], [1.5, 7.2, 7.6, 5.2, 3.4], [8, 8.4, 9.0, 6.0, 3.2], [20, 9.2, 9.6, 6.8, 2.9], [32, 9.8, 9.4, 8.6, 2.5],
			[44, 10.4, 9.0, 10.4, 2.2], [56, 9.8, 8.8, 9.8, 2.0], [68, 8.2, 8.2, 8.0, 2.0], [80, 5.8, 6.6, 6.0, 2.0],
			[92, 3.4, 4.6, 4.0, 1.9], [102, 1.9, 2.8, 2.4, 1.8], [112, 0.9, 1.0, 0.9, 2.0]],
		"fin": [68.0, 82.0, 2.6],
		"flipper": [8.6, -5.0, 38.0, 13.0, 8.0, 5.0],
		"fluke": [102.0, 17.0, 2.5],
	},
}
const SKINS := {"humpback": preload("res://assets/whale_humpback.png"), "sperm": preload("res://assets/whale_sperm.png")}
## Points round the body, and pixels from one ring of it to the next.
const AROUND := 40
const RING := 2.0
## The skin's rows: those of the body, then a strip each of STRIP rows: the flippers above and beneath, the flukes above and beneath.
const ROWS := 640.0
const BODY_ROWS := 384.0
const STRIP := 64.0

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _uv := PackedVector2Array()
var _part := PackedVector2Array()
var _i := PackedInt32Array()


static func build(kind: String) -> ArrayMesh:
	return new()._built(kind)


func _built(kind: String) -> ArrayMesh:
	var k: Dictionary = KINDS[kind]
	_body(k)
	_back_fin(k)
	for side in [1.0, -1.0]:
		_flipper(kind, k, side)
		_fluke(k, side)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_TEX_UV2] = _part
	a[Mesh.ARRAY_INDEX] = _i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## [half width, back, belly, squareness] at `z`, smooth between the rings.
static func ring_at(rings: Array, z: float) -> Vector4:
	var i := 0
	while i < rings.size() - 2 and rings[i + 1][0] < z:
		i += 1
	var a: Array = rings[maxi(i - 1, 0)]
	var b: Array = rings[i]
	var c: Array = rings[i + 1]
	var d: Array = rings[mini(i + 2, rings.size() - 1)]
	var f := clampf((z - b[0]) / float(c[0] - b[0]), 0.0, 1.0)
	var out := Vector4.ZERO
	for j in 4:
		out[j] = cubic_interpolate_in_time(b[j + 1], c[j + 1], a[j + 1], d[j + 1], f, float(c[0] - b[0]), float(a[0] - b[0]) - 0.001, float(d[0] - b[0]) + 0.001)
	return out


## `part` as whale.gdshader's UV2.
func _put(p: Vector3, n: Vector3, uv: Vector2, part := Vector2.ZERO) -> int:
	_v.append(p)
	_n.append(n.normalized())
	_uv.append(uv)
	_part.append(part)
	return _v.size() - 1


func _quad(a: int, b: int, c: int, d: int) -> void:
	_i.append_array([a, b, c, a, c, d])


func _body(k: Dictionary) -> void:
	var rows := int(k.length / RING) + 1
	var at := func(z: float, j: int) -> Vector3:
		var r := ring_at(k.rings, z)
		var w := TAU * j / AROUND
		var c := cos(w)
		var s := sin(w)
		return Vector3(signf(s) * pow(absf(s), 2.0 / r.w) * r.x, signf(c) * pow(absf(c), 2.0 / r.w) * (r.y if c > 0.0 else r.z), z)
	for i in rows:
		# The rings lie closer at the snout, which is round.
		var z: float = i * RING if i > 2 else [0.0, 0.8, 2.2][i]
		# (The first point round once more at the end: the skin's rows run on there.)
		for j in AROUND + 1:
			var p: Vector3 = at.call(z, j)
			var along: Vector3 = at.call(z + 0.7, j) - at.call(z - 0.7, j)
			var n := along.cross(at.call(z, j + 1) - at.call(z, j - 1))
			if n.dot(Vector3(p.x, p.y, 0.0)) < 0.0:
				n = -n
			if i == 0:
				n = Vector3(p.x * 0.3, p.y * 0.3, -2.0)
			_put(p, n, Vector2(z / k.length, j / float(AROUND) * BODY_ROWS / ROWS))
	var wide := AROUND + 1
	# From the back down, so that what lies over the rest is drawn first.
	for h in AROUND / 2:
		for i in rows - 1:
			for side in 2:
				var j := h if side == 0 else AROUND - 1 - h
				_quad(i * wide + j, i * wide + j + 1, (i + 1) * wide + j + 1, (i + 1) * wide + j)
	var tip := _put(Vector3(0, -0.1, -0.7), Vector3.FORWARD, Vector2.ZERO)
	for j in AROUND:
		_i.append_array([tip, j + 1, j])


## A thin blade between the outlines `fore` and `aft` (each its points from the root to the tip), `thick` at its root; `skin` gives the
## skin's point by the share from the root, from the fore edge, and whether it is the upper side; `part` as _put's by the first.
func _blade(fore: Array, aft: Array, up: Vector3, thick: float, skin: Callable, part: Callable, across := 6) -> void:
	var rows := fore.size()
	for side in [1.0, -1.0]:
		var first := _v.size()
		for a in rows:
			for b in across + 1:
				var f := float(b) / across
				var p: Vector3 = (fore[a] as Vector3).lerp(aft[a], f)
				var t := thick * (1.0 - 0.75 * a / (rows - 1.0)) * sqrt(maxf(sin(PI * clampf(f * 0.86 + 0.06, 0.0, 1.0)), 0.0))
				if a == rows - 1:
					t = 0.0
				var edge: Vector3 = (aft[a] as Vector3 - fore[a]).normalized() * (f - 0.4) * 0.9
				_put(p + up * side * t * 0.5, up * side + edge, skin.call(a / (rows - 1.0), f, side > 0.0), part.call(a / (rows - 1.0)))
		for a in rows - 1:
			for b in across:
				var i := first + a * (across + 1) + b
				var q := [i, i + 1, i + across + 2, i + across + 1]
				# Whichever way round shows its outer side.
				var n := (_v[q[2]] - _v[q[0]]).cross(_v[q[1]] - _v[q[0]])
				if n.dot(up * side) < 0.0:
					q.reverse()
				_quad(q[0], q[1], q[2], q[3])


## The skin's point on strip `n` (0 the flippers', 2 the flukes'; the next one their underside).
static func _on_strip(n: int, a: float, b: float, upper: bool) -> Vector2:
	return Vector2(lerpf(0.002, 0.998, a), (BODY_ROWS + STRIP * (n + (0.0 if upper else 1.0)) + lerpf(1.5, STRIP - 1.5, b)) / ROWS)


func _back_fin(k: Dictionary) -> void:
	var d: Array = k.fin
	var fore := []
	var aft := []
	var rows := 9
	for a in rows:
		var f := a / (rows - 1.0)
		var root: float = ring_at(k.rings, lerpf(d[0], d[1], f)).y
		var y := lerpf(ring_at(k.rings, d[0]).y - 1.0, ring_at(k.rings, d[1]).y + d[2], 1.0 - pow(1.0 - f, 1.6))
		fore.append(Vector3(0, y, lerpf(d[0], d[1] - 0.6, pow(f, 0.8))))
		aft.append(Vector3(0, y if a == rows - 1 else lerpf(root - 1.0, y, f), lerpf(d[1] - 1.5, d[1], f * f)))
	_blade(fore, aft, Vector3.RIGHT, 2.6,
		func(a: float, b: float, u: bool) -> Vector2: return Vector2(lerpf(d[0], d[1], b) / k.length, (0.02 + 0.06 * a if u else 0.98 - 0.06 * a) * BODY_ROWS / ROWS),
		func(_a: float) -> Vector2: return Vector2.ZERO)


func _flipper(kind: String, k: Dictionary, side: float) -> void:
	var d: Array = k.flipper
	var rows := int(d[3]) * 2 + 1
	var fore := []
	var aft := []
	for a in rows:
		var f := a / (rows - 1.0)
		var wide := lerpf(d[4], d[5], f) * (sqrt(maxf(1.0 - pow(maxf(f - 0.8, 0.0) / 0.2, 2.0), 0.0)) if f > 0.8 else 1.0)
		wide *= 0.8 + 0.2 * minf(f * 6.0, 1.0)
		# The knobs along its fore edge.
		var knob := 0.65 * maxf(sin(a * 0.75), 0.0) if kind == "humpback" else 0.0
		var x: float = side * (d[0] + f * d[3])
		var bow := sin(f * PI) * 1.8
		fore.append(Vector3(x, d[1], d[2] - wide * 0.45 - knob - bow))
		aft.append(Vector3(x, d[1], d[2] + wide * 0.55 - bow))
	_blade(fore, aft, Vector3.UP, 3.0, func(a: float, b: float, u: bool) -> Vector2: return _on_strip(0, a, b, u),
		func(a: float) -> Vector2: return Vector2(a, side))


func _fluke(k: Dictionary, side: float) -> void:
	var d: Array = k.fluke
	var rows := int(d[1]) * 2 + 1
	var fore := []
	var aft := []
	for a in rows:
		var f := a / (rows - 1.0)
		var x: float = side * f * d[1]
		var lead: float = d[0] + 11.0 * pow(f, 1.25)
		var trail: float = d[0] + 9.0 + d[2] * sin(minf(f * 2.4, 1.0) * PI * 0.5) - 1.2 * sin(f * PI) + 1.6 * f * f
		fore.append(Vector3(x, 0.0, lead))
		aft.append(Vector3(x, 0.0, maxf(trail, lead)))
	_blade(fore, aft, Vector3.UP, 2.2, func(a: float, b: float, u: bool) -> Vector2: return _on_strip(2, a, b, u),
		func(a: float) -> Vector2: return Vector2(a, 2.0))
