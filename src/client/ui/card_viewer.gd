extends Control
## A collectible card on the whole screen, alive (CardStage): from its page in the album, from a wall it hangs on, from
## the bag. A shade over what is behind, a light of its shelf's colour round the card, its name, its grade and (upright,
## where there is room) its description under it. A finger turns
## it; a tap beside it, Esc or the phone's «back» put it away. It is a system window (Hud.SYSTEM_MENU): the world behind
## is blurred, and one of this device alone stands still.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Shade := preload("res://src/client/ui/kit/shade.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Cards := preload("res://src/shared/content/cards.gd")
const CardFace := preload("res://src/client/ui/card_face.gd")
const CardStage := preload("res://src/client/ui/card_stage.gd")

signal closed

const SHADE := Color(0.03, 0.03, 0.04, 0.62)
## A finger may still be on its way through the page it was opened from.
const GRACE := 0.35
const FADE_IN := 0.25
## The light behind a card of each shelf.
const GLOW := {"place": Color("12806e"), "sky": Color("3d49c0"), "beast": Color("8c4a18"), "craft": Color("5a6b80"),
	"fight": Color("a32440"), "road": Color("17729c"), "build": Color("9c3a22"), "food": Color("4f8f24"),
	"find": Color("7437ab"), "crew": Color("a33a7e")}
## The most of the screen the card takes, across and down: rocking it comes to the screen's sides and no further; the
## room under it for what is said, and how wide that is at most.
const SHARE := Vector2(0.97, 0.94)
const UNDER := 34.0
const SAID := 300.0

var stage := CardStage.new()
var _card := {}
var _grade := 0
var _said: PanelContainer
var _about: Label
var _age := 0.0
var _gone := false


## Card `id` in grade `grade`.
func _init(id: String, grade: int) -> void:
	_card = Cards.get_record(id)
	_grade = clampi(grade, 0, Cards.GRADES.size() - 1)


func _ready() -> void:
	theme = UiStyle.theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	modulate.a = 0.0
	add_child(Shade.new(SHADE))
	var glow := TextureRect.new()
	var g := Gradient.new()
	var c: Color = GLOW.get(_card.get("category", ""), Color.WHITE)
	g.set_color(0, Color(c, 0.75))
	g.set_color(1, Color(c, 0.0))
	var light := GradientTexture2D.new()
	light.gradient = g
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(0.5, 0.5)
	light.fill_to = Vector2(1.0, 0.5)
	light.width = 96
	light.height = 96
	glow.texture = light
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.name = "Glow"
	add_child(glow)
	add_child(stage)
	_said = PanelContainer.new()
	_said.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lines := Kit.column(6)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_said.add_child(lines)
	var line := UiStyle.label(Lang.line("[card_and_grade]", [_card.get("title", ""), Cards.GRADE_NAMES[_grade]]), UiStyle.ACCENT)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lines.add_child(line)
	_about = Kit.note(_card.get("description", ""), SAID, UiStyle.INK)
	_about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lines.add_child(_about)
	add_child(_said)
	resized.connect(_lay)
	_lay()
	stage.show_card(_card, _grade)


func _lay() -> void:
	_about.visible = size.y > size.x and _about.text != ""
	_about.custom_minimum_size.x = minf(SAID, size.x - 48.0)
	_said.reset_size()
	var under := maxf(UNDER, _said.get_combined_minimum_size().y + 8.0)
	var zoom := minf(size.x * SHARE.x / CardFace.CANVAS.x, (size.y - under) * SHARE.y / CardFace.CANVAS.y)
	stage.size = (CardFace.BODY * zoom).floor()
	stage.position = Vector2((size.x - stage.size.x) * 0.5, (size.y - under - stage.size.y) * 0.5).floor()
	var glow: TextureRect = get_node("Glow")
	glow.size = Vector2.ONE * stage.size.y * 1.5
	glow.position = stage.position + stage.size * 0.5 - glow.size * 0.5
	_said.position = Vector2((size.x - _said.size.x) * 0.5, minf(stage.position.y + stage.size.y + 2.0, size.y - under)).floor()


func _process(delta: float) -> void:
	_age += delta
	modulate.a = minf(1.0, _age / FADE_IN)


## Puts the card away.
func close() -> void:
	if _gone:
		return
	_gone = true
	visible = false
	closed.emit()
	queue_free()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if not event.pressed and _age >= GRACE:
			close()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and event.physical_keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		get_viewport().set_input_as_handled()
		close()
