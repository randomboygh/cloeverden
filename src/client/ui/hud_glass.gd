extends Node
## The HUD's «Стекло» style (the setting `glass_hud`; the user's pilot of a liquid-glass look,
## 2026-12-21): the frames of what stands on the screen all the time (HudFade.parts: the hotbar, the
## corner's buttons, the minimap, the clock, the touch controls) become lenses of pixel glass over
## the world (GlassBox, shaders/ui_glass.gdshader); the windows keep the wooden style. Every frame it
## gives the glass where the world's picture stands and where the sun or the moon is.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const GlassBox := preload("res://src/client/common/glass_box.gd")

## The states of a button whose frames turn to glass; its focus frame is drawn as nothing.
const BUTTON_STATES := ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]
## The dark edge of the letters on glass (_outline).
const OUTLINE := 4
const OUTLINE_COLOR := Color(0.06, 0.05, 0.04, 0.7)
## The least light on the rims (a dark night), against the full sun's 1.
const MOON_POWER := 0.35

var hud
var on := false


func _init(h) -> void:
	hud = h
	name = "HudGlass"
	set_process(false)


## Turns the style on or off; the parts are restyled at once.
func set_on(v: bool) -> void:
	if v == on:
		return
	on = v
	var parts: Array = hud.fader.parts()
	# The health and stamina stand on the screen all the time too (they fade by themselves).
	if hud.vitals != null:
		parts.append(hud.vitals)
	for part: Node in parts:
		_restyle(part)
	if not on:
		GlassBox.clear_all()
	set_process(on)
	if on:
		_process(0.0)


func _restyle(n: Node) -> void:
	if n is Control:
		if n.has_method("set_glass"):
			# It restyles its own frames.
			n.set_glass(on)
		elif n is Button:
			for state: String in BUTTON_STATES:
				_swap(n, state)
		elif n is PanelContainer:
			_swap(n, "panel")
		if n is Label or n is Button:
			_outline(n)
		(n as Control).queue_redraw()
	for c in n.get_children():
		_restyle(c)


## Puts the glass twin of control `c`'s frame `state` over it, remembering the frame it had; off,
## puts that back.
func _swap(c: Control, state: String) -> void:
	var key := StringName("wood_" + state)
	if on:
		if c.has_meta(key):
			return
		var had: StyleBox = c.get_theme_stylebox(state) if c.has_theme_stylebox_override(state) else null
		c.set_meta(key, had if had != null else false)
		var box := c.get_theme_stylebox(state)
		var glass: StyleBox = UiStyle.glass_of(box)
		if glass == box:
			return
		if state == "focus":
			glass = StyleBoxEmpty.new()
		c.add_theme_stylebox_override(state, glass)
	else:
		if not c.has_meta(key):
			return
		var had: Variant = c.get_meta(key)
		c.remove_meta(key)
		if had is StyleBox:
			c.add_theme_stylebox_override(state, had)
		else:
			c.remove_theme_stylebox_override(state)


## Edges the letters of `c` dark on glass, so they read over a bright ground under it (snow, sand);
## a control already edged keeps its own.
func _outline(c: Control) -> void:
	if on:
		if c.has_theme_constant_override("outline_size"):
			return
		# Dark letters (the amber action button's) need no dark edge.
		if c.get_theme_color("font_color").get_luminance() < 0.5:
			return
		c.set_meta(&"glass_outline", true)
		c.add_theme_constant_override("outline_size", OUTLINE)
		c.add_theme_color_override("font_outline_color", OUTLINE_COLOR)
	elif c.has_meta(&"glass_outline"):
		c.remove_meta(&"glass_outline")
		c.remove_theme_constant_override("outline_size")
		c.remove_theme_color_override("font_outline_color")


func _process(_delta: float) -> void:
	var game = hud.game
	if game == null or game.view == null:
		return
	var view = game.view
	if view.get("graded_vp") == null:
		return
	var sun: DirectionalLight3D = game.sky.sun if game.sky != null else null
	var color := sun.light_color if sun != null else Color.WHITE
	GlassBox.follow(view.graded_vp.get_texture(), view.container.position, view.view_scale, _light_dir(game),
		_light_power(game), color)


## Towards the sun on the screen (y down), or the moon's way at night: the sky's direction over the
## ground turned as the camera is turned.
func _light_dir(game) -> Vector2:
	var sky = game.sky
	if sky == null:
		return Vector2(-0.6, -0.8)
	# The sky's light: the sun by day, the moon by night (Sky._aim_sun).
	var to: Vector3 = sky.to_sun
	var flat := Vector2(to.x, to.z)
	if flat.length() < 0.05:
		return Vector2(-0.6, -0.8)
	return flat.normalized().rotated(-float(game.view.turn))


func _light_power(game) -> float:
	var sky = game.sky
	if sky == null or sky.sun == null:
		return 1.0
	# The sun's full light (Sky: 0.85) lights the rims fully; the moon's dimmer, never less than MOON_POWER.
	return clampf(sky.sun.light_energy / 0.85, MOON_POWER, 1.0)
