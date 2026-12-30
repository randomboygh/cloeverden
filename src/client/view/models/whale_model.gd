extends RefCounted
## The bodies of the whales (Whales, whale.gdshader): a mesh of rings round a straight spine, in pixels of the picture, its colours a skin
## (assets/whale_<kind>.png, tools/art/whales/make_skins.py). The shader bends it along the spine it is given, turns its flippers and
## its flukes.

## How a kind is built. `rings`: [from the snout, half its width, how high its back and how deep its belly lie from the spine, how
## square it is (2 round)]. `fin`: the fin on its back [from, to, height]. `flipper`: [shoulder aside, up, from the snout, length, width at
## the shoulder, at the tip]. `fluke`: [from the snout, half its spread, how deep it is cut].
## `hole`: where it blows [from the snout, how far round from the back (turns)].
const KINDS := {
	"humpback": {
		"length": 100.0,
		"rings": [[0, 1.6, 0.8, 1.0, 2.0], [2, 4.2, 1.6, 3.0, 2.2], [6, 6.6, 2.6, 5.6, 2.4], [12, 8.2, 3.8, 8.6, 2.5], [20, 9.8, 5.6, 11.2, 2.4],
			[30, 11.2, 7.6, 12.2, 2.2], [40, 11.2, 8.8, 11.6, 2.1], [50, 10.2, 8.8, 10.0, 2.0], [60, 8.3, 7.8, 7.8, 2.0],
			[70, 5.9, 6.2, 5.6, 2.0], [80, 3.6, 4.6, 3.8, 1.9], [88, 2.2, 3.3, 2.7, 1.8], [95, 1.5, 2.0, 1.7, 1.8], [100, 0.9, 0.9, 0.8, 2.0]],
		"fin": [59.0, 70.0, 4.6],
		"flipper": [9.0, -6.5, 27.0, 31.0, 8.0, 3.6],
		"fluke": [91.0, 18.5, 4.0],
		"hole": [20.3, 0.0],
	},
	"sperm": {
		"length": 112.0,
		"rings": [[0, 5.2, 5.6, 3.6, 3.4], [1.5, 7.2, 7.6, 5.2, 3.4], [8, 8.4, 9.0, 6.0, 3.2], [20, 9.2, 9.6, 6.8, 2.9], [32, 9.8, 9.4, 8.6, 2.5],
			[44, 10.4, 9.0, 10.4, 2.2], [56, 9.8, 8.8, 9.8, 2.0], [68, 8.2, 8.2, 8.0, 2.0], [80, 5.8, 6.6, 6.0, 2.0],
			[92, 3.4, 4.6, 4.0, 1.9], [102, 1.9, 2.8, 2.4, 1.8], [112, 0.1, 0.1, 0.1, 2.0]],
		"fin": [68.0, 82.0, 2.6],
		"flipper": [8.6, -5.0, 38.0, 13.0, 8.0, 5.0],
		"fluke": [102.0, 17.0, 2.5],
		"hole": [3.4, -0.05],
	},
}
const SKINS := {"humpback": "res://assets/whale_humpback.png", "sperm": "res://assets/whale_sperm.png"}
## The knobs on a humpback's head, each with a hair in it: [from the snout, how far round from the back (turns, its right above 0), radius].
## The skin has them painted at the same places.
const KNOBS := {
	"humpback": [[2.6, 0.0, 0.75], [5.4, 0.0, 0.85], [8.4, 0.0, 0.9], [11.6, 0.0, 0.85], [14.8, 0.0, 0.7],
		[3.0, 0.16, 0.7], [5.6, 0.19, 0.8], [8.6, 0.2, 0.85], [11.8, 0.195, 0.85], [15.0, 0.19, 0.75], [18.0, 0.19, 0.65],
		[3.0, -0.16, 0.7], [5.6, -0.19, 0.8], [8.6, -0.2, 0.85], [11.8, -0.195, 0.85], [15.0, -0.19, 0.75], [18.0, -0.19, 0.65],
		[7.0, 0.1, 0.6], [10.2, 0.11, 0.65], [7.0, -0.1, 0.6], [10.2, -0.11, 0.65],
		[2.2, 0.32, 0.75], [4.8, 0.325, 0.85], [7.8, 0.32, 0.85], [11.0, 0.315, 0.8], [14.4, 0.31, 0.7],
		[2.2, -0.32, 0.75], [4.8, -0.325, 0.85], [7.8, -0.32, 0.85], [11.0, -0.315, 0.8], [14.4, -0.31, 0.7]],
}
## Points round the body, and pixels from one ring of it to the next.
const AROUND := 52
const RING := 1.25
## The skin's rows: those of the body, then two rows of two pictures each: the flippers above and beneath, the flukes above and beneath.
const ROWS := 1024.0
const BODY_ROWS := 768.0
const STRIP := 128.0
## Added to `part`'s y: the outline, the same faces turned inside out (whale.gdshader moves them a pixel out).
const OUTLINE := 10.0

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _uv := PackedVector2Array()
var _part := PackedVector2Array()
var _i := PackedInt32Array()
## The points of its body, ring by ring, and what is still to do for the mesh (work): a phone would stand still for half a second
## with all of it in one frame.
var _at := PackedVector3Array()
var _left: Array[Callable] = []
var _done := 0
## By kind, the mesh and the skin once they are made.
static var _meshes := {}
static var _skins := {}


static func build(kind: String) -> ArrayMesh:
	if not _meshes.has(kind):
		new(kind).work(INF)
	return _meshes[kind]


## Whether the mesh of `kind` is made already.
static func is_built(kind: String) -> bool:
	return _meshes.has(kind)


## The skin of `kind` with its smaller copies (the import makes none).
static func skin_of(kind: String) -> Texture2D:
	if not _skins.has(kind):
		var img: Image = (load(SKINS[kind]) as Texture2D).get_image()
		img.generate_mipmaps()
		_skins[kind] = ImageTexture.create_from_image(img)
	return _skins[kind]


## Gives `mat` (whale.gdshader) what is a whale's of `kind`, `size` times the first one, for good.
static func dress(mat: ShaderMaterial, kind: String, size: float) -> void:
	var k: Dictionary = KINDS[kind]
	mat.set_shader_parameter("skin", skin_of(kind))
	mat.set_shader_parameter("length_px", k.length)
	mat.set_shader_parameter("size", size)
	mat.set_shader_parameter("seen", 4.4 * sqrt(size))
	mat.set_shader_parameter("shoulder", Vector3(k.flipper[0], k.flipper[1], k.flipper[2]))
	mat.set_shader_parameter("fluke_at", k.fluke[0] + 3.0)


## The mesh of `kind`, made by `work`.
func _init(kind: String) -> void:
	var k: Dictionary = KINDS[kind]
	_plan_body(kind, k)
	_left.append(_back_fin.bind(k))
	for side: float in [1.0, -1.0]:
		_left.append(_flipper.bind(kind, k, side))
		_left.append(_fluke.bind(k, side))
	for d: Array in KNOBS.get(kind, []):
		_left.append(_knob.bind(kind, k, d))
	_left.append(_outline.bind(kind))


## Goes on with the mesh for about `most` milliseconds; true once it is made.
func work(most: float) -> bool:
	var from := Time.get_ticks_usec()
	while _done < _left.size():
		_left[_done].call()
		_done += 1
		if Time.get_ticks_usec() - from > most * 1000.0:
			break
	return _done >= _left.size()


func _finish(kind: String) -> void:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_TEX_UV2] = _part
	a[Mesh.ARRAY_INDEX] = _i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_meshes[kind] = m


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


## Where a whale of `kind`, `size` times the first one, blows, with its spine in `spine` (WhaleMoves.state) going `way`.
static func hole_at(kind: String, spine: PackedVector4Array, way: Vector2, size: float) -> Vector3:
	var h: Array = KINDS[kind].hole
	var k: float = h[0] / KINDS[kind].length * (spine.size() - 1)
	var i := mini(int(k), spine.size() - 2)
	var a := Vector3(spine[i].x, spine[i].y, spine[i].z)
	var b := Vector3(spine[i + 1].x, spine[i + 1].y, spine[i + 1].z)
	var ahead := (a - b).normalized()
	var right := Vector3(-way.y, 0.0, way.x)
	var p := skin_at(kind, h[0], h[1] * TAU)
	return a.lerp(b, k - i) + (right * p.x + right.cross(ahead) * p.y) * size / 16.0


## Where the hind edge of its flukes is now, `f` of the way from the tail's middle to a tip (below 0 its left one); `fluke` as WhaleMoves.state
## tells it. The same way as whale.gdshader bends it.
static func fluke_at(kind: String, spine: PackedVector4Array, way: Vector2, fluke: Vector2, size: float, f: float) -> Vector3:
	var k: Dictionary = KINDS[kind]
	var d: Array = k.fluke
	var root: float = d[0] + 3.0
	var at := Vector2(fluke.y * f * f, _trail(d, absf(f)) - root).rotated(fluke.x)
	var z := at.y + root
	var n := spine.size() - 1
	var g := clampf(z / k.length, 0.0, 1.0) * n
	var i := mini(int(g), n - 1)
	var from := spine[i]
	var to := spine[i + 1]
	var ahead := Vector3(from.x - to.x, from.y - to.y, from.z - to.z).normalized()
	var right := Vector3(-way.y, 0.0, way.x)
	right = (right - ahead * right.dot(ahead)).normalized()
	var p := from.lerp(to, g - i)
	var turned := Vector2(f * d[1], at.x).rotated(p.w)
	return Vector3(p.x, p.y, p.z) + (right * turned.x + right.cross(ahead) * turned.y - ahead * maxf(z - k.length, 0.0)) * size / 16.0


## How far from the snout the flukes' hind edge is, `f` of the way to a tip.
static func _trail(d: Array, f: float) -> float:
	return d[0] + 9.0 + d[2] * sin(minf(f * 2.4, 1.0) * PI * 0.5) - 1.2 * sin(f * PI) + 1.6 * f * f


## `part` as whale.gdshader's UV2.
func _put(p: Vector3, n: Vector3, uv: Vector2, part := Vector2.ZERO) -> int:
	_v.append(p)
	_n.append(n.normalized())
	_uv.append(uv)
	_part.append(part)
	return _v.size() - 1


func _quad(a: int, b: int, c: int, d: int) -> void:
	_i.append_array([a, b, c, a, c, d])


## How far the skin stands out from the smooth body at `z`, `w` round from the back (radians): the guard before the blowholes, the ridge
## along a humpback's snout, the knuckles down the stock of the tail.
static func relief(kind: String, z: float, w: float) -> float:
	var a := absf(wrapf(w, -PI, PI))
	if kind == "humpback":
		var out := 0.4 * exp(-pow(a / 0.14, 2.0)) * smoothstep(1.0, 4.0, z) * smoothstep(19.0, 15.0, z)
		out += 1.5 * exp(-pow(a / 0.34, 2.0)) * smoothstep(15.0, 18.0, z) * smoothstep(23.5, 20.0, z)
		return out + 0.8 * exp(-pow(a / 0.3, 2.0)) * smoothstep(70.0, 72.5, z) * smoothstep(95.0, 92.0, z) * (0.5 + 0.5 * cos((z - 72.6) * TAU / 3.2))
	return 1.0 * exp(-pow(a / 0.32, 2.0)) * smoothstep(81.0, 83.5, z) * smoothstep(106.0, 103.0, z) * (0.5 + 0.5 * cos((z - 83.5) * TAU / 2.5))


static func skin_at(kind: String, z: float, w: float) -> Vector3:
	var r := ring_at(KINDS[kind].rings, z)
	var c := cos(w)
	var s := sin(w)
	var p := Vector2(signf(s) * pow(absf(s), 2.0 / r.w) * r.x, signf(c) * pow(absf(c), 2.0 / r.w) * (r.y if c > 0.0 else r.z))
	p += p.normalized() * relief(kind, z, w)
	return Vector3(p.x, p.y, z)


## The body's work, ring by ring: its points, how they are turned, then the faces between them.
func _plan_body(kind: String, k: Dictionary) -> void:
	var rows := int(k.length / RING) + 1
	# The rings lie closer at the snout, which is round.
	var zs := PackedFloat32Array([0.0, 0.35])
	for i in range(1, rows):
		zs.append(minf(i * RING, k.length))
	rows = zs.size()
	for z in zs:
		_left.append(_ring_points.bind(kind, z))
	for i in rows:
		_left.append(_ring_turned.bind(i, rows, float(k.length)))
	for h in AROUND / 2:
		_left.append(_strip_faces.bind(h, rows))
	_left.append(_snout)


func _ring_points(kind: String, z: float) -> void:
	# (The first point round once more at the end: the skin's rows run on there.)
	for j in AROUND + 1:
		_at.append(skin_at(kind, z, TAU * j / AROUND))


func _ring_turned(i: int, rows: int, long: float) -> void:
	var wide := AROUND + 1
	for j in wide:
		var p := _at[i * wide + j]
		var along := _at[mini(i + 1, rows - 1) * wide + j] - _at[maxi(i - 1, 0) * wide + j]
		var n := along.cross(_at[i * wide + (j + 1) % AROUND] - _at[i * wide + (j + AROUND - 1) % AROUND])
		if n.dot(Vector3(p.x, p.y, 0.0)) < 0.0:
			n = -n
		if i == 0:
			n = Vector3(p.x * 0.3, p.y * 0.3, -2.0)
		_put(p, n, Vector2(p.z / long, j / float(AROUND) * BODY_ROWS / ROWS))


## The faces along the body `h` strips from the back: laid from the back down, so that what lies over the rest is drawn first.
func _strip_faces(h: int, rows: int) -> void:
	var wide := AROUND + 1
	for i in rows - 1:
		for side in 2:
			var j := h if side == 0 else AROUND - 1 - h
			_quad(i * wide + j, i * wide + j + 1, (i + 1) * wide + j + 1, (i + 1) * wide + j)


func _snout() -> void:
	var tip := _put(Vector3(0, -0.1, -0.7), Vector3.FORWARD, Vector2.ZERO)
	for j in AROUND:
		_facing(tip, j, j + 1, Vector3.FORWARD)


## A knob of KNOBS, a low dome; its skin is what is painted under it.
func _knob(kind: String, k: Dictionary, d: Array) -> void:
	var w: float = d[1] * TAU
	var p := skin_at(kind, d[0], w)
	var out := (skin_at(kind, d[0], w + 0.04) - skin_at(kind, d[0], w - 0.04)).cross(skin_at(kind, d[0] + 0.3, w) - skin_at(kind, d[0] - 0.3, w)).normalized()
	if out.dot(Vector3(p.x, p.y, 0.0)) < 0.0:
		out = -out
	var one := out.cross(Vector3.BACK).normalized()
	var two := one.cross(out)
	var uv := Vector2(d[0] / k.length, fposmod(d[1], 1.0) * BODY_ROWS / ROWS)
	var top := _put(p + out * d[2] * 0.5, out, uv)
	var first := _v.size()
	for ring in 2:
		var a := 0.75 if ring == 0 else 1.45
		for j in 8:
			var to := one * cos(TAU * j / 8.0) + two * sin(TAU * j / 8.0)
			# Along the body and round it, in the skin's own points.
			_put(p + to * d[2] * sin(minf(a, PI * 0.5)) + out * d[2] * (0.5 * cos(a) - (0.1 if ring == 1 else 0.0)), out * cos(a) + to * sin(a),
				uv + Vector2(to.z * d[2] / k.length, 0.0))
	for j in 8:
		var e := (j + 1) % 8
		_facing(top, first + j, first + e, out)
		_facing(first + j, first + 8 + j, first + 8 + e, out)
		_facing(first + j, first + 8 + e, first + e, out)


## A face seen from where `out` looks, whichever way round its points come.
func _facing(a: int, b: int, c: int, out: Vector3) -> void:
	var n := (_v[c] - _v[a]).cross(_v[b] - _v[a])
	_i.append_array([a, b, c] if n.dot(out) >= 0.0 else [a, c, b])


## All of it once more, inside out: the dark line round it.
func _outline(kind: String) -> void:
	var n := _v.size()
	_v.append_array(_v.duplicate())
	_n.append_array(_n.duplicate())
	_uv.append_array(_uv.duplicate())
	var faces := _i.size()
	for from in range(0, n, 1500):
		_left.append(_line_points.bind(from, mini(from + 1500, n)))
	for from in range(0, faces, 3000):
		_left.append(_line_faces.bind(from, mini(from + 3000, faces), n))
	_left.append(_finish.bind(kind))


func _line_points(from: int, to: int) -> void:
	for i in range(from, to):
		_part.append(_part[i] + Vector2(0.0, OUTLINE))


func _line_faces(from: int, to: int, n: int) -> void:
	for i in range(from, to, 3):
		_i.append_array([_i[i] + n, _i[i + 2] + n, _i[i + 1] + n])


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
				var t := thick * (1.0 - 0.75 * a / (rows - 1.0)) * sqrt(maxf(sin(PI * f * (1.25 - 0.25 * f)), 0.0))
				if a == rows - 1 or b == 0 or b == across:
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


## The skin's point on the pictures of row `n` (0 the flippers', 1 the flukes'); the right one is their underside.
static func _on_strip(n: int, a: float, b: float, upper: bool) -> Vector2:
	return Vector2(lerpf(0.003, 0.497, a) + (0.0 if upper else 0.5), (BODY_ROWS + STRIP * n + lerpf(2.0, STRIP - 2.0, b)) / ROWS)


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
	var rows := int(d[1]) * 3 + 1
	var fore := []
	var aft := []
	for a in rows:
		var f := a / (rows - 1.0)
		var x: float = side * f * d[1]
		var lead: float = d[0] + 11.0 * pow(f, 1.25)
		var trail := _trail(d, f)
		# The aft edge is ragged, as an old whale's is.
		trail += 0.5 * sin(a * 1.9) * sin(a * 0.7 + 1.0) * sin(f * PI)
		fore.append(Vector3(x, 0.0, lead))
		aft.append(Vector3(x, 0.0, maxf(trail, lead)))
	_blade(fore, aft, Vector3.UP, 2.2, func(a: float, b: float, u: bool) -> Vector2: return _on_strip(1, a, b, u),
		func(a: float) -> Vector2: return Vector2(a, 2.0))
