extends RefCounted
## How a whale moves, out of its course and the time alone: where each node of its spine is (whale.gdshader `spine`), how its
## flippers and flukes are held, when it blows and splashes. The body follows the way its head took through the water, so its back rolls
## through the surface from the blowholes to the tail; the stroke of the flukes runs along all of it, faint at the head.
## A course: {at (Vector2), way (radians), bend (radians a unit), size, length (units), kind, acts: [[what, where along it]…]}, the acts BREATH, DIVE,
## LEAP, UNDER by the distance the head has gone. With `till` (units) it comes up out of the deep where the course begins, too deep to be seen
## there, and is as deep again by `till`: nothing is left to see of it a length later (over).

enum {BREATH, DIVE, LEAP, UNDER}
const NODES := 17
## By kind how long the first one of it is, in world units (WhaleModel.KINDS has it in pixels).
const LONG := {"humpback": 6.25, "sperm": 7.0}
## A larger one goes by the same moves, as many times larger, and slower by the root of it, as a great weight does (`slow`).
## World units a second it swims, and how deep its spine lies under the surface between two breaths.
const PACE := 1.35
const DEEP := 1.35
const GONE := 5.0
## Nothing of it is seen with its spine so deep, and over how much of its length it goes there.
const SUNK := 2.2
const SINKS := 0.5
## How deep its spine is as it goes under a boat, seen from it as a shadow.
const UNDER_DEEP := 0.95
## Half the length of the rise to a breath (shares of its length).
const RISE := 0.62
## Seconds a leap takes from its last strokes under the water till it swims on.
const LEAP_LONG := 5.4
## When in it the body breaks out, and falls on the water.
const LEAP_OUT := 1.0
const LEAP_IN := 3.05


static func slow(c: Dictionary) -> float:
	return sqrt(c.size)


static func pace_of(c: Dictionary) -> float:
	return c.get("pace", PACE * sqrt(c.size))


static func _bump(x: float) -> float:
	return 0.0 if absf(x) >= 1.0 else pow(cos(x * PI * 0.5), 2.0)


## How deep the spine goes at `u` along the course.
static func depth(c: Dictionary, u: float) -> float:
	var deep: float = c.get("deep", DEEP) * c.size
	var y := -deep
	for a: Array in c.acts:
		var x: float = (u - a[1]) / c.length
		match a[0]:
			BREATH:
				y += (deep - 0.1 * c.size) * _bump(x / RISE)
			DIVE:
				if x < 0.0:
					y += (deep + 0.12 * c.size) * _bump(x / RISE)
				else:
					# Over the top of the arch and down.
					var top: float = deep + 0.12 * c.size
					y += top - (GONE * c.size - deep + top) * smoothstep(0.0, 0.85, x) - 0.6 * c.size * x * x
			UNDER:
				y += (deep - UNDER_DEEP * c.size) * _bump(x / 0.9)
	if c.has("till"):
		var far: float = SINKS * c.length
		var hid := maxf(1.0 - smoothstep(0.0, far, u), smoothstep(c.till - far, c.till, u))
		y = lerpf(y, minf(y, -SUNK * c.size), hid)
	return y


## Whether nothing is left to see of the whale of course `c` (one with `till`) at `t` seconds.
static func over(c: Dictionary, t: float) -> bool:
	return t * pace_of(c) > c.till + c.length


static func ground(c: Dictionary, u: float) -> Vector2:
	var w: float = c.way
	var k: float = c.get("bend", 0.0)
	if absf(k) < 0.0001:
		return c.at + Vector2.from_angle(w) * u
	return c.at + Vector2(sin(w + k * u) - sin(w), cos(w) - cos(w + k * u)) / k


## Everything of the whale of course `c` at `t` seconds: {spine, way, flippers, fluke, u (how far its head has gone), out}.
static func state(c: Dictionary, t: float) -> Dictionary:
	var pace := pace_of(c)
	var u := t * pace
	var long: float = c.length
	var step := long / (NODES - 1)
	var spine := PackedVector4Array()
	spine.resize(NODES)
	# Down the head's way, by the length of the way.
	var q := u
	var y := depth(c, q)
	var lift := 0.0
	for a: Array in c.acts:
		if a[0] == DIVE:
			lift = maxf(lift, 1.0)
	var beat: float = TAU * t * 0.3 / slow(c)
	for i in NODES:
		var s := float(i) / (NODES - 1)
		var g := ground(c, q)
		# The stroke: up and down, from the shoulders back; less as the back is out.
		var calm := smoothstep(0.3, 1.0, -y / (c.get("deep", DEEP) * c.size))
		var swing: float = (0.03 + 0.06 * s + 0.5 * pow(maxf(s - 0.25, 0.0) / 0.75, 1.7)) * c.size * lerpf(0.12, 1.0, calm)
		var h: float = y + swing * sin(beat - s * 3.6)
		if s < 0.25:
			h -= 0.05 * c.size * sin(beat - 0.6)
		# Diving, the stock and the flukes swing up over the water.
		for a: Array in c.acts:
			if a[0] == DIVE:
				var past: float = (q - a[1]) / long
				h += 2.3 * c.size * pow(smoothstep(0.45, 1.0, s), 1.3) * _bump((past - 0.18) / 0.72)
		spine[i] = Vector4(g.x, h, g.y, 0.0)
		# On to the next node, in small steps.
		for k in 4:
			var d: float = 0.05 * c.size
			var dy := (depth(c, q) - depth(c, q - d)) / d
			q -= step / 4.0 / sqrt(1.0 + dy * dy)
		y = depth(c, q)
	var way := Vector2.from_angle(c.way + c.get("bend", 0.0) * (u - long * 0.4))
	var scull := sin(beat * 0.5)
	var turn := clampf(c.get("bend", 0.0) * 6.0 * c.size, -0.5, 0.5)
	var out := {
		"spine": spine, "way": way, "u": u,
		"flippers": Vector4(-0.42 + 0.16 * scull - turn * 0.5, 0.55 + 0.14 * sin(beat * 0.5 + 0.8), -0.42 + 0.16 * scull + turn * 0.5, 0.55 + 0.14 * sin(beat * 0.5 + 0.8)),
		"fluke": Vector2(0.38 * cos(beat - 3.9), -2.6 * cos(beat - 3.6)),
	}
	for a: Array in c.acts:
		if a[0] == DIVE:
			# They droop as they come out, and are flung back over as they go down: their underside is seen.
			var past: float = (u - long - a[1]) / long
			var k := smoothstep(-0.55, -0.3, past)
			out.fluke = (out.fluke as Vector2).lerp(Vector2(lerpf(0.5, -0.95, smoothstep(-0.32, 0.0, past)), lerpf(-3.0, 2.5, smoothstep(-0.1, 0.2, past))), k)
		elif a[0] == LEAP:
			_leap(c, out, (t - a[1] / pace) / slow(c))
	return out


## Turns `out` into a leap `t` seconds in: driven up by its flukes, out of the water to the tail stock, round on to its back and down.
static func _leap(c: Dictionary, out: Dictionary, t: float) -> void:
	if t < 0.0 or t > LEAP_LONG:
		return
	var into := smoothstep(0.0, 0.9, t) * (1.0 - smoothstep(LEAP_IN + 0.9, LEAP_LONG, t))
	var long: float = c.length
	var size: float = c.size
	# The middle of its weight: rising steadily, then thrown, then sinking.
	var air := (t - LEAP_OUT) / (LEAP_IN - LEAP_OUT)
	var high: float
	if air < 0.0:
		high = lerpf(-3.4, -1.1, clampf(t / LEAP_OUT, 0.0, 1.0)) * size
	elif air < 1.0:
		high = (lerpf(-1.1, -0.1, air) + 4.0 * air * (1.0 - air) * 2.0) * size
	else:
		var sunk := t - LEAP_IN
		high = (-0.1 - 1.5 * (1.0 - exp(-sunk * 1.6))) * size
	var pitch := lerpf(0.75, 1.12, smoothstep(0.0, 1.0, t))
	pitch = lerpf(pitch, 0.08, smoothstep(1.55, LEAP_IN, t))
	pitch = lerpf(pitch, -0.12, smoothstep(LEAP_IN, LEAP_IN + 0.8, t))
	# Hollow-backed as it flies, bowed as it falls; under the water the last strokes run through it.
	var arch := lerpf(0.0, -0.55, smoothstep(0.7, 1.7, t))
	arch = lerpf(arch, 0.5, smoothstep(1.9, LEAP_IN, t))
	arch = lerpf(arch, 0.0, smoothstep(LEAP_IN, LEAP_IN + 1.0, t))
	var roll := 2.0 * smoothstep(0.8, LEAP_IN, t)
	var spine: PackedVector4Array = out.spine
	var g := ground(c, out.u - long * 0.42 - (0.25 * long * smoothstep(0.0, 1.2, t)) + 0.25 * long * smoothstep(1.0, 3.4, t))
	var way: Vector2 = out.way
	var mid := 7
	var pts := PackedVector2Array()
	pts.resize(NODES)
	pts[mid] = Vector2(0.0, high)
	var step := long / (NODES - 1)
	var kick := 0.55 * (1.0 - smoothstep(0.7, 1.5, t))
	for dir in [-1, 1]:
		var p := pts[mid]
		var i: int = mid
		while i + dir >= 0 and i + dir < NODES:
			var s: float = (i + dir * 0.5 - mid) / (NODES - 1)
			var a: float = pitch + arch * s * 1.6 + kick * maxf(s, 0.0) * 1.6 * sin(t * 9.0 - s * 4.0)
			p += Vector2(cos(a), sin(a)) * step * -dir
			i += dir
			pts[i] = p
	for i in NODES:
		var to := g + way * pts[i].x
		spine[i] = spine[i].lerp(Vector4(to.x, pts[i].y, to.y, roll * lerpf(1.1, 0.75, float(i) / NODES)), into)
	out.spine = spine
	# Its flippers are flung out, and laid by its sides again as the water closes over it.
	var spread := smoothstep(0.9, 1.6, t) * into * (1.0 - smoothstep(LEAP_IN + 0.1, LEAP_IN + 1.2, t))
	var fling := sin(t * 3.0) * 0.18
	out.flippers = (out.flippers as Vector4).lerp(Vector4(0.25 + fling, 0.15, 0.1 - fling, 0.35), spread)
	out.fluke = (out.fluke as Vector2).lerp(Vector2(0.45 * sin(t * 9.0 - 4.5), 2.5 * sin(t * 9.0 - 5.0)) * (1.0 - smoothstep(1.0, 1.8, t)), into)
