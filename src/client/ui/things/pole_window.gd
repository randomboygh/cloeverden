extends "res://src/client/ui/kit/window.gd"
## The window a tap on a carved pole opens (backlog 2ad item 5, the user's picks 2026-12-29 2А 3Б): the pole as it will
## stand (PoleModel.picture), how many beasts are on it, the beast of each tier from the top one down, painted or bare
## wood. Nothing changes in the world until «Готово» (Protocol.CARVE, Placed.carve), and it costs nothing. The tier of a
## beast taken off keeps its pick while the window is open. One who may not build there only looks. `game` is the Main node;
## it stands in Hud.sign_window, as a sign's window does.

const Items := preload("res://src/shared/content/items.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Carvings := preload("res://src/shared/game/people/carvings.gd")
const PoleModel := preload("res://src/client/view/models/pole_model.gd")
const ChoiceRows := preload("res://src/client/ui/kit/choice_rows.gd")

const WIDTH := Kit.WIDTH
## How many UI pixels a voxel of the pole's picture takes, and on a low screen.
const LARGE := 4
const SMALL := 2

signal closed

var game
## What names the pole (Placed.key_of) and its item.
var cell: Vector3i
var item: String
## The beasts picked for every tier there may be, from the lowest up, how many of them stand, and whether painted.
var tiers: Array[String] = []
var count := 1
var painted := true
var rows := ChoiceRows.new(110.0, 100.0)
var _was := ""
var _picture: TextureRect


func _init(g, e: Dictionary) -> void:
	game = g
	cell = Placed.key_of(e)
	item = e.item


func may_carve() -> bool:
	return game.land == null or game.land.may_build_on(cell)


func _ready() -> void:
	_was = game.placed.by_key(cell).get("text", "")
	var is_cut := Carvings.read(item, _was)
	tiers.assign(is_cut.beasts)
	count = tiers.size()
	painted = is_cut.painted
	var known := Carvings.beasts(item)
	var most := int(Items.get_item(item).get("carvings", {}).get("most", 3))
	for i in range(count, most):
		tiers.append(known[i % known.size()])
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
	if may_carve():
		var names := known.map(func(b: String) -> String: return Lang.t(Carvings.title(item, b)))
		rows.add(side, "[pole_beasts]", range(1, most + 1).map(func(n: int) -> String: return str(n)),
			func() -> int: return count - 1, func(v: int) -> void: count = v + 1, {"stop": true})
		for i in range(most - 1, -1, -1):
			rows.add(side, Lang.f("[pole_tier_n]", [i + 1]), names, func() -> int: return known.find(tiers[i]),
				func(v: int) -> void: tiers[i] = known[v], {"works": func() -> bool: return i < count, "as_is": true})
		rows.add(side, "[pole_paint]", ["[off]", "[on]"], func() -> int: return int(painted), func(v: int) -> void: painted = v == 1)
		rows.stepped.connect(func(_i: int) -> void: _show())
		side.add_child(Kit.accent_button("[pole_done]", save, WIDTH))
	else:
		side.add_child(Kit.note("[whoever_builds_on_this_land_carves]", WIDTH))
	_show()
	show_fitted()


## What the pole will have as it is picked here.
func text() -> String:
	return Carvings.write(tiers.slice(0, count), painted)


func _show() -> void:
	rows.refresh()
	_picture.texture = ImageTexture.create_from_image(PoleModel.picture(item, text()))


## The pole as large as the screen lets it.
func layout(screen: Vector2) -> void:
	for k in range(LARGE, SMALL - 1, -1):
		_picture.custom_minimum_size = Vector2(_picture.texture.get_size()) * k
		if panel.get_combined_minimum_size().y <= screen.y - 2 * MARGIN:
			return


func save() -> void:
	if text() != _was:
		game.net.request(Protocol.CARVE, [cell, text()])
	close()


## Nothing here is typed into: the keys stay the game's (Hud.typing).
func typing() -> bool:
	return false


func back() -> void:
	close()


func close() -> void:
	closed.emit()
	queue_free()
