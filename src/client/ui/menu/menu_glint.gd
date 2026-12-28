extends TextureRect
## The glint over the game's name in the main menu (main_menu.gd). Every EVERY seconds a
## slanted band of light crosses the letters of the logo in SWEEP seconds: it starts very narrow
## MARGIN pixels beyond the name's left edge, grows wider as it goes, widest (WIDEST,
## 4–5 letters) over the middle, and narrows the same way to end beyond the right edge,
## so the narrow ends are never seen on the letters. It lights the letters alone, not the
## board and the clover: the logo's own shader (`logo_material`) with their mask, LETTERS. It keeps its own
## clock, moved by `advance` while the logo is shown (it used to run on the landscape's clock and froze
## where it was once the landscape faded over a loaded world).
## The bloom: this node lies over the logo and adds a soft glow round the lit letters. Its picture, GLOW,
## is the letters' mask a quarter of its size (a cheap blur); the shader blurs it a little more and
## keeps it under the band only.
## The New Year hat: from 15 December to 15 January by the device's clock (`hat_season`)
## the far end of the board wears a hat, leaning outwards (the picture
## assets/ui/santa_hat.png, drawn by tools/art/player/santa_hat.py).
## The pictures and the places in them (LogoPlaces) are made by tools/art/logo/make_logo.py.

const Calm := preload("res://src/client/common/calm.gd")
const LogoPlaces := preload("res://src/client/ui/menu/logo_places.gd")

## Seconds between the starts of two glints.
const EVERY := 4.0
## The same while something is made behind the menu, which waits for each glint to pass (Calm).
const EVERY_WORKING := 12.0
## Seconds a glint takes to cross the name.
const SWEEP := 1.6
## Pixels beyond each edge of the name where the band starts and ends.
const MARGIN := 20.0
## The band's width over the middle of the name, in pixels (a letter is 24); never over half
## the name, so a short name is not lit whole.
const WIDEST := 110.0
const LETTERS_PICTURE := "res://assets/ui/logo_letters.png"
const GLOW_PICTURE := "res://assets/ui/logo_glow.png"
const HAT_PICTURE := "res://assets/ui/santa_hat.png"
## Where the hat's picture stands from the board's upper right corner.
const HAT_AT := Vector2(-20.0, -15.0)

## 1 the hat always, 0 never, -1 by the date (tools/shot.gd sets it).
static var hat_override := -1

## The band, shared by both shaders: how much light falls at `p` (the logo's own pixels).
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
const LOGO_SHADER := """
shader_type canvas_item;
uniform sampler2D letters : filter_nearest;
varying vec2 local;
void vertex() { local = VERTEX; }
void fragment() {
	float lit = step(0.5, texture(letters, UV).a);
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

## The shader material of the logo itself (main_menu.gd puts it on the logo).
var logo_material: ShaderMaterial
var _logo: Control
## Past the first glint: in the menu's first seconds the rest of the game loads behind it.
var _time := SWEEP
var _hat_checked := false


func _init(logo: Control) -> void:
	_logo = logo
	logo_material = ShaderMaterial.new()
	logo_material.shader = Shader.new()
	logo_material.shader.code = LOGO_SHADER.replace("varying", BAND + "varying")
	logo_material.set_shader_parameter("letters", load(LETTERS_PICTURE))
	var glow := ShaderMaterial.new()
	glow.shader = Shader.new()
	glow.shader.code = GLOW_SHADER.replace("uniform float pad", BAND + "uniform float pad")
	glow.set_shader_parameter("pad", float(LogoPlaces.GLOW_PAD))
	material = glow
	var span := LogoPlaces.LETTERS
	for m: ShaderMaterial in [logo_material, glow]:
		m.set_shader_parameter("sweep", -1.0)
		m.set_shader_parameter("span", Vector2(span.position.x, span.end.x))
		m.set_shader_parameter("mid_y", span.get_center().y)
		m.set_shader_parameter("margin", MARGIN)
		m.set_shader_parameter("widest", minf(WIDEST, span.size.x * 0.5))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	texture = load(GLOW_PICTURE)
	position = -Vector2.ONE * LogoPlaces.GLOW_PAD
	size = texture.get_size() * 4.0
	visible = false


## Moves the glint on by `delta` seconds; called every frame the logo is shown.
func advance(delta: float) -> void:
	_time += delta
	if _time >= (EVERY_WORKING if Calm.working() else EVERY):
		# Its turn: once nothing holds the picture any more.
		_time = 0.0 if Calm.may_move() else _time
		Calm.move()
	var sweep := _time / SWEEP if _time < SWEEP else -1.0
	if sweep >= 0.0:
		Calm.move()
	for m: ShaderMaterial in [logo_material, material]:
		m.set_shader_parameter("sweep", sweep)
	visible = sweep >= 0.0
	if not _hat_checked:
		_hat_checked = true
		if hat_override == 1 or (hat_override == -1 and hat_season(Time.get_date_dict_from_system())):
			_wear_hat()


func _wear_hat() -> void:
	var hat := TextureRect.new()
	hat.texture = load(HAT_PICTURE)
	hat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hat.position = Vector2(LogoPlaces.BOARD.end.x, LogoPlaces.BOARD.position.y) + HAT_AT
	_logo.add_child(hat)


## True from 15 December to 15 January (a date of Time.get_date_dict_from_system).
static func hat_season(date: Dictionary) -> bool:
	var month := int(date.get("month", 0))
	var day := int(date.get("day", 0))
	return (month == 12 and day >= 15) or (month == 1 and day <= 15)
