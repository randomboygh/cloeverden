extends RefCounted
## A character of this device among others: a row of a list (PickRow; «Персонаж», CharactersWindow) or a button (who lives in
## a world, «Мир», WorldList) with its figure, small, and two lines beside it, its name and what is told of it; and the strip over the worlds and the servers that
## says who goes there, with «Сменить». All static.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const PickRow := preload("res://src/client/ui/kit/pick_row.gd")
const NewsMarks := preload("res://src/client/ui/kit/news_marks.gd")
const FigurePreview := preload("res://src/client/ui/character/figure_preview.gd")
const FigureStage := preload("res://src/client/ui/character/figure_stage.gd")
const SavedCharacter := preload("res://src/client/ui/character/saved_character.gd")

## UI px: how tall a row is, the room of its figure, and the button of the strip.
const ROW_H := 46
const FIGURE_W := 30
const CHANGE_W := 76
## Lines at most of what the strip tells, the name over them: as tall as its figure.
const ABOUT_LINES := 3


## A button of the character of `record` called `name`, `about` under it.
static func button(record: Dictionary, name: String, about: String, action: Callable, height := ROW_H) -> Button:
	var b := Kit.button("", action, 0, height)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var inner := Kit.row(8)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	b.add_child(inner)
	var figure := _figure(record, 1)
	figure.custom_minimum_size.x = FIGURE_W
	inner.add_child(figure)
	var words := _words(name, about)
	inner.add_child(words)
	words.get_child(1).add_theme_color_override("font_color", UiStyle.MUTED)
	return b


## The row of the character of `record` called `name` in a list of them one is picked from (PickList).
static func row(record: Dictionary, name: String, action: Callable) -> PickRow:
	var r := PickRow.new(action, ROW_H)
	var figure := _figure(record, 1)
	figure.custom_minimum_size.x = FIGURE_W
	r.box.add_child(figure)
	r.write(name, "", "")
	return r


## What is told of the character of strip `c` from now on.
static func tell(c: Control, about: String) -> void:
	c.get_meta("words").get_child(1).text = about


## The strip: the character of `record` called `name`, `about` it, and the button `text`, null for none (a `text` of "").
static func strip(record: Dictionary, name: String, about: String, text: String, action: Callable) -> PanelContainer:
	var c := PanelContainer.new()
	c.add_theme_stylebox_override("panel", UiStyle.well())
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := Kit.row(4)
	c.add_child(row)
	row.add_child(_figure(record, 2))
	var words := _words(name, about)
	# A long name of a server or a long seed goes on under itself.
	var told: Label = words.get_child(1)
	told.clip_text = false
	told.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	told.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	told.max_lines_visible = ABOUT_LINES
	words.get_child(0).add_theme_color_override("font_color", UiStyle.ACCENT)
	words.get_child(1).add_theme_color_override("font_color", UiStyle.MUTED)
	row.add_child(words)
	c.set_meta("words", words)
	if text != "":
		var b := Kit.button(text, action, CHANGE_W)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(NewsMarks.watch(b, "worlds/characters"))
		c.set_meta("button", b)
	return c


static func _figure(record: Dictionary, pixels: int) -> FigurePreview:
	var f := FigurePreview.new([], pixels, FigureStage.CROP)
	f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SavedCharacter.dress(f, record)
	return f


static func _words(name: String, about: String) -> VBoxContainer:
	var out := Kit.column(2)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.alignment = BoxContainer.ALIGNMENT_CENTER
	out.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for text: String in [name, about]:
		var l := UiStyle.label(text)
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		out.add_child(l)
	return out
