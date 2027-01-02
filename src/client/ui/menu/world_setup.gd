extends "res://src/client/ui/kit/window.gd"
## «Новый мир»: the world to make (NewWorld) in a window of its own, opened by «Создать сервер» for its «Новый мир…»
## (HostScreen). `game` is the Main node.

const NewWorld := preload("res://src/client/ui/menu/new_world.gd")

## The world is chosen; `fresh`: in the place of one saved (NewWorld.done).
signal done(fresh: bool)
signal cancelled

var game
var page: NewWorld
## The words of the button that makes the world; set before it is shown.
var finish := "[create_a_world]"


func _init(g) -> void:
	game = g


func _ready() -> void:
	build("[new_world]", 8)
	page = NewWorld.new(game)
	page.finish = finish
	page.plain = true
	page.done.connect(func(fresh: bool) -> void: done.emit(fresh))
	page.paged.connect(show_arrow)
	page.refit.connect(func() -> void:
		if is_inside_tree():
			fit())
	box.add_child(page)
	show_fitted()


func back() -> void:
	if not page.back():
		close()


func close() -> void:
	page.leave()
	cancelled.emit()


func layout(screen: Vector2) -> void:
	page.lay(screen, 2 * MARGIN + panel.get_combined_minimum_size().y - page.get_combined_minimum_size().y)


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event is InputEventKey and event.pressed and page.key(event):
		get_viewport().set_input_as_handled()
		return
	super(event)
