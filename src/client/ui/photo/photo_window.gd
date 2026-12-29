extends "res://src/client/ui/kit/window.gd"
## The photo mode's window «Photo on a canvas» (backlog 2аг line 11, the user's picks 1А 2А 3А 4А of 2026-12-29): what the
## screen showed as the picture it will hang as (PhotoPreview: dragged to choose the part, pinched or wheeled nearer),
## how near (− | +: from a pixel of the world a point to the whole photo), the canvases that take one with how many clean
## ones the bag has, the frame's colour, what it takes, and «Make the picture»: the server puts it on a canvas of the bag
## (Protocol.PHOTO_PRINT, PhotoPrint). It stands in the photo mode's own screen (PhotoMode.open_print).

const Items := preload("res://src/shared/content/items.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Picture := preload("res://src/shared/game/people/picture.gd")
const PhotoPrint := preload("res://src/shared/game/people/photo_print.gd")
const PhotoPoints := preload("res://src/client/ui/photo/photo_points.gd")
const PhotoPreview := preload("res://src/client/ui/photo/photo_preview.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")

const WIDTH := Kit.WIDTH
const PREVIEW_MOST := 250.0
const PREVIEW_LEAST := 110.0
const ACROSS := 5
const FRAME_SIDE := 28.0
## How long the answer of the server is waited for, seconds.
const WAIT := 5.0

signal closed

var game
## The photo, a pixel a pixel of the world (PhotoPoints.native).
var photo: Image
## The canvases that take a photo, the largest first; the one chosen, its frame, the step of nearness, the part's middle.
var canvases: PackedStringArray = []
var item := ""
var frame := 0
var step := 0
var middle := Vector2(0.5, 0.5)
var preview := PhotoPreview.new()
var _steps: Array[float] = []
var _top: HBoxContainer
var _parts: BoxContainer
var _side: VBoxContainer
var _near: Label
var _nearer: Button
var _farther: Button
var _which: Label
var _tiles: Array[Button] = []
var _frame_row: HBoxContainer
var _swatches: Array[Button] = []
var _note: Label
var _make: Button
## The text sent, "" when none waits for the bag; how long it still waits.
var _sent := ""
var _wait := 0.0


func _init(g, p: Image) -> void:
	game = g
	photo = p


func _ready() -> void:
	for id: String in Items.IDS:
		if Picture.takes_photo(id):
			canvases.append(id)
	var by_size := Array(canvases)
	by_size.sort_custom(func(a: String, b: String) -> bool: return _area(a) > _area(b))
	canvases = PackedStringArray(by_size)
	build("", 4)
	_top = make_head(Lang.t("[photo_print_title]"), back)
	box.add_child(_top)
	_parts = BoxContainer.new()
	box.add_child(_parts)
	_parts.add_child(preview)
	_side = Kit.column(4)
	_side.custom_minimum_size.x = WIDTH
	_side.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_parts.add_child(_side)
	var row := Kit.row(4)
	_near = Kit.caption("")
	_near.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_near)
	_farther = Kit.icon_button("minus", "[photo_print_farther]", go_nearer.bind(-1), Kit.BUTTON_H)
	_nearer = Kit.icon_button("plus", "[photo_print_closer]", go_nearer.bind(1), Kit.BUTTON_H)
	row.add_child(_farther)
	row.add_child(_nearer)
	_side.add_child(row)
	var section := Kit.section("photo_canvas", "[photo_print_canvas]", "[photo_print_canvas]")
	_which = section.get_child(2)
	_side.add_child(section)
	var grid := GridContainer.new()
	grid.columns = ACROSS
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	_side.add_child(grid)
	for id in canvases:
		var b := Kit.icon_button(ItemIcons.of_item(id), Items.title(id), choose.bind(id), Kit.SQUARE)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# The canvases tell apart by their pictures alone: drawn twice as large.
		b.expand_icon = true
		grid.add_child(b)
		_tiles.append(b)
	_frame_row = Kit.row(2)
	_side.add_child(_frame_row)
	_note = Kit.note("")
	Kit.text_room(_note)
	_side.add_child(_note)
	_make = Kit.accent_button("[photo_print_make]", make)
	_side.add_child(_make)
	preview.moved.connect(_moved)
	preview.nearer.connect(go_nearer)
	var inv = game.character.inventory
	inv.changed.connect(_bag_changed)
	choose(_first(inv))
	show_fitted()


## The preview over the rest upright, beside it where the screen is wide enough.
func layout(screen: Vector2) -> void:
	_note.custom_minimum_size.y = 2 * _note.get_line_height() + _note.get_theme_constant("line_spacing")
	var across := screen.x - 2 * MARGIN - UiStyle.PAD.x - UiStyle.PAD.z
	var down := screen.y - 2 * MARGIN - UiStyle.PAD.y - UiStyle.PAD.w - _top.get_combined_minimum_size().y - 4
	var wide := screen.x > screen.y and across >= WIDTH * 1.6 + Kit.COLUMN_GAP
	_parts.vertical = not wide
	_parts.add_theme_constant_override("separation", Kit.COLUMN_GAP if wide else 4)
	var rest := _side.get_combined_minimum_size().y
	preview.custom_minimum_size = Vector2(minf(across - WIDTH - Kit.COLUMN_GAP, WIDTH * 1.3), minf(down, maxf(rest, PREVIEW_MOST))) if wide \
		else Vector2(WIDTH, clampf(down - rest - 4, PREVIEW_LEAST, PREVIEW_MOST))


static func _area(id: String) -> int:
	var s := Picture.size_of(id)
	# (One lying before one upright of as many points.)
	return s.x * s.y * 2 + int(s.x > s.y)


## The largest canvas bag `inv` has a clean one of, else the largest of all.
func _first(inv) -> String:
	for id in canvases:
		if PhotoPrint.slot_of(inv, id) >= 0:
			return id
	return canvases[0]


## Canvas `id`: about as near as the one before, the same frame where it has it.
func choose(id: String) -> void:
	var was: float = _steps[step] if not _steps.is_empty() else INF
	item = id
	_steps = PhotoPoints.steps(photo, Picture.size_of(id))
	step = _steps.size() - 1
	for i in _steps.size():
		if absf(_steps[i] - was) < absf(_steps[step] - was):
			step = i
	_fill_frames()
	set_frame(mini(frame, _swatches.size() - 1))
	_renew()


## A step nearer (`by` 1) or farther (-1).
func go_nearer(by: int) -> void:
	step = clampi(step - by, 0, _steps.size() - 1)
	_renew()


func _moved(by: Vector2) -> void:
	middle -= by * _steps[step] / Vector2(photo.get_size())
	_renew()


func _points() -> Image:
	return PhotoPoints.cut(photo, Picture.size_of(item), _steps[step], middle)


func _renew() -> void:
	middle = PhotoPoints.inside(photo, Picture.size_of(item), _steps[step], middle)
	preview.show_points(_points())
	var s := _steps[step]
	var how := Lang.t("[photo_print_whole]") if step == _steps.size() - 1 else Lang.t("[photo_print_full]") if s <= 1.0 \
		else Lang.f("[photo_print_times]", [int(s)])
	_near.text = Lang.f("[photo_pick]", [Lang.t("[photo_print_near]"), how])
	_nearer.disabled = step == 0
	_farther.disabled = step == _steps.size() - 1
	_bag_changed()


func _fill_frames() -> void:
	Kit.clear(_frame_row)
	_swatches.clear()
	var caption := Kit.caption("[paint_frame]")
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_frame_row.add_child(caption)
	var colours := Picture.frames_of(item)
	for i in colours.size():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(FRAME_SIDE, FRAME_SIDE)
		b.tooltip_text = Lang.t("[paint_frame]")
		b.pressed.connect(set_frame.bind(i))
		_frame_row.add_child(b)
		_swatches.append(b)


func set_frame(i: int) -> void:
	frame = i
	var colours := Picture.frames_of(item)
	for k in _swatches.size():
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			var s := StyleBoxFlat.new()
			s.bg_color = colours[k]
			s.border_color = UiStyle.ACCENT if k == i else UiStyle.DARK_INK
			s.set_border_width_all(3 if k == i else 1)
			_swatches[k].add_theme_stylebox_override(state, s)
	preview.frame = colours[i]
	preview.queue_redraw()


## What the bag has: the canvases it lacks dim, the cost or what is lacking told.
func _bag_changed() -> void:
	var inv = game.character.inventory
	if _sent != "":
		for s in inv.slots:
			if s != null and s[0] == item and Inventory.text_of(s) == _sent:
				_sent = ""
				UiStyle.succeed(_make, true)
				_note.text = Lang.t("[photo_print_done]")
				_light()
				return
		return
	_light()
	UiStyle.accent(_make)
	var n := PhotoPrint.clean_of(game.character.inventory, item)
	var lacking := PhotoPrint.lacks(inv, item)
	_make.disabled = n == 0 or not lacking.is_empty()
	if n == 0:
		_note.text = Lang.f("[photo_print_no_canvas]", [Lang.t(Items.title(item))])
	elif not lacking.is_empty():
		_note.text = Lang.f("[photo_print_lacks]", [_names(lacking)])
	else:
		_note.text = Lang.f("[photo_print_costs]", [_names(PackedStringArray(Items.get_item(item).photo_needs.keys()))])


func _light() -> void:
	for i in _tiles.size():
		TabRow.light(_tiles[i], canvases[i] == item)
		_tiles[i].self_modulate.a = 1.0
		_tiles[i].add_theme_color_override("icon_normal_color", Color(1, 1, 1, 1.0 if PhotoPrint.clean_of(game.character.inventory, canvases[i]) > 0 else 0.4))
	var size_now := Picture.size_of(item)
	_which.text = Lang.f("[photo_print_which]", [Lang.t(Items.title(item)), size_now.x, size_now.y, PhotoPrint.clean_of(game.character.inventory, item)])


static func _names(ids: PackedStringArray) -> String:
	var out: PackedStringArray = []
	for id in ids:
		out.append(Lang.t(Items.title(id)))
	return ", ".join(out)


## «Make the picture»: the points in their own colours sent for a clean canvas of the bag.
func make() -> void:
	if _sent != "":
		return
	var slot := PhotoPrint.slot_of(game.character.inventory, item)
	if slot < 0:
		_bag_changed()
		return
	_sent = Picture.clean(item, PhotoPoints.text_of(_points(), frame))
	_wait = WAIT
	game.net.request(Protocol.PHOTO_PRINT, [slot, _sent])


func _process(delta: float) -> void:
	if _sent == "":
		return
	_wait -= delta
	if _wait <= 0.0:
		_sent = ""
		_bag_changed()
		_note.text = Lang.t("[photo_print_failed]")


func typing() -> bool:
	return false


func back() -> void:
	var inv = game.character.inventory
	inv.changed.disconnect(_bag_changed)
	closed.emit()
	queue_free()
