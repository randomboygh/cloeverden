extends PanelContainer
## The characters of a world side by side in one frame, each with its player's name under it, and how many more there are
## («Передать мир», «Мир из файла»): in their looks and clothes, as the world's folder keeps them (SavedCharacter), the
## player's own first, its name lit. A tap or a drag turns the one under it.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const FigurePreview := preload("res://src/client/ui/character/figure_preview.gd")
const SavedCharacter := preload("res://src/client/ui/character/saved_character.gd")

## The part of a figure's frame drawn: a body standing with nothing in its hands, as wide as its stand.
const CROP := Rect2i(3, 12, 26, 20)
## Screen pixels a pixel of the figures, and how many of them stand here at most: a window's row of them.
const PIXELS := 3
const MOST := 4

var _row: HBoxContainer


func _init() -> void:
	add_theme_stylebox_override("panel", UiStyle.stage())
	_row = Kit.row(0)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_row)


## Shows `list` (WorldFile.people).
func show_people(list: Array) -> void:
	Kit.clear(_row)
	var most := MOST if list.size() <= MOST else MOST - 1
	for p: Dictionary in list.slice(0, most):
		var one := Kit.column(0)
		one.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_row.add_child(one)
		var figure := FigurePreview.new([], PIXELS, CROP)
		figure.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		SavedCharacter.dress(figure, p.record)
		one.add_child(figure)
		one.add_child(_name(Lang.t("[you]") if p.mine else p.name, UiStyle.ACCENT if p.mine else UiStyle.INK))
	if list.size() > most:
		var more := _name(Lang.f("[n_more_asks]", [list.size() - most]), UiStyle.INK)
		more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		more.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_row.add_child(more)


## Name `text` as wide as a figure, cut where it is longer.
static func _name(text: String, color: Color) -> Label:
	var l := UiStyle.label(text, color)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = CROP.size.x * PIXELS
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l
