extends Control
## The quiet line over the hotbar's left end (decision 242, backlog 2ш item 4): what has just come over the character
## for the first time (a hunger, a thirst, the cold, a wound, the night, the rain…), and a tap opens its article in
## «Книга знаний». An article says which event of the character's life it is needed at (the guide's `needed`,
## Knowledge.EVENTS), the word for it (`need`) and what to do about it at once (`advice`).
##
## DRAFT for the pictures: `look` 0 is one row («В книге: Голод»), 1 two rows with the advice.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const ItemIcons := preload("res://src/client/ui/item_icons.gd")
const Items := preload("res://src/shared/content/items.gd")
const Content := preload("res://src/shared/content/content.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## A tap: article `id` is opened.
signal opened(id: String)

## The room between the picture and the words.
const GAP := 4

var game
var look := 0
## The article told of now, "" for none.
var article := ""
var _panel: PanelContainer
var _icon: TextureRect
var _before: Label
var _word: Label
var _book: TextureRect
var _words: Label


func _init(g) -> void:
	game = g
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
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
	_icon.custom_minimum_size = Vector2(10, 10)
	head.add_child(_icon)
	_before = _label(UiStyle.MUTED)
	head.add_child(_before)
	_word = _label(UiStyle.ACCENT)
	_word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_word)
	_book = _picture()
	_book.texture = UiStyle.icon("book")
	head.add_child(_book)
	_words = _label(UiStyle.INK)
	box.add_child(_words)
	_panel.gui_input.connect(_on_input)


## Tells of article `id`: the picture, the word and the advice.
func tell(id: String, picture: Texture2D, word: String, advice: String) -> void:
	article = id
	_icon.texture = picture
	_before.text = Lang.t("[book_hint]")
	_before.visible = look == 0
	_word.text = word
	for l: Label in [_before, _word]:
		l.custom_minimum_size.y = 10 if look == 0 else 11
	_words.custom_minimum_size.y = 10
	_book.visible = look == 1
	_words.text = advice
	_words.visible = look == 1
	visible = true
	_panel.reset_size()
	size = _panel.size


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
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		_panel.accept_event()
		opened.emit(article)
