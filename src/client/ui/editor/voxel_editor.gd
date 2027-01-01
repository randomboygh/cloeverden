extends "res://src/client/ui/kit/window.gd"
## The voxel model editor (stage 2 item 3, step 5, the user's pick 4А): an item's model painted level by level on a
## flat grid (SliceGrid) beside its 3D picture turning (VoxelPreview). By the picture stand the level shown (up, down,
## add one, copy it up, take it out) and how wide the slice is; under the grid the tools of every editor
## (PaintTools, with a leaf switch: voxels the season tints), the colour painted with, made darker or lighter, the
## model's own colours and the palette. «Save» gives the PNG the game reads (VoxelSheet.png) to whoever opened it
## (`saved`), which writes it into one's own mod. The window takes the whole screen of a phone, upright too (user
## 2026-12-31: the model first, the tools after): upright the picture, the grid and the tools one under another, sideways
## side by side. Opened from a model field of the content editor.

const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const VoxelSheet := preload("res://src/client/ui/editor/voxel_sheet.gd")
const PaintTools := preload("res://src/client/ui/things/paint_tools.gd")
const SliceGrid := preload("res://src/client/ui/editor/slice_grid.gd")
const VoxelPreview := preload("res://src/client/ui/editor/voxel_preview.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## The game's colours to paint with, each in its light, middle and dark shade: stone from white to coal, wood and straw,
## clay, flame and metal, leaves, water and cloth.
const PALETTE := [["#f3efe4", "#d9d5c9", "#b9b5aa"], ["#b8b9bc", "#98999d", "#7b7d82"], ["#85878c", "#6c6e73", "#55565c"],
	["#4a4a50", "#38383e", "#26262b"], ["#8a6239", "#5c4128", "#3b2a1c"], ["#b48a56", "#96703f", "#75552f"],
	["#ecd6ac", "#d8b884", "#b89562"], ["#c0704a", "#a2552f", "#6b3b2a"], ["#e07a5a", "#b8443a", "#7a2a26"],
	["#eba65a", "#c98a43", "#9a6229"], ["#f3dc8a", "#e0c25a", "#b3923a"], ["#a9c95a", "#79a043", "#55782f"],
	["#6c9245", "#4d7232", "#2f4a22"], ["#8fd0bd", "#4f9d8c", "#2c665c"], ["#8fbfe0", "#4a7fb0", "#284a6e"],
	["#b394c8", "#8a5fa0", "#4a3a5e"], ["#ecc0d8", "#d9a0c0", "#a86a8c"]]
## The most of the model's own colours shown over the game's.
const OWN_COLOURS := 12
## How much «Lighter» and «Darker» change a colour.
const SHADE_STEP := 0.12
## The widest and tallest the grid grows, and the window.
const GRID_MOST := 480
const GRID_LEAST := 128
const MOST := Vector2(1000, 860)
const PREVIEW_LEAST := 72
## The columns of buttons by the 3D picture, and the tools' column sideways.
const SIDE_W := 56
const TOOLS_W := 258

## The PNG of the model to write.
signal saved(png: PackedByteArray)
signal closed

var sheet: VoxelSheet
var grid := SliceGrid.new()
var preview := VoxelPreview.new()
## Whether the sheet changed since it was saved or opened.
var unsaved := false
var _title := ""
var _ask := TwoTap.new(3.0)
var _body: BoxContainer
## The 3D picture between the level's buttons and the size's; the grid's place; the tools, the colours, «Save».
var _view: HBoxContainer
var _paint: VBoxContainer
var tools: PaintTools
var _leaf: Button
var _level: Label
var _side: Label
var _steps: Array[Button] = []
## The size's buttons: by the picture's other side upright, under the level's sideways, where the picture is narrow.
var _sizes: VBoxContainer
var _own: HBoxContainer
var _colour: Button
var _palette: GridContainer
var _swatches: Array[Button] = []
var _said: Label
var _wide := false


## The editor of `sheet`, under the title `title` (the item's name).
func _init(sheet_: VoxelSheet, title := "") -> void:
	sheet = sheet_
	_title = title
	grid.sheet = sheet
	grid.level = 0
	grid.painted.connect(_changed)
	grid.taken.connect(_taken)
	var own := sheet.colours()
	if not own.is_empty():
		grid.color = own[0]


func _ready() -> void:
	fills = true
	build("", 4)
	box.add_child(make_head(Lang.line("[voxel_title]", [_title]) if _title != "" else "[voxel_editor]", _close_asked))
	_body = BoxContainer.new()
	box.add_child(_body)
	_view = Kit.row(4)
	_body.add_child(_view)
	_level = Kit.note("", 0.0, UiStyle.INK)
	_side = Kit.note("", 0.0, UiStyle.INK)
	_view.add_child(_stepper("[voxel_level]", _level, ["go_up", "[voxel_level_up]", func() -> void: _set_level(grid.level + 1)],
		["go_down", "[voxel_level_down]", func() -> void: _set_level(grid.level - 1)]))
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_view.add_child(preview)
	_sizes = _stepper("[voxel_size]", _side, ["plus", "[voxel_wider]", func() -> void: _set_side(sheet.side + 2)],
		["minus", "[voxel_narrower]", func() -> void: _set_side(sheet.side - 2)])
	_view.add_child(_sizes)
	# The levels' own acts under the level.
	var acts := VBoxContainer.new()
	acts.add_theme_constant_override("separation", -2)
	for a: Array in [["plus", "[voxel_add_level]", add_level.bind(false)], ["copy", "[voxel_copy_up_tip]", add_level.bind(true)],
			["minus", "[voxel_remove_level]", remove_level]]:
		acts.add_child(Kit.icon_button(a[0], a[1], a[2], Kit.BUTTON_H))
	_view.get_child(0).add_child(Kit.gap(4))
	_view.get_child(0).add_child(acts)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_body.add_child(grid)
	_paint = Kit.column(4)
	_body.add_child(_paint)
	_leaf = Kit.icon_button("herb", "[voxel_leaf]", func() -> void: _set_leafy(not grid.leafy), Kit.BUTTON_H)
	tools = PaintTools.new(grid, _ask.guard(Kit.icon_button("trash", "[voxel_clear_level]", Callable(), Kit.BUTTON_H), clear_level),
		"[voxel_erase]", [], [_leaf])
	_paint.add_child(tools)
	_own = Kit.row(PaintTools.SWATCH_GAP)
	_paint.add_child(_own)
	_palette = PaintTools.palette(PALETTE.size())
	_paint.add_child(_palette)
	# The room left over «Save», which stands at the panel's bottom.
	var rest := Control.new()
	rest.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_paint.add_child(rest)
	_said = Kit.note("")
	_said.visible = false
	_paint.add_child(_said)
	_paint.add_child(Kit.accent_button("[save]", save))
	_refresh()
	show_fitted()


## A column by the 3D picture: `caption`, a button over the value and one under it ([icon, tip, action] each).
func _stepper(caption: String, value: Label, over: Array, under: Array) -> VBoxContainer:
	var col := Kit.column(2)
	col.custom_minimum_size.x = SIDE_W
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var name_ := Kit.note(caption)
	name_.autowrap_mode = TextServer.AUTOWRAP_OFF
	value.autowrap_mode = TextServer.AUTOWRAP_OFF
	for l: Label in [name_, value]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(name_)
	for part: Variant in [over, value, under]:
		if part is Label:
			col.add_child(part)
			continue
		var b := Kit.icon_button(part[0], part[1], part[2], Kit.BUTTON_H)
		_steps.append(b)
		col.add_child(b)
	return col


## The cross: with changes not saved on the second tap only.
func _close_asked() -> void:
	if not unsaved or _ask.ask(cross):
		close()


func close() -> void:
	closed.emit()
	queue_free()


func back() -> void:
	close()


func _set_side(to: int) -> void:
	if to <= VoxelSheet.SIDE_MAX and to >= VoxelSheet.SIDE_MIN and sheet.resize(to):
		_changed()


func _set_level(i: int) -> void:
	grid.level = clampi(i, 0, sheet.levels - 1)
	_refresh()


func _set_leafy(on: bool) -> void:
	grid.leafy = on
	PaintTools.light(_leaf, on)


## Clears the level shown.
func clear_level() -> void:
	if sheet.clear_level(grid.level):
		_changed()


## Puts a level above the one shown (a copy of it when `copy`) and shows it.
func add_level(copy: bool) -> void:
	if not sheet.add_level(grid.level, copy):
		say(Lang.line("[voxel_levels_most]", [VoxelSheet.LEVELS_MAX]))
		return
	grid.level += 1
	_changed()


## Takes the level shown out.
func remove_level() -> void:
	if sheet.remove_level(grid.level):
		grid.level = clampi(grid.level, 0, sheet.levels - 1)
		_changed()


func set_tool(t: int) -> void:
	tools.set_tool(t)


## Paints with `c` from now on (and as a leaf when `is_leaf`), the paint tool chosen.
func set_colour(c: Color, is_leaf: Variant = null) -> void:
	grid.color = VoxelSheet.exact(Color(c, 1.0))
	if is_leaf != null:
		_set_leafy(is_leaf)
	if grid.tool == SliceGrid.Tool.ERASE or grid.tool == SliceGrid.Tool.TAKE:
		set_tool(SliceGrid.Tool.PAINT)
	_style_swatches()


func _taken(c: Color, is_leaf: bool) -> void:
	set_colour(c, is_leaf)


## Makes the colour painted lighter (`by` > 0) or darker.
func shade_colour(by: float) -> void:
	var c := grid.color
	set_colour(c.lightened(by) if by > 0.0 else c.darkened(-by))


## The row of the model's own colours, after the one painted with and its «Darker», «Lighter»; the game's under it.
func _fill_palette(side: int) -> void:
	Kit.clear(_own)
	Kit.clear(_palette)
	_swatches.clear()
	_colour = PaintTools.swatch("", Kit.BUTTON_H, Callable())
	_colour.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_own.add_child(_colour)
	_own.add_child(TabRow.tabs([[UiStyle.icon("moon"), "[voxel_darker]", shade_colour.bind(-SHADE_STEP)],
		[UiStyle.icon("sun"), "[voxel_lighter]", shade_colour.bind(SHADE_STEP)]], Kit.BUTTON_H))
	_own.add_child(Kit.gap(0))
	var room := _paint.custom_minimum_size.x - 3 * Kit.BUTTON_H - 12
	for c in sheet.colours().slice(0, mini(OWN_COLOURS, int(room / (side + PaintTools.SWATCH_GAP)))):
		_add_swatch(_own, c, side).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# Sideways the palette stands in two halves, one under the other.
	var rows := 1 if _palette.columns == PALETTE.size() else 2
	for half in rows:
		for shade in 3:
			for i in _palette.columns:
				var at := half * _palette.columns + i
				if at < PALETTE.size():
					_add_swatch(_palette, Color(PALETTE[at][shade]), side)
				else:
					_palette.add_child(Control.new())
	_style_swatches()


func _add_swatch(to: Control, c: Color, side: int) -> Button:
	c = VoxelSheet.exact(c)
	var b := PaintTools.swatch("#" + c.to_html(false), side, set_colour.bind(c))
	b.set_meta("colour", c)
	to.add_child(b)
	_swatches.append(b)
	return b


## The square of the colour painted with is ticked, in one place only.
func _style_swatches() -> void:
	if _colour == null:
		return
	PaintTools.paint(_colour, grid.color, true, false)
	var found := false
	for b in _swatches:
		var on: bool = not found and b.get_meta("colour") == grid.color
		found = found or on
		PaintTools.paint(b, b.get_meta("colour"), true, on)


## Takes the last stroke or change back.
func undo() -> void:
	grid.undo()


## Ctrl+Z takes a change back, Ctrl+Y (or Ctrl+Shift+Z) does it again, as in the painter.
func _input(event: InputEvent) -> void:
	var e := event as InputEventKey
	if e == null or not e.pressed or e.echo or not e.ctrl_pressed or not is_visible_in_tree() or e.physical_keycode not in [KEY_Z, KEY_Y]:
		return
	get_viewport().set_input_as_handled()
	if e.physical_keycode == KEY_Y or e.shift_pressed:
		grid.redo()
	else:
		grid.undo()


## Gives the model's PNG to be written.
func save() -> void:
	if sheet.count() == 0:
		say("[voxel_empty]")
		return
	saved.emit(sheet.png())
	unsaved = false
	_ask.disarm()


## Tells under the parts what happened.
func say(text: String) -> void:
	_said.text = text
	_said.visible = text != ""
	fit()


func _changed() -> void:
	unsaved = true
	_refresh()


## Shows the sheet anew: the grid, the picture, the level and the size.
func _refresh() -> void:
	grid.queue_redraw()
	preview.show_sheet(sheet, grid.level)
	if tools == null:
		return
	_level.text = "%d/%d" % [grid.level + 1, sheet.levels]
	_side.text = str(sheet.side)
	_steps[0].disabled = grid.level >= sheet.levels - 1
	_steps[1].disabled = grid.level <= 0
	_steps[2].disabled = sheet.side >= VoxelSheet.SIDE_MAX
	_steps[3].disabled = sheet.side <= VoxelSheet.SIDE_MIN
	tools.undo.disabled = sheet.history.is_empty()
	tools.redo.disabled = sheet.future.is_empty()


## Upright (taller than wide): the 3D picture, the grid and the tools one under another, the grid as wide as the window and
## the picture all the room left over it; sideways the three side by side.
func layout(screen: Vector2) -> void:
	var out := (screen - 2 * Vector2(MARGIN, MARGIN)).min(MOST)
	_wide = screen.x > screen.y * 1.15
	if not _wide:
		out.x = minf(out.x, GRID_MOST + UiStyle.PAD.x + UiStyle.PAD.z)
	panel.custom_minimum_size = out
	var room := out - Vector2(UiStyle.PAD.x + UiStyle.PAD.z, UiStyle.PAD.y + UiStyle.PAD.w)
	room.y -= HEAD_SIDE + 4
	_body.vertical = not _wide
	_body.add_theme_constant_override("separation", 8 if _wide else 4)
	var across := float(TOOLS_W) if _wide else room.x
	var columns := ceili(PALETTE.size() / 2.0) if _wide else PALETTE.size()
	if _paint.custom_minimum_size.x != across or _palette.columns != columns or _swatches.is_empty():
		_paint.custom_minimum_size.x = across
		_palette.columns = columns
		_fill_palette(PaintTools.side_for(columns, across))
	var place: Node = _view.get_child(0) if _wide else _view
	if _sizes.get_parent() != place:
		_sizes.reparent(place, false)
	var side: float
	if _wide:
		side = clampf(minf(room.y, room.x - across - SIDE_W - 160 - 20), GRID_LEAST, GRID_MOST)
		_view.custom_minimum_size = Vector2(room.x - across - side - 16, room.y)
		_paint.custom_minimum_size.y = room.y
	else:
		_paint.custom_minimum_size.y = 0
		var left := room.y - _paint.get_combined_minimum_size().y - 8
		side = clampf(minf(room.x, left - PREVIEW_LEAST), GRID_LEAST, GRID_MOST)
		# A whole number of UI px a voxel, no bare strip round the grid.
		side = floorf(side / sheet.side) * sheet.side
		_view.custom_minimum_size = Vector2(room.x, maxf(left - side, PREVIEW_LEAST))
	grid.custom_minimum_size = Vector2(side, side)
