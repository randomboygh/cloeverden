extends Control
## The newcomer's «next step» (decision 242, backlog 2ш item 1), in the top left corner under the state through the
## character's first game day: the milestone that comes next (FirstDay: its picture, its number and its name) and
## under it what is left of it now: the thing short, how many of how many and where it comes from; a part to make
## first; that everything is there. A milestone done shows its tick a while, then the next one comes; after the last
## the line says so once and is gone. A tap opens what the step asks for: the craft tab on the recipe when everything
## is there (`crafting`), else the article (`article`). The cross puts the newcomer's hints off on this device
## (`Settings.first_steps`), until they are put on again in «Настройки → Интерфейс».
##
## It waits (`waits`) while something that matters more has its place or the screen (Hud._hints_wait). Its words wrap
## to the room it is given (`fit`); where that is too narrow for them (a large interface on a phone held upright)
## the panel is drawn smaller, so it stands in a plain Control, whose size in the column is the panel's as drawn.
##
## The first day is one game day played, from the first look at a character just made; what is left of it is kept on
## this device in user://first_day.cfg, one per world and character (BookMarks.section_of), so that a death does not
## end it and the time away from a server does not count.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const ItemIcons := preload("res://src/client/ui/bag/item_icons.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const BookMarks := preload("res://src/client/ui/book/book_marks.gd")
const FirstDay := preload("res://src/client/game/first_day.gd")
const Items := preload("res://src/shared/content/items.gd")
const Lang := preload("res://src/shared/content/lang.gd")

const PATH := "user://first_day.cfg"

## A tap while everything is there: the craft tab is opened on recipe `id`.
signal crafting(id: String)
## A tap otherwise: the article is opened.
signal article
## The cross: no more hints on this device.
signal put_off

const LOOK_EVERY := 250
## How long a milestone done shows its tick, and the last word after them all, ms.
const DONE_MS := 2500
const OVER_MS := 8000
## The widest and the narrowest the panel is laid out, in its own pixels (`fit`).
const MOST_WIDTH := 248.0
const LEAST_WIDTH := 140.0
const ICON := 16
const SMALL := 12
const HEAD_GAP := 4
const WORDS_GAP := 3
## From one line of wrapped words to the next.
const LINE_H := UiStyle.FONT_SIZE + 4

var game
## Whether the line waits now for what matters more (a Callable without arguments; none: never).
var waits := Callable()
## The milestone shown now (FirstDay), {} for none.
var step := {}
## The recipe a tap opens, "" for the article.
var _recipe := ""
var _panel: PanelContainer
var _icon: TextureRect
var _title: Label
var _cross: Button
var _small: TextureRect
var _words: Label
## The milestone's number with its name, and the name alone, for where the two do not go in a line.
var _numbered := ""
var _name := ""
## What the line says now, laid out again only when it changes.
var _seen := ""
var _looked_at := 0
## Until when (ms) a milestone done, or the end of them all, stays shown.
var _hold_until := 0
## The last of the milestones shows its tick: the word after them all comes next.
var _end_due := false
## How wide the panel is laid out, in its own pixels.
var _wide := MOST_WIDTH
## How much of the first day is left, in game days (-1: not known yet, 0: over), and when it was looked at.
var _left := -1.0
var _clock_at := -1.0
var _section := ""


func _init(g) -> void:
	game = g
	visible = false
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", UiStyle.panel(Vector4(5, 4, 7, 4)))
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", HEAD_GAP)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(head)
	_icon = _picture(ICON)
	head.add_child(_icon)
	_title = _label(UiStyle.INK)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	_cross = TabRow.icon_button(UiStyle.icon("close"), "[hide_hints]", func() -> void: put_off.emit())
	_cross.custom_minimum_size = Vector2(18, 16)
	_cross.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	head.add_child(_cross)
	var second := HBoxContainer.new()
	second.add_theme_constant_override("separation", WORDS_GAP)
	second.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(second)
	_small = _picture(SMALL)
	second.add_child(_small)
	_words = _label(UiStyle.MUTED)
	second.add_child(_words)
	_panel.minimum_size_changed.connect(_fit_room)
	_panel.gui_input.connect(_on_input)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if now - _looked_at >= LOOK_EVERY:
		_looked_at = now
		look_again()


## Whether the hints are told now: the first day not over, on in the settings, nothing that matters more.
func _told() -> bool:
	if game == null or game.get("workshop") == null or not game.workshop.get("knowledge_in"):
		return false
	_count_day()
	return _left > 0.0 and game.settings.value("first_steps") and not (waits.is_valid() and waits.call())


## Looks at the character's things and lays the line out when what it says changed.
func look_again() -> void:
	if not _told():
		visible = false
		return
	var now := Time.get_ticks_msec()
	if now >= _hold_until:
		var was := step
		step = FirstDay.next(game)
		if not was.is_empty() and was.title != step.get("title", "") and FirstDay.done(was, game):
			_say_done(was)
			_hold_until = now + DONE_MS
			_end_due = step.is_empty()
		elif not step.is_empty():
			_say(step)
		elif _end_due:
			_say_over()
			_hold_until = now + OVER_MS
			_end_due = false
		else:
			# All done, and the word after them was said (or the world entered with all of them done).
			visible = false
			return
	visible = true


## Shows milestone `s` and what is left of it.
func _say(s: Dictionary) -> void:
	var left := FirstDay.left(s, game)
	var place := FirstDay.steps(game).find(s) + 1
	var key := str([Lang.code, place, s.title, left])
	if key == _seen:
		return
	_seen = key
	_recipe = left.get("recipe", "")
	_show_icon(UiStyle.icon(s.icon) if s.icon != "" else ItemIcons.of_item(s.item))
	_lay(place, Lang.t(s.title), UiStyle.INK,
		ItemIcons.of_item(left.item) if left.do in [FirstDay.FIND, FirstDay.PART] else null,
		words_of(s, left), UiStyle.GOOD if left.do == FirstDay.MAKE else UiStyle.MUTED)


## What is left (`left`) of milestone `s`, in words.
static func words_of(s: Dictionary, left: Dictionary) -> String:
	match left.do:
		FirstDay.FIND:
			var name := Lang.t(Items.title(left.item))
			var where := FirstDay.where(left.item)
			if where == "":
				return Lang.f("[first_day_have]", [name, left.have, left.need])
			return Lang.f("[first_day_find]", [name, left.have, left.need, Lang.t(where)])
		FirstDay.PART:
			return Lang.f("[first_day_part]", [Lang.t(Items.title(left.item)), left.have, left.need])
		FirstDay.MAKE:
			return Lang.t("[first_day_make]")
		FirstDay.STAND:
			return Lang.f("[first_day_stand]", [Lang.t(Items.title(left.item))])
		FirstDay.SET:
			return Lang.f("[first_day_set]", [Lang.t(Items.title(left.item))])
	return Lang.t(s.line if s.line != "" else s.description)


## Milestone `s` is done: its tick.
func _say_done(s: Dictionary) -> void:
	_seen = "done " + s.title
	_recipe = ""
	_show_icon(UiStyle.icon("tick"), true)
	_lay(FirstDay.steps(game).find(s) + 1, Lang.t(s.title), UiStyle.GOOD, null, Lang.t("[first_day_step_done]"),
		UiStyle.GOOD)


## Every milestone is done.
func _say_over() -> void:
	_seen = "over"
	_recipe = ""
	_show_icon(UiStyle.icon("tick"), true)
	_lay(0, Lang.t("[first_day_over]"), UiStyle.GOOD, null, Lang.t("[first_day_after]"), UiStyle.MUTED)


## Shows `pic` before the title: the tick (`exact`) pixel for pixel, a thing's picture as big as its room.
func _show_icon(pic: Texture2D, exact := false) -> void:
	_icon.texture = pic
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED if exact else TextureRect.STRETCH_KEEP_ASPECT_CENTERED


## Lays the line out: milestone `place` (0: no number) `name` in its colour, under it picture `pic` (null: none) and
## `text` in its colour.
func _lay(place: int, name: String, color: Color, pic: Texture2D, text: String, words_color: Color) -> void:
	_name = name
	_numbered = Lang.f("[first_day_n]", [place, name]) if place > 0 else name
	_title.add_theme_color_override("font_color", color)
	_small.texture = pic
	_small.visible = pic != null
	_words.text = text
	_words.add_theme_color_override("font_color", words_color)
	_wrap()


## The line may be `room` of the HUD's pixels wide from now on: up to the buttons and the minimap on the right.
func fit(room: float) -> void:
	var k := Kit.shrink(LEAST_WIDTH, room, Kit.up_of(get_parent()))
	var wide := floorf(minf(room / k, MOST_WIDTH))
	if wide == _wide and is_equal_approx(_panel.scale.x, k):
		return
	_wide = wide
	_panel.scale = Vector2.ONE * k
	_wrap()


## Wraps the title and the words to their room in the panel.
func _wrap() -> void:
	var room := _wide - _panel.get_theme_stylebox("panel").get_minimum_size().x
	var head := room - ICON - _cross.get_combined_minimum_size().x - 2 * HEAD_GAP
	_title.text = _numbered if UiStyle.text_lines(_numbered, head) == 1 else _name
	_wrap_label(_title, head, ICON)
	_wrap_label(_words, room - (SMALL + WORDS_GAP if _small.visible else 0), SMALL)
	_fit_room()


## Wraps label `l` to `room` pixels, a single line of it `row` high. As tall as it comes out at once: a label finds that
## out a frame late, and the line would jump.
static func _wrap_label(l: Label, room: float, row: int) -> void:
	var lines := UiStyle.text_lines(l.text, room)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if lines > 1 else TextServer.AUTOWRAP_OFF
	l.custom_minimum_size = Vector2(room if lines > 1 else 0.0, row + (lines - 1) * LINE_H)


## Keeps the line's room in the column as large as the panel is drawn.
func _fit_room() -> void:
	_panel.reset_size()
	custom_minimum_size = _panel.get_combined_minimum_size() * _panel.scale


## Counts the first day down by the game's clock, from what is kept of it; a character just made starts it.
func _count_day() -> void:
	var clock: float = game.clock.now()
	var section := BookMarks.section_of(game)
	if section != _section:
		_section = section
		_clock_at = clock
		var cfg := ConfigFile.new()
		cfg.load(PATH)
		_left = float(cfg.get_value(section, "left", -1.0))
	if _left < 0.0:
		var c = game.character
		if c.deaths == 0 and c.born < 0.0:
			# Not told yet when their life began: the world is still being made for them.
			return
		_left = clampf(1.0 - (clock - c.born), 0.0, 1.0) if c.deaths == 0 else 0.0
		_keep()
	if _left > 0.0 and clock > _clock_at:
		var before := _left
		_left = maxf(_left - (clock - _clock_at), 0.0)
		# Kept a few times an hour of the game, not every look.
		if floori(before * 48.0) != floori(_left * 48.0) or _left == 0.0:
			_keep()
	_clock_at = clock


func _keep() -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value(_section, "left", _left)
	cfg.save(PATH)


func _label(color: Color) -> Label:
	var l := UiStyle.label("", color)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _picture(side: int) -> TextureRect:
	var t := TextureRect.new()
	t.custom_minimum_size = Vector2(side, side)
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _on_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		_panel.accept_event()
		if _recipe != "":
			crafting.emit(_recipe)
		else:
			article.emit()
