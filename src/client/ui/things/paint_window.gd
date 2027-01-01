extends "res://src/client/ui/kit/window.gd"
## The window a tap on a canvas hung on a wall opens (backlog 2в item 10, decision 210): its
## picture as a grid to paint on (PictureGrid) under a head with the canvas's name and the cross
## in the corner. Under the grid the tools (paint, wipe, fill, take a colour, line, rectangle,
## oval), a row of the brush's width, filled shapes, undo | redo and clearing (a second tap),
## the palette (the three shades of every dye of the game, a column a dye; a dye neither in the
## bag nor on the picture already is dim and is not taken, user's pick 4А: a tap tells what it
## is), the frame's colours, a line telling what the picture will cost (a portion of each dye it
## paints with anew, Placed.paint) or for a while what happened, copy | paste of a picture as
## text (Clipboard), the pictures of this size kept on the device (`open_works`, WorksWindow: one to take
## onto the grid, this one to keep) and «Сохранить»: sent
## through the server (Protocol.PAINT), green once the canvas holds it, amber at the next
## change (user 2026-12-16). The cross over unsaved changes asks a second tap. Upright the grid
## stands over the rest, on a wide screen beside it, as large as the screen lets it (`layout`). The house in the head shows
## the canvas in its place instead of the grid: a room, a yard for a banner (RoomView, `show_room`).
## One who may not build there only looks at it. `game` is the Main node; it stands in Hud.sign_window, as a
## sign's window does. With no world (the main menu's page «Редакторы», PaintDesk) every dye is at hand (`free_dyes`).

const Items := preload("res://src/shared/content/items.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Picture := preload("res://src/shared/game/people/picture.gd")
const PictureGrid := preload("res://src/client/ui/things/picture_grid.gd")
const PaintTools := preload("res://src/client/ui/things/paint_tools.gd")
const RoomView := preload("res://src/client/ui/things/room_view.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const Clipboard := preload("res://src/client/common/clipboard.gd")
const NewsMarks := preload("res://src/client/ui/kit/news_marks.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const WORKS_WINDOW := "res://src/client/ui/editor/works_window.gd"

## The column's width; a row's height; the gap between two colours, in UI px.
const WIDTH := Kit.WIDTH
const ROW_H := Kit.BUTTON_H
const SWATCH_GAP := PaintTools.SWATCH_GAP
## A ready pattern's side on its button (_pattern_row).
const PATTERN := 32
## The tallest the grid stands upright, in UI px; the least a point's side.
const GRID_MOST := 300
const POINT_LEAST := 4
## Seconds a paste may wait for the clipboard; a second tap is waited for; what happened is told.
const PASTE_WAIT := 3.0
const ASK_WAIT := 3.0
const SAID := 3.0
signal closed

var game
## What names the canvas (Placed.key_at) and its item.
var cell: Vector3i
var item: String
var grid := PictureGrid.new()
## The picture's text the canvas holds (paid for already): when the window opened, then the
## last one saved.
var was := ""
## The frame chosen: its place in the canvas's `canvas_frames`.
var frame := 0
## Every dye is at hand and costs nothing: the picture is made for the device's works (PaintDesk, BookDesk).
var free_dyes := false
## Whether the window has the button of the works kept on the device (not a book's cover: the book's window has it).
var takes_works := true
var _palette: PackedStringArray = []
## The canvas is a mosaic tile of the floor: pebbles for dyes, one swatch a stone, its ready patterns in a row.
var _mosaic := false
var _frames: Array[Color] = []
var tools: PaintTools
## The canvas in its place, where the grid stands while it is shown (`show_room`), its row of walls and hours, the head's
## button, and the parts that wait meanwhile.
var room := RoomView.new()
var _room_row: HBoxContainer
var _room_button: Button
var _paints: Array[Control] = []
var _undo: Button
var _redo: Button
var _swatches: Array[Button] = []
var _frame_swatches: Array[Button] = []
## The head; the grid and the rest, one over the other or side by side; the rest.
var _top: HBoxContainer
var _parts: BoxContainer
var _side: VBoxContainer
## The line of the cost, or for a while (until `_said_until`, ms) what happened.
var _note: Label
var _said_until := 0
var _save: Button
## A photo hangs there (PhotoPrint): its frame may be changed and the photo wiped off, nothing painted on it.
var photo := false
## The text sent by the last «Сохранить», "" when none waits for the server.
var _sent := ""
var _ask := TwoTap.new(ASK_WAIT)
var _paste_left := 0.0


func _init(g, e: Dictionary) -> void:
	game = g
	cell = Placed.key_of(e)
	item = e.item
	was = e.get("text", "")


## True when the player may paint here (build where it hangs).
func may_paint() -> bool:
	return game.land == null or game.land.may_build_on(cell)


func _ready() -> void:
	photo = Picture.is_photo(was)
	_palette = Picture.read(item, was).dyes if photo else Picture.palette(item)
	_mosaic = Picture.is_mosaic(item)
	takes_works = takes_works and not _mosaic
	grid.item = item
	_frames = Picture.frames_of(item)
	frame = clampi(Picture.read(item, was).frame, 0, _frames.size() - 1)
	grid.show_picture(Picture.size_of(item), to_palette(was), _palette)
	grid.frame = _frames[frame]
	grid.painted.connect(_changed)
	grid.taken.connect(_taken)
	build("", 4)
	var more: Array[Button] = []
	if has_room():
		_room_button = Kit.head_button("home", "[paint_room]", func() -> void: show_room(not room.visible))
		NewsMarks.watch(_room_button, "paint/room")
		more.append(_room_button)
	_top = make_head(Lang.t(Items.title(item)), back, more)
	box.add_child(_top)
	_parts = BoxContainer.new()
	_parts.add_theme_constant_override("separation", 4)
	box.add_child(_parts)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_parts.add_child(grid)
	room.visible = false
	_parts.add_child(room)
	_side = Kit.column(4)
	_side.custom_minimum_size.x = WIDTH
	_side.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_parts.add_child(_side)
	var paints := may_paint()
	_note = Kit.note("" if paints else "[whoever_builds_on_this_land_paints]")
	Kit.text_room(_note)
	if paints and photo:
		grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.lines = false
		if _frames.size() > 1:
			_side.add_child(_frame_row())
		_side.add_child(_note)
		var row := Kit.row(4)
		row.add_child(_ask.guard(Kit.icon_button("trash", "[photo_wipe]", Callable(), ROW_H), wipe_photo))
		_save = Kit.accent_button("[save]", save)
		_save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(_save)
		_side.add_child(row)
		_note.text = Lang.t("[photo_on_canvas]")
		game.placed.added.connect(_on_added)
	elif paints:
		var bin := _ask.guard(Kit.icon_button("trash", "[paint_clear]", Callable(), ROW_H), clear)
		tools = PaintTools.new(grid, bin, "[mosaic_wipe]" if _mosaic else "[paint_wipe]")
		_undo = tools.undo
		_redo = tools.redo
		_side.add_child(tools)
		_paints = [tools, _palette_grid()]
		_side.add_child(_paints[1])
		if _mosaic:
			_side.add_child(_pattern_row())
		if _frames.size() > 1:
			_side.add_child(_frame_row())
		_side.add_child(_note)
		_side.add_child(_bottom())
		_pick(_first_had())
		_changed_quietly()
		game.placed.added.connect(_on_added)
	else:
		grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_side.add_child(_note)
	if has_room():
		_room_row = _rooms()
		_side.add_child(_room_row)
		_side.move_child(_room_row, 0)
	show_fitted()


## Whether the canvas can be looked at in its place: not a tile of the floor, nor a book's cover.
func has_room() -> bool:
	return not _mosaic and not Picture.size_of(item) == Vector2i.ZERO


## The canvas on its wall, its floor or its pole in place of the grid and its tools (`on`), or the grid again.
func show_room(on: bool) -> void:
	room.visible = on
	grid.visible = not on
	_swap(on)
	PaintTools.light(_room_button, on)
	if on:
		room.show_canvas(item, picture_text() if may_paint() else was)
	fit()


## The walls of the room, each by its own stone or wood, and the hour: day | evening.
func _rooms() -> HBoxContainer:
	var row := Kit.row(4)
	row.visible = false
	var kinds := TabRow.tabs(room.pictures().map(func(t: Texture2D) -> Array: return [t, "[paint_room_walls]", _nothing]), ROW_H)
	var hours := TabRow.tabs([[UiStyle.icon("sun"), "[paint_room_day]", _nothing], [UiStyle.icon("moon"), "[paint_room_evening]", _nothing]], ROW_H)
	for part: HBoxContainer in [kinds, hours]:
		part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for i in part.get_child_count():
			var b: Button = part.get_child(i)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.pressed.connect(_pick_room.bind(kinds, hours, part == kinds, i))
		row.add_child(part)
	kinds.size_flags_stretch_ratio = 2.0
	_light_rooms(kinds, hours)
	return row


## The act of a button that has one of its own besides.
static func _nothing() -> void:
	pass


func _pick_room(kinds: HBoxContainer, hours: HBoxContainer, wall: bool, i: int) -> void:
	if wall:
		room.set_walls(i)
	else:
		room.set_evening(i == 1)
	_light_rooms(kinds, hours)


func _light_rooms(kinds: HBoxContainer, hours: HBoxContainer) -> void:
	for i in kinds.get_child_count():
		TabRow.light(kinds.get_child(i), i == room.walls)
	for i in 2:
		PaintTools.light(hours.get_child(i), (i == 1) == room.evening)


## The grid over the rest upright; beside it where the screen is wide enough for the rest and a
## grid of POINT_LEAST px a point. The grid takes the room left, a point a whole number of UI px,
## no taller than GRID_MOST (beside the rest: than the rest, if that is taller). The line of the
## cost holds two lines' room, so the window stands still as its text changes.
func layout(screen: Vector2) -> void:
	_note.custom_minimum_size.y = 2 * _note.get_line_height() + _note.get_theme_constant("line_spacing")
	var across := screen.x - 2 * MARGIN - UiStyle.PAD.x - UiStyle.PAD.z
	var down := screen.y - 2 * MARGIN - UiStyle.PAD.y - UiStyle.PAD.w - _top.get_combined_minimum_size().y - 4
	var points := Vector2(grid.size_points)
	var wide := screen.x > screen.y and across >= WIDTH + Kit.COLUMN_GAP + points.x * POINT_LEAST + 4
	_parts.vertical = not wide
	_parts.add_theme_constant_override("separation", Kit.COLUMN_GAP if wide else 4)
	# The window stands as it is while the canvas is looked at in its place.
	var now := room.visible
	if now:
		_swap(false)
	var side := _side.get_combined_minimum_size().y
	var free := Vector2(across - WIDTH - Kit.COLUMN_GAP, minf(down, maxf(GRID_MOST, side))) if wide \
		else Vector2(WIDTH, minf(GRID_MOST, down - side - 4))
	grid.custom_minimum_size = _grid_size(free)
	if now:
		_swap(true)
		var tall := maxf(grid.custom_minimum_size.y, side) if wide else grid.custom_minimum_size.y + side - _side.get_combined_minimum_size().y
		if not wide:
			# A low canvas leaves too little for a room as wide as the window: it is a little taller then.
			tall = maxf(tall, minf(room.least_for(WIDTH, item), down - _side.get_combined_minimum_size().y - 4))
		room.custom_minimum_size = Vector2(minf(free.x, WIDTH), tall)
		room.fill(Vector2i(room.custom_minimum_size))


## The tools and the colours, or the room's row in their place.
func _swap(to_room: bool) -> void:
	_room_row.visible = to_room
	for c in _paints:
		c.visible = not to_room


## The grid's size in room `room`: a point a whole number of UI px (POINT_LEAST at least), its
## frame round it.
func _grid_size(room: Vector2) -> Vector2:
	var s := Vector2(grid.size_points)
	var c := floorf(minf((room.x - 4.0) / s.x, (room.y - 4.0) / s.y))
	return s * maxf(c, POINT_LEAST) + Vector2(4, 4)


## The palette: a column a dye, its light, middle and dark shade from the top.
func _palette_grid() -> GridContainer:
	var g := PaintTools.palette(_palette.size())
	var side := PaintTools.side_for(_palette.size(), WIDTH)
	# A mosaic's pebbles come in every shade of their stone by themselves (Picture.pebble_shade).
	for shade: int in ([1] if _mosaic else [0, 1, 2]):
		for d in _palette.size():
			var p: int = 1 + d * 3 + shade
			var b := PaintTools.swatch(Lang.t(Items.title(_palette[d])), side, _pick.bind(p))
			b.set_meta("point", p)
			g.add_child(b)
			_swatches.append(b)
	_style_swatches()
	return g


## The ready patterns of a mosaic tile (Picture.patterns_of): a tap lays one onto the grid.
func _pattern_row() -> GridContainer:
	var size := Picture.size_of(item)
	var patterns := Picture.patterns_of(item)
	var g := GridContainer.new()
	g.columns = 4 if size.x < 32 else 2
	g.add_theme_constant_override("h_separation", 4)
	g.add_theme_constant_override("v_separation", 4)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for text in patterns:
		var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
		var r := Picture.read(item, text)
		for i in r.points.size():
			var at := Vector2i(i % size.x, i / size.x)
			img.set_pixelv(at, Picture.point_colour(item, r.points[i], r.dyes, at, Color.WHITE))
		img.resize(PATTERN, PATTERN, Image.INTERPOLATE_NEAREST)
		g.add_child(Kit.icon_button(ImageTexture.create_from_image(img), "[mosaic_pattern]", put_picture.bind(text), PATTERN + 8))
	return g


## «Рама»: a square of each colour the canvas's frame may have.
func _frame_row() -> HBoxContainer:
	var row := Kit.row(SWATCH_GAP)
	var caption := Kit.caption("[paint_frame]")
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(caption)
	var side := PaintTools.side_for(_palette.size() if not photo else _frames.size(), WIDTH)
	for i in _frames.size():
		var b := PaintTools.swatch(Lang.t("[paint_frame]"), side, set_frame.bind(i))
		row.add_child(b)
		_frame_swatches.append(b)
	_style_frames()
	return row


func _style_swatches() -> void:
	for b in _swatches:
		var p: int = b.get_meta("point")
		PaintTools.paint(b, grid.colour_of(p), _has(_palette[(p - 1) / 3]), p == grid.ink)


func _style_frames() -> void:
	for i in _frame_swatches.size():
		PaintTools.paint(_frame_swatches[i], _frames[i], true, i == frame)


## Copy | paste on the left, «Сохранить» filling the rest.
func _bottom() -> HBoxContainer:
	var row := Kit.row(4)
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", -2)
	pair.add_child(Kit.icon_button("copy", "[copy]", copy, ROW_H))
	pair.add_child(Kit.icon_button("paste", "[paste]", paste, ROW_H))
	if takes_works and not free_dyes:
		pair.add_child(NewsMarks.watch(Kit.icon_button("device", "[works_device]", open_works, ROW_H), "works"))
	row.add_child(pair)
	_save = Kit.accent_button("[save]", save)
	_save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_save)
	return row


## Every dye at hand from now on (`free_dyes`).
func set_free() -> void:
	free_dyes = true
	if grid.ink == 0:
		_pick(_first_had())
	_style_swatches()
	_changed_quietly()


## Whether dye `dye` may be painted with: in the bag, or on the picture paid for already.
func _has(dye: String) -> bool:
	if free_dyes or Picture.dyes_used(item, was).has(dye):
		return true
	var inv = game.character.inventory if game.character != null else null
	return inv != null and inv.count(dye) > 0


## The first shade of a dye at hand (the middle one), 0 when none is.
func _first_had() -> int:
	for d in _palette.size():
		if _has(_palette[d]):
			return 1 + d * 3 + 1
	return 0


## Paints with byte `p` from now on: told why not for a dye not at hand.
func _pick(p: int) -> void:
	if p <= 0:
		return
	var dye := _palette[(p - 1) / 3]
	if not _has(dye):
		say(Lang.line("[mosaic_no_pebbles]" if _mosaic else "[paint_no_dye]", [Items.title(dye)]))
		return
	grid.ink = p
	if grid.tool == PictureGrid.Tool.ERASE or grid.tool == PictureGrid.Tool.TAKE:
		set_tool(PictureGrid.Tool.PAINT)
	_style_swatches()


func _taken(p: int) -> void:
	if p == 0:
		set_tool(PictureGrid.Tool.ERASE)
		return
	_pick(p)


func set_tool(t: int) -> void:
	tools.set_tool(t)


## The frame of colour `i` of the canvas's `canvas_frames`.
func set_frame(i: int) -> void:
	frame = clampi(i, 0, _frames.size() - 1)
	grid.frame = _frames[frame]
	grid.queue_redraw()
	_style_frames()
	_changed()
	if room.visible:
		room.show_canvas(item, picture_text())


func undo() -> void:
	grid.undo()


func redo() -> void:
	grid.redo()


## The whole picture wiped to bare linen (a stroke «Undo» takes back).
func clear() -> void:
	var bare := PackedByteArray()
	bare.resize(grid.points.size())
	grid.replace(bare)


## The photo wiped off the canvas, bare again: painted on with dyes or taken down for another photo.
func wipe_photo() -> void:
	game.net.request(Protocol.PAINT, [cell, ""])
	close()


## The picture in the grid as a canvas keeps it.
func picture_text() -> String:
	# Made safe as the canvas keeps it (a bare rug keeps a ";", Picture.clean).
	return Picture.clean(item, Picture.write(_palette, grid.points, frame, item))


## Text `text` of this canvas as bytes of the game's palette (a dye not in it: bare).
func to_palette(text: String) -> PackedByteArray:
	var r := Picture.read(item, text)
	var out: PackedByteArray = r.points
	for i in out.size():
		var p := out[i]
		if p > 0:
			var d := _palette.find(r.dyes[(p - 1) / 3])
			out[i] = 0 if d < 0 else 1 + d * 3 + (p - 1) % 3
	return out


## Whether the picture differs from the one the canvas holds.
func changed() -> bool:
	return picture_text() != _as_written(was)


## Picture `text` as `picture_text` would write it: its dyes named in the palette's order, not in the order the one
## who made it named them (a canvas just come from the workbench is not a changed one).
func _as_written(text: String) -> String:
	return Picture.clean(item, Picture.write(_palette, to_palette(text), Picture.read(item, text).frame, item))


## The dyes «Сохранить» takes: those the picture paints with anew.
func due() -> PackedStringArray:
	var had := Picture.dyes_used(item, was)
	var out: PackedStringArray = []
	for dye in Picture.dyes_used(item, picture_text()):
		if not had.has(dye):
			out.append(dye)
	return out


## The picture changed: «Сохранить» amber again, the cost told anew.
func _changed() -> void:
	if _save != null:
		UiStyle.accent(_save)
	_ask.disarm()
	_changed_quietly()


func _changed_quietly() -> void:
	if _undo == null:
		return
	_undo.disabled = grid.history.is_empty()
	_redo.disabled = grid.future.is_empty()
	if Time.get_ticks_msec() < _said_until:
		return
	_note.text = cost_text()


## The line of the cost: a portion of each dye the picture paints with anew, or those of them not in the bag (a
## picture pasted or taken from the device may ask for them: the server does not paint it).
func cost_text() -> String:
	var names := PackedStringArray()
	var none := PackedStringArray()
	for dye in due():
		names.append(Lang.t(Items.title(dye)))
		if not _has(dye):
			none.append(names[-1])
	if not none.is_empty():
		return Lang.f("[paint_missing]", [", ".join(none)])
	if names.is_empty():
		return Lang.t("[mosaic_costs_nothing]" if _mosaic else "[paint_costs_nothing]")
	return Lang.t(Lang.line("[mosaic_costs]" if _mosaic else "[paint_costs]", [", ".join(names)]))


## Tells in the cost's line what happened, for SAID seconds.
func say(text: String) -> void:
	_note.text = Lang.t(text)
	_said_until = Time.get_ticks_msec() + int(SAID * 1000.0)


## «Сохранить»: the picture painted through the server; the button turns green once the
## canvas holds it (`_on_added`). The window stays open.
func save() -> void:
	if not changed():
		UiStyle.succeed(_save, true)
		return
	_sent = picture_text()
	game.net.request(Protocol.PAINT, [cell, _sent])


## A placed thing came anew: when it is this canvas holding the picture sent, it is saved.
func _on_added(e: Dictionary) -> void:
	if _sent == "" or Placed.key_of(e) != cell or e.get("item") != item:
		return
	if Picture.clean(item, e.get("text", "")) != _sent:
		return
	was = e.get("text", "")
	_sent = ""
	if not changed():
		UiStyle.succeed(_save, true)
	_style_swatches()
	_changed_quietly()


## «Скопировать»: the picture's text into the clipboard.
func copy() -> void:
	Clipboard.copy(picture_text())
	say("[paint_copied]")


## «Вставить»: a picture's text from the clipboard onto the grid (a stroke «Undo» takes back).
func paste() -> void:
	Clipboard.ask_paste()
	_paste_left = PASTE_WAIT


func _process(delta: float) -> void:
	if _said_until > 0 and Time.get_ticks_msec() >= _said_until:
		_said_until = 0
		_changed_quietly()
	if _paste_left <= 0.0:
		return
	_paste_left -= delta
	var state := Clipboard.paste_state()
	if state == Clipboard.PASTE_WAITING and _paste_left > 0.0:
		return
	_paste_left = 0.0
	var text: String = Clipboard.pasted_text() if state == Clipboard.PASTE_GOT else ""
	say("[paint_pasted]" if put_picture(text.strip_edges()) else "[paint_paste_none]")


## Picture `text` onto the grid (a stroke «Undo» takes back), in its frame; false for one of no paint.
func put_picture(text: String) -> bool:
	var p := to_palette(text)
	if Picture.write(_palette, p, 0, item) == "":
		return false
	var r := Picture.read(item, text)
	if r.frame < _frames.size():
		frame = r.frame
		grid.frame = _frames[frame]
		_style_frames()
	grid.replace(p)
	return true


## «Мои работы на устройстве» over this window: the pictures of as many points kept there, one to take onto the
## grid, or this one to keep.
func open_works() -> void:
	var works: Control = load(WORKS_WINDOW).new(game, "pictures", true)
	works.fits = Picture.size_of(item)
	works.current = func() -> Dictionary: return {"item": item, "text": picture_text()}
	works.taken.connect(func(w: Dictionary) -> void: put_picture(w.text))
	works.closed.connect(func() -> void:
		panel.visible = true
		fit())
	panel.visible = false
	add_child(works)


## Ctrl+Z takes a stroke back, Ctrl+Y (or Ctrl+Shift+Z) does it again.
func _input(event: InputEvent) -> void:
	var e := event as InputEventKey
	if e == null or not e.pressed or e.echo or not e.ctrl_pressed or _undo == null:
		return
	if not is_visible_in_tree() or e.physical_keycode not in [KEY_Z, KEY_Y]:
		return
	get_viewport().set_input_as_handled()
	if e.physical_keycode == KEY_Y or e.shift_pressed:
		redo()
	else:
		undo()


## Never types: the phone's keys stay down (Hud.typing).
func typing() -> bool:
	return false


func close() -> void:
	if game.placed.added.is_connected(_on_added):
		game.placed.added.disconnect(_on_added)
	closed.emit()
	queue_free()


## The cross (or Esc): over unsaved changes it asks a second tap first.
func back() -> void:
	if changed() and _undo != null and not _ask.ask(cross):
		return
	close()
