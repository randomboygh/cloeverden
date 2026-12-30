extends "res://src/client/ui/kit/window.gd"
## Naming an outfit (Outfits, decision 437): a line to type its name in, twelve pictures to pick from, and the button that
## asks the server to remember it (Protocol.OUTFIT_SAVE). A new one (`at` past the last) takes what is worn now; of one there
## is only the name and the picture change. With nothing typed it is called by its picture (OutfitList.NAMES, the
## field's hint), which every language says in its own words.

const Outfits := preload("res://src/shared/game/player/outfits.gd")
const OutfitList := preload("res://src/client/ui/bag/outfit_list.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")

const WIDTH := 250
const COLUMNS := 6

signal closed
## The server remembered outfit `at`.
signal saved(at: int)

var game
var at := 0
var pic := ""
var field: LineEdit
var pictures: Array[Button] = []


func _init(g, i: int) -> void:
	game = g
	at = i


func _ready() -> void:
	var had: Array = game.character.outfits
	var is_new := at >= had.size()
	build("[new_outfit]" if is_new else "[outfit]", 6, WIDTH)
	field = Kit.field("", 0.0, Outfits.NAME_LONG)
	field.text = "" if is_new else had[at].name
	field.text_submitted.connect(func(_t: String) -> void: save())
	box.add_child(field)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	for p: String in Outfits.PICTURES:
		var b := TabRow.icon_button(UiStyle.icon(p), OutfitList.NAMES[p], _pick.bind(p))
		b.custom_minimum_size = Vector2(Kit.BUTTON_H, Kit.BUTTON_H)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pictures.append(b)
		grid.add_child(b)
	box.add_child(grid)
	box.add_child(Kit.accent_button("[save]", save))
	_pick(_free_picture(had) if is_new else str(had[at].pic))
	show_fitted()
	if not game.controls.touch:
		field.grab_focus()
		field.select_all()


## The first picture no outfit of `had` has.
static func _free_picture(had: Array) -> String:
	for p: String in Outfits.PICTURES:
		if not had.any(func(o: Dictionary) -> bool: return o.pic == p):
			return p
	return Outfits.PICTURES[0]


func _pick(p: String) -> void:
	pic = p
	for i in pictures.size():
		TabRow.light(pictures[i], Outfits.PICTURES[i] == p)
		TabRow.dark_icon(pictures[i], Outfits.PICTURES[i] == p)
	field.placeholder_text = OutfitList.NAMES[p]


## True while the field has the keys.
func typing() -> bool:
	return field != null and field.has_focus()


func save() -> void:
	var i := at
	game.net.request(Protocol.OUTFIT_SAVE, [i, field.text.strip_edges(), pic, i >= game.character.outfit_count()]).then(
		func(done: Variant) -> void:
			if done is bool and done:
				saved.emit(i))
	close()


func close() -> void:
	if is_queued_for_deletion():
		return
	# The field lets the keys go first, so the phone's keyboard closes with the window.
	field.release_focus()
	closed.emit()
	queue_free()


func back() -> void:
	close()


## Escape closes it even while the field has the keys.
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()
