extends "res://src/client/ui/kit/window.gd"
## The window a tap on a mirror opens (the "Mirrors" bundle, user's picks 1А 2Б 4Б 5А): the character drawn big
## (FigureStage, turned by a drag or its arrows), dressed as it is but for its hat, and the rows of what a mirror
## changes (Looks.MIRROR): the hair style, the hair's colour, the face and what is worn on it. A row stepped shows
## on the figure at once; nothing is changed until «Готово» (Protocol.MIRROR_LOOKS). A new hair colour takes one
## dye of its own colour (Looks.hair_dye), spent then: the line under the rows says which and how many the bag
## holds, and «Готово» waits while there is none. «Отмена» or Escape closes it as it was. `game` is the Main node;
## it stands in Hud.sign_window.

const Items := preload("res://src/shared/content/items.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Looks := preload("res://src/shared/content/looks.gd")
const Figure := preload("res://src/client/view/figure.gd")
const FigureStage := preload("res://src/client/ui/character/figure_stage.gd")
const ChoiceRows := preload("res://src/client/ui/kit/choice_rows.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")

const WIDTH := Kit.WIDTH
## The width of the rows' names.
const NAME_WIDTH := 104.0

signal closed

var game
## The mirror's north-west cell and item.
var cell: Vector3i
var item: String
## The look the character has and the one picked here.
var was := {}
var looks := {}
var stage: FigureStage
var choices: ChoiceRows
var _rows: VBoxContainer
var _cost: Label
var _done: Button


func _init(g, e: Dictionary) -> void:
	game = g
	cell = e.cell
	item = e.item


func _ready() -> void:
	# On a landscape screen with room: the figure beside the rows; upright, over them.
	var screen: Vector2 = get_parent().size if get_parent() is Control else Vector2(WIDTH, 800)
	var wide := Kit.double_fits(screen)
	closes = false
	build(Lang.t(Items.title(item)), 6, 0.0 if wide else WIDTH)
	was = Looks.clean(game.character.looks)
	looks = was.duplicate()
	var body := BoxContainer.new()
	body.vertical = not wide
	body.add_theme_constant_override("separation", Kit.COLUMN_GAP if wide else 6)
	box.add_child(body)
	stage = FigureStage.new()
	stage.set_wide(wide)
	body.add_child(stage)
	var side := Kit.column(6)
	side.custom_minimum_size.x = WIDTH
	side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	body.add_child(side)
	_rows = Kit.column(4)
	side.add_child(_rows)
	choices = ChoiceRows.new(NAME_WIDTH, WIDTH - NAME_WIDTH - 2 * Kit.SQUARE - 12)
	_style_row("[hairstyle]", "hair")
	_colour_row("[hair_colour]", "hair_colour")
	_style_row("[face]", "face")
	_style_row("[on_face]", "on_face")
	choices.refresh()
	_cost = Kit.note("", WIDTH)
	side.add_child(_cost)
	var buttons := Kit.row(6)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_child(Kit.button("[cancel]", close, (WIDTH - 6) / 2.0))
	_done = Kit.accent_button("[mirror_apply]", _apply, (WIDTH - 6) / 2.0)
	buttons.add_child(_done)
	side.add_child(buttons)
	_show()
	show_fitted()


## The figure a step smaller while the window is taller than the screen.
func layout(screen: Vector2) -> void:
	while panel.get_combined_minimum_size().y > screen.y - 16.0 and stage.shrink():
		pass


## A row of the options of Looks field `field` (hair, face, on_face), by their names.
func _style_row(title: String, field: String) -> void:
	var ids := Looks.ids(field)
	var styles: Dictionary = Looks.data().get(field, {})
	var names := ids.map(func(id: String) -> String: return str(styles.get(id, "[look_none]")) if id != "" else "[look_none]")
	choices.add(_rows, title, names, func() -> int: return ids.find(looks[field]), _pick.bind(field, ids))


## The row of the hair's colours, by their names.
func _colour_row(title: String, field: String) -> void:
	var all: Array = Looks.data().get(field, [])
	var names := []
	for i in all.size():
		names.append(str(all[i].get("name", i + 1)) if all[i] is Dictionary else str(i + 1))
	choices.add(_rows, title, names, func() -> int: return looks[field], _pick.bind(field, []))


func _pick(i: int, field: String, ids: Array) -> void:
	looks[field] = ids[i] if not ids.is_empty() else i
	looks = Looks.at_mirror(was, looks)
	_show()


## The dye a new hair colour takes ("" when the colour stays), and how many of it the bag holds.
func _dye() -> String:
	if looks.hair_colour == was.hair_colour:
		return ""
	return Looks.hair_dye(looks.hair_colour)


func _show() -> void:
	var bag = game.character.inventory
	var gear: Dictionary = bag.gear.duplicate()
	# The hat off, so the hair shows.
	gear.erase("head")
	stage.preview.dress(Figure.dressed(gear, looks))
	stage.preview.paint(looks, gear, bag.gear_dye)
	var dye := _dye()
	if dye == "":
		_cost.text = "[mirror_hair_free]" if looks != was else "[mirror_pick]"
		_cost.add_theme_color_override("font_color", UiStyle.MUTED)
		_done.disabled = looks == was
		return
	var have: int = bag.count(dye) if Items.has(dye) else 0
	_cost.text = Lang.f("[mirror_hair_dye]", [Items.title(dye), have])
	_cost.add_theme_color_override("font_color", UiStyle.MUTED if have > 0 else UiStyle.DANGER)
	_done.disabled = have <= 0


func _apply() -> void:
	game.net.request(Protocol.MIRROR_LOOKS, [cell, looks])
	close()


## Nothing here is typed into: the keys stay the game's (Hud.typing).
func typing() -> bool:
	return false


func back() -> void:
	close()


func close() -> void:
	closed.emit()
	queue_free()
