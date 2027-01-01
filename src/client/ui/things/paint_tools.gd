extends VBoxContainer
## The tools of everything drawn on a grid (user 2026-12-31: alike in every editor): the painter of canvases, rugs and
## banners (PaintWindow), the model editor (VoxelEditor), the chalk on a wall (SketchDesk). A row of tools (paint, wipe,
## fill, take a colour, line, rectangle, oval), under it the brush's width and filled shapes, what only that editor has
## (`extra`), and on the right undo | redo and clearing. Under them stand the colours, squares filled whole, the
## one picked ticked (`swatch`, `paint`): a column a colour, its light, middle and dark shade from the top (`palette`).
## `grid` is a PictureGrid or a SliceGrid: both have the tool, the brush, `solid`, `undo` and `redo`.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const ColorPick := preload("res://src/client/ui/kit/color_pick.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const PictureGrid := preload("res://src/client/ui/things/picture_grid.gd")

const ROW_H := Kit.BUTTON_H
## The widest a colour's square is, and the gap between two.
const SWATCH := 24
const SWATCH_GAP := 2
## The tools in their row: the grid's tool, its icon, its tooltip.
const TOOLS := [
	[PictureGrid.Tool.PAINT, "build_draw", "[voxel_paint]"],
	[PictureGrid.Tool.ERASE, "build_erase", "[paint_wipe]"],
	[PictureGrid.Tool.FILL, "voxel_fill", "[voxel_fill]"],
	[PictureGrid.Tool.TAKE, "voxel_take", "[voxel_take]"],
	[PictureGrid.Tool.LINE, "paint_line", "[paint_line]"],
	[PictureGrid.Tool.RECT, "paint_rect", "[paint_rect]"],
	[PictureGrid.Tool.OVAL, "paint_oval", "[paint_oval]"],
]

var grid
var tools: HBoxContainer
var brushes: HBoxContainer
var solid: Button
var undo: Button
var redo: Button
## The second row, and the tools this editor has (TOOLS less those left out).
var options: HBoxContainer
var _has: Array = []


## `clearing`: the button of the bin, made by the editor (it asks a second tap). `wipe`: the eraser's tooltip;
## `without`: tools this editor has none of; `extra`: switches of its own beside the filled shapes.
func _init(on, clearing: Button, wipe := "[paint_wipe]", without: Array = [], extra: Array = []) -> void:
	grid = on
	add_theme_constant_override("separation", 4)
	_has = TOOLS.filter(func(t: Array) -> bool: return not without.has(t[0]))
	tools = TabRow.tabs(_has.map(func(t: Array) -> Array:
		return [UiStyle.icon(t[1]), wipe if t[0] == PictureGrid.Tool.ERASE else t[2], set_tool.bind(t[0])]), ROW_H)
	for b: Button in tools.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(tools)
	options = Kit.row(4)
	var widths := []
	for w in range(1, PictureGrid.MOST_BRUSH + 1):
		widths.append([UiStyle.icon("brush_%d" % w), Lang.f("[paint_brush_n]", [w]), set_brush.bind(w)])
	brushes = TabRow.tabs(widths, ROW_H)
	options.add_child(brushes)
	solid = Kit.icon_button("paint_solid", "[paint_solid]", toggle_solid, ROW_H)
	options.add_child(solid)
	for c: Control in extra:
		options.add_child(c)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options.add_child(gap)
	var history := HBoxContainer.new()
	history.add_theme_constant_override("separation", -2)
	undo = Kit.icon_button("undo", "[undo_ctrl_z]", func() -> void: grid.undo(), ROW_H)
	redo = Kit.icon_button("redo", "[redo_ctrl_y]", func() -> void: grid.redo(), ROW_H)
	history.add_child(undo)
	history.add_child(redo)
	options.add_child(history)
	options.add_child(clearing)
	add_child(options)
	set_tool(PictureGrid.Tool.PAINT)
	set_brush(1)


func set_tool(t: int) -> void:
	grid.tool = t
	for i in _has.size():
		light(tools.get_child(i), _has[i][0] == t)


## The brush `w` points wide.
func set_brush(w: int) -> void:
	grid.brush = clampi(w, 1, PictureGrid.MOST_BRUSH)
	for i in brushes.get_child_count():
		light(brushes.get_child(i), i + 1 == grid.brush)


## Rectangles and ovals filled, or outlined only.
func toggle_solid() -> void:
	grid.solid = not grid.solid
	light(solid, grid.solid)


## Lights button `b`, its picture dark while it is lit: ink and amber are lost on amber.
static func light(b: Button, on: bool) -> void:
	TabRow.light(b, on)
	TabRow.dark_icon(b, on)


# --- The colours ---------------------------------------------------------------

## A swatch's side when `n` stand in a row `wide` across.
static func side_for(n: int, wide: float) -> int:
	return mini(SWATCH, int((wide + SWATCH_GAP) / maxi(1, n)) - SWATCH_GAP)


## A colour's square, `side` across, not painted yet (`paint`).
static func swatch(tip: String, side: int, action: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(side, side)
	b.tooltip_text = tip
	if action.is_valid():
		b.pressed.connect(action)
	return b


## Square `b` in colour `c`, dim when it is not at hand (`has`), ticked when picked (`on`).
static func paint(b: Button, c: Color, has: bool, on: bool) -> void:
	ColorPick.paint(b, c if has else c.lerp(UiStyle.DARK_INK, 0.65), on, true)


## An empty palette of `columns` colours across.
static func palette(columns: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = maxi(1, columns)
	g.add_theme_constant_override("h_separation", SWATCH_GAP)
	g.add_theme_constant_override("v_separation", SWATCH_GAP)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return g
