extends Control
## The quiet line on the hotbar's top edge (decision 242, backlog 2ш item 4; the look and the list of troubles are the
## user's picks of 2026-12-23): the first time in a character's life that a trouble comes over them (a hunger, a thirst,
## the cold, a wound, the night, the rain…) it says in two rows what it is and what to do at once, and a tap opens the
## article about it in «Книга знаний». It comes once, without a sound, and goes by itself after STAY_MS; not tapped, it
## leaves the article new (BookMarks.renew), so the red dot on the book's button leads there.
##
## What it tells is the mods' data: a `guide` record names the event of a life it is needed at (`hint_at`,
## Knowledge.EVENTS), the word for it (`hint`) and the advice (`advice`). The server notes the events (Notice) and sends
## the knowledge whole; the HUD hands them on (`lived`). Those there already as a character comes into the world are old
## and say nothing.
##
## The articles needed wait in `due` and are told one at a time, the latest first, REST_MS between two. One waits while
## something else has the screen (`waits`, Hud._hint_waits) and while its trouble is not on (Notice.states): the rain
## that stopped behind an open window is told of when it rains again. With the newcomer's hints off (`allowed`,
## Hud._hints_on) nothing is told and nothing is made new.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const BookMarks := preload("res://src/client/ui/book/book_marks.gd")
const Content := preload("res://src/shared/content/content.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Notice := preload("res://src/shared/game/player/notice.gd")
const Journal := preload("res://src/shared/log/journal.gd")

## A tap: article `id` is opened.
signal opened(id: String)
## Article `r` (its record) was told of.
signal told(r: Dictionary)

## How long a line stays, how long after it the next one may come, and how long it takes to come and to go, ms.
const STAY_MS := 10000
const REST_MS := 20000
const FADE_MS := 350
## How often the game is looked at while an article waits, ms, and the longest a frame counts as: in a longer one the
## game stood still.
const LOOK_MS := 250
const FRAME_MS := 250
## Who has walked less than this in their life (world units, Character.life) has just been made: all that they lived
## through is news. (Not told by the clock: the server's time comes after the knowledge.)
const NEWBORN := 20.0
## How long the events coming in are old news to a character who comes with none and is no newborn (a save from before
## the events were kept): their first look round (Notice.EVERY), ms.
const OLD_MS := 3000
## The room between the picture, the word and the book.
const GAP := 4

var game
## Whether the line waits now for what has the screen, and whether the hints are told at all (Callables without
## arguments; none: it never waits, they are).
var waits := Callable()
var allowed := Callable()
## The article told of now, "" for none.
var article := ""
## The articles needed that were not told of yet, in the order their events came.
var due: Array[String] = []
## The events lived through by the last look (`lived`), and whether the character's knowledge has come at all.
var _lived := {}
var _met := false
## Till when (Time.get_ticks_msec) the events that come are old news (OLD_MS).
var _old_until := 0
## How long the line told still stays and how long the next one waits, ms; how far the line is in, 0..1.
var _left := 0
var _rest := 0
var _in := 0.0
var _look := 0
var _at := 0
## How wide the panel may be, in its own pixels.
var _room := 10000.0
var _advice := ""
var _panel: PanelContainer
var _icon: TextureRect
var _word: Label
var _words: Label


func _init(g) -> void:
	game = g
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = PanelContainer.new()
	# On the hotbar's edge: kept thin, as the weight's tab beside it.
	_panel.add_theme_stylebox_override("panel", UiStyle.panel(Vector4(5, 4, 5, 4)))
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", GAP)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(head)
	_icon = _picture()
	_icon.custom_minimum_size = Vector2(UiStyle.ICON_SIDE, UiStyle.ICON_SIDE)
	head.add_child(_icon)
	_word = _label(UiStyle.ACCENT)
	_word.custom_minimum_size.y = 11
	_word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_word)
	var book := _picture()
	book.texture = UiStyle.icon("book")
	head.add_child(book)
	_words = _label(UiStyle.INK)
	_words.custom_minimum_size.y = 10
	_words.add_theme_constant_override("line_spacing", 3)
	box.add_child(_words)
	_panel.gui_input.connect(_on_input)


func _ready() -> void:
	set_process(article != "" or not due.is_empty())


func _process(_delta: float) -> void:
	# By the clock, not by `delta`: a slow machine's frame of a second is told as a tenth of one.
	var now := Time.get_ticks_msec()
	step(mini(now - _at, FRAME_MS))
	_at = now


## The events `events` are lived through by now (Knowledge.events, whole): the articles needed at those that are news
## wait for their turn (`due`), new in the book again. True when there is one.
func lived(events: Dictionary) -> bool:
	if _met and events.size() == _lived.size():
		return false
	var now := Time.get_ticks_msec()
	var newborn := not _met and _newborn()
	if not _met:
		_met = true
		if not newborn:
			_lived = events
			_old_until = now + OLD_MS if events.is_empty() else 0
	var out := false
	if _allowed() and now >= _old_until:
		for e: String in events:
			var id := article_at(e) if not _lived.has(e) else ""
			if id != "":
				BookMarks.new(game).renew("g:" + id)
				due.append(id)
				out = true
	_lived = events.duplicate()
	if out:
		_wake()
	return out


## The article needed at event `e`, the first by its order in the book; "" for none.
static func article_at(e: String) -> String:
	var best := {}
	for r: Dictionary in Content.records("guide"):
		if r.hint_at == e and (best.is_empty() or r.order < best.order):
			best = r
	return best.get("id", "")


## `ms` passed: the line told stays, fades or gives way; with none the next one due may come.
func step(ms: int) -> void:
	_rest = maxi(_rest - ms, 0)
	if not _allowed():
		due.clear()
		_gone()
	if article != "":
		_stay(ms)
		return
	if due.is_empty() and _rest == 0:
		set_process(false)
		return
	_look -= ms
	if due.is_empty() or _rest > 0 or _look > 0:
		return
	_look = LOOK_MS
	if waits.is_valid() and waits.call():
		return
	var marks := BookMarks.new(game)
	due = due.filter(func(id: String) -> bool: return marks.is_new("g:" + id))
	var on := Notice.states(game.character, game.clock)
	for i in range(due.size() - 1, -1, -1):
		var r := Content.find("guide", due[i])
		# What is no state (the ice cracked underfoot) is told all the same.
		if on.get(r.hint_at, true):
			due.remove_at(i)
			tell(r)
			return


## Tells of article `r` now.
func tell(r: Dictionary) -> void:
	article = r.id
	_icon.texture = ItemIcons.picture(r.icon) if r.icon in ItemIcons.UI else UiStyle.icon(r.icon)
	_word.text = Lang.t(r.hint)
	_advice = Lang.t(r.advice)
	_wrap()
	_left = STAY_MS
	_set_in(0.0)
	visible = true
	Journal.info("ui", "book hint: %s" % article)
	told.emit(r)
	_wake()


## The line may be `room` of the HUD's pixels wide.
func fit(room: float) -> void:
	if room != _room:
		_room = room
		_wrap()


## Whether the line takes a tap now: not while it comes, when a finger on its way to the world would open the book.
func takes_tap() -> bool:
	return visible and _in >= 1.0 and article != ""


func _stay(ms: int) -> void:
	if waits.is_valid() and waits.call():
		# Hidden before it could be read, it comes again later.
		if _left * 2 > STAY_MS:
			due.append(article)
		else:
			_rest = REST_MS
		_gone()
		return
	if _left > 0:
		_set_in(minf(_in + float(ms) / FADE_MS, 1.0))
		_left -= ms
		return
	_set_in(maxf(_in - float(ms) / FADE_MS, 0.0))
	if _in == 0.0:
		_rest = REST_MS
		_gone()


func _gone() -> void:
	article = ""
	visible = false


func _allowed() -> bool:
	return not allowed.is_valid() or allowed.call()


func _wake() -> void:
	if not is_processing():
		_at = Time.get_ticks_msec()
		set_process(true)


## Whether the character has just been made.
func _newborn() -> bool:
	var c = game.character
	return c.deaths == 0 and float(c.life.get("walked", 0.0)) < NEWBORN


func _set_in(to: float) -> void:
	_in = to
	_panel.modulate.a = to
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP if to >= 1.0 else Control.MOUSE_FILTER_IGNORE


## Breaks the advice into lines that go in the room, as short as they can be, and draws the panel smaller where even
## its first row is wider (Kit.shrink).
func _wrap() -> void:
	var frame := _panel.get_theme_stylebox("panel").get_minimum_size().x
	_words.text = UiStyle.text_balanced(_advice, UiStyle.text_lines(_advice, maxf(_room - frame, 1.0)))
	_panel.reset_size()
	var wide := _panel.get_combined_minimum_size()
	_panel.scale = Vector2.ONE * Kit.shrink(wide.x, _room, Kit.up_of(get_parent() as CanvasItem))
	size = (wide * _panel.scale).ceil()


func _label(color: Color) -> Label:
	var l := UiStyle.label("", color)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return l


func _picture() -> TextureRect:
	var t := TextureRect.new()
	t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _on_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed and takes_tap():
		_panel.accept_event()
		if Rect2(Vector2.ZERO, _panel.size).has_point(e.position):
			var id := article
			_rest = REST_MS
			_gone()
			opened.emit(id)
