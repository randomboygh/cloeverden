extends Control
## On-screen joystick for touch screens. `value` is the stick offset, up to 1 in length.
## It follows its own finger, so the other thumb can press buttons at the same time
## (Godot turns only the first finger into mouse events).
## Floating (the setting «Стик» «Плавающий», `floating`), it takes no touches of its own:
## a StickZone round it moves it under the finger and hands it the finger's events.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const UiLight := preload("res://src/client/common/ui_light.gd")
const PatchBox := preload("res://src/client/common/patch_box.gd")
const GlintLines := preload("res://src/client/common/glint_lines.gd")

const RADIUS := 56.0

const NONE := -1
const MOUSE := -2

## Its finger let go (a floating stick goes back to its place then).
signal released

var value := Vector2.ZERO
## The touch index holding the stick, MOUSE for a real mouse, or NONE.
var _finger := NONE
## The base's glass in the HUD's «Стекло» style (set_glass), null in the wooden one.
var _glass: StyleBox = null
## The knob's glass, as it is and held.
var _knob: StyleBox = null
var _knob_held: StyleBox = null
var _touch_ms := -100000
## Whether a StickZone hands it its fingers (it takes none itself then).
var floating := false:
	set(on):
		floating = on
		mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP


func _ready() -> void:
	custom_minimum_size = Vector2(RADIUS * 2.0, RADIUS * 2.0)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE if floating else Control.MOUSE_FILTER_STOP


## Whether a finger or the mouse holds it.
func held() -> bool:
	return _finger != NONE


func _gui_input(event: InputEvent) -> void:
	if take(event, event.position if "position" in event else Vector2.ZERO):
		accept_event()


## Takes `event` of the stick's finger, `pos` being where it is in the stick's own pixels;
## true when the event is the stick's (the caller accepts it).
func take(event: InputEvent, pos: Vector2) -> bool:
	var finger := NONE
	var pressed := false
	if event is InputEventScreenTouch:
		_touch_ms = Time.get_ticks_msec()
		finger = event.index
		pressed = event.pressed
	elif event is InputEventScreenDrag:
		if event.index == _finger:
			_set_from(pos)
		return true
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		# The first finger also arrives as mouse events, and browsers may add clicks of
		# their own after a tap; its touch events already count.
		if event.device == InputEvent.DEVICE_ID_EMULATION or Time.get_ticks_msec() - _touch_ms < 1000:
			return true
		finger = MOUSE
		pressed = event.pressed
	elif event is InputEventMouseMotion:
		if _finger == MOUSE:
			_set_from(pos)
		return true
	else:
		return false
	if pressed and _finger == NONE:
		_finger = finger
		_set_from(pos)
	elif not pressed and finger == _finger:
		_finger = NONE
		value = Vector2.ZERO
		queue_redraw()
		released.emit()
	return true


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		var was := _finger != NONE
		_finger = NONE
		value = Vector2.ZERO
		if was:
			released.emit()


func _set_from(p: Vector2) -> void:
	value = ((p - size * 0.5) / RADIUS).limit_length(1.0)
	queue_redraw()


## The stick's shapes, gathered as triangles while drawing and sent as one: the renderer
## draws each polygon in a call of its own, one triangle list in one call.
var _points := PackedVector2Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


## The base as a round lens of glass (the HUD's «Стекло» style, HudGlass) or the wooden octagons again.
func set_glass(on: bool) -> void:
	_glass = null
	if on:
		var g := UiStyle.GlassBox.new()
		g.radius = 99.0
		_glass = g
		_knob = g.duplicate()
		_knob.kind = UiStyle.GlassBox.MILKY
		_knob_held = _knob.duplicate()
		_knob_held.pressed = true
	queue_redraw()


func _draw() -> void:
	_points.clear()
	_colors.clear()
	_indices.clear()
	var c := (size * 0.5).floor()
	var knob := (c + value * RADIUS).floor()
	var held := _finger != NONE
	# The base: a dark rim (amber while held), a wooden ring and a sunken well, with
	# notches pointing the four ways.
	if _glass != null:
		# In the HUD's «Стекло» style a round lens of glass instead (HudGlass).
		_glass.draw_tinted(get_canvas_item(), Rect2(c - Vector2.ONE * RADIUS, Vector2.ONE * RADIUS * 2.0), Color.WHITE)
	else:
		_octagon(c, RADIUS, Color(UiStyle.EDGE, 0.6))
		_octagon(c, RADIUS - 2.0, Color(UiStyle.ACCENT if held else UiStyle.HIGHLIGHT, 0.5))
		_octagon(c, RADIUS - 4.0, Color(UiStyle.BUTTON, 0.55))
		_octagon(c, RADIUS * 0.66, Color(UiStyle.EDGE, 0.35))
		_octagon(c, RADIUS * 0.66 - 2.0, Color(UiStyle.WELL, 0.45))
		_glint(c)
	var notch := Color(UiStyle.MUTED, 0.85 if held else 0.6)
	var r := roundf(RADIUS * 0.83)
	for d: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
		_notch(c + d * r, d, notch)
	# The knob: a shadow under it, an outline, a darker lower part and a light top,
	# a glint and three grooves to hold.
	var k := RADIUS * 0.4
	# In glass (set_glass) a pale knob of milky glass, else the wooden one.
	if _glass != null:
		# A round lens of its own over the base's, pressed while held (set_glass).
		var kr := k + 2.0
		(_knob_held if held else _knob).draw_layer(get_canvas_item(), Rect2(knob - Vector2.ONE * kr, Vector2.ONE * kr * 2.0),
			Color.WHITE, 1)
		for i in 3:
			_rect(Rect2(knob + Vector2(-6, -5 + i * 4), Vector2(12, 2)), Color(1, 1, 1, 0.45))
	else:
		_octagon(knob + Vector2(0, 4), k + 2.0, Color(0, 0, 0, 0.35))
		_octagon(knob, k + 2.0, UiStyle.EDGE)
		_octagon(knob, k, Color("#8f7d5c"))
		_octagon(knob + Vector2(0, -2), k - 2.0, Color("#d8c7a2") if held else UiStyle.MUTED)
		_rect(Rect2(knob + Vector2(-k * 0.5, -k * 0.75), Vector2(4, 2)), UiStyle.INK)
		_rect(Rect2(knob + Vector2(-k * 0.5 - 2, -k * 0.75 + 2), Vector2(2, 2)), UiStyle.INK)
		for i in 3:
			_rect(Rect2(knob + Vector2(-6, -5 + i * 4), Vector2(12, 2)), Color("#8f7d5c"))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _indices, _points, _colors)


## The sun's or the moon's glint on the base's wooden ring, as on the frames (PatchBox.glint,
## UiLight): its straight edges facing the light glow, a streak slides along the top towards the
## light's side, the edges away from it lie in shade.
func _glint(c: Vector2) -> void:
	if not UiLight.lit():
		return
	var r := roundf(RADIUS - 2.0)
	var k := roundf(r * 0.4)
	var lit := UiLight.color()
	lit.a *= PatchBox.BUTTON_LIGHT
	var rim := Color(lit, lit.a * PatchBox.RIM)
	var shade := Color(PatchBox.SHADE, PatchBox.SHADE.a * UiLight.strength)
	var flat := 2.0 * (r - k)
	_rect(Rect2(c + Vector2(-r + k, -r), Vector2(flat, 2.0)), rim)
	_rect(Rect2(c + Vector2(-r + k, r - 2.0), Vector2(flat, 2.0)), shade)
	# The diagonals: a band two pixels in, lit at the top corners, in shade at the bottom.
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			_fan(PackedVector2Array([c + Vector2(sx * (r - k), sy * r), c + Vector2(sx * r, sy * (r - k)),
				c + Vector2(sx * (r - 2.0), sy * (r - k)), c + Vector2(sx * (r - k), sy * (r - 2.0))]),
				rim if sy < 0.0 else shade)
	var far := UiLight.aside()
	if far > 0.0:
		var right := UiLight.side >= 0.5
		_rect(Rect2(c + Vector2(r - 2.0 if right else -r, -r + k), Vector2(2.0, flat)), Color(rim, rim.a * far))
		_rect(Rect2(c + Vector2(-r if right else r - 2.0, -r + k), Vector2(2.0, flat)), Color(shade, shade.a * far))
	# The ring's outer pixels are a frame's outline: the streaks lie on the band inside it.
	var frame := Rect2(c - Vector2.ONE * (r + GlintLines.BAND_IN), Vector2.ONE * 2.0 * (r + GlintLines.BAND_IN))
	var on := GlintLines.meet(self, frame, Vector2.ONE * (k + GlintLines.BAND_IN))
	for piece in on.across:
		_rect(piece, lit)
	for piece in on.upright:
		_rect(piece, Color(lit, lit.a * far))


## A small arrow of pixels at `p` pointing `d`.
func _notch(p: Vector2, d: Vector2, color: Color) -> void:
	var side := Vector2(-d.y, d.x)
	for i in 3:
		var w := 6 - 2 * i
		var at := p + d * (i * 2) - side * (w * 0.5)
		var rect := Rect2(at, side * w + d * 2).abs()
		_rect(rect, color)


## A pixel-style octagon: a square with its corners cut at 30%.
func _octagon(c: Vector2, r: float, color: Color) -> void:
	r = roundf(r)
	var k := roundf(r * 0.4)
	_fan(PackedVector2Array([
		c + Vector2(-r + k, -r), c + Vector2(r - k, -r), c + Vector2(r, -r + k), c + Vector2(r, r - k),
		c + Vector2(r - k, r), c + Vector2(-r + k, r), c + Vector2(-r, r - k), c + Vector2(-r, -r + k)]), color)


func _rect(rect: Rect2, color: Color) -> void:
	_fan(PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
		Vector2(rect.position.x, rect.end.y)]), color)


## A convex shape `pts` (in order round it) as a fan of triangles in one colour.
func _fan(pts: PackedVector2Array, color: Color) -> void:
	var first := _points.size()
	for p in pts:
		_points.append(p)
		_colors.append(color)
	for i in range(1, pts.size() - 1):
		_indices.append(first)
		_indices.append(first + i)
		_indices.append(first + i + 1)
