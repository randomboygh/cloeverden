extends "res://src/client/ui/kit/window.gd"
## «Сервер ещё работает»: the game is left while the server made in it runs (MenuPages.ask_to_quit). «Оставить и выйти»
## has a server apart from the game take the world over first (ServerLink.hand_over): then `left`, and the game may close;
## «Остановить и выйти» says `left` at once, and the server goes with the game; «Отмена» or Escape `cancelled`.

const Lang := preload("res://src/shared/content/lang.gd")

const ROW_H := 34

signal cancelled
signal left

var game
var _asked: Label
var _buttons: Array[Button] = []
## The world is being handed over: the game cannot stay in it any more.
var _going := false


func _init(g) -> void:
	game = g


func _ready() -> void:
	closes = false
	build("[server_still_runs]", 8, Kit.WIDTH)
	var node: Node = game.link.hosted
	# The host is on it too.
	var others: int = maxi(node.server.online() - (1 if game.link.welcomed() else 0), 0)
	_asked = Kit.note(Lang.f("[nobody_else_on_it]", [node.config.title]) if others == 0
		else Lang.f(Lang.counted(others, ["[players_on_it_1]", "[players_on_it_2]", "[players_on_it_5]"]), [node.config.title, others]),
		0.0, UiStyle.INK)
	box.add_child(_asked)
	if others > 0:
		box.add_child(Kit.note("[friends_come_back]"))
	if node.tunnel != null:
		box.add_child(Kit.note("[new_link_from_the_internet]"))
	box.add_child(Kit.gap(2))
	for b: Array in [["[leave_it_and_quit]", _leave], ["[stop_it_and_quit]", left.emit], ["[cancel]", back]]:
		_buttons.append((Kit.accent_button if _buttons.is_empty() else Kit.button).call(b[0], b[1], 0, ROW_H))
		box.add_child(_buttons[-1])
	show_fitted()


## This window closes the game: asked again meanwhile (the window's cross), it is closed at once (MenuPages.ask_to_quit).
func quits() -> bool:
	return true


func back() -> void:
	if not _going:
		cancelled.emit()


func _leave() -> void:
	_going = true
	for b in _buttons:
		b.disabled = true
	_buttons[0].text = "[the_server_is_starting]"
	if await game.link.hand_over():
		left.emit()
	else:
		# The world is this device's own again: the menu says why, on the page a server is made from.
		game.link.show_apart_failed()


## Enter leaves the server running.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and is_visible_in_tree() and not _going \
			and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		_leave()
		return
	super(event)
