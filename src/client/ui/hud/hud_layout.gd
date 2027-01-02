extends "res://src/client/ui/hud/hud_messages.gd"
## The game screen's interface, part three (hud.gd): where everything goes for the
## shape and the size of the screen (fit, _place, _place_top), the hotbar's pages and
## scrolling, the bag's tab, the clock, the key hints, and the hotbar shown anew: the bag's
## first row, the hands and the action button; a duel's hotbar (set_dueling).

const ItemIcons := preload("res://src/client/common/item_icons.gd")
const Duel := preload("res://src/client/game/duel.gd")
const FactChips := preload("res://src/client/ui/bag/fact_chips.gd")
const Choices := preload("res://src/client/common/choices.gd")
const UiFit := preload("res://src/client/common/ui_fit.gd")
const KitWindow := preload("res://src/client/ui/kit/window.gd")
## The interface size setting, «очень мелкий» to «крупный»: on a phone the share of the
## scale picked from the screen, on a computer steps along UiFit.PC_SCALES around the one
## picked. Only whole numbers, so every UI pixel takes as many screen pixels
## as the next (×1.5 drew some doubled and some not); never under one screen pixel, so
## on a 1080 px screen the sizes under «обычный» are ×1 as well (×1, ×1, ×1, ×2, ×3),
## on a 2160 px one ×1, ×1, ×2, ×3, ×4.
const UI_SIZES := Choices.UI_SIZES
## The size of the joystick and the touch buttons, the same five steps.
const CONTROL_SIZES := Choices.CONTROL_SIZES
## The side of the jump's and the shield's buttons: the longest words («Нырнуть», 56 px) fit whole.
## A window at the bottom whose top is less than this many UI pixels below the middle of
## the screen covers the character: the view lifts them (lift_view).
const FIGURE_ROOM := 28
## Where the view shows the character over a window at the bottom: this share of the way
## down from the top of the screen to the window's top (lift_view).
const LIFT_AT := 0.55
## How long a tap on the folded camera cross opens it, in seconds after the last press on
## one of its buttons.
const CROSS_OPEN := 4.0
## The width of the level buttons beside the minimap: one button's; the arrows'
## height and the least of the level's between them.
const LEVEL_WIDTH := 40
const LEVEL_ARROW := 24
const LEVEL_MIDDLE := 34
## The room the top row's buttons leave the state on their left (its usual width).
const STATE_ROOM := 108.0
## The clock's usual width: it is drawn smaller where that does not fit across the screen, whatever
## its text now, so it does not change its size with the hour or the temperature.
const CLOCK_WIDTH := 250.0
var _action_mode := 0


## How long the action button's label stands for changes of the bag (see _name_action), ms.
const ACTION_NAME_MS := 250
## The hand's thing ("-", no item's id, before the first) and the time (ms) the action button's label was last worked out for.
var _named_held := "-"
var _named_at := -ACTION_NAME_MS
## The size the mode's bar was last placed at (_place, _on_mode_bar_resized).
var _mode_bar_size := Vector2.ZERO


## Fits the UI into `rect` (screen pixels) and places everything for the screen's
## shape and the input in use; its scale: UiFit.scales.
func fit(rect: Rect2, turning := false, screen := Vector2.ZERO) -> void:
	var both := UiFit.scales(rect, ui_size, turning, screen)
	var s: float = both[0]
	_screen_scale = both[1]
	scale = Vector2(s, s)
	position = rect.position
	size = (rect.size / s).floor()
	portrait = UiStyle.portrait(size)
	_place()


## Screen pixels of `ui` UI pixels at the size of the touch controls: the screen's shorter
## side over UiFit.TARGET_SIDE on a phone or a tablet, whatever the interface size setting, so a
## distance on the screen is about the same on every phone.
func touch_px(ui: float) -> float:
	return ui * _screen_scale


## Sizes the minimap (an index into Minimap.SIDES) and shows or hides the level buttons
## and the camera cross, as the interface settings say; lays the HUD out again when
## something changed.
func set_corner(map_size: int, level: bool, camera: bool) -> void:
	if map_size == minimap_size and level == level_buttons and camera == camera_buttons \
			and minimap.side == Minimap.SIDES[map_size]:
		return
	minimap_size = map_size
	level_buttons = level
	camera_buttons = camera
	minimap.set_side(Minimap.SIDES[map_size])
	# Up, the level and down are as tall as the minimap, or as tall as they can be
	# beside a small one.
	_level_label.custom_minimum_size.y = maxf(LEVEL_MIDDLE, minimap.size.y - 2 * LEVEL_ARROW - 4)
	_show_level()
	_show_cross()
	if size != Vector2.ZERO:
		_place()


## Folds the camera cross into one button (`folds`) or keeps it open, as the interface
## settings say.
func set_cross(folds: bool) -> void:
	if folds == cross_folds:
		return
	cross_folds = folds
	_cross_left = 0.0
	_show_cross()
	if size != Vector2.ZERO:
		_place()


## Shows the photo mode's button (`on`) or hides it, as the interface settings say.
func show_photo_button(on: bool) -> void:
	if on == photo_buttons:
		return
	photo_buttons = on
	_show_cross()
	if size != Vector2.ZERO:
		_place()


## Folds the level column into one button (`folds`) or keeps it open, as the interface
## settings say.
func set_level_fold(folds: bool) -> void:
	if folds == level_folds:
		return
	level_folds = folds
	_level_left = 0.0
	_show_level()
	if size != Vector2.ZERO:
		_place()


## The folded level column opened for CROSS_OPEN seconds (its button tapped), or kept open that
## long from now (a press on one of its buttons).
func open_level() -> void:
	if not level_folds:
		return
	var was := _level_left > 0.0
	_level_left = CROSS_OPEN
	if not was:
		_show_level()
		if size != Vector2.ZERO:
			_place()


## Shows the level column or its folded button, or neither («Level and cut» off).
func _show_level() -> void:
	var open := level_buttons and (not level_folds or _level_left > 0.0) and not dueling
	level_box.visible = open
	level_fold.visible = level_buttons and not open and not dueling


## The level column or its folded button, whichever shows (null: neither).
func level_shown() -> Control:
	if level_box.visible:
		return level_box
	return level_fold if level_fold.visible else null


## The folded cross opened for CROSS_OPEN seconds (its button tapped), or kept open that long
## from now (a press on one of its buttons).
func open_cross() -> void:
	if not cross_folds:
		return
	var was := _cross_left > 0.0
	_cross_left = CROSS_OPEN
	if not was:
		_show_cross()


## Counts the open folded cross and level column down (every frame, update_state); the
## cross stays open while a turn button is held.
func _fold_cross(delta: float) -> void:
	if _level_left > 0.0:
		_level_left -= delta
		if _level_left <= 0.0:
			_level_left = 0.0
			_show_level()
			if size != Vector2.ZERO:
				_place()
	if _cross_left <= 0.0:
		return
	if game.view.is_spinning():
		_cross_left = CROSS_OPEN
		return
	_cross_left -= delta
	if _cross_left <= 0.0:
		_cross_left = 0.0
		_show_cross()


## Shows the cross or its folded button, or neither («Кнопки камеры» off).
func _show_cross() -> void:
	var open := camera_buttons and (not cross_folds or _cross_left > 0.0) and not dueling
	camera_box.visible = open
	camera_fold.visible = camera_buttons and not open and not dueling
	photo_cross.modulate.a = 1.0 if photo_buttons else 0.0
	photo_cross.mouse_filter = Control.MOUSE_FILTER_STOP if photo_buttons else Control.MOUSE_FILTER_IGNORE
	photo_side.visible = photo_buttons and not open and not dueling


## The cross or its folded button, whichever shows (null: neither).
func cross_shown() -> Control:
	if camera_box.visible:
		return camera_box
	return camera_fold if camera_fold.visible else null


func set_touch(on: bool) -> void:
	if on == touch:
		return
	touch = on
	_place()


func _place() -> void:
	var w := size.x
	var h := size.y
	_place_top()

	stick.visible = touch
	action_button.visible = touch
	_jump.visible = touch
	var bottom := h - MARGIN
	# The controls' own size setting, whatever the interface's: undo the latter.
	var k: float = CONTROL_SIZES[control_size] * _screen_scale / scale.x
	stick.scale = Vector2(k, k)
	var stick_size: Vector2 = stick.size * k
	if left_handed:
		# «Для левши»: the stick on the right, the buttons in the left corner (the right-handed layout mirrored).
		stick_home = Vector2(w - MARGIN - 4 - stick_size.x, bottom - stick_size.y)
	else:
		stick_home = Vector2(MARGIN + 4, bottom - stick_size.y)
	_place_buttons(k)
	# A floating stick held stays under its finger.
	if not stick.held():
		stick.position = stick_home
	var gap := _controls_gap()

	# A phone held upright shows one hand, the hand in use, unless «Вторая рука» says
	# otherwise; the slot it frees goes to the bag's first row.
	var one_hand := one_hand()
	_hand_right.visible = not one_hand
	if one_hand:
		game.controls.active = 0
	# All the slots when they fit across the screen beside the hands and the separator,
	# else as many as fit between the two arrows, four at most in portrait (five with
	# one hand).
	var hands := 1 if one_hand else 2
	var fixed := hands * SLOT + 12 + (hands + 1) * GAP + 8
	var room := w - 2 * MARGIN - fixed
	var count := _strip_count()
	# (A duel's things are never more than fit there, _duel_most.)
	var most := count if dueling or not portrait else 6 - hands
	hotbar_strip.set_counts(count, SlotStrip.fitting(room, count, most))
	_bar_sep.visible = count > 0
	_show_page()
	clock_panel.reset_size()
	_fit_clock()
	# The build or the farming mode's bar in the hotbar's place: as wide as the room for it.
	var bar: Control = _shown_bar()
	var mode_bar: BuildBar = bar if bar != hotbar else null
	if mode_bar != null:
		# Between the stick and the buttons when six columns fit there, else across the
		# screen over them.
		var across := w - 2 * MARGIN
		var tall := INF
		if touch and not portrait:
			var between: float = gap.y - gap.x
			if between >= mode_bar.width_for(6):
				across = between
			else:
				# Over the buttons: short of the minimap's column on the right, under the screen's top.
				across = minf(across, _right_column() - 8 - MARGIN)
				tall = _controls_top() - 8 - _under_bar() - MARGIN
		mode_bar.fit(across, portrait, tall)
		_mode_bar_size = mode_bar.get_combined_minimum_size()
	bar.reset_size()
	var bw := bar.size.x * bar.scale.x
	var bh := bar.size.y * bar.scale.y
	var x := floorf((w - bw) * 0.5)
	var y := bottom - bh
	# The clock and the bag's tab hang on the bar's right end and may be wider than a bar of the bare hands alone.
	var wide := maxf(bw, 0.0 if dueling else _clock_wide())
	if mode_bar == null and not dueling:
		wide = maxf(wide, _bag_meter.size.x)
	# (On a screen held upright always over them, however short it is: the user's ask, 2026-12-29.)
	var low := not touch or gap.y - gap.x >= wide and not portrait
	if touch:
		if low:
			x = clampf(x, gap.x + wide - bw, gap.y - bw)
		else:
			y = _controls_top() - 8 - bh
			if mode_bar != null and not portrait:
				x = maxf(MARGIN, minf(x, _right_column() - 8 - bw))
	# The clock under the hotbar's right end, overlapping its outline.
	y -= _under_bar()
	bar.position = Vector2(x, y)
	clock_panel.position.y = y + bh - 2
	_align_clock()
	# The tab sits on the hotbar's frame at its right end, overlapping its outline; the
	# build mode's palette counts the blocks itself.
	var tab_at := Vector2(x + bw - _bag_meter.size.x, y - _bag_meter.size.y + 2)
	if tab_at.x != _bag_meter.position.x and minf(tab_at.x, _bag_meter.position.x) < 0.0:
		# Drawn only where it is on the screen (_draw_bag_meter).
		_bag_meter.queue_redraw()
	_bag_meter.position = tab_at
	_bag_meter.visible = mode_bar == null and not dueling
	clock_panel.visible = not dueling

	_place_book_hint()
	_place_stick_zone(y)
	_place_keys()
	_place_chat()
	_loading.reset_size()
	_loading.position = ((size - _loading.size) * 0.5).floor()
	if settings_window != null:
		settings_window.fit()
	# A window over the hotbar (OVER_BAR) stands over the tab of the bag's load on it too.
	bag.bar_top = _bag_meter.position.y if _bag_meter.visible else size.y - InventoryWindow.HOTBAR
	bag.bar_low = low
	bag.fit()
	map_view.touch = touch
	map_view.fit()
	place_asks()
	refresh_counts()


## The line of the article needed now (BookHint) on the hotbar's top edge from its left end, overlapping its outline as
## the weight's tab does at the right end; over that tab where the two do not go side by side.
func _place_book_hint() -> void:
	var bar := _shown_bar()
	var wide := bar.size.x * bar.scale.x
	book_hint.fit(wide)
	var top := bar.position.y
	if _bag_meter.visible and book_hint.size.x > wide - _bag_meter.size.x - 4.0:
		top = _bag_meter.position.y
	book_hint.position = Vector2(bar.position.x, top + 2.0 - book_hint.size.y)


## The line comes or goes: only it and the chat, which stands over it, are laid out, not the whole HUD.
func _on_book_hint() -> void:
	_place_book_hint()
	_place_chat()


## The chat in the bottom left corner: over the stick (the buttons «для левши»), over the hotbar with its tab and the
## line on it where they share the left of the screen. Open, it stays under the state in the top corner.
func _place_chat() -> void:
	var bottom := size.y - MARGIN
	if touch:
		bottom = (_buttons_top() if left_handed else stick_home.y) - 6
	if _shown_bar().position.x < MARGIN + ChatBox.WIDTH + 8:
		bottom = minf(bottom, _bag_meter.position.y - 4)
		if book_hint.visible:
			bottom = minf(bottom, book_hint.position.y - 4)
	chat.place(Vector2(MARGIN, bottom), size.x - 2 * MARGIN, _left.position.y + vitals.size.y + 4)


## The top of the controls at the bottom of the screen (the hotbar with its tab and the line on it, and on a touch screen
## the stick and the buttons), in the HUD's pixels: a card (PersonMenu) stays over it.
func asks_bottom() -> float:
	var y: float = _bag_meter.position.y if _bag_meter.visible else _shown_bar().position.y
	if book_hint.visible:
		y = minf(y, book_hint.position.y)
	if touch:
		y = minf(y, _buttons_top())
		y = minf(y, stick_home.y)
	return y


## The bottom of the controls at the top of the screen that stand between `from` and `to` across (the state's panel,
## the buttons, the minimap with the level's and the camera's buttons), in the HUD's pixels: a card opened by a tap
## in the world (TapCard) goes under the finger rather than over them.
func cards_top(from: float, to: float) -> float:
	var y := 0.0
	var to_hud := get_global_transform().affine_inverse()
	for c: Control in [vitals, top_row, minimap, level_shown(), cross_shown(), photo_side]:
		if c != null and c.is_visible_in_tree():
			var r: Rect2 = to_hud * c.get_global_rect()
			if r.position.x < to and r.end.x > from:
				y = maxf(y, r.end.y)
	return y


## The parts of the interface that stand over the game now: a mark at the screen's edge keeps off them (WayMarks).
func standing_parts() -> Array[Control]:
	var out: Array[Control] = []
	for c: Control in [vitals, pinned, pinned_errands, walk_panel, work_panel, pilot_panel, next_step, top_row, minimap, level_shown(), cross_shown(),
			photo_side, _shown_bar(), _bag_meter, clock_panel, stick, action_button, _jump, dive_button, shield_button, dash_button]:
		if c != null and c.is_visible_in_tree():
			out.append(c)
	return out


## The least room left of the asks for the toasts where the asks stand beside the minimap's column.
const ASKS_TOASTS := 120


## The asks of other players (AskList) where the setting «Запросы» puts them: at the top in
## the middle, under the minimap's column or, on a wide screen, beside it; over the hotbar; or at the top of the toasts' column,
## the toasts moved down under them.
func place_asks() -> void:
	if asks == null:
		return
	var below: float = minimap.position.y + minimap.size.y
	for c: Control in [level_shown(), cross_shown()]:
		if c != null and c.visible:
			below = maxf(below, c.position.y + c.size.y)
	var area: Control = toasts.get_parent()
	var wide := asks.fit_across(size.x - 2 * MARGIN)
	var at := Vector2(floorf((size.x - wide) * 0.5), below + 6)
	# A wide screen has room for them beside the column: at the very top, as near the middle as they go, under
	# the state where they reach over it (under the column they would hide the player and the hotbar).
	var beside := minf(at.x, _right_column() - 8 - wide)
	var by_column := beside >= MARGIN + ASKS_TOASTS
	if by_column:
		var state: Control = vitals.get_parent()
		var over_state := state.visible and _left.position.x + state.position.x + state.size.x + 6 > beside
		at = Vector2(beside, _left.position.y + (state.position.y + state.size.y + 6 if over_state else 0.0))
	asks.place(size.x, at, _shown_bar().position.y - (_bag_meter.size.y if _bag_meter.visible else 0.0) - 4,
		_left.position + area.position)
	# The toasts wrap short of them, so none lies over their buttons.
	_high_room = minf(_top_room, beside - 6 - MARGIN) if by_column and asks.at_top() else _top_room
	_place_toasts()


## The room of the toasts under the state, those the asks leave them (place_asks).
var _high_room := 200.0


## The toasts and the server's notices in their place: under the state and the asks there, short of a window that lies
## over it. On a screen wider than tall one may leave them too little room there (the bag and the craft of a phone on its
## side: a notice lay over their tabs and first cells); then they stand in the corner of the stick, short of the bar. The stick
## works on under them, as they take no touches; on a computer they stand over the chat's lines in that corner.
## Decided as a line comes, the bag opens or shuts and the HUD is laid out.
func _place_toasts() -> void:
	var bar := _shown_bar()
	if bar == null or stick == null:
		return
	var down := asks.room_on_left() if asks != null else 0.0
	var tall := MAX_TOASTS * TOAST_TALL
	var high := Rect2(_left.position + (toasts.get_parent() as Control).position + Vector2(0.0, down), Vector2(_high_room, tall))
	var low := _low_place(bar, tall)
	var cover := _cover(high)
	var beside := cover.position.x - 6 - high.position.x if cover.has_area() else _high_room
	var least := TOAST_LEAST * toasts.scale.x
	toasts_low = beside < least and size.x > size.y and low.size.x >= least and cover.get_area() > _cover(low).get_area()
	_low_corner = Vector2(low.end.x if touch and left_handed else low.position.x, low.end.y + toasts.gap)
	if not toasts_low:
		toasts.position = Vector2(0.0, down)
	_set_toast_room(low.size.x if toasts_low else beside if beside >= least else _high_room)
	_fit_lists()


## The room of the toasts moved, as the state or a hint over it came or went: the asks at its top (their place «left»)
## go with it.
func _on_lists_moved() -> void:
	if asks != null and asks.room_on_left() > 0.0:
		place_asks()
	else:
		_fit_lists()


## The corner of the stick, where toasts `tall` high in all stand while a window lies over their own place: from the
## screen's edge to the bar `bar`, or under the bar to the buttons where it stands over them.
func _low_place(bar: Control, tall: float) -> Rect2:
	var on_right: bool = touch and left_handed
	var from := bar.position.x + bar.size.x * bar.scale.x + 6 if on_right else float(MARGIN)
	var to := size.x - MARGIN if on_right else bar.position.x - 6
	var bottom := size.y - MARGIN
	if touch and bar.position.y + _bar_height() <= _controls_top():
		var gap := _controls_gap()
		from = gap.x if on_right else from
		to = to if on_right else gap.y
	elif not touch and chat != null and chat.visible:
		bottom = minf(bottom, chat.position.y - toasts.gap)
	return Rect2(from, bottom - tall, maxf(to - from, 0.0), tall)


## The part of `place` (the HUD's pixels) that a window of the game covers, of the window that covers most of it.
func _cover(place: Rect2) -> Rect2:
	var most := Rect2()
	for c: Node in get_children():
		var w := c as KitWindow
		# (Asked as the bag is shut: its panel learns of it only after.)
		if w != null and w.is_visible_in_tree() and w.panel.visible:
			var part := Rect2(w.position + w.panel.position, w.panel.size * w.panel.scale).intersection(place)
			if part.get_area() > most.get_area():
				most = part
	return most


## The hints of the keys in the bottom right corner (a computer's, while the bag is shut):
## beside the hotbar, over it where they do not fit. All that changes when the bag opens or
## shuts, so that is all laid out then (_on_bag_shown), not the whole HUD.
func _place_keys() -> void:
	# As bound now (Keys): a rebinding lays the HUD out again (keys_changed).
	_keys.get_child(0).text = Keys.help()
	_keys.visible = not touch and game.controls.show_help and not bag.visible
	if not _keys.visible:
		return
	var bar: Control = _shown_bar()
	_keys.reset_size()
	_keys.position = Vector2(size.x - MARGIN - _keys.size.x, size.y - MARGIN - _keys.size.y)
	if _keys.position.x < bar.position.x + bar.size.x + 8:
		_keys.position.y = bar.position.y - 8 - _keys.size.y
	# Off the camera cross under the minimap, on the left of a short window.
	var cross := cross_shown()
	if cross != null and Rect2(_keys.position, _keys.size).intersects(cross.get_rect().grow(4)):
		_keys.position.x = MARGIN


## The room between the buttons of the touch screen's block, their own pixels.
const BUTTON_GAP := 3.0


## The size of a button of the block `across` by `down` cells, its own pixels: a cell is a third of the stick's height, the
## gaps between three taken off.
func _button_size(across: int, down: int) -> Vector2:
	var cell := floorf((stick.size.y - 2.0 * BUTTON_GAP) / 3.0)
	return Vector2(across, down) * (cell + BUTTON_GAP) - Vector2(BUTTON_GAP, BUTTON_GAP)


## The touch screen's buttons in one block three cells tall, as the stick is (the user's grid, 2026-12-29): the action
## button 3 by 2 in the corner, beside it the jump and over that the dash, over the action button the shield, each 2 by 1
## with its picture alone; in the water the dive takes the dash's place. Each keeps its place while another is hidden. At scale `k` of the controls, less where the block
## would reach the stick.
func _place_buttons(k: float) -> void:
	action_button.custom_minimum_size = _button_size(3, 2)
	action_button.size = action_button.custom_minimum_size
	for b: Button in [_jump, dive_button, dash_button, shield_button]:
		b.size = _button_size(2, 1)
	var block := _button_size(5, 3)
	k = minf(k, (size.x - 2 * MARGIN - 4 - stick.size.x * stick.scale.x - 8) / block.x)
	for b: Button in [action_button, _jump, dive_button, dash_button, shield_button]:
		b.scale = Vector2(k, k)
	var step := (_button_size(1, 1).y + BUTTON_GAP) * k
	var corner := Vector2(MARGIN if left_handed else size.x - MARGIN - block.x * k, size.y - MARGIN - block.y * k)
	# The columns of the action button (the shield over it at the screen's edge) and of the jump, from the block's left.
	action_button.position = corner + Vector2(0.0 if left_handed else 2.0, 1.0) * step
	shield_button.position = corner + Vector2(0.0 if left_handed else 3.0, 0.0) * step
	dash_button.position = corner + Vector2(3.0 if left_handed else 0.0, 1.0) * step
	dive_button.position = dash_button.position
	_jump.position = corner + Vector2(3.0 if left_handed else 0.0, 2.0) * step


## The top of the block of buttons, in the HUD's pixels; with a shield in a hand its button's, so that nothing moves as an
## enemy comes.
func _buttons_top() -> float:
	return shield_button.position.y if _shield_held else action_button.position.y


## Whether the hotbar shows the left hand only: a touch screen held upright with the
## setting «Вторая рука» off (Settings `second_hand`), out of a duel (both hands show in one) and with no arrows ready
## beside the bow (Tools.loads) nor a shield beside the weapon.
func one_hand() -> bool:
	return touch and portrait and not second_hand and not dueling and not _loaded


## Whether the hand not in use holds what the weapon in the other shoots, or a shield: it is shown then (one_hand).
func _look_loaded() -> void:
	var c = game.controls
	var beside: String = c.hands[1 - c.active] if c != null else ""
	var now: bool = beside != "" and (Tools.loads(beside, c.hands[c.active]) or Guards.share_of(beside) > 0.0)
	if now == _loaded:
		return
	_loaded = now
	if size != Vector2.ZERO:
		_place()


## The floating stick's part of the screen (StickZone): the strip under the hotbar `bar_y`
## (the HUD's pixels; the clock under the bar counted) on the stick's side, up to the
## middle of the free span between the stick and the buttons. The hotbar, the chat and
## the buttons lie over it and keep their touches.
func _place_stick_zone(bar_y: float) -> void:
	stick.floating = touch and floating_stick
	stick_zone.visible = stick.floating
	stick_zone.home = stick_home
	if not stick.floating:
		return
	var gap := _controls_gap()
	var middle := floorf((gap.x + gap.y) * 0.5)
	var top := minf(bar_y + _bar_height() + _under_bar(), stick_home.y)
	if left_handed:
		stick_zone.position = Vector2(middle, top)
		stick_zone.size = Vector2(size.x - middle, size.y - top)
	else:
		stick_zone.position = Vector2(0, top)
		stick_zone.size = Vector2(middle, size.y - top)


## Sets the stick floating or back on its place («Интерфейс» → «Стик»).
func set_floating_stick(on: bool) -> void:
	if floating_stick == on:
		return
	floating_stick = on
	if size != Vector2.ZERO:
		_place()


## Puts the stick on the right and the jump and the action buttons on the left, or back
## («Интерфейс» → «Раскладка»).
func set_left_handed(on: bool) -> void:
	if left_handed == on:
		return
	left_handed = on
	if size != Vector2.ZERO:
		_place()


## Stands the bag's window (the bag, the craft, a chest) at the bottom of a phone held
## upright, over the hotbar or over it too, the view moving the character up above it
## («Интерфейс» → «Окна»).
## `where`: InventoryWindow.MIDDLE, OVER_BAR or TO_BOTTOM.
func set_low_windows(where: int) -> void:
	if bag.low == where:
		return
	bag.low = where
	if size != Vector2.ZERO:
		bag.fit()
	lift_view()


## The bag's window shown, moved or hidden: while it stands at the bottom over the
## middle of the screen, where the character is, the view shows them halfway down the
## room above it (CameraRig.lift); else in the middle again.
func lift_view() -> void:
	if game.view == null:
		return
	var px := 0.0
	if bag.visible and bag.low != InventoryWindow.MIDDLE and size.y > size.x:
		var k := get_global_transform_with_canvas().get_scale().y
		var top := bag.panel.get_global_transform_with_canvas().origin.y
		var mid := size.y * k * 0.5
		if top < mid + FIGURE_ROOM * k:
			px = mid - top * LIFT_AT
	game.view.lift = px


## Shows or hides the second hand on a phone held upright («Интерфейс» → «Вторая рука»).
func show_second_hand(on: bool) -> void:
	if second_hand == on:
		return
	second_hand = on
	if size != Vector2.ZERO:
		_place()


func _show_page() -> void:
	var count := _strip_count()
	for i in hotbar_slots.size():
		hotbar_slots[i].visible = i < count and hotbar_strip.is_shown(i)


## The least things a duel's hotbar takes, whatever the interface's size (_duel_most).
const DUEL_LEAST := 6


## How many things the hotbar's strip holds: the bag's first row, or a duel's things.
func _strip_count() -> int:
	return duel_items.size() if dueling else hotbar_slots.size()


# --- Per-frame state -------------------------------------------------------------


## Gives the item pictures the terrain atlas, for blocks without a picture of their own.
func set_block_icons(atlas: Texture2D, tile: int, tiles: int) -> void:
	ItemIcons.use_atlas(atlas, tile, tiles)
	refresh_counts()


## The character's state changed: the hotbar is shown anew at the end of the frame,
## once however many events of the server changed it (a craft finished tells the bag,
## the queue and a line at once).
func _counts_later() -> void:
	if not _counts_due:
		_counts_due = true
		refresh_counts.call_deferred()


## Shows the bag's first row on the hotbar: each item with how many there are and its
## number (its key with a keyboard, as in the bag); then the hands and the bag button.
func refresh_counts() -> void:
	_counts_due = false
	var slots: Array = game.character.slots()
	var own = game.character.inventory
	if dueling:
		_show_duel_things()
	for i in hotbar_slots.size():
		if dueling:
			break
		var s = slots[i]
		hotbar_slots[i].texture = ItemIcons.of_stack(s)
		hotbar_slots[i].number = "×%d" % s[1] if s != null and s[1] > 1 else ""
		hotbar_slots[i].strip_of(own, i)
		hotbar_slots[i].grade = ItemIcons.glow_of(s)
		hotbar_slots[i].star = ItemIcons.Inventory.is_trophy(s)
		hotbar_slots[i].liked = s != null and game.settings.favourite(s[0])
		# A weapon with nothing in the bag to shoot shows inactive.
		hotbar_slots[i].inactive = s != null and FactChips.unarmed(own, s[0])
		hotbar_slots[i].key = Keys.names("slot_%d" % (i + 1))
	# A change of the bag (each pickup) leaves the action's label for a moment.
	_update_hands(false)
	_fit_bag_meter()
	_bag_meter.queue_redraw()


## How many things a duel's hotbar takes: on a screen held upright as many as fit across it with no arrows, so that
## none is scrolled to in a fight (DUEL_LEAST at least: with a large interface the arrows are there); else all.
func _duel_most() -> int:
	if not portrait or size == Vector2.ZERO:
		return hotbar_slots.size()
	var room := size.x - 2 * MARGIN - (2 * SLOT + 12 + 3 * GAP + 8)
	return clampi(floori(room / (SLOT + GAP)), DUEL_LEAST, hotbar_slots.size())


## A duel's hotbar: its things anew (Duel.things), each cell the first stack of its thing in the
## bag with how many there are in all; laid out again when their number changed.
func _show_duel_things() -> void:
	var slots: Array = game.character.slots()
	var things := Duel.things(slots, _duel_most())
	var was := duel_items.size()
	duel_items = things
	var own = game.character.inventory
	for i in hotbar_slots.size():
		var cell = hotbar_slots[i]
		var id: String = things[i] if i < things.size() else ""
		var at := -1
		for j in slots.size():
			if id != "" and slots[j] != null and slots[j][0] == id:
				at = j
				break
		var n: int = game.character.count(id) if id != "" else 0
		cell.texture = ItemIcons.of_item(id) if id != "" else null
		cell.number = "×%d" % n if n > 1 else ""
		if at >= 0:
			cell.strip_of(own, at)
		else:
			cell.fill = -1.0
		cell.grade = ItemIcons.glow_of(slots[at]) if at >= 0 else -1
		cell.star = false
		cell.liked = id != "" and game.settings.favourite(id)
		cell.inactive = id != "" and FactChips.unarmed(own, id)
		cell.key = Keys.names("slot_%d" % (i + 1))
	if things.size() != was and size != Vector2.ZERO:
		_place()


## A duel's band came or went (DuelBar, `on`): the hotbar shows both hands and the bag's weapons and
## medicine underlined in the duel's colour, the action button takes the duel's look; the state, the
## minimap and the buttons round it (levels, camera, photo) are hidden (the user's ask, 2026-12-22);
## the build and farming modes are left, the card of a player closes. The top row stays (the bag, the
## chat, the menu).
func set_dueling(on: bool) -> void:
	if on == dueling:
		_place_top()
		return
	dueling = on
	if on:
		for mode in [game.build, game.farm]:
			mode.leave()
		if person != null:
			person.close()
			animal.close()
	else:
		duel_items = []
	minimap.visible = not on
	# The bar between the hands and the things in the duel's colour.
	(_bar_sep.get_child(0) as ColorRect).color = UiStyle.DUEL if on else UiStyle.HIGHLIGHT
	_show_level()
	_show_cross()
	refresh_counts()
	hotbar.queue_redraw()
	_place()


## The hotbar's bottom edge in a duel, in the duel's colour (UiStyle.DUEL_LOOK), as thick as the
## panel's dark edge: as the build and farming bars mark their modes (BuildBar._draw_frame).
func _draw_bar_edge() -> void:
	if not dueling:
		return
	var colour: Color = UiStyle.ACTION_LOOKS[UiStyle.DUEL_LOOK][0]
	hotbar.draw_rect(Rect2(0.0, hotbar.size.y - BuildBar.EDGE_WIDTH, hotbar.size.x, BuildBar.EDGE_WIDTH), colour)


## Makes the bag's tab as wide as its divisions, a division of BAG_DIVISION pixels and
## a pixel between a slot (at least the room of its line of the weight), so a bigger bag
## has more of the same divisions and a longer tab; laid out again when that changes the
## width.
func _fit_bag_meter() -> void:
	var inv = game.character.inventory
	var n: int = maxi(inv.slots.size(), 1)
	var w := float(maxi(n * (BAG_DIVISION + 1) - 1, UiStyle.weight_width(inv.weight_limit) + 6) + 10)
	if _bag_meter.custom_minimum_size.x == w:
		return
	_bag_meter.custom_minimum_size.x = w
	_bag_meter.size.x = w
	_place()


## The top of the interface: the statistics over it when shown, under them the state
## on the left, the buttons on the right, the minimap under the buttons with the level
## buttons on its left and the camera cross under it (under both when the map is small,
## kept on the screen). The statistics take the room
## left of the buttons when PerfPanel.WIDTH fits there (a wide screen); else they go
## across the whole top and everything moves down under them (a phone held upright).
## Their width stays as it is while their numbers change. A duel's band (DuelBar) goes across the
## top while it shows, everything else under it.
## The left edge of the column of the minimap, its level buttons and the camera cross.
func _right_column() -> float:
	var x: float = minimap.position.x
	var lv := level_shown()
	if lv != null:
		x = minf(x, lv.position.x)
	for c: Control in [cross_shown(), photo_side]:
		if c != null and c.visible:
			x = minf(x, c.position.x)
	return x


func _place_top() -> void:
	var w := size.x
	top_row.fit(w - 2 * MARGIN - 6 - STATE_ROOM)
	top_row.reset_size()
	var column := top_row.size.x
	level_box.reset_size()
	level_fold.reset_size()
	var lv := level_shown()
	var level := lv.size.x + 6 if lv != null else 0.0
	column = maxf(column, minimap.size.x + level)
	var top := MARGIN
	var left := MARGIN
	if perf.visible:
		var beside := w - 3 * MARGIN - column
		perf.width = perf.WIDTH if perf.WIDTH <= beside else w - 2 * MARGIN
		perf.position = Vector2(MARGIN, MARGIN)
		perf.size = Vector2(perf.width, 0)
		left += perf.size.y + 6
		if perf.width > beside:
			top = left
	# A duel's band (DuelBar) across the top: everything else moves down under it.
	if duel_bar != null:
		duel_bar.top = top if not perf.visible else left
		var band: float = duel_bar.band_height()
		if band > 0.0:
			top = duel_bar.top + band + 6
			left = maxf(left, top)
	_left.position = Vector2(MARGIN, left)
	top_row.position = Vector2(w - MARGIN - top_row.size.x, top)
	minimap.position = Vector2(w - MARGIN - minimap.size.x, top_row.position.y + top_row.size.y + 6)
	for c: Control in [level_box, level_fold]:
		c.position = Vector2(minimap.position.x - 6 - c.size.x, minimap.position.y)
	# The cross and its folded button under the minimap, their right edges on the map's (user
	# 2026-12-19); under the level buttons too where wider. Folded, the photo mode's button
	# stands right of it, the right edges its (left to right: camera, photo; user 2026-12-21).
	var right := minimap.position.x + minimap.size.x
	photo_side.reset_size()
	var photo := photo_side.size.x + 2 if photo_buttons and camera_buttons else 0.0
	for c: Control in [camera_box, camera_fold]:
		c.reset_size()
		var cx := right - c.size.x - (photo if c == camera_fold else 0.0)
		var below := minimap.position.y + minimap.size.y
		if lv != null and cx < lv.position.x + lv.size.x:
			below = maxf(below, lv.position.y + lv.size.y)
		c.position = Vector2(cx, below + 6)
	photo_side.position = Vector2(right - photo_side.size.x, camera_fold.position.y)
	_top_room = maxf(minf(top_row.position.x, minimap.position.x - level) - 6 - MARGIN, 0.0)
	_fit_state()
	if asks == null:
		_set_toast_room(_top_room)


## The state as wide as fits between the left edge and the top row (VitalsPanel.fit).
## While it does not show, and in a duel, its box is hidden: empty, it left its gap over what stands under it (a
## toast, a hint), which began lower than the buttons on the right (the owner's ask, 2026-12-22).
func _fit_state() -> void:
	if vitals == null or top_row == null or size == Vector2.ZERO:
		return
	var state: Control = vitals.get_parent()
	state.visible = not dueling and vitals.visible
	vitals.fit(size.x - MARGIN - top_row.first_width() - 6 - _left.position.x)
	_left.reset_size()
	if bag != null:
		bag.keep_state(_left.position.y + vitals.get_combined_minimum_size().y)


## The room of the toasts beside the column on the right, before the asks take of it (place_asks).
var _top_room := 200.0


## The least width a toast is wrapped to, in its own pixels: narrower, its words break in the middle.
const TOAST_LEAST := 140.0
## How tall a toast of one line stands with the room under it.
const TOAST_TALL := 28.0


## Lets the toasts be `room` wide, those shown wrapped anew, and the newcomer's line over them (NextStep.fit); where
## that is less than TOAST_LEAST (a large interface on a phone held upright), they are drawn smaller (Kit.shrink).
func _set_toast_room(room: float) -> void:
	next_step.fit(room)
	var k := Kit.shrink(TOAST_LEAST, room, Kit.up_of(self))
	if room / k == toast_room and is_equal_approx(toasts.scale.x, k):
		return
	toast_room = room / k
	for list: Control in [toasts, _server_notes]:
		list.scale = Vector2.ONE * k
		for h: Control in list.get_children():
			_fit_toast(h.get_child(0))
	_fit_lists()


## Keeps the clock's right edge on the hotbar's as its text and icons change width.
func _align_clock() -> void:
	_fit_clock()
	var bar: Control = _shown_bar()
	# A mode's bar: under its palette's right end, where the hotbar's would be.
	var right: float = bar.size.x if bar == hotbar else (bar as BuildBar).right_edge()
	clock_panel.position.x = maxf(MARGIN, bar.position.x + right - clock_panel.size.x * clock_panel.scale.x)


## The clock as wide as what it shows; drawn smaller where the screen is too narrow for it (Kit.shrink).
func _fit_clock() -> void:
	var wide := clock_panel.get_combined_minimum_size().x
	if not is_equal_approx(clock_panel.size.x, wide):
		clock_panel.size.x = wide
	clock_panel.scale = Vector2.ONE * Kit.shrink(maxf(wide, CLOCK_WIDTH), size.x - 2 * MARGIN, Kit.up_of(self))


## How wide the clock may stand on the screen, in the HUD's pixels.
func _clock_wide() -> float:
	return maxf(clock_panel.size.x, CLOCK_WIDTH) * clock_panel.scale.x


## How far the clock reaches under the bar, overlapping its outline, in the HUD's pixels; 0 in a duel, which hides it.
func _under_bar() -> float:
	return 0.0 if dueling else clock_panel.size.y * clock_panel.scale.y - 2.0


## The room of the bar at the bottom (the hotbar, or a mode's bar), in the HUD's pixels: its
## height, and across as much as a bar may take there, between the stick and the buttons
## of a touch screen when it sits beside them, else the screen less its margins. The strip
## of keys of the music window lies over it (MusicWindow.dock).
func bottom_bar_rect() -> Rect2:
	var bar := _shown_bar()
	var left := float(MARGIN)
	var right := size.x - MARGIN
	if touch and bar.position.y + _bar_height() > _controls_top():
		var gap := _controls_gap()
		left = gap.x
		right = gap.y
	return Rect2(left, bar.position.y, right - left, _bar_height())


## The top of the stick and the buttons, in the HUD's pixels: a bar that has no room between them stands over it.
func _controls_top() -> float:
	return minf(stick_home.y, _buttons_top())


## The free span between the touch controls of the two corners, in the HUD's pixels: x its
## left edge, y its right (the stick and the buttons trade sides «для левши»). The shield's button keeps its place in it
## all the while a shield is in a hand, so that the bar does not move when an enemy comes.
func _controls_gap() -> Vector2:
	var stick_w: float = stick.size.x * stick.scale.x
	if left_handed:
		return Vector2(_jump.position.x + _jump.size.x * _jump.scale.x + 8, stick_home.x - 8)
	return Vector2(stick_home.x + stick_w + 8, _jump.position.x - 8)


## The bar shown at the bottom: the hotbar, or the build or the farming mode's bar.
func _shown_bar() -> Control:
	if build_bar != null and build_bar.visible:
		return build_bar
	if farm_bar != null and farm_bar.visible:
		return farm_bar
	return hotbar


## The bar of the mode shown takes another room: a tab with fewer buttons, the copy tool's in place of the shapes, a ready
## blueprint with its own. Placed anew, as from where it stood it would grow to the right and down only, past the screen's
## edge, and leave the clock under it behind.
func _on_mode_bar_resized() -> void:
	var bar := _shown_bar()
	if bar != hotbar and bar.get_combined_minimum_size() != _mode_bar_size:
		_place()


## How tall the bar shown at the bottom stands on the screen, in the HUD's pixels.
func _bar_height() -> float:
	var bar := _shown_bar()
	return bar.size.y * bar.scale.y


## The build mode came or went: its bar in the hotbar's place, or the hotbar back.
func show_build(on: bool) -> void:
	build_bar.visible = on
	hotbar.visible = not on and not farm_bar.visible
	if on:
		build_bar.refresh()
	_place()
	_update_hands()


## The farming mode came or went: its bar in the hotbar's place, or the hotbar back.
func show_farm(on: bool) -> void:
	farm_bar.visible = on
	hotbar.visible = not on and not build_bar.visible
	if on:
		farm_bar.refresh()
	_place()
	_update_hands()


## Shows what each hand holds and marks the hand in use and the blocks in the hands;
## called when any of it changes.
func _update_hands(name_now := true) -> void:
	var c = game.controls
	var free: bool = game.rules.free_build
	var own = game.character.inventory
	for h in 2:
		var slot = _hand_left if h == 0 else _hand_right
		var id: String = c.hands[h]
		slot.selected = c.active == h
		slot.texture = ItemIcons.of_item(id) if id != "" else ItemIcons.picture("hand_left" if h == 0 else "hand")
		var n: int = game.character.count(id) if id != "" else 0
		slot.fade = 0.5 if id != "" and n == 0 and not (free and c.use_of(h) == "place") else 1.0
		slot.number = "×%d" % n if n > 1 else ""
		# A light burns down in the hand: the second hand holds the second one lit.
		var k := 1 if h == 1 and c.hands[0] == id and n > 1 else 0
		slot.inactive = FactChips.unarmed(own, id)
		# A light held: how much of it is left to burn; a worn tool: of the one that wears next.
		var left: float = own.durability_left_of(id) if id != "" and n > 0 else -1.0
		slot.strip = HotbarSlot.STRIP_TOOL
		slot.ground = own.ground_share_of(id) if left >= 0.0 else 0.0
		if id != "" and n > 0 and Items.burns(id) > 0.0:
			left = game.character.burn_left(id, k)
			slot.strip = HotbarSlot.STRIP_LIGHT
		slot.fill = left
		_blink_worn(h, id, n, left)
	var slots: Array = game.character.slots()
	for i in hotbar_slots.size():
		var item: String = slots[i][0] if slots[i] != null else ""
		if dueling:
			item = duel_items[i] if i < duel_items.size() else ""
		hotbar_slots[i].selected = item != "" and c.held() == item
		hotbar_slots[i].tag = "" if item == "" else ("[l]" if c.hands[0] == item else ("[r]" if c.hands[1] == item else ""))
	_name_action(name_now)
	# Pressed down while the fishing line is in the water, or while the build mode builds.
	action_button.latch(_action_latched())
	_tint_action()
	_picture_action()


## The action button's picture: what the hand in use holds, bare hands for nothing, a drop where it drinks the water ahead.
func _picture_action() -> void:
	var c = game.controls
	var held: String = c.held()
	var pic: Texture2D = ItemIcons.of_item(held) if held != "" else null
	action_button.icon = pic if pic != null else ItemIcons.picture("hand_left" if c.active == 0 else "hand")
	# Joining the work near (Crew): two people instead of the hand's thing.
	if game.crew != null and game.crew.offered():
		action_button.icon = UiStyle.icon("crew")
	elif action_button.text == "[have_a_drink]":
		action_button.icon = ItemIcons.picture("drop")


## Hand `h` shows `n` of thing `id` with the share `left` of the tool left. When that is less than it showed last, a
## stroke wore the tool: about to break, it blinks once (HotbarSlot.blink) in the hand and in its cell of the hotbar, as
## the blow lands (Controls.STRIKE), with its sound and its bits. One that only lies in the bag never does (the user's
## picks 2026-12-22), nor does a watering can: it has less water, that is all (its `empties_to`).
func _blink_worn(h: int, id: String, n: int, left: float) -> void:
	var was: Array = _hands_shown[h]
	_hands_shown[h] = [id, n, left]
	if id != was[0] or n != was[1] or left < 0.0 or left >= was[2] or left > HotbarSlot.LOW \
			or Items.get_item(id).get("empties_to", "") != "":
		return
	var after: float = game.controls.cooldown * game.controls.STRIKE
	(_hand_left if h == 0 else _hand_right).blink(after)
	var own = game.character.inventory
	for i in hotbar_slots.size():
		# Its cell: of several such tools the most worn one wears (Inventory.wear_tool), the one with as much left.
		var s = own.slots[i]
		if i == duel_items.find(id) or not dueling and s != null and s[0] == id and own.durability_left(i) == left:
			hotbar_slots[i].blink(after)


## The action button's colour by the mode: gold as usual, another in the build mode and
## in the farming mode, burgundy in a duel, lilac while it joins the work near (UiStyle.ACTION_LOOKS).
func _tint_action() -> void:
	var mode := 1 if game.build.on else (2 if game.farm.on else (UiStyle.DUEL_LOOK if dueling else \
			(3 if game.crew != null and game.crew.offered() else 0)))
	if mode == _action_mode:
		return
	_action_mode = mode
	var look: Array = UiStyle.ACTION_LOOKS[mode]
	Kit.octagon_look(action_button, look[0], look[1], look[2] if look.size() > 2 else UiStyle.DARK_INK)
	for state in ["normal", "hover", "disabled", "pressed", "hover_pressed"]:
		var box: StyleBox = action_button.get_theme_stylebox(state)
		box.content_margin_left = 4
		box.content_margin_right = 4


## Whether the action button stays pressed down: the fishing line is in the water, the build or the farming mode works, or
## the button is locked (WorkLock).
func _action_latched() -> bool:
	var lock = game.controls.work_lock
	return game.character.line_cast() or game.build.auto or game.farm.auto or game.crew != null and game.crew.helping != 0 \
		or lock.on


## The hands and the hotbar anew: a step «hotbar» of a tap timed (PerfPanel.step_in).
func refresh_hands() -> void:
	_look_loaded()
	perf.step_in("hotbar")
	_update_hands()
	perf.step_out()


## The action button's label anew for what is in front of the player now
## (Controls.action_name).
func refresh_action() -> void:
	_name_action(true)


## The action button's label (Controls.action_name, ~2 ms on a PC: what is in front is
## looked over) worked out again when `now`, the hand's thing changed or ACTION_NAME_MS
## passed; not at every change of the bag (each pickup, several a second).
func _name_action(now: bool) -> void:
	var held: String = game.controls.held()
	var at := Time.get_ticks_msec()
	if not now and held == _named_held and at - _named_at < ACTION_NAME_MS:
		return
	_named_held = held
	_named_at = at
	perf.step_in("action name")
	var text: String = game.controls.action_name()
	perf.step_out()
	if action_button.text != text:
		action_button.text = text
		_picture_action()


## The work near to join changed, or the help (Crew): the action button's look and word anew.
func _on_crew_changed() -> void:
	refresh_hands()
	refresh_action()


## A tap on hand `hand` of the hotbar; with the list of tools open it only closes it.
func tap_hand(hand: int) -> void:
	if hand_tools != null and hand_tools.is_open():
		hand_tools.close()
		return
	var c = game.controls
	if c.active != hand:
		c.set_active(hand)
	else:
		c.cycle_tool()


func _select_slot(i: int) -> void:
	game.controls.select_slot(i)


## The hotbar's cells a stack carried in the bag may be let go on (SlotDrag.far): the
## hands, then the bag's first row; only those shown.
func drop_cells() -> Array:
	var out := []
	if hotbar == null or not hotbar.is_visible_in_tree():
		return out
	for c in [_hand_left, _hand_right] + ([] if dueling else hotbar_slots):
		if c.is_visible_in_tree():
			out.append(c)
	return out


## Which hand cell `cell` of the hotbar is: 0 the left, 1 the right, -1 neither.
func hand_of(cell: Control) -> int:
	return 0 if cell == _hand_left else (1 if cell == _hand_right else -1)


## Which slot of the hotbar (of the bag's first row) cell `cell` is, -1 none (a duel's things).
func slot_of(cell: Control) -> int:
	return -1 if dueling else hotbar_slots.find(cell)


## The keys were bound anew («Клавиши», Keys): the help and the hotbar's keys follow.
func keys_changed() -> void:
	_place_keys()
	refresh_counts()


func show_keys(on: bool) -> void:
	_place()
	_keys.visible = on and not touch and not bag.visible


## True when the chat and the gestures show: on a server always, in single player when
## the setting «Чат и жесты» says so (`solo`).
func social(solo: bool) -> bool:
	return game.link.join_url != "" or solo


## Shows or hides the chat and gesture buttons as the setting `solo` asks, the gestures also where there
## is an animal to whistle to (watch); hidden, an open chat or wheel closes.
func show_social(solo: bool) -> void:
	var on := social(solo)
	var hands := on or _own_animal
	if _chat_button.visible == on and _gesture_button.visible == hands:
		return
	_chat_button.visible = on
	_gesture_button.visible = hands
	if not on and chat != null:
		chat.close()
	if not hands and gesture_wheel != null:
		gesture_wheel.close()
	_place()


## The animals of `wildlife` (RemoteWildlife) are watched: once one of them is the player's own, the gestures show
## in single player too, for the whistle that calls it.
func watch(wildlife) -> void:
	for a in wildlife.animals:
		_on_animal_tended(a)
	wildlife.tended.connect(_on_animal_tended)


func _on_animal_tended(a) -> void:
	if not _own_animal and a.owner >= 0 and a.owner == game.land.me():
		_own_animal = true
		show_social(game.settings.value("solo_social"))


## Shows or hides the statistics button of the top row («Интерфейс» → «Кнопка
## статистики»); the panel itself stays as it is (F3 and «Тестирование» open it too).
func show_stats_button(on: bool) -> void:
	if stats_button.visible == on:
		return
	stats_button.visible = on
	_place()


# --- Statistics and menu ---------------------------------------------------------
