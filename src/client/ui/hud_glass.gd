extends Node
## The HUD's «Стекло» style (the setting `glass_hud`; the user's pilot of a liquid-glass look,
## 2026-12-21): the frames of what stands on the screen all the time (HudFade.parts: the hotbar, the
## corner's buttons, the minimap, the clock, the touch controls) become lenses of pixel glass over
## the world (GlassBox, shaders/ui_glass.gdshader); the windows and everything else of the interface
## become sheets of denser glass with their rows, buttons and slots on them (UiStyle.set_glass: the
## frames made while it is on are glass; the ones already made are turned here). Every frame it gives
## the glass where the world's picture stands and where the sun or the moon is.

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
## UiStyle.glass_turns when the frames were last turned (set_on).
var _turns_seen := 0


func _init(h) -> void:
	hud = h
	name = "HudGlass"
	set_process(false)


## Turns the style on or off; the parts are restyled at once.
func set_on(v: bool) -> void:
	if v == on:
		# Off, but the style was glass since the last turn (on from the start, then wooden from the main
		# menu, before the world and the HUD's own turn): the frames made then are glass, turn them back,
		# the HUD's parts' too (never swapped by _restyle, they have no wood remembered).
		if not on and UiStyle.glass_turns != _turns_seen:
			_restyle_made([])
		_turns_seen = UiStyle.glass_turns
		return
	on = v
	var parts: Array = hud.fader.parts()
	# The health and stamina stand on the screen all the time too (they fade by themselves).
	if hud.vitals != null:
		parts.append(hud.vitals)
	for part: Node in parts:
		_restyle(part)
	UiStyle.set_glass(on)
	_restyle_made(parts)
	_turns_seen = UiStyle.glass_turns
	if not on:
		GlassBox.clear_all()
	set_process(on)
	if on:
		_process(0.0)


## The rest of the interface (the windows, the messages, the main menu and the death screen beside
## the HUD): its own frames, the theme's follow UiStyle.set_glass; the HUD's `parts` are left out.
func _restyle_made(parts: Array) -> void:
	for c in hud.get_children():
		if not parts.has(c):
			_restyle_rest(c, parts)
	var game = hud.game
	if game != null:
		for key: String in ["menu", "death_screen"]:
			var screen = game.get(key)
			if screen is Node:
				_restyle_rest(screen, parts)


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


## Turns the frames control `n` and those under it were given (not the theme's, which follow
## UiStyle.set_glass) into glass on a window, or back into the wooden ones they were made from;
## the HUD's own parts (`parts`) are left to _restyle.
func _restyle_rest(n: Node, parts: Array) -> void:
	if parts.has(n):
		return
	if n.has_method("set_glass_inside"):
		n.set_glass_inside(on)
	if n is Control:
		var c := n as Control
		for state: String in _frame_names(c):
			if not c.has_theme_stylebox_override(state):
				continue
			var box := c.get_theme_stylebox(state)
			var twin: StringName = &"glass_twin" if on else &"wood_twin"
			if box.has_meta(twin):
				# A flat frame with a twin for the other style (UiStyle.twins).
				c.add_theme_stylebox_override(state, box.get_meta(twin))
			elif on and not box is GlassBox:
				var g: StyleBox = UiStyle.glass_of(box, true)
				if g != box:
					c.add_theme_stylebox_override(state, g)
			elif not on and box is GlassBox and (box as GlassBox).wood != null:
				c.add_theme_stylebox_override(state, (box as GlassBox).wood)
		c.queue_redraw()
	for k in n.get_children():
		_restyle_rest(k, parts)


static func _frame_names(c: Control) -> Array:
	if c is Button:
		return BUTTON_STATES
	if c is LineEdit:
		return ["normal", "focus", "read_only"]
	if c is PanelContainer or c is Panel:
		return ["panel"]
	if c is Label:
		return ["normal"]
	return []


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
			# A frame made while the style was on is glass itself: its wood.
			c.add_theme_stylebox_override(state, UiStyle.wood_of(had))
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


func _exit_tree() -> void:
	# The game is gone (back to the menu, another world): its picture with it.
	GlassBox.forget_world()


func _process(_delta: float) -> void:
	var game = hud.game
	if game == null or game.view == null:
		return
	var view = game.view
	if view.get("graded_vp") == null:
		return
	var menu = game.get("menu")
	if menu != null and menu.is_open and menu.hides_world():
		# The menu's painted landscape covers the world: the glass sees the screen.
		GlassBox.forget_world()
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
