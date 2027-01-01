extends VBoxContainer
## The server's message of the day in the host's window (HostScreen): its name with the letters counted (red past
## Motd.MOST), a box of a few lines (Kit.text_box) and who sees it, with a line in red while there is a link in it. When the
## box lets the keys go it shows the words as the server keeps them (Motd.clean) and `told` says them, not at every
## letter: those who play are told each change.

const Lang := preload("res://src/shared/content/lang.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Motd := preload("res://src/shared/net/motd.gd")

## The height of the box: six lines.
const TALL := 80

signal told(text: String)

var box: TextEdit
var _count: Label
var _links: Label
## The words last told, or shown first.
var _said := ""


func _init(text: String, wide: float) -> void:
	add_theme_constant_override("separation", 6)
	var head := Kit.row(4)
	var name := Kit.caption("[message_of_the_day]")
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name)
	_count = Kit.caption("")
	head.add_child(_count)
	add_child(head)
	box = Kit.text_box(Lang.t("[message_of_the_day_hint]"), wide, TALL, Motd.MOST)
	box.text_changed.connect(_changed)
	box.focus_exited.connect(_tell)
	add_child(box)
	_links = Kit.note("[links_are_cut_out]", wide, UiStyle.DANGER)
	add_child(_links)
	add_child(Kit.note("[message_of_the_day_about]", wide))
	show_text(text)


## The words as the server would keep them.
func text() -> String:
	return Motd.clean(box.text)


## Shows `text`, changed elsewhere (the command `motd`), unless the host is writing.
func show_text(text: String) -> void:
	if box.has_focus():
		return
	_said = text
	if box.text != text:
		box.text = text
	_changed()


## The window goes, the box perhaps still with the keys: what was written is told.
func _exit_tree() -> void:
	_tell()


func _changed() -> void:
	var n := box.text.length()
	_count.text = "%d/%d" % [n, Motd.MOST]
	_count.add_theme_color_override("font_color", UiStyle.MUTED if n <= Motd.MOST else UiStyle.DANGER)
	_links.visible = Motd.has_link(box.text)


func _tell() -> void:
	var now := text()
	if box.text != now:
		box.text = now
		_changed()
	if now != _said:
		_said = now
		told.emit(now)
