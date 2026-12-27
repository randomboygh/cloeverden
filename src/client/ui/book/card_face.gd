extends Control
## A collectible card drawn as a relief (shaders/card.gdshader, docs/systems/cards.md): the frame of its grade, its picture
## with the depth of the game's own scene, its name. It stands in the middle of the control as large as fits and turns by
## `turn`; what moves it is its owner's (CardViewer), a page of them is drawn once (CardSheet).

const Cards := preload("res://src/shared/content/cards.gd")
const Content := preload("res://src/shared/content/content.gd")
const CardNames := preload("res://src/client/ui/book/card_names.gd")
const SHADER := "res://shaders/card.gdshader"
const FRAME := "res://assets/ui/card_frame_%d.png"
const PALETTE := "res://assets/ui/card_palette.png"

## The canvas in the card's own pixels: the card is 192 x 272 in the middle of it, the rest what sticks out of its frame.
## BODY is the canvas without the room at its sides, which only the tips of the gem's crystals reach into.
const CANVAS := Vector2(248, 312)
const BODY := Vector2(224, 312)
const CARD := Vector2(192, 272)
## How far down a card goes from its ground, how far from it the eye is (the shader's FOOT, EYE).
const FOOT := 15.0
const EYE := 640.0
## The part of the canvas a picture covers (tools/art/cards/pictures.py).
const AREA := Vector2i(184, 220)
## How each grade is built: each window is deeper than the last, each scene stands out more and is richer in colour;
## `high`: nothing of its frame is higher; `sign`: where in the frame the shelf's sign goes. The shader's uniforms tell
## what the rest is.
const LOOKS := [
	{"deep": 5.0, "plate": 1.5, "high": 2.0, "room": 3.0, "raised": 0.0, "vivid": 1.0, "contrast": 1.0, "pop": -99.0, "sign": Vector2i(27, 257)},
	{"deep": 15.0, "plate": 6.0, "high": 12.5, "room": 8.0, "raised": 0.35, "vivid": 1.0, "contrast": 1.0, "pop": -99.0, "sign": Vector2i(99, 19)},
	{"deep": 26.0, "plate": 9.0, "high": 8.0, "room": 13.0, "raised": 0.6, "vivid": 1.12, "contrast": 1.06, "pop": -99.0, "sign": Vector2i(99, 14)},
	{"deep": 36.0, "plate": 11.0, "high": 11.0, "room": 18.0, "raised": 0.85, "vivid": 1.22, "contrast": 1.12, "pop": -19.0, "sign": Vector2i(99, 20)},
	{"deep": 48.0, "plate": 15.0, "high": 17.0, "room": 22.0, "raised": 1.0, "vivid": 1.32, "contrast": 1.16, "pop": 4.0, "sign": Vector2i(99, 21)},
]
## A thing of a collection (a card with `of`) has a thickness of its own before the frame: how much of its relief a row a
## grade, and how high that may be in all (tools/art/cards/pictures.py).
const THICK := [0.0, 0.0, 0.0, 0.45, 0.5]
const TALL := 30.0
## What a card without a picture (a mod's) shows, from its top to its foot.
const DUSK := [Color("5b6f8f"), Color("2b2636")]

static var _dusk: Texture2D

## The card's turn about its own middle, in radians: nodding, aside, in its plane.
var turn := Vector3.ZERO:
	set(v):
		turn = v
		_tell("turn", _basis())
		if moving:
			queue_redraw()
## How far it is moved, in its own pixels: down, towards the eye.
var lift := Vector3.ZERO:
	set(v):
		lift = v
		_tell("lift", v)
		if moving:
			queue_redraw()
## The clock its sparks go by, in seconds; the sweep of light across it, -1..2, none below -5; how far it is seen, 0..1.
var moment := 0.0:
	set(v):
		moment = v
		_tell("moment", v)
var shine := -9.0:
	set(v):
		shine = v
		_tell("shine", v)
var shown := 1.0:
	set(v):
		shown = v
		_tell("shown", v)
## The light it has turned into, its alpha how far (CardMaking).
var lit := Color(0, 0, 0, 0):
	set(v):
		lit = v
		_tell("lit", Vector4(v.r, v.g, v.b, v.a))
var card := {}
var grade := 0
## Nothing of the card shown is higher.
var high := 0.0
## The thing of a collection is shown alone (show_thing).
var whole := false
## A card that moves (CardStage, CardMaking): the control holds its BODY, and it is drawn as far past that as it reaches
## in its turn, never cut by its own rect.
var moving := false
## What of the canvas of a card that moves there is to draw, from its middle.
var own := Rect2(-CANVAS * 0.5, CANVAS)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = ShaderMaterial.new()
	material.shader = load(SHADER)


func _draw() -> void:
	if card.is_empty():
		return
	_tell("middle", size * 0.5)
	_tell("zoom", maxf(zoom(), 0.01))
	draw_rect(reach() if moving else Rect2(Vector2.ZERO, size), Color.WHITE)


## The control's rect the card (`own` of it) is seen in as it stands now.
func reach() -> Rect2:
	var way := _basis()
	var out := Rect2()
	for i in 8:
		var p := way * Vector3(own.position.x if i & 1 else own.end.x, own.position.y if i & 2 else own.end.y,
			high if i & 4 else -high if whole else -FOOT) + lift
		var at := Vector2(p.x, p.y) * EYE / maxf(EYE - p.z, 1.0)
		out = Rect2(at, Vector2.ZERO) if i == 0 else out.expand(at)
	return Rect2(out.position * zoom() + size * 0.5, out.size * zoom()).grow(2.0)


func _basis() -> Basis:
	return Basis(Vector3.BACK, turn.z) * Basis(Vector3.RIGHT, turn.x) * Basis(Vector3.UP, turn.y)


## Shows the thing of a collection alone, as it stands out of the picture of its card `c`: no frame, nothing behind it, a
## body as thick to the back as to the front, so that it turns all the way round.
func show_thing(c: Dictionary, names: CardNames) -> void:
	show_card(c, LOOKS.size() - 1, names)
	whole = true
	high = 0.75 + TALL * 0.75
	_tell("whole", true)
	_tell("high", high)


## Shows card `c` (a record) in grade `g` (0..4); `names` holds its name in row `row`. Of a sketch not whole yet only
## its `parts` got (1..3) are there, from part `from` on.
func show_card(c: Dictionary, g: int, names: CardNames, row := 0, parts := 4, from := 0) -> void:
	card = c
	whole = false
	_tell("whole", false)
	grade = clampi(g, 0, LOOKS.size() - 1)
	var look: Dictionary = LOOKS[grade]
	for k: String in look:
		_tell("sign_at" if k == "sign" else k, look[k])
	var thing: bool = c.get("of", "") != ""
	var thick: float = THICK[grade] if thing else 0.0
	high = maxf(look.high, 11.0 + look.pop + TALL * thick)
	_tell("high", high)
	_tell("thing", thing)
	_tell("thick", thick)
	_tell("gloss", c.get("gloss", 0.0))
	_tell("sheen", c.get("sheen", 0.0))
	_tell("grade", grade + 1)
	_tell("parts", clampi(parts, 1, 4) if grade == 0 else 4)
	_tell("part_from", clampi(from, 0, 3) if grade == 0 else 0)
	_tell("category", maxi(Cards.SIGNS.find(c.get("category", "")), 0))
	_tell("frame", load(FRAME % (grade + 1)))
	_tell("palette", load(PALETTE))
	_tell("words", names.get_texture())
	_tell("name_row", row)
	var t := Content.texture(Content.asset(c, c.picture)) if c.get("picture", "") != "" else null
	if t == null:
		t = _no_picture()
	_tell("picture", t)
	# A picture kept at half its size, with the panels tools/art/cards/make_cards.py makes or alone (a mod's).
	var fine := 2 if t.get_height() < AREA.y else 1
	_tell("fine", fine)
	_tell("panels", clampi(t.get_width() * fine / AREA.x, 1, 4))
	queue_redraw()


static func _no_picture() -> Texture2D:
	if _dusk == null:
		var img := Image.create(AREA.x / 2, AREA.y / 2, false, Image.FORMAT_RGB8)
		for y in img.get_height():
			img.fill_rect(Rect2i(0, y, img.get_width(), 1), DUSK[0].lerp(DUSK[1], y / float(img.get_height())))
		_dusk = ImageTexture.create_from_image(img)
	return _dusk


## How many of the control's pixels a pixel of the card takes.
func zoom() -> float:
	var held := BODY if moving else CANVAS
	return minf(size.x / held.x, size.y / held.y)


## How many points of a pixel are looked at: 1 is enough on a screen of small pixels.
func samples(n: int) -> void:
	_tell("samples", n)


func _tell(what: String, v: Variant) -> void:
	(material as ShaderMaterial).set_shader_parameter(what, v)
