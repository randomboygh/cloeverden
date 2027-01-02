extends BoxContainer
## A character's name and looks: «Персонаж» (CharactersWindow, EditCharacter) and the tab of «Создать сервер» (HostScreen)
## and «Присоединиться» (JoinScreen), first of their tabs: the figure drawn big (FigureStage, as on the inventory's
## «Персонаж»: turned by a drag, a tap or its arrows, `set_wide` on a wide screen) beside
## its rows in landscape (`vertical` false) or over them upright, the rows `rows_width`
## wide (inset as the settings' rows unless the window's page is); with `fills` the pictures of the looks take the
## height the window gives and they alone scroll. The rows: the name the
## character goes by (ServerList's player name, one made up at first, MadeName, kept as it is typed; on a server the
## others see it), then the looks (Looks: the body's build, the hair style and
## colour, the skin, the brows, the eyes, the mouth, the beard, the face and what is worn on it), a tab with pictures for
## each (LooksBoard); a pick shows on the figure at once and is kept on the device as the
## name is (ServerList.player_looks); «Случайно» beside the name picks them all at random. A new character takes them; one met again in its
## world keeps its own.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const FigurePreview := preload("res://src/client/ui/character/figure_preview.gd")
const MadeName := preload("res://src/client/ui/character/made_name.gd")
const FigureStage := preload("res://src/client/ui/character/figure_stage.gd")
const ServerList := preload("res://src/client/net/server_list.gd")
const LooksBoard := preload("res://src/client/ui/character/looks_board.gd")
const Looks := preload("res://src/shared/content/looks.gd")
const Figure := preload("res://src/client/view/figures/figure.gd")
const SavedCharacter := preload("res://src/client/ui/character/saved_character.gd")

## How many rows of the looks' pictures are seen at once at least, on a shorter screen fewer (fit_in).
const ROWS := [2.2, 1.6, 1.2]

## A look was picked (Looks).
signal looks_changed(looks: Dictionary)

var stage: FigureStage
var preview: FigurePreview
## The column of rows; a window adds its own under the name.
var rows: VBoxContainer
## What the rows stand in beside the figure: themselves, or the box that keeps them off the window's sides (`inset`).
var room: Control
var name_field: LineEdit
## The row of the name and «Случайно».
var name_row: HBoxContainer
## Whether the player had no name before this page, and the list of names (MadeName) the one made up is of.
var name_is_new := false
var _names := ""
## The name and looks of a character that is not on this device yet, or is changed only once the player says so («Персонаж»,
## CharactersWindow): {"name", "made" (its name was made up), "looks"}; null: those of the one who plays, kept as they are picked.
var draft: Variant = null
## The looks picked (Looks.clean) and what picks them.
var looks := {}
var board: LooksBoard
## «Случайно»; what is in their place what is said of a character met again (show_saved; null for a new one).
var _any: Button
var _saved: VBoxContainer = null


func _init(rows_width: float, inset := true, fills := false, of_draft: Variant = null) -> void:
	draft = of_draft
	add_theme_constant_override("separation", 10)
	stage = FigureStage.new()
	add_child(stage)
	preview = stage.preview
	rows = Kit.column(4)
	rows.custom_minimum_size.x = rows_width
	rows.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	room = UiStyle.inset(rows) if inset else rows
	add_child(room)
	rows.add_child(Kit.caption("[name]"))
	name_field = Kit.field("[how_others_will_see_you]", 0.0, 0, Kit.FIELD_H)
	name_field.max_length = ServerList.NAME_MAX
	name_field.text = _name()
	name_field.text_changed.connect(func(t: String) -> void:
		name_field.remove_meta(Kit.TextField.OFFERED)
		_keep_name(t.strip_edges(), false))
	name_field.set_meta(Kit.TextField.OFFERED, _is_made())
	# One made up comes back when nothing was typed in its place.
	name_field.focus_exited.connect(func() -> void:
		if name_field.text == "" and _is_made():
			name_field.text = _name())
	name_field.text_submitted.connect(func(_t: String) -> void: name_field.release_focus())
	name_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row = Kit.row(6)
	name_row.add_child(name_field)
	rows.add_child(name_row)
	looks = Looks.clean(ServerList.player_looks() if draft == null else draft.looks)
	_any = Kit.button("[random_looks]", _roll, 0.0, Kit.FIELD_H)
	_any.icon = UiStyle.icon("dice")
	name_row.add_child(_any)
	_names = MadeName.list_for(looks)
	board = LooksBoard.new()
	board.picked.connect(_pick)
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rows.add_child(Kit.gap(2))
	rows.add_child(board)
	if fills:
		rows.size_flags_vertical = Control.SIZE_EXPAND_FILL
		room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if not ServerList.has_name() if draft == null else draft.name == "":
		name_is_new = true
		_make_name()
	_show_looks()


func _name() -> String:
	return ServerList.player_name() if draft == null else draft.name


func _is_made() -> bool:
	return ServerList.name_is_made() if draft == null else draft.get("made", false)


func _keep_name(name: String, made: bool) -> void:
	if draft == null:
		ServerList.set_player_name(name, made)
	else:
		draft.merge({"name": name, "made": made}, true)


## Another character plays on this device now (CodeWindow): their name and looks.
func another() -> void:
	name_field.text = ServerList.player_name()
	name_field.set_meta(Kit.TextField.OFFERED, ServerList.name_is_made())
	looks = Looks.clean(ServerList.player_looks())
	_names = MadeName.list_for(looks)
	if not ServerList.has_name():
		_make_name()
	_show_looks()


## A name made up in place of the one the player has not typed.
func _make_name() -> void:
	_names = MadeName.list_for(looks)
	name_field.text = MadeName.pick(_names, name_field.text)
	_keep_name(name_field.text, true)
	name_field.set_meta(Kit.TextField.OFFERED, true)


## `field` of the looks picked anew: `option`, an id or a place among the colours.
func _pick(field: String, option: Variant) -> void:
	_take(looks.merged({field: option}, true))


## The button «Случайно»: every field at random.
func _roll() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var was := name_field.text
	_take(Looks.random(rng))
	if _is_made() and name_field.text == was:
		_make_name()


## Looks `next` are the ones picked: kept and shown.
func _take(next: Dictionary) -> void:
	looks = Looks.clean(next)
	if draft == null:
		ServerList.set_player_looks(looks)
	else:
		draft.looks = looks
	# A name made up goes with the look, till the player types one.
	if _is_made() and MadeName.list_for(looks) != _names:
		_make_name()
	_show_looks()
	looks_changed.emit(looks)


## The figure drawn for a wide screen (`wide`: a phone on its side, a PC) or an upright
## one, as big as the inventory draws it there.
func set_wide(wide: bool) -> void:
	stage.set_wide(wide)


## Makes the page no taller than `tall` where it can (`fills`; after `set_wide`): fewer rows of the looks' pictures are seen
## at once, the figure as large as ever (the owner's word, 2026-12-28). The pictures are all that scrolls.
func fit_in(tall: float) -> void:
	for least: float in ROWS:
		board.see_rows(least)
		if get_combined_minimum_size().y <= tall:
			return


## Shows the character of `record` its world keeps, `facts` of it (SavedCharacter.facts) and `about` under them, in
## place of the looks picked for a new one; {}: the looks again. The name stays the player's own.
func show_saved(record: Dictionary, facts := [], about := "") -> void:
	if _saved != null:
		rows.remove_child(_saved)
		_saved.queue_free()
		_saved = null
	board.visible = record.is_empty()
	_any.visible = board.visible
	if record.is_empty():
		_show_looks()
		return
	SavedCharacter.dress(preview, record)
	_saved = Kit.column(8)
	_saved.add_child(Kit.gap(0))
	if not facts.is_empty():
		_saved.add_child(SavedCharacter.rows(facts))
	_saved.add_child(Kit.note(about, rows.custom_minimum_size.x))
	rows.add_child(_saved)


## The figure in the looks picked.
func _show_looks() -> void:
	preview.dress(Figure.dressed({}, looks))
	preview.paint(looks)
	board.show_looks(looks)


## The keys pick the looks (LooksBoard.key); of a character met again left and right turn the figure. Whether `event`
## was taken.
func key(event: InputEvent) -> bool:
	if not (event is InputEventKey and event.pressed) or name_field.has_focus():
		return false
	if _saved == null:
		return board.key(event)
	if event.physical_keycode in [KEY_LEFT, KEY_RIGHT]:
		preview.turn(1 if event.physical_keycode == KEY_RIGHT else -1)
		return true
	return false
