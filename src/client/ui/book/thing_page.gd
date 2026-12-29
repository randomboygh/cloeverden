extends BoxContainer
## The page of a thing of a collection in the knowledge book (AlbumGrid; docs/systems/cards.md «Collections»): its card
## alive (CardStage) in the best grade it was ever got in, the five grades with the size each begins at (Specimens), the
## record, what it is. Upright the card stands over the rest, on a phone's side beside it. A tap on the card shows it on
## the whole screen (`looked`, CardViewer).

const Kit := preload("res://src/client/ui/kit/kit.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Cards := preload("res://src/shared/content/cards.gd")
const Specimens := preload("res://src/shared/game/player/specimens.gd")
const AlbumCard := preload("res://src/client/ui/book/album_card.gd")
const AlbumGrid := preload("res://src/client/ui/book/album_grid.gd")
const CardFace := preload("res://src/client/ui/book/card_face.gd")
const CardSheet := preload("res://src/client/ui/book/card_sheet.gd")
const CardStage := preload("res://src/client/ui/book/card_stage.gd")

## The card was tapped: it is to be shown on the whole screen, in this grade.
signal looked(id: String, grade: int)

## A small card of the ladder, the room under it for the size it begins at, what the rest asks for under the card.
const STEP := 38
const SIZE_H := 12
const REST := 190.0

var stage := CardStage.new()
var id := ""
## The grade shown, and the best there was; -1: the thing was never had.
var grade := -1
var best := -1
var _knows
var _side := Kit.column(6)
var _ladder := Control.new()
var _steps: Array[Button] = []
var _sheet := CardSheet.new()
var _text := Kit.column(4)
var _scroll: ScrollContainer
var _dark := Control.new()
var _wide := 0.0
var _laid := Vector2.ZERO


## `knowledge`: what the player had and the largest of each (Knowledge.seen, .records).
func _init(knowledge) -> void:
	_knows = knowledge
	vertical = true
	add_theme_constant_override("separation", 6)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.tapped.connect(func() -> void:
		if grade >= 0:
			looked.emit(id, grade))
	add_child(stage)
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.draw.connect(func() -> void: _draw_dark(_dark, Rect2(Vector2.ZERO, _dark.size), 2.0))
	stage.add_child(_dark)
	_side.size_flags_vertical = Control.SIZE_FILL
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_side)
	_ladder.draw.connect(_draw_ladder)
	_ladder.resized.connect(_lay_ladder)
	_side.add_child(_ladder)
	for g in Cards.GRADES.size():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		b.tooltip_text = Cards.GRADE_NAMES[g]
		b.pressed.connect(_step_picked.bind(g))
		var pic := TextureRect.new()
		pic.name = "Card"
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.material = CardSheet.over()
		b.add_child(pic)
		_ladder.add_child(b)
		_steps.append(b)
	_ladder.add_child(_sheet)
	_scroll = Kit.scroll(_text, false)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side.add_child(_scroll)


## Shows the card of thing `thing` in the best grade there was of it.
func show_card(thing: String) -> void:
	id = thing
	best = Specimens.grade(id, int(_knows.records.get(id, 0))) if _knows.seen.has(id) else -1
	grade = best
	_laid = Vector2.ZERO
	_put(false)
	_fill()
	_lay_ladder()
	_scroll.scroll_vertical = 0


## The card itself is elsewhere, on the whole screen: its place stays empty (AlbumCard.lend).
func lend() -> void:
	stage.modulate.a = 0.0
	stage.set_process(false)


## It is back from stage `s`; `knocked`: it has flown in and rocks from that.
func take_back(s: CardStage, knocked: bool) -> void:
	stage.modulate.a = 1.0
	stage.set_process(true)
	if knocked:
		stage.go_on(s)
		stage.knock(AlbumCard.LANDED)


## Where the card of `thing` lies on the page, a rectangle of the canvas; none while the page does not show it.
func place_of(thing: String) -> Rect2:
	return Kit.place_of(stage) if id == thing else Rect2()


## Lays the page out `wide` across and `tall` down.
func layout(wide: float, tall: float) -> void:
	_wide = wide
	var beside := tall < AlbumCard.LOW
	vertical = not beside
	stage.size_flags_horizontal = Control.SIZE_FILL if beside else Control.SIZE_EXPAND_FILL
	stage.custom_minimum_size = Vector2(minf(AlbumCard.STAGE.x, wide * 0.44), 0.0) if beside \
		else Vector2(0.0, clampf(tall - REST, AlbumCard.STAGE.x, AlbumCard.STAGE.y))
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL if beside else Control.SIZE_FILL
	_side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side.custom_minimum_size.x = wide - (stage.custom_minimum_size.x + 6.0 if beside else 0.0)
	if id != "":
		_fill()
		_lay_ladder.call_deferred()


func _put(flip: bool) -> void:
	stage.face.visible = grade >= 0
	_dark.visible = grade < 0
	_dark.queue_redraw()
	if grade >= 0:
		stage.show_card(Cards.get_record(id), grade, 4, flip)


func _fill() -> void:
	for c in _text.get_children():
		_text.remove_child(c)
		c.queue_free()
	var r := Cards.get_record(id)
	var record := int(_knows.records.get(id, 0))
	if record > 0:
		_text.add_child(Kit.section("card_" + Cards.sign_of(r), "[thing_grades_by]", Lang.f("[thing_record]", [Specimens.told(id, record)])))
	_note(r.get("description", "") if best >= 0 else "[album_not_found]", UiStyle.INK if best >= 0 else UiStyle.MUTED)
	_note("[thing_grades_note]", UiStyle.MUTED)
	_ladder.queue_redraw()


func _note(text: String, color: Color) -> void:
	var l := UiStyle.label(text, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = maxf(_side.custom_minimum_size.x - 2 * UiStyle.BAR_GAP, 60.0)
	Kit.text_room(l)
	_text.add_child(l)


# --- The ladder ------------------------------------------------------------------


func _lay_ladder() -> void:
	if id == "" or not is_inside_tree():
		return
	var across := maxf(_side.custom_minimum_size.x, _ladder.size.x)
	var each := floorf(across / _steps.size())
	var wide := minf(STEP, each - 8.0)
	var zoom := wide / AlbumGrid.CARD.size.x
	var tall := roundf(AlbumGrid.CARD.size.y * zoom)
	_ladder.custom_minimum_size = Vector2(0, tall + SIZE_H + 6)
	for g in _steps.size():
		_steps[g].position = Vector2(floorf(g * each + (each - wide) * 0.5), 3)
		_steps[g].size = Vector2(wide, tall + SIZE_H)
		var pic: TextureRect = _steps[g].get_node("Card")
		pic.position = -AlbumGrid.CARD.position * zoom
		pic.size = CardFace.CANVAS * zoom
	var pixels := CardFace.CANVAS * zoom * get_global_transform_with_canvas().get_scale().abs()
	if not pixels.is_equal_approx(_laid):
		_laid = pixels
		var r := Cards.get_record(id)
		_sheet.lay(_steps.size(), pixels, [r.title])
		for g in _steps.size():
			var pic: TextureRect = _steps[g].get_node("Card")
			pic.texture = _sheet.at(g)
			pic.visible = g <= best
			if pic.visible:
				_sheet.put(g, r, g, 4, 0)
	_ladder.queue_redraw()


func _draw_ladder() -> void:
	if id == "":
		return
	for g in _steps.size():
		var b := _steps[g]
		var card := Rect2(b.position, Vector2(b.size.x, b.size.y - SIZE_H))
		if g == grade:
			_ladder.draw_rect(card.grow(3), UiStyle.EDGE)
			_ladder.draw_rect(card.grow(2), UiStyle.ACCENT)
		if g > best:
			_draw_dark(_ladder, card, 1.0)
		else:
			_ladder.draw_rect(card, UiStyle.WELL_SHADE)
		var text := Specimens.told(id, Specimens.least(id, g))
		_ladder.draw_string(UiStyle.font(), Vector2(roundf(card.get_center().x - UiStyle.text_width(text) * 0.5), card.end.y + SIZE_H), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, UiStyle.INK if g <= best else UiStyle.MUTED)


## A step of the ladder tapped: grade `g` is shown, if there ever was one.
func _step_picked(g: int) -> void:
	if g == grade or g > best:
		return
	grade = g
	_put(true)
	_ladder.queue_redraw()


## A card never got, on `on` in the middle of `room`: a dark place with its shelf's sign `big` times as large and a question mark.
func _draw_dark(on: Control, room: Rect2, big: float) -> void:
	var r := Cards.get_record(id)
	if r.is_empty():
		return
	var zoom := minf(room.size.x / AlbumGrid.CARD.size.x, room.size.y / AlbumGrid.CARD.size.y) if big == 1.0 \
		else minf(room.size.x / CardFace.BODY.x, room.size.y / CardFace.BODY.y)
	var card := Rect2(room.get_center() - AlbumGrid.CARD.size * zoom * 0.5, AlbumGrid.CARD.size * zoom)
	card = Rect2(card.position.floor(), card.size.floor())
	on.draw_rect(card, UiStyle.EDGE)
	on.draw_rect(card.grow(-1), UiStyle.WELL_SHADE)
	var sign := UiStyle.icon("card_" + Cards.sign_of(r))
	var at := (card.get_center() - sign.get_size() * big * 0.5 - Vector2(0, 8 * big)).floor()
	on.draw_texture_rect(sign, Rect2(at, sign.get_size() * big), false, Color(1, 1, 1, 0.22))
	on.draw_string(UiStyle.font(), Vector2(roundf(card.get_center().x - 4 * big), roundf(card.get_center().y + 12 * big)), "?",
		HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(UiStyle.FONT_SIZE * big), UiStyle.HIGHLIGHT)
