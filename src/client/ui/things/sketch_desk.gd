extends Control
## Drawing with chalk, charcoal or ochre on a wall or a floor (backlog 2аг item 8, the user's pick): not a window but the
## surface itself. The camera turns to face it and comes near (CameraRig.look_close, free_at), a frame lies over it with a
## fine grid (SketchGrid), the wall as it is under it and a little darker round it. Arrows move the frame along the surface,
## its size is chosen in blocks (up to MOST by MOST; the camera backs off to hold it), what is drawn stays where it was drawn.
## Below stand the inks with the pieces left, the tools, the brush's width, undo | redo and clearing, «Cancel» (nothing
## changes) and «Draw» (Protocol.SKETCH: it is on the wall for everyone). The player stands still and is not shown, what
## stands before the wall in a cave is cut away (ChunkStreamer.desk_base). Made by the HUD on first use (Hud.open_sketch)
## in its layer, beside it, as it hides the HUD.

const PixelView := preload("res://src/client/common/pixel_view.gd")
const Journal := preload("res://src/shared/log/journal.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Drawings := preload("res://src/shared/game/placed/drawings.gd")
const DrawingsView := preload("res://src/client/game/drawings_view.gd")
const PixelTextures := preload("res://src/client/common/pixel_textures.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const KitScreen := preload("res://src/client/ui/kit/screen.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const Items := preload("res://src/shared/content/items.gd")
const SketchGrid := preload("res://src/client/ui/things/sketch_grid.gd")

const CELL := WorldData.CELL
const DOTS := Drawings.DOTS
const HALF := SketchGrid.HALF
const BLOCKS := SketchGrid.BLOCKS
## The most blocks across and up, and those of the first frame.
const MOST := 12
const FIRST := Vector2i(6, 4)
## The turn of the camera (eighths) that faces each way a wall looks.
const TURN_OF: Array[int] = [4, 2, 0, 6]
## The most screen pixels a point takes on a phone's short side of 1200, an arrow's side and the gap round things, in UI px.
const POINT_MOST := 60.0
const ARROW := 40.0
const GAP := 5.0
const EDGE := 10.0
const ROW := 34.0
## How long the answer is waited for and how long a word stands, seconds.
const WAIT := 6.0
const SAID := 3.0
const TOOLS := [
	[SketchGrid.Tool.PAINT, "build_draw", "[voxel_paint]"],
	[SketchGrid.Tool.ERASE, "build_erase", "[sketch_wipe]"],
	[SketchGrid.Tool.FILL, "voxel_fill", "[voxel_fill]"],
	[SketchGrid.Tool.LINE, "paint_line", "[paint_line]"],
	[SketchGrid.Tool.RECT, "paint_rect", "[paint_rect]"],
	[SketchGrid.Tool.OVAL, "paint_oval", "[paint_oval]"],
]

var game
var on := false
var grid := SketchGrid.new()
## The size of the frame in blocks, kept from one drawing to the next.
var blocks := FIRST
## The surface: the way it looks (Drawings.WAYS), the cell tapped, the ways right and down as the camera sees it.
var way := 0
var cell := Vector3i.ZERO
var right := Vector3i.RIGHT
var down := Vector3i.DOWN
var _ui: KitScreen
var _col: VBoxContainer
var _arrows: Array[Button] = []
var _inks: HBoxContainer
var _tools: HBoxContainer
var _brushes: HBoxContainer
var _undo: Button
var _redo: Button
var _sizes: Array[Button] = []
var _counts: Array[Button] = []
var _done: Button
var _note: Label
var _note_left := 0.0
var _ask := TwoTap.new(3.0)
## The points of the faces as they are on the wall, by their place on the board.
var _was := {}
## For a floor: the place of each point of a face as it is kept, by its place as it is seen.
var _dots := PackedInt32Array()
## The points of each ink the drawing takes so far.
var _cost := PackedInt32Array([0, 0, 0, 0])
## The answers waited for, whether one was no, and the seconds left to wait.
var _waits := 0
var _refused := false
var _wait_left := 0.0
var _turn_before := 0
var _tilt_before := 0


func _init(g) -> void:
	game = g
	name = "SketchDesk"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(grid)
	grid.painted.connect(_painted)
	_ui = KitScreen.new(game.hud)
	add_child(_ui)
	_build()


func _build() -> void:
	for i in 4:
		var b := Kit.framed_button(["go_up", "go_right", "go_down", "go_left"][i], "[sketch_move]", _move.bind(i), Vector2(ARROW, ARROW))
		_ui.add_child(b)
		_arrows.append(b)
	_col = Kit.column(6)
	_ui.add_child(_col)
	_note = Kit.note("", 0.0, UiStyle.INK)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ui.add_child(_note)
	var sizes := Kit.row(6)
	sizes.add_child(Kit.caption("[sketch_canvas]"))
	for i in 2:
		if i == 1:
			sizes.add_child(Kit.caption("×"))
		var tip: String = ["[sketch_width]", "[sketch_height]"][i]
		var step := TabRow.split([[UiStyle.icon("minus"), tip, _resize.bind(i, -1)], ["", tip, _nothing], [UiStyle.icon("plus"), tip, _resize.bind(i, 1)]])
		for b: Button in step.get_children():
			b.custom_minimum_size = Vector2(ROW, ROW)
			_sizes.append(b)
		sizes.add_child(step)
	_inks = TabRow.split([1, 2, 3].map(func(k: int) -> Array: return ["", "", pick_ink.bind(k)]))
	for b: Button in _inks.get_children():
		b.custom_minimum_size = Vector2(62, 38)
		_counts.append(b)
	_tools = TabRow.split(TOOLS.map(func(t: Array) -> Array: return [UiStyle.icon(t[1]), t[2], pick_tool.bind(t[0])]))
	_brushes = TabRow.split([1, 2, 3].map(func(k: int) -> Array: return [UiStyle.icon("brush_%d" % k), Lang.f("[paint_brush_n]", [k]), pick_brush.bind(k)]))
	var history := TabRow.split([[UiStyle.icon("undo"), "[undo_ctrl_z]", grid.undo], [UiStyle.icon("redo"), "[redo_ctrl_y]", grid.redo],
		[UiStyle.icon("trash"), "[paint_clear]", _nothing]])
	_undo = history.get_child(0)
	_redo = history.get_child(1)
	_ask.guard(history.get_child(2), clear)
	for b: Button in _tools.get_children() + _brushes.get_children() + history.get_children():
		b.custom_minimum_size = Vector2(ROW, ROW)
	var middle := Kit.row(8)
	middle.add_child(_brushes)
	middle.add_child(history)
	var last := Kit.row(8)
	last.add_child(Kit.button("[cancel]", leave, 90, 36))
	_done = Kit.accent_button("[sketch_draw]", draw_it, 0, 36)
	_done.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	last.add_child(_done)
	for r: Control in [sizes, _inks, _tools, middle, last]:
		if r != last:
			r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_col.add_child(r)


## A part of a row that only shows something, or asks first (TwoTap).
static func _nothing() -> void:
	pass


## Whether the player may draw on face `f` now, for the desk and for the hand's word.
static func may(g, f: Vector4i) -> bool:
	return Drawings.takes(g.world, f) and (g.land == null or g.land.may_build_on(Vector3i(f.x, f.y, f.z)))


## Opens over the face of `at` that looks `way_` with ink `ink` in the hand.
func enter(at: Vector3i, way_: int, ink: int) -> void:
	if on:
		return
	on = true
	visible = true
	cell = at
	way = way_
	var view = game.view
	view.look_close(maxf(view.view_scale, 1.0))
	_turn_before = view.turn_steps
	_tilt_before = view.tilt_steps
	var turn: int = TURN_OF[way] if way != Drawings.TOP else roundi(view.turn_steps / 2.0) * 2
	view.turn_by(posmod(turn - view.turn_steps + 4, view.TURNS) - 4)
	view.tilt_by(-view.tilt_steps)
	var faces := way if way != Drawings.TOP else TURN_OF.find(posmod(turn, view.TURNS))
	right = DrawingsView.RIGHT[faces]
	down = Vector3i.DOWN if way != Drawings.TOP else Drawings.WAYS[faces]
	_read()
	grid.window = Rect2i(Vector2i(HALF, HALF) - blocks / 2, blocks)
	grid.window = Rect2i(grid.window.position * DOTS, blocks * DOTS)
	_waits = 0
	_say("")
	game.hud.visible = false
	RenderingServer.global_shader_parameter_set("layer_fade", Vector4.ZERO)
	pick_ink(ink)
	pick_tool(SketchGrid.Tool.PAINT)
	pick_brush(1)
	_painted()
	_resized()
	Journal.info("ui", "a drawing begun at %s, way %d" % [cell, way])


## Closes it, nothing drawn but what was sent: the camera and the HUD as before.
func leave() -> void:
	if not on:
		return
	on = false
	visible = false
	var view = game.view
	view.free_at = Vector3.INF
	view.turn_by(posmod(_turn_before - view.turn_steps + 4, view.TURNS) - 4)
	view.tilt_by(_tilt_before - view.tilt_steps)
	view.look_close(0.0)
	game.chunks.desk_base = null
	RenderingServer.global_shader_parameter_set("layer_fade", Vector4(game.settings.layer_fade()))
	game.props.hide_drawings([])
	game.hud.visible = true


## The face of the board's place `b`.
func face_of(b: int) -> Vector4i:
	var c := cell + right * (b % BLOCKS - HALF) + down * (b / BLOCKS - HALF)
	return Vector4i(c.x, c.y, c.z, way)


## Reads the wall into the board: what may be drawn on, and what is drawn already.
func _read() -> void:
	_dots = PackedInt32Array()
	for y in DOTS:
		for x in DOTS:
			var p := Vector3.ONE * 0.5 + Vector3(right) * ((x + 0.5) / DOTS - 0.5) + Vector3(down) * ((y + 0.5) / DOTS - 0.5)
			_dots.append(floori(p.z * DOTS) * DOTS + floori(p.x * DOTS) if way == Drawings.TOP else y * DOTS + x)
	grid.points.fill(0)
	grid.history.clear()
	grid.future.clear()
	grid.touched = {}
	grid.inked = {}
	grid.takes.fill(0)
	_was = {}
	var from: Vector3 = game.player.position
	var shown := []
	for b in BLOCKS * BLOCKS:
		var f := face_of(b)
		var c := Vector3i(f.x, f.y, f.z)
		grid.planes[b] = _plane_of(b)
		if ((Vector3(c) + Vector3(0.5, 0.5, 0.5)) * CELL).distance_to(from) > Drawings.REACH - 0.25:
			continue
		grid.takes[b] = 1 if may(game, f) else 0
		grid.under[b] = PixelTextures.tint(game.world.get_cell(c.x, c.y, c.z))
		grid.stages[b] = 0
		var had: Array = game.drawings.at(f)
		if had.is_empty():
			continue
		shown.append(f)
		_was[b] = had
		grid.stages[b] = had[1]
		grid.inked[b] = true
		for i in DOTS * DOTS:
			var k := _dots[i]
			grid.points[(b / BLOCKS * DOTS + i / DOTS) * SketchGrid.SIDE + b % BLOCKS * DOTS + i % DOTS] = Drawings.dot(had[0], k % DOTS, k / DOTS)
	game.props.hide_drawings(shown)


## The plane the tones of the board's face `b` go by: the wall's own, so nothing changes as it is laid; a floor's seen from
## another side than north a little otherwise.
func _plane_of(b: int) -> Vector3i:
	return DrawingsView.plane_of(face_of(b))


## The points of the board's face `b`, as they are kept.
func packed(b: int) -> PackedByteArray:
	var out := Drawings.blank()
	for i in DOTS * DOTS:
		var ink := grid.points[(b / BLOCKS * DOTS + i / DOTS) * SketchGrid.SIDE + b % BLOCKS * DOTS + i % DOTS]
		if ink != 0:
			Drawings.set_dot(out, _dots[i] % DOTS, _dots[i] / DOTS, ink)
	return out


## The faces that differ from the wall: place on the board -> their points; their cost into `_cost`.
func _changes() -> Dictionary:
	var out := {}
	_cost = PackedInt32Array([0, 0, 0, 0])
	for b: int in grid.touched:
		var now := packed(b)
		var had: Array = _was.get(b, [])
		if had.is_empty() and Drawings.is_blank(now) or not had.is_empty() and had[0] == now:
			continue
		out[b] = now
		var paid := Drawings.cost(had[0] if not had.is_empty() else null, had[1] if not had.is_empty() else 0, now)
		for k in range(1, Drawings.INKS + 1):
			_cost[k] += paid[k]
	return out


func _painted() -> void:
	var any := not _changes().is_empty()
	for k in range(1, Drawings.INKS + 1):
		var left := _left(k)
		var b := _counts[k - 1]
		b.text = str(maxi(0, left))
		b.modulate.a = 1.0 if left > 0 else 0.45
	_undo.modulate.a = 0.4 if grid.history.is_empty() else 1.0
	_redo.modulate.a = 0.4 if grid.future.is_empty() else 1.0
	_done.disabled = not any or _waits > 0


## The pieces of ink `ink` left with what is drawn so far, one begun counted too; below 0 when there are too few.
func _left(ink: int) -> int:
	var item := Drawings.ink_item(ink)
	if item.is_empty():
		return 0
	var bag = game.character.inventory
	var points: int = bag.count(item.id) * int(item.points) - _cost[ink]
	return -1 if points < 0 else ceili(points / float(item.points))


func pick_ink(k: int) -> void:
	grid.ink = k
	for i in Drawings.INKS:
		var item := Drawings.ink_item(i + 1)
		_counts[i].icon = ItemIcons.of_item(item.id) if not item.is_empty() else null
		_counts[i].tooltip_text = Lang.t(Items.title(item.id)) if not item.is_empty() else ""
		TabRow.light(_counts[i], i + 1 == k)
	if grid.tool == SketchGrid.Tool.ERASE:
		pick_tool(SketchGrid.Tool.PAINT)


func pick_tool(tool: int) -> void:
	grid.tool = tool
	_light(_tools, TOOLS.find_custom(func(t: Array) -> bool: return t[0] == tool))


func pick_brush(wide: int) -> void:
	grid.brush = wide
	_light(_brushes, wide - 1)


static func _light(row: HBoxContainer, at: int) -> void:
	for i in row.get_child_count():
		TabRow.light(row.get_child(i), i == at)
		TabRow.dark_icon(row.get_child(i), i == at)


## Rubs out all there is in the frame.
func clear() -> void:
	var points := grid.points.duplicate()
	var w := grid.window
	for y in range(w.position.y, w.end.y):
		for x in range(w.position.x, w.end.x):
			var b := SketchGrid.block_of(Vector2i(x, y))
			if grid.takes[b] != 0:
				points[y * SketchGrid.SIDE + x] = 0
				grid.touched[b] = true
	grid.replace(points)


func _resize(axis: int, by: int) -> void:
	blocks[axis] = clampi(blocks[axis] + by, 1, MOST)
	var w := grid.window
	w.size = blocks * DOTS
	grid.window = _held(w)
	_resized()


func _resized() -> void:
	for axis in 2:
		_sizes[axis * 3].modulate.a = 0.4 if blocks[axis] == 1 else 1.0
		_sizes[axis * 3 + 1].text = str(blocks[axis])
		_sizes[axis * 3 + 2].modulate.a = 0.4 if blocks[axis] == MOST else 1.0


## Moves the frame along the surface: up, right, down, left (`side` 0..3) by half of it, a block at least.
func _move(side: int) -> void:
	var by: Vector2i = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT][side]
	var w := grid.window
	w.position += by * Vector2i(maxi(1, blocks.x / 2), maxi(1, blocks.y / 2)) * DOTS
	grid.window = _held(w)


## Window `w` kept on the board, some of it on faces the hand reaches.
func _held(w: Rect2i) -> Rect2i:
	w.position = w.position.clamp(Vector2i.ZERO, Vector2i.ONE * SketchGrid.SIDE - w.size)
	for y in range(w.position.y / DOTS, w.end.y / DOTS):
		for x in range(w.position.x / DOTS, w.end.x / DOTS):
			if grid.takes[y * BLOCKS + x] != 0:
				return w
	return Rect2i(grid.window.position, w.size) if w.size == grid.window.size else w


## Lays what is drawn on the wall (Protocol.SKETCH), and closes when the server says yes.
func draw_it() -> void:
	if _waits > 0:
		return
	var todo := _changes()
	if todo.is_empty():
		leave()
		return
	for k in range(1, Drawings.INKS + 1):
		if _left(k) < 0:
			_say(Lang.line("[draw_too_little]", [Items.title(Drawings.ink_item(k).id)]))
			return
	_refused = false
	_wait_left = WAIT
	var keys := todo.keys()
	for i in range(0, keys.size(), Drawings.MOST):
		var cells := []
		var points := PackedByteArray()
		for b: int in keys.slice(i, i + Drawings.MOST):
			var f := face_of(b)
			cells.append(Vector3i(f.x, f.y, f.z))
			points.append_array(todo[b])
		_waits += 1
		game.net.request(Protocol.SKETCH, [way, cells, points]).then(_answered)
	_done.disabled = true


func _answered(done: Variant) -> void:
	_waits = maxi(0, _waits - 1)
	_refused = _refused or not (done is bool and done)
	if _waits > 0 or not on:
		return
	if _refused:
		_read_kept()
		_say("[draw_failed]")
	else:
		leave()


## After a refusal: what is on the wall is read anew, the drawing stays.
func _read_kept() -> void:
	for b: int in grid.touched:
		var had: Array = game.drawings.at(face_of(b))
		if had.is_empty():
			_was.erase(b)
		else:
			_was[b] = had
	_painted()


func _say(text: String) -> void:
	_note.text = text
	_note_left = SAID if text != "" else 0.0
	_note.visible = text != ""


func _process(delta: float) -> void:
	if not on:
		return
	if game.player == null or game.character.is_dead() or (game.menu != null and game.menu.is_open):
		leave()
		return
	if _waits > 0:
		_wait_left -= delta
		if _wait_left <= 0.0:
			_waits = 0
			_say("[draw_failed]")
			_painted()
	if _note_left > 0.0:
		_note_left -= delta
		_note.visible = _note_left > 0.0
	game.view.wake()
	if game.cursor != null:
		game.cursor.visible = false
	_fit()


## The point of the world at `p` of the board (points).
func at_board(p: Vector2) -> Vector3:
	return (Vector3(cell) + Vector3(0.5, 0.5, 0.5) + Vector3(Drawings.WAYS[way]) * 0.5 + Vector3(right) * (p.x / DOTS - HALF - 0.5)
		+ Vector3(down) * (p.y / DOTS - HALF - 0.5)) * CELL


## Lays the buttons out, brings the camera so that the frame stands in the room they leave, and the grid over the surface.
func _fit() -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	size = screen
	grid.size = screen
	_ui.follow()
	var room: Vector2 = _ui.size
	var wide := room.x > room.y
	var col := Kit.fit_panel(_col, Vector2(room.x - 2.0 * EDGE, room.y - 2.0 * EDGE))
	_col.position = (Vector2(room.x - col.x - 14.0, room.y - col.y - 14.0) if wide else Vector2((room.x - col.x) * 0.5, room.y - col.y - 14.0)).floor()
	var strip := ARROW + 2.0 * GAP
	var free := Rect2(strip, strip, _col.position.x - 2.0 * strip, room.y - 2.0 * strip) if wide \
		else Rect2(EDGE, strip, room.x - 2.0 * EDGE, _col.position.y - 2.0 * strip)
	var up := _ui.scale.x
	var dots := Vector2(grid.window.size)
	var px := minf(free.size.x * up / dots.x, free.size.y * up / dots.y)
	px = minf(px, POINT_MOST * minf(screen.x, screen.y) / 1200.0)
	var view = game.view
	view.look_close(maxf(1.0, floorf(px) if px >= 3.0 else px))
	var mid := at_board(Vector2(grid.window.get_center()) if grid.window.size.x % 2 == 0 else Vector2(grid.window.position) + dots * 0.5)
	var off: Vector2 = (_ui.position + free.get_center() * up - screen * 0.5) / view.view_scale / PixelView.PIXELS_PER_UNIT
	view.free_at = mid - Vector3(PixelView.right.x, 0.0, PixelView.right.y) * off.x + Vector3(PixelView.up.x, 0.0, PixelView.up.y) * off.y
	_cut_before()
	var a: Vector2 = view.screen_of(at_board(Vector2(grid.window.position)))
	var b: Vector2 = view.screen_of(at_board(Vector2(grid.window.end)))
	grid.area = Rect2(a, b - a)
	grid.open = view.turned() and grid.area.size.x > 0.0
	grid.queue_redraw()
	_place_arrows(Rect2((a - _ui.position) / up, (b - a) / up), free, wide)
	_note.custom_minimum_size.x = minf(320.0, room.x - 2.0 * EDGE)
	_note.size = _note.get_combined_minimum_size()
	_note.position = Vector2((room.x - _note.size.x) * 0.5, _col.position.y - _note.size.y - GAP if not wide else EDGE).floor()


func _place_arrows(area: Rect2, free: Rect2, wide: bool) -> void:
	var m := area.get_center()
	var gap := ARROW * 0.5 + GAP
	var beside := wide or area.position.x - ARROW - GAP >= 0.0 and area.end.x + ARROW + GAP <= _ui.size.x
	var y := m.y if beside else area.end.y + gap
	var at := [Vector2(m.x, area.position.y - gap), Vector2(area.end.x + gap if beside else m.x + ARROW + 6.0, y), Vector2(m.x, area.end.y + gap),
		Vector2(area.position.x - gap if beside else m.x - ARROW - 6.0, y)]
	var whole := free.grow(ARROW + 2.0 * GAP)
	for i in 4:
		_arrows[i].visible = grid.open
		_arrows[i].size = Vector2(ARROW, ARROW)
		_arrows[i].position = (at[i].clamp(whole.position + Vector2.ONE * gap, whole.end - Vector2.ONE * gap) - Vector2.ONE * ARROW * 0.5).round()


## Nothing stands between the eye and the frame: the layers of the view begin right before it, from its lowest row up.
func _cut_before() -> void:
	var w := grid.window
	var low := cell + right * (w.get_center().x / DOTS - HALF) + down * ((w.end.y / DOTS - 1 if way != Drawings.TOP else w.position.y / DOTS) - HALF)
	var toward := Vector3i(roundi(-PixelView.up.x), 0, roundi(-PixelView.up.y))
	var base: Vector3i = low + toward * game.settings.layer_back()
	base.y = low.y - game.settings.layer_line() + (1 if way == Drawings.TOP else 0)
	game.chunks.desk_base = base


func _input(event: InputEvent) -> void:
	if not on or not event is InputEventKey:
		return
	if event.pressed:
		match event.physical_keycode:
			KEY_ESCAPE:
				leave()
			KEY_ENTER, KEY_KP_ENTER:
				draw_it()
			KEY_UP, KEY_W:
				_move(0)
			KEY_RIGHT, KEY_D:
				_move(1)
			KEY_DOWN, KEY_S:
				_move(2)
			KEY_LEFT, KEY_A:
				_move(3)
			KEY_Z when event.ctrl_pressed:
				grid.undo()
			KEY_Y when event.ctrl_pressed:
				grid.redo()
	get_viewport().set_input_as_handled()
