extends RefCounted
## The bodies of the whales (Whales, whale.gdshader): a mesh of rings round a straight spine, in pixels of the picture, its colours in its
## vertices. The shader bends it along the spine it is given, turns its flippers and its flukes.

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
const AROUND := 28
const INK := {
	"humpback": [Color8(48, 61, 80), Color8(64, 81, 102), Color8(84, 105, 127), Color8(228, 235, 232), Color8(178, 198, 204), Color8(128, 152, 166)],
	"sperm": [Color8(66, 66, 74), Color8(85, 84, 92), Color8(108, 106, 112), Color8(214, 210, 202), Color8(170, 162, 156), Color8(142, 133, 131)],
}

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _i := PackedInt32Array()


static func build(kind: String) -> ArrayMesh:
	return new()._built(kind)


func _built(kind: String) -> ArrayMesh:
	var k: Dictionary = KINDS[kind]
	_body(kind, k)
	_back_fin(kind, k)
	for side in [1.0, -1.0]:
		_flipper(kind, k, side)
		_fluke(kind, k, side)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_TEX_UV] = _uv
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


static func roll(a: int, b: int) -> float:
	return (hash(Vector2i(a, b)) & 0xffff) / 65536.0


## Soft patches, 0..1.
static func _patches(x: float, y: float) -> float:
	var a := floori(x)
	var b := floori(y)
	var fx := smoothstep(0.0, 1.0, x - a)
	var fy := smoothstep(0.0, 1.0, y - b)
	return lerpf(lerpf(roll(a, b), roll(a + 1, b), fx), lerpf(roll(a, b + 1), roll(a + 1, b + 1), fx), fy)


func _put(p: Vector3, n: Vector3, c: Color, uv := Vector2.ZERO) -> int:
	_v.append(p)
	_n.append(n.normalized())
	_c.append(c)
	_uv.append(uv)
	return _v.size() - 1


func _quad(a: int, b: int, c: int, d: int) -> void:
	_i.append_array([a, b, c, a, c, d])


func _body(kind: String, k: Dictionary) -> void:
	var rows := int(k.length) + 1
	var at := func(z: float, j: int) -> Vector3:
		var r := ring_at(k.rings, z)
		var w := TAU * j / AROUND
		var c := cos(w)
		var s := sin(w)
		return Vector3(signf(s) * pow(absf(s), 2.0 / r.w) * r.x, signf(c) * pow(absf(c), 2.0 / r.w) * (r.y if c > 0.0 else r.z), z)
	for z in rows:
		for j in AROUND:
			var p: Vector3 = at.call(float(z), j)
			var along: Vector3 = at.call(z + 0.7, j) - at.call(z - 0.7, j)
			var round_: Vector3 = at.call(float(z), j + 1) - at.call(float(z), j - 1)
			var n := along.cross(round_)
			if n.dot(Vector3(p.x, p.y, 0.0)) < 0.0:
				n = -n
			if z == 0:
				n = Vector3(p.x * 0.3, p.y * 0.3, -2.0)
			_put(p, n, _skin(kind, k, z, j, p))
	# From the back down, so that what lies over the rest is drawn first.
	for h in AROUND / 2:
		for z in rows - 1:
			for side in 2:
				var j := h if side == 0 else AROUND - 1 - h
				var e := (j + 1) % AROUND
				_quad(z * AROUND + j, z * AROUND + e, (z + 1) * AROUND + e, (z + 1) * AROUND + j)
	var tip: int = _put(Vector3(0, -0.1, -0.7), Vector3.FORWARD, _c[0])
	for j in AROUND:
		_i.append_array([tip, (j + 1) % AROUND, j])


## The colour of the body at ring `z`, `j` round it from the back.
func _skin(kind: String, k: Dictionary, z: int, j: int, p: Vector3) -> Color:
	var ink: Array = INK[kind]
	var low := 1.0 - absf(j - AROUND / 2.0) / (AROUND / 2.0)
	var r := roll(z, j)
	var c: Color = ink[1]
	# Large mottled patches of the dark back.
	var patch := _patches(z / 11.0, absf(j - AROUND / 2.0) / 3.5 + (40.0 if j > AROUND / 2 else 0.0)) + (r - 0.5) * 0.14
	if patch < 0.36:
		c = ink[0]
	elif patch > 0.66:
		c = ink[2]
	if kind == "humpback":
		# The belly and the throat are pale, in a ragged border; the throat is folded.
		var border := 0.7 + 0.05 * sin(z * 0.31) + (roll(z / 2, 7) - 0.5) * 0.07 + (0.12 if z > 52 else 0.0) + (0.4 if z > 74 else 0.0)
		if low > border:
			c = ink[3] if r > 0.12 else ink[4]
			if z < 56 and z > 3 and j % 2 == 0:
				c = ink[5]
		elif low > border - 0.1 and r < 0.5:
			c = ink[5]
		elif z > 4 and z < 50 and low > 0.5 and j % 2 == 0:
			c = ink[0]
		# Knobs on the snout and along the jaw.
		if z < 21 and z % 4 == 1 and (j in [0, 3, AROUND - 3]) or z < 16 and z % 4 == 3 and (j in [8, AROUND - 8]):
			c = ink[5]
		# The mouth's line, down to the eye.
		if z > 1 and z < 22 and (j == 7 + int(z > 15) or j == AROUND - 7 - int(z > 15)):
			c = ink[0].darkened(0.35)
		# The eye.
		if z in [22, 23] and (j == 8 or j == AROUND - 8):
			c = Color8(12, 14, 18) if z == 22 else ink[4]
		# The blowholes.
		if z in [20, 21, 22] and (j == 1 or j == AROUND - 1):
			c = Color8(12, 14, 18)
		# Barnacles on the chin, an old scar or two on the back.
		if z < 7 and low > 0.5 and r < 0.2:
			c = ink[3]
		if z > 40 and z < 48 and j == 3 + (z - 40) / 3 or z > 73 and z < 79 and j == AROUND - 2 - (z - 73) / 2:
			c = ink[5]
	else:
		# Wrinkled from behind the head on, a white lip, pale scars on the square brow.
		if z > 34 and z < 104 and (z + int(3.0 * sin(j * 1.7))) % 5 == 0 and r < 0.7:
			c = ink[0]
		if z > 3 and z < 33 and (j == 9 or j == AROUND - 9):
			c = ink[3]
		elif z > 3 and z < 33 and low > 0.72:
			c = ink[4]
		elif low > 0.86 and z > 60 and z < 80 and r < 0.6:
			c = ink[5]
		if z < 14 and r < 0.05 or z < 24 and j > 2 and j < 7 and (z + j * 2) % 11 == 0:
			c = ink[5]
		if z in [36, 37] and (j == 8 or j == AROUND - 8):
			c = Color8(12, 14, 18) if z == 36 else ink[5]
		if z in [2, 3, 4] and j == AROUND - 2:
			c = Color8(16, 15, 18)
	return c


## A thin blade between the outlines `fore` and `aft` (each its points from the root to the tip), `thick` at its root; `paint` gives the
## colour of a point by its share from the root, from the fore edge, and whether it is the upper side.
func _blade(fore: Array, aft: Array, up: Vector3, thick: float, paint: Callable, uv: Callable, across := 6) -> void:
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
				_put(p + up * side * t * 0.5, up * side + edge, paint.call(a / (rows - 1.0), f, side > 0.0), uv.call(a / (rows - 1.0)))
		for a in rows - 1:
			for b in across:
				var i := first + a * (across + 1) + b
				var q := [i, i + 1, i + across + 2, i + across + 1]
				# Whichever way round shows its outer side.
				var n := (_v[q[2]] - _v[q[0]]).cross(_v[q[1]] - _v[q[0]])
				if n.dot(up * side) < 0.0:
					q.reverse()
				_quad(q[0], q[1], q[2], q[3])


func _back_fin(kind: String, k: Dictionary) -> void:
	var ink: Array = INK[kind]
	var d: Array = k.fin
	var fore := []
	var aft := []
	for a in 6:
		var f := a / 5.0
		var root: float = ring_at(k.rings, lerpf(d[0], d[1], f)).y
		var y := lerpf(ring_at(k.rings, d[0]).y - 1.0, ring_at(k.rings, d[1]).y + d[2], 1.0 - pow(1.0 - f, 1.6))
		fore.append(Vector3(0, y, lerpf(d[0], d[1] - 0.6, pow(f, 0.8))))
		aft.append(Vector3(0, y if a == 5 else lerpf(root - 1.0, y, f), lerpf(d[1] - 1.5, d[1], f * f)))
	_blade(fore, aft, Vector3.RIGHT, 2.6, func(a: float, _b: float, _u: bool) -> Color: return ink[2] if a > 0.75 else ink[1],
		func(_a: float) -> Vector2: return Vector2.ZERO)


func _flipper(kind: String, k: Dictionary, side: float) -> void:
	var ink: Array = INK[kind]
	var d: Array = k.flipper
	var rows := int(d[3]) + 1
	var fore := []
	var aft := []
	for a in rows:
		var f := a / (rows - 1.0)
		var wide := lerpf(d[4], d[5], f) * (sqrt(maxf(1.0 - pow(maxf(f - 0.8, 0.0) / 0.2, 2.0), 0.0)) if f > 0.8 else 1.0)
		wide *= 0.8 + 0.2 * minf(f * 6.0, 1.0)
		# The knobs along its fore edge.
		var knob := 0.6 * maxf(sin(a * 1.5), 0.0) if kind == "humpback" else 0.0
		var x: float = side * (d[0] + a)
		var bow := sin(f * PI) * 1.8
		fore.append(Vector3(x, d[1], d[2] - wide * 0.45 - knob - bow))
		aft.append(Vector3(x, d[1], d[2] + wide * 0.55 - bow))
	var paint := func(a: float, b: float, upper: bool) -> Color:
		if kind != "humpback":
			return ink[2] if b < 0.25 else ink[1]
		var r := roll(int(a * 40.0), int(b * 6.0) + (100 if upper else 200))
		if upper and a < 0.3 and r < 1.0 - a * 3.0:
			return ink[1]
		if b > 0.8 and r < 0.6:
			return ink[5]
		return ink[4] if r < 0.12 else ink[3]
	_blade(fore, aft, Vector3.UP, 3.0, paint, func(a: float) -> Vector2: return Vector2(a, side))


func _fluke(kind: String, k: Dictionary, side: float) -> void:
	var ink: Array = INK[kind]
	var d: Array = k.fluke
	var rows := int(d[1]) + 1
	var fore := []
	var aft := []
	for a in rows:
		var f := a / (rows - 1.0)
		var x: float = side * f * d[1]
		var lead: float = d[0] + 11.0 * pow(f, 1.25)
		var trail: float = d[0] + 9.0 + d[2] * sin(minf(f * 2.4, 1.0) * PI * 0.5) - 1.2 * sin(f * PI) + 1.6 * f * f
		fore.append(Vector3(x, 0.0, lead))
		aft.append(Vector3(x, 0.0, maxf(trail, lead)))
	var paint := func(a: float, b: float, upper: bool) -> Color:
		var r := roll(int(a * 20.0) + int(side) * 50, int(b * 6.0) + 300)
		if upper or kind != "humpback":
			return ink[2] if b > 0.8 else (ink[0] if r < 0.2 else ink[1])
		# Beneath they are white, with a dark rim: each whale is known by it.
		if b > 0.82 or b < 0.12 or a < 0.1 or a > 0.93:
			return ink[0]
		return ink[4] if r < 0.18 else (ink[1] if r > 0.93 else ink[3])
	_blade(fore, aft, Vector3.UP, 2.2, paint, func(a: float) -> Vector2: return Vector2(a, 2.0))
