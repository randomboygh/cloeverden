extends PanelContainer
## The lines of the list of needs the player pinned (Errands.pins), in the top left corner under the state and the recipe
## pinned: the thing's picture, how much of it is gathered and how many are left; an errand in words says itself. What is
## done turns green. A tap opens the page «Chores» (`opened`), where a line is unpinned.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Errands := preload("res://src/client/game/errands.gd")
const ErrandBar := preload("res://src/client/ui/people/errand_bar.gd")

signal opened

const LOOK_EVERY := 250
const PICTURE := 16
const BAR := Vector2(40, 6)
## The most room of an errand in words.
const MOST_WORDS := 130

var game
var _box: VBoxContainer
var _seen := ""
var _looked_at := 0


func _init(g) -> void:
	game = g
	visible = false
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", UiStyle.panel(Vector4(5, 4, 7, 4)))
	_box = Kit.column(2)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	gui_input.connect(_on_input)


func _ready() -> void:
	game.errands.changed.connect(look)


## What the player carries is looked at now and then.
func _process(_delta: float) -> void:
	if visible and Time.get_ticks_msec() - _looked_at >= LOOK_EVERY:
		look()


func look() -> void:
	_looked_at = Time.get_ticks_msec()
	var lines: Array = game.errands.pinned()
	var carried := lines.map(game.errands.carried)
	var key := str([lines, carried, Lang.code])
	if key == _seen:
		return
	_seen = key
	Kit.clear(_box)
	for i in lines.size():
		_box.add_child(_row(lines[i], carried[i]))
	visible = not lines.is_empty()
	reset_size()


func _row(l: Dictionary, carried: int) -> Control:
	var row := Kit.row(4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := TextureRect.new()
	pic.texture = ItemIcons.of_item(l.item) if l.item != "" else UiStyle.icon("tick" if l.done else "pencil")
	pic.custom_minimum_size = Vector2(PICTURE, PICTURE)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if l.item != "" else TextureRect.STRETCH_KEEP_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pic)
	var ink := UiStyle.GOOD if l.done else UiStyle.INK
	if l.item == "":
		var said := UiStyle.label(l.text, ink)
		said.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		said.clip_text = true
		said.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		said.custom_minimum_size.x = minf(ceilf(UiStyle.text_width(l.text)) + 1.0, MOST_WORDS)
		row.add_child(said)
		return row
	var bar := ErrandBar.new(BAR)
	bar.show_line(l, carried)
	row.add_child(bar)
	row.add_child(UiStyle.label("[errand_done]" if l.done else Lang.f("[errand_left]", [Errands.left(l)]), ink))
	return row


func _on_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		accept_event()
		opened.emit()
