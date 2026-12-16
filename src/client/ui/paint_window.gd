extends "res://src/client/ui/kit/window.gd"
## The window a tap on a canvas hung on a wall opens (backlog 2в item 10, decision 210): its
## picture as a grid to paint on (PictureGrid), the tools of the voxel editor (paint, wipe,
## fill, take a colour) and «Undo», and the palette: the three shades of every dye of the game,
## a column a dye. A dye neither in the bag nor on the picture already is dim and is not taken
## (user's pick 4А): a tap tells what it is. Under it what the picture will cost (a portion of
## each dye it paints with anew, Placed.paint), «Готово» sends it through the server
## (Protocol.PAINT), «Скопировать» and «Вставить» carry a picture as text (Clipboard),
## «Закрыть» leaves it as it was. One who may not build there only looks at it. `game` is the
## Main node; it stands in Hud.sign_window, as a sign's window does.

const Items := preload("res://src/shared/content/items.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Picture := preload("res://src/shared/game/picture.gd")
const PictureGrid := preload("res://src/client/ui/picture_grid.gd")
const TabRow := preload("res://src/client/ui/tab_row.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const Clipboard := preload("res://src/client/common/clipboard.gd")

## The column's width; a shade's square in the palette, in UI px, and the gap between.
const WIDTH := Kit.WIDTH
const SWATCH := 24
const SWATCH_GAP := 2
## The tallest the grid stands, in UI px.
const GRID_MOST := 300
## Seconds a paste may wait for the clipboard.
const PASTE_WAIT := 3.0

signal closed

var game
## The canvas's north-west cell and item.
var cell: Vector3i
var item: String
var grid := PictureGrid.new()
## The picture's text when the window opened (paid for already).
var was := ""
var _palette: PackedStringArray = []
var _tools: HBoxContainer
var _swatches: Array[Button] = []
var _cost: Label
var _said: Label
var _undo: Button
var _ask := TwoTap.new(3.0)
var _paste_left := 0.0


func _init(g, e: Dictionary) -> void:
	game = g
	cell = e.cell
	item = e.item
	was = e.get("text", "")


## True when the player may paint here (build where it hangs).
func may_paint() -> bool:
	var land = game.land
	if land == null:
		return true
	return land.copy.allowed(land.copy.claim_at(cell), land.me(), "build")


func _ready() -> void:
	_palette = Picture.palette()
	grid.show_picture(Picture.size_of(item), to_palette(was), _palette)
	grid.painted.connect(_changed)
	grid.taken.connect(_taken)
	build(Lang.t(Items.title(item)), 4, WIDTH)
	grid.custom_minimum_size = _grid_size()
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(grid)
	var paints := may_paint()
	if paints:
		_tools = TabRow.tabs([
			[UiStyle.icon("build_draw"), "[voxel_paint]", set_tool.bind(PictureGrid.Tool.PAINT)],
			[UiStyle.icon("build_erase"), "[paint_wipe]", set_tool.bind(PictureGrid.Tool.ERASE)],
			[UiStyle.icon("voxel_fill"), "[voxel_fill]", set_tool.bind(PictureGrid.Tool.FILL)],
			[UiStyle.icon("voxel_take"), "[voxel_take]", set_tool.bind(PictureGrid.Tool.TAKE)],
		], Kit.BUTTON_H)
		for b: Button in _tools.get_children():
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(_tools)
		box.add_child(_palette_grid())
		_cost = Kit.note("")
		box.add_child(_cost)
	else:
		grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(Kit.note("[whoever_builds_on_this_land_paints]"))
	_said = Kit.note("")
	_said.visible = false
	box.add_child(_said)
	if paints:
		var row := Kit.row(4)
		var done := Kit.accent_button("[paint_done]", save)
		done.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(done)
		_undo = Kit.button("[editor_undo]", undo)
		_undo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(_undo)
		box.add_child(row)
		var copy_row := TabRow.split([
			[UiStyle.icon("copy"), "[copy]", copy],
			[UiStyle.icon("paste"), "[paste]", paste],
		])
		for b: Button in copy_row.get_children():
			b.custom_minimum_size.y = Kit.BUTTON_H
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(copy_row)
	var close_b := Kit.button("[close]")
	close_b.pressed.connect(func() -> void:
		if not changed() or _ask.ask(close_b):
			close())
	box.add_child(close_b)
	if paints:
		set_tool(PictureGrid.Tool.PAINT)
		_pick(_first_had())
		_changed_quietly()
	show_fitted()


## The grid's size: a point a whole number of UI px, as wide as the window lets it, no taller
## than GRID_MOST.
func _grid_size() -> Vector2:
	var s := Vector2(grid.size_points)
	var c := floorf(minf(WIDTH / s.x, GRID_MOST / s.y))
	return s * maxf(c, 4.0)


## The palette: a column a dye, its light, middle and dark shade from the top.
func _palette_grid() -> GridContainer:
	var g := GridContainer.new()
	g.columns = maxi(1, _palette.size())
	g.add_theme_constant_override("h_separation", SWATCH_GAP)
	g.add_theme_constant_override("v_separation", SWATCH_GAP)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var side := mini(SWATCH, int((WIDTH + SWATCH_GAP) / maxi(1, _palette.size())) - SWATCH_GAP)
	for shade in 3:
		for d in _palette.size():
			var p := 1 + d * 3 + shade
			var b := Button.new()
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(side, side)
			b.tooltip_text = Lang.t(Items.title(_palette[d]))
			b.pressed.connect(_pick.bind(p))
			b.set_meta("point", p)
			g.add_child(b)
			_swatches.append(b)
	_style_swatches()
	return g


func _style_swatches() -> void:
	for b in _swatches:
		var p: int = b.get_meta("point")
		var c := grid.colour_of(p)
		var has := _has(_palette[(p - 1) / 3])
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			var s := StyleBoxFlat.new()
			s.bg_color = c if has else c.lerp(UiStyle.DARK_INK, 0.65)
			s.border_color = UiStyle.ACCENT if p == grid.ink else UiStyle.DARK_INK
			s.set_border_width_all(3 if p == grid.ink else 1)
			b.add_theme_stylebox_override(state, s)


## Whether dye `dye` may be painted with: in the bag, or on the picture paid for already.
func _has(dye: String) -> bool:
	if Picture.dyes_used(item, was).has(dye):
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
		say(Lang.line("[paint_no_dye]", [Items.title(dye)]))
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
	grid.tool = t
	var buttons := _tools.get_children()
	for i in buttons.size():
		TabRow.light(buttons[i], i == t)


func undo() -> void:
	grid.undo()


## The picture in the grid as a canvas keeps it.
func picture_text() -> String:
	return Picture.write(_palette, grid.points)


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
	return picture_text() != Picture.clean(item, was)


## The dyes «Готово» takes: those the picture paints with anew.
func due() -> PackedStringArray:
	var had := Picture.dyes_used(item, was)
	var out: PackedStringArray = []
	for dye in Picture.dyes_used(item, picture_text()):
		if not had.has(dye):
			out.append(dye)
	return out


func _changed() -> void:
	_changed_quietly()


func _changed_quietly() -> void:
	if _undo != null:
		_undo.disabled = grid.history.is_empty()
	if _cost == null:
		return
	var names := PackedStringArray()
	for dye in due():
		names.append(Lang.t(Items.title(dye)))
	_cost.text = Lang.line("[paint_costs]", [", ".join(names)]) if not names.is_empty() else Lang.t("[paint_costs_nothing]")


## Tells under the grid what happened.
func say(text: String) -> void:
	_said.text = Lang.t(text)
	_said.visible = text != ""
	fit()


## «Готово»: the picture painted through the server; the window closes.
func save() -> void:
	if changed():
		game.net.request(Protocol.PAINT, [cell, picture_text()])
	close()


## «Скопировать»: the picture's text into the clipboard.
func copy() -> void:
	Clipboard.copy(picture_text())
	say("[paint_copied]")


## «Вставить»: a picture's text from the clipboard onto the grid (a stroke «Undo» takes back).
func paste() -> void:
	Clipboard.ask_paste()
	_paste_left = PASTE_WAIT


func _process(delta: float) -> void:
	if _paste_left <= 0.0:
		return
	_paste_left -= delta
	var state := Clipboard.paste_state()
	if state == Clipboard.PASTE_WAITING and _paste_left > 0.0:
		return
	_paste_left = 0.0
	var text: String = Clipboard.pasted_text() if state == Clipboard.PASTE_GOT else ""
	var p := to_palette(text.strip_edges())
	if Picture.write(_palette, p) == "":
		say("[paint_paste_none]")
		return
	grid.history.append(grid.points.duplicate())
	grid.points = p
	grid.queue_redraw()
	_changed()
	say("[paint_pasted]")


## Never types: the phone's keys stay down (Hud.typing).
func typing() -> bool:
	return false


func close() -> void:
	closed.emit()
	queue_free()


func back() -> void:
	close()
