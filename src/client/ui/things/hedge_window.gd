extends "res://src/client/ui/kit/window.gd"
## The window a tap with shears on a living hedge opens (backlog 2ад item 13, the user's pick 2026-12-30 3А): the hedge as it will be
## trimmed (HedgeModel.picture), its form, its height, and whether the whole hedge is trimmed or this bush alone. Nothing
## changes in the world until «Подстричь» (Protocol.HEDGE_TRIM, Hedges.trim). One who may not build there only looks. `game`
## is the Main node; it stands in Hud.sign_window, as a sign's window does.

const Items := preload("res://src/shared/content/items.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Hedges := preload("res://src/shared/game/placed/hedges.gd")
const HedgeModel := preload("res://src/client/view/models/hedge_model.gd")
const ChoiceRows := preload("res://src/client/ui/kit/choice_rows.gd")

const WIDTH := Kit.WIDTH
## How many UI pixels a pixel of the picture takes, and on a low screen.
const LARGE := 4
const SMALL := 2
const HIGH := ["[hedge_low]", "[hedge_fence]", "[hedge_high]"]
const FORMS := ["[hedge_flat]", "[hedge_round]", "[hedge_wave]", "[hedge_teeth]", "[hedge_balls]", "[hedge_cones]"]

signal closed

var game
## What names the hedge (Placed.key_of) and its item.
var cell: Vector3i
var item: String
var form := 0
var high := 0
var whole := true
var rows := ChoiceRows.new(96.0, 114.0)
var _picture: TextureRect


func _init(g, e: Dictionary) -> void:
	game = g
	cell = Placed.key_of(e)
	item = e.item
	var is_cut := Hedges.read(e)
	form = Hedges.FORMS.find(is_cut.form)
	high = is_cut.high


func may_trim() -> bool:
	return game.land == null or game.land.may_build_on(cell)


func _ready() -> void:
	var wide := Kit.double_fits(get_parent().size if get_parent() is Control else Vector2(WIDTH, 800))
	build(Lang.t(Items.title(item)), 6, 0.0 if wide else WIDTH)
	var body := BoxContainer.new()
	body.vertical = not wide
	body.add_theme_constant_override("separation", Kit.COLUMN_GAP if wide else 6)
	box.add_child(body)
	_picture = TextureRect.new()
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(_picture)
	var side := Kit.column(6)
	side.custom_minimum_size.x = WIDTH
	side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	body.add_child(side)
	if may_trim():
		rows.add(side, "[hedge_form]", FORMS, func() -> int: return form, func(v: int) -> void: form = v)
		rows.add(side, "[hedge_height]", HIGH, func() -> int: return high, func(v: int) -> void: high = v, {"stop": true})
		rows.add(side, "[hedge_what]", ["[hedge_whole]", "[hedge_one]"], func() -> int: return 0 if whole else 1, func(v: int) -> void: whole = v == 0)
		rows.stepped.connect(_stepped)
		side.add_child(Kit.accent_button("[hedge_done]", save, WIDTH))
	else:
		side.add_child(Kit.note("[whoever_builds_on_this_land_trims]", WIDTH))
	_show()
	show_fitted()


func _stepped(_row: int) -> void:
	_show()


func _show() -> void:
	rows.refresh()
	_picture.texture = ImageTexture.create_from_image(HedgeModel.picture(item, Hedges.FORMS[form], high))


## The hedge as large as the screen lets it.
func layout(screen: Vector2) -> void:
	for k in range(LARGE, SMALL - 1, -1):
		_picture.custom_minimum_size = Vector2(_picture.texture.get_size()) * k
		if panel.get_combined_minimum_size().y <= screen.y - 2 * MARGIN:
			return


func save() -> void:
	game.net.request(Protocol.HEDGE_TRIM, [cell, Hedges.FORMS[form], high, whole])
	close()


## Nothing here is typed into: the keys stay the game's (Hud.typing).
func typing() -> bool:
	return false


func back() -> void:
	close()


func close() -> void:
	closed.emit()
	queue_free()
