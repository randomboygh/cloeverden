extends MeshInstance3D
## A cast net thrown on the water (the "Fishing net" bundle), drawn in the world's pixels with the fishing line's shader: a
## round net of cord with pebbles along its rim. It opens as it flies, lies on the water a moment, sinks, and is drawn back by
## its rope in pulls, closing round what is in it, till it hangs from the hand. `show_at` lays it for one moment of that.

const PixelView := preload("res://src/client/common/pixel_view.gd")
const LineShader := preload("res://shaders/fishing_line.gdshader")

## Moments of a cast, in seconds from when it leaves the hand: it is on the water, has sunk, is at the bank, is up in the hand.
const FLIES := 0.6
const SUNK := 1.5
const DRAWN := 3.2
const LIFTED := 3.7
## Pulls it is drawn in with.
const PULLS := 3
const SPOKES := 14
const RINGS := 4

## Colours: the cord in the light and in the shade, the rim, the pebbles and the light on them.
var cord := Color("e4d2a0")
var shade := Color("b89a62")
var rim := Color("7a5f38")
var stone := Color("9a9aa4")
## Its radius open, in world units.
var wide := 1.0
var _lines := ImmediateMesh.new()


func _init() -> void:
	mesh = _lines
	var m := ShaderMaterial.new()
	m.shader = LineShader
	m.render_priority = 3
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true
	extra_cull_margin = PixelView.CULL_ANYWHERE


## Share of the way back at `t`: PULLS pulls, each quick at first.
static func drawn(t: float) -> float:
	var k := clampf((t - SUNK) / (DRAWN - SUNK), 0.0, 1.0) * PULLS
	var n := floorf(k)
	return minf((n + smoothstep(0.0, 0.65, k - n)) / PULLS, 1.0)


## Where its middle is at `t`, thrown from `from` to `at` on the water, the hand now at `hand`.
static func middle(t: float, from: Vector3, at: Vector3, hand: Vector3) -> Vector3:
	if t < FLIES:
		var k := t / FLIES
		return from.lerp(at, k) + Vector3(0.0, 4.0 * 0.55 * k * (1.0 - k), 0.0)
	var near := at.lerp(Vector3(hand.x, at.y, hand.z), 0.72)
	if t < DRAWN:
		return at.lerp(near, drawn(t))
	return near.lerp(hand, smoothstep(DRAWN, LIFTED, t))


## How open it is at `t`, 0..1.
static func open(t: float) -> float:
	if t < FLIES:
		return lerpf(0.16, 1.0, ease(t / FLIES, 0.55))
	return lerpf(1.0, 0.3, drawn(t)) if t < DRAWN else lerpf(0.3, 0.2, smoothstep(DRAWN, LIFTED, t))


## Lays it as it is at `t` (see middle).
func show_at(t: float, from: Vector3, at: Vector3, hand: Vector3) -> void:
	_lines.clear_surfaces()
	var mid := middle(t, from, at, hand)
	var r := wide * open(t)
	var flies := clampf(t / FLIES, 0.0, 1.0)
	var back := drawn(t)
	var up := smoothstep(DRAWN, LIFTED, t)
	var way := Vector3(at.x - hand.x, 0.0, at.z - hand.z).normalized()
	var spin := t * 5.0 if t < FLIES else FLIES * 5.0
	var under := smoothstep(FLIES + 0.15, SUNK, t) * (1.0 - up)
	var point := func(ring: float, spoke: float) -> Vector3:
		var k := ring / RINGS
		var a := spin + TAU * spoke / SPOKES
		var out := k * r * (1.0 + 0.07 * sin(a * 3.0 + t * 9.0) * (1.0 - under))
		var p := mid + Vector3(cos(a), 0.0, sin(a)) * out
		# In flight its middle trails above its rim; drawn in, its rim follows behind its middle; lifted it hangs.
		p.y += (1.0 - k * k) * 0.32 * (1.0 - flies) + (0.0 if t < FLIES else 0.03)
		p += way * k * wide * 0.75 * back * (1.0 - up)
		p.y -= k * 0.62 * up
		return p
	_lines.surface_begin(Mesh.PRIMITIVE_LINES)
	var dim := func(c: Color) -> Color:
		return Color(c.lerp(Color("5c98a8"), 0.25 * under), lerpf(0.995, 0.85, under))
	if t > 0.05:
		_rope(hand, mid + Vector3(0.0, 0.03, 0.0), 0.02 + 0.2 * (1.0 - absf(flies * 2.0 - 1.0)))
	for ring in RINGS:
		var c: Color = dim.call(shade if ring % 2 == 0 else cord)
		for s in SPOKES:
			# Knots of a ring lie between those of the last: the threads cross in diamonds.
			var on := s + 0.5 * (ring % 2)
			if ring == 0:
				# By the middle every other thread only, else it is a blot.
				if s % 2 == 0:
					_line(point.call(0.0, 0.0), point.call(1.0, on + 0.5), c)
				continue
			for side: float in [-0.5, 0.5]:
				_line(point.call(ring, on), point.call(ring + 1, on + side), c)
	for s in SPOKES * 2:
		_line(point.call(RINGS, s * 0.5), point.call(RINGS, s * 0.5 + 0.5), dim.call(rim))
	var px := 1.0 / PixelView.PIXELS_PER_UNIT
	var side := Vector3(PixelView.right.x, 0.0, PixelView.right.y) * px
	for s in SPOKES:
		var p: Vector3 = point.call(RINGS, s)
		_line(p - side, p + side, dim.call(stone))
		_line(p - side + Vector3(0.0, px, 0.0), p + side + Vector3(0.0, px, 0.0), dim.call(stone.lightened(0.35)))
	_lines.surface_end()


func _line(a: Vector3, b: Vector3, c: Color) -> void:
	_lines.surface_set_color(c)
	_lines.surface_add_vertex(a)
	_lines.surface_set_color(c)
	_lines.surface_add_vertex(b)


func _rope(a: Vector3, b: Vector3, sag: float) -> void:
	var last := a
	for i in range(1, 7):
		var k := i / 6.0
		var p := a.lerp(b, k) - Vector3(0.0, sag * 4.0 * k * (1.0 - k), 0.0)
		_line(last, p, cord)
		last = p
