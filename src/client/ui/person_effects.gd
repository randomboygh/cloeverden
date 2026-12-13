extends VBoxContainer
## The «Состояние» part of the person tab (person_panel.gd), between the figure and the
## skills: a section strip, then what acts on the character now (BodyState.list) as small
## wells of a picture and a few letters that wrap onto more lines, edged green for what
## helps and red for what hinders; the tooltip of each says where it comes from and what it
## does. Looked at again every LOOK_EVERY seconds while shown (the timers run), drawn
## again only when the list changed.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const ItemIcons := preload("res://src/client/ui/item_icons.gd")
const BodyState := preload("res://src/client/ui/body_state.gd")

const GAP := 3
## The well's room inside its frame, and the picture's side.
const PAD := 3
const ICON := 12
const LOOK_EVERY := 0.5

var game
var _flow: HFlowContainer
var _none: Label
var _shown: Array = []
var _wait := 0.0
var _boxes := {}
## A list given once (show_list: the interface gallery's sample), never looked at again.
var _fixed: Variant = null


func _init(g) -> void:
	game = g


func _ready() -> void:
	add_theme_constant_override("separation", 2)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(Kit.section(ItemIcons.picture("heart"), "[person_state]", "[person_state]"))
	_flow = HFlowContainer.new()
	_flow.add_theme_constant_override("h_separation", GAP)
	_flow.add_theme_constant_override("v_separation", GAP)
	_flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flow)
	_none = UiStyle.label("[nothing_acts_on_you]", UiStyle.MUTED)
	_none.visible = false
	add_child(_none)
	for k: int in [BodyState.GOOD, BodyState.BAD, BodyState.PLAIN]:
		var b: StyleBox = UiStyle.slot_edged(_edge(k))
		b.set_content_margin_all(PAD)
		_boxes[k] = b
	refresh()


func _process(delta: float) -> void:
	if _fixed != null or not is_visible_in_tree():
		return
	_wait -= delta
	if _wait <= 0.0:
		refresh()


## The list looked at again, drawn again if it changed.
func refresh() -> void:
	_wait = LOOK_EVERY
	if _flow == null:
		return
	var list: Array = _fixed if _fixed != null else BodyState.list(game.character)
	var key := list.map(func(e: Array) -> Array: return [e[0], e[1], e[2], e[3]])
	if key == _shown:
		return
	_shown = key
	while _flow.get_child_count() < list.size():
		_flow.add_child(_well())
	for i in _flow.get_child_count():
		var w: PanelContainer = _flow.get_child(i)
		w.visible = i < list.size()
		if not w.visible:
			continue
		var e: Array = list[i]
		w.add_theme_stylebox_override("panel", _boxes[e[2]])
		w.tooltip_text = e[3]
		var row := w.get_child(0)
		row.get_child(0).texture = e[0]
		var l: Label = row.get_child(1)
		l.text = e[1]
		l.visible = e[1] != ""
		l.add_theme_color_override("font_color", _ink(e[2]))
	_none.visible = list.is_empty()


## Shows entries `list` (as BodyState.list gives them) in place of the character's, for
## good: the «Витрина интерфейса» shows the chips so, with no character behind them.
func show_list(list: Array) -> void:
	_fixed = list
	_shown = []
	refresh()


static func _edge(kind: int) -> Color:
	match kind:
		BodyState.GOOD:
			return UiStyle.GOOD_DARK
		BodyState.BAD:
			return UiStyle.DANGER_DARK
	return UiStyle.EDGE


static func _ink(kind: int) -> Color:
	match kind:
		BodyState.GOOD:
			return UiStyle.GOOD
		BodyState.BAD:
			return UiStyle.DANGER
	return UiStyle.INK


## A well: a picture and a few letters.
func _well() -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(row)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(ICON, ICON)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var label := UiStyle.label()
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	return p
