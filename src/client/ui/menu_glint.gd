extends TextureRect
## The glint over the game's name in the main menu (main_menu.gd). Every EVERY seconds a
## slanted band of light crosses the letters in SWEEP seconds: it starts very narrow
## MARGIN pixels beyond the name's left edge, grows wider as it goes, widest (WIDEST,
## 4–5 letters) over the middle, and narrows the same way to end beyond the right edge,
## so the narrow ends are never seen on the letters. It lights the letters, not their
## dark outline: the name's own shader (`name_material`). It keeps its own clock, moved by
## `advance` while the name is shown (it used to run on the landscape's clock and froze
## where it was once the landscape faded over a loaded world).
## The bloom: this node lies over the name and adds a soft glow round the lit letters,
## past their outline. The letters' mask is drawn once in a SubViewport and read back
## (`_make_mask`), shrunk twice (a cheap blur, no per-pixel loop in GDScript), and the
## shader blurs it a little more and keeps it under the band only; until it is made, and
## where reading back gives nothing (the headless tests), there is no glow.
## The New Year hat: from 15 December to 15 January by the device's clock (`hat_season`)
## the last letter wears a hat on its upper right corner, leaning outwards (the picture
## assets/ui/santa_hat.png, drawn by tools/art/santa_hat.py), placed from the name's own
## width so any name wears it; the sparrow keeps off that letter (`hat_left`).

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Journal := preload("res://src/shared/log/journal.gd")
const Calm := preload("res://src/client/common/calm.gd")

## Seconds between the starts of two glints.
const EVERY := 4.0
## The same while something is made behind the menu, which waits for each glint to pass (Calm).
const EVERY_WORKING := 12.0
## Seconds a glint takes to cross the name.
const SWEEP := 1.6
## Pixels beyond each edge of the name where the band starts and ends.
const MARGIN := 20.0
## The band's width over the middle of the name, in pixels (a letter is 32); never over half
## the name, so a short name is not lit whole.
const WIDEST := 130.0
## Pixels of room round the name for the glow.
const PAD := 16
const HAT_PICTURE := "res://assets/ui/santa_hat.png"
## Where the hat's picture stands from the name's right edge and the top of its capitals.
const HAT_AT := Vector2(-24.0, -14.0)
## Pixels of a letter of the name, kept free of the sparrow under the hat.
const LETTER := 32.0

## 1 the hat always, 0 never, -1 by the date (tools/shot.gd sets it).
static var hat_override := -1

## The band, shared by both shaders: how much light falls at `p` (the name's own pixels).
## `soft` 0 gives the band's two steps (0.7 in the middle, 0.35 at its sides); over 0 a
## smooth edge that much wider, for the glow.
const BAND := """
uniform float sweep = -1.0;
uniform vec2 span = vec2(0.0);
uniform float mid_y = 0.0;
uniform float margin = 20.0;
uniform float widest = 130.0;
float band(vec2 p, float soft) {
	if (sweep < 0.0) return 0.0;
	float c = span.x - margin + sweep * (span.y - span.x + 2.0 * margin);
	float s = sin(3.14159265 * sweep);
	float w = 2.0 + (widest - 2.0) * s * s;
	float fringe = max(1.0, w * 0.12);
	w *= 0.5;
	float d = abs(p.x + (p.y - mid_y) * 0.6 - c);
	if (soft > 0.0) return 1.0 - smoothstep(w, w + fringe + soft, d);
	return d <= w ? 0.7 : (d <= w + fringe ? 0.35 : 0.0);
}
"""
const NAME_SHADER := """
shader_type canvas_item;
varying vec2 local;
void vertex() { local = VERTEX; }
void fragment() {
	float lit = step(0.35, dot(COLOR.rgb, vec3(0.3, 0.5, 0.2)));
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0, 0.96, 0.84), band(local, 0.0) * lit);
}
"""
const GLOW_SHADER := """
shader_type canvas_item;
render_mode blend_add;
uniform float pad = 16.0;
varying vec2 local;
void vertex() { local = VERTEX - vec2(pad); }
void fragment() {
	float b = band(local, 6.0);
	float m = 0.0;
	if (b > 0.0) {
		vec2 t = TEXTURE_PIXEL_SIZE;
		m = 4.0 * texture(TEXTURE, UV).a;
		m += 2.0 * (texture(TEXTURE, UV + vec2(t.x, 0.0)).a + texture(TEXTURE, UV - vec2(t.x, 0.0)).a
			+ texture(TEXTURE, UV + vec2(0.0, t.y)).a + texture(TEXTURE, UV - vec2(0.0, t.y)).a);
		m += texture(TEXTURE, UV + t).a + texture(TEXTURE, UV - t).a
			+ texture(TEXTURE, UV + vec2(t.x, -t.y)).a + texture(TEXTURE, UV + vec2(-t.x, t.y)).a;
		m /= 16.0;
	}
	COLOR = vec4(vec3(1.0, 0.9, 0.67) * clamp(m * 1.4 * b, 0.0, 1.0) * 0.9, 1.0);
}
"""

## The shader material of the name itself (main_menu.gd puts it on the name's Label).
var name_material: ShaderMaterial
var _name: Label
## Past the first glint: in the menu's first seconds the rest of the game loads behind it.
var _time := SWEEP
## 0 nothing asked, 1 the mask is being drawn, 2 done (with or without a mask).
var _mask_state := 0
## The hat over the last letter, made on the first `advance` in its season, else null.
var _hat: TextureRect
var _hat_checked := false


func _init(name_label: Label) -> void:
	_name = name_label
	name_material = ShaderMaterial.new()
	name_material.shader = Shader.new()
	name_material.shader.code = NAME_SHADER.replace("varying", BAND + "varying")
	var glow := ShaderMaterial.new()
	glow.shader = Shader.new()
	glow.shader.code = GLOW_SHADER.replace("uniform float pad", BAND + "uniform float pad")
	glow.set_shader_parameter("pad", float(PAD))
	material = glow
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	visible = false


## Moves the glint on by `delta` seconds; called every frame the name is shown.
func advance(delta: float) -> void:
	if _name.size.x <= 0.0:
		return
	if _mask_state == 0 and is_inside_tree():
		_mask_state = 1
		_make_mask()
	_time += delta
	if _time >= (EVERY_WORKING if Calm.working() else EVERY):
		# Its turn: once nothing holds the picture any more.
		_time = 0.0 if Calm.may_move() else _time
		Calm.move()
	var sweep := _time / SWEEP if _time < SWEEP else -1.0
	if sweep >= 0.0:
		Calm.move()
	var text_w := UiStyle.text_width(_name.text, _name.get_theme_font_size("font_size"))
	var left := floorf((_name.size.x - text_w) * 0.5)
	var span := Vector2(left, left + text_w)
	var mid := _name.size.y * 0.5
	for m: ShaderMaterial in [name_material, material]:
		m.set_shader_parameter("sweep", sweep)
		m.set_shader_parameter("span", span)
		m.set_shader_parameter("mid_y", mid)
		m.set_shader_parameter("margin", MARGIN)
		m.set_shader_parameter("widest", minf(WIDEST, text_w * 0.5))
	visible = texture != null and sweep >= 0.0
	if not _hat_checked:
		_hat_checked = true
		if hat_override == 1 or (hat_override == -1 and hat_season(Time.get_date_dict_from_system())):
			_hat = TextureRect.new()
			_hat.texture = load(HAT_PICTURE)
			_hat.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_hat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_name.add_child(_hat)
	if _hat != null:
		var caps := floorf(mid - _name.get_theme_font_size("font_size") * 0.34)
		_hat.position = Vector2(span.y, caps) + HAT_AT


## True from 15 December to 15 January (a date of Time.get_date_dict_from_system).
static func hat_season(date: Dictionary) -> bool:
	var month := int(date.get("month", 0))
	var day := int(date.get("day", 0))
	return (month == 12 and day >= 15) or (month == 1 and day <= 15)


## Where the letter under the hat begins in the name's pixels; INF with no hat.
func hat_left() -> float:
	if _hat == null:
		return INF
	return _hat.position.x - HAT_AT.x - LETTER


## Draws the name's letters white on nothing once, reads them back and keeps them, shrunk
## to a quarter, as this node's texture.
func _make_mask() -> void:
	var view := SubViewport.new()
	view.transparent_bg = true
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var room := Vector2i(_name.size.ceil()) + Vector2i(PAD, PAD) * 2
	view.size = room
	var letters := Label.new()
	letters.theme = UiStyle.theme()
	letters.text = _name.text
	letters.add_theme_font_size_override("font_size", _name.get_theme_font_size("font_size"))
	letters.add_theme_color_override("font_color", Color.WHITE)
	# The same outline, unseen, so the letters take the same place as the name's.
	letters.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
	letters.add_theme_constant_override("outline_size", _name.get_theme_constant("outline_size"))
	letters.horizontal_alignment = _name.horizontal_alignment
	letters.position = Vector2(PAD, PAD)
	letters.size = _name.size
	view.add_child(letters)
	add_child(view)
	await RenderingServer.frame_post_draw
	var img: Image = view.get_texture().get_image() if is_instance_valid(view) else null
	if is_instance_valid(view):
		view.queue_free()
	_mask_state = 2
	if img == null or img.is_empty() or img.get_width() < 8 or img.get_height() < 8:
		return
	img.convert(Image.FORMAT_RGBA8)
	img.shrink_x2()
	img.shrink_x2()
	texture = ImageTexture.create_from_image(img)
	position = Vector2(-PAD, -PAD)
	size = Vector2(room)
	Journal.debug("ui", "menu glint mask %dx%d" % [img.get_width(), img.get_height()])
