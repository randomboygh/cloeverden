extends VBoxContainer
## The form of one record in the content editor (content_editor.gd), made from its kind's
## schema (Content.schema): a row per field, its name on the left (in the game's language,
## FieldNames; under the row a line with the YAML's name and what it does) and what
## changes it on the right — a switch for a bool, a row of values with arrows for a
## choice of a few (an enum, a whole number in a short range), a text field for the rest
## (a number, a word, an id, or a list or mapping written as YAML on one line:
## `[a, b]`, `{core:fiber: 2}`). Every field's name is light, one changed amber, one with
## a wrong value red; the line under it is paler (ABOUT). `values` gives every field's value as the data holds it; `errors` checks
## them as the loader would (ContentEdits.check). On top, the title and the description
## as the player reads them, in the game's language (`texts_changed`: they are written as
## phrases of the mod, ContentEdits.save).

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const ChoiceRows := preload("res://src/client/ui/kit/choice_rows.gd")
const Content := preload("res://src/shared/content/content.gd")
const ContentEdits := preload("res://src/shared/content/content_edits.gd")
const Yaml := preload("res://src/shared/content/yaml.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const FieldNames := preload("res://src/client/ui/editor/field_names.gd")

## The fields not in the form: the id, the title and description (texts on top), the
## loader's own.
const HIDDEN := ["id", "title", "description", "mod", "bundle"]
## The texts on top, each with its name.
const TEXTS := [["title", "[editor_title]"], ["description", "[editor_about]"]]
## A whole number whose range holds no more values than this is a row of values.
const MOST_STEPS := 32
## Letters a value or a text takes at least; a longer one the record has keeps twice its own.
const MOST := 4096
## The width of the value between the arrows of a row of values.
const VALUE_WIDTH := 120.0
## The colour of the line under a field's row: paler than UiStyle.MUTED, under the names.
const ABOUT := Color("#9c8b6c")
## The types written as YAML on one line.
const WRITTEN := ["list", "amounts", "shares", "entries", "vec3", "colors", "map", "layers"]

## A field's value was changed.
signal edited
## A picture is wanted for picture field `field` (ContentEdits.PICTURES): its button was tapped.
signal picture_wanted(field: String)
## The voxel editor is wanted for model field `field` (ContentEdits.MODELS): its button was tapped.
signal model_wanted(field: String)

## The tallest a picture's preview is drawn, in UI px.
const PREVIEW_H := 48.0

var kind: String
## The record as loaded (defaults filled in, patches applied).
var rec: Dictionary
## Field -> [its type, its name Label, the control that holds its value].
var fields := {}
## Text ("title", "description") -> [its name Label, its LineEdit, the text as it was].
var texts := {}
var _choices: ChoiceRows
## The values picked on the rows of values, by field.
var _picked := {}
## Each field's value as the form first showed it (var_to_str): what the player changed is
## measured from it, so a value the form cannot show exactly as loaded (a float of a
## vector, a field with no value) never counts as a change (user 2026-12-05).
var _shown := {}


func _init(kind_: String, rec_: Dictionary, name_width: float) -> void:
	kind = kind_
	rec = rec_
	add_theme_constant_override("separation", 2)
	_choices = ChoiceRows.new(name_width, VALUE_WIDTH, Kit.SQUARE)
	for t: Array in TEXTS:
		_phrase(t[0], t[1], name_width)
	var schema: Dictionary = Content.fields(kind)
	for field: String in schema:
		if field in HIDDEN:
			continue
		var spec: Dictionary = schema[field]
		var value: Variant = ContentEdits.data_of(Content.value(rec, field, spec.get("default")))
		var steps := _steps(spec)
		if spec.type == "bool":
			_switch(field, value == true, name_width)
		elif not steps.is_empty():
			_picked[field] = steps.find(str(value))
			_choices.add(self, FieldNames.of(kind, field)[0], steps, func() -> int: return _picked[field],
				func(i: int) -> void:
					_picked[field] = i
					_mark(field)
					edited.emit(), {"stop": spec.type == "int"})
			fields[field] = ["choice", _choices.rows[-1].name, steps]
		else:
			_text(field, value, spec, name_width)
		if ContentEdits.PICTURES.has("%s.%s" % [kind, field]):
			_picture(field, name_width)
		_about(field)
		_shown[field] = var_to_str(value(field))
		_mark(field)
	_choices.refresh()


## The values a field is picked from on a row of values, [] for a field written.
static func _steps(spec: Dictionary) -> Array:
	if spec.type == "enum":
		return spec.values.duplicate()
	if spec.type == "int" and spec.has("min") and spec.has("max") and spec.max - spec.min < MOST_STEPS:
		return range(spec.min, spec.max + 1).map(func(i: int) -> String: return str(i))
	return []


func _switch(field: String, on: bool, name_width: float) -> void:
	var row := Kit.row(4)
	var name := _name(FieldNames.of(kind, field)[0], name_width)
	row.add_child(name)
	var sw := Kit.check("", on)
	sw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sw.toggled.connect(func(_on: bool) -> void:
		_mark(field)
		edited.emit())
	row.add_child(sw)
	add_child(row)
	fields[field] = ["bool", name, sw]


func _text(field: String, value: Variant, spec: Dictionary, name_width: float) -> void:
	var row := Kit.row(4)
	var name := _name(FieldNames.of(kind, field)[0], name_width)
	row.add_child(name)
	var hint := ""
	if spec.has("min") or spec.has("max"):
		hint = "%s…%s" % [spec.get("min", ""), spec.get("max", "")]
	var was: String = value if value is String else Yaml.inline(value)
	var f := Kit.field(hint, 0.0, maxi(MOST, was.length() * 2))
	f.text = was
	f.text_changed.connect(func(_t: String) -> void:
		_mark(field)
		edited.emit())
	row.add_child(f)
	add_child(row)
	fields[field] = ["text", name, f]


func _phrase(field: String, title: String, name_width: float) -> void:
	var row := Kit.row(4)
	var name := _name(title, name_width)
	row.add_child(name)
	var was := Lang.t(str(rec.get(field, "")))
	if field == "title" and was == str(rec.get("id", "")):
		was = ""
	var f := Kit.field("", 0.0, maxi(MOST, was.length() * 2))
	f.text = was
	f.text_changed.connect(func(t: String) -> void:
		name.add_theme_color_override("font_color", UiStyle.ACCENT if t.strip_edges() != was else UiStyle.INK)
		edited.emit())
	row.add_child(f)
	add_child(row)
	texts[field] = [name, f, was]


## The texts changed ({"title": …, "description": …}), as written, in the game's language.
func texts_changed() -> Dictionary:
	var out := {}
	for field: String in texts:
		var now: String = (texts[field][1] as LineEdit).text.strip_edges()
		if now != texts[field][2]:
			out[field] = now
	return out


## A picture field's row of its own: the picture as it is (a preview, nearest pixels) and
## «PNG…», which asks for another (`picture_wanted`); a model's also «Edit model» under it
## (`model_wanted`, the voxel editor).
func _picture(field: String, name_width: float) -> void:
	var row := Kit.row(4)
	var room := Control.new()
	room.custom_minimum_size.x = name_width
	row.add_child(room)
	var img := Content.picture(ContentEdits.picture_path(kind, rec, field))
	if img != null:
		var view := TextureRect.new()
		view.texture = ImageTexture.create_from_image(img)
		view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		var h := minf(PREVIEW_H, img.get_height() * maxf(1.0, floorf(PREVIEW_H / img.get_height())))
		view.custom_minimum_size = Vector2(minf(img.get_width() * h / img.get_height(), PREVIEW_H * 2.5), h)
		view.tooltip_text = "%d×%d" % [img.get_width(), img.get_height()]
		row.add_child(view)
	var b := Kit.button("[editor_pick_png]", func() -> void: picture_wanted.emit(field))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(b)
	add_child(row)
	if ContentEdits.MODELS.has("%s.%s" % [kind, field]):
		var edit := Kit.row(4)
		var room2 := Control.new()
		room2.custom_minimum_size.x = name_width
		edit.add_child(room2)
		var m := Kit.button("[voxel_edit]", func() -> void: model_wanted.emit(field))
		m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		edit.add_child(m)
		add_child(edit)


## The line under field `field`'s row: its name in the YAML, and what it does.
func _about(field: String) -> void:
	var about: String = FieldNames.of(kind, field)[1]
	var text := field if about == "" else "%s · %s" % [field, Lang.t(about)]
	var l := UiStyle.label(text, ABOUT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(l)


func _name(field: String, width: float) -> Label:
	var l := UiStyle.label(field)
	l.custom_minimum_size.x = width
	l.clip_text = true
	l.tooltip_text = field
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	return l


## Every field's value as the data holds it; a text that does not read is left as text
## (`errors` names it).
func values() -> Dictionary:
	var out := {}
	for field: String in fields:
		out[field] = value(field)
	return out


## The fields the player changed from what the form first showed, with their values.
func edited_values() -> Dictionary:
	var out := {}
	for field: String in fields:
		var v: Variant = value(field)
		if var_to_str(v) != _shown[field]:
			out[field] = v
	return out


## Field `field`'s value as the data holds it.
func value(field: String) -> Variant:
	var f: Array = fields[field]
	var spec: Dictionary = Content.fields(kind)[field]
	match f[0]:
		"bool":
			return (f[2] as Button).button_pressed
		"choice":
			var s: String = f[2][maxi(_picked[field], 0)]
			return s.to_int() if spec.type == "int" else s
	var text: String = (f[2] as LineEdit).text.strip_edges()
	match spec.type:
		"int":
			return text.to_int() if text.is_valid_int() else text
		"float":
			return text.to_float() if text.is_valid_float() and is_finite(text.to_float()) else text
	if spec.type in WRITTEN or (text.begins_with("[") or text.begins_with("{")):
		if text == "":
			return spec.get("default", [])
		var yaml := Yaml.new()
		var v: Variant = yaml.parse(text)
		return v if yaml.error == "" else text
	return text


## The names of the fields whose values are wrong for mod `mod`'s data, each lit red.
func errors(mod: String) -> Array:
	var out := []
	for field: String in fields:
		var why := ContentEdits.check(kind, field, value(field), mod)
		if why != "":
			out.append(field)
			(fields[field][1] as Label).add_theme_color_override("font_color", UiStyle.DANGER)
			(fields[field][1] as Label).tooltip_text = why
	return out


## Lights a field's name: amber when changed from what the form first showed, else light
## (one at its default too, user 2026-12-01).
func _mark(field: String) -> void:
	var l: Label = fields[field][1]
	var color := UiStyle.ACCENT if var_to_str(value(field)) != _shown[field] else UiStyle.INK
	l.add_theme_color_override("font_color", color)
	l.tooltip_text = field
