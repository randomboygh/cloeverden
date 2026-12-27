extends PanelContainer
## The autopilot at work (Autopilot, «Тестирование → Игрок»), in the top left corner under the state: what it does now, the
## thing it is all for, and a cross that turns it off.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const Items := preload("res://src/shared/content/items.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## The words keep to this width, so the panel does not jump with each of them.
const WIDE := 150

var _pilot
var _icon: TextureRect
var _title: Label
var _aim: Label


func _init(_game) -> void:
	visible = false
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", UiStyle.panel(Vector4(5, 4, 5, 4)))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(head)
	_icon = TextureRect.new()
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_icon.custom_minimum_size = Vector2(16, 16)
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.texture = UiStyle.icon("walk_to")
	head.add_child(_icon)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.custom_minimum_size = Vector2(WIDE, 0)
	head.add_child(words)
	_title = _line(words, UiStyle.label())
	_aim = _line(words, UiStyle.label("", UiStyle.MUTED))
	var cross := TabRow.icon_button(UiStyle.icon("close"), "[autopilot_stop]", func() -> void: _pilot.turn(false))
	cross.custom_minimum_size = Vector2(18, 16)
	cross.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(cross)


static func _line(to: Control, label: Label) -> Label:
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	to.add_child(label)
	return label


func watch(pilot) -> void:
	_pilot = pilot
	pilot.changed.connect(_on_changed)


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
	_aim.text = Lang.f("[pilot_aim]", [Lang.t(aim if aim.begins_with("[") else Items.title(aim))]) if aim != "" else Lang.t("[autopilot]")
	for label: Label in [_title, _aim]:
		# A wrapped label tells its height only at its real width.
		label.size.x = WIDE
		label.update_minimum_size()
	reset_size.call_deferred()
