extends MeshInstance3D
## A cast net out of the hand of a figure (Player: its `net_look`), drawn in lines of the world's pixels with the fishing
## line's shader: a round net knotted in diamonds, pebbles along its rim, its rope to the hand. It goes as NetCast says from the
## moment it is told of (its `clock`): the server's net is that much ahead, a reply's way.

const PixelView := preload("res://src/client/common/pixel_view.gd")
const NetCast := preload("res://src/shared/game/hands/net_cast.gd")
const FishingLine := preload("res://src/client/view/models/fishing_line.gd")
const LineShader := preload("res://shaders/fishing_line.gdshader")

## What it made last, for the water round it (WaterEffects): it fell, a pull, it left the water.
enum {NONE, FELL, PULLED, LIFTED}
## Threads round it and rings of knots.
const SPOKES := 14
const RINGS := 4
const ROPE_PIECES := 6
const STONE := Color(0.604, 0.604, 0.643)
## What the water leaves of its colours once it has sunk, and how much of it is seen then.
const WATER := Color(0.36, 0.596, 0.659)
const SUNK_TINT := 0.25
const SUNK_SEEN := 0.85
## Its middle over its rim as it flies, how far its rim trails as it is drawn, how far it hangs lifted (world units).
const DOME := 0.32
const TRAILS := 0.75
const HANGS := 0.62
const SPIN := 5.0

## Seconds since it was thrown; INF with none out.
var clock := INF
var made := NONE
## How lit the sky is over it (as FishingLine.light).
var light := 1.0
## Where its middle is.
var middle := Vector3.ZERO
## The pulls it was drawn by so far.
var pulls := 0
var _lines := ImmediateMesh.new()
var _from := Vector3.INF


func _init() -> void:
	mesh = _lines
	var m := ShaderMaterial.new()
	m.shader = LineShader
	m.render_priority = 3
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true
	extra_cull_margin = PixelView.CULL_ANYWHERE
	visible = false


## Whether it has left the hand.
func away() -> bool:
	return clock >= NetCast.LEAVES and clock < NetCast.LIFTED


func rest() -> void:
	clock = INF
	visible = false


## `delta` seconds more of a net of `look` ({"radius", "cord": [light, shade, rim]}) thrown at `at`, held by its rope at `hand`.
func step(delta: float, look: Dictionary, at: Vector3, hand: Vector3) -> void:
	if clock == INF:
		clock = 0.0
		pulls = 0
		_from = Vector3.INF
	var was := clock
	clock += delta
	visible = away()
	if not visible:
		return
	if not _from.is_finite():
		_from = hand
	middle = NetCast.middle(clock, _from, at, hand)
	if was < NetCast.FALLS and clock >= NetCast.FALLS:
		made = FELL
	elif NetCast.pulls(clock) > pulls:
		pulls = NetCast.pulls(clock)
		made = PULLED
	elif was < NetCast.DRAWN and clock >= NetCast.DRAWN:
		made = LIFTED
	PixelView.give(material_override, &"sky", FishingLine.NIGHT.lerp(Vector3.ONE, light))
	_lay(look, at, hand)


func _lay(look: Dictionary, at: Vector3, hand: Vector3) -> void:
	var t := clock
	var wide: float = look.radius
	var r := wide * NetCast.open(t)
	var flies := clampf((t - NetCast.LEAVES) / (NetCast.FALLS - NetCast.LEAVES), 0.0, 1.0)
	var back := NetCast.drawn(t)
	var up := smoothstep(NetCast.DRAWN, NetCast.LIFTED, t)
	var under := smoothstep(NetCast.FALLS + 0.15, NetCast.SUNK, t) * (1.0 - up)
	var way := Vector3(at.x - hand.x, 0.0, at.z - hand.z).normalized()
	var spin := minf(t, NetCast.FALLS) * SPIN
	# The points of its knots, ring by ring, one every half a thread.
	var knots: Array[PackedVector3Array] = []
	for ring in RINGS + 1:
		var k := float(ring) / RINGS
		var row := PackedVector3Array()
		for s in SPOKES * 2:
			var a := spin + PI * s / SPOKES
			var p := middle + Vector3(cos(a), 0.0, sin(a)) * k * r * (1.0 + 0.07 * sin(a * 3.0 + t * 9.0) * (1.0 - under))
			# In flight its middle trails over its rim; drawn in, its rim follows behind its middle; lifted it hangs.
			p.y += (1.0 - k * k) * DOME * (1.0 - flies) + 0.03 * float(t >= NetCast.FALLS) - k * HANGS * up
			row.append(p + way * k * wide * TRAILS * back * (1.0 - up))
		knots.append(row)
	var dyes: Array = look.cord
	var tone := func(c: Color) -> Color: return Color(c.lerp(WATER, SUNK_TINT * under), lerpf(0.995, SUNK_SEEN, under))
	_lines.clear_surfaces()
	_lines.surface_begin(Mesh.PRIMITIVE_LINES)
	_rope(hand, middle + Vector3(0.0, 0.03, 0.0), 0.02 + 0.2 * (1.0 - absf(flies * 2.0 - 1.0)), dyes[0])
	for ring in RINGS:
		var c: Color = tone.call(dyes[1] if ring % 2 == 0 else dyes[0])
		for s in SPOKES:
			# By the middle every other thread only, else it is a blot.
			if ring == 0 and s % 2 == 1:
				continue
			var on := s * 2 + ring % 2
			_line(knots[ring][on], knots[ring + 1][(on + 1) % (SPOKES * 2)], c)
			if ring > 0:
				_line(knots[ring][on], knots[ring + 1][posmod(on - 1, SPOKES * 2)], c)
	var px := 1.0 / PixelView.PIXELS_PER_UNIT
	var side := Vector3(PixelView.right.x, 0.0, PixelView.right.y) * px
	var tall := Vector3(0.0, px, 0.0)
	var rim: Color = tone.call(dyes[2])
	var stone: Color = tone.call(STONE)
	var shine: Color = tone.call(STONE.lightened(0.35))
	for s in SPOKES * 2:
		_line(knots[RINGS][s], knots[RINGS][(s + 1) % (SPOKES * 2)], rim)
	for s in SPOKES:
		var p := knots[RINGS][s * 2]
		_line(p - side, p + side, stone)
		_line(p - side + tall, p + side + tall, shine)
	_lines.surface_end()


func _rope(a: Vector3, b: Vector3, sag: float, c: Color) -> void:
	var last := a
	for i in range(1, ROPE_PIECES + 1):
		var k := float(i) / ROPE_PIECES
		var p := a.lerp(b, k) - Vector3(0.0, sag * 4.0 * k * (1.0 - k), 0.0)
		_line(last, p, c)
		last = p


func _line(a: Vector3, b: Vector3, c: Color) -> void:
	_lines.surface_set_color(c)
	_lines.surface_add_vertex(a)
	_lines.surface_set_color(c)
	_lines.surface_add_vertex(b)
