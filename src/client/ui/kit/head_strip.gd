extends "res://src/client/ui/kit/fold_strip.gd"
## The heading over several FoldStrips of a list (UI kit, the owner's ask 2026-12-23): the same strip on a band of its own,
## its name bright, so that what stands under it reads as its parts; it folds them all (a FoldPart whose rows are the strips
## with their own parts). Folded, it shows small pictures of what lies under it (`show_folded`), which go as it opens; a
## green tick with a number tells how much there is ready to be taken (`show_done`), the button that takes it beside it
## (`add_button`). The types of storages in the bag (StoreHeads).

## The band under the strip: the lighter colour of the frames, half through.
const BAND := Color(UiStyle.HIGHLIGHT, 0.5)
const PICTURE_GAP := 5
const PALE := 0.6

## The band's box, one for all of them.
static var _band: StyleBoxFlat

var _pictures: HBoxContainer
var _done: HBoxContainer
var _done_count: Label
var _shown := {}


func _init(icon: Variant, text: String, tip := "") -> void:
	super(icon, text, tip)
	if _band == null:
		_band = StyleBoxFlat.new()
		_band.bg_color = BAND
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, _band)
	_name.add_theme_color_override("font_color", UiStyle.INK)
	_line.color = Color.TRANSPARENT
	_pictures = _part(PICTURE_GAP)
	_row.move_child(_pictures, _line.get_index())
	_done = _part(3)
	_row.move_child(_done, _buttons.get_index())
	_done.add_child(_small("tick"))
	_done_count = UiStyle.label("", UiStyle.GOOD)
	_done_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_done.add_child(_done_count)


## A part of the row, hidden while there is nothing in it.
func _part(gap: int) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", gap)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.visible = false
	_row.add_child(box)
	return box


func _small(icon: String) -> TextureRect:
	var r := TextureRect.new()
	r.texture = UiStyle.icon(icon)
	r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func show_open(on: bool) -> void:
	super(on)
	_show_pictures(0.0 if on else 1.0)


func lean(share: float) -> void:
	super(share)
	_show_pictures(1.0 - share)


## The pictures of what is folded are there by `share`.
func _show_pictures(share: float) -> void:
	_pictures.modulate.a = share
	var on := share > 0.0 and not _shown.is_empty()
	if on != _pictures.visible:
		_pictures.visible = on
		_fit()


## Small pale pictures after the words while the heading is folded, of what lies under it: `icons` is their names
## (UiStyle.icon) -> whether it is lit, as FoldStrip.light; {} for none.
func show_folded(icons: Dictionary) -> void:
	if icons == _shown:
		return
	_shown = icons.duplicate()
	for c in _pictures.get_children():
		_pictures.remove_child(c)
		c.queue_free()
	for icon: String in icons:
		var r := _small(icon)
		r.modulate = UiStyle.ACCENT if icons[icon] else Color(1.0, 1.0, 1.0, PALE)
		_pictures.add_child(r)
	_pictures.visible = not icons.is_empty() and _pictures.modulate.a > 0.0
	_fit()


## How much of what lies under the heading is ready to be taken; 0 shows nothing.
func show_done(n: int) -> void:
	_done.visible = n > 0
	_done_count.text = str(n)


## The pictures give way to the name: those there is no room for are not shown.
func _fit() -> void:
	if size.x > 0.0 and _pictures != null and _pictures.visible:
		var others := _row.get_combined_minimum_size().x - _name.custom_minimum_size.x - _pictures.get_combined_minimum_size().x
		var room := size.x - others - ceilf(UiStyle.text_width(_name.text)) + PICTURE_GAP
		for r: Control in _pictures.get_children():
			room -= r.get_combined_minimum_size().x + PICTURE_GAP
			r.visible = room >= 0.0
	super()
