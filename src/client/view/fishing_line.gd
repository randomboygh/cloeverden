extends MeshInstance3D
## The fishing line of a figure (Player: its `line_at`), drawn while its float lies on
## the water: a one-pixel line from the tip of the rod held out, sagging a little, down to
## a float, red above white, two pixels wide, that bobs on the water and goes under
## while a fish bites (`bite`). Lines of the world's pixels (fishing_line.gdshader).

const PixelView := preload("res://src/client/view/pixel_view.gd")
const LineShader := preload("res://shaders/fishing_line.gdshader")

## The line's colour, the float's top and its bottom.
const CORD := Color(1.0, 1.0, 1.0, 1.0)
## The dark edge round the line, a pixel off it on one side (right and below), a little see-through, so it reads over water of any
## colour: pale shallows by day, dark water at night.
const EDGE := Color(0.1, 0.09, 0.13, 0.22)
const TOP := Color(0.85, 0.16, 0.14)
const BOTTOM := Color(0.95, 0.95, 0.9)
## How far the line sags at its middle, in world units, and the pieces it is drawn in.
const SAG := 0.12
const PIECES := 8
## The float's height over the water and under it, in pixels; how far it sinks while
## a fish bites, and how often it bobs, in seconds.
const FLOAT_UP := 3
const FLOAT_DOWN := 1
const SINK := 3
const BOB := 1.4

var _lines := ImmediateMesh.new()
const FishingFloat := preload("res://src/client/view/fishing_float.gd")
var bob: MultiMeshInstance3D
var _sag := SAG
static var old := false


func _init() -> void:
	mesh = _lines
	var m := ShaderMaterial.new()
	m.shader = LineShader
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true
	extra_cull_margin = 16.0
	visible = false
	bob = FishingFloat.new()
	add_child(bob)


## Draws the line from world point `tip` to the float at `at` (on the water), the float
## under while `bite`; hidden when `at` is INF.
func show_line(tip: Vector3, at: Vector3, bite: bool) -> void:
	visible = at.is_finite()
	bob.visible = visible and not old
	if not visible:
		return
	if not old:
		_show_new(tip, at, bite)
		return
	var px := 1.0 / PixelView.PIXELS_PER_UNIT
	var tall := px / maxf(PixelView.slope, 0.2)
	var t := Engine.get_process_frames() / 30.0
	var dip := 0.0
	if bite:
		# Pulled under in jerks.
		dip = SINK if fmod(t, 0.5) < 0.35 else SINK - 1
	elif fmod(t, BOB) < BOB * 0.5:
		dip = 1
	var top := at + Vector3(0.0, (FLOAT_UP - dip) * tall, 0.0)
	_lines.clear_surfaces()
	_lines.surface_begin(Mesh.PRIMITIVE_LINES)
	# The line, a little slack: the edge first, then the line itself over it.
	var across := Vector3(PixelView.right.x, 0.0, PixelView.right.y) * px
	var points: Array[Vector3] = [tip]
	for i in range(1, PIECES + 1):
		var k := float(i) / PIECES
		points.append(tip.lerp(top, k) - Vector3(0.0, SAG * 4.0 * k * (1.0 - k), 0.0))
	var shifts: Array[Vector3] = [across - Vector3(0.0, tall, 0.0)]
	for shift in shifts:
		for i in PIECES:
			_lines.surface_set_color(EDGE)
			_lines.surface_add_vertex(points[i] + shift)
			_lines.surface_set_color(EDGE)
			_lines.surface_add_vertex(points[i + 1] + shift)
	for i in PIECES:
		_lines.surface_set_color(CORD)
		_lines.surface_add_vertex(points[i])
		_lines.surface_set_color(CORD)
		_lines.surface_add_vertex(points[i + 1])
	# The float: two columns a pixel apart, across the screen.
	var side := Vector3(PixelView.right.x, 0.0, PixelView.right.y) * px
	var water := at.y
	for c in 2:
		var x := at + side * (c - 0.5)
		var from := Vector3(x.x, water - (FLOAT_DOWN - minf(dip, FLOAT_DOWN)) * tall, x.z)
		var mid := Vector3(x.x, water + (1.0 - dip) * tall, x.z)
		var to := Vector3(x.x, top.y, x.z)
		if mid.y > from.y:
			_lines.surface_set_color(BOTTOM)
			_lines.surface_add_vertex(from)
			_lines.surface_set_color(BOTTOM)
			_lines.surface_add_vertex(mid)
		_lines.surface_set_color(TOP)
		_lines.surface_add_vertex(maxf(mid.y, from.y) * Vector3.UP + Vector3(x.x, 0.0, x.z))
		_lines.surface_set_color(TOP)
		_lines.surface_add_vertex(to)
	_lines.surface_end()


func _show_new(tip: Vector3, at: Vector3, bite: bool) -> void:
	var delta := get_process_delta_time()
	bob.step(delta, bite)
	var top: Vector3 = bob.lay(at)
	var px := 1.0 / PixelView.PIXELS_PER_UNIT
	var tall := px / maxf(PixelView.slope, 0.2)
	_sag = lerpf(_sag, 0.02 if bob.pose[0] >= 4 else (0.07 if bite else SAG), 1.0 - exp(-delta * 18.0))
	(material_override as ShaderMaterial).render_priority = 3
	_lines.clear_surfaces()
	_lines.surface_begin(Mesh.PRIMITIVE_LINES)
	var across := Vector3(PixelView.right.x, 0.0, PixelView.right.y) * px
	var points: Array[Vector3] = [tip]
	for i in range(1, PIECES + 1):
		var k := float(i) / PIECES
		points.append(tip.lerp(top, k) - Vector3(0.0, _sag * 4.0 * k * (1.0 - k), 0.0))
	var shift := across - Vector3(0.0, tall, 0.0)
	for i in PIECES:
		_lines.surface_set_color(EDGE)
		_lines.surface_add_vertex(points[i] + shift)
		_lines.surface_set_color(EDGE)
		_lines.surface_add_vertex(points[i + 1] + shift)
	for i in PIECES:
		_lines.surface_set_color(CORD)
		_lines.surface_add_vertex(points[i])
		_lines.surface_set_color(CORD)
		_lines.surface_add_vertex(points[i + 1])
	_lines.surface_end()
