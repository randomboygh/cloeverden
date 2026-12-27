extends VBoxContainer
## The «Состояние» part of the person tab (person_panel.gd), between the figure and the
## skills: a section strip, then what acts on the character now (BodyState.list) as small
## wells of a picture and a few letters that wrap onto more lines, edged green for what
## helps and red for what hinders; the tooltip of each names it and says what it does and how long. A tap on one says
## which with `picked` (its key, BodyState.KEYS), the one `chosen` is edged amber. Looked at again every LOOK_EVERY
## seconds while shown (the timers run), drawn again only when the list changed (`changed`).

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const BodyState := preload("res://src/client/ui/character/body_state.gd")
const TapWell := preload("res://src/client/ui/kit/tap_well.gd")

signal picked(key: String)
signal changed

const GAP := 3
## The well's room inside its frame, and the picture's side.
const PAD := 3
const ICON := 12
const LOOK_EVERY := 0.5

var game
## The key of the state chosen (BodyState.KEYS), "" for none.
var chosen := "":
	set(v):
		if v != chosen:
			chosen = v
			_light()
## The strip over them.
var strip := Kit.section(ItemIcons.picture("heart"), "[person_state]", "[person_state]")
var _flow: HFlowContainer
var _none: Label
var _shown: Array = []
var _wait := 0.0
var _boxes := {}
var _lit: StyleBox
## A list given once (show_list: the interface gallery's sample), never looked at again.
var _fixed: Variant = null


func _init(g) -> void:
	game = g


func _ready() -> void:
	add_theme_constant_override("separation", 2)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(strip)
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
	_lit = UiStyle.slot(true)
	_lit.set_content_margin_all(PAD)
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
	if list == _shown:
		return
	_shown = list
	while _flow.get_child_count() < list.size():
		var i := _flow.get_child_count()
		var w := _well()
		w.tapped.connect(func() -> void: picked.emit(_shown[i].key))
		_flow.add_child(w)
	for i in _flow.get_child_count():
		var w: PanelContainer = _flow.get_child(i)
		w.visible = i < list.size()
		if not w.visible:
			continue
		var s: Dictionary = list[i]
		w.tooltip_text = s.tip
		var row := w.get_child(0)
		row.get_child(0).texture = s.picture
		var l: Label = row.get_child(1)
		l.text = s.letters
		l.visible = s.letters != ""
		l.add_theme_color_override("font_color", _ink(s.kind))
	_none.visible = list.is_empty()
	_light()
	changed.emit()


## The chips' edges: amber for the one chosen, each other by its kind.
func _light() -> void:
	if _flow == null:
		return
	for i in _shown.size():
		_flow.get_child(i).add_theme_stylebox_override("panel", _lit if _shown[i].key == chosen else _boxes[_shown[i].kind])


## The height the part takes with `rows` lines of wells, whatever acts now.
func tall(rows: int) -> float:
	var well := maxf(ICON, UiStyle.text_tall(["1"], 100.0)) + 2 * PAD
	return strip.get_combined_minimum_size().y + 2.0 + rows * well + (rows - 1) * GAP


## The state with key `key` as shown now (BodyState.state), {} when it is over.
func state(key: String) -> Dictionary:
	var at := _shown.find_custom(func(s: Dictionary) -> bool: return s.key == key)
	return _shown[at] if at >= 0 else {}


## The chip of the state with key `key`, null when it is over.
func chip(key: String) -> Control:
	var at := _shown.find_custom(func(s: Dictionary) -> bool: return s.key == key)
	return _flow.get_child(at) if at >= 0 else null


## Shows states `list` (as BodyState.list gives them) in place of the character's, for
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
func _well() -> TapWell:
	var p := TapWell.new()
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
