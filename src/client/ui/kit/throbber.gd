extends Control
## The throbber: something is being asked for or loaded, and nobody can tell how far it is (what can be told has the
## loading cover's strip). The dots' bead (dot.gd) hollowed out, a light running round it, in the cream of the texts: no
## dot has that colour, as nothing is known yet. It stands beside the words that say what is awaited (Kit.throbber) or
## in the red dot's place on a button (Kit.busy, a child of its Dot), turns by itself while it shows, all of them in
## step, and does nothing hidden.

const UiStyle := preload("res://src/client/common/ui_style.gd")

## A hex digit is how far round the ring a pixel lies, clockwise from the top; "#" the outline, "." nothing.
const RING: Array[String] = [
	"..####..",
	".#ef01#.",
	"#def022#",
	"#cc##33#",
	"#bb##44#",
	"#aa8765#",
	".#9876#.",
	"..####..",
]
const SIDE := 8
## The light from its head back, a letter of TONES for each sixteenth of the turn.
const TRAIL := "ddddccccbbbaaaaa"
const TONES := {
	"#": Color("#140e09"),
	"a": Color("#4d402f"),
	"b": Color("#a8936c"),
	"c": Color("#ecdcb6"),
	"d": Color("#ffffff"),
}
## How long the light takes to go round, msec.
const TURN_MS := 960

static var _strip: Texture2D

## The step drawn last (`step_now`).
var _step := 0


func _init() -> void:
	custom_minimum_size = Vector2(SIDE, SIDE)
	# In a line of text: in its middle, and no taller.
	size_flags_vertical = SIZE_SHRINK_CENTER
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_process(is_visible_in_tree())


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		set_process(is_visible_in_tree())


func _process(_delta: float) -> void:
	if step_now() != _step:
		queue_redraw()


func _draw() -> void:
	_step = step_now()
	draw_texture_rect_region(strip(), Rect2(0, 0, SIDE, SIDE), Rect2(_step * SIDE, 0, SIDE, SIDE))


## How far round the light is now, in sixteenths of the turn.
static func step_now() -> int:
	@warning_ignore("integer_division")
	return Time.get_ticks_msec() * TRAIL.length() / TURN_MS % TRAIL.length()


## The steps of the turn side by side, made once: one picture, as each new one sends the whole page of small pictures
## to the graphics card again (UiStyle.UiAtlas).
static func strip() -> Texture2D:
	if _strip == null:
		var n := TRAIL.length()
		var img := Image.create_empty(SIDE * n, SIDE, false, Image.FORMAT_RGBA8)
		for y in SIDE:
			for x in SIDE:
				var at := RING[y][x]
				if at == ".":
					continue
				for i in n:
					img.set_pixel(i * SIDE + x, y, TONES["#" if at == "#" else TRAIL[posmod(i - at.hex_to_int(), n)]])
		_strip = UiStyle.UiAtlas.add(img, "throbber")
	return _strip
