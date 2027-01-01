extends PanelContainer
## The autopilot at work (Autopilot, «Тестирование → Игрок»), in the top left corner under the state: what it does now, the
## thing it is all for (by which of the newcomer's hints), what that takes and how much of it is there, what comes after, its last
## thoughts one under another, and a cross that turns it off. A tap folds all but the first two lines.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const Items := preload("res://src/shared/content/items.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const Measure := preload("res://src/client/common/measure.gd")

## The words keep to this width, so the panel does not jump with each of them.
const WIDE := 150
## The words under the head go the whole width; how many thoughts show, how many aims to come.
const FULL := 192
const LINES := 4
const NEXT := 3
## How often what the aim takes is counted anew, seconds.
const LOOK_EVERY := 0.5

var _pilot
var _icon: TextureRect
var _title: Label
var _aim: Label
var _of_hint: Label
var _full: VBoxContainer
var _parts: HFlowContainer
var _then: Label
var _gap: Control
var _lines: Array[Label] = []
var _small := false
## The bag's window is open under the panel.
var _under_bag := false
var _game
var _parts_seen := "-"
var _look_in := 0.0


func _init(game) -> void:
	_game = game
	visible = false
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", UiStyle.panel(Vector4(5, 4, 5, 4)))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 3)
	all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(all)
	all.add_child(head)
	_icon = TextureRect.new()
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_icon.custom_minimum_size = Vector2(16, 16)
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.texture = UiStyle.icon("walk_to")
	head.add_child(_icon)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 3)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.custom_minimum_size = Vector2(WIDE, 0)
	head.add_child(words)
	_title = _line(words, UiStyle.label())
	_aim = _line(words, UiStyle.label("", UiStyle.MUTED))
	_of_hint = _line(words, UiStyle.label("", UiStyle.ACCENT))
	var cross := TabRow.icon_button(UiStyle.icon("close"), "[autopilot_stop]", func() -> void: _pilot.turn(false))
	cross.custom_minimum_size = Vector2(18, 16)
	cross.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(cross)
	_full = VBoxContainer.new()
	_full.add_theme_constant_override("separation", 3)
	_full.mouse_filter = Control.MOUSE_FILTER_IGNORE
	all.add_child(_full)
	_parts = HFlowContainer.new()
	_parts.add_theme_constant_override("h_separation", 8)
	_parts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full.add_child(_parts)
	_then = _line(_full, UiStyle.label("", UiStyle.MUTED), FULL)
	_gap = Kit.gap(2.0)
	_full.add_child(_gap)
	for i in LINES:
		_lines.append(_line(_full, UiStyle.label("", UiStyle.MUTED), FULL))
	gui_input.connect(_on_input)


static func _line(to: Control, label: Label, wide := WIDE) -> Label:
	label.custom_minimum_size.x = wide
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	to.add_child(label)
	return label


func watch(pilot) -> void:
	_pilot = pilot
	pilot.changed.connect(_on_changed)


func _process(delta: float) -> void:
	_look_in -= delta
	if visible and _game.hud != null and _game.hud.bag_open() != _under_bag:
		_on_changed()
	if not visible or not _full.visible or _look_in > 0.0:
		return
	_look_in = LOOK_EVERY
	_show_parts()


func _on_changed() -> void:
	visible = _pilot.on
	if not visible:
		return
	if _pilot.doing == "":
		_title.text = Lang.t("[autopilot]")
	elif _pilot.doing_what != "" and Lang.t(_pilot.doing).contains("%s"):
		_title.text = Lang.f(_pilot.doing, [Lang.t(Items.title(_pilot.doing_what))])
	else:
		_title.text = Lang.t(_pilot.doing).trim_suffix(": %s")
	var aim: String = _pilot.goal
	_aim.text = Lang.f("[pilot_aim]", [_name(aim)]) if aim != "" else Lang.t("[autopilot]")
	_aim.visible = _aim.text != _title.text
	_of_hint.visible = not _pilot.hint.is_empty() and aim != ""
	if _of_hint.visible:
		_of_hint.text = Lang.f("[pilot_th_hint_follows]", _pilot.hint.slice(0, 2))
	_under_bag = _game.hud != null and _game.hud.bag_open()
	if _under_bag:
		# Over the bag's window there is room for two lines: what is done, and why.
		_of_hint.visible = false
		if not _pilot.thoughts.is_empty() and _pilot.doing != "[pilot_makes]":
			_aim.text = _words(_pilot.thoughts[-1])
			_aim.visible = true
	_full.visible = not _small and not _under_bag
	if _full.visible:
		_show_parts()
		_then.visible = not _pilot.later.is_empty() and aim != ""
		if _then.visible:
			_then.text = Lang.f("[pilot_th_next]", [", ".join(_pilot.later.slice(0, NEXT).map(_name))])
		var told: Array = _pilot.thoughts.slice(-LINES)
		for i in LINES:
			_lines[i].visible = i < told.size()
			if i < told.size():
				_lines[i].text = _words(told[i])
				_lines[i].add_theme_color_override("font_color", UiStyle.INK if i == told.size() - 1 else UiStyle.MUTED)
	for label: Label in [_title, _aim, _of_hint, _then] + _lines:
		# A wrapped label tells its height only at its real width.
		label.size.x = label.custom_minimum_size.x
		label.update_minimum_size()
	reset_size.call_deferred()


## What aim `id` is called: an item, or a key of the language.
static func _name(id: String) -> String:
	return Lang.t(id if id.begins_with("[") else Items.title(id))


## Thought `t` (PilotShow.thoughts) in words.
static func _words(t: Array) -> String:
	return Lang.f(t[0], t[1].map(func(v: Variant) -> Variant:
		return _name(v) if v is String else Measure.distance(v) if v is float else str(v)))


## What the aim takes, a picture and «2/5» for each, green once it is there.
func _show_parts() -> void:
	var parts: Array = _pilot.parts() if _pilot.goal != "" else []
	var seen := str(parts)
	if seen == _parts_seen:
		return
	_parts_seen = seen
	Kit.clear(_parts)
	_parts.visible = not parts.is_empty()
	for p: Array in parts:
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pic := TextureRect.new()
		pic.texture = ItemIcons.of_item(p[0])
		pic.custom_minimum_size = Vector2(16, 16)
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(pic)
		var n := UiStyle.label("%d/%d" % [p[1], p[2]], UiStyle.GOOD if p[1] >= p[2] else UiStyle.INK)
		n.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		cell.add_child(n)
		_parts.add_child(cell)


## A tap folds the panel to its two lines, or unfolds it.
func _on_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		accept_event()
		_small = not _small
		_parts_seen = "-"
		_on_changed()
