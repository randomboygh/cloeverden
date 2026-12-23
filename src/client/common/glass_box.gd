extends "res://src/client/common/patch_box.gd"
## A frame of the HUD in the «Стекло» style (the setting `glass_hud`): a lens of pixel glass over the
## world, drawn by shaders/ui_glass.gdshader on a canvas item of its own behind what the control
## draws (its text, its icon), so one shared material per look draws every frame of that look.
## Made from a frame of the wooden style by UiStyle.glass_of; GlassBox.follow gives the materials
## where the world's picture stands every frame.

const GlassShader := preload("res://shaders/ui_glass.gdshader")
## The same glass over the screen itself, while no world's picture is given (the main menu).
const ScreenShader := preload("res://shaders/ui_glass_screen.gdshader")

## The looks (the shader's `kind`).
enum { CLEAR, AMBER, SUNK, SUNK_LIT, MILKY, WINDOW }

## Corners' radius, UI pixels (the shader takes at most half the shorter side: a capsule).
@export var radius := 6.0
## One of the looks above.
@export var kind := CLEAR
## Drawn pressed: darker, the lens flatter.
@export var pressed := false
## The colour of the AMBER look (the action button's amber; a red or green button's own).
@export var tint := Color(0.91, 0.62, 0.2)
## The wooden frame it was made from (UiStyle.glass_of), put back when the style is turned off.
var wood: StyleBox
## Drawn on a window: it sees that window's sheet (the WINDOW look) rather than the world.
@export var inside := false

## The materials by look: "kind:radius:pressed" -> ShaderMaterial.
static var _materials := {}
## The canvas items behind each control's own that GlassBoxes drew on: [its RID, layer] -> the glass's RID.
static var _behind := {}
## The world's picture and where it stands, as last given (follow), for materials made after.
static var _world: Texture2D
static var _shift := Vector2.ZERO
static var _scale := 1.0
static var _light := Vector2(-0.6, -0.8)
static var _power := 1.0
static var _color := Color.WHITE


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	draw_tinted(to_canvas_item, rect, Color.WHITE)


func draw_tinted(to_canvas_item: RID, rect: Rect2, tint: Color) -> void:
	draw_layer(to_canvas_item, rect, tint, 0)


## Draws the glass on its `layer`-th item behind `to_canvas_item`: a control drawing more than one
## glass (the stick's base and knob) gives each its own, drawn in the order first made.
func draw_layer(to_canvas_item: RID, rect: Rect2, tint: Color, layer: int) -> void:
	var a := modulate_color.a * tint.a
	if a <= 0.0:
		# A frame shown as nothing (a button's focus) leaves the glass drawn under it.
		return
	var key := [to_canvas_item, layer]
	var item: RID = _behind.get(key, RID())
	if not item.is_valid():
		item = RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_parent(item, to_canvas_item)
		RenderingServer.canvas_item_set_draw_behind_parent(item, true)
		_behind[key] = item
	RenderingServer.canvas_item_clear(item)
	RenderingServer.canvas_item_set_material(item, material().get_rid())
	RenderingServer.canvas_item_add_rect(item, rect.grow(GROW), Color(1, 1, 1, a))


## UI pixels round the frame the glass draws in (its shadow); the shader's GROW.
const GROW := 2.0


## The material of this look, made on first use.
func material() -> ShaderMaterial:
	var key := "%d:%d:%d:%d:%s:%s" % [kind, int(radius), int(pressed), int(inside), tint.to_html(false) if kind == AMBER else "",
		notch if notch != Vector2.ZERO else ""]
	var m: ShaderMaterial = _materials.get(key)
	if m == null:
		m = ShaderMaterial.new()
		m.shader = GlassShader if _world != null else ScreenShader
		m.set_shader_parameter("radius", radius)
		m.set_shader_parameter("kind", kind)
		m.set_shader_parameter("pressed", pressed)
		m.set_shader_parameter("inside", inside)
		m.set_shader_parameter("tint_color", tint)
		m.set_shader_parameter("notch", notch)
		_set_world(m)
		_materials[key] = m
	return m


## Gives every glass the world's picture `world`, its top left on the screen `shift` and its
## screen pixels per picture pixel `scale`, and the light: `light` towards it on the screen, `power`
## how bright the rims are, `color` the glint's colour. Called every frame while the style is on; writes only what changed.
static func follow(world: Texture2D, shift: Vector2, scale: float, light: Vector2, power: float,
		color := Color.WHITE) -> void:
	if world == _world and shift == _shift and scale == _scale and light.is_equal_approx(_light) \
			and is_equal_approx(power, _power) and color.is_equal_approx(_color):
		return
	_color = color
	if (world == null) != (_world == null):
		# The world came or went (the game started, or the menu's landscape again): the other shader.
		for m: ShaderMaterial in _materials.values():
			m.shader = GlassShader if world != null else ScreenShader
	_world = world
	_shift = shift
	_scale = scale
	_light = light
	_power = power
	for m: ShaderMaterial in _materials.values():
		_set_world(m)


static func _set_world(m: ShaderMaterial) -> void:
	if _world != null:
		m.set_shader_parameter("world", _world)
		m.set_shader_parameter("world_soft", _world)
	m.set_shader_parameter("shift", _shift)
	m.set_shader_parameter("view_scale", _scale)
	m.set_shader_parameter("light_dir", _light)
	m.set_shader_parameter("light_power", _power)
	m.set_shader_parameter("light_color", _color)


## Forgets the world's picture (its game is gone): the glass sees the screen again, as on the menu.
static func forget_world() -> void:
	follow(null, Vector2.ZERO, 1.0, Vector2(-0.6, -0.8), 1.0)


## Takes the glass away from every control (the wooden style back): the items behind are freed;
## a control drawn again in glass makes its own anew.
static func clear_all() -> void:
	for item: RID in _behind.values():
		RenderingServer.free_rid(item)
	_behind = {}
