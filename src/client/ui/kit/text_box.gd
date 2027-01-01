extends TextEdit
## A box of several lines that takes no more than `most` letters (Kit.text_box and the windows of a note, a map's hint and a
## book): a page pasted by mistake (a hundred thousand letters) is laid out again at every frame, and the game stands still
## for minutes on a phone. The box holds more than what will be kept (ROOM times as many), so a text a little too long is cut
## by the player, who sees the count in red. What a phone's keyboard writes in the browser is cut by the page (TextField).

const TextField := preload("res://src/client/ui/kit/text_field.gd")

const ROOM := 2

## Letters the box holds.
var most := 0


func _init(kept: int) -> void:
	most = kept * ROOM
	focus_entered.connect(func() -> void: TextField.cut_at(most))
	focus_exited.connect(func() -> void: TextField.cut_at(0))


func _paste(_caret: int) -> void:
	put(DisplayServer.clipboard_get())


func _paste_primary_clipboard(_caret: int) -> void:
	put(DisplayServer.clipboard_get_primary())


## Puts `words` in place of what is selected, as many of them as the box has room for.
func put(words: String) -> void:
	if not editable:
		return
	var room := most - text.length() + get_selected_text().length()
	insert_text_at_caret(words.left(maxi(room, 0)))
