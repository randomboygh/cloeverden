extends PanelContainer
## The work that goes on by itself (WorkLock), in the top left corner under the state while the lock is shut: the lock,
## what is done, how much of it is done already (or that the body rests, or takes what it has to a chest), and a cross
## that opens the lock. On a phone the lock stands on the action button instead (LockMark), so this is a computer's, which
## has no such button.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const Lang := preload("res://src/shared/content/lang.gd")

const WORKS := {"trees": "[work_trees]", "ore": "[work_ore]", "berries": "[work_berries]", "quarry": "[work_quarry]",
	"plants": "[work_plants]", "fish": "[work_fish]", "hold": "[work_hold]"}

var game
var _title: Label
var _done: Label


func _init(g) -> void:
	game = g
	visible = false
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", UiStyle.panel(Vector4(5, 4, 5, 4)))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 5)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(head)
	var icon := TextureRect.new()
	icon.texture = UiStyle.icon("work_lock")
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(icon)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 3)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(words)
	_title = UiStyle.label()
	words.add_child(_title)
	_done = UiStyle.label("", UiStyle.MUTED)
	_done.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	words.add_child(_done)
	var cross := TabRow.icon_button(UiStyle.icon("close"), "[stop_walking]", func() -> void: _lock().open())
	cross.custom_minimum_size = Vector2(18, 16)
	cross.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(cross)


## Watches the lock (WorkLock): shown while it is shut.
func watch(lock) -> void:
	lock.changed.connect(_on_changed)


func _lock():
	return game.controls.work_lock


func _on_changed() -> void:
	var lock = _lock()
	visible = lock.on and not game.controls.touch
	if not visible:
		return
	_title.text = WORKS[lock.kind]
	_done.visible = lock.kind != lock.HOLD
	_done.text = Lang.t("[work_rests]") if lock.resting() else Lang.t("[work_carries]") if lock.carrying() \
		else Lang.f("[work_done]", [lock.count])
	reset_size()
