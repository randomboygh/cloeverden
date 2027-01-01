extends "res://src/client/ui/kit/window.gd"
## The whole map: a window of the kit as large as the screen (KitWindow.fills): the title,
## where the player is and the clock along the top; everything explored so far sunk
## into it with rounded corners (the regions the minimap paints, see
## Minimap.draw_ground), the north and a scale bar on it; the buttons down the right
## (close, closer, farther, back to the player). It opens centred on the player, moves
## by dragging (a finger or the mouse), zooms by pinching, the mouse wheel or the
## buttons, and closes by the cross, Escape or M. A tap (or a click) on the map sets a
## marker there (Markers): a small window by it says where it is and how far, and picks
## its name, who sees it, its picture and its colour; a tap on a marker opens the same window to change
## it. What is changed there is a draft (`_draft`) until «Применить» (`apply`), a tap aside leaves all as it was; the bin puts
## the spot back as it was before anything was set. Shown to «Всем» a marker becomes the name of the mountain, lake or island
## it stands on (PlaceNames), and a tap on a name (LandNames) opens the window with who gave it. A sign written (Minimap.signs) shows its first line over its mark
## from SIGN_ZOOM on, and a tap on its mark shows all it says. A place discovered
## (Knowledge.places, PlaceMarks) is a light pin with its name under it; a tap on it opens
## a marker's window without the pictures: rename it, recolour it or take it off the maps. A
## marker and a place can be kept on the screen: a mark leads there (PointWay, WayMarks).

const ColorPick := preload("res://src/client/ui/kit/color_pick.gd")
const Keys := preload("res://src/client/input/keys.gd")
const Minimap := preload("res://src/client/ui/map/minimap.gd")
const MapFrame := preload("res://src/client/ui/map/map_frame.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const Markers := preload("res://src/client/game/markers.gd")
const Places := preload("res://src/shared/game/player/places.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Measure := preload("res://src/client/common/measure.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Vibration := preload("res://src/client/common/vibration.gd")
const MapLayers := preload("res://src/client/ui/map/map_layers.gd")
const PlaceNames := preload("res://src/client/game/place_names.gd")
const LandNames := preload("res://src/client/ui/map/land_names.gd")
const MapSearch := preload("res://src/client/ui/map/map_search.gd")
const Deposits := preload("res://src/client/game/deposits.gd")
const Items := preload("res://src/shared/content/items.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const PlaceMarks := preload("res://src/client/game/place_marks.gd")
const MapSpots := preload("res://src/client/ui/map/map_spots.gd")
const MapPick := preload("res://src/client/ui/map/map_pick.gd")
const SackWay := preload("res://src/client/ui/map/sack_way.gd")

## UI pixels per map pixel (a map pixel is two by two cells); below one the map
## shrinks, so a long walk fits on the screen; the closest parts the marks of things
## placed side by side.
const ZOOMS := [0.25, 0.5, 1.0, 2.0, 3.0, 4.0, 6.0, 9.0, 12.0]
## The zoom the map opens at the first time.
const FIRST_ZOOM := 3
const BUTTON := 32
## Room between the window's parts.
const GAP := 6
## Room between the map's edge and a window opened on it.
const EDGE := 2
## The radius of the map's rounded corners.
const CORNER := 5
## Mouse events this soon after a touch come from the finger (see Controls.input).
const TOUCH_MOUSE_MS := 1000
## A press that moves less than this (UI pixels) is a tap.
const TAP_SLOP := 6.0
## Seconds a finger or the mouse's left button is held still on the map to call the team there
## (a call «Сюда», Team.call_here; queue 2ж item 5); the ring that fills under it shows after
## HOLD_SHOW of them.
const Press := preload("res://src/client/common/press.gd")
const HOLD_CALL := Press.HOLD_MS / 1000.0
const HOLD_SHOW := Press.RING_MS / 1000.0
## The scale bar is no longer than this.
const SCALE_WIDTH := 72
## Room for the scale bar's number, right of it.
const SCALE_WORDS := 48
## The least zoom the markers' names show at (the open one's always), and the signs' lines.
const NAME_ZOOM := 2.0
## A deposit so many metres under the player or over them has it said in its window.
const DEEP := 3
const SIGN_ZOOM := 3.0
## Buttons in a row of the marker's window: the pictures (ICONS and none) and the colours fill their rows.
const ICON_ROW := 8
## The width of the lines said over the marker's window's buttons.
const NOTE_WIDTH := 190.0
## The widest line of what the window tells of the spot (a sign's words): as the line over it with far coordinates.
const WORDS_WIDTH := 210.0
## Who sees a marker («Кому видно»), in the order of its tabs: the player, their team, everyone.
enum { MINE, TEAM, ALL }

var minimap: Minimap
## The player's markers, set by Hud; null in a map without them.
var markers: Markers
## The Main node (where the player is, the clock); null in tools that draw the map alone.
var game
## What is known of one's own sacks, set by Hud; null in a map without them.
var sack_way: SackWay
## The column in the middle of the map, in cells.
var centre := Vector2.ZERO
var zoom_index := FIRST_ZOOM
## A finger plays, not a mouse: the hint's words (HudLayout).
var touch := false
## The marker whose window is open, -1 for a new one at _new_cell, -3 for a sign's text
## (_sign), -4 for a place discovered (_place), -5 for one's own sack (_sack_day), -6 for a name of the land (_land), -2 when
## none is.
var editing := -2
## Fingers on the map by index, and how far apart two of them were when the pinch
## last changed the zoom.
var _fingers := {}
var _pinch := 0.0
var _mouse_drag := false
## Two fingers were on the map since the last time none was: the finger left after a
## pinch does not drag the map (lifting two fingers one after the other moved it).
var _pinched := false
var _last_touch := -100000
var _last_player := Vector2i(1 << 30, 0)
## Where a press began and whether it moved past TAP_SLOP (then it is no tap).
var _press_at := Vector2.ZERO
var _moved := false
## When the press held still for a call began (Time msec), -1 for none (_hold_step); whether
## that press called already, so its lift is no tap.
var _hold_from := -1
var _held_done := false
var _new_cell := Vector2i.ZERO
var _buttons: VBoxContainer
## The zoom buttons, dimmed at the largest and the smallest zoom.
var plus: Button
var minus: Button
## The title and what is said beside it, or under it on a narrow screen.
var _head: BoxContainer
var _title: Label
var _where: Label
var _clock: Label
## The scale bar and the hint: on one line, or the hint under the bar on a narrow screen.
var _foot: BoxContainer
var _foot_room: MarginContainer
var _scale: MapFrame.Layer
var _hint: Label
## The map's sunken rectangle with its outline; it takes the presses, and every spot on the map
## (`point_of`, `tap`) is in its pixels.
var well: MapFrame.Layer
## Over the whole window, in the well's pixels: the windows opened on the map.
var _over: Control
var _ground: MapFrame.Layer
var _sky: MapFrame.Stars
var _trail: MapFrame.Layer
var _top: MapFrame.Layer
var _popup: PanelContainer
var _popup_info: Label
var _swatches: Array[Button] = []
var _remove: Button
var _name: LineEdit
## The picture buttons: none first, then Markers.ICONS in order.
var _icons: Array[Button] = []
var _sign_text: Label
## The picture of a deposit before its words in its window.
var _ore: MarginContainer
var _ore_picture: TextureRect
## «Кому видно» and its tabs (MINE, TEAM, ALL).
var _who: VBoxContainer
var _who_tabs: Array[Button] = []
## What the window says over its buttons: what «Всем» does, who gave a name, why «Применить» is off.
var _note: Label
## «Применить»: does what was changed in the window (`apply`).
var _apply: Button
## The spot of the window open as it is and as the window has it now: "name", "who", "icon", "color", "pin" each.
var _was := {}
var _draft := {}
## The sign whose text is shown ([column, text], Minimap.signs).
var _sign: Array = []
## The place discovered whose window is open ([kind, x, z] of Knowledge.places).
var _place: Array = []
## The sack whose window is open, by its last day (SackWay.ends), and the pin that keeps a mark on the screen.
var _sack_day := INF
## The name of the land whose window is open (Rules.key), and the names as the map draws them.
var _land := ""
var _land_names := LandNames.new()
var _pin: Button
## The grid of the markers' pictures (a place keeps its own).
var _icon_grid: GridContainer
## The row of colours.
var _colors: HBoxContainer
## «Идти сюда»: the body walks to the spot of the window open (MarkerWalk).
var _walk: Button
## «Переместиться сюда»: the player is put down there (the developer mode).
var _move: Button
## The colour a new marker gets when its picture or name is chosen first: the last picked.
var _last_color := 0
## The window of what the maps show (MapLayers), opened by its button down the right.
var layers: MapLayers
var _layers_button: Button
## The search (MapSearch), opened by the glass; lit, a kind of deposit is looked for (Minimap.find) and it shows all again.
var search: MapSearch
var _search_button: Button
## The deposit whose window is open (editing -7), a mark of Deposits.marks.
var _deposit := {}
## What else is marked on the map (MapSpots), the spot of them whose window is open (editing -8), what the window says of it,
## and the button of what can be done with it there.
var spots := MapSpots.new(self)
var _spot_open := {}
var _facts: Label
var _act: Button
## «Поставить метку» in the window of anything that is no marker: a new one on the same spot.
var _mark_here: Button
## The list of what lies under the finger when it is more than one (MapPick), and what each row opens.
var pick: MapPick
var _pick_opens: Array[Callable] = []
var _pick_cell := Vector2i.ZERO


func _ready() -> void:
	visible = false
	fills = true
	var row := Kit.row(GAP)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	build().add_child(row)
	var left := Kit.column(GAP)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	_head = BoxContainer.new()
	left.add_child(_head)
	_title = Kit.title("[map_n2]")
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_head.add_child(_title)
	var info := Kit.column(4)
	_head.add_child(info)
	_where = UiStyle.label("", UiStyle.INK)
	info.add_child(_where)
	_clock = UiStyle.label("", UiStyle.MUTED)
	info.add_child(_clock)
	_build_well(left)
	_foot_room = MarginContainer.new()
	_foot_room.add_theme_constant_override("margin_left", UiStyle.BAR_GAP)
	_foot_room.add_theme_constant_override("margin_bottom", UiStyle.BAR_GAP)
	left.add_child(_foot_room)
	Kit.words_edge(left)
	_foot = BoxContainer.new()
	_foot.add_theme_constant_override("separation", GAP)
	_foot_room.add_child(_foot)
	_scale = MapFrame.Layer.new(_draw_scale)
	_scale.custom_minimum_size = Vector2(SCALE_WIDTH + SCALE_WORDS, UiStyle.FONT_SIZE)
	_foot.add_child(_scale)
	_hint = UiStyle.label("", UiStyle.MUTED)
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_foot.add_child(_hint)
	_buttons = Kit.column(GAP)
	row.add_child(_buttons)
	Keys.tip(_button("close", "[close_key]", close), "[close_key]", "map")
	plus = _button("plus", "[larger]", func() -> void: zoom_by(1))
	minus = _button("minus", "[smaller]", func() -> void: zoom_by(-1))
	_button("target", "[to_the_player]", func() -> void:
		centre = Vector2(minimap.player_cell)
		_hide_popup()
		redraw())
	_search_button = _button("m_search", "[find_on_the_map]", toggle_search)
	_layers_button = _button("map_layers", "[show_on_the_map]", toggle_layers)
	_over = Control.new()
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_over)
	_build_popup()
	layers = MapLayers.new()
	layers.changed.connect(_on_layers)
	_over.add_child(layers)
	search = MapSearch.new()
	search.picked.connect(_on_found)
	search.filled.connect(_place_search)
	_over.add_child(search)
	pick = MapPick.new()
	pick.picked.connect(_on_pick)
	_over.add_child(pick)
	zoom_by(0)


## The sunken map in column `left`: its outline round it, the ground, the trail, then the marks.
func _build_well(left: Control) -> void:
	var rim := MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		rim.add_theme_constant_override("margin_" + side, 1)
	rim.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(rim)
	well = MapFrame.Layer.new(func(l: Control) -> void:
		MapFrame.round_rect(l, Rect2(Vector2.ZERO, l.size).grow(1), UiStyle.EDGE, CORNER + 1)
		MapFrame.round_rect(l, Rect2(Vector2.ZERO, l.size), Minimap.UNSEEN, CORNER))
	well.mouse_filter = Control.MOUSE_FILTER_STOP
	well.gui_input.connect(_on_well)
	well.resized.connect(_fill_well)
	rim.add_child(well)
	_ground = MapFrame.ground_layer(func(l: Control) -> void:
		minimap.draw_ground(l, Rect2(Vector2.ZERO, l.size), centre, zoom()), CORNER)
	well.add_child(_ground)
	_sky = MapFrame.Stars.new(func(l: MapFrame.Stars) -> void: l.show_sky(minimap, centre, zoom()), CORNER, true)
	well.add_child(_sky)
	# The trail (Trail) between the ground and the marks, clipped to the map's rounded rectangle as the ground is.
	_trail = MapFrame.ground_layer(func(l: Control) -> void:
		minimap.draw_trail(l, Rect2(Vector2.ZERO, l.size), centre, zoom()), CORNER, true)
	well.add_child(_trail)
	_top = MapFrame.Layer.new(_draw_top)
	well.add_child(_top)


func _fill_well() -> void:
	var all := Rect2(Vector2.ZERO, well.size)
	MapFrame.place_ground(_ground, all)
	MapFrame.place_ground(_sky, all)
	MapFrame.place_ground(_trail, all)
	_top.size = all.size
	redraw()


func _button(icon: String, tip: String, action: Callable) -> Button:
	var b := Kit.icon_button(icon, tip, action, BUTTON)
	b.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.3))
	_buttons.add_child(b)
	return b


## The window of a marker: where it is and how far, its name, who sees it, the pictures, the colours, then a bin, the walk
## there and «Применить»; or what a sign says.
func _build_popup() -> void:
	_popup = PanelContainer.new()
	_popup.add_theme_stylebox_override("panel", UiStyle.panel(UiStyle.TIGHT))
	_popup.visible = false
	_over.add_child(_popup)
	var box := Kit.words_edge(Kit.column(4))
	_popup.add_child(box)
	_popup_info = UiStyle.label("", UiStyle.MUTED)
	box.add_child(_popup_info)
	_sign_text = UiStyle.label("", UiStyle.INK)
	_sign_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_name = Kit.field("[marker_name]", 0.0, Markers.NAME_MOST)
	_name.text_changed.connect(_on_name)
	_name.text_submitted.connect(func(_t: String) -> void: _name.release_focus())
	# At the end of the name, or of what is said of one's own sack: the pin, as the craft tab's. Pinned, the marker, the
	# place or the sack has its mark on the screen (WayMarks).
	_pin = Kit.icon_button("pin", "", _toggle_pin, BUTTON - 4)
	_pin.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_sign_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ore_picture = Kit.picture(null)
	_ore = MarginContainer.new()
	_ore.add_theme_constant_override("margin_left", UiStyle.BAR_GAP)
	_ore.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_ore.add_child(_ore_picture)
	# (The words begin the line in every window but a deposit's.)
	Kit.text_room(_sign_text)
	var head := Kit.row(2)
	for c: Control in [_ore, _sign_text, _name, _pin]:
		head.add_child(c)
	box.add_child(head)
	_facts = Kit.note("", NOTE_WIDTH, UiStyle.INK)
	_facts.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(_facts)
	_act = Kit.button("", _do_act)
	_act.alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(_act)
	_who = Kit.column(4)
	_who.add_child(UiStyle.label("[seen_by]", UiStyle.MUTED))
	var tabs := TabRow.tabs([["[seen_by_me]", "[seen_by_me_about]", _pick_who.bind(MINE)],
		["[seen_by_team]", "[seen_by_team_about]", _pick_who.bind(TEAM)],
		["[seen_by_all]", "[seen_by_all_about]", _pick_who.bind(ALL)]], BUTTON - 4)
	_who.add_child(tabs)
	for b: Button in tabs.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_who_tabs.append(b)
	box.add_child(Kit.words_edge(_who))
	_icon_grid = GridContainer.new()
	_icon_grid.columns = ICON_ROW
	_icon_grid.add_theme_constant_override("h_separation", 2)
	_icon_grid.add_theme_constant_override("v_separation", 2)
	box.add_child(_icon_grid)
	for i in Markers.ICONS.size() + 1:
		var tex: Texture2D = UiStyle.icon("flag") if i == 0 else Markers.button_image(Markers.ICONS[i - 1][0], UiStyle.INK)
		var b := Kit.icon_button(tex, "[marker_no_picture]" if i == 0 else Markers.ICONS[i - 1][1], Callable(), BUTTON - 4)
		b.add_theme_constant_override("h_separation", 0)
		b.pressed.connect(_pick_icon.bind("" if i == 0 else Markers.ICONS[i - 1][0]))
		_icon_grid.add_child(b)
		_icons.append(b)
	_colors = Kit.row(2)
	box.add_child(_colors)
	for i in Markers.COLORS.size():
		var b := Kit.button("", _pick_color.bind(i), BUTTON - 4, BUTTON - 4)
		_colors.add_child(b)
		_swatches.append(b)
	_note = Kit.note("", NOTE_WIDTH)
	_note.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(_note)
	# All back as it was before anything was set, the ways there (put there at once in the developer mode), and last, on the
	# right, what the window is for: what was changed in it is done.
	var acts := Kit.row(2)
	box.add_child(acts)
	_remove = Kit.icon_button("trash", "", _remove_marker)
	acts.add_child(_remove)
	_move = Kit.icon_button("move_to", "[move_here]", _move_there)
	acts.add_child(_move)
	_mark_here = Kit.icon_button("flag", "[new_marker_here]", _new_here)
	acts.add_child(_mark_here)
	# The body walks there by itself (MarkerWalk, backlog 2к item 8), the map closed.
	_walk = Kit.icon_button("walk_to", "[walk_here]", _walk_there)
	acts.add_child(_walk)
	_apply = Kit.accent_button("[apply_changes]", apply)
	_apply.icon = UiStyle.icon("check")
	TabRow.dark_icon(_apply, true)
	# Dark as the word beside it while there is nothing to apply too.
	_apply.add_theme_color_override("icon_disabled_color", Color(UiStyle.DARK_INK, 0.6))
	_apply.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	acts.add_child(_apply)


## A picture button's frame, lit amber for the marker's own picture; little room inside.
static func _icon_box(state: String, lit: bool) -> StyleBox:
	var box := UiStyle.button(state, lit)
	box.content_margin_left = 4
	box.content_margin_right = 4
	box.content_margin_top = 3
	box.content_margin_bottom = 5
	return box


## Laid out only while it is open (`open`).
func fit() -> void:
	if not visible:
		return
	# Over the whole interface: nothing of it shows through this panel.
	panel.add_theme_stylebox_override("panel", UiStyle.solid_panel())
	super()
	# A spot on the map is known at once, not only by the end of the frame.
	_sort_now(panel)
	_over.scale = panel.scale
	_over.position = get_global_transform().affine_inverse() * well.global_position
	# The window open on it stays: a phone's keyboard comes up under a marker being named.
	if layers.visible:
		_place_layers()
	elif editing != -2:
		_place_popup(_cell_edited())
	redraw()


## Where the player is and the clock beside the title, or under it on a narrow screen; the hint
## right of the scale bar, no farther than the map, or on a line of its own under it.
func layout(screen: Vector2) -> void:
	var wide := screen.x - 2 * MARGIN - UiStyle.PAD.x - UiStyle.PAD.z
	var left := wide - BUTTON - GAP
	_update_info()
	# By the words, not the labels' sizes: a label not drawn since the language changed keeps the room of its old ones.
	var info := maxf(UiStyle.text_width(_where.text), UiStyle.text_width(_clock.text))
	_head.vertical = UiStyle.text_width(_title.text, UiStyle.FONT_SIZE_BIG) + 12 + info + 40 > left
	_head.add_theme_constant_override("separation", 2 if _head.vertical else 12)
	# In a team a long press calls it (_hold_begin).
	var in_team: bool = minimap != null and minimap.team != null and minimap.team.has_team()
	if in_team:
		_hint.text = "[a_tap_places_a_marker_a_hold_calls]" if touch else "[a_click_places_a_marker_a_hold_calls]"
	else:
		_hint.text = "[a_tap_places_a_marker]" if touch else "[a_click_places_a_marker]"
	_foot.vertical = SCALE_WIDTH + SCALE_WORDS + UiStyle.text_width(_hint.text) > left - 2 * UiStyle.BAR_GAP
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if _foot.vertical else TextServer.AUTOWRAP_OFF
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if _foot.vertical else HORIZONTAL_ALIGNMENT_RIGHT
	# Alone on its line it runs on under the buttons' column, which ends above it.
	_foot_room.add_theme_constant_override("margin_right", -BUTTON - GAP if _foot.vertical else UiStyle.BAR_GAP)


## Opens the window of what the maps show beside its button, or closes it.
func toggle_layers() -> void:
	if layers.visible:
		layers.visible = false
		return
	_hide_popup()
	pick.visible = false
	search.close()
	layers.show_hidden(minimap.hidden_kinds.keys())
	layers.visible = true
	_place_layers()


## Left of its button, as high as the button or as the window has room.
func _place_layers() -> void:
	var room := _room()
	layers.fit_in(room.y)
	var s := Kit.fit_panel(layers, room)
	var by := well.get_global_transform().affine_inverse() * _layers_button.global_position
	layers.position = _kept(Vector2(well.size.x + 1 - s.x, by.y), s)


## Opens the search beside its button, or closes it; while a kind is looked for, shows everything again.
func toggle_search() -> void:
	if minimap.find != "":
		_look_for("")
		return
	if search.visible:
		search.close()
		return
	_hide_popup()
	layers.visible = false
	pick.visible = false
	search.open(_findable())
	if not touch:
		search._field.grab_focus()


func _place_search() -> void:
	if not search.visible:
		return
	var room := _room()
	search.fit_in(minf(room.y, well.size.y - 2 * EDGE))
	var s := Kit.fit_panel(search, room)
	var by := well.get_global_transform().affine_inverse() * _search_button.global_position
	search.position = _kept(Vector2(well.size.x + 1 - s.x, by.y), s)


## All the search may find (MapSearch._all). What a player named is their words, the rest are keys.
func _findable() -> Dictionary:
	var here := Vector2(minimap.player_cell)
	var out := {"deposit": [], "marker": [], "place": [], "name": []}
	if minimap.deposits != null:
		out.deposit = MapSearch.deposit_rows(minimap.deposits.marks(), minimap.player_cell)
	for m: Dictionary in markers.list if markers != null else []:
		var name: String = m.name
		if name == "":
			name = "[marker]"
			for ic: Array in Markers.ICONS:
				if ic[0] == m.icon:
					name = ic[1]
		out.marker.append([Markers.pin_image(m.icon, Markers.COLORS[m.color][1]), name, "", here.distance_to(Vector2(m.cell)), m])
	for pl: Array in PlaceMarks.shown(minimap.knowledge, markers):
		var given: String = markers.place_name(pl) if markers != null else ""
		out.place.append([PlaceMarks.pin_image(Places.landmark(pl[0]), markers.place_color(pl) if markers != null else -1),
			given if given != "" else Places.title(pl[0]), "", here.distance_to(Vector2(pl[1], pl[2])), pl])
	for key: String in _names().given if _names() != null else {}:
		var e: Dictionary = _names().given[key]
		if minimap.knows(e.cell):
			out.name.append([PlaceNames.picture(e.kind), e.name, "", here.distance_to(Vector2(e.cell)), key])
	return out


## A row of the search was pressed: a kind of deposit is looked for, the window of anything else opens in the map's middle.
func _on_found(kind: String, what: Variant) -> void:
	search.close()
	match kind:
		"deposit":
			_look_for(what)
			return
		"marker":
			var i := markers.list.find(what)
			if i < 0:
				return
			_bring_back("markers")
			centre = Vector2(markers.list[i].cell)
			_show_popup(i)
		"place":
			_bring_back("places")
			_look_for("")
			centre = Vector2(what[1], what[2])
			_show_place(what)
		"name":
			if not _names().given.has(what):
				return
			_bring_back("names")
			centre = Vector2(_names().given[what].cell)
			_show_land(what)
	redraw()


## Marks deposit `item` alone on both maps, "" for all again: the map goes so far out that the player and the nearest are on it.
func _look_for(item: String) -> void:
	minimap.find = item
	TabRow.light(_search_button, item != "")
	TabRow.dark_icon(_search_button, item != "")
	_search_button.tooltip_text = "[show_all_on_the_map]" if item != "" else "[find_on_the_map]"
	if item != "":
		var here := Vector2(minimap.player_cell)
		var near := INF
		for m: Dictionary in minimap.deposits.marks():
			if m.item == item:
				near = minf(near, here.distance_to(Vector2(m.cell.x, m.cell.z)))
		centre = here
		while zoom_index > 0 and near / Minimap.STEP * zoom() > minf(well.size.x, well.size.y) * 0.5 - 12.0:
			zoom_by(-1)
	minimap.redraw()
	redraw()


## The deposits known changed: one gone has no window, and a kind with none left is looked for no more.
func deposits_changed() -> void:
	if editing == -7 and not minimap.deposits.marks().has(_deposit):
		_hide_popup()
	if minimap.find != "" and not minimap.deposits.marks().any(func(m: Dictionary) -> bool: return m.item == minimap.find):
		_look_for("")
	elif visible:
		_top.queue_redraw()


## Kind `kind` of MapLayers.KINDS switched off comes back: what is asked for is never opened unseen.
func _bring_back(kind: String) -> void:
	if not minimap.shows(kind):
		layers.show_hidden(minimap.hidden_kinds.keys())
		layers.set_shown(kind, true)


## The most room a window opened on the map takes: the map's width and the screen's height, which a phone's
## keyboard takes nothing from (as KitWindow.fit: the letters stay as large).
func _room() -> Vector2:
	var tall := panel.size.y
	if is_inside_tree():
		tall = maxf(tall, get_viewport_rect().size.y / Kit.up_of(well) - 2 * MARGIN)
	return Vector2(well.size.x, tall) - 2 * Vector2(EDGE, EDGE)


## The place a window `s` large takes near `at` (the well's pixels): on the map while it is lower than it, else
## over the window's other parts too, its top always in sight.
func _kept(at: Vector2, s: Vector2) -> Vector2:
	var all := well.get_global_transform().affine_inverse() * (panel.get_global_transform() * Rect2(Vector2.ZERO, panel.size))
	var low := well.size.y if s.y <= well.size.y - 2 * EDGE else all.end.y
	at.y = maxf(minf(maxf(at.y, EDGE), low - EDGE - s.y), all.position.y + EDGE)
	return Vector2(clampf(at.x, EDGE, maxf(EDGE, well.size.x - EDGE - s.x)), at.y).floor()


## The kinds the player switched off (MapLayers): taken off both maps and kept in the settings.
func _on_layers(hidden: Array) -> void:
	minimap.set_hidden(hidden)
	if game != null and game.settings != null:
		game.settings.set_map_hidden(hidden)
	redraw()


## Redraws the ground, what is drawn over it and the scale.
func redraw() -> void:
	for l: Control in [_ground, _sky, _trail, _top, _scale]:
		l.queue_redraw()


## The trail changed (Trail.changed): only its layer is drawn again, and only while the map is open.
func redraw_trail() -> void:
	if visible:
		_trail.queue_redraw()


func open() -> void:
	centre = Vector2(minimap.player_cell)
	_fingers.clear()
	_pinched = false
	visible = true
	spots.forget_gone()
	fit()


func close() -> void:
	visible = false
	_fingers.clear()
	_pinched = false
	_mouse_drag = false
	_hide_popup()
	layers.visible = false
	pick.visible = false
	search.close()


## Zooms in (`d` 1) or out (-1); with `at` (a point of the well) the column under
## it stays under it, as under the fingers of a pinch or the mouse wheel.
func zoom_by(d: int, at: Variant = null) -> void:
	var held: Vector2 = cell_at(at) if at is Vector2 else Vector2.ZERO
	zoom_index = clampi(zoom_index + d, 0, ZOOMS.size() - 1)
	if at is Vector2:
		centre += held - cell_at(at)
	plus.disabled = zoom_index == ZOOMS.size() - 1
	minus.disabled = zoom_index == 0
	_hide_popup()
	redraw()


func zoom() -> float:
	return ZOOMS[zoom_index]


func _process(_delta: float) -> void:
	if not visible:
		return
	if minimap.player_cell != _last_player or minimap.team != null and not minimap.team.calls.is_empty():
		# A call «Сюда» shown: its waves run.
		_last_player = minimap.player_cell
		_top.queue_redraw()
	_hold_step()
	_update_info()


## Where the player is (column and level) and the clock, as the corner of the game shows it.
func _update_info() -> void:
	var c := minimap.player_cell
	var where := "X %d · Y %d" % [c.x, c.y]
	var clock := ""
	if game != null and game.player != null:
		where += Lang.f("[lv_n2]", [game.player.level()])
		clock = game.hud.clock_text()
	if where != _where.text or clock != _clock.text:
		_where.text = where
		_clock.text = clock


func _pan(screen_moved: Vector2) -> void:
	centre -= screen_moved / zoom() * Minimap.STEP
	redraw()


## The column under point `p` of the well.
func cell_at(p: Vector2) -> Vector2:
	return Minimap.to_cell(p, Rect2(Vector2.ZERO, well.size), centre, zoom())


## Where column `cell` is on the well.
func point_of(cell: Vector2) -> Vector2:
	return Minimap.to_screen(cell, Rect2(Vector2.ZERO, well.size), centre, zoom())


## A press, a drag or the wheel on the map, in the well's pixels.
func _on_well(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_last_touch = Time.get_ticks_msec()
		if event.pressed:
			if _fingers.is_empty():
				_press_at = event.position
				_moved = false
				_hold_begin()
			else:
				_moved = true
				_hold_from = -1
			_fingers[event.index] = event.position
		else:
			_fingers.erase(event.index)
			_hold_from = -1
			if _fingers.is_empty() and not _moved and not _held_done:
				tap(event.position)
		_pinch = _spread()
		if _fingers.size() >= 2:
			_pinched = true
		elif _fingers.is_empty():
			_pinched = false
	elif event is InputEventScreenDrag:
		_last_touch = Time.get_ticks_msec()
		if not _fingers.has(event.index):
			# A finger whose press the map never saw (it opened under it): it counts
			# from here on, without a jump.
			_fingers[event.index] = event.position
			_moved = true
			_pinch = _spread()
			_pinched = _pinched or _fingers.size() >= 2
			well.accept_event()
			return
		var middle := _middle()
		var was: Vector2 = _fingers[event.index]
		_fingers[event.index] = event.position
		if not _moved and event.position.distance_to(_press_at) > TAP_SLOP:
			_moved = true
			_hold_from = -1
			_hide_popup()
		if _fingers.size() == 1 and _moved and not _pinched:
			# By the finger's own last place, not the event's `relative`.
			_pan(event.position - was)
		elif _fingers.size() == 2:
			# The map follows the middle of the two fingers and zooms about it, so
			# what lies under them stays there.
			_pan(_middle() - middle)
			var d := _spread()
			if _pinch > 0.0 and d > _pinch * 1.35:
				zoom_by(1, _middle())
				_pinch = d
			elif _pinch > 0.0 and d < _pinch / 1.35:
				zoom_by(-1, _middle())
				_pinch = d
	elif Time.get_ticks_msec() - _last_touch < TOUCH_MOUSE_MS:
		pass
	elif event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				_mouse_drag = event.pressed
				if event.pressed:
					_press_at = event.position
					_moved = false
					_hold_begin()
				else:
					_hold_from = -1
					if not _moved and not _held_done:
						tap(event.position)
			MOUSE_BUTTON_WHEEL_UP:
				if event.pressed:
					zoom_by(1, event.position)
			MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					zoom_by(-1, event.position)
	elif event is InputEventMouseMotion and _mouse_drag:
		if not _moved and event.position.distance_to(_press_at) > TAP_SLOP:
			_moved = true
			_hold_from = -1
			_hide_popup()
		if _moved:
			_pan(event.relative)
	well.accept_event()


## A finger lifted anywhere leaves the map's count, also when it was lifted over
## another control (else a finger long gone would still be half of the next pinch).
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not event.pressed and _fingers.has(event.index):
		_fingers.erase(event.index)
		_pinch = _spread()
		if _fingers.is_empty():
			_pinched = false


## The middle of the fingers on the map (the first two), or of the one.
func _middle() -> Vector2:
	var p: Array = _fingers.values()
	if p.is_empty():
		return Vector2.ZERO
	if p.size() == 1:
		return p[0]
	return ((p[0] as Vector2) + (p[1] as Vector2)) / 2.0


## Distance between the first two fingers on the map, 0 with fewer.
func _spread() -> float:
	if _fingers.size() < 2:
		return 0.0
	var p: Array = _fingers.values()
	return (p[0] as Vector2).distance_to(p[1])


## A press began at _press_at: held still HOLD_CALL seconds it calls the team
## there (_hold_step), only in a team and with no marker's window open.
func _hold_begin() -> void:
	_held_done = false
	var in_team: bool = minimap.team != null and minimap.team.has_team()
	_hold_from = Time.get_ticks_msec() if in_team and editing == -2 else -1


## Each frame: a press held still long enough calls the team to the column under it.
func _hold_step() -> void:
	if _hold_from < 0:
		return
	var held := (Time.get_ticks_msec() - _hold_from) / 1000.0
	if held >= HOLD_SHOW:
		_top.queue_redraw()
	if held >= HOLD_CALL:
		_hold_from = -1
		_held_done = true
		_top.queue_redraw()
		if minimap.team.call_here(Vector2i(cell_at(_press_at).floor())) and game != null:
			Vibration.buzz(game, Press.BUZZ_MS)


## A tap at `p`: closes the window open on the map, else opens that of what is marked there, or a list when it is more than
## one (MapPick), or a new marker's at that spot.
func tap(p: Vector2) -> void:
	if layers.visible or search.visible or pick.visible:
		layers.visible = false
		pick.visible = false
		search.close()
		return
	if editing != -2:
		_hide_popup()
		return
	if markers == null or not Rect2(Vector2.ZERO, well.size).has_point(p):
		return
	var ore := minimap.deposit_at(p)
	if minimap.find != "" and not ore.is_empty():
		_show_deposit(ore)
		return
	_pick_cell = Vector2i(cell_at(p).floor())
	var here := _marked_at(p, ore)
	if here.is_empty():
		_new_here()
	elif here.size() == 1:
		here[0][3].call()
	else:
		_pick_opens.assign(here.map(func(h: Array) -> Callable: return h[3]))
		pick.open(here)
		_place_pick()


## Everything marked at point `p` of the well, the topmost first: [its picture, its name, a note, what opens its window] each.
func _marked_at(p: Vector2, ore: Dictionary) -> Array:
	var out := []
	for i in range(markers.list.size() - 1 if minimap.shows("markers") else -1, -1, -1):
		var at := point_of(Vector2(markers.list[i].cell))
		var box := Rect2(at.x - 3, at.y - 13, 13, 16) if markers.list[i].icon == "" \
				else Rect2(at.x - 7, at.y - 16, 15, 17)
		if box.has_point(p):
			editing = i
			var spot := _spot()
			editing = -2
			out.append([spot[2], spot[1] if spot[1] != "" else "[marker]", "", _show_popup.bind(i)])
	var lies := _sack_at(p)
	if lies >= 0:
		out.append([ItemIcons.picture("sack"), "[your_sack]", "", _show_sack.bind(lies)])
	var pl := minimap.place_at(p, Rect2(Vector2.ZERO, well.size), centre, zoom()) if minimap.find == "" else []
	if not pl.is_empty():
		out.append([PlaceMarks.pin_image(Places.landmark(pl[0]), markers.place_color(pl)), minimap.place_name(pl), "", _show_place.bind(pl)])
	if not ore.is_empty():
		out.append([ItemIcons.of_item(ore.item), Items.title(ore.item), "", _show_deposit.bind(ore)])
	for s: Dictionary in spots.under(p):
		var said := spots.facts(s)
		out.append([s.picture, _name_of(s), said[-1] if s.kind == "thing" and said.size() > 0 and not "\n" in said[-1] else "", _show_spot.bind(s)])
	var s := minimap.sign_at(p, Rect2(Vector2.ZERO, well.size), centre, zoom())
	if not s.is_empty():
		out.append([UiStyle.icon("map_sign"), (Lang.written(s[1]) as String).get_slice("\n", 0), "", _show_sign.bind(s)])
	# A name of the land is under everything: only its words alone open it.
	var named := _land_names.at(p) if out.is_empty() else ""
	if named != "":
		out.append([null, "", "", _show_land.bind(named)])
	return out


## The name of spot `s` (MapSpots): the one the player gave the thing, else its own.
func _name_of(s: Dictionary) -> String:
	var given := markers.place_name(MapSpots.pin_of(s)) if s.kind == "thing" else ""
	return given if given != "" else s.title


func _on_pick(i: int) -> void:
	pick.visible = false
	if i < 0:
		_new_here()
	else:
		_pick_opens[i].call()


func _place_pick() -> void:
	var room := _room()
	pick.fit_in(minf(room.y, well.size.y - 2 * EDGE))
	var s := Kit.fit_panel(pick, room)
	pick.position = _kept(_beside(_pick_cell, s), s)


## Opens a new marker's window on the spot of the window open, or where the finger was (_pick_cell).
func _new_here() -> void:
	_new_cell = _cell_edited() if editing != -2 else _pick_cell
	# A new marker is never made unseen: the markers switched off come back.
	_bring_back("markers")
	_show_popup(-1)


## Opens the window of spot `s` (MapSpots).
func _show_spot(s: Dictionary) -> void:
	editing = -8
	_spot_open = s
	_begin()


## Opens the window of the player's own marker at column `cell`.
func show_marker_at(cell: Vector2i) -> void:
	for i in markers.list.size():
		if markers.list[i].cell == cell:
			_bring_back("markers")
			_show_popup(i)


func _do_act() -> void:
	var what: Array = _act.get_meta("does", [])
	if what.is_empty():
		return
	if editing == -8:
		spots.do(what[0], _spot_open)
	elif what[0] == "land":
		var claim := spots.claim_at(_cell_edited())
		close()
		game.hud.open_land({"cell": claim.center})


## Opens the window of marker `i`, or of a new one at _new_cell (-1).
func _show_popup(i: int) -> void:
	editing = i
	_begin()


## Opens a window with what sign `s` ([column, text]) says.
func _show_sign(s: Array) -> void:
	editing = -3
	_sign = s
	_begin()


## Opens the window of the name of the land `key` (Rules.key).
func _show_land(key: String) -> void:
	editing = -6
	_land = key
	_begin()


## Opens the window of deposit `m` (a mark of Deposits.marks).
func _show_deposit(m: Dictionary) -> void:
	editing = -7
	_deposit = m
	_begin()


## What the window of the deposit says: what it is, when it was seen, how far under or over the player it lies.
func _deposit_words() -> String:
	var out := Lang.t(Items.title(_deposit.item))
	if game != null and game.get("clock") != null:
		var days: int = maxi(game.clock.day - _deposit.day, 0)
		var when := Lang.t("[ago_today]") if days == 0 else Lang.t("[ago_yesterday]") if days == 1 else Lang.f("[ago_days]", [days])
		out += "\n" + Lang.f("[deposit_seen]", [when])
	if game != null and game.get("player") != null:
		var up := roundi((_deposit.cell.y - game.player.level()) * WorldData.CELL)
		if absi(up) >= DEEP:
			out += "\n" + Lang.f("[m_higher]" if up > 0 else "[m_lower]", [absi(up)])
	return out


## The names of the land known, null in a tool that draws the map alone.
func _names() -> PlaceNames:
	return game.get("place_names") if game != null else null


## The name of the land whose window is open, {} when it is gone.
func _land_of() -> Dictionary:
	return _names().given.get(_land, {}) if _names() != null else {}


## The spot of the window open as it is: `_was`.
func _stored() -> Dictionary:
	var out := {"name": "", "who": MINE, "icon": "", "color": _last_color, "pin": _pinned()}
	if editing >= 0:
		var m: Dictionary = markers.list[editing]
		out.merge({"name": m.name, "who": TEAM if m.get("shared", false) and _in_team() else MINE, "icon": m.icon, "color": m.color}, true)
	elif editing == -4:
		out.merge({"name": minimap.place_name(_place), "color": markers.place_color(_place)}, true)
	elif editing == -6:
		out.name = _land_of().get("name", "")
	elif editing == -8:
		out.name = Lang.t(_name_of(_spot_open))
	return out


func _in_team() -> bool:
	return minimap.team != null and minimap.team.has_team()


## The window of the spot `editing` says opens, nothing changed in it yet.
func _begin() -> void:
	_was = _stored()
	_draft = _was.duplicate()
	_name.set_block_signals(true)
	_name.text = _draft.name
	_name.set_block_signals(false)
	_show_draft()
	_place_popup(_cell_edited())


## The window as the draft is: the parts the spot has, what is lit, what it says and whether there is something to apply.
func _show_draft() -> void:
	var marker := editing >= -1
	var land := _land_of() if editing == -6 else {}
	var mend := not land.is_empty() and _names().may_mend(land)
	var thing: bool = editing == -8 and _spot_open.kind == "thing"
	_name.visible = marker or editing == -4 or mend or thing
	_sign_text.visible = not _name.visible or editing == -6
	_ore.visible = editing == -7 or editing == -8
	match editing:
		-3:
			_sign_text.text = Lang.written(_sign[1])
		-5:
			var i := sack_way.of_day(_sack_day)
			_sign_text.text = Lang.t("[your_sack]") + ("\n" + sack_way.facts(i) if i >= 0 else "")
		-6:
			_sign_text.text = PlaceNames.title(land) if not land.is_empty() else ""
		-7:
			_sign_text.text = _deposit_words()
			_ore_picture.texture = ItemIcons.of_item(_deposit.item)
		-8:
			_sign_text.text = Lang.t(_spot_open.title)
			_ore_picture.texture = _spot_open.picture
	# With a name to mend beside it the title would take its room: the field says it.
	if mend:
		_sign_text.visible = false
	_wrap_words()
	_who.visible = marker and (_in_team() or _names() != null)
	_who_tabs[TEAM].visible = _in_team()
	_who_tabs[ALL].visible = _names() != null
	for i in _who_tabs.size():
		TabRow.light(_who_tabs[i], _draft.who == i)
	_icon_grid.visible = marker and _draft.who != ALL
	_colors.visible = _icon_grid.visible or editing == -4
	for j in _swatches.size():
		_swatches[j].tooltip_text = Lang.capital(Markers.COLORS[j][0])
		ColorPick.paint(_swatches[j], Markers.COLORS[j][1], _draft.color == j)
	for j in _icons.size():
		var lit: bool = _draft.icon == ("" if j == 0 else Markers.ICONS[j - 1][0])
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			_icons[j].add_theme_stylebox_override(state, _icon_box(state, lit))
		TabRow.dark_icon(_icons[j], lit)
	_ore.size_flags_vertical = Control.SIZE_SHRINK_CENTER if thing else Control.SIZE_SHRINK_BEGIN
	_show_facts()
	_pin.visible = editing != -3 and markers != null and (editing != -8 or thing)
	TabRow.light(_pin, _draft.pin)
	_pin.tooltip_text = "[unpin]" if _draft.pin else "[pin_on_the_screen]"
	var why := _why_not()
	_say(why if why != "" else _about(land))
	_show_acts(why)


## What the window tells of the spot goes on to the next line where it is long (a sign may hold a whole sentence):
## in one line it made the window wider than the map, and all of it was drawn small to fit. Its height is set by hand,
## as a label wrapped anew knows its own only after it is laid out (Kit.fit_panel asks at once).
func _wrap_words() -> void:
	var wide := 0.0
	for line in _sign_text.text.split("\n"):
		wide = maxf(wide, ceilf(UiStyle.text_width(line)))
	var wraps := wide > WORDS_WIDTH
	_sign_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wraps else TextServer.AUTOWRAP_OFF
	var sides := _sign_text.get_theme_stylebox("normal").get_minimum_size().x
	_sign_text.custom_minimum_size = Vector2(WORDS_WIDTH + sides, UiStyle.text_tall([_sign_text.text], WORDS_WIDTH)) if wraps else Vector2.ZERO
	# No wider than that: stretched to the window's line over it, it would wrap in fewer lines than it has room for.
	_sign_text.size_flags_horizontal = Control.SIZE_FILL if wraps else Control.SIZE_EXPAND_FILL
	_pin.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END if wraps else Control.SIZE_FILL


## What is known of the spot (MapSpots), or of the bare ground a new marker is to stand on, and what can be done there.
func _show_facts() -> void:
	var said: Array = spots.facts(_spot_open) if editing == -8 else spots.ground(_new_cell) if editing == -1 else []
	_facts.text = "\n".join(said)
	_facts.visible = not said.is_empty()
	var can: Array = spots.acts(_spot_open) if editing == -8 else []
	if editing == -1 and game != null and game.get("land") != null and game.land.own(spots.claim_at(_new_cell)):
		can = [["land", "land", "[rights_and_colour]"]]
	_act.visible = not can.is_empty()
	if _act.visible:
		_act.icon = UiStyle.icon(can[0][1])
		_act.text = can[0][2]
		_act.set_meta("does", can[0])


## The buttons under the window: `why` is what keeps the draft from being applied.
func _show_acts(why: String) -> void:
	# A sack has only its pin, which needs no «Применить».
	_apply.visible = editing != -3 and editing != -5 and editing != -7 and (editing != -8 or _name.visible)
	_mark_here.visible = editing in [-3, -5, -7, -8]
	_apply.disabled = why != "" or editing != -1 and _draft == _was
	# Nothing of a sign, a sack or a deposit is changed: the walk is all their window does.
	_walk.text = "" if _apply.visible else "[walk_here]"
	_walk.size_flags_horizontal = Control.SIZE_FILL if _apply.visible else Control.SIZE_EXPAND_FILL
	_walk.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if _apply.visible else HORIZONTAL_ALIGNMENT_LEFT
	TabRow.light(_walk, not _apply.visible)
	TabRow.dark_icon(_walk, not _apply.visible)
	match editing:
		-3, -5:
			_remove.visible = false
		-6:
			_remove.visible = _names().hosts
			_remove.tooltip_text = "[take_the_name_off]"
		-7:
			_remove.visible = true
			_remove.tooltip_text = "[hide_the_deposit]"
		-8:
			_remove.visible = markers.place_name(MapSpots.pin_of(_spot_open)) != "" if _name.visible else false
			_remove.tooltip_text = "[own_name_back]"
		-4:
			_remove.visible = true
			_remove.tooltip_text = "[place_as_it_was]" if _place_changed() else "[hide_the_place]"
		_:
			_remove.visible = true
			_remove.tooltip_text = "[remove_the_marker]" if editing >= 0 else "[clear_the_marker]"
	_remove.disabled = editing == -1 and _draft == _was


## Whether the player gave the place whose window is open anything of their own, or is about to.
func _place_changed() -> bool:
	return _draft != _was or _was.pin or markers.place_name(_place) != "" or markers.place_color(_place) >= 0


## What keeps the draft from being applied, "" for nothing.
func _why_not() -> String:
	if _draft.who == ALL:
		return Lang.t(_names().why_not(_cell_edited(), _draft.name))
	if editing == -1 and markers.count() >= Markers.MAX:
		return Lang.f("[no_more_markers]", [Markers.MAX])
	if editing == -6 and _draft.name == "":
		return Lang.t("[write_a_name]")
	return ""


## What the window says of the name about to be given, or of the one given (`land`).
func _about(land: Dictionary) -> String:
	if _draft.who == ALL:
		return Lang.t(PlaceNames.BECOMES[_names().form_at(_cell_edited()).form.kind])
	if not land.is_empty():
		if land.by == game.link.my_id(0):
			return Lang.f("[named_by_you]", [int(land.at)])
		return Lang.f("[named_by]", [land.author, int(land.at)])
	return ""


func _say(text: String) -> void:
	_note.text = text
	_note.visible = text != ""


## The draft changed: the window shows it where it stands, no larger than its parts.
func _redraft() -> void:
	_show_draft()
	_popup.position = _kept(_popup.position, Kit.fit_panel(_popup, _room()))


## The names of the land, or what the player is at, changed.
func names_changed() -> void:
	if not visible:
		return
	if editing == -6 and _land_of().is_empty():
		_hide_popup()
	elif editing >= -1 or editing == -6:
		_redraft()
	_top.queue_redraw()


## One's own sack (an index of Character.sacks) whose picture is under point `p`, -1 for none.
func _sack_at(p: Vector2) -> int:
	if sack_way == null or not minimap.shows("sacks"):
		return -1
	for i in sack_way.lying():
		if minimap.sack_box(sack_way.cell(i), Rect2(Vector2.ZERO, well.size), centre, zoom()).grow(3).has_point(p):
			return i
	return -1


## Opens the window of one's own sack `i`: how far it lies and for how long, whether its mark stands on the screen
## (WayMarks) and the walk to it.
func _show_sack(i: int) -> void:
	editing = -5
	_sack_day = sack_way.ends(i)
	_begin()


## Whether the spot whose window is open has its mark on the screen.
func _pinned() -> bool:
	if editing == -5:
		var i := sack_way.of_day(_sack_day)
		return i >= 0 and not sack_way.is_off(i)
	if editing == -4:
		return markers.is_pinned_place(_place)
	if editing == -6:
		return not _land_of().is_empty() and markers.is_pinned_place(PlaceNames.pin_of(_land_of()))
	if editing == -8:
		return _spot_open.kind == "thing" and markers.is_pinned_place(MapSpots.pin_of(_spot_open))
	if editing == -7:
		return markers != null and markers.is_pinned_place(Deposits.pin_of(_deposit))
	return editing >= 0 and markers.list[editing].get("pinned", false)


## The pin: the spot kept on the screen, or no more when it was, at once (user 2026-12-29); the rest of the draft waits for
## «Применить». A new spot is set as the window has it, for only what is set can be kept; one about to be a name of the land
## is pinned with it. Where Markers.PINNED_MOST are kept already it says so.
func _toggle_pin() -> void:
	if not _draft.pin and editing != -5 and markers.pins_full():
		_say(Lang.f("[pinned_already]", [Markers.PINNED_MOST, Markers.PINNED_MOST]))
		_popup.position = _kept(_popup.position, Kit.fit_panel(_popup, _room()))
		return
	_draft.pin = not _draft.pin
	if editing == -1 and _draft.who != ALL:
		var i := _set_marker(_draft)
		if i < 0:
			_draft.pin = false
			return
		editing = i
		_was = _draft.duplicate()
	elif editing != -1:
		_was.pin = _draft.pin
		_keep(_draft.pin)
	_redraft()


## Keeps the spot of the window open on the screen (`on`), or no more.
func _keep(on: bool) -> void:
	match editing:
		-5:
			var i := sack_way.of_day(_sack_day)
			if i >= 0:
				sack_way.put_off(i, not on)
		-4:
			markers.pin_place(_place, on)
		-6:
			markers.pin_place(PlaceNames.pin_of(_land_of()), on)
		-7:
			markers.pin_place(Deposits.pin_of(_deposit), on)
		-8:
			markers.pin_place(MapSpots.pin_of(_spot_open), on)
		_:
			markers.pin(editing, on)


## Opens the window of place `pl` ([kind, x, z]): where it is, its name, its colour and a bin
## that gives it its own back, or takes it off the maps for good.
func _show_place(pl: Array) -> void:
	editing = -4
	_place = pl
	_begin()


## Shows the window by column `cell`, saying where it is and how far.
func _place_popup(cell: Vector2i) -> void:
	var away := Vector2(cell).distance_to(Vector2(minimap.player_cell))
	_popup_info.text = Lang.f("[x_y_s_from_you]", [cell.x, cell.y, Measure.distance(away * WorldData.CELL)])
	_move.visible = game != null and game.get("settings") != null and game.settings.testing_unlocked and game.settings.may_cheat()
	_popup.visible = true
	var s := Kit.fit_panel(_popup, _room())
	_popup.position = _kept(_beside(cell, s), s)
	_top.queue_redraw()


## Where a window `s` large goes by column `cell`: below and to the right of the spot, or over it.
func _beside(cell: Vector2i, s: Vector2) -> Vector2:
	var at := point_of(Vector2(cell)) + Vector2(8, 6)
	if at.y + s.y > well.size.y - EDGE:
		at.y = point_of(Vector2(cell)).y - 16 - s.y
	return at


## The column of the spot whose window is open.
func _cell_edited() -> Vector2i:
	match editing:
		-1:
			return _new_cell
		-3:
			return _sign[0]
		-4:
			return Vector2i(_place[1], _place[2])
		-5:
			var i := sack_way.of_day(_sack_day)
			return sack_way.cell(i) if i >= 0 else _new_cell
		-6:
			return _land_of().get("cell", _new_cell)
		-7:
			return Vector2i(_deposit.cell.x, _deposit.cell.z)
		-8:
			return _spot_open.cell
	return markers.list[editing].cell if editing < markers.list.size() else _new_cell


## The spot of the window open, what it is called and its pin, for «Идти сюда».
func _spot() -> Array:
	var cell := _cell_edited()
	match editing:
		-1:
			return [cell, "", Markers.pin_image("", Markers.COLORS[_last_color][1])]
		-3:
			return [cell, (Lang.written(_sign[1]) as String).get_slice("\n", 0).left(Markers.NAME_MOST), null]
		-4:
			return [cell, minimap.place_name(_place), null]
		-5:
			return [cell, Lang.t("[your_sack]"), null]
		-6:
			var land := _land_of()
			return [] if land.is_empty() else [cell, PlaceNames.title(land), PlaceNames.picture(land.kind)]
		-7:
			return [cell, Lang.t(Items.title(_deposit.item)), ItemIcons.of_item(_deposit.item)]
		-8:
			return [cell, Lang.t(_name_of(_spot_open)), _spot_open.picture]
	if editing >= 0 and editing < markers.list.size():
		var m: Dictionary = markers.list[editing]
		var color: Color = Markers.COLORS[m.color][1]
		var name: String = m.name
		if name == "":
			for ic: Array in Markers.ICONS:
				if ic[0] == m.icon:
					name = ic[1]
		return [cell, name, Markers.pin_image(m.icon, color)]
	return []


## «Идти сюда»: the map closes and the body walks to the spot (MarkerWalk.go_to).
func _walk_there() -> void:
	var spot := _spot()
	if spot.is_empty() or game == null or game.get("controls") == null:
		return
	var walk = game.controls.tap_walk
	if walk.go_to(spot[0], spot[1], spot[2]):
		close()


## «Переместиться сюда»: the map closes and the player is put down at the spot (Character.travel_to_column).
func _move_there() -> void:
	var spot := _spot()
	if spot.is_empty() or game == null or not game.settings.may_cheat():
		return
	close()
	var walk = game.controls.tap_walk
	walk.stop()
	game.character.travel_to_column(spot[0])


func _hide_popup() -> void:
	pick.visible = false
	if editing == -2:
		return
	editing = -2
	if _name.has_focus():
		_name.release_focus()
	_popup.visible = false
	_top.queue_redraw()


func _pick_who(who: int) -> void:
	_draft.who = who
	_redraft()


func _pick_color(color: int) -> void:
	# The colour it has tapped again gives a place its own light plate back.
	_draft.color = -1 if editing == -4 and _draft.color == color else color
	_redraft()


func _pick_icon(icon: String) -> void:
	_draft.icon = icon
	_redraft()


func _on_name(text: String) -> void:
	_draft.name = Markers.clean_name(text)
	_redraft()


## «Применить»: does what was changed in the window, and closes it.
func apply() -> void:
	if editing == -2 or _apply.disabled:
		return
	var d := _draft
	match editing:
		-4:
			markers.rename_place(_place, d.name, Lang.t(Places.title(_place[0])))
			markers.recolor_place(_place, d.color)
		-6:
			_names().mend(_land_of(), d.name)
		-8:
			markers.rename_place(MapSpots.pin_of(_spot_open), d.name, Lang.t(_spot_open.title))
		_:
			if d.who == ALL:
				_names().ask(_cell_edited(), d.name, d.pin)
			else:
				_set_marker(d)
	_hide_popup()


## The marker of the window open as draft `d` has it, set first when it is a new one; its index, -1 when there are too many.
func _set_marker(d: Dictionary) -> int:
	_last_color = d.color
	var i := markers.add(_new_cell, d.color, d.icon, d.name) if editing == -1 else editing
	if i < 0:
		return -1
	markers.rename(i, d.name)
	markers.set_icon(i, d.icon)
	if markers.list[i].color != d.color:
		markers.recolor(i, d.color)
	if d.who != _was.who:
		markers.set_shared(i, d.who == TEAM)
	markers.pin(i, d.pin)
	return i


## The bin: the spot as it was before anything was set there, at once. A marker is taken off and the window is a new spot's; a
## place discovered has its own name and look, and goes off the maps when it had them already; a name of the land is taken
## off by the server's host.
func _remove_marker() -> void:
	if editing == -4 and _place_changed():
		markers.rename_place(_place, "", "")
		markers.recolor_place(_place, -1)
		markers.pin_place(_place, false)
		_begin()
	elif editing == -4:
		markers.hide_place(_place)
		_hide_popup()
	elif editing == -8:
		markers.rename_place(MapSpots.pin_of(_spot_open), "", "")
		_begin()
	elif editing == -7:
		markers.pin_place(Deposits.pin_of(_deposit), false)
		minimap.deposits.hide(_deposit)
		_hide_popup()
	elif editing == -6:
		_names().take_off(_land_of())
		_hide_popup()
	elif editing >= -1:
		if editing >= 0:
			_new_cell = markers.list[editing].cell
			markers.remove(editing)
		editing = -1
		_begin()


## Its key opens and closes it; Escape closes the window open on it first (`back`).
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and Keys.hit(event, "map") \
			and not get_tree().paused and not game.hud.book_open():
		if visible:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()
		return
	super(event)


func back() -> void:
	if search.visible:
		search.close()
	elif layers.visible:
		layers.visible = false
	elif pick.visible:
		pick.visible = false
	elif editing != -2:
		_hide_popup()
	else:
		close()


## A bar as long as a round number of metres (or feet), with the number beside it.
func _draw_scale(l: Control) -> void:
	var pixel := WorldData.CELL * Minimap.STEP / zoom()
	var length := Measure.round_length(SCALE_WIDTH * pixel)
	var w := roundf(length[0] / pixel)
	l.draw_rect(Rect2(1, 3, w + 2, 4), UiStyle.EDGE)
	l.draw_rect(Rect2(2, 4, w, 2), UiStyle.INK)
	l.draw_rect(Rect2(2, 4, floorf(w * 0.5), 2), UiStyle.MUTED)
	l.draw_string(UiStyle.font(), Vector2(w + 9, UiStyle.FONT_SIZE), length[1],
		HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, UiStyle.MUTED)


## Over the ground: the land claimed, the marks of things placed and the sacks as pictures, the markers
## as flags, the teammates with their names, the player, the shade along the top and left of the sunken map and the
## north in its corner.
func _draw_top(l: Control) -> void:
	var rect := Rect2(Vector2.ZERO, l.size)
	minimap.draw_land(l, rect, centre, zoom())
	minimap.draw_peace(l, rect, centre, zoom())
	minimap.draw_walk(l, rect, centre, zoom())
	minimap.draw_marks(l, rect, centre, zoom(), true)
	if editing == -8:
		_draw_lit(l, rect)
	# The texts (the signs' lines, the markers' names) leave out those that would cover one drawn.
	var taken := []
	if zoom() >= SIGN_ZOOM:
		minimap.draw_signs(l, rect, centre, zoom(), taken)
	# A kind of deposit looked for lies over the markers, which stay without their names, and has no places beside it.
	var finding := minimap.find != ""
	var named := INF if finding else NAME_ZOOM
	var ore: Dictionary = _deposit if editing == -7 else {}
	if not finding:
		minimap.draw_deposits(l, rect, centre, zoom(), true, ore)
		minimap.draw_places(l, rect, centre, zoom(), true, _place if editing == -4 else [], 0.0, NAME_ZOOM, taken)
		if zoom() >= NAME_ZOOM:
			_draw_thing_names(l, rect, taken)
	minimap.draw_markers(l, rect, centre, zoom(), true, editing, 0.0, named, taken)
	minimap.draw_team_markers(l, rect, centre, zoom(), true, 0.0, named, taken)
	if finding:
		minimap.draw_deposits(l, rect, centre, zoom(), true, ore)
		minimap.draw_deposit_names(l, rect, zoom(), taken)
	_land_names.draw(l, rect, minimap, _names(), centre, zoom(), _land if editing == -6 else "", taken)
	if not finding:
		minimap.draw_deposit_names(l, rect, zoom(), taken)
	if sack_way != null:
		minimap.draw_sack_words(l, rect, centre, zoom(), sack_way.lying().map(func(i: int) -> Array:
			return [sack_way.cell(i), Lang.f("[your_sack_far]", [sack_way.far(i)])]), taken)
	minimap.draw_treasure(l, rect, centre, zoom(), 4)
	if editing == -1:
		# The spot a new marker would go.
		var s := Minimap.to_screen(Vector2(_new_cell), rect, centre, zoom())
		l.draw_rect(Rect2(s - Vector2(2, 2), Vector2(5, 5)), UiStyle.DARK_INK)
		l.draw_rect(Rect2(s - Vector2(1, 1), Vector2(3, 3)), UiStyle.ACCENT)
	if _hold_from >= 0:
		# The press held for a call: a ring filling round it.
		var held := (Time.get_ticks_msec() - _hold_from) / 1000.0
		if held >= HOLD_SHOW:
			var share := clampf((held - HOLD_SHOW) / (HOLD_CALL - HOLD_SHOW), 0.0, 1.0)
			Press.draw_ring(l, _press_at, share, UiStyle.TEAM)
	var r := 1.0 + clampi(zoom_index - 2, 0, 4)
	minimap.draw_mates(l, rect, centre, zoom(), true, r)
	minimap.draw_calls(l, rect, centre, zoom(), 2)
	minimap.draw_heres(l, rect, centre, zoom(), 2, 0.0, true)
	var p := Minimap.to_screen(Vector2(minimap.player_cell), rect, centre, zoom())
	if rect.grow(-r - 1).has_point(p):
		l.draw_rect(Rect2(p - Vector2(r + 1, r + 1), Vector2(2 * r + 3, 2 * r + 3)), UiStyle.DARK_INK)
		l.draw_rect(Rect2(p - Vector2(r, r), Vector2(2 * r + 1, 2 * r + 1)), UiStyle.ACCENT)
	l.draw_rect(Rect2(CORNER, 0, rect.size.x - 2 * CORNER, 1), UiStyle.WELL_SHADE)
	l.draw_rect(Rect2(0, CORNER, 1, rect.size.y - 2 * CORNER), UiStyle.WELL_SHADE)
	# The north: a letter under an arrow, on a dark plate in the top right corner.
	var plate := Rect2(rect.end.x - 6 - 14, 6, 14, 22)
	l.draw_rect(plate, Color(UiStyle.DARK_INK, 0.75))
	var mid := plate.position.x + 7
	for i in 4:
		l.draw_rect(Rect2(mid - i - 1, plate.position.y + 3 + i, 2 * i + 2, 1), UiStyle.ACCENT)
	l.draw_string(UiStyle.font(), Vector2(plate.position.x + 3, plate.end.y - 3), Lang.t("[n]"),
		HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, UiStyle.INK)


## The frame round the picture of the spot whose window is open.
func _draw_lit(l: Control, rect: Rect2) -> void:
	if _spot_open.kind in ["thing", "boat"]:
		var box := Minimap.picture_box(point_of(Vector2(_spot_open.cell)), _spot_open.picture, rect, _spot_open.kind == "boat")
		l.draw_rect(box.grow(1), UiStyle.ACCENT, false, 1.0)


## The names the player gave the things, under their pictures.
func _draw_thing_names(l: Control, rect: Rect2, taken: Array) -> void:
	var names := {}
	for key: String in markers.place_edits if markers != null else {}:
		if key.begins_with(MapSpots.PIN):
			names[key] = markers.place_edits[key][0]
	if names.is_empty():
		return
	for m: Array in minimap.marks:
		var p := point_of(Vector2(m[0]))
		if m.size() == 2 and rect.has_point(p):
			var name: String = names.get(Markers.place_key([MapSpots.PIN + m[1], m[0].x, m[0].y]), "")
			if name != "" and minimap.shows(Minimap.kind_of_mark(m)):
				Minimap.draw_name(l, rect, name, Vector2(p.x, p.y + 9 + UiStyle.FONT_SIZE), UiStyle.INK, taken)
