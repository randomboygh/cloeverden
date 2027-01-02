extends "res://src/client/ui/kit/window.gd"
## «Все сохранения»: the file picked by «Загрузить…» of a window that lists worlds has all the saves of a device (LoadFile).
## Its settings take the place of those here and the game starts again, so the player says so first; then its button tells how
## the taking goes. The cross leaves all as it is.

const Lang := preload("res://src/shared/content/lang.gd")
const ROW_H := 36
## Loaded and not preloaded: LoadFile preloads this window.
const LOAD_FILE := "res://src/client/ui/menu/load_file.gd"

signal closed

var game
var _take: Button
var _error: Label
var _busy := false


func _init(g) -> void:
	game = g


func _ready() -> void:
	build("[all_saves]", 8, Kit.WIDTH)
	box.add_child(Kit.note("[all_saves_about]"))
	_error = Kit.note("", 0.0, UiStyle.DANGER)
	_error.visible = false
	box.add_child(_error)
	_take = Kit.accent_button("[take_all_saves]", take, 0, ROW_H)
	box.add_child(_take)
	show_fitted()


func back() -> void:
	if not _busy:
		closed.emit()


func take() -> void:
	_busy = true
	_take.disabled = true
	load(LOAD_FILE).take_saves(game, self)


# --- What LoadFile asks of the window over which a file is taken ------------------------------------

func tell(text: String, ok: Variant = true) -> void:
	_error.visible = ok is bool and not ok
	_error.text = text if _error.visible else ""
	# Under way, or done: the game starts again in a moment.
	_busy = text != "" and not _error.visible
	_take.disabled = _busy
	_take.text = text if _busy else "[take_all_saves]"


func _cover(window: Control) -> void:
	visible = false
	get_parent().add_child(window)


func _uncover(window: Control) -> void:
	window.queue_free()
	visible = true
	fit.call_deferred()


func start_again() -> void:
	game.restart(false)
