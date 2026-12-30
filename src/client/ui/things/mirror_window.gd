extends "res://src/client/ui/kit/window.gd"
## The window a tap on a mirror opens (the "Mirrors" bundle, user's picks 1А 2Б 4Б 5А): the character drawn big
## (FigureStage, turned by a drag or its arrows), dressed as it is but for its hat, and the tabs of what a mirror
## changes (Looks.MIRROR): the hair style, the hair's colour, the brows, the beard, the face and what is worn on it
## (LooksBoard). A pick shows on the figure at once; nothing is changed until «Готово» (Protocol.MIRROR_LOOKS). A new hair colour takes one
## dye of its own colour (Looks.hair_dye), spent then: the line under the rows says which and how many the bag
## holds, and «Готово» waits while there is none. «Отмена» or Escape closes it as it was. `game` is the Main node;
## it stands in Hud.sign_window.

const Items := preload("res://src/shared/content/items.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Looks := preload("res://src/shared/content/looks.gd")
const Figure := preload("res://src/client/view/figures/figure.gd")
const FigureStage := preload("res://src/client/ui/character/figure_stage.gd")
const LooksBoard := preload("res://src/client/ui/character/looks_board.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")

const WIDTH := Kit.WIDTH

signal closed

var game
## What names the mirror (Placed.key_at) and its item.
var cell: Vector3i
var item: String
## The look the character has and the one picked here.
var was := {}
var looks := {}
var stage: FigureStage
var board: LooksBoard
var _cost: Label
var _done: Button


func _init(g, e: Dictionary) -> void:
	game = g
	cell = Placed.key_of(e)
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
	board = LooksBoard.new(Looks.MIRROR)
	board.picked.connect(_pick)
	side.add_child(board)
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


## On a short screen fewer rows of the pictures are seen at once, and only then the figure is a step smaller.
func layout(screen: Vector2) -> void:
	for rows: float in [2.2, 1.6, 1.2]:
		board.see_rows(rows)
		if panel.get_combined_minimum_size().y <= screen.y - 16.0:
			return
	while panel.get_combined_minimum_size().y > screen.y - 16.0 and stage.shrink():
		pass


func _pick(field: String, option: Variant) -> void:
	looks = Looks.at_mirror(was, looks.merged({field: option}, true))
	_show()


## The dye a new hair colour takes ("" when the colour stays), and how many of it the bag holds.
func _dye() -> String:
	if looks.hair_colour == was.hair_colour:
		return ""
	return Looks.hair_dye(looks.hair_colour)


func _show() -> void:
	var bag = game.character.inventory
	var gear: Dictionary = bag.gear_shown().duplicate()
	# The hat off, so the hair shows.
	gear.erase("head")
	stage.preview.dress(Figure.dressed(gear, looks))
	stage.preview.paint(looks, gear, bag.gear_dye)
	board.show_looks(looks)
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
