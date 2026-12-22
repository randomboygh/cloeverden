extends RefCounted
## A server's row in «Присоединиться», of the home network or a recent one, in two lines: its name with the players in
## it, its address at the right end; under them how players fight there (ServerWords.line) and a lock when it asks a
## password. A server that told nothing of its fights (a version of before) has its address in the second line.
## `tell` puts what it told into the row as it stands, so an answer that comes while a finger is on it takes no tap.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Words := preload("res://src/client/ui/server_words.gd")

const ROW_H := 40
## The room beside the words inside the button's frame.
const PAD := 8
## The least of an address left beside a long name, and the room between them.
const ADDRESS_LEAST := 80
const APART := 8
## The room of the lock at the second line's end.
const LOCK := 24

var button: Button
var _title := ""
var _where := ""
var _wide := 0.0
var _lines: VBoxContainer


## A row `wide` across for the server named `title` at `where`; a tap does `action`.
func _init(title: String, where: String, wide: float, action: Callable) -> void:
	_title = title
	_where = where
	_wide = wide - 2 * PAD
	button = Kit.button("", action, wide, ROW_H)
	_lines = Kit.column(4)
	_lines.alignment = BoxContainer.ALIGNMENT_CENTER
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lines.offset_left = PAD
	_lines.offset_right = -PAD
	_lines.offset_top = 4
	_lines.offset_bottom = -6
	button.add_child(_lines)
	tell({})


## Shows what the server told of itself, `facts` (ServerFacts.read; {} nothing yet, {pvp, newcomer} what was kept of
## it), or that it does not answer (`silent`).
func tell(facts: Dictionary, silent := false) -> void:
	for c in _lines.get_children():
		_lines.remove_child(c)
		c.queue_free()
	var first := Words.row(0)
	var name := Words.own_word(_title)
	var place := Words.own_word(_where, UiStyle.MUTED)
	place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	first.add_child(name)
	# The players keep their place behind a name too long, which is cut before them.
	var room := _wide
	if facts.has("most"):
		var many := " · %d/%d" % [facts.online, facts.most]
		first.add_child(Words.word(many))
		room -= UiStyle.text_width(many)
	_lines.add_child(first)
	var locked: bool = facts.get("password", false)
	var under: HBoxContainer
	if silent or facts.get("pvp", "") != "":
		# The name as wide as it is, the address in what is left of its line, by the right end.
		room -= APART + ADDRESS_LEAST
		first.add_child(Words.gap(APART))
		place.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		place.modulate.a = 0.75
		first.add_child(place)
		if silent:
			under = Words.row(4)
			under.add_child(Words.word("[does_not_answer]", UiStyle.MUTED))
		else:
			under = Words.line(facts.pvp, facts.newcomer, _wide - (LOCK if locked else 0))
	else:
		under = Words.row(4)
		under.add_child(place)
	name.custom_minimum_size.x = minf(UiStyle.text_width(_title), room)
	if locked:
		under.add_child(Words.gap())
		under.add_child(Words.picture("lock"))
	_lines.add_child(under)
