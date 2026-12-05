extends LineEdit
## The search field of a long list of things (the bag, the craft tab), as the one of
## «Книга знаний» (Kit.field «Поиск»), hidden until the list is pulled down past its
## top (DragScroll.pulled): a list whose rows all fit does not stretch, so only a long one
## shows it. Put it over the list; the list asks `matches` for each thing's name and is
## shown anew on `changed` (the field shown or hidden too, so the window refits). Left
## empty, it hides again when it lets go of the keys; `put_away` (the window closed)
## empties and hides it. The words are matched in the language of the game, anywhere in
## the name, regardless of case. The list gets `short_pull`, so a short list is pulled
## as a long one; scrolled down (DragScroll.went_down) with nothing typed and the field not
## being typed in, the field hides again (the user, 2026-12-05).

const Kit := preload("res://src/client/ui/kit/kit.gd")
const TextField := preload("res://src/client/ui/text_field.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## The words changed, or the field came or went.
signal changed

## Off, a pull shows nothing (a dye vat's list).
var enabled := true:
	set(on):
		enabled = on
		if _drag != null:
			_drag.short_pull = on

var _drag: Node


func _init(drag: Node) -> void:
	placeholder_text = "[search]"
	custom_minimum_size.y = Kit.FIELD_H
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	visible = false
	TextField.fit(self)
	_drag = drag
	drag.short_pull = true
	drag.pulled.connect(reveal)
	drag.went_down.connect(_on_down)
	text_changed.connect(func(_t: String) -> void: changed.emit())
	editing_toggled.connect(_on_editing)


## Shows the field (a list pulled down).
func reveal() -> void:
	if visible or not enabled:
		return
	visible = true
	changed.emit()


## Empties and hides the field; `quiet`, without `changed` (from the list's own refresh).
func put_away(quiet := false) -> void:
	var was := visible or text != ""
	text = ""
	visible = false
	if was and not quiet:
		changed.emit()


## The words searched for, lower case ("" for none).
func words() -> String:
	return text.strip_edges().to_lower() if visible else ""


## Whether `title` (a phrase key or a text) holds the words searched for.
func matches(title: String) -> bool:
	var w := words()
	return w == "" or Lang.t(title).to_lower().contains(w)


## The list scrolled down: an empty field not typed in goes away.
func _on_down() -> void:
	if visible and text.strip_edges() == "" and not is_editing():
		put_away()


func _on_editing(on: bool) -> void:
	if not on and text.strip_edges() == "":
		put_away()
