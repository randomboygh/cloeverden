extends "res://src/client/ui/kit/window.gd"
## The window a tap on a stone statue opens (backlog 2ad item 7, the user's picks 2026-12-29 2Г 3А 4А): the statue as it will
## stand (StatueModel.picture) with the beast's name, its stone, and every beast it can be: those the player has met by their
## pictures, the rest dark with a question mark. Nothing changes in the world until «Вырезать» (Protocol.CARVE, Placed.carve),
## and it costs nothing. One who may not build there only looks. `game` is the Main node; it stands in Hud.sign_window, as a
## carved pole's window does.

const Protocol := preload("res://src/shared/net/protocol.gd")
const Items := preload("res://src/shared/content/items.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Statues := preload("res://src/shared/game/people/statues.gd")
const StatueModel := preload("res://src/client/view/models/statue_model.gd")
const KnowledgePictures := preload("res://src/client/ui/book/knowledge_pictures.gd")
const ChoiceRows := preload("res://src/client/ui/kit/choice_rows.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")

const WIDTH := Kit.WIDTH
## How many UI pixels a voxel of the statue's picture takes at most.
const LARGE := 4
## The largest statue's picture, in voxels: every one is drawn in the middle of as much.
const MOST := Vector2(48, 60)
const COLUMNS := 5
## A beast's button, its picture's side, the gap between two, and how many rows are seen at once: at most and at least.
const TILE := Vector2(60, 50)
const PICTURE := 40
const GAP := 2
const ROWS := Vector2(5.4, 2.4)
## How a beast not met yet looks: its outline alone.
const UNMET := Color(0.05, 0.05, 0.07, 0.75)

signal closed

var game
## What names the statue (Placed.key_of) and its item.
var cell: Vector3i
var item: String
## What is picked: the beast's id ("" for the block) and the stone.
var beast := ""
var stone: String = Statues.STONES[0]
var met := []
## The beasts in the order of their buttons.
var beasts := []
var rows := ChoiceRows.new(110.0, 100.0)
var _was := ""
var _picture: TextureRect
var _name: Label
var _grid: GridContainer
var _list: ScrollContainer
var _done: Button
## The buttons whose pictures are still to come: a few a frame, so the window opens without a stop.
var _to_draw := []


func _init(g, e: Dictionary) -> void:
	game = g
	cell = Placed.key_of(e)
	item = e.item


func may_carve() -> bool:
	return game.land == null or game.land.may_build_on(cell)


func _ready() -> void:
	_was = game.placed.by_key(cell).get("text", "")
	var is_cut := Statues.read(_was)
	beast = is_cut.beast
	stone = is_cut.stone
	var book = game.workshop.knowledge
	met = book.creature_ids()
	var wide := Kit.double_fits(get_parent().size if get_parent() is Control else Vector2(WIDTH, 800))
	build(Lang.t(Items.title(item)), 6, 0.0 if wide else WIDTH)
	var body := BoxContainer.new()
	body.vertical = not wide
	body.add_theme_constant_override("separation", Kit.COLUMN_GAP if wide else 6)
	box.add_child(body)
	var shown := Kit.column(4)
	shown.custom_minimum_size.x = WIDTH if not wide else 0.0
	shown.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	body.add_child(shown)
	_picture = TextureRect.new()
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	shown.add_child(_picture)
	_name = Kit.caption("")
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shown.add_child(_name)
	var side := Kit.column(6)
	side.custom_minimum_size.x = WIDTH
	side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	body.add_child(side)
	if may_carve():
		_add_beasts(side)
		rows.add(side, "[statue_stone]", Statues.STONES.map(func(s: String) -> String: return "[statue_%s]" % s),
			func() -> int: return Statues.STONES.find(stone), func(v: int) -> void: stone = Statues.STONES[v])
		rows.stepped.connect(func(_i: int) -> void: _show())
		_done = Kit.accent_button("[pole_done]", save, WIDTH)
		side.add_child(_done)
	else:
		side.add_child(Kit.note("[whoever_builds_on_this_land_carves]", WIDTH))
	_show()
	show_fitted()


## The beasts met first, by their names, then the others.
func _add_beasts(side: Control) -> void:
	beasts = Statues.beasts()
	var names := {}
	for id: String in beasts:
		names[id] = Lang.t(Statues.title(id))
	beasts.sort_custom(func(a: String, b: String) -> bool:
		var known := may_be(a)
		return known if known != may_be(b) else names[a].naturalnocasecmp_to(names[b]) < 0)
	if not beasts.any(may_be):
		side.add_child(Kit.note("[no_beast_met_yet]", WIDTH))
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", GAP)
	_grid.add_theme_constant_override("v_separation", GAP)
	for id: String in beasts:
		var b := TabRow.small_button("", pick.bind(id))
		b.custom_minimum_size = TILE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.tooltip_text = names[id] if may_be(id) else "[beast_not_met_yet]"
		_grid.add_child(b)
		_to_draw.append([b, id])
	_list = Kit.scroll(_grid, false)
	side.add_child(_list)


## Whether the statue can be beast `id`: the player has met it, or it is cut already.
func may_be(id: String) -> bool:
	return id in met or id == Statues.read(_was).beast


func pick(id: String) -> void:
	if may_be(id):
		beast = id
		_show()


func _process(_delta: float) -> void:
	for i in mini(2, _to_draw.size()):
		var next: Array = _to_draw.pop_front()
		_draw_tile(next[0], next[1])


func _draw_tile(b: Button, id: String) -> void:
	var picture := TextureRect.new()
	picture.texture = KnowledgePictures.creature_picture(id, PICTURE)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not may_be(id):
		picture.self_modulate = UNMET
		var ask := Kit.caption("?")
		ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ask.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(ask)
		ask.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## What the statue will have as it is picked here.
func text() -> String:
	return Statues.write(beast, stone)


func _show() -> void:
	rows.refresh()
	_name.text = Statues.title(beast) if beast != "" else "[statue_not_cut_yet]"
	var drawn := StatueModel.picture(Statues.item_for(item, text()), text())
	var room := Image.create(int(MOST.x), int(MOST.y), false, drawn.get_format())
	room.blit_rect(drawn, Rect2i(Vector2i.ZERO, drawn.get_size()), Vector2i((room.get_width() - drawn.get_width()) / 2, room.get_height() - drawn.get_height()))
	_picture.texture = ImageTexture.create_from_image(room)
	if _done != null:
		_done.disabled = beast == ""
		for i in beasts.size():
			TabRow.light(_grid.get_child(i), beasts[i] == beast)
	if is_inside_tree():
		fit()


## The statue as large, and as many rows of beasts, as the screen lets them. The picture's room stays the same whichever beast
## is picked, so the buttons do not move under the finger.
func layout(screen: Vector2) -> void:
	for k in range(LARGE, 0, -1):
		_picture.custom_minimum_size = MOST * k
		for n: float in [ROWS.x, 3.4, ROWS.y]:
			if _list != null:
				_list.custom_minimum_size.y = n * (TILE.y + GAP) - GAP
			if panel.get_combined_minimum_size().y <= screen.y - 2 * MARGIN:
				return


func save() -> void:
	if beast != "" and text() != _was:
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
