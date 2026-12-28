extends VBoxContainer
## What a player picks of their looks (Looks), as the «Персонаж» tab (CharacterPage) and a mirror's window (MirrorWindow)
## have it (the owner's ask, 2026-12-27): a row of tabs with pictures, one for each field; under it every option of it as a picture of the character as picked so far with that
## option on, close up where it is about the face; the one picked is lit, its name at its top (the owner's ask, 2026-12-28). A tap takes the option at once. The pictures are made one a frame
## (Figure.standing), so a tab opens without a stop.

const Kit := preload("res://src/client/ui/kit/kit.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Looks := preload("res://src/shared/content/looks.gd")
const Figure := preload("res://src/client/view/figures/figure.gd")
const PreviewShader := preload("res://shaders/figure_preview.gdshader")

## Each field's name and picture, in the order the tabs go.
const FIELDS := {"build": ["[body_build]", "person"], "skin": ["[skin]", "look_skin"], "hair": ["[hairstyle]", "look_hair"],
	"hair_colour": ["[hair_colour]", "look_hair_colour"], "brows": ["[brows]", "look_brows"], "eyes": ["[eyes]", "look_eyes"],
	"eye_shape": ["[eye_shape]", "look_eye_shape"], "eye_gap": ["[eye_gap]", "look_eye_gap"], "mouth": ["[mouth]", "look_mouth"],
	"beard": ["[beard]", "look_beard"], "face": ["[face_marks]", "look_marks"], "on_face": ["[on_face]", "look_on_face"]}
const COLUMNS := 4
## The fewest rows of pictures seen at once, the cut one telling that there is more; they take what room is left them.
const ROWS := 2.2
const GAP := 2
## The room round a picture for all of the button's frame to show, lit too: its dark outline and the band inside it.
const PAD := 4
## A picture's size, and the part of the figure's frame it shows, drawn to fill it: the head, the face alone, all of the body.
const PICTURE := Vector2(70, 60)
const HEAD := Rect2i(7, 12, 18, 15)
const FACE := Rect2i(10, 18, 12, 10)
const BODY := Rect2i(4, 12, 24, 20)
const SHOWN := {"build": BODY, "skin": HEAD, "hair": HEAD, "hair_colour": HEAD}

## Option `option` of `field` was picked: an id, or a place among the colours.
signal picked(field: String, option: Variant)

## The field whose options are shown.
var field := ""
var looks := {}
var _fields := []
var _tabs: HBoxContainer
var _grid: GridContainer
var _scroll: ScrollContainer
## The pictures still to make: [the option, where it goes].
var _to_draw := []


## The board of `fields` (all of FIELDS when none are named).
func _init(fields := []) -> void:
	add_theme_constant_override("separation", 6)
	_fields = FIELDS.keys().filter(func(f: String) -> bool: return fields.is_empty() or f in fields)
	_tabs = TabRow.tabs(_fields.map(func(f: String) -> Array:
		return [UiStyle.icon(FIELDS[f][1]), FIELDS[f][0], open.bind(f)]), Kit.BUTTON_H)
	for b: Button in _tabs.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		TabRow.set_pad(b, 2)
	add_child(_tabs)
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", GAP)
	_grid.add_theme_constant_override("v_separation", GAP)
	_scroll = Kit.scroll(_grid, false)
	see_rows()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_scroll)


## At least `rows` rows of pictures are seen at once, the rest scroll.
func see_rows(rows := ROWS) -> void:
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.custom_minimum_size.y = rows * (PICTURE.y + 2 * PAD + GAP) - GAP


## Every picture stands in the page with no scroll of their own: the page itself scrolls (a window has one scroll).
func see_all() -> void:
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size.y = 0.0


## Scrolls the pictures to option `at`, or the page they all stand in.
func _see(at: int) -> void:
	var tile: Control = _grid.get_child(at)
	var list := _scroll
	if _scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
		var n := get_parent()
		while n != null and not n is ScrollContainer:
			n = n.get_parent()
		list = n
	if list != null and list.is_visible_in_tree():
		list.ensure_control_visible(tile)


## Shows look `next`: the options of the field open anew unless it alone has changed.
func show_looks(next: Dictionary) -> void:
	var was := looks
	looks = next.duplicate()
	if field == "":
		open(_fields[0])
	elif was.merged({field: looks[field]}, true) == looks:
		_light()
	else:
		_fill()
		# «Случайно» may have picked one out of sight.
		_see_lit_next()


## Opens the tab of field `f`.
func open(f: String) -> void:
	if f == field:
		return
	field = f
	for i in _fields.size():
		var tab: Button = _tabs.get_child(i)
		TabRow.light(tab, _fields[i] == field)
		TabRow.dark_icon(tab, _fields[i] == field)
	_fill()
	_scroll.scroll_vertical = 0
	_see_lit_next()


## As `_see_lit`, once the pictures made anew are laid out: a list scrolled while they are not kept the length it had
## before, so its last rows could not be reached (2026-12-28).
func _see_lit_next() -> void:
	if is_inside_tree() and not get_tree().process_frame.is_connected(_see_lit):
		get_tree().process_frame.connect(_see_lit, CONNECT_ONE_SHOT)


## The option picked in sight as its tab opens; where the whole page scrolls it stays where it is, the tabs in sight.
func _see_lit() -> void:
	if is_inside_tree() and _scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
		_see(maxi(options(field).find(looks[field]), 0))


## The options of field `f`: the ids, or the places of the colours.
static func options(f: String) -> Array:
	return range(Looks.count(f)) if f in Looks.COLOURS else Looks.ids(f)


## The name of option `option` of field `f`: a colour without one (the skin's) has its number.
static func title_of(f: String, option: Variant) -> String:
	if option is int:
		var colour: Variant = Looks.data()[f][option]
		return str(colour.get("name", option + 1)) if colour is Dictionary else str(option + 1)
	return "[look_none]" if option == "" else str(Looks.data()[f].get(option, "[look_none]"))


func _fill() -> void:
	Kit.clear(_grid)
	_to_draw.clear()
	for option: Variant in options(field):
		_grid.add_child(_tile(option))
	_light()


## The option picked lit, its name on a strip of the frame's colour at the picture's top.
func _light() -> void:
	var all := options(field)
	for i in all.size():
		var tile: Button = _grid.get_child(i)
		var on: bool = all[i] == looks[field]
		TabRow.light(tile, on)
		if tile.has_meta("name"):
			tile.get_meta("name").visible = on
		elif on:
			tile.set_meta("name", _name_on(tile, title_of(field, all[i])))


## The name `text` over the picture at the top of `tile`, in as many lines as it needs: no ground of its own (the
## user's pick, 2026-12-28), a dark outline to read over any hair.
func _name_on(tile: Button, text: String) -> Label:
	var l := UiStyle.label(text, Color.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", 0)
	l.add_theme_color_override("font_outline_color", UiStyle.DARK_INK)
	l.add_theme_constant_override("outline_size", 4)
	tile.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, PAD)
	return l


## The button of option `option`, its picture empty yet.
func _tile(option: Variant) -> Button:
	var b := TabRow.small_button("", func() -> void: picked.emit(field, option))
	b.tooltip_text = title_of(field, option)
	b.custom_minimum_size = PICTURE + 2 * Vector2(PAD, PAD)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# On the light of the figure's stage: its dark outline would be lost on a button.
	var light := ColorRect.new()
	light.color = UiStyle.STAGE
	light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	light.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, PAD)
	b.add_child(light)
	var picture := TextureRect.new()
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	light.add_child(picture)
	_to_draw.append([option, picture])
	return b


func _process(_delta: float) -> void:
	if _to_draw.is_empty() or not is_visible_in_tree():
		return
	var next: Array = _to_draw.pop_front()
	var worn := looks.merged({field: next[0]}, true)
	# The hair shows best turned a little.
	var img := Figure.standing(Figure.dressed({}, worn), "se" if field == "hair" else "s")
	var picture: TextureRect = next[1]
	picture.texture = ImageTexture.create_from_image(img.get_region(SHOWN.get(field, FACE)))
	picture.material = ShaderMaterial.new()
	picture.material.shader = PreviewShader
	Figure.paint(picture.material, worn)


## Left and right pick the option before or after, up and down open the tab before or after. Whether `event` was taken.
func key(event: InputEvent) -> bool:
	if not (event is InputEventKey and event.pressed):
		return false
	match event.physical_keycode:
		KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D:
			var all := options(field)
			var to := posmod(all.find(looks[field]) + (1 if event.physical_keycode in [KEY_RIGHT, KEY_D] else -1), all.size())
			picked.emit(field, all[to])
			_see(to)
		KEY_UP, KEY_W, KEY_DOWN, KEY_S:
			var by := 1 if event.physical_keycode in [KEY_DOWN, KEY_S] else -1
			open(_fields[posmod(_fields.find(field) + by, _fields.size())])
		_:
			return false
	return true
