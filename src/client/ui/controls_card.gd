extends "res://src/client/ui/kit/callouts.gd"
## The controls card (the user's picks 2026-12-22, queue 2ш item 5): what walks the character and what the buttons of
## the screen do, said at the buttons themselves over the darkened world, the character standing in a light. On a
## touch screen: the stick, the action and the jump, a tap on the world, the knowledge book and the bag, the level, the
## camera, a finger held on a button; with a keyboard: the keys that walk round the character, the mouse's hands, and at
## each part of the screen its key as it is bound now (Keys). Only what the player has is taught: a hidden button gets
## no words, two fingers are told of where they turn the camera (the setting «Камера двумя пальцами»).
##
## It opens by itself once, as a player who never ran the game enters their first world (EntryCards, the setting
## `controls_due`), and again from «Настройки → Интерфейс» or by the key H (Hud.open_controls, toggle_help).

const Journal := preload("res://src/shared/log/journal.gd")
const UiFit := preload("res://src/client/common/ui_fit.gd")
const Keys := preload("res://src/client/input/keys.gd")
const Body := preload("res://src/shared/game/body.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

## How far the light reaches past the character, and the least and the most it reaches at all.
const LIGHT_ROOM := 18.0
const LIGHT_LEAST := 26
const LIGHT_MOST := 90
## The character moved less than this on the screen moves nothing of the card, UI pixels.
const STILL := 4.0
## The side of a walking key's cap, and the width of «Понятно» with a keyboard.
const CAP_SIDE := 22.0
const OK_WIDE := 160.0
## The group of «Понятно» (`ok_rect`).
const OK := &"controls_card_ok"
## The share of the usual size of a letter on this screen that what is said keeps at the least (`attempts`).
const LEAST_SHARE := 0.6
## The keys that do not close it: those that do nothing of the game on the screen.
const IDLE_KEYS := ["", "sneak", "action_hint", "stats", "ai_debug", "next_season", "rain", "fast_time"]
## The controls the tags keep off while they are left dark (the HUD's fields).
const DARK := ["hotbar", "clock_panel", "_bag_meter", "minimap", "menu_button", "photo_side", "vitals", "quick", "walk_panel", "_keys"]

var hud
## The middle of the character on the screen and how far the light reaches, as laid out for.
var _figure := Vector2.ZERO
var _light := 0
var _told := false


func _init(h) -> void:
	hud = h


func _process(delta: float) -> void:
	super(delta)
	# Read for a while with nothing touched: the camera does not begin to drift (CameraRig.idle).
	var view = hud.game.get("view")
	if view != null:
		view.wake()
	if not _told and takes():
		# Laid out by now; the browser test taps «Понятно» from this line.
		_told = true
		Journal.info("ui", "controls card takes taps: %s" % ok_rect())


func also_seen() -> Array:
	var now := _find_figure()
	if _figure.distance_to(now[0]) >= STILL or absi(_light - int(now[1])) >= STILL:
		_figure = now[0]
		_light = now[1]
	return [hud.touch, Keys.version, _figure, _light]


## The character's middle on the card, and how far the light round them reaches; the screen's middle and no light where
## they are not seen (the view from their eyes).
func _find_figure() -> Array:
	var game = hud.game
	var view = game.get("view")
	var none := [(size * 0.5).floor(), 0]
	if view == null or game.get("player") == null or view.first_person:
		return none
	var to_card := get_global_transform().affine_inverse()
	var at: Vector3 = game.player.position
	var feet: Vector2 = to_card * (view.screen_of(at) as Vector2)
	var head: Vector2 = to_card * (view.screen_of(at + Vector3(0.0, Body.HEIGHT * WorldData.CELL, 0.0)) as Vector2)
	var middle := ((feet + head) * 0.5).floor()
	if not Rect2(Vector2.ZERO, size).has_point(middle):
		return none
	return [middle, clampi(roundi(absf(feet.y - head.y) * 0.5 + LIGHT_ROOM), LIGHT_LEAST, LIGHT_MOST)]


func explain() -> void:
	also_seen()
	shade.light(_figure, _light)
	var here := Rect2(_figure, Vector2.ZERO).grow(_light)
	if hud.touch:
		_with_fingers(here)
	else:
		_with_keys(here)
	for part: String in DARK:
		var c: Control = hud.get(part)
		if not _lit.has(c):
			keep_off(c)


## With a large interface what is said may be drawn smaller, down to the usual size of the interface on this screen,
## before it covers the dark controls; on a touch screen a little smaller still as a last resort. With a keyboard what
## stands round the character is twice as large as the tags where it fits.
func attempts() -> Array:
	var up := Kit.up_of(self)
	var usual: float = hud.touch_px(1.0) if hud.touch else UiFit.pc_scale(minf(size.x, size.y) * up, 2)
	var good := [1.0]
	var small := []
	# Whole screen pixels to a pixel, so no line of a letter is thicker than the next.
	for px in range(ceili(up) - 1, 0, -1):
		if px >= usual - 0.01:
			good.append(px / up)
		elif px >= usual * LEAST_SHARE:
			small.append(px / up)
	var out := []
	for some: Array in [good, small]:
		for clear: bool in [true, false]:
			for k: float in some:
				for main: float in ([1.0] if hud.touch else [2.0, 1.0]):
					out.append([k * main, k, clear])
	return out


## Any key of the game closes it and does its own work: the words say what the key does, so it is tried at once.
func key_does(event: InputEventKey) -> String:
	var does := super(event)
	if does != "":
		return does
	var id := Keys.action_of(event.physical_keycode)
	if id == "help":
		return "close"
	return "" if id in IDLE_KEYS else "pass"


# --- What it says ----------------------------------------------------------------


## On a touch screen: the character's balloon over the light `here`, the hold and «Понятно» under it, and the buttons.
func _with_fingers(here: Rect2) -> void:
	var s: Dictionary = hud.game.settings.values
	var tap := "[controls_card_tap]" if s.tap_walk else "[controls_card_tap_near]"
	say("tap", func(n: int) -> Control: return Kit.balloon([Kit.picture("finger"), tap], n), here, ["up"],
		{"line": false, "gaps": [8.0, 4.0], "lines": [2, 3, 4], "tail": true, "main": true})
	say("ok", _hold_and_ok, here, ["down", "right", "left"],
		{"line": false, "gaps": [14.0, 8.0, 24.0, 40.0, 56.0, 72.0, 90.0], "lines": [2, 3], "main": true})
	_tag(hud.stick, "[controls_card_walk]")
	_tag(hud.action_button, "[controls_card_act]")
	_tag(hud._jump, "[controls_card_jump]")
	_tag_book_and_bag(false)
	_tag(hud.level_shown(), "[controls_card_level]")
	var cross: Control = hud.cross_shown()
	_tag(cross, "[controls_card_camera_fingers]" if s.camera_gestures else "[controls_card_camera]")
	if cross == null and s.camera_gestures:
		say("fingers", func(n: int) -> Control: return Kit.paper([Kit.picture("finger"), "[controls_card_fingers]"], n),
			"ok", ["down", "up", "left", "right"], {"line": false, "main": true})


func _hold_and_ok(lines: int) -> Control:
	var c := Kit.column(6)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(Kit.paper([Kit.picture("finger"), "[controls_card_hold]"], lines))
	c.add_child(_ok())
	return c


func _ok(wide := 0.0) -> Button:
	var b := Kit.accent_button("[got_it]", close, wide)
	b.add_to_group(OK)
	return b


## Where «Понятно» stands on the screen.
func ok_rect() -> Rect2:
	for b: Control in get_tree().get_nodes_in_group(OK):
		if is_ancestor_of(b) and b.is_visible_in_tree():
			return b.get_global_rect()
	return Rect2()


## With a keyboard and a mouse: the walking keys round the light `here`, a hand on each button of the mouse, the jump
## and the action under them; then the parts of the screen with their keys.
func _with_keys(here: Rect2) -> void:
	for k: Array in [["walk_up", "up"], ["walk_left", "left"], ["walk_down", "down"], ["walk_right", "right"]]:
		var key: String = Keys.names(k[0])
		say(k[0], func(_n: int) -> Control: return Kit.key_cap(key, CAP_SIDE), here, [k[1]],
			{"line": false, "gaps": [4.0], "lines": [1], "slide": false, "main": true})
	var tap := "[controls_card_click]" if hud.game.settings.values.tap_walk else "[controls_card_click_near]"
	say("tap", func(n: int) -> Control: return Kit.balloon([tap], n), "walk_up", ["up"],
		{"line": false, "gaps": [4.0], "lines": [2, 3, 4], "tail": true, "main": true})
	say("left", func(n: int) -> Control: return Kit.paper(["[left_hand]", Kit.picture("mouse_big_left")], n),
		"walk_left", ["left"], {"line": false, "gaps": [7.0], "lines": [2], "slide": false, "main": true})
	say("right", func(n: int) -> Control: return Kit.paper([Kit.picture("mouse_big_right"), "[right_hand]"], n),
		"walk_right", ["right"], {"line": false, "gaps": [7.0], "lines": [2], "slide": false, "main": true})
	say("moves", _moves, "walk_down", ["down"], {"line": false, "gaps": [6.0], "lines": [1, 2], "slide": false, "main": true})
	say("ok", func(_n: int) -> Control: return _ok(OK_WIDE), "moves", ["down"],
		{"line": false, "gaps": [6.0], "lines": [1], "slide": false, "main": true})
	_tag_book_and_bag(true)
	_tag(hud.level_shown(), "[controls_card_level]", ["cut_down", "cut_up"])
	_tag(hud.minimap, "[key_map]", ["map"])
	_tag(hud.cross_shown(), "[controls_card_camera]", ["turn_left", "turn_right"])
	_tag(hud.hotbar, "[controls_card_slots]", ["slot_1", "–", "slot_8"])


## The jump and the action before the character, each with its key, side by side.
func _moves(lines: int) -> Control:
	var r := Kit.row(6)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(Kit.paper([_caps(["jump"]), "[controls_card_ledge]"], lines))
	r.add_child(Kit.paper([_caps(["act"]), "[controls_card_front]"], lines))
	return r


## A tag with `text` at control `c` (none when it is not on the screen), the caps of the keys of `actions` before it.
## It stands toward the middle of the screen: over a control in the lower half, beside one in the upper.
func _tag(c: Control, text: String, actions := []) -> void:
	if c == null or not c.is_visible_in_tree():
		return
	light(c)
	say(text, func(n: int) -> Control: return Kit.paper(([_caps(actions)] if not actions.is_empty() else []) + [text], n), c, _sides(c))


## Where the tag at control `c` stands, the first tried first.
func _sides(c: Control) -> Array:
	var at := rect_of(c).get_center()
	var inward := "left" if at.x > size.x * 0.5 else "right"
	return ["up", inward] if at.y > size.y * 0.5 else [inward, "down"]


## The knowledge book's button and the bag's (`keys`: each with its key). Side by side they have one tag at the book, a
## line for each as they stand: a tag of the bag's own would lie over the book. Where the buttons of the top take two
## lines (ButtonLines), each has its own.
func _tag_book_and_bag(keys: bool) -> void:
	var book: Control = hud.book_button
	var bag: Control = hud._bag_button
	var both := [[book, "[knowledge_book]", ["book"] if keys else []], [bag, "[key_bag]", ["bag"] if keys else []]]
	if not is_equal_approx(rect_of(book).position.y, rect_of(bag).position.y):
		for one: Array in both:
			_tag(one[0], one[1], one[2])
		return
	light(book)
	light(bag)
	say("[key_bag]", func(_n: int) -> Control: return _lines_of(both), book, _sides(book), {"lines": [1]})


## A tag of several lines, one for each of `rows` ([control, text, actions]): the caps of its keys, its words.
func _lines_of(rows: Array) -> Control:
	var c := Kit.column(3)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for row: Array in rows:
		var line := Kit.row(Kit.PAPER_GAP)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not row[2].is_empty():
			line.add_child(_caps(row[2]))
		line.add_child(UiStyle.label(row[1], UiStyle.DARK_INK))
		c.add_child(line)
	return Kit.paper([c])


## The caps of the first keys of `actions` as bound now, a word that is no action (a dash) between them as it is.
func _caps(actions: Array) -> Control:
	var r := Kit.row(2)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for id: String in actions:
		if Keys.action(id).is_empty():
			r.add_child(UiStyle.label(id, UiStyle.DARK_INK))
			continue
		var name: String = Keys.names(id)
		r.add_child(Kit.key_cap(name if name != "" else "?"))
	return r
