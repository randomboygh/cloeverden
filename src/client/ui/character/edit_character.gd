extends "res://src/client/ui/kit/window.gd"
## «Изменить персонажа» («Изменить…» of «Персонаж», CharactersWindow): the name and the looks of a character of this device
## (CharacterPage over a draft of them), kept by «Готово». It looks so from now on in every world and on every server, where it
## comes in again (Character.take_looks).

const CharacterPage := preload("res://src/client/ui/character/character_page.gd")
const PlayerCode := preload("res://src/client/net/player_code.gd")
const Looks := preload("res://src/shared/content/looks.gd")
const ROW_H := 36

## It was left; `kept`: with the character changed.
signal closed(kept: bool)

var _who := {}
var _draft := {}
var page: CharacterPage
var _keep: Button


## `who`: a character of OwnCharacters.all.
func _init(who: Dictionary) -> void:
	_who = who
	_draft = {"name": who.name, "made": false, "looks": who.looks.duplicate()}


func _ready() -> void:
	build("[change_the_character]", 8)
	page = CharacterPage.new(Kit.ROW, true, true, _draft)
	box.add_child(page)
	_keep = Kit.accent_button("[keep_the_changes]", keep, 0, ROW_H)
	box.add_child(_keep)
	page.name_field.text_changed.connect(func(t: String) -> void: _keep.disabled = t.strip_edges() == "")
	show_fitted()


func back() -> void:
	closed.emit(false)


func keep() -> void:
	if _keep.disabled:
		return
	var looks := page.looks
	# Changed looks go to the character's worlds, those left as they were leave there what the life made of them.
	if looks != Looks.clean(_who.looks):
		looks = looks.merged({"at": int(Time.get_unix_time_from_system())})
	else:
		looks = _who.looks
	PlayerCode.edit(_who.at, str(_draft.name), looks)
	closed.emit(true)


func layout(screen: Vector2) -> void:
	stand_page(page, screen, panel)


## Lays character page `p` out for a screen `screen` large: upright the figure over its rows, on a wide screen beside them, no
## taller than what the rest of the window in `frame` leaves.
static func stand_page(p: CharacterPage, screen: Vector2, frame: Control) -> void:
	var upright := UiStyle.portrait(screen)
	p.vertical = upright
	p.set_wide(not upright)
	p.board.see_rows()
	p.fit_in(screen.y - 2 * MARGIN - (frame.get_combined_minimum_size().y - p.get_combined_minimum_size().y))


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and page.key(event):
		get_viewport().set_input_as_handled()
		return
	super(event)
