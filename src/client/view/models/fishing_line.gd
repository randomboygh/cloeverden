extends MeshInstance3D
## The fishing line of a figure (Player: its `line_at`), drawn while its float lies on
## the water: a one-pixel line from the tip of the rod held out, sagging a little, down to
## the top of its float (`bob`, FishingFloat). While a fish bites it is drawn tighter, and taut when the float is
## pulled under. Lines of the world's pixels (fishing_line.gdshader), laid anew only when an end of
## it, its sag or the view changes.

const PixelView := preload("res://src/client/common/pixel_view.gd")
const FishingFloat := preload("res://src/client/view/models/fishing_float.gd")
const LineShader := preload("res://shaders/fishing_line.gdshader")

## The line's colour.
const CORD := Color(1.0, 1.0, 1.0, 1.0)
## The dark edge round the line, a pixel off it on one side (right and below), a little see-through, so it reads over water of any
## colour: pale shallows by day, dark water at night.
const EDGE := Color(0.1, 0.09, 0.13, 0.22)
## What a night with no moon leaves of these colours (the user's ask of 2026-12-26: not so white at night); by a torch or a
## fire the shader gives them back.
const NIGHT := Vector3(0.3, 0.34, 0.44)
## How far the line sags at its middle, in world units: calm, while a fish bites, and with the float pulled TAUT_FROM rows
## under; how fast that changes, units a second. The pieces the line is drawn in.
const SAG := 0.12
const SAG_BITE := 0.07
const SAG_TAUT := 0.02
const TAUT_FROM := 4
const SAG_PACE := 1.0
const PIECES := 8

## The float at its end.
var bob := FishingFloat.new()
## How lit the sky is over it, 0 a night with no moon .. 1 the day (WaterEffects sets it).
var light := 1.0
var _lines := ImmediateMesh.new()
var _sag := SAG
## What the line was last laid by (_lay).
var _laid := []


func _init() -> void:
	mesh = _lines
	var m := ShaderMaterial.new()
	m.shader = LineShader
	# Over the fish at the float, as the float itself.
	m.render_priority = 3
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true
	extra_cull_margin = PixelView.CULL_ANYWHERE
	visible = false
	add_child(bob)


## Draws the line from world point `tip` to the float at `at` (on the water), float `look` of the four; it is pulled
## about while `bite`. Hidden (`visible`) while there is none in the water.
func show_line(tip: Vector3, at: Vector3, bite: bool, look: int) -> void:
	if not visible:
		visible = true
		_sag = SAG
		bob.rest()
	var delta := get_process_delta_time()
	bob.look = look
	bob.step(delta, bite)
	PixelView.give(material_override, &"sky", NIGHT.lerp(Vector3.ONE, light))
	_sag = move_toward(_sag, SAG_TAUT if bob.pose[0] >= TAUT_FROM else SAG_BITE if bite else SAG, SAG_PACE * delta)
	_lay(tip, bob.lay(at))


## Lays the line from `tip` to `top`, a little slack: its edge first, then the line itself over it.
func _lay(tip: Vector3, top: Vector3) -> void:
	var by := [tip, top, _sag, PixelView.right, PixelView.slope]
	if by == _laid:
		return
	_laid = by
	var px := 1.0 / PixelView.PIXELS_PER_UNIT
	var tall := px / maxf(PixelView.slope, 0.2)
	var edge := Vector3(PixelView.right.x, 0.0, PixelView.right.y) * px - Vector3(0.0, tall, 0.0)
	var points: Array[Vector3] = [tip]
	for i in range(1, PIECES + 1):
		var k := float(i) / PIECES
		points.append(tip.lerp(top, k) - Vector3(0.0, _sag * 4.0 * k * (1.0 - k), 0.0))
	_lines.clear_surfaces()
	_lines.surface_begin(Mesh.PRIMITIVE_LINES)
	for part: Array in [[EDGE, edge], [CORD, Vector3.ZERO]]:
		for i in PIECES:
			_lines.surface_set_color(part[0])
			_lines.surface_add_vertex(points[i] + part[1])
			_lines.surface_set_color(part[0])
			_lines.surface_add_vertex(points[i + 1] + part[1])
	_lines.surface_end()
