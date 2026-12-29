extends BoxContainer
## The page of a collectible card in the knowledge book (AlbumGrid; docs/systems/cards.md): the card alive (CardStage) in
## the grade chosen, the ladder of what there is of it (the parts, then each grade), the button that puts the next one
## together, what the parts are got for (CardWays). A part that fits any card is added here, and a card of the grade
## chosen goes into the bag as a thing. Upright the card stands over the rest, on a phone's side beside it. A tap on the
## card shows it on the whole screen (`looked`, CardViewer).

const Kit := preload("res://src/client/ui/kit/kit.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Cards := preload("res://src/shared/content/cards.gd")
const Album := preload("res://src/shared/game/player/album.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const AlbumGrid := preload("res://src/client/ui/book/album_grid.gd")
const CardFace := preload("res://src/client/ui/book/card_face.gd")
const CardSheet := preload("res://src/client/ui/book/card_sheet.gd")
const CardStage := preload("res://src/client/ui/book/card_stage.gd")
const CardWays := preload("res://src/client/ui/book/card_ways.gd")

## The card was tapped: it is to be shown on the whole screen, in this grade.
signal looked(id: String, grade: int)
## `many` of them have just been put together in this grade: it is to be shown how (CardMaking).
signal made(id: String, grade: int, many: int)

## What the button says that puts a card of each grade together.
const MAKE := ["[album_make_sketch]", "[album_make_copper]", "[album_make_silver]", "[album_make_gold]", "[album_make_gem]"]
## A step of the ladder: the parts, then the grades; the room between two for the sign that leads on.
const STEPS := 6
const STEP_GAP := 10
const STEP_MOST := 32
const COUNT_H := 12
## Lower than this the card stands beside the rest, not over it.
const LOW := 330.0
## What the rest asks for under the card: the ladder, the row of buttons, a few lines of what the parts are got for.
const REST := 200.0
const STAGE := Vector2(150, 300)
## The knock of the card as it comes back to its place (CardStage.knock).
const LANDED := Vector3(2.4, -1.6, 620.0)

var album: Album
var stage := CardStage.new()
## The card shown and the grade it is shown in (-1: by the parts got of it).
var id := ""
var grade := -1
## Asks the server for `kind` with `args` (Connection.request).
var _ask: Callable
var _side := Kit.column(6)
var _ladder := Control.new()
var _steps: Array[Button] = []
var _sheet := CardSheet.new()
var _make: Button
var _row := BoxContainer.new()
var _more: HBoxContainer
var _wild: Button
var _take: Button
var _text: VBoxContainer
var _scroll: ScrollContainer
var _dark := Control.new()
var _wide := 0.0
var _laid := Vector2.ZERO
## A card of this grade was asked for, -1 none; how many there were of it before.
var _making := -1
var _had := 0


func _init(a: Album, ask: Callable) -> void:
	album = a
	_ask = ask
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
	_dark.draw.connect(_draw_dark)
	stage.add_child(_dark)
	_side.size_flags_vertical = Control.SIZE_FILL
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_side)
	_ladder.draw.connect(_draw_ladder)
	_ladder.resized.connect(_lay_ladder)
	_side.add_child(_ladder)
	for i in STEPS:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		b.tooltip_text = "[album_parts]" if i == 0 else Cards.GRADE_NAMES[i - 1]
		b.pressed.connect(_step_picked.bind(i - 1))
		var pic := TextureRect.new()
		pic.name = "Card"
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.material = CardSheet.over()
		b.add_child(pic)
		_ladder.add_child(b)
		_steps.append(b)
	_ladder.add_child(_sheet)
	_row.add_theme_constant_override("separation", 6)
	_side.add_child(_row)
	_make = Kit.accent_button("", _on_make)
	_make.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_row.add_child(_make)
	_more = Kit.row(6)
	_more.size_flags_horizontal = Control.SIZE_SHRINK_END
	_wild = Kit.icon_button("card_any", "[album_use_wild_tip]", _on_wild, Kit.BUTTON_H)
	_take = Kit.icon_button("backpack", "[album_take_tip]", _on_take, Kit.BUTTON_H)
	_more.add_child(_wild)
	_more.add_child(_take)
	_row.add_child(_more)
	_text = Kit.column(4)
	_scroll = Kit.scroll(_text, false)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side.add_child(_scroll)
	album.changed.connect(_on_changed)


## Shows card `card` in the richest grade there is of it.
func show_card(card: String) -> void:
	id = card
	grade = _best()
	_making = -1
	_laid = Vector2.ZERO
	_put(false)
	_fill()
	_lay_ladder()
	_scroll.scroll_vertical = 0


## The card itself is elsewhere, on the whole screen: its place stays empty (not hidden, or its room would go).
func lend() -> void:
	stage.modulate.a = 0.0
	stage.set_process(false)


## It is back from stage `s`; `knocked`: it has flown in and rocks from that.
func take_back(s: CardStage, knocked: bool) -> void:
	stage.modulate.a = 1.0
	stage.set_process(true)
	if knocked:
		stage.go_on(s)
		stage.knock(LANDED)


## Where card `card` lies on the page, a rectangle of the canvas; none while the page does not show it.
func place_of(card: String) -> Rect2:
	return Kit.place_of(stage) if id == card else Rect2()


## Lays the page out `wide` across and `tall` down.
func layout(wide: float, tall: float) -> void:
	_wide = wide
	var beside := tall < LOW
	vertical = not beside
	_row.vertical = beside
	stage.size_flags_horizontal = Control.SIZE_FILL if beside else Control.SIZE_EXPAND_FILL
	stage.custom_minimum_size = Vector2(minf(STAGE.x, wide * 0.44), 0.0) if beside \
		else Vector2(0.0, clampf(tall - REST, STAGE.x, STAGE.y))
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL if beside else Control.SIZE_FILL
	_side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side.custom_minimum_size.x = wide - (stage.custom_minimum_size.x + 6.0 if beside else 0.0)
	if id != "":
		_fill()
		_lay_ladder.call_deferred()


## The richest grade of the card lying in the album, else the one it was ever in, -1 for its parts alone.
func _best() -> int:
	var here := album.best_here(id)
	return here if here >= 0 else album.best(id)


func _put(flip: bool) -> void:
	var r := Cards.get_record(id)
	var got := album.have.has(id)
	stage.face.visible = got
	_dark.visible = not got
	_dark.queue_redraw()
	if got:
		stage.show_card(r, maxi(grade, 0), 4 if grade >= 0 else clampi(album.parts(id), 1, 4), flip)


## The ladder, the buttons and the text as the album stands now.
func _fill() -> void:
	var r := Cards.get_record(id)
	if r.is_empty():
		return
	var g := _next()
	_make.visible = g >= 0
	if g >= 0:
		_make.text = MAKE[g]
	_wild.visible = album.wild > 0
	_wild.text = str(album.wild)
	_take.visible = grade >= 0 and album.count(id, grade) > 0
	_more.visible = _wild.visible or _take.visible
	_more.size_flags_horizontal = Control.SIZE_SHRINK_END if _make.visible else Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	_row.visible = _make.visible or _more.visible
	for c in _text.get_children():
		_text.remove_child(c)
		c.queue_free()
	var got := album.have.has(id)
	_note(r.description if got and r.get("description", "") != "" else "[album_not_found]", UiStyle.INK if got else UiStyle.MUTED)
	_text.add_child(Kit.section("card_" + r.category, "[album_ways]", "[album_ways]"))
	for l: Array in CardWays.of(r):
		var row := Kit.row(6)
		var text := _label(l[0], UiStyle.INK)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.custom_minimum_size.x = _text_room() - 26.0
		Kit.text_room(text)
		row.add_child(text)
		var plus := UiStyle.label("+%d" % l[1], UiStyle.ACCENT)
		plus.custom_minimum_size.x = 20
		plus.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		plus.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(plus)
		_text.add_child(row)
	_note(Lang.line("[album_a_day_s]", [str(int(r.get("most", 5)))]), UiStyle.MUTED)
	_ladder.queue_redraw()


func _text_room() -> float:
	return maxf(_side.custom_minimum_size.x - 2 * UiStyle.BAR_GAP, 60.0)


func _label(text: String, color: Color) -> Label:
	var l := UiStyle.label(text, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _note(text: String, color: Color) -> void:
	var l := _label(text, color)
	l.custom_minimum_size.x = _text_room()
	Kit.text_room(l)
	_text.add_child(l)


## The grade to put together next: the one after the grade shown, else the richest there can be.
func _next() -> int:
	if album.can_make(id, grade + 1) > 0:
		return grade + 1
	return AlbumGrid.ready_grade(album, id)


# --- The ladder ------------------------------------------------------------------


func _lay_ladder() -> void:
	if id == "" or not is_inside_tree():
		return
	var across := _side.custom_minimum_size.x if _side.custom_minimum_size.x > 0.0 else _ladder.size.x
	var each := minf(STEP_MOST, floorf((across - (STEPS - 1) * STEP_GAP) / STEPS))
	var zoom := each / AlbumGrid.CARD.size.x
	var tall := roundf(AlbumGrid.CARD.size.y * zoom)
	_ladder.custom_minimum_size = Vector2(0, tall + COUNT_H + 4)
	var from := floorf((maxf(across, _ladder.size.x) - STEPS * each - (STEPS - 1) * STEP_GAP) * 0.5)
	for i in STEPS:
		_steps[i].position = Vector2(from + i * (each + STEP_GAP), 2)
		_steps[i].size = Vector2(each, tall + COUNT_H)
		var pic: TextureRect = _steps[i].get_node("Card")
		pic.position = -AlbumGrid.CARD.position * zoom
		pic.size = CardFace.CANVAS * zoom
	var pixels := CardFace.CANVAS * zoom * get_global_transform_with_canvas().get_scale().abs()
	if not pixels.is_equal_approx(_laid):
		_laid = pixels
		_sheet.lay(STEPS, pixels, [Cards.get_record(id).title])
		_draw_steps()
	_ladder.queue_redraw()


## The small cards of the ladder: the sketch by the parts got, each grade ever reached.
func _draw_steps() -> void:
	var r := Cards.get_record(id)
	var best := album.best(id)
	for i in STEPS:
		var pic: TextureRect = _steps[i].get_node("Card")
		pic.texture = _sheet.at(i)
		pic.visible = album.parts(id) > 0 if i == 0 else best >= i - 1
		# A step whose cards all went into richer ones is pale.
		pic.modulate.a = 1.0 if i == 0 or album.count(id, i - 1) > 0 else 0.45
		if pic.visible:
			_sheet.put(i, r, maxi(i - 1, 0), clampi(album.parts(id), 1, 4) if i == 0 else 4, 0)


func _draw_ladder() -> void:
	if id == "":
		return
	var font := UiStyle.font()
	for i in STEPS:
		var b := _steps[i]
		var card := Rect2(b.position, Vector2(b.size.x, b.size.y - COUNT_H))
		var chosen := i - 1 == grade
		if chosen:
			_ladder.draw_rect(card.grow(2), UiStyle.ACCENT)
		_ladder.draw_rect(card, UiStyle.EDGE)
		_ladder.draw_rect(card.grow(-1), UiStyle.WELL_SHADE)
		var n := album.parts(id) if i == 0 else album.count(id, i - 1)
		var of := Cards.PARTS if i == 0 else Cards.SAME
		var text := "%d/%d" % [n, of] if i < STEPS - 1 else str(n)
		var color := UiStyle.MUTED if n == 0 else UiStyle.ACCENT if i < STEPS - 1 and n >= of else UiStyle.INK
		var wide := UiStyle.text_width(text)
		_ladder.draw_string(font, Vector2(roundf(card.get_center().x - wide * 0.5), card.end.y + COUNT_H), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, color)
		if i < STEPS - 1:
			var at := Vector2(card.end.x + STEP_GAP * 0.5 - 1.5, card.get_center().y)
			for y in range(-3, 4):
				_ladder.draw_rect(Rect2(floorf(at.x + 3 - absi(y)) - 1, floorf(at.y) + y, 2, 1), UiStyle.HIGHLIGHT if n < of else UiStyle.ACCENT)


## A step of the ladder tapped: grade `g` is shown (-1 the parts), if there ever was one.
func _step_picked(g: int) -> void:
	if g == grade or g > album.best(id) or g < 0 and album.parts(id) <= 0:
		return
	grade = g
	_put(true)
	_fill()


func _draw_dark() -> void:
	var r := Cards.get_record(id)
	if r.is_empty():
		return
	var zoom := minf(_dark.size.x / CardFace.BODY.x, _dark.size.y / CardFace.BODY.y)
	var card := Rect2(_dark.size * 0.5 - AlbumGrid.CARD.size * zoom * 0.5, AlbumGrid.CARD.size * zoom)
	card = Rect2(card.position.floor(), card.size.floor())
	_dark.draw_rect(card, UiStyle.EDGE)
	_dark.draw_rect(card.grow(-1), UiStyle.WELL_SHADE)
	var sign := UiStyle.icon("card_" + Cards.sign_of(r))
	var big := sign.get_size() * 2.0
	_dark.draw_texture_rect(sign, Rect2((card.get_center() - big * 0.5 - Vector2(0, 16)).floor(), big), false, Color(1, 1, 1, 0.22))
	_dark.draw_string(UiStyle.font(), Vector2(roundf(card.get_center().x - 12), roundf(card.get_center().y + 40)), "?",
		HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE * 3, UiStyle.HIGHLIGHT)


# --- What is asked of the server ---------------------------------------------------


func _on_make() -> void:
	var g := _next()
	if g < 0 or _making >= 0:
		return
	_making = g
	_had = album.count(id, g)
	_ask.call(Protocol.ALBUM_MAKE, [id, g])


func _on_wild() -> void:
	_ask.call(Protocol.ALBUM_WILD, [id])


func _on_take() -> void:
	if grade >= 0:
		_ask.call(Protocol.ALBUM_TAKE, [id, grade])


func _on_changed(what: String) -> void:
	if id == "" or what != id and what != "":
		return
	var many := album.count(id, _making) - _had if _making >= 0 and what == id else 0
	if many > 0:
		grade = _making
		_making = -1
	elif what == id and (grade < 0 or album.best(id) < grade):
		grade = _best()
	if what == id:
		_put(false)
		_draw_steps()
	_fill()
	if many > 0:
		made.emit(id, grade, many)
