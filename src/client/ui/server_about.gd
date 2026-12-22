extends PanelContainer
## What the server in the address field of «Присоединиться» tells of itself before the player joins it: its name, the
## players, a lock when it asks a password, where players may fight and what that means, how long a newcomer is safe
## (ServerWords.about); or, in its middle, how the asking goes. As tall whatever it says, so nothing under it moves.

const Lang := preload("res://src/shared/content/lang.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Words := preload("res://src/client/ui/server_words.gd")

## The height of four lines, and the room of a line's picture.
const TALL := 55
const ICON := 12

var _wide := 0.0
var _rows: VBoxContainer


func _init(wide: float) -> void:
	_wide = wide - 2 * UiStyle.WELL_PAD
	add_theme_stylebox_override("panel", UiStyle.well())
	_rows = Kit.column(5)
	_rows.custom_minimum_size = Vector2(_wide, TALL)
	add_child(_rows)


## Shows the facts `f` (ServerFacts.read).
func tell(f: Dictionary) -> void:
	_clear()
	_rows.alignment = BoxContainer.ALIGNMENT_BEGIN
	var head := Words.row(Words.APART)
	_rows.add_child(head)
	# A server of another version does not let this game in: that matters more than who is there.
	var side := Lang.f("[players_n_of_n]", [f.online, f.most]) if f.same else "[another_version]"
	var lock := 0.0
	var title: String = f.title if f.title != "" else Lang.t("[server_name]")
	var name := Words.own_word(title, UiStyle.ACCENT)
	head.add_child(name)
	if f.password:
		var p := Words.picture("lock")
		head.add_child(p)
		lock = p.texture.get_width() + Words.APART
	head.add_child(Words.gap())
	head.add_child(Words.word(side, UiStyle.MUTED if f.same else UiStyle.DANGER))
	name.custom_minimum_size.x = minf(UiStyle.text_width(title), _wide - UiStyle.text_width(side) - lock - 3 * Words.APART)
	if f.pvp == "":
		_rows.add_child(Kit.note("[an_old_server_tells_nothing]", _wide))
		return
	for t: Array in Words.about(f.pvp, f.newcomer):
		var r := Words.row(6)
		var p := Words.picture(t[0], ICON) if t[0] != "" else Words.gap(ICON)
		p.modulate.a = t[3]
		r.add_child(p)
		r.add_child(Words.word(t[1], t[2]))
		_rows.add_child(r)


## Shows `text` instead: how the asking goes, or what to do.
func say(text: String) -> void:
	_clear()
	_rows.alignment = BoxContainer.ALIGNMENT_CENTER
	var l := Kit.note(text, _wide)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rows.add_child(l)


func _clear() -> void:
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
