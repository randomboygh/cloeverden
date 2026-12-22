extends VBoxContainer
## The build mode's bar (BuildMode), in the hotbar's place while the mode is on: on top
## the panel of the mode in one row, one button each going round its choices: the shape
## (line, plane, square, cube) with flattening beside it, the form (a block, the slopes, stairs; a
## double tap on the ghost of a lone slope turns it, BuildMode), how high and how thick the walls are (1–4), drawing or taking off the
## blueprint joined with taking all of it off near (a second tap to confirm), on a PC the
## action button's work (building the blueprint, F; on a touch screen the big action button
## does it), and leaving the mode; under it the palette: the bag's blocks and things in one row made as the
## hotbar (its frame, cells, arrows and a finger dragging the cells along) with no hands,
## its cells in their room: as wide as the hotbar (a strip of the UI kit, SlotStrip). The chosen one is in the hand in use.
## Over the cells in the build mode a joined row of tabs (BuildPalette.FILTERS, queue 2з item 2):
## five, so the tab chosen shows its picture and name, the others their picture alone (the
## UI kit's rule past three tabs); a tab with nothing in the bag is faded. The panel shows only
## what works on the tab chosen (the user's ask, 2026-12-20): under «Blocks» everything; under a
## things' tab undo and redo, the eyedropper, drawing or erasing (no replacing) and the eraser of
## all, a fence's line or square with a fence in the hand, the floor or ceiling switch with a light
## that may hang (BuildMode.things_tab).
## `game` is the Main node, `mode` the mode the bar is of (BuildMode; FarmBar, which
## extends it, is the farming mode's bar with its own panel).

const Keys := preload("res://src/client/input/keys.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const TabRow := preload("res://src/client/ui/tab_row.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const HotbarSlot := preload("res://src/client/ui/hotbar_slot.gd")
const SlotStrip := preload("res://src/client/ui/kit/slot_strip.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const ItemIcons := preload("res://src/client/ui/item_icons.gd")
const Items := preload("res://src/shared/content/items.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Plans := preload("res://src/shared/game/plans.gd")
const Placed := preload("res://src/shared/game/placed.gd")
const Blueprints := preload("res://src/shared/content/blueprints.gd")

## The hotbar's cells, gaps and arrows (the kit's SlotStrip).
const SLOT := SlotStrip.SLOT
const GAP := SlotStrip.GAP
const ARROW := SlotStrip.ARROW
## The most cells shown: the hotbar's slots and its hands' two (eight and two, four and
## two on a portrait screen), so the palette is as wide as the hotbar.
const COLUMNS := 10
const COLUMNS_PORTRAIT := 6
## The panel's buttons, one button tall and at least as wide.
const BUTTON := 30
## The palette's coloured bottom edge (_draw_frame): as thick as the panel's dark edge.
const EDGE_WIDTH := 2
## How long the clear button waits for its second tap, s.
const CONFIRM_WAIT := 3.0
## How faded a palette tab with nothing in the bag is.
const EMPTY_TAB_FADE := 0.4
## The palette tabs' names: the kinds' (Items.CATEGORIES), but the parts of a building
## short, «Стройка» (the user's name for the tab).
const TAB_TITLES := {"building": "[building_tab]"}
## The pictures of the copy tool's tabs (the user's pick, 2026-12-22: what each kind is for at a glance): a door,
## a workbench, a boat, a gate, a lantern; the first blueprint's block when that thing is not loaded.
const COPY_TAB_ICONS := {"home": "tools:door", "work": "tools:workbench", "water": "tools:boat", "guard": "tools:gate",
	"yard": "tools:lantern"}
## The copy tool's tabs' names: the ready blueprints' kinds (Blueprints.KINDS), then the copies kept ("").
const COPY_TAB_TITLES := {"home": "[blueprints_homes]", "work": "[blueprints_work]", "water": "[blueprints_water]",
	"guard": "[blueprints_guard]", "yard": "[blueprints_yard]", "": "[blueprints_copies]"}
const SHAPES := {"line": ["build_line", "[line_wall]"], "plane": ["build_plane", "[plane_floor]"],
	"square": ["build_square", "[square_walls_around]"], "cube": ["build_cube", "[cube_floor_walls_and_ceiling]"],
	"roof": ["build_roof", "[roof_over_a_rectangle]"]}
## The roofs round the form button while the shape «roof» is chosen (BuildMode.roof_kind,
## Plans.ROOF_*: 1 a shed, 2 a gable, 3 a hipped roof).
const ROOFS := [["roof_shed", "[roof_shed]"], ["roof_gable", "[roof_gable]"], ["roof_hip", "[roof_hip]"]]
## The forms round the form button (BuildMode.form_index): a block, the filled slopes and
## stairs, then the same as bands one block thick.
const FORMS := [["form_cube", "[block_whole]"], ["form_ramp", "[slope_below]"], ["form_upper", "[slope_above]"],
	["form_stairs", "[steps]"], ["form_ramp_band", "[slope_below_band]"], ["form_upper_band", "[slope_above_band]"],
	["form_stairs_band", "[steps_band]"]]

var game
var mode
var _rows: VBoxContainer
var _row2: HBoxContainer
var _forms: HBoxContainer
var _shapes: HBoxContainer
var _sizes: HBoxContainer
var _shape: Button
var _flatten: Button
var _form: Button
var _height: Button
var _thick: Button
var _mode: Button
var _clear: Button
## The eyedropper (BuildMode.picking): the next tap on the world takes what is there.
var _pick: Button
## The copy tool (BuildMode.copying, backlog 2з item 7): its button beside the eyedropper, and while it is on its
## own group in place of the shapes, forms and sizes: turn, mirror, let the copy chosen go (asks first).
var _copy: Button
var _copy_tools: HBoxContainer
var _copy_turn: Button
var _copy_mirror: Button
var _copy_drop: Button
## The copy tool's tabs (decision 231): the ready blueprints by kind (Blueprints.KINDS), then the copies kept; shown in
## place of the palette's tabs while it is on. A ready blueprint chosen has its own group beside turn and mirror: how
## many times its middle is laid (a bridge, a wall), a button a part it may swap showing the block, its furniture.
var _copy_tabs: HBoxContainer
var _copy_tab_buttons: Array[Button] = []
var _ready_tools: HBoxContainer
var _ready_repeat: Button
var _ready_swaps: Array[Button] = []
var _ready_furnish: Button
## The block a ready blueprint's palette cell shows (the one it holds most of) and its size as drawn, by id.
var _ready_icons := {}
## A light on the floor or under the ceiling (BuildMode.set_hang_up), shown only with a light in the hand
## that may hang from a ceiling (BuildMode.hangs_on).
var _hangs: HBoxContainer
var _on_floor: Button
var _on_ceiling: Button
## Whether the forms stand in the second row (fit).
var _two := false
## Undo and redo of the blueprint (BuildMode.undo, redo), dimmed with nothing to do.
var _undo: Button
var _redo: Button
## The mode's action on a PC (the touch screen's action button, F): starts the work of the
## whole blueprint or the marks near, a second press stops it.
var _go: Button
var _palette: PanelContainer
## The palette's tabs (the build mode only; null in the farming mode): «Blocks» apart, then
## the things' tabs joined (the user's ask, 2026-12-20: the blocks' tab parted from the rest,
## as the hand works on blocks or on things), and their buttons, one per BuildPalette.FILTERS
## key, in order.
var _tabs: HBoxContainer
var _tab_buttons: Array[Button] = []
## The palette's cells between their arrows (the kit's SlotStrip, as the hotbar's).
var strip
var slots: Array = []
## The items on the palette and how many cells fit.
var items: Array[String] = []
var column_count := 8
## The clear button asks first (the kit's TwoTap), lit as the tabs are.
var _asks := TwoTap.new(CONFIRM_WAIT)


func _init(g, m = null) -> void:
	game = g
	mode = m if m != null else g.build
	add_theme_constant_override("separation", 4)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The groups of buttons in a row; on a narrow screen the forms go to a second row
	# over it (fit).
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 4)
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rows)
	_row2 = _row()
	_rows.add_child(_row2)
	var panel := _row()
	_rows.add_child(panel)
	_make_panel(panel)
	_palette = PanelContainer.new()
	_palette.mouse_filter = Control.MOUSE_FILTER_STOP
	var box := UiStyle.panel()
	for side in ["left", "top", "right", "bottom"]:
		box.set("content_margin_" + side, 4)
	_palette.add_theme_stylebox_override("panel", box)
	# As wide as its cells, as the hotbar: the clock goes under its right end (right_edge).
	_palette.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_palette)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	_palette.add_child(column)
	if mode == g.build:
		_make_tabs(column)
	strip = SlotStrip.new()
	strip.scrolled.connect(refresh)
	column.add_child(strip)
	_palette.draw.connect(_draw_frame)
	_asks.paint = _light_clear
	mode.changed.connect(refresh)
	game.character.state_changed.connect(_refresh_later)


## The mode's buttons in row `panel`.
func _make_panel(panel: HBoxContainer) -> void:
	# Floor or ceiling for a light (user's pick 2026-12-20: the camera never shows a ceiling's underside).
	_hangs = TabRow.split([
		[UiStyle.icon("light_floor"), "[light_on_the_floor]", func() -> void: game.build.set_hang_up(false)],
		[UiStyle.icon("light_ceiling"), "[light_under_the_ceiling]", func() -> void: game.build.set_hang_up(true)],
	])
	_on_floor = _hangs.get_child(0)
	_on_ceiling = _hangs.get_child(1)
	_on_floor.custom_minimum_size = Vector2(BUTTON, BUTTON)
	_on_ceiling.custom_minimum_size = Vector2(BUTTON, BUTTON)
	# First in the panel: shown under the «Light» tab only, where the shapes, forms and sizes
	# are not.
	panel.add_child(_hangs)
	var shapes := TabRow.split([
		[UiStyle.icon("build_line"), "", func() -> void: game.build.next_kind()],
		[UiStyle.icon("build_flatten"), "[level_the_ground_cut_what]",
			func() -> void: game.build.set_kind("flatten")],
	])
	_shape = shapes.get_child(0)
	_flatten = shapes.get_child(1)
	_shapes = shapes
	panel.add_child(shapes)
	# No turn button (the user's pick, 2026-11-26): a lone slope rises away from the
	# player, a double tap on its ghost turns it, the key Y the next ones.
	_forms = TabRow.split([
		[UiStyle.icon("form_cube"), "", func() -> void: game.build.next_form()],
	])
	_form = _forms.get_child(0)
	panel.add_child(_forms)
	_height = _cycle("build_height", "[height]", func() -> void: game.build.next_height())
	_thick = _cycle("build_thick", "[wall_thickness]", func() -> void: game.build.next_thick())
	var sizes := TabRow.split([])
	sizes.add_child(_height)
	sizes.add_child(_thick)
	_sizes = sizes
	panel.add_child(sizes)
	_copy_tools = TabRow.split([
		[UiStyle.icon("copy_turn"), "[turn_the_copy_a_quarter]", func() -> void: game.build.turn_copy()],
		[UiStyle.icon("copy_mirror"), "[mirror_the_copy]", func() -> void: game.build.mirror_copy()],
		[UiStyle.icon("trash"), "[forget_this_copy_press_twice]", _tap_drop],
	])
	_copy_turn = _copy_tools.get_child(0)
	_copy_mirror = _copy_tools.get_child(1)
	_copy_drop = _copy_tools.get_child(2)
	panel.add_child(_copy_tools)
	_ready_tools = TabRow.split([])
	_ready_repeat = _cycle("build_thick", "[stretch_the_blueprint]", func() -> void: game.build.next_repeats())
	_ready_tools.add_child(_ready_repeat)
	for i in 2:
		var swap := TabRow.icon_button(UiStyle.icon("all"), "[swap_the_blueprint_block]", func() -> void: _tap_swap(i))
		_ready_swaps.append(swap)
		_ready_tools.add_child(swap)
	_ready_furnish = TabRow.icon_button(UiStyle.icon("all"), "[lay_the_furniture_too]", func() -> void: game.build.toggle_furnish())
	_ready_tools.add_child(_ready_furnish)
	panel.add_child(_ready_tools)
	# Undo and redo of the blueprint, beside the eraser (the user's pick, 2026-11-26, 2А).
	var history := TabRow.split([
		[UiStyle.icon("undo"), "[undo_ctrl_z]", func() -> void: game.build.undo()],
		[UiStyle.icon("redo"), "[redo_ctrl_y]", func() -> void: game.build.redo()],
	])
	_undo = history.get_child(0)
	_redo = history.get_child(1)
	panel.add_child(history)
	# The eyedropper beside the eraser (the user's pick, 2026-11-26, 1А).
	# The copy tool beside it (the user's pick, 2026-12-21: with the drawing tools).
	var marks := TabRow.split([
		[UiStyle.icon("build_pick"), "", func() -> void: game.build.set_picking(not game.build.picking)],
		[UiStyle.icon("build_copy"), "[copy_a_building_draw_a_box]", func() -> void: game.build.set_copying(not game.build.copying())],
		[UiStyle.icon("build_draw"), "", func() -> void: game.build.next_mode()],
		[UiStyle.icon("trash"), "[remove_all_blueprints_nearby_press]", _tap_clear],
	])
	_pick = marks.get_child(0)
	_copy = marks.get_child(1)
	_mode = marks.get_child(2)
	_clear = marks.get_child(3)
	panel.add_child(marks)
	_add_go(panel)
	var leave := TabRow.icon_button(UiStyle.icon("close"), "[leave_build_mode_key]", func() -> void: game.build.leave())
	Keys.tip(leave, "[leave_build_mode_key]", "leave_mode")
	panel.add_child(leave)
	for b: Button in [_shape, _flatten, _form, _undo, _redo, _pick, _copy, _mode, _clear, leave, _copy_turn, _copy_mirror,
			_copy_drop, _ready_swaps[0], _ready_swaps[1], _ready_furnish]:
		b.custom_minimum_size = Vector2(BUTTON, BUTTON)
	if big():
		_regroup(panel, history, marks, leave)


## Whether the bar is the touch screen's: larger buttons, the lesser ones in the list «More».
static func big() -> bool:
	return OS.get_environment("UI_BAR") != ""


## A button of the touch screen's bar, and a row of its list «More», UI pixels.
const BIG := 40

static var _twice := {}


## Picture `t` twice as large (the touch screen's buttons).
static func twice(t: Texture2D) -> Texture2D:
	if t == null or OS.get_environment("UI_ICON2") == "":
		return t
	var key := t.get_instance_id()
	if not _twice.has(key):
		var img := UiStyle.image_of(t)
		img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
		_twice[key] = ImageTexture.create_from_image(img)
		_twice[_twice[key].get_instance_id()] = _twice[key]
	return _twice[key]


func _enlarge() -> void:
	for b: Button in [_shape, _form, _undo, _mode, _more, _copy_turn, _copy_mirror, _copy_drop, _on_floor, _on_ceiling, _leave,
			_ready_swaps[0], _ready_swaps[1], _ready_furnish, _ready_repeat]:
		b.icon = twice(b.icon)
	for b: Button in _tab_buttons + _copy_tab_buttons:
		if b.icon != null and b.icon.get_width() <= 18:
			b.icon = twice(b.icon)
	# The bar's width follows the mode, so it is placed anew (the fault of today: it is not).
	var now := get_combined_minimum_size()
	if now != _placed:
		_placed = now
		game.hud._place.call_deferred()

var _placed := Vector2.ZERO
var _leave: Button

var _more: Button
var _more_list: PanelContainer
var _more_rows: GridContainer


## The touch screen's bar: the shape, the form and the height joined, drawing or erasing with undo, «More», leaving; the
## rest of the buttons are the rows of the list «More», with their names.
func _regroup(panel: HBoxContainer, history: HBoxContainer, marks: HBoxContainer, leave: Button) -> void:
	_forms.remove_child(_form)
	_sizes.remove_child(_height)
	_shapes.add_child(_form)
	_shapes.add_child(_height)
	marks.remove_child(_mode)
	history.add_child(_mode)
	history.move_child(_mode, 0)
	var keep := Control.new()
	keep.visible = false
	panel.add_child(keep)
	for c: Control in [_flatten, _thick, _redo, _pick, _copy, _clear]:
		c.get_parent().remove_child(c)
		keep.add_child(c)
	for c: Control in [_forms, _sizes, marks]:
		c.visible = false
	_leave = leave
	_more = TabRow.icon_button(UiStyle.icon("more"), "Ещё", func() -> void: _open_more(not _more_list.visible))
	panel.add_child(_more)
	panel.move_child(_more, leave.get_index())
	for b: Button in [_shape, _form, _height, _undo, _mode, leave, _more, _copy_turn, _copy_mirror, _copy_drop, _ready_repeat,
			_ready_swaps[0], _ready_swaps[1], _ready_furnish, _on_floor, _on_ceiling]:
		b.custom_minimum_size = Vector2(BIG, BIG)
	_more_list = PanelContainer.new()
	_more_list.add_theme_stylebox_override("panel", UiStyle.panel(Vector4(4, 4, 4, 4)))
	_more_list.top_level = true
	_more_list.visible = false
	_more_rows = GridContainer.new()
	_more_rows.add_theme_constant_override("h_separation", 4)
	_more_rows.add_theme_constant_override("v_separation", 0)
	_more_list.add_child(_more_rows)
	add_child(_more_list)


func _open_more(on: bool) -> void:
	_more_list.visible = on
	TabRow.light(_more, on)
	if on:
		_fill_more()


func _fill_more() -> void:
	for c in _more_rows.get_children():
		_more_rows.remove_child(c)
		c.queue_free()
	var b = game.build
	var things: bool = b.things_tab()
	var rows := []
	# On a screen on its side two columns, so the list hides less of what is built.
	_more_rows.columns = 1 if game.hud.portrait else 2
	if not things and not b.copying():
		rows.append([_flatten, "Выровнять землю", b.kind == "flatten"])
		rows.append([_thick, "Толщина стен: %d" % b.thick, false])
	rows.append([_pick, "Пипетка", b.picking])
	rows.append([_copy, "Копия постройки", b.copying()])
	rows.append([_redo, "Вернуть отменённое", false])
	rows.append([_clear, "Убрать чертежи рядом", false])
	for r: Array in rows:
		var from: Button = r[0]
		var row := Button.new()
		row.focus_mode = Control.FOCUS_NONE
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.custom_minimum_size = Vector2(0, BIG)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.text = r[1]
		var tex := TextureRect.new()
		tex.texture = twice(from.icon if from.icon != null else UiStyle.centred(UiStyle.icon("build_thick")))
		tex.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tex.position = Vector2(4, 0)
		tex.size = Vector2(28, BIG)
		tex.modulate.a = 0.4 if from.disabled else 1.0
		row.add_child(tex)
		row.disabled = from.disabled
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			var box: StyleBox = UiStyle.slot(true) if r[2] or state == "pressed" else StyleBoxEmpty.new()
			box.content_margin_left = 40
			box.content_margin_right = 10
			row.add_theme_stylebox_override(state, box)
		var ink: Color = UiStyle.ACCENT if r[2] else UiStyle.DANGER if from == _clear else UiStyle.INK
		for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			row.add_theme_color_override(c, ink)
		if from == _clear:
			tex.modulate = UiStyle.DANGER
		row.pressed.connect(func() -> void:
			from.pressed.emit()
			_open_more(from == _thick))
		_more_rows.add_child(row)
	_more_list.reset_size()
	_place_more.call_deferred()


func _place_more() -> void:
	_more_list.reset_size()
	var k: float = _more.get_global_transform().get_scale().x
	_more_list.scale = Vector2(k, k)
	var at := _more.get_global_rect()
	_more_list.global_position = Vector2(at.end.x - _more_list.size.x * k + 0.0, at.position.y - (_more_list.size.y + 4) * k)


## The palette's tabs over its cells, into `column`: one button tall, joined (the UI kit's
## tab rows), each showing the picture of the first item of its kind (as the bag's and the
## craft tab's kinds do; set by _show_tabs: the blocks' pictures are not drawn yet here).
func _make_tabs(column: VBoxContainer) -> void:
	var parts := []
	for k: String in mode.FILTERS:
		parts.append([UiStyle.icon("all"), _tab_title(k), func() -> void: mode.set_filter(k)])
	_tabs = HBoxContainer.new()
	# As far apart as the panel's groups of buttons (_row).
	_tabs.add_theme_constant_override("separation", 6)
	for group: Array in [parts.slice(0, 1), parts.slice(1)]:
		var row := TabRow.tabs(group, BIG if big() else BUTTON)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_tabs.add_child(row)
		for b: Button in row.get_children():
			_tab_buttons.append(b)
	# The blocks' tab only as wide as it needs: the things' group takes the rest.
	_tabs.get_child(0).size_flags_horizontal = Control.SIZE_FILL
	column.add_child(_tabs)
	var copy_parts := []
	for k: String in Blueprints.KINDS + [""]:
		copy_parts.append([UiStyle.icon("build_copy"), COPY_TAB_TITLES[k], func() -> void: game.build.set_copy_tab(k)])
	_copy_tabs = TabRow.tabs(copy_parts, BIG if big() else BUTTON)
	for b: Button in _copy_tabs.get_children():
		_copy_tab_buttons.append(b)
	column.add_child(_copy_tabs)


## The name of palette tab `k`.
static func _tab_title(k: String) -> String:
	return TAB_TITLES.get(k, Items.CATEGORIES.get(k, ""))


## Shows the palette's tabs anew: the chosen one lit with its name, an empty one faded.
## The tabs share the row (as wide as the cells), the chosen one as wide as its name needs.
func _show_tabs() -> void:
	if _tabs == null:
		return
	# The copy tool's palette has tabs of its own: the ready blueprints' kinds, the copies kept.
	_tabs.visible = not game.build.copying()
	_copy_tabs.visible = game.build.copying()
	if game.build.copying():
		_show_copy_tabs()
		return
	var keys: Array = mode.FILTERS
	for i in keys.size():
		var b: Button = _tab_buttons[i]
		if not b.get_meta("drawn", false):
			var first := Items.of_category(keys[i])
			var pic: Texture2D = ItemIcons.of_item(first) if first != "" else null
			if pic != null:
				b.icon = UiStyle.centred(pic)
				b.set_meta("drawn", true)
		var on: bool = keys[i] == mode.filter
		b.text = _tab_title(keys[i]) if on else ""
		b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT if on else HORIZONTAL_ALIGNMENT_CENTER
		b.custom_minimum_size.x = BUTTON
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not b.has_meta("lit") or b.get_meta("lit") != on:
			TabRow.light(b, on)
			b.set_meta("lit", on)
		b.modulate.a = 1.0 if on or mode.tab_has(keys[i]) else EMPTY_TAB_FADE


## Shows the copy tool's tabs anew: the chosen one lit with its name, each with its picture (COPY_TAB_ICONS; the
## copies' tab its own).
func _show_copy_tabs() -> void:
	var keys: Array = Blueprints.KINDS + [""]
	for i in keys.size():
		var b: Button = _copy_tab_buttons[i]
		if not b.get_meta("drawn", false) and keys[i] != "":
			var list := Blueprints.of_kind(keys[i])
			var own: String = COPY_TAB_ICONS.get(keys[i], "")
			var pic: Texture2D = ItemIcons.of_item(own) if Items.has(own) else null
			if pic == null and not list.is_empty():
				pic = ItemIcons.of_item(_ready_icon(list[0]))
			if pic != null:
				b.icon = UiStyle.centred(pic)
				b.set_meta("drawn", true)
		var on: bool = keys[i] == game.build.copy_tab
		b.text = COPY_TAB_TITLES[keys[i]] if on else ""
		b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT if on else HORIZONTAL_ALIGNMENT_CENTER
		b.custom_minimum_size.x = BUTTON
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not b.has_meta("lit") or b.get_meta("lit") != on:
			TabRow.light(b, on)
			b.set_meta("lit", on)
		b.modulate.a = 1.0 if on or keys[i] == "" or not Blueprints.of_kind(keys[i]).is_empty() else EMPTY_TAB_FADE


## The block ready blueprint `r` holds most of (its palette cell's and its tab's picture).
func _ready_icon(r: Dictionary) -> String:
	if not _ready_icons.has(r.id):
		var copy := Plans.ready_copy(r)
		_ready_icons[r.id] = [_main_block(copy), copy.size]
	return _ready_icons[r.id][0]


## The swap button `i` of the ready blueprint chosen was tapped: its part laid of the next block it may be.
func _tap_swap(i: int) -> void:
	var parts := _swap_parts()
	if i < parts.size():
		game.build.next_swap(parts[i])


## The parts the ready blueprint chosen may swap (at most two shown), in name order.
func _swap_parts() -> Array:
	var parts: Array = game.build.ready_record().get("swap", {}).keys()
	parts.sort()
	return parts.slice(0, _ready_swaps.size())


## The action button of the panel (`_go`) into row `panel`: shown on a PC only (`_show_go`).
func _add_go(panel: HBoxContainer) -> void:
	_go = TabRow.icon_button(UiStyle.icon("go"), "", func() -> void: mode.toggle_auto())
	# Its tips name the action key (Keys.tip).
	_go.set_meta(Keys.TIP, "act")
	_go.custom_minimum_size = Vector2(BUTTON, BUTTON)
	panel.add_child(_go)


## The tip of the action button.
func _go_tip() -> String:
	return "[build_the_whole_blueprint_nearby]"


## Shows the action button anew: a PC only, a picture alone (the tip names it), lit with
## «Остановить» while the work goes on.
func _show_go() -> void:
	_go.visible = not game.hud.touch
	var working: bool = mode.auto
	_go.icon = UiStyle.centred(UiStyle.icon("halt" if working else "go"))
	_go.tooltip_text = "[stop_key]" if working else _go_tip()
	TabRow.light(_go, working)


func _row() -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## A button showing a picture and a number side by side in its middle, a tap going round
## the number (`_number` sets it).
func _cycle(icon: String, tip: String, action: Callable) -> Button:
	var b := TabRow.small_button("", action)
	b.tooltip_text = tip
	b.custom_minimum_size = Vector2(BUTTON, BUTTON)
	# Over the button's inner area, as the other buttons' pictures are (its frame's margins).
	var box := HBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_top = 4
	box.offset_bottom = -6
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	var pic := TextureRect.new()
	pic.texture = UiStyle.centred(UiStyle.icon(icon))
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(pic)
	var number := Label.new()
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	number.add_theme_color_override("font_color", UiStyle.INK)
	number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(number)
	return b


## Sets the number of a `_cycle` button and whether it can be tapped.
func _number(b: Button, n: int, off: bool) -> void:
	var box: HBoxContainer = b.get_child(0)
	(box.get_child(1) as Label).text = str(n)
	b.disabled = off
	box.modulate.a = 0.4 if off else 1.0
	b.custom_minimum_size.x = maxf(BIG if big() else BUTTON, box.get_combined_minimum_size().x + 8)


## The clear button: the first tap lights it red and asks for a second within
## CONFIRM_WAIT, which takes the blueprints off.
func _tap_clear() -> void:
	if _asks.ask(_clear):
		mode.clear()
		return
	game.hud.toast(_clear_ask())


## The copy tool's trash: the first tap lights it red, a second within CONFIRM_WAIT lets the copy chosen go.
func _tap_drop() -> void:
	if _asks.ask(_copy_drop):
		game.build.drop_copy()
		return
	game.hud.toast("[press_again_to_forget_this_copy]")


## What the clear button asks on its first tap.
func _clear_ask() -> String:
	return "[press_again_to_remove_all]"


## Lights the clear button red while it waits for its second tap.
func _light_clear(b: Button, on: bool) -> void:
	TabRow.light(b, on, on)


## The width the palette takes with `columns` of the big cells.
static func width_for(columns: int) -> float:
	return 8 + 2 * (ARROW + GAP) + columns * (SLOT + GAP) - GAP


## Lays the palette out for `width` UI px: as many cells as fit between the arrows, as
## many as the hotbar's room holds at most (COLUMNS, COLUMNS_PORTRAIT on a portrait screen).
## Where the mode's buttons are wider than that even with the forms in a row of their own (a
## large interface on a phone held upright), the whole bar is drawn smaller (Kit.shrink).
func fit(width: float, portrait := false) -> void:
	scale = Vector2.ONE * Kit.shrink(_least_width(), width, Kit.up_of(get_parent() as CanvasItem))
	width /= scale.x
	var fixed := 8 + 2 * (ARROW + GAP)
	column_count = clampi(floori((width - fixed + GAP) / (SLOT + GAP)), 1, COLUMNS_PORTRAIT if portrait else COLUMNS)
	_show_go()
	# The forms in the row of the other buttons when they all fit across, else over it.
	var one: HBoxContainer = _rows.get_child(1)
	var across := 0.0
	for g: Control in one.get_children() + _row2.get_children():
		# Measured as under «Blocks», the widest tab: the action button not shown (a touch screen)
		# takes no room, the floor or ceiling switch (the «Light» tab's) none either.
		if g != _hangs and (g.visible or g != _go):
			across += g.get_combined_minimum_size().x + 6
	var two := across - 6 > width
	var home: HBoxContainer = _row2 if two else one
	var wide := _wide_group()
	if wide != null and wide.get_parent() != home:
		wide.get_parent().remove_child(wide)
		home.add_child(wide)
		if home == one:
			home.move_child(wide, _shapes.get_index() + 1)
	_two = two
	_row2.visible = two and wide != null and wide.visible
	refresh()


## The least width of the mode's buttons: as under «Blocks», the widest tab, the forms in a row of their own.
func _least_width() -> float:
	var w := 0.0
	for g: Control in _rows.get_child(1).get_children():
		if g not in [_wide_group(), _hangs, _copy_tools, _ready_tools] and (g.visible or g != _go):
			w += g.get_combined_minimum_size().x + 6
	return w - 6


## The forms' buttons (moved to a second row on a narrow screen by fit), null for none.
func _wide_group() -> Control:
	return _forms


var _due := false


func _refresh_later() -> void:
	if not _due and visible:
		_due = true
		refresh.call_deferred()


## Shows the mode's state and the palette anew.
func refresh() -> void:
	_due = false
	_show_panel()
	_show_tabs()
	_show_palette()
	_palette.queue_redraw()


## The palette's bottom edge (EDGE_WIDTH), solid, in the colour of the action button in this mode
## (UiStyle.ACTION_LOOKS; the user's ask, 2026-12-10; dotted with a thing chosen until the tabs
## took the setting «Blocks and things apart» over, 2026-12-20).
func _draw_frame() -> void:
	var colour: Color = UiStyle.ACTION_LOOKS[_look()][0]
	# Only the bottom edge in the mode's colour, no frame round it (user's pick 2026-12-21).
	_palette.draw_rect(Rect2(0.0, _palette.size.y - EDGE_WIDTH, _palette.size.x, EDGE_WIDTH), colour)


## The mode's index in UiStyle.ACTION_LOOKS: 1 the build mode, 2 the farming mode.
func _look() -> int:
	return 1 if mode == game.build else 2


## Shows the mode's buttons anew.
func _show_panel() -> void:
	var b = game.build
	# Under a things' tab only what works on things (things_tab): a fence keeps its shapes.
	var things: bool = b.things_tab()
	var fence: bool = things and Plans.is_fence(b.chosen())
	var copying: bool = b.copying()
	_shapes.visible = (not things or fence) and not copying
	_flatten.visible = not things
	_forms.visible = not things and not copying
	_sizes.visible = not things and not copying
	if _more != null:
		_forms.visible = false
		_sizes.visible = false
		_form.visible = not things
		_height.visible = not things
		if _more_list.visible:
			_fill_more()
	_copy_tools.visible = copying
	TabRow.light(_copy, copying)
	_dim(_copy_turn, b.copied().is_empty())
	_dim(_copy_mirror, b.copied().is_empty())
	_dim(_copy_drop, b.copied().is_empty())
	_copy_drop.visible = not b.ready_tab()
	_show_ready_tools()
	TabRow.light(_copy_mirror, b.copy_mirror)
	_light_clear(_copy_drop, _asks.armed == _copy_drop)
	var shape: Array = SHAPES.get(b.fence_kind() if fence else b.shape, SHAPES["line"])
	_shape.icon = UiStyle.centred(UiStyle.icon(shape[0]))
	_shape.tooltip_text = Lang.f("[press_for_the_next_shape]", [shape[1]])
	TabRow.light(_shape, b.kind != "flatten" or things)
	TabRow.light(_flatten, b.kind == "flatten")
	# A room is of cubes: no slopes or stairs for it.
	var formed: bool = b.forms_drawn()
	var roofed: bool = b.kind == "roof" and not things
	_form.icon = UiStyle.centred(UiStyle.icon(FORMS[b.form_index() if formed else 0][0]))
	_form.tooltip_text = Lang.f("[press_for_the_next_form]", [FORMS[b.form_index()][1]]) \
		+ ("\n" + Lang.f("[double_tap_a_slopes_blueprint_to]", [Keys.names("build_turn")]) if b.form != 0 else "") if formed \
		else "[slopes_and_stairs_are_drawn_by]"
	if roofed:
		# The form button goes round the roofs; a roof rises as its width asks, of one thickness.
		var roof: Array = ROOFS[clampi(b.roof_kind, 1, ROOFS.size()) - 1]
		_form.icon = UiStyle.centred(UiStyle.icon(roof[0]))
		_form.tooltip_text = Lang.f("[press_for_the_next_roof]", [roof[1], Keys.names("build_turn")])
	_form.disabled = not formed and not roofed
	# A plane is as many levels as its height and has no walls to thicken.
	_number(_height, b.height, b.kind in ["flatten", "roof"] or b.road())
	_number(_thick, b.thick, b.kind in ["plane", "flatten", "roof"])
	_height.tooltip_text = Lang.f("[height_floor_walls_cube_with]", [
		b.heights.plane, b.heights.line, b.heights.cube])
	# Drawing → erasing → replacing the material (the user's pick, 2026-11-26).
	_mode.icon = UiStyle.centred(UiStyle.icon("build_replace" if b.replacing else "build_erase" if b.erasing
		else "build_draw"))
	_mode.tooltip_text = "[replacing_the_material_press_to]" if b.replacing else "[erasing_the_blueprint_press_to]" \
		if b.erasing else "[drawing_the_blueprint_press_to]"
	TabRow.light(_mode, b.erasing or b.replacing, b.erasing)
	_pick.tooltip_text = "[tap_a_block_or_a_thing_to]" if b.picking else "[eyedropper_takes_a_block_or_a]"
	TabRow.light(_pick, b.picking)
	_light_clear(_clear, _asks.armed == _clear)
	_dim(_undo, b.undos == 0)
	_dim(_redo, b.redos == 0)
	_hangs.visible = Placed.is_light_item(b.chosen()) and Placed.hangs_on(b.chosen(), Placed.HANG_CEILING)
	TabRow.light(_on_floor, not b.hang_up)
	TabRow.light(_on_ceiling, b.hang_up)
	_row2.visible = _two and _forms.visible
	if _more != null:
		_row2.visible = false
		_enlarge()
	_show_go()


## Dims the picture of button `b` with nothing to do, and lets it not be pressed.
static func _dim(b: Button, off: bool) -> void:
	b.disabled = off
	b.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.35))


## Shows the ready blueprint's group (_ready_tools): its stretch, the blocks of the parts it may swap, its furniture.
func _show_ready_tools() -> void:
	var b = game.build
	var r: Dictionary = b.ready_record() if b.copying() else {}
	_ready_tools.visible = not r.is_empty()
	if r.is_empty():
		return
	_ready_repeat.visible = Blueprints.period(r) > 0
	_number(_ready_repeat, b.ready_repeats, false)
	var parts := _swap_parts()
	for i in _ready_swaps.size():
		var swap := _ready_swaps[i]
		swap.visible = i < parts.size()
		if swap.visible:
			var item: String = b.ready_part(parts[i])
			var pic: Texture2D = ItemIcons.of_item(item)
			if pic != null:
				swap.icon = UiStyle.centred(pic)
			swap.tooltip_text = Lang.t("[swap_the_blueprint_block]") + "\n" + Lang.t(Items.title(item))
	var extras: Array = r.get("extras", [])
	_ready_furnish.visible = not extras.is_empty()
	if not extras.is_empty():
		var pic: Texture2D = ItemIcons.of_item(extras[0].item)
		if pic != null:
			_ready_furnish.icon = UiStyle.centred(pic)
		TabRow.light(_ready_furnish, b.ready_furnish)


## Shows the palette anew: the mode's items, the chosen one marked.
func _show_palette() -> void:
	var b = mode
	if b == game.build and b.copying():
		_show_copies()
		return
	items = b.palette()
	# Every cell of the width, empty ones where the bag has less.
	var shown := column_count
	strip.set_counts(items.size(), shown)
	while slots.size() < shown:
		var s = HotbarSlot.new(SLOT)
		s.on_release = true
		var k := slots.size()
		s.pressed.connect(func() -> void: _tap(k))
		strip.cells.add_child(s)
		slots.append(s)
	var inv = game.character.inventory
	var held: String = b.chosen()
	var need: Dictionary = b.need() if b.has_method("need") else {}
	for i in slots.size():
		var s = slots[i]
		s.visible = i < shown
		if i >= shown:
			continue
		var at: int = strip.first + i
		var id: String = items[at] if at < items.size() else ""
		s.texture = ItemIcons.of_item(id) if id != "" else null
		# A block counts the chests near too (BuildMode.have: the blueprint is built from them).
		var in_bag: int = inv.count(id) if id != "" else 0
		var count: int = in_bag
		if id != "" and b.has_method("have"):
			count = b.have(id)
		var needed: int = need.get(id, 0)
		# What the bag has bottom right, what the blueprint near needs top left: always pale as
		# the bag's count (the user's pick, 2026-11-26: a shortage shows by the ghosts' red tint).
		s.number = "×%d" % count if count > 1 or (needed > 0 and count == 0) else ""
		s.tag = str(needed) if needed > 0 else ""
		s.tag_color = UiStyle.INK
		s.inactive = id != "" and in_bag == 0
		s.selected = id != "" and id == held
		s.tooltip_text = Lang.t(Items.title(id)) if id != "" else ""
		if needed > 0:
			s.tooltip_text += "\n" + Lang.f("[the_blueprint_near_needs_the_bag_has]" if count == in_bag \
				else "[the_blueprint_near_needs_the_bag_and_chests_have]", [needed, count])
	if items.is_empty():
		slots[0].tooltip_text = _nothing()


## The copy tool's palette (BuildMode.copies): the first cell a frame, to take a new copy, then each copy kept, the
## newest first, by the picture of its commonest block and its number; the one chosen marked.
func _show_copies() -> void:
	var b = game.build
	if b.ready_tab():
		_show_ready()
		return
	items = []
	var shown := column_count
	strip.set_counts(b.copies.size() + 1, shown)
	while slots.size() < shown:
		var s = HotbarSlot.new(SLOT)
		s.on_release = true
		var k := slots.size()
		s.pressed.connect(func() -> void: _tap(k))
		strip.cells.add_child(s)
		slots.append(s)
	for i in slots.size():
		var s = slots[i]
		s.visible = i < shown
		var at: int = strip.first + i
		s.tag = ""
		s.number = ""
		s.inactive = false
		if at == 0:
			s.texture = UiStyle.icon("copy_select")
			s.selected = b.copy_index < 0
			s.tooltip_text = "[take_a_new_copy_draw_a_box]"
		elif at <= b.copies.size():
			var copy: Dictionary = b.copies[at - 1]
			s.texture = ItemIcons.of_item(_main_block(copy))
			s.tag = str(at)
			s.tag_color = UiStyle.INK
			s.number = "×%d" % copy.blocks.size()
			s.selected = b.copy_index == at - 1
			s.tooltip_text = Lang.line("[copy_n_blocks_things]", [at, copy.blocks.size(), copy.things.size()])
		else:
			s.texture = null
			s.selected = false
			s.tooltip_text = ""


## The copy tool's palette under a ready blueprints' tab (decision 231): each blueprint of its kind by the picture
## of its block, its level of the building skill top left; one not opened yet faded, the one chosen marked.
func _show_ready() -> void:
	var b = game.build
	items = []
	var list: Array = b.ready_list()
	var shown := column_count
	strip.set_counts(list.size(), shown)
	while slots.size() < shown:
		var s = HotbarSlot.new(SLOT)
		s.on_release = true
		var k := slots.size()
		s.pressed.connect(func() -> void: _tap(k))
		strip.cells.add_child(s)
		slots.append(s)
	for i in slots.size():
		var s = slots[i]
		s.visible = i < shown
		var at: int = strip.first + i
		s.number = ""
		if at < list.size():
			var r: Dictionary = list[at]
			var open: bool = b.ready_open(r)
			s.texture = ItemIcons.of_item(_ready_icon(r))
			s.tag = str(r.level)
			s.tag_color = UiStyle.INK
			s.inactive = not open
			s.selected = r.id == b.ready_id
			var size: Vector3i = _ready_icons[r.id][1]
			s.tooltip_text = Lang.t(r.title) + "\n" + Lang.f("[blueprint_size_and_level]", [size.x, size.z, size.y,
				r.level])
			if not open:
				s.tooltip_text += "\n" + Lang.f("[opens_at_building_n]", [r.level])
		else:
			s.texture = null
			s.tag = ""
			s.inactive = false
			s.selected = false
			s.tooltip_text = ""


## The block copy `copy` holds most of (its picture on the palette), a thing's when it has no blocks.
static func _main_block(copy: Dictionary) -> String:
	var counts := {}
	for e: Array in copy.blocks:
		counts[e[1]] = counts.get(e[1], 0) + 1
	var best := ""
	for id: String in counts:
		if best == "" or counts[id] > counts[best]:
			best = id
	if best == "" and not copy.things.is_empty():
		best = copy.things[0][0]
	return best


## The tip of the empty palette.
func _nothing() -> String:
	return "[nothing_to_build_no_blocks]" if mode.filter == "blocks" or mode != game.build else "[nothing_to_build_no_items]"


## Slot `k` shown was tapped: its item into the hand.
func _tap(k: int) -> void:
	var at: int = strip.first + k
	if mode == game.build and game.build.copying() and game.build.ready_tab():
		# A ready blueprint chosen, when opened.
		var list: Array = game.build.ready_list()
		if at < list.size():
			if game.build.ready_open(list[at]):
				game.build.choose_ready(list[at].id)
				# Its name and size said (a touch screen shows no tooltip).
				var size: Vector3i = _ready_icons[list[at].id][1] if _ready_icons.has(list[at].id) else Vector3i.ONE
				game.hud.toast(Lang.t(list[at].title) + " · " + Lang.f("[blueprint_size_and_level]", [size.x, size.z, size.y,
					list[at].level]))
			else:
				game.hud.toast(Lang.f("[opens_at_building_n]", [list[at].level]))
		return
	if mode == game.build and game.build.copying():
		# The first cell takes a new copy, the others choose a copy kept.
		if at <= game.build.copy_count():
			game.build.choose_copy(at - 1)
		return
	if at < items.size():
		mode.choose(items[at])


## The x of the palette's right edge in the bar (the clock goes under it).
func right_edge() -> float:
	return (_palette.position.x + _palette.size.x) * scale.x
