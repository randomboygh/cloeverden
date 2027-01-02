extends "res://src/client/ui/hud/hud_menus.gd"
## The game screen interface (plan/design/ui.md): clock, level cutaway, statistics and
## menu buttons, hotbar with both hands, joystick and action buttons on touch screens,
## key hints with a mouse, short messages, the hover hint, the pause menu, the
## character's state (VitalsPanel), what the body goes through (BodyFeedback) and the
## bag (InventoryWindow).
##
## The root is scaled by a whole number so one UI pixel is one pixel of the world, and
## the layout follows the shape of the screen: wide, tablet-like and portrait screens
## place the hotbar beside or above the touch controls. When the slots do not all fit
## (portrait shows four), arrows on both sides and a finger dragged along them scroll
## a slot at a time. A tab on the hotbar shows how many of the bag's slots are taken
## and its load; the minimap sits under the buttons in the corner with the level
## buttons on its left and the camera cross under it, each of them hidden and the map
## sized by the settings (set_corner).

const PixelView := preload("res://src/client/common/pixel_view.gd")
const UiLight := preload("res://src/client/common/ui_light.gd")
const GlintLines := preload("res://src/client/common/glint_lines.gd")
const PerfPanel := preload("res://src/client/ui/debug/perf_panel.gd")
const TouchStick := preload("res://src/client/input/touch/touch_stick.gd")
const StickZone := preload("res://src/client/input/touch/stick_zone.gd")
const TouchButton := preload("res://src/client/input/touch/touch_button.gd")
const Warmth := preload("res://src/shared/game/player/warmth.gd")
const HotbarSnow := preload("res://src/client/ui/hud/hotbar_snow.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Measure := preload("res://src/client/common/measure.gd")
const LevelUp := preload("res://src/client/ui/hud/level_up.gd")
const FindShows := preload("res://src/client/ui/book/find_shows.gd")
const Haptics := preload("res://src/client/ui/hud/haptics.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Body := preload("res://src/shared/game/player/body.gd")
const HereMarks := preload("res://src/client/ui/map/here_marks.gd")
const BeastMarks := preload("res://src/client/ui/map/beast_marks.gd")
const ChestMarks := preload("res://src/client/ui/bag/chest_marks.gd")
const WayMarks := preload("res://src/client/ui/map/way_marks.gd")
const PointWay := preload("res://src/client/ui/map/point_way.gd")
const ChoreWay := preload("res://src/client/ui/map/chore_way.gd")
const Places := preload("res://src/shared/game/player/places.gd")
const Peace := preload("res://src/shared/game/people/peace.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")
const Vessels := preload("res://src/shared/game/placed/vessels.gd")
const HudFade := preload("res://src/client/ui/hud/hud_fade.gd")
const CodeReminder := preload("res://src/client/ui/character/code_reminder.gd")
const FirstDay := preload("res://src/client/game/first_day.gd")
const KnownBiomes := preload("res://src/client/game/known_biomes.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
## The camera cross: the width of its arms at the sides and the height of those above
## and below, and the middle (the view as text).
const DPAD_SIDE := 22
const DPAD_MIDDLE := Vector2(38, 30)

## The team's calls «Сюда» drawn over the world (HereMarks).
var here_marks: Control
## The beasts the player's tame bird warns of (BeastMarks).
var beast_marks: Control
## The marks on the way to one's own sacks and to the points of the map kept on the screen (WayMarks).
var way_marks: Control
## The interface left alone: the buttons fade, then the always-on screen (the setting `fade_hud`, HudFade).
var fader: HudFade


func _ready() -> void:
	theme = UiStyle.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	messages = MessageLog.new(game)
	# Under the rest of the interface.
	feedback = BodyFeedback.new(game)
	add_child(feedback)
	add_child(LevelUp.new(game))
	finds = FindShows.new(game)
	add_child(finds)
	add_child(Haptics.new(game))
	# Under every button and window: a tap on them does not wake the sleeper (SleepScreen).
	sleep = SleepScreen.new(game)
	add_child(sleep)
	_build_left()
	_build_top()
	_build_level()
	minimap = Minimap.new()
	add_child(minimap)
	_build_camera()
	_build_map()
	_build_hotbar()
	_build_touch()
	_build_windows()
	_build_menu()
	_update_hands()
	fader = HudFade.new(self)
	add_child(fader)
	cards = EntryCards.new(self)
	add_child(cards)
	add_child(CodeReminder.new(self))
	late = LateNotices.new(self)
	add_child(late)
	GlintLines.set_screen([_left] + fader.parts(), fader.others(), [vitals])


## Who sleeps on the server (Protocol.SLEEPERS), for the sleeper's screen.
func take_sleepers(list: Array) -> void:
	sleep.take_sleepers(list)


## The column on the left: the clock with the wind, the state (VitalsPanel) with
## «поесть, попить, поспать» on its tiles (QuickNeeds), the toasts and the server's notices; and the statistics panel.
func _build_left() -> void:
	_left = VBoxContainer.new()
	_left.add_theme_constant_override("separation", 6)
	_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_left)
	var clock := _panel(self)
	clock_panel = clock
	# A tap on the clock or the state does not reach the world under them.
	clock.mouse_filter = Control.MOUSE_FILTER_STOP
	# Under the hotbar: kept thin.
	clock.add_theme_stylebox_override("panel", UiStyle.panel(Vector4(5, 4, 5, 4)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	clock.add_child(row)
	_clock_icon = TextureRect.new()
	_clock_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_clock_icon.custom_minimum_size = Vector2(UiStyle.ICON_SIDE, UiStyle.ICON_SIDE)
	row.add_child(_clock_icon)
	_wind = Control.new()
	_wind.custom_minimum_size = Vector2(11, 11)
	_wind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wind.draw.connect(_draw_wind)
	row.add_child(_wind)
	_clock = UiStyle.label()
	row.add_child(_clock)
	link_mark = LinkMark.new()
	link_mark.visible = false
	row.add_child(link_mark)
	clock.gui_input.connect(_on_clock_input)
	# The state in a box of its own, hidden in a duel (_fit_state).
	var state := HBoxContainer.new()
	state.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left.add_child(state)
	vitals = VitalsPanel.new()
	state.add_child(vitals)
	vitals.mouse_filter = Control.MOUSE_FILTER_STOP
	vitals.gui_input.connect(_on_vitals_input)
	quick = QuickNeeds.new(game, vitals)
	quick.host = self
	vitals.over_tiles(quick)
	# What it shows changes with the body's needs, and so does its width.
	vitals.minimum_size_changed.connect(_fit_state)
	vitals.visibility_changed.connect(_fit_state)
	walk_panel = WalkPanel.new(game)
	_left.add_child(walk_panel)
	work_panel = WorkPanel.new(game)
	_left.add_child(work_panel)
	pilot_panel = PilotPanel.new(game)
	_left.add_child(pilot_panel)
	pinned = PinnedRecipe.new(game)
	_left.add_child(pinned)
	pinned.opened.connect(open_craft_at)
	pinned.unpinned.connect(pin_recipe.bind(""))
	pinned_errands = PinnedErrands.new(game)
	_left.add_child(pinned_errands)
	pinned_errands.opened.connect(open_chores)
	next_step = NextStep.new(game)
	next_step.waits = _hints_wait
	_left.add_child(next_step)
	next_step.crafting.connect(open_craft_at)
	next_step.article.connect(open_first_day)
	next_step.put_off.connect(_put_hints_off)
	# Over the whole top of the interface, which moves down under it.
	perf = game.perf if game != null and game.get("perf") != null else PerfPanel.new()
	perf.visible = false
	add_child(perf)
	perf.resized.connect(_place_top)
	perf.stalled.connect(offer_report)
	perf.opened.connect(open_stats)
	# The toasts in a list of their own over the room the column keeps for them under the state (the list
	# closes up as the oldest fades away), and the server's notices to its host under them in the same room.
	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Drawn over the windows and their shade (the bag, the settings, the pause menu):
	# a toast is seen whatever is open; taps go through it to the window.
	area.z_index = TOASTS_Z
	_left.add_child(area)
	toasts = FadingList.new()
	_server_notes = FadingList.new()
	for list: FadingList in [toasts, _server_notes]:
		area.add_child(list)
		list.minimum_size_changed.connect(_fit_lists)
		list.child_entered_tree.connect(_place_toasts.unbind(1))
	area.item_rect_changed.connect(_on_lists_moved)


## The buttons along the top: statistics, testing, chat, gestures, the knowledge book, the bag and the menu.
func _build_top() -> void:
	top_row = ButtonLines.new()
	add_child(top_row)
	stats_button = _icon_button(top_row, "chart", "[statistics]", toggle_stats)
	stats_button.visible = game.settings.value("stats_button")
	_test_button = _icon_button(top_row, "flask", "[testing]", toggle_test)
	_test_button.visible = game.settings.testing_here()
	_chat_button = _icon_button(top_row, "chat", "[chat_key]", func() -> void: chat.toggle(not touch))
	Keys.tip(_chat_button, "[chat_key]", "chat")
	_gesture_button = _icon_button(top_row, "gesture", "[gestures_key]", toggle_gestures)
	Keys.tip(_gesture_button, "[gestures_key]", "gestures")
	_chat_button.visible = social(game.settings.value("solo_social"))
	_gesture_button.visible = _chat_button.visible
	game.land.changed.connect(_show_land)
	game.land.entered.connect(_on_land_entered)
	game.land.settled.connect(_on_settled)
	game.land.painting_toggled.connect(_on_painting_toggled)
	game.land.peace_crossed.connect(_on_peace_crossed)
	game.team.shield_changed.connect(_on_shield_changed)
	book_button = _icon_button(top_row, "book", "[knowledge_book_key]", open_book)
	Keys.tip(book_button, "[knowledge_book_key]", "book")
	_bag_button = _icon_button(top_row, "backpack", "[character_bag_and_crafting]", func() -> void:
		if not outfits.took_press():
			toggle_bag())
	menu_button = _icon_button(top_row, "menu", "[menu]", toggle_menu)


## The level buttons in a column beside the minimap, as tall as it.
func _build_level() -> void:
	level_box = BoxContainer.new()
	level_box.vertical = true
	level_box.add_theme_constant_override("separation", 2)
	add_child(level_box)
	var up := _icon_button(level_box, "up", "[level_up]", func() -> void: game.chunks.shift_cut(1))
	# The level itself is a button: a tap on a chosen cut returns to the player's level.
	_level_label = Button.new()
	_level_label.focus_mode = Control.FOCUS_NONE
	_level_label.custom_minimum_size = Vector2(LEVEL_WIDTH, LEVEL_MIDDLE)
	_level_label.tooltip_text = "[back_to_the_players_level]"
	_level_label.pressed.connect(func() -> void: game.chunks.reset_view_level())
	level_box.add_child(_level_label)
	_level_text = _fixed_label(_level_label)
	var down := _icon_button(level_box, "down", "[level_down]", func() -> void: game.chunks.shift_cut(-1))
	for b in [up, down]:
		b.custom_minimum_size = Vector2(LEVEL_WIDTH, LEVEL_ARROW)
	_level_up = up
	_level_down = down
	for b: Button in [up, _level_label, down]:
		_see_through(b)
		# A press keeps the folded column open a while longer.
		b.button_down.connect(open_level)
	# Folded («Interface → Level and cut»), one button showing the level opens the column.
	level_fold = Button.new()
	level_fold.focus_mode = Control.FOCUS_NONE
	level_fold.custom_minimum_size = Vector2(LEVEL_WIDTH, LEVEL_MIDDLE)
	level_fold.tooltip_text = "[level_and_cut]"
	level_fold.pressed.connect(open_level)
	add_child(level_fold)
	_level_fold_text = _fixed_label(level_fold)
	_see_through(level_fold)
	_show_level()


## The camera buttons as a cross under the minimap: turn at the sides, tilt above and
## below, the view in the middle (a tap puts it back), the photo mode over the right turn;
## folded (set_cross), one button showing the view opens it, the photo mode's button right of it
## (or alone with the cross hidden; «Photo mode button», show_photo_button).
func _build_camera() -> void:
	camera_box = GridContainer.new()
	camera_box.columns = 3
	camera_box.add_theme_constant_override("h_separation", 2)
	camera_box.add_theme_constant_override("v_separation", 2)
	add_child(camera_box)
	var pad := func() -> void:
		var c := Control.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		camera_box.add_child(c)
	pad.call()
	var tilt_up := _icon_button(camera_box, "tilt_up", "[tilt_the_camera_steeper]", func() -> void: game.view.tilt_by(1))
	# The corner over the right turn: the photo mode (PhotoMode; user 2026-12-19).
	# Hidden by the setting, it turns see-through and takes no tap, so the corner keeps its room.
	photo_cross = _icon_button(camera_box, "photo", "[photo_mode]", open_photo)
	photo_cross.custom_minimum_size = Vector2(DPAD_SIDE, DPAD_SIDE)
	# Held, a turn button turns the camera on smoothly (see CameraRig.hold_turn).
	# Each shows the arrow of the other side: the way the camera goes round, the world
	# turning under it the other way (2026-11-02).
	var turn_left := _icon_button(camera_box, "turn_right", "[turn_the_world_left_hold]", Callable())
	camera_reset = Button.new()
	camera_reset.focus_mode = Control.FOCUS_NONE
	camera_reset.custom_minimum_size = Vector2(DPAD_MIDDLE.x, DPAD_MIDDLE.y)
	camera_reset.tooltip_text = "[put_the_camera_back_as]"
	camera_reset.pressed.connect(func() -> void: game.view.reset_turn())
	camera_box.add_child(camera_reset)
	camera_label = _fixed_label(camera_reset)
	# The letters a pixel closer, so «315°» fits inside the frame of the middle and the
	# cross stays as wide as the minimap.
	var tight := FontVariation.new()
	tight.base_font = UiStyle.font()
	tight.spacing_glyph = -1
	camera_label.add_theme_font_override("font", tight)
	var turn_right := _icon_button(camera_box, "turn_left", "[turn_the_world_right_hold]", Callable())
	for side: Array in [[turn_left, -1], [turn_right, 1]]:
		var dir: int = side[1]
		side[0].button_down.connect(func() -> void: game.view.hold_turn(dir))
		side[0].button_up.connect(func() -> void: game.view.release_turn(dir))
	pad.call()
	var tilt_down := _icon_button(camera_box, "tilt_down", "[tilt_the_camera_lower]", func() -> void: game.view.tilt_by(-1))
	pad.call()
	for b: Button in [tilt_up, tilt_down]:
		b.custom_minimum_size = Vector2(DPAD_MIDDLE.x, DPAD_SIDE)
	for b: Button in [turn_left, turn_right]:
		b.custom_minimum_size = Vector2(DPAD_SIDE, DPAD_MIDDLE.y)
	for b: Button in [tilt_up, turn_left, turn_right, tilt_down, camera_reset, photo_cross]:
		_see_through(b)
		# A press keeps the folded cross open a while longer.
		b.button_down.connect(open_cross)
	camera_fold = Button.new()
	camera_fold.focus_mode = Control.FOCUS_NONE
	camera_fold.custom_minimum_size = DPAD_MIDDLE
	camera_fold.tooltip_text = "[camera_buttons]"
	camera_fold.pressed.connect(open_cross)
	add_child(camera_fold)
	_fold_label = _fixed_label(camera_fold)
	_fold_label.add_theme_font_override("font", tight)
	_see_through(camera_fold)
	# The photo mode beside the folded cross, as tall as it (user 2026-12-21).
	photo_side = _icon_button(self, "photo", "[photo_mode]", open_photo)
	photo_side.custom_minimum_size = Vector2(DPAD_MIDDLE.y, DPAD_MIDDLE.y)
	_see_through(photo_side)
	_show_cross()


## The kinds the maps leave out (the setting `map_hidden`, comma-separated ids of MapLayers.KINDS).
func set_map_hidden(text: String) -> void:
	if minimap == null:
		return
	minimap.set_hidden(MapView.MapLayers.parse(text))
	if map_view != null:
		map_view.redraw()


## The big map, opened from the minimap, and what redraws them both.
## A piece of teammate `from`'s explored map came (Protocol.MAP_PIECE): laid under the player's (MapShare.take).
func map_piece(from: int, piece: Variant, data: PackedByteArray) -> void:
	if map_share != null:
		map_share.take(from, piece, data)


func _build_map() -> void:
	map_view = MapView.new()
	map_view.minimap = minimap
	map_view.game = game
	add_child(map_view)
	minimap.open_map.connect(map_view.open)
	if game.get("controls") != null:
		walk_panel.watch(game.controls.tap_walk)
		var lock = game.controls.work_lock
		work_panel.watch(lock)
		pilot_panel.watch(game.controls.pilot)
		lock.changed.connect(refresh_action)
	minimap.land = game.land
	minimap.team = game.team
	map_share = MapShare.new()
	map_share.minimap = minimap
	map_share.game = game
	add_child(map_share)
	if game.get("settings") != null:
		set_map_hidden(str(game.settings.value("map_hidden", "")))
	game.team.mates_changed.connect(minimap.redraw)
	game.team.mates_changed.connect(map_view.redraw)
	game.team.calls_changed.connect(minimap.team_marks_changed)
	game.team.marks_changed.connect(minimap.team_marks_changed)
	game.team.fights_changed.connect(_on_fights_changed)
	game.link.loss_changed.connect(_on_loss_changed)
	_watch_tunnel()
	# The team's calls «Сюда» in the world, under the rest of the interface.
	here_marks = HereMarks.new(game)
	add_child(here_marks)
	move_child(here_marks, 1)
	beast_marks = BeastMarks.new(game)
	add_child(beast_marks)
	move_child(beast_marks, 1)
	sack_way = SackWay.new(game)
	map_view.sack_way = sack_way
	way_marks = WayMarks.new(game, [sack_way, PointWay.new(game), ChoreWay.new(game)])
	add_child(way_marks)
	move_child(way_marks, 1)
	game.land.changed.connect(map_view.redraw)
	minimap.painted.connect(map_view.redraw)
	if game.markers != null:
		minimap.markers = game.markers
		map_view.markers = game.markers
		game.markers.changed.connect(minimap.redraw)
		game.markers.changed.connect(map_view.redraw)
	if game.get("place_names") != null:
		game.place_names.changed.connect(map_view.names_changed)
	if game.get("seen") != null:
		minimap.seen = game.seen
		game.seen.changed.connect(_on_seen)
	if game.get("deposits") != null:
		minimap.deposits = game.deposits
		game.deposits.changed.connect(_on_deposits)
	if game.trail != null:
		minimap.trail = game.trail
		game.trail.changed.connect(minimap.redraw)
		game.trail.changed.connect(map_view.redraw_trail)
	if game.workshop != null and game.workshop.get("knowledge") != null:
		minimap.knowledge = game.workshop.knowledge
		game.workshop.changed.connect(_on_places)
		if game.get("clock") != null:
			minimap.calendar = game.clock.calendar
			minimap.calendar.changed.connect(_on_phenomena)


## The deposits known changed: the maps mark them anew, and one gone is kept on the screen no more.
func _on_deposits() -> void:
	if minimap.find != "":
		minimap.redraw()
	map_view.deposits_changed()
	game.markers.drop_pins(func(p: Array) -> bool: return Deposits.is_pin(p) and not game.deposits.holds(p))


## The places discovered so far that were told (-1 before the server's knowledge came).
var _places_told := -1


## The workshop's copy changed: a place discovered since (Knowledge.places) is told in a
## toast with a quiet sound and drawn on both maps; those known when the knowledge first came are not told.
func _on_places() -> void:
	var knows = game.workshop.knowledge
	var places: Array = knows.places
	if not game.workshop.get("knowledge_in"):
		return
	_tell_phenomena()
	if _places_told < 0 or places.size() < _places_told:
		_places_told = places.size()
		minimap.redraw()
		map_view.redraw()
		return
	if places.size() == _places_told:
		return
	for i in range(_places_told, places.size()):
		toast(Lang.line("[place_discovered]", [Places.title(places[i][0])]))
	game.sound.play("discovery", Vector3.INF, 0.8, 1.0, "UI")
	_places_told = places.size()
	minimap.redraw()
	map_view.redraw()


## The rare phenomena that run whose news were told: id -> true.
var _phenomena_told := {}


## A rare phenomenon began or ended (Calendar): its marks on both maps come or go, its news are told.
func _on_phenomena() -> void:
	for id: String in _phenomena_told.keys():
		if not minimap.calendar.runs(id):
			_phenomena_told.erase(id)
	_tell_phenomena()
	minimap.redraw()
	map_view.redraw()


## Tells the news of each phenomenon that runs (its `news`), once, to a character who has been in a land it comes to
## (Knowledge.lands_of; to everyone for one that names no lands), in a toast with a quiet sound; not on its last days. Of
## one that fell from the sky everybody hears, and on which side of them.
func _tell_phenomena() -> void:
	var calendar = minimap.calendar
	if calendar == null or calendar.running.is_empty() or not game.workshop.get("knowledge_in"):
		return
	for p: Array in calendar.running:
		var r := Phenomena.get_record(p[0])
		var fell := p.size() == 4
		if _phenomena_told.has(p[0]) or r.get("news", "") == "" or calendar.going(p[0], game.clock) \
				or not fell and not Phenomena.lands_of(r).is_empty() and minimap.knowledge.lands_of(r).is_empty():
			continue
		_phenomena_told[p[0]] = true
		toast(Lang.line(r.news, [_side_of(Vector2(p[2], p[3]), r.circle)]) if fell else r.news)
		game.sound.play("discovery", Vector3.INF, 0.8, 1.0, "UI")
		minimap.redraw()
		map_view.redraw()


## On which side of the player the circle round column `at` lies, `reach` cells wide, in words (Peace.SIDES).
func _side_of(at: Vector2, reach: int) -> String:
	var p: Vector3 = game.player.position / WorldData.CELL
	var to := at - Vector2(p.x, p.z)
	if to.length() < reach:
		return "[close_by]"
	return Peace.SIDES[posmod(roundi(atan2(to.x, -to.y) / (TAU / 8.0)), 8)]


## The hotbar (both hands and the slots in a strip), the bag's meter and the bars of
## the build and farm modes.
func _build_hotbar() -> void:
	hotbar = _panel(self)
	hotbar.add_theme_stylebox_override("panel", _bar_box())
	# In a duel its bottom edge in the duel's colour (_draw_bar_edge).
	hotbar.draw.connect(_draw_bar_edge)
	var bar_row := HBoxContainer.new()
	bar_row.add_theme_constant_override("separation", int(GAP))
	hotbar.add_child(bar_row)
	# A tap on a hand makes it the hand in use; on the hand in use it changes what it
	# holds: the next tool. A hold opens the list of tools.
	_hand_left = _slot(bar_row, tap_hand.bind(0))
	_hand_left.tag = "[l]"
	_hand_right = _slot(bar_row, tap_hand.bind(1))
	_hand_right.tag = "[r]"
	# Held, a hand opens the list of its tools and weapons over it (HandTools).
	hand_tools = HandTools.new(game)
	hand_tools.host = self
	hand_tools.edge = hotbar
	add_child(hand_tools)
	hand_tools.attach_bar(_hand_left, 0)
	hand_tools.attach_bar(_hand_right, 1)
	var sep := ColorRect.new()
	sep.color = UiStyle.HIGHLIGHT
	sep.custom_minimum_size = Vector2(4, 30)
	sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sep_box := MarginContainer.new()
	sep_box.add_theme_constant_override("margin_left", 4)
	sep_box.add_theme_constant_override("margin_right", 4)
	sep_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sep_box.add_child(sep)
	bar_row.add_child(sep_box)
	_bar_sep = sep_box
	# The hotbar's slots in a strip of the kit: arrows and a finger move them along when
	# not all fit.
	hotbar_strip = SlotStrip.new("[previous_slots]", "[next_slots]")
	hotbar_strip.scrolled.connect(_show_page)
	bar_row.add_child(hotbar_strip)
	hotbar.add_child(HotbarSnow.new(game))
	for i in Inventory.HOTBAR:
		var s = _slot(hotbar_strip.cells, _select_slot.bind(i))
		s.on_release = true
		s.holds = true
		s.held.connect(_hold_slot.bind(i))
		hotbar_slots.append(s)
	_bag_meter = Button.new()
	_bag_meter.focus_mode = Control.FOCUS_NONE
	# In the clock's look; as wide as its divisions (_fit_bag_meter).
	_bag_meter.custom_minimum_size = Vector2(UiStyle.weight_width(40) + 16, METER_HEIGHT)
	_bag_meter.size = _bag_meter.custom_minimum_size
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		_bag_meter.add_theme_stylebox_override(state, UiStyle.panel(Vector4(5, 4, 5, 4)))
	_bag_meter.draw.connect(_draw_bag_meter)
	_bag_meter.pressed.connect(toggle_bag)
	# Snow settles on the weight panel too, as on the hotbar.
	_bag_meter.add_child(HotbarSnow.new(game))
	add_child(_bag_meter)
	build_bar = BuildBar.new(game)
	build_bar.visible = false
	add_child(build_bar)
	farm_bar = FarmBar.new(game)
	farm_bar.visible = false
	add_child(farm_bar)
	for bar: Control in [build_bar, farm_bar]:
		bar.minimum_size_changed.connect(_on_mode_bar_resized)


## The touch controls: the stick, the action button and the jump button.
func _build_touch() -> void:
	stick = TouchStick.new()
	add_child(stick)
	# The floating stick's part of the screen, under every other control but the sleep
	# screen (a tap on the controls does not wake the sleeper).
	stick_zone = StickZone.new(stick)
	stick_zone.visible = false
	add_child(stick_zone)
	move_child(stick_zone, sleep.get_index() + 1)
	action_button = TouchButton.new()
	# Always the same size: words wrap onto more lines inside it (clipped past its edge,
	# never widening or heightening it); its words come close to its sides, so the
	# longest one (80 px: «Перевязать») fits whole on a line.
	action_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	action_button.clip_text = true
	action_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	action_button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	# The picture of what the hand holds, at twice its pixels.
	action_button.expand_icon = true
	action_button.add_theme_constant_override("icon_max_width", 24)
	_octagon_look(action_button, UiStyle.ACCENT, UiStyle.ACCENT_DARK, UiStyle.DARK_INK)
	for state in ["normal", "hover", "disabled", "pressed", "hover_pressed"]:
		var box: StyleBox = action_button.get_theme_stylebox(state)
		box.content_margin_left = 4
		box.content_margin_right = 4
	action_button.held.connect(func(on: bool) -> void: game.controls.action_held = on)
	action_button.pulled.connect(_lock_work)
	lock_mark = LockMark.new(game, action_button)
	action_button.add_child(lock_mark)
	add_child(action_button)
	_jump = TouchButton.new()
	_jump.icon = UiStyle.icon("up")
	_jump.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_octagon_look(_jump, UiStyle.BUTTON, UiStyle.BUTTON_SHADE, UiStyle.INK)
	_jump.held.connect(func(on: bool) -> void: game.controls.jump_held = on)
	add_child(_jump)
	dive_button = TouchButton.new()
	dive_button.icon = UiStyle.icon("down")
	dive_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_octagon_look(dive_button, UiStyle.BUTTON, UiStyle.BUTTON_SHADE, UiStyle.INK)
	dive_button.visible = false
	dive_button.held.connect(func(on: bool) -> void: game.controls.down_held = on)
	add_child(dive_button)
	shield_button = TouchButton.new()
	shield_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shield_button.expand_icon = true
	shield_button.add_theme_constant_override("icon_max_width", 24)
	_octagon_look(shield_button, UiStyle.ACCENT, UiStyle.ACCENT_DARK, UiStyle.DARK_INK)
	shield_button.visible = false
	shield_button.held.connect(_hold_shield)
	add_child(shield_button)
	dash_button = TouchButton.new()
	dash_button.icon = UiStyle.icon("dash")
	dash_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_octagon_look(dash_button, UiStyle.ACCENT, UiStyle.ACCENT_DARK, UiStyle.DARK_INK)
	dash_button.visible = false
	dash_button.held.connect(func(on: bool) -> void:
		if on:
			var dash = game.controls.dash
			dash.press())
	add_child(dash_button)
	for b: Button in [_jump, dive_button, shield_button, dash_button]:
		for state in ["normal", "hover", "disabled", "pressed", "hover_pressed"]:
			var box: StyleBox = b.get_theme_stylebox(state)
			# (A picture of 24 pixels fits a button a cell low, HudLayout._place_buttons.)
			box.content_margin_top = 6 if state.contains("pressed") else 4
			box.content_margin_bottom = 4 if state.contains("pressed") else 6
	if game.crew != null:
		# The action button joins the work near (Crew): its look and word follow at once.
		game.crew.changed.connect(_on_crew_changed)


## The action button was pulled down: it is locked, and the work it is at goes on by itself (WorkLock).
func _lock_work() -> void:
	var lock = game.controls.work_lock
	lock.shut()


## The key hints, the hover hint, the loading line and the windows over the game: chat,
## the cards of a person and an animal tapped and the bag.
func _build_windows() -> void:
	_keys = _panel(self)
	_keys.add_child(UiStyle.label("", UiStyle.MUTED))

	_tip = _panel(self)
	_tip_label = UiStyle.label()
	_tip.add_child(_tip_label)
	_tip.visible = false
	action_tip = ActionTip.new()
	add_child(action_tip)
	stroke_size = StrokeSize.new(game)
	add_child(stroke_size)

	_loading = _panel(self)
	_loading_label = UiStyle.label()
	_loading_label.add_theme_font_size_override("font_size", UiStyle.FONT_SIZE_BIG)
	_loading.add_child(_loading_label)

	book_hint = BookHint.new(game)
	book_hint.allowed = _hints_on
	book_hint.waits = _hint_waits
	add_child(book_hint)
	book_hint.opened.connect(func(id: String) -> void: open_book_at("guide", id))
	book_hint.told.connect(func(r: Dictionary) -> void: messages.tell(MessageLog.ARTICLE, r.hint, r.advice, [["guide", r.id]]))
	book_hint.visibility_changed.connect(_on_book_hint)
	chat = ChatBox.new(game)
	add_child(chat)
	if game.duel != null:
		duel_bar = DuelBar.new(game)
		add_child(duel_bar)
	person = PersonMenu.new(game)
	add_child(person)
	animal = AnimalCard.new(game)
	add_child(animal)
	thing = ThingMenu.new(game)
	add_child(thing)
	way_card = WayCard.new(game)
	add_child(way_card)
	beast = AnimalMenu.new(game, animal)
	add_child(beast)
	build_menu = BuildMenu.new(game)
	add_child(build_menu)
	cell_menu = CellMenu.new(game)
	add_child(cell_menu)
	add_child(HoldRing.new())
	link_card = LinkCard.new(game)
	add_child(link_card)
	# Under the bag and the other windows: a window opened stands over the asks.
	asks = AskList.new(game)
	add_child(asks)
	asks.changed.connect(_on_asks)
	game.home_chores.news.connect(_on_asks)
	asks.resized_list.connect(place_asks)
	if game.trade != null:
		game.trade.changed.connect(_on_trade)
	bag = InventoryWindow.new(game)
	add_child(bag)
	# The hands on the tab «Персонаж» open the same list as the hotbar's, the body's slots theirs (WearList).
	for h in 2:
		hand_tools.attach(bag.person.cell("hand%d" % h), h)
	bag.wear.host = self
	bag.outfits.host = self
	# Held, the bag's button opens the list of outfits (OutfitList).
	outfits = OutfitList.new(game)
	outfits.host = self
	add_child(outfits)
	outfits.hold_by(_bag_button)
	# However the window closes (the button, its cross, a key), the button follows it.
	bag.visibility_changed.connect(_on_bag_shown)
	# A window at the bottom moves the view up while it covers the character (lift_view).
	bag.visibility_changed.connect(lift_view)
	chest_marks = ChestMarks.new(game, bag)
	chest_marks.waits = _pins_wait
	add_child(chest_marks)
	move_child(chest_marks, 1)
	bag.visibility_changed.connect(chest_marks.look_again)
	bag.panel.item_rect_changed.connect(lift_view)
	# An article of «Книга знаний» opened by an event lights the dot on its button (mark_book).
	if game.workshop != null:
		game.workshop.changed.connect(_on_lived)
	game.character.state_changed.connect(_counts_later)
	var album = game.character.album
	album.came.connect(_on_card_part)


## The system's back (main.gd marks its Escape) opens the pause menu only when given
## again within BACK_AGAIN ms: a thumb steering by the screen's edge starts Android's back
## swipe by chance (the menu opened by itself, 2026-11-20). Closing the menu or a page
## of it, and every other window, takes one back.
const BACK_AGAIN := 2000
var _back_at := -BACK_AGAIN


func _back_waits(event: InputEvent) -> bool:
	if not event.has_meta("back") or _shade.visible or (settings_window != null and settings_window.visible):
		return false
	var now := Time.get_ticks_msec()
	if now - _back_at <= BACK_AGAIN:
		Journal.info("input", "back: given again, the menu opens")
		_back_at = -BACK_AGAIN
		return false
	_back_at = now
	Journal.info("input", "back: the menu waits for a second back")
	return true


func _unhandled_input(event: InputEvent) -> void:
	if game.world == null:
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	# Esc is fixed (Keys.FIXED); the rest as bound in «Клавиши» (Keys).
	if event.physical_keycode == KEY_ESCAPE:
		if bag.visible and not _shade.visible:
			toggle_bag()
		elif _back_waits(event):
			toast("[back_again_for_the_menu]")
		else:
			toggle_menu()
		get_viewport().set_input_as_handled()
		return
	match Keys.action_of(event.physical_keycode):
		"stats":
			toggle_stats()
			game.print_debug()
			get_viewport().set_input_as_handled()
		"ai_debug":
			game.settings.set_ai_debug(not game.settings.ai_debug)
			get_viewport().set_input_as_handled()
		"gestures":
			# Under the pause (and the windows it opens) or the book the game's windows do not open over it.
			if _gesture_button.visible and not bag.visible and not _shade.visible and not book_open():
				toggle_gestures()
				get_viewport().set_input_as_handled()
		"whistle":
			if not bag.visible and not _shade.visible and not book_open() and not game.player.dead and not game.player.asleep:
				make_gesture("whistle")
				get_viewport().set_input_as_handled()
		"chat":
			if _chat_button.visible and not bag.visible and not _shade.visible and not book_open():
				chat.open()
				get_viewport().set_input_as_handled()
		"book":
			toggle_book()
			get_viewport().set_input_as_handled()
		"bag":
			# Over the book alone: over the game the key is Controls'.
			if book_open():
				_bag_for_book()
				get_viewport().set_input_as_handled()


# --- Layout --------------------------------------------------------------------


## The season, the day and the time, as the clock under the hotbar shows them.
func clock_text() -> String:
	var hours := int(game.clock.time_of_day * 24.0)
	var minutes := int(fmod(game.clock.time_of_day * 24.0 * 60.0, 60.0))
	return Lang.f("[d_n2]", [game.clock.SEASONS[game.clock.season], roundi(air()), game.clock.day,
		Measure.clock(hours, minutes)])


## The air where the player stands, degrees (Warmth.air: biome, season, time, weather;
## a roof keeps the weather off), without the fires and clothes.
func air() -> float:
	var p: Vector3 = game.player.position
	var c := (p / WorldData.CELL).floor()
	var roofed: bool = game.world != null and game.world.roof_level(int(c.x), int(c.z)) > int(c.y) + 1
	return Warmth.air(game.world, game.clock, p, roofed)


## Gives the minimap the marks of the things placed and the sacks only when something
## was placed or taken or a sack moved, not every frame.
## Whether the vessels marked last (_vessels_seen) are the same, in the same cells and of the same owners.
func _same_cells(vessels: Array) -> bool:
	for i in vessels.size():
		var a: Vector3 = vessels[i][1] / WorldData.CELL
		var b: Vector3 = _vessels_seen[i][1] / WorldData.CELL
		if vessels[i][0] != _vessels_seen[i][0] or floori(a.x) != floori(b.x) or floori(a.z) != floori(b.z) \
				or vessels[i][2] != _vessels_seen[i][2]:
			return false
	return true


func _update_marks() -> void:
	if _marks_of != game.placed:
		if _marks_of != null:
			_marks_of.added.disconnect(_on_marks_changed)
			_marks_of.removed.disconnect(_on_marks_changed)
			_marks_of.removed.disconnect(_on_thing_gone)
			_marks_of.renewed.disconnect(_on_renewed)
		_marks_of = game.placed
		_marks_of.added.connect(_on_marks_changed)
		_marks_of.removed.connect(_on_marks_changed)
		_marks_of.removed.connect(_on_thing_gone)
		_marks_of.renewed.connect(_on_renewed)
		_marks_dirty = true
	# A compass in the bag keeps the player's own things at the minimap's edge.
	var bag_now = game.character.inventory
	var stamp := [bag_now.get_instance_id(), bag_now.stamp]
	if stamp != _compass_stamp:
		_compass_stamp = stamp
		# Each compass keeps its kinds (`compass.keeps`, none listed: all); together they keep all theirs.
		var found := false
		var keeps := {}
		var rose := false
		var trail_s := 0.0
		for s in bag_now.slots:
			if s == null:
				continue
			var item: Dictionary = Items.get_item(s[0])
			if not item.get("compass", {}).get("points", false):
				continue
			found = true
			rose = rose or item.get("compass", {}).get("rose", true)
			trail_s = maxf(trail_s, item.get("compass", {}).get("trail", 600.0))
			var kinds: Array = item.get("compass", {}).get("keeps", [])
			for k in (Minimap.COMPASS_KINDS if kinds.is_empty() else kinds):
				keeps[k] = true
		var listed := Minimap.COMPASS_KINDS.filter(func(k: String) -> bool: return keeps.has(k))
		minimap.set_compass(found, listed, rose, trail_s)
		# The pieces of a map in the bag mark their crosses (Treasure).
		var spots := []
		for pair: Array in Treasure.spots_in(bag_now):
			spots.append(pair[1])
		minimap.set_treasure(spots)
		if map_view.visible:
			map_view.redraw()
	var sacks: Array[Vector3] = game.character.sacks
	# The rafts and boats on the water, but the one the player sits in; a stranger's is not kept at the edge.
	var vessels := []
	if game.boats != null:
		for id: int in game.boats.vessels:
			if id != game.character.vessel:
				var v: Dictionary = game.boats.vessels[id]
				vessels.append([v.item, v.at, v.by == Vessels.NOBODY or game.land.mine(v.by)])
		if minimap.seen != null:
			for b: Array in minimap.seen.boats_left(game.boats.vessels):
				vessels.append([b[0], b[1], false])
	if not _marks_dirty and sacks == _sacks_seen and vessels.size() == _vessels_seen.size() and _same_cells(vessels):
		return
	minimap.set_marks(game.placed.things, sacks, vessels)
	_marks_dirty = false
	_sacks_seen = sacks.duplicate()
	_vessels_seen = vessels


func _on_marks_changed(_e: Dictionary) -> void:
	_marks_dirty = true


## A thing taken away takes the name and the pin given it on the map with it; one only told anew (RemotePlaced.still) keeps them.
func _on_thing_gone(e: Dictionary) -> void:
	if not game.placed.get("still") and map_view != null and map_view.markers != null:
		map_view.markers.forget_place(map_view.spots.pin_of({"item": e.item, "cell": Vector2i(e.cell.x + 1, e.cell.z + 1)}))


## What earlier visits saw of others is remembered no longer in a place told anew, or was just read (Seen).
func _on_seen() -> void:
	_marks_dirty = true
	minimap.redraw()
	map_view.redraw()


## Thing `e` known from afar was told anew: its mark is another only when it is now known for the player's or their team's.
func _on_renewed(e: Dictionary, whose: bool) -> void:
	if whose and game.land.mine(int(e.get("by", -1))):
		_marks_dirty = true


## Seconds between updates of the clock's line, and the time left to the next.
const CLOCK_EVERY := 0.25
var _clock_left := 0.0
## Seconds between updates of the rest of the state shown (update_state), the time
## left to the next and the seconds gone since the last.
const STATE_EVERY := 0.1
var _state_left := 0.0
var _state_delta := 0.0
## While the scene tests watch the texts (Lang.watching): how often the whole game's
## screen is searched for a key left untranslated, in milliseconds, and when last.
const SWEEP_EVERY := 500
var _swept_at := 0
## What the sweeps took in all, in microseconds: the test's own work, which frame_test
## takes out of the frames it judges (3-5 ms a sweep on CI, every half second).
var swept_us := 0


## The UiLight step the interface was last drawn with.
var _light_drawn := 0
## How many of the HUD's parts were shown, and the frames left before drawing anew after that changed.
var _light_shown := 0
var _light_wait := 0
const LIGHT_SETTLE := 3
var _sparked := false
var _spark_tick := -1


## The interface's glint follows the sun and the moon (UiLight, PatchBox.glint): when the
## light has moved by a step, every shown part of the game's layers is drawn anew (a few
## times a game hour and at a turn of the camera; a hidden part draws itself when shown).
## Also a few frames after a window opens or closes: how bright a button's light is goes by
## where it stands (PatchBox._nearness), and a window's buttons drew themselves before they
## were laid out.
func catch_light() -> void:
	var shown := 0
	for c in get_children():
		if c is CanvasItem and (c as CanvasItem).visible:
			shown += 1
	if shown != _light_shown:
		_light_shown = shown
		_light_wait = LIGHT_SETTLE
	if _light_wait > 0:
		_light_wait -= 1
		if _light_wait == 0:
			_light_drawn = -1
	# The sparks flare (UiLight.sparking): drawn anew at each step of theirs while they do (not every
	# frame: a frame's redraw of the interface is ~0.7 ms on a PC), and once after.
	var sparks := UiLight.sparking()
	if sparks:
		var tick := UiLight.spark_tick()
		if tick != _spark_tick:
			_spark_tick = tick
			_light_drawn = -1
	elif _sparked:
		_light_drawn = -1
	_sparked = sparks
	if UiLight.version == _light_drawn:
		return
	_light_drawn = UiLight.version
	for layer in game.get_children():
		if layer is CanvasLayer:
			_redraw_shown(layer)


func _redraw_shown(n: Node) -> void:
	for c in n.get_children():
		if c is CanvasItem:
			if not (c as CanvasItem).visible:
				continue
			(c as CanvasItem).queue_redraw()
		elif c is Node3D:
			continue
		_redraw_shown(c)


func _hold_shield(on: bool) -> void:
	var shield = game.controls.shield
	shield.hold(on)


## The shield's button comes with an enemy near and goes with it (Shield.offered), its picture the shield in the hand.
func _show_shield() -> void:
	var shield = game.controls.shield if game.controls != null else null
	var in_hand := shield != null and Guards.shield_in(game.controls.hands) != ""
	if in_hand != _shield_held:
		_shield_held = in_hand
		if touch and size != Vector2.ZERO:
			_place()
	var on: bool = touch and shield != null and shield.offered() and not game.build.on and not game.farm.on
	if on == shield_button.visible:
		return
	if on:
		shield_button.icon = ItemIcons.of_item(Guards.shield_in(game.controls.hands))
	shield_button.visible = on


## The button that takes a swimmer down comes in the water and goes out of it.
func _show_dive() -> void:
	var on: bool = touch and game.controls != null and game.player != null and game.controls.swims()
	if on == dive_button.visible:
		return
	if not on:
		dive_button.let_go()
	dive_button.visible = on


## The dash's button comes and goes so too, where the setting asks for it (Dash.offered).
func _show_dash() -> void:
	var dash = game.controls.dash if game.controls != null else null
	# (In a duel its place in the block of buttons is always filled, whatever the setting.)
	var on: bool = touch and dash != null and (dash.offered() or dueling) and not dive_button.visible and not game.build.on and not game.farm.on
	if on != dash_button.visible:
		dash_button.visible = on


## Shows the game's state on the HUD, every frame (Main); the slow part every
## STATE_EVERY, or now with `all`.
func update_state(all := false) -> void:
	catch_light()
	if Lang.watching and Time.get_ticks_msec() - _swept_at >= SWEEP_EVERY:
		_swept_at = Time.get_ticks_msec()
		var t := Time.get_ticks_usec()
		Lang.keys_shown(get_tree().root)
		swept_us += Time.get_ticks_usec() - t
	# The clock's line (with the air's warmth) changes by the game's minute: a few times a second is enough.
	_clock_left -= get_process_delta_time()
	if _clock_left <= 0.0:
		_clock_left = CLOCK_EVERY
		_clock.text = clock_text()
	# The action button comes up (and says «Строить» again) as soon as the build or the
	# farming mode stops working, or the fishing line is out of the water, not at the bag's
	# next change.
	if action_button.latched != _action_latched():
		_update_hands()
	sleep.update(get_process_delta_time())
	_show_shield()
	_show_dive()
	_show_dash()
	# The map turns with the camera smoothly, every frame.
	minimap.set_view_up(PixelView.up)
	if not bag.visible:
		bag.warm_icons()
	if game.get("deposits") != null and game.deposits.busy():
		game.deposits.step()
	# The rest changes slowly (the body's state, the marks, the wind, the camera's and the
	# level's labels): STATE_EVERY is enough, and saves ~1 ms a frame in a phone's browser.
	_state_left -= get_process_delta_time()
	_state_delta += get_process_delta_time()
	if _state_left > 0.0 and not all:
		return
	_state_left = STATE_EVERY
	var passed := _state_delta
	_state_delta = 0.0
	# The state stays in sight while the bag is open, by the food it may be eaten from.
	vitals.pinned = bag.visible
	var own = game.character.inventory
	vitals.shield = minf(1.0, game.team.shield / maxf(1.0, float(game.rules.revive_shield)))
	vitals.shield_left = game.team.shield
	var body = game.character.vitals
	vitals.steed = game.horseback.breath if game.horseback != null and game.horseback.busy() else -1.0
	vitals.steed_spent = game.character.steed_tired
	vitals.under = not game.character.is_dead() and (game.player.dived() or body.air < body.air_most - 0.5)
	vitals.update(game.character.vitals, passed, own.overloaded())
	quick.update(game.character.vitals, passed)
	if bag.visible:
		bag.refresh_state()
	var cell := Vector2i(floori(game.player.position.x / game.CELL), floori(game.player.position.z / game.CELL))
	minimap.set_night(1.0 - game.sky.daylight)
	minimap.set_player(cell)
	minimap.set_level(game.world, cell, game.player.level())
	if game.trail != null:
		game.trail.walk(passed, cell)
	if game.get("deposits") != null:
		game.deposits.look(game.world, cell, game.player.level(), minimap.underground, game.clock.day)
	# The biomes a new world may start in; the test worlds (their seeds under 0) are no places to explore.
	if not minimap.underground and game.world_seed >= 0:
		KnownBiomes.visit(game.clock.biome)
	_update_marks()
	_set_icon(_clock_icon, game.sky.icon())
	_wind.visible = game.clock.storm_wind >= Body.WIND_FELT
	link_mark.show_link(LinkMark.told(game))
	_align_clock()
	# Eight ways, so the arrow stays on the pixel grid.
	# The way it blows on the screen, as the camera is turned.
	var blow := PixelView.screen_dir(Vector2.from_angle(game.clock.wind_angle)).angle()
	var step := posmod(roundi(blow / (PI / 4.0)), 8)
	if step != _wind_step:
		_wind_step = step
		_wind.queue_redraw()
	var view = game.view
	# The turn in degrees, and the tilt in steps under it when there is one: "90°", "90°\n+1".
	var text := "%d°" % view.turn_degrees()
	if view.tilt_steps != 0:
		text += "\n%+d" % view.tilt_steps
	# The time since the last pass, not one frame's: this runs every STATE_EVERY, and a frame's
	# delta made the open cross and level column stay ~6× longer than CROSS_OPEN (2026-12-21).
	_fold_cross(passed)
	if text != camera_text:
		camera_text = text
		camera_label.text = text
		camera_label.add_theme_color_override("font_color", UiStyle.INK if view.is_default() else UiStyle.ACCENT)
		_fold_label.text = text
		_fold_label.add_theme_color_override("font_color", UiStyle.INK if view.is_default() else UiStyle.ACCENT)
	var floors: bool = game.chunks.by_floors() and game.chunks.floors_on
	var cut: bool = game.chunks.manual_level >= 0 or floors
	_level_up.disabled = not game.chunks.can_shift(1)
	_level_down.disabled = not game.chunks.can_shift(-1)
	# On two lines, so the column is one button wide. In the build mode the buttons step by
	# floors, the player's the first (ChunkStreamer.build_floor).
	if floors:
		_level_text.text = Lang.f("[floor_n]", [game.chunks.build_floor + 1])
	else:
		_level_text.text = Lang.f("[cut]", [game.chunks.cut_level]) if cut else Lang.f("[lv]", [game.player.level()])
	var ink := UiStyle.ACCENT if cut else UiStyle.INK
	# A colour set anew tells the label its theme changed, which lays it out again.
	_level_fold_text.text = _level_text.text
	if _level_ink != ink:
		_level_ink = ink
		_level_text.add_theme_color_override("font_color", ink)
		_level_fold_text.add_theme_color_override("font_color", ink)


# --- What the other modules ask of the HUD's parts (UI-4: one step, not the parts) ---------

## A line of the chat heard (ChatBox.hear).
func hear(id: int, who: String, text: String, team := false) -> void:
	chat.hear(id, who, text, team)


## The whole interface shown `seen` of its own, 0..1: it goes and comes back softly round a death (DeathScreen).
func fade_to(seen: float) -> void:
	modulate.a = seen


## A blow from `from` of `power` 0..1 hurt the body and leaves `mark` on the screen (BodyFeedback.struck).
func struck(from: Vector3, power: float, mark: String) -> void:
	if feedback != null:
		feedback.struck(from, power, mark)


## A blow that pushed the body along `push` hurt it: the screen reddens on the side it came from (BodyFeedback).
func hurt_from(push: Vector2) -> void:
	if feedback != null:
		feedback.hurt_from(push)


## The screen's edge glows `color`, fading over `fade` s (BodyFeedback.glow).
func glow(color: Color, fade: float) -> void:
	feedback.glow(color, fade)


## Shows a change of `n` points of `kind` ("hurt", "heal", "food") as one of the body
## would (BodyFeedback.preview; «Эффекты и явления»).
func show_body(kind: String, n: int) -> void:
	feedback.preview(kind, n)


## Whether the bag's window is open.
func bag_open() -> bool:
	return bag != null and bag.visible


## A tap on the clock while it has the mark of the connection opens or closes its numbers (LinkCard).
func _on_clock_input(event: InputEvent) -> void:
	var tap: bool = event is InputEventScreenTouch and event.pressed
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed \
			and event.device != InputEvent.DEVICE_ID_EMULATION:
		tap = true
	if tap and link_mark.visible:
		clock_panel.accept_event()
		link_card.toggle(link_mark.get_global_transform_with_canvas() * (link_mark.size * 0.5))


## A tap on the state's panel opens the character's tab (a touch, or a click that does not copy one).
func _on_vitals_input(event: InputEvent) -> void:
	var tap: bool = event is InputEventScreenTouch and event.pressed
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed \
			and event.device != InputEvent.DEVICE_ID_EMULATION:
		tap = true
	if tap:
		vitals.accept_event()
		open_person()


## Opens the bag's window on the character's tab (the benchmark's taps on a hand).
func open_person() -> void:
	if not bag_open():
		toggle_bag()
	bag.show_tab("person")


## Pins recipe `id` in the corner under the state ("" unpins it; PinnedRecipe).
func pin_recipe(id: String) -> void:
	pinned.pin(id)
	if bag != null:
		bag.craft.refresh()


## The recipe pinned in the corner, or "".
func pinned_recipe() -> String:
	return pinned.recipe


## Opens the bag's window on the craft tab with recipe `id` chosen (a tap on the recipe pinned).
func open_craft_at(id: String) -> void:
	if not bag_open():
		toggle_bag()
	bag.show_tab("craft")
	bag.craft.choose_recipe(id)


## Opens the bag's window on the page «Chores» (a tap on the needs pinned).
func open_chores() -> void:
	if not bag_open():
		toggle_bag()
	bag.show_tab("home")


## Opens the knowledge book on the article of the newcomer's first day (a tap on NextStep).
func open_first_day() -> void:
	var article := FirstDay.article()
	if not article.is_empty():
		open_book_at("guide", article.id)


## Whether a newcomer's hints (NextStep, BookHint) are told: the setting «Подсказки новичку»; the worlds made for a look
## at something (the test, demo and benchmark ones) have none.
func _hints_on() -> bool:
	return game.settings.value("first_steps") \
		and not game.world_seed in [WorldStore.TEST_SEED, WorldStore.DEMO_SEED, WorldStore.BENCH_SEED]


## Whether the next step (NextStep) waits for what matters more: a recipe pinned has its place; a duel, a card of the
## entry (EntryCards), the controls still to be told among them, the screen.
func _hints_wait() -> bool:
	return pinned.visible or pinned_errands.visible or dueling or cards.busy() or game.settings.value("controls_due") or not _hints_on()


## Whether the line of the article needed now (BookHint) waits: for the cards of the entry, for another player's ask,
## and while anything at all is over the game (EntryCards.free_now).
func _hint_waits() -> bool:
	return cards.busy() or game.settings.value("controls_due") or asks.any_shown() or not cards.free_now()


## Whether the pins over the chests wait (ChestMarks): with the bag open under any other window (the pause, the book);
## with it shut while anything at all is over the game (EntryCards.free_now), in the build and the farming mode (the
## hotbar is away) and with the interface, left alone, faded (HudFade).
func _pins_wait() -> bool:
	if bag.visible:
		return window_open(bag)
	return not hotbar.visible or fader.shown < 1.0 or not cards.free_now()


## The pins held over every thing set down near, for the benchmark to time them (ChestMarks.held); with `glow` each of
## the things glows as one found by the search in the bag.
func hold_pins(on: bool, glow := false) -> void:
	chest_marks.held_glow = on and glow
	chest_marks.held = on


## The lock drawn shut on the action button and the edge of a quarry round the body, for the benchmark to time them
## (LockMark.held_shut, WorkDig.hold_rim).
func hold_lock(on: bool) -> void:
	lock_mark.held_shut = on
	var lock = game.controls.work_lock
	lock.hold_rim(on)


## The cross of NextStep: the newcomer's hints are off on this device; a toast tells where to put them on again.
func _put_hints_off() -> void:
	game.settings.set_value("first_steps", false)
	next_step.look_again()
	toast("[hints_put_off]")


## Shows the bag's window anew (InventoryWindow.refresh).
func refresh_bag() -> void:
	bag.refresh()


## The menu of another player at a screen point (PersonMenu.show_person), finger `finger` still down.
func show_person(id: int, name: String, screen_pos: Vector2, finger := -1) -> void:
	close_cards()
	person.show_person(id, name, screen_pos, finger)


## The card of tame animal `a` at a screen point (AnimalCard.show_animal).
func show_animal(a, screen_pos: Vector2) -> void:
	animal.show_animal(a, screen_pos)


## The card of spot `i` of `way` (WayTo) at a screen point (WayCard.show_way).
func show_way(way, i: int, screen_pos: Vector2) -> void:
	close_cards()
	way_card.show_way(way, i, screen_pos)


## The menu of thing `target` (Gathering.target_at) a finger was held on, at a screen point (ThingMenu.show_thing).
func show_thing(target: Dictionary, screen_pos: Vector2, finger := -1) -> void:
	close_cards()
	thing.show_thing(target, screen_pos, finger)


## The menu of `what` held in the build mode (BuildMenu.show_built) at a screen point.
func show_build_menu(what: Dictionary, screen_pos: Vector2) -> void:
	close_cards()
	build_menu.show_built(what, screen_pos)


## The menu of a held cell (CellMenu.show_by).
func show_cell_menu(cell: Control, says: Callable, does: Callable, finger := -1) -> void:
	close_cards()
	cell_menu.show_by(cell, says, does, finger)


## Whether the owner of tame animal `a` lets the player look after it (AnimalCard.lets).
func lets_tend(a) -> bool:
	return animal.lets(a)


## The menu of tame animal `a` at a screen point (AnimalMenu.show_animal).
func show_beast(a, screen_pos: Vector2, finger := -1) -> void:
	close_cards()
	beast.show_animal(a, screen_pos, finger)


## Whether the chat's field or a sign's has the keys.
func typing() -> bool:
	return chat != null and chat.typing or sign_window != null and sign_window.typing() \
		or music_window != null and music_window.typing()


## Where the touch stick points (zero when untouched).
func stick_value() -> Vector2:
	return stick.value if stick != null else Vector2.ZERO


## Slot `i` of the hotbar held: the menu of its stack (CellMenu); not in a duel, whose hotbar holds other things.
func _hold_slot(i: int) -> void:
	var s = game.character.slots()[i]
	if dueling or s == null:
		return
	Press.done(hotbar_slots[i], game)
	var id: String = s[0]
	show_cell_menu(hotbar_slots[i], func() -> Array:
		var now = game.character.slots()[i]
		if now == null or now[0] != id:
			return []
		return [StackRows.head(now), [{"id": "tap", "icon": "act_take", "text": "[take_in_hand]", "main": true}] + StackRows.rows(game, now)
			+ StackRows.drops(now)],
		_do_slot.bind(i, id), hotbar_slots[i].held_by)


func _do_slot(what: String, i: int, id: String) -> void:
	match what:
		"tap":
			_select_slot(i)
		"page":
			var text: String = ItemIcons.Inventory.text_of(game.character.slots()[i])
			if CardThings.is_card(id):
				show_card_of(text)
			elif not show_find(id, text):
				open_book_at("item", id)
		"like":
			StackRows.toggle_like(game, id)
		_:
			game.net.request(Protocol.THROW, [i, StackRows.dropped(what)])
