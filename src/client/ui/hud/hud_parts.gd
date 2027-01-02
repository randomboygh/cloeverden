extends Control
## The first part of the game screen's interface (hud.gd): its nodes and state, which every
## part uses (hud.gd's _ready builds the nodes), the small pieces it is built of (a panel,
## the hotbar's box and slots, a label of fixed width, an icon button, a menu button) and
## the pictures it draws itself (the bag's tab, the wind's arrow).
##
## The interface is one script split by topic (decision 168, as decision 145): hud_parts.gd
## <- hud_messages.gd <- hud_layout.gd <- hud_menus.gd <- hud.gd; each part extends the one
## before and calls only what it or an earlier part defines, and callers know only hud.gd.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const HotbarSlot := preload("res://src/client/ui/bag/hotbar_slot.gd")
const ActionTip := preload("res://src/client/ui/hud/action_tip.gd")
const StrokeSize := preload("res://src/client/ui/hud/stroke_size.gd")
const SlotStrip := preload("res://src/client/ui/kit/slot_strip.gd")
const Minimap := preload("res://src/client/ui/map/minimap.gd")
const MapView := preload("res://src/client/ui/map/map_view.gd")
const Deposits := preload("res://src/client/game/deposits.gd")
const MapShare := preload("res://src/client/ui/map/map_share.gd")
const MessageLog := preload("res://src/client/game/message_log.gd")
const VitalsPanel := preload("res://src/client/ui/hud/vitals_panel.gd")
const PinnedErrands := preload("res://src/client/ui/hud/pinned_errands.gd")
const PinnedRecipe := preload("res://src/client/ui/hud/pinned_recipe.gd")
const WalkPanel := preload("res://src/client/ui/hud/walk_panel.gd")
const PilotPanel := preload("res://src/client/ui/hud/pilot_panel.gd")
const LockMark := preload("res://src/client/ui/hud/lock_mark.gd")
const WorkPanel := preload("res://src/client/ui/hud/work_panel.gd")
const NextStep := preload("res://src/client/ui/hud/next_step.gd")
const BookHint := preload("res://src/client/ui/book/book_hint.gd")
const QuickNeeds := preload("res://src/client/ui/hud/quick_needs.gd")
const HandTools := preload("res://src/client/ui/hud/hand_tools.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Guards := preload("res://src/shared/game/people/guards.gd")
const SleepScreen := preload("res://src/client/ui/hud/sleep_screen.gd")
const Shade := preload("res://src/client/ui/kit/shade.gd")
const PersonPanel := preload("res://src/client/ui/character/person_panel.gd")
const BodyFeedback := preload("res://src/client/ui/hud/body_feedback.gd")
const InventoryWindow := preload("res://src/client/ui/bag/inventory_window.gd")
const ChatBox := preload("res://src/client/ui/people/chat_box.gd")
const FadingList := preload("res://src/client/ui/kit/fading_list.gd")
const OutfitList := preload("res://src/client/ui/bag/outfit_list.gd")
const SignWindow := preload("res://src/client/ui/things/sign_window.gd")
const PoleWindow := preload("res://src/client/ui/things/pole_window.gd")
const HedgeWindow := preload("res://src/client/ui/things/hedge_window.gd")
const StatueWindow := preload("res://src/client/ui/things/statue_window.gd")
const BookWindow := preload("res://src/client/ui/things/book_window.gd")
const BookshelfWindow := preload("res://src/client/ui/things/bookshelf_window.gd")
const MirrorWindow := preload("res://src/client/ui/things/mirror_window.gd")
const PaintWindow := preload("res://src/client/ui/things/paint_window.gd")
const NoteWindow := preload("res://src/client/ui/things/note_window.gd")
const BoardWindow := preload("res://src/client/ui/things/board_window.gd")
const CardWindow := preload("res://src/client/ui/things/card_window.gd")
const MusicBoxWindow := preload("res://src/client/ui/things/music_box_window.gd")
const NoteBoardWindow := preload("res://src/client/ui/things/note_board_window.gd")
const OwnMapWindow := preload("res://src/client/ui/things/own_map_window.gd")
const OwnNoteWindow := preload("res://src/client/ui/things/own_note_window.gd")
const TuneWindow := preload("res://src/client/ui/things/tune_window.gd")
const Treasure := preload("res://src/shared/game/placed/treasure.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const MusicWindow := preload("res://src/client/ui/things/music_window.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const GestureWheel := preload("res://src/client/ui/people/gesture_wheel.gd")
const PersonMenu := preload("res://src/client/ui/people/person_menu.gd")
const AnimalCard := preload("res://src/client/ui/things/animal_card.gd")
const WayCard := preload("res://src/client/ui/things/way_card.gd")
const AnimalMenu := preload("res://src/client/ui/things/animal_menu.gd")
const BuildMenu := preload("res://src/client/ui/things/build_menu.gd")
const CellMenu := preload("res://src/client/ui/kit/cell_menu.gd")
const StackRows := preload("res://src/client/ui/bag/stack_rows.gd")
const Press := preload("res://src/client/common/press.gd")
const HoldRing := preload("res://src/client/ui/kit/hold_ring.gd")
const ThingMenu := preload("res://src/client/ui/bag/thing_menu.gd")
const LinkMark := preload("res://src/client/ui/hud/link_mark.gd")
const LinkCard := preload("res://src/client/ui/hud/link_card.gd")
const SackWay := preload("res://src/client/ui/map/sack_way.gd")
const AskList := preload("res://src/client/ui/people/ask_list.gd")
const DuelBar := preload("res://src/client/ui/people/duel_bar.gd")
const ButtonLines := preload("res://src/client/ui/hud/button_lines.gd")
const BuildBar := preload("res://src/client/ui/hud/build_bar.gd")
const FarmBar := preload("res://src/client/ui/hud/farm_bar.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Keys := preload("res://src/client/input/keys.gd")
const MARGIN := 8.0
const GAP := 4.0
const SLOT := 40
## The bag's tab on the hotbar: each slot of the bag a division of this many pixels, the
## free ones of this colour (see _fit_bag_meter).
const BAG_DIVISION := 6
const FREE_DIVISION := Color("#3a2c20")
## The warm gold a notice's panel is tinted (see notice).
const NOTICE_TINT := Color(1.0, 0.86, 0.55)
## The cool tint of the server's notices to its host (see server_note).
const SERVER_TINT := Color(0.72, 0.86, 1.0)
var game
## A refresh of the hotbar is asked for this frame (see _counts_later).
var _counts_due := false
var touch := false
var portrait := false
## The interface and the touch controls size settings, indices into UI_SIZES and
## CONTROL_SIZES.
var ui_size := 2
var control_size := 2
## The minimap size setting (an index into Minimap.SIDES) and whether the level buttons
## and the camera cross are shown (see set_corner).
var minimap_size := 1
var level_buttons := true
var camera_buttons := true
## Whether the photo mode's button is shown (Settings `photo_button`, show_photo_button).
var photo_buttons := true
## The scale picked from the screen before the interface size setting (see fit).
var _screen_scale := 1.0

var _left: VBoxContainer
var _clock_icon: TextureRect
## An arrow by the weather icon where the wind blows while it is strong enough to
## slow walking against it.
var _wind: Control
var _wind_step := -1
var _clock: Label
## The season and the time, under the right end of the hotbar.
var clock_panel: PanelContainer
## How the connection to the server stands, by the clock (LinkMark), and its numbers, opened by a tap there.
var link_mark: LinkMark
var link_card: LinkCard
var toasts: FadingList
## The server's notices to its host, under the toasts (see server_note).
var _server_notes: FadingList
## The toasts' and the server's notices' z_index: over the windows of the HUD.
const TOASTS_Z := 1
## The room between the toasts and the server's notices under them, besides that under each line.
const LISTS_GAP := 6.0
## How wide a toast may be, in UI px: up to the buttons and the minimap on the right
## (see _place_top); a longer one wraps.
var toast_room := 200.0
## The toasts and the server's notices stand in the corner of the stick, not under the state: a window covers
## that place (Hud._place_toasts). `_low_corner`: the end of their last line there, its left one, its right one where
## the stick is on the right.
var toasts_low := false
var _low_corner := Vector2.ZERO
var perf: PanelContainer
var vitals: VitalsPanel
## The recipe pinned in the craft tab, under the state (PinnedRecipe).
var pinned: PinnedRecipe
## The team's errands this player pinned, under it (PinnedErrands).
var pinned_errands: PinnedErrands
## The walk to a marker far off, under the state (WalkPanel, MarkerWalk).
var walk_panel: WalkPanel
var work_panel: WorkPanel
## What the autopilot does now, there too (PilotPanel, Autopilot).
var pilot_panel: PilotPanel
## The newcomer's next step in the first game day, under the state (NextStep).
var next_step: NextStep
## The quiet line of the article needed now, over the hotbar (BookHint).
var book_hint: BookHint
## The dimmed screen while the character sleeps (SleepScreen).
var sleep: SleepScreen
## The quick «поесть, попить, поспать» on the tiles of the state (QuickNeeds).
var quick: QuickNeeds
## The list of tools a held hand of the hotbar opens (HandTools).
var hand_tools: HandTools
## The weight's tab over the hotbar: as tall as the clock under it.
const METER_HEIGHT := 18
## The red frame and the numbers over the player when the body is hurt, healed or fed.
var feedback: BodyFeedback
var bag: InventoryWindow
## What the chests round the player hold, on pins over them, and where what the search in the bag looks for is (ChestMarks).
var chest_marks: Control
## The chat on a server (hidden in single player), and its button.
var chat: ChatBox
## The window of a sign tapped (SignWindow), of a canvas (PaintWindow), of a bookcase (BookshelfWindow) or of
## a book (BookWindow), null while none is open.
var sign_window: Control = null
## The window of a trade with another player while one goes on (TradeWindow, Hud._on_trade).
var trade_window: Control = null
## The music window of the instrument in the hand (MusicWindow), null while none is open,
## and that instrument's item.
var music_window: Control = null
## «Статистика игры» (StatsWindow) or «Как я играю» (PlayWindow), null closed.
var stats_window: Control = null
var _music_item := ""
## The wheel of gestures (GestureWheel), null while closed, and its button.
var gesture_wheel: Control = null
var _gesture_button: Button
## Whether the player was seen to have an animal of their own in this game (HudLayout.watch).
var _own_animal := false
## The card of another player tapped, of a tame animal, and of a thing a finger was held on.
var person: PersonMenu
var animal: AnimalCard
var thing: ThingMenu
## The menu of a tame animal held (its card is `animal`).
var beast: AnimalMenu
## The menu of a thing held in the build mode.
var build_menu: BuildMenu
## The menu of a cell held: a stack of the bag, a slot of the hotbar, a recipe.
var cell_menu: CellMenu
## The card of a spot marked on the screen, opened by a tap on its mark, and what is known of one's own sacks.
var way_card: WayCard
var sack_way: SackWay
## The asks of other players waiting for an answer (AskList: an invitation, an asking to
## trade, a challenge to a duel).
var asks: AskList
## The strip of a duel going on (DuelBar, Duels).
var duel_bar: Control = null
## A duel shows (its band, set_dueling): the hotbar shows both hands and the bag's weapons and
## medicine (`duel_items`, ids), underlined in the duel's colour; the state, the minimap and the
## buttons round it are hidden.
var dueling := false
var duel_items: Array = []
var _chat_button: Button
## «Книга знаний», left of the bag's button (open_book); its red dot: an article opened, not read yet (mark_book).
var book_button: Button
var _bag_button: Button
## The list of outfits that button opens when held.
var outfits: OutfitList
## The tab on the hotbar with how many slots are taken and the load (a tap opens the
## bag).
var _bag_meter: Button
## The buttons along the top right.
var top_row: ButtonLines
var stats_button: Button
var _test_button: Button
var menu_button: Button
var level_box: BoxContainer
var minimap: Minimap
var map_view: MapView
## The explored map shared with a teammate standing near (backlog 2к item 7).
var map_share: MapShare
## What was told on the screen, for the knowledge book's tab «Notices».
var messages: MessageLog
var _level_label: Button
## The arrows beside it, dimmed past the levels that may be looked at (see
## ChunkStreamer.view_range).
var _level_up: Button
## The blueprint's height buttons (shown while a wall or a room is drawn).
## The build mode's bar, in the hotbar's place while the mode is on (BuildBar).
var build_bar: BuildBar
## The farming mode's bar, in the hotbar's place while that mode is on (FarmBar).
var farm_bar: FarmBar
var _level_down: Button
## The camera buttons under the minimap: turn, tilt, and back to the default view
## (it shows the turn and the tilt).
var camera_box: GridContainer
var camera_reset: Button
## The text of the middle (and of the level), a label over the button so the text
## never makes it wider (see _fixed_label).
var camera_label: Label
var _level_text: Label
var camera_text := ""
## The cross folded (Settings `camera_cross` 0, «Управление → Кнопки камеры»): this one button
## under the minimap, the turn on it, opens the cross for CROSS_OPEN seconds after the last
## press on it (see open_cross).
var camera_fold: Button
var _fold_label: Label
var cross_folds := true
## Seconds the folded cross stays open.
var _cross_left := 0.0
## The photo mode's button in the cross's corner over the right turn, and the one right of the
## folded cross (alone under the minimap with the cross hidden).
var photo_cross: Button
var photo_side: Button
## The level column folded (Settings `level_folded`, «Interface → Level and cut»): this one
## button left of the minimap, the level on it, opens the column like the folded cross.
var level_fold: Button
var _level_fold_text: Label
var level_folds := false
## Seconds the folded level column stays open.
var _level_left := 0.0
## The colour last given to the level label's text (none yet: transparent).
var _level_ink := Color(0, 0, 0, 0)
var hotbar: PanelContainer
var _hand_left
## The right hand's slot: hidden on a phone held upright unless `second_hand` (one_hand).
var _hand_right
## What each hand showed last: the thing, how many of it, how much is left of the tool (_blink_worn).
var _hands_shown := [["", 0, -1.0], ["", 0, -1.0]]
## The setting «Вторая рука»: the right hand shows on a phone held upright too.
var second_hand := false
## Whether arrows lie ready in the hand by the bow (_look_loaded): both hands show.
var _loaded := false
## The setting «Раскладка» «Для левши»: the stick on the right, the buttons on the left.
var left_handed := false
## The setting «Стик» «Плавающий»: a finger in the stick's part of the screen (StickZone)
## brings the stick under itself.
var floating_stick := false
var stick_zone
## Where the stick stands untouched, in the HUD's pixels (Hud._place).
var stick_home := Vector2.ZERO
var hotbar_slots := []
## The bar between the hands and the slots (hidden in a duel with nothing to show past the hands).
var _bar_sep: Control
## The hotbar's slots between their arrows (kit's SlotStrip): which are shown.
var hotbar_strip
var stick
var action_button: Button
## The lock on it: its work goes on by itself (WorkLock).
var lock_mark: LockMark
var _jump: Button
## Takes a swimmer down (Controls.dive), in the dash's place over the jump: nobody dashes in the water.
var dive_button: Button
## Holds the shield up (Shield), over the action button, with an enemy near only.
var shield_button: Button
## Whether a shield is in a hand, so that the button's place is kept.
var _shield_held := false
## The button of the dash (Dash), over the jump's.
var dash_button: Button
var _keys: PanelContainer
var _tip: PanelContainer
## The hint by the pointer of what the mouse's buttons and the action key do (show_action_tip).
var action_tip: ActionTip
## The size of the figure a stroke of the build mode draws, over it (show_stroke_size).
var stroke_size: StrokeSize
var _tip_label: Label
var _loading: PanelContainer
var _loading_label: Label
var settings_window: Control = null
## Where the statistics stand among the interface's children, kept while the menu has them (HudMenus._stats_on_menu).
var _stats_at := 0
## Keeps taps from the game behind the pause and the windows it opens; shown from the pause's start to its end.
var _shade: Control


## The things placed whose marks the minimap shows (see _update_marks), and whether
## they or the sacks changed since the marks were made.
var _marks_of: Object = null
var _marks_dirty := true
var _sacks_seen: Array[Vector3] = []
## The vessels last marked on the map: [item, where]… (see _update_marks).
var _vessels_seen: Array = []
## The bag and its stamp when it was last looked through for a compass (see _update_marks).
var _compass_stamp: Array = []


## `g` is the Main node (null in a unit test that gives only what it reads).
func _init(g = null) -> void:
	game = g


## Puts the server's notices under the toasts and keeps the room of both under the state as tall as they are: a list
## without lines takes none of it. In the corner of the stick (toasts_low) they take none there: the toasts
## grow up from the corner, the server's notices over them.
func _fit_lists() -> void:
	var area: Control = toasts.get_parent()
	var rooms: Array[Vector2] = []
	for l: Control in [toasts, _server_notes]:
		l.reset_size()
		rooms.append(l.get_combined_minimum_size() * l.scale)
	if not toasts_low:
		# The gap between the two opens and closes with the toasts.
		var under := ceilf(toasts.position.y + rooms[0].y + minf(rooms[0].y, LISTS_GAP))
		_server_notes.position = Vector2(0.0, under)
		area.custom_minimum_size = Vector2(maxf(rooms[0].x, rooms[1].x), under + rooms[1].y)
		return
	area.custom_minimum_size = Vector2.ZERO
	var end := _low_corner
	for i in 2:
		end.y -= rooms[i].y
		var at := Vector2(end.x - rooms[i].x if touch and left_handed else end.x, end.y)
		(toasts if i == 0 else _server_notes).position = (at - _left.position - area.position).floor()


func _panel(parent: Node) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p


## The hotbar frame is thinner than a panel so the slots sit close to its edge.
func _bar_box() -> StyleBox:
	var b := UiStyle.panel()
	b.content_margin_left = 4
	b.content_margin_top = 4
	b.content_margin_right = 4
	b.content_margin_bottom = 4
	return b


func _slot(parent: Node, action: Callable):
	var s = HotbarSlot.new(SLOT)
	s.pressed.connect(action)
	parent.add_child(s)
	return s


## The look of a big touch button (Kit.octagon_look).
func _octagon_look(b: Button, fill: Color, shade: Color, ink: Color) -> void:
	Kit.octagon_look(b, fill, shade, ink)


## A helper button see-through inside (Kit.see_through): the level and camera buttons.
func _see_through(b: Button) -> void:
	Kit.see_through(b)


## A label over button `b`, filling it, its text centred and outlined like the
## see-through buttons': a long text spills over the frame instead of widening the
## button, so the buttons of the corner keep their size.
func _fixed_label(b: Button) -> Label:
	var l := UiStyle.label()
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Its two lines apart, the font's own lines touch.
	l.add_theme_constant_override("line_spacing", 4)
	l.add_theme_color_override("font_outline_color", UiStyle.EDGE)
	l.add_theme_constant_override("outline_size", 4)
	b.add_child(l)
	return l


func _icon_button(parent: Node, icon: String, tip: String, action: Callable) -> Button:
	var b := Kit.framed_button(icon, tip, action)
	if parent is ButtonLines:
		parent.add(b)
	else:
		parent.add_child(b)
	return b


## The tab on the hotbar, in the clock's frame: a bar of a division a slot of the bag,
## all of BAG_DIVISION pixels whatever the bag (more of them for a bigger one), those
## taken filled (warmer the fuller the bag), the free ones a little lighter than the
## well, and over it the weight of the limit (red past it).
func _draw_bag_meter() -> void:
	var inv = game.character.inventory
	var c: Control = _bag_meter
	var taken := 0
	for s in inv.slots:
		if s != null:
			taken += 1
	var n: int = maxi(inv.slots.size(), 1)
	var inner := Rect2(Vector2(5, 4), c.size - Vector2(10, 8))
	c.draw_rect(inner, UiStyle.WELL)
	# From the left end, a pixel apart (_fit_bag_meter makes the tab as wide as they are).
	# Of a tab wider than the screen (a bag of every thing) only the divisions on it: it is kept at the right.
	for i in range(maxi(0, floori((-c.position.x - inner.position.x) / (BAG_DIVISION + 1.0))), n):
		var x0 := inner.position.x + i * (BAG_DIVISION + 1.0)
		var fill: Color = bar_shade(float(i + 1) / n) if i < taken else FREE_DIVISION
		c.draw_rect(Rect2(x0, inner.position.y, BAG_DIVISION, inner.size.y), fill)
	UiStyle.draw_weight(c, inner.grow_individual(-3, 0, -3, 0), inv.carried(), inv.weight_limit)
	c.tooltip_text = Lang.f("[bag_of_slots_taken_of]", [taken, inv.slots.size(), inv.carried(), inv.weight_limit])


## The fill of a division of the bag's bar at share `k` of the slots (0..1): the skills'
## brown, a little warmer towards the last slots.
static func bar_shade(k: float) -> Color:
	return PersonPanel.BAR_FILL.lerp(Color("#9a5a2a"), clampf(k, 0.0, 1.0) * 0.8)


func _draw_wind() -> void:
	var a := _wind_step * PI / 4.0
	var d := Vector2(roundf(cos(a)), roundf(sin(a)))
	var mid := (_wind.size * 0.5).floor() + Vector2(0.5, 0.5)
	var tip := mid + d * 4.0
	_wind.draw_line(mid - d * 5.0, tip, UiStyle.INK, 1.0)
	for side: float in [-1.0, 1.0]:
		var back := Vector2(roundf(cos(a + side * PI * 0.75)), roundf(sin(a + side * PI * 0.75)))
		_wind.draw_line(tip, tip + back * 3.0, UiStyle.INK, 1.0)


func _set_icon(rect: TextureRect, name: String) -> void:
	var t := UiStyle.icon(name)
	if rect.texture != t:
		rect.texture = t
