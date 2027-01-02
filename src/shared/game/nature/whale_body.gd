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

## By kind [half width, back, belly] at each node of the spine (_girth).
static var _girths := {}


static func _girth(kind: String) -> PackedVector3Array:
	if not _girths.has(kind):
		var rings: Array = RINGS[kind]
		var out := PackedVector3Array()
		var i := 0
		for n in Moves.NODES:
			var z: float = float(rings[-1][0]) * n / (Moves.NODES - 1)
			while i < rings.size() - 2 and rings[i + 1][0] < z:
				i += 1
			var a: Array = rings[i]
			var b: Array = rings[i + 1]
			var f: float = (z - a[0]) / (b[0] - a[0])
			out.append(Vector3(lerpf(a[1], b[1], f), lerpf(a[2], b[2], f), lerpf(a[3], b[3], f)))
		_girths[kind] = out
	return _girths[kind]


## How everything of the whale of course `w` is at its `age` (WhaleMoves.state, its heights from the water), worked out once for each age.
static func pose(w: Dictionary) -> Dictionary:
	if w.get("posed_at", NAN) != w.age:
		w.posed_at = w.age
		w.pose = Moves.state(w, w.age)
	return w.pose


## How what stands at `p` over the sea (world units), `round` about it and from `low` to `high` over the water, must go to be out of the whales `near`
## (courses with their `age`): the farthest any of them asks for, ZERO for none.
static func off(near: Array, p: Vector2, round_it: float, low: float, high: float) -> Vector2:
	var most := Vector2.ZERO
	for w: Dictionary in near:
		var middle := Moves.ground(w, w.age * Moves.pace_of(w) - w.length * 0.5)
		if middle.distance_to(p) > w.length + round_it:
			continue
		var one := _off_one(w, p, round_it, low, high)
		if one.length_squared() > most.length_squared():
			most = one
	return most


static func _off_one(w: Dictionary, p: Vector2, round_it: float, low: float, high: float) -> Vector2:
	var s := pose(w)
	var spine: PackedVector4Array = s.spine
	var girth := _girth(w.kind)
	var k: float = PXU * w.size
	var most := Vector2.ZERO
	for i in spine.size() - 1:
		var a := Vector2(spine[i].x, spine[i].z)
		var along := Vector2(spine[i + 1].x, spine[i + 1].z) - a
		var f := clampf((p - a).dot(along) / maxf(along.length_squared(), 0.0001), 0.0, 1.0)
		var g := girth[i].lerp(girth[i + 1], f) * k
		var wide := _wide(g, lerpf(spine[i].y, spine[i + 1].y, f), low, high)
		if wide <= 0.0:
			continue
		var out := p - (a + along * f)
		var deep := wide + round_it - out.length()
		if deep > most.length():
			most = (out.normalized() if out.length_squared() > 0.0001 else (s.way as Vector2).orthogonal()) * deep
	# The flukes: off to the side they are the nearer to, never along before them.
	var tail := spine[-1]
	var d: Array = FLUKES[w.kind]
	if tail.y - d[2] * k < high and tail.y + d[2] * k > low:
		var to := p - Vector2(tail.x, tail.z)
		var aside: Vector2 = (s.way as Vector2).orthogonal()
		var far := to.dot(aside)
		var ahead := to.dot(s.way) / k
		# Swept back: the farther out, the farther behind their fore edge lies.
		var root: float = d[1] * 0.7
		var spread: float = d[0] * clampf((root - ahead) / d[1], 0.0, 1.0) * k
		var deep := spread + round_it - absf(far)
		if spread > 0.0 and ahead > -d[1] * 0.5 and deep > most.length():
			most = aside * (signf(far) if far != 0.0 else 1.0) * deep
	return most


## Half the width of a body of `g` [half width, back, belly] with its spine `y` over the water, where it is the widest between `low` and `high`.
static func _wide(g: Vector3, y: float, low: float, high: float) -> float:
	var from := clampf(y, low, high) - y
	var share := from / maxf(g.y if from > 0.0 else g.z, 0.001)
	return g.x * sqrt(maxf(1.0 - share * share, 0.0))
