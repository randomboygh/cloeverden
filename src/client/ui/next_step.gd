extends PanelContainer
## The newcomer's «next step» (decision 242, backlog 2ш item 1), in the top left corner under the state through the
## character's first game day: the milestone that comes next (FirstDay: its picture, its number and its name) and
## under it what is left of it now: the thing short, how many of how many and where it comes from; a part to make
## first; that everything is there. A milestone done shows its tick a while, then the next one comes; after
## the last the line says so once and is gone. It gives way to a recipe the player pinned (PinnedRecipe), which
## matters more. A tap opens what the step asks for: the craft tab on the recipe when everything is there
## (`crafting`), else the article (`article`); the cross puts the hints off on this device (`Settings.first_steps`),
## until they are put on again in «Настройки → Интерфейс».
##
## The first day is one game day played, from the first look at a character just made; what is left of it is kept on
## this device in user://first_day.cfg, one per world and character (BookMarks.section_of), so that a death does not
## end it and the time away from a server does not count.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const ItemIcons := preload("res://src/client/ui/item_icons.gd")
const TabRow := preload("res://src/client/ui/tab_row.gd")
const BookMarks := preload("res://src/client/ui/book_marks.gd")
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
## The widest the line grows, in UI pixels.
const MOST_WIDTH := 248
const ICON := 16
const SMALL := 12

## Of the drafts shown to the user: 0 two lines, 1 one line, 2 the things as pictures with counts.
static var look := 0

var game
## The panel that takes the line's place while it shows: the pinned recipe (null for none).
var gives_way_to: Control
## The milestone shown now (FirstDay), {} for none.
var step := {}
## The recipe a tap opens, "" for the article.
var _recipe := ""
var _icon: TextureRect
var _title: Label
var _second: HBoxContainer
var _small: TextureRect
var _words: Label
var _things: HBoxContainer
var _seen := ""
var _looked_at := 0
## Until when (ms) a milestone done, or the end of them all, stays shown.
var _hold_until := 0
## How much of the first day is left, in game days (-1: not known yet, 0: over), and when it was looked at.
var _left := -1.0
var _clock_at := -1.0
var _section := ""


func _init(g) -> void:
	game = g
	visible = false
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", UiStyle.panel(Vector4(5, 4, 7, 4)))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(head)
	_icon = _picture(ICON)
	head.add_child(_icon)
	_title = _label(UiStyle.INK)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	_things = HBoxContainer.new()
	_things.add_theme_constant_override("separation", 3)
	_things.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_things)
	var cross := TabRow.icon_button(UiStyle.icon("close"), "[hide_hints]", func() -> void: put_off.emit())
	cross.custom_minimum_size = Vector2(18, 16)
	cross.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(cross)
	_second = HBoxContainer.new()
	_second.add_theme_constant_override("separation", 3)
	_second.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# As tall with a picture as without, so that the line does not jump as the words change.
	_second.custom_minimum_size.y = SMALL
	box.add_child(_second)
	_small = _picture(SMALL)
	_second.add_child(_small)
	_words = _label(UiStyle.MUTED)
	_second.add_child(_words)
	gui_input.connect(_on_input)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if now - _looked_at >= LOOK_EVERY:
		_looked_at = now
		look_again()


## Whether the hints are told now: on in the settings, the first day not over, no recipe pinned in their place.
func _told() -> bool:
	if game == null or game.get("workshop") == null or not game.workshop.get("knowledge_in"):
		return false
	_count_day()
	return _left > 0.0 and game.settings.value("first_steps") \
		and (gives_way_to == null or not gives_way_to.visible)


## Looks at the character's things and lays the line out when what it says changed.
func look_again() -> void:
	if not _told():
		visible = false
		return
	var now := Time.get_ticks_msec()
	if now < _hold_until:
		visible = true
		return
	var was := step
	step = FirstDay.next(game)
	if not was.is_empty() and was.title != step.get("title", "") and FirstDay.done(was, game):
		_say_done(was)
		_hold_until = now + DONE_MS
		visible = true
		return
	if step.is_empty():
		# The last one done just now, not a world entered with all of them done.
		if not was.is_empty() or _seen != "" and _seen != "over":
			_say_over()
			_hold_until = now + OVER_MS
			visible = true
		else:
			visible = false
		return
	_say(step)
	visible = true


## Shows milestone `s` and what is left of it.
func _say(s: Dictionary) -> void:
	var left := FirstDay.left(s, game)
	var place := FirstDay.steps(game).find(s) + 1
	var key := str([place, s.title, left, look, FirstDay.needs(s, game)])
	if key == _seen:
		return
	_seen = key
	_recipe = str(left.get("recipe", "")) if left.do in [FirstDay.MAKE, FirstDay.PART] else ""
	_icon.texture = picture_of(s)
	var text := words_of(s, left)
	match look:
		1:
			_lay(Lang.f("[step_short]", [Lang.t(s.title), _short(left)]), UiStyle.INK, null, "", UiStyle.MUTED)
		2:
			_lay("", UiStyle.INK, null, "", UiStyle.MUTED)
		_:
			_lay(Lang.f("[step_n]", [place, Lang.t(s.title)]), UiStyle.INK,
				ItemIcons.of_item(left.item) if left.do in [FirstDay.FIND, FirstDay.PART] else null,
				text, UiStyle.GOOD if left.do == FirstDay.MAKE else UiStyle.MUTED)
	_fill_things(s)
	if look == 1:
		_title.add_theme_color_override("font_color", UiStyle.GOOD if left.do == FirstDay.MAKE else UiStyle.INK)
	reset_size()


## Lays the line out: `title` in its colour, under it picture `pic` (null: none) and `text` in its colour, wrapped
## where it is wider than the room.
func _lay(title: String, color: Color, pic: Texture2D, text: String, words_color: Color) -> void:
	_title.text = title
	_title.visible = title != ""
	_title.add_theme_color_override("font_color", color)
	_small.texture = pic
	_small.visible = pic != null
	_words.text = text
	_second.visible = text != ""
	_words.add_theme_color_override("font_color", words_color)
	var room := MOST_WIDTH - 16.0 - (SMALL + 3.0 if pic != null else 0.0)
	var wide := UiStyle.text_width(text)
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide > room else TextServer.AUTOWRAP_OFF
	_words.custom_minimum_size.x = room if wide > room else 0.0


## (The second draft.) What is left in a word or two, with no advice.
static func _short(left: Dictionary) -> String:
	if left.do in [FirstDay.FIND, FirstDay.PART]:
		return Lang.f("[step_have]", [Lang.t(Items.title(left.item)).to_lower(), left.have, left.need])
	if left.do == FirstDay.MAKE:
		return Lang.t("[step_make_short]")
	return Lang.t(Items.title(left.item)).to_lower()


## What is left (`left`) of milestone `s`, in words.
static func words_of(s: Dictionary, left: Dictionary) -> String:
	match left.do:
		FirstDay.FIND:
			var name := Lang.t(Items.title(left.item))
			var where := FirstDay.where(left.item)
			if where == "":
				return Lang.f("[step_have]", [name, left.have, left.need])
			return Lang.f("[step_find]", [name, left.have, left.need, Lang.t(where)])
		FirstDay.PART:
			return Lang.f("[step_part]", [Lang.t(Items.title(left.item)), left.have, left.need])
		FirstDay.MAKE:
			return Lang.t("[step_make]")
		FirstDay.STAND:
			return Lang.f("[step_stand]", [Lang.t(Items.title(left.item))])
		FirstDay.SET:
			return Lang.f("[step_set]", [Lang.t(Items.title(left.item))])
	return Lang.t(s.line if s.line != "" else s.description)


## (The third draft.) The things of milestone `s`'s recipe as pictures with how many of how many are there.
func _fill_things(s: Dictionary) -> void:
	for c in _things.get_children():
		_things.remove_child(c)
		c.queue_free()
	_things.visible = look == 2
	if look != 2:
		return
	for n: Array in FirstDay.needs(s, game):
		var there: bool = n[1] >= n[2]
		var pic := _picture(SMALL)
		pic.texture = ItemIcons.of_item(n[0])
		_things.add_child(pic)
		var count := _label(UiStyle.GOOD if there else UiStyle.INK)
		count.text = "%d/%d" % [mini(n[1], n[2]), n[2]]
		_things.add_child(count)


## Milestone `s` is done: its tick.
func _say_done(s: Dictionary) -> void:
	_seen = "done " + s.title
	_recipe = ""
	_icon.texture = UiStyle.icon("tick")
	_things.visible = false
	_lay(Lang.f("[step_n]", [FirstDay.steps(game).find(s) + 1, Lang.t(s.title)]), UiStyle.GOOD, null,
		Lang.t("[step_done]"), UiStyle.GOOD)
	reset_size()


## Every milestone is done.
func _say_over() -> void:
	_seen = "over"
	_recipe = ""
	_icon.texture = UiStyle.icon("tick")
	_things.visible = false
	_lay(Lang.t("[first_day_over]"), UiStyle.GOOD, null, Lang.t("[first_day_after]"), UiStyle.MUTED)
	reset_size()


## The picture of milestone `s`: its icon, else its thing's.
static func picture_of(s: Dictionary) -> Texture2D:
	return UiStyle.icon(s.icon) if s.icon != "" else ItemIcons.of_item(s.item)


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
		_left = clampf(1.0 - (clock - c.born), 0.0, 1.0) if c.deaths == 0 and c.born >= 0.0 else 0.0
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
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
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
		accept_event()
		if _recipe != "":
			crafting.emit(_recipe)
		else:
			article.emit()
