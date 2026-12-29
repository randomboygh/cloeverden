extends Control
## The hints of the interface's buttons with a mouse: the tooltip of the control under the
## pointer (its tooltip_text, or what its get_tooltip says there), shown after DELAY
## seconds beside the pointer in the same panel and at the same scale as the hint over
## the ground (Hud.show_tip), over every window and the main menu. Godot's own tooltips
## are off (`gui/timers/tooltip_delay_sec` in project.godot): they came at the screen's
## own pixel size, unlike the rest of the interface. A hint naming a key (Keys.tip) names
## it as bound now. Nothing shows for a button whose hint says only what its label already
## says («Назад»). `game` is the Main node.
##
## On a touch screen (queue 2м item 6) a finger held HOLD_MS still on a control with a hint
## shows it over the control, centred, while the finger stays and for a while after it lifts
## (`_stay_ms`: the finger covers what it is held on), till the next touch or till the control
## goes or moves away; the control forgets that press, so lifting the finger then does nothing
## (`_forget`). A control that does something of its own on a hold (the action button, a hotbar
## cell that opens the book, the camera's turn buttons, the quick needs) shows no hint
## (`_holds_itself`), nor does one whose press can't be taken back. A hint naming a key drops the key there («Чат (C)» → «Чат»).

const Press := preload("res://src/client/common/press.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Keys := preload("res://src/client/input/keys.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## Seconds the pointer rests on a control before its hint shows.
const DELAY := 0.45
## The hint sits this far right of and below the pointer, in UI pixels (as Hud.show_tip).
const OFFSET := Vector2(12, 8)
## Milliseconds a finger rests on a control before its hint shows (as HotbarSlot.HOLD_MS).
const HOLD_MS := Press.HOLD_MS
## How far a held finger may move and still be held, in UI pixels (as HotbarSlot.HOLD_SLIP).
const HOLD_SLIP := Press.SLIP
## How long a held control's hint stays after the finger lifts, in milliseconds: STAY_MS and
## LETTER_MS for each letter of it, no longer than STAY_MOST_MS.
const STAY_MS := 750
const LETTER_MS := 25
const STAY_MOST_MS := 3000
## The gap between a held control's top and its hint, in UI pixels.
const ABOVE := 4.0
## The meta of a control that does something of its own on a hold: it shows no hint then.
const OWN_HOLD := &"own_hold"

var game
var _panel: PanelContainer
var _label: Label
## The control the pointer is on and its hint, and how long it has rested there.
var _over: Control = null
var _text := ""
var _rest := 0.0
## A click, or the key the hint names (_its_key), hides it until the pointer goes to another control.
var _clicked := false
## The control under the first finger as it went down (null for none or a lifted finger),
## where it went down (screen pixels) and when (msec).
var _held: Control = null
var _held_at := Vector2.ZERO
var _held_ms := 0
## The control whose hint a finger has shown (null for none), where it was then (screen pixels),
## and when the hint goes (msec; 0 while the finger is still down).
var _told: Control = null
var _told_at := Vector2.ZERO
var _told_till := 0


func _init(g) -> void:
	game = g
	name = "ButtonTips"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UiStyle.theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = UiStyle.label()
	_panel.add_child(_label)
	_panel.visible = false
	add_child(_panel)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed or _its_key(event):
		_clicked = true
		_panel.visible = false
	if not _touch():
		return
	# The first finger: its emulated click reached the GUI before this touch, so the
	# control under the pointer now is the finger's (as TouchGuard takes it).
	var touch := event as InputEventScreenTouch
	if touch != null and touch.pressed and (touch.index == 0 or _told_till > 0):
		_hide_told()
	if touch != null and touch.index == 0:
		_let_go()
		if _told != null:
			_told_till = Time.get_ticks_msec() + _stay_ms(Lang.t(_text))
		if touch.pressed:
			_held = get_viewport().gui_get_hovered_control()
			_held_at = touch.position
			_held_ms = Time.get_ticks_msec()
			# The ring of a hold (Press) only where a hint will come of it.
			if _held != null and _tip_of(_held, true) != "" and not _holds_itself(_held):
				Press.begin(self, touch.position)
	elif event is InputEventScreenDrag and event.index == 0 and _held != null \
			and event.position.distance_to(_held_at) > HOLD_SLIP * _scale():
		_let_go()


## The finger rests on no control any more.
func _let_go() -> void:
	_held = null
	Press.end(self)


## The key the hint of the control under the pointer names is pressed: it does what a click there does, and what it
## opened may stand over the control, the pointer not having moved.
func _its_key(event: InputEvent) -> bool:
	return event is InputEventKey and event.pressed and is_instance_valid(_over) and _over.has_meta(Keys.TIP) \
		and Keys.action_of(event.physical_keycode) == _over.get_meta(Keys.TIP)


func _process(delta: float) -> void:
	if _touch():
		_process_touch()
		return
	var c: Control = null
	c = get_viewport().gui_get_hovered_control()
	var text := _tip_of(c)
	if c != _over or text != _text:
		if c != _over:
			_clicked = false
		_over = c
		_text = text
		_rest = 0.0
		_panel.visible = false
	if _text == "" or _clicked:
		return
	_rest += delta
	if _rest >= DELAY:
		_show(get_viewport().get_mouse_position())


## A finger held still long enough on a control with a hint: the hint over it, and the
## control forgets the press.
func _process_touch() -> void:
	if _over != null:
		_over = null
		_text = ""
	if _told_till > 0 and Time.get_ticks_msec() >= _told_till or not _stands():
		_hide_told()
	if _held == null:
		return
	if not is_instance_valid(_held) or not _held.is_visible_in_tree():
		_let_go()
		return
	if Time.get_ticks_msec() - _held_ms < HOLD_MS:
		return
	var c := _held
	var text := _tip_of(c, true)
	_let_go()
	if text == "" or _holds_itself(c) or not _forget(c):
		return
	_told = c
	_told_at = c.global_position
	_told_till = 0
	_text = text
	_show_over(c.get_global_rect())


## Whether the control whose hint a finger has shown is still where it was: not gone with its
## window, nor scrolled from under the hint.
func _stands() -> bool:
	return is_instance_valid(_told) and _told.is_visible_in_tree() \
		and _told.global_position.distance_to(_told_at) <= HOLD_SLIP * _scale()


## Hides the hint a finger has shown, if any.
func _hide_told() -> void:
	_panel.visible = false
	_told = null
	_told_till = 0


## How long hint `text` stays after the finger lifts, in milliseconds: a longer one is read longer.
static func _stay_ms(text: String) -> int:
	return mini(STAY_MS + LETTER_MS * text.length(), STAY_MOST_MS)


## Whether control `c` does something of its own when a finger is held on it.
static func _holds_itself(c: Control) -> bool:
	if c.has_meta(OWN_HOLD) or c.get("holds") == true or c.has_signal(&"held") and c.get("holds") == null:
		return true
	var b := c as BaseButton
	return b != null and (b.action_mode == BaseButton.ACTION_MODE_BUTTON_PRESS
		or not b.button_down.get_connections().is_empty())


## Makes control `c` forget the press of the finger on it, so its lift does nothing;
## false when it can't (it then shows no hint).
static func _forget(c: Control) -> bool:
	if c.has_method(&"cancel_tap"):
		c.call(&"cancel_tap")
		return true
	var b := c as BaseButton
	if b == null:
		return false
	# Disabling a button drops its press (BaseButton.set_disabled: press_attempt off), and
	# its look comes up at once: the lift then presses nothing.
	if not b.disabled:
		b.disabled = true
		b.disabled = false
	return true


## The hint of control `c` where the pointer is on it; empty for none, or for a button
## whose label says the same.
## `touch`: a finger's, whose hint names no key.
func _tip_of(c: Control, touch := false) -> String:
	if c == null or not c.is_visible_in_tree():
		return ""
	var text := c.get_tooltip(c.get_local_mouse_position()).strip_edges()
	if c is Button and Lang.t(text) == Lang.t((c as Button).text.strip_edges()):
		return ""
	# A hint naming a key (Keys.tip): the key as bound now; none under a finger.
	if text != "" and c.has_meta(Keys.TIP):
		if touch:
			return without_key(Lang.f(text, ["\uE000"]))
		return Lang.f(text, [Keys.names(c.get_meta(Keys.TIP))])
	return text


## Hint `text` filled with a private-use sign for its key, with the key and its brackets taken out
## («Чат (%s)» → «Чат»).
static func without_key(text: String) -> String:
	for pair in ["(\uE000)", "（\uE000）", "[\uE000]", "\uE000"]:
		text = text.replace(pair, "")
	return text.strip_edges().trim_suffix(":").strip_edges()


func _show(screen_pos: Vector2) -> void:
	var s := _scale()
	scale = Vector2(s, s)
	size = (get_viewport_rect().size / s).floor()
	_set_text(size.x - 4)
	var p := (screen_pos / s + OFFSET).floor()
	# Beside the pointer, kept on the screen: to its left or above it near an edge.
	if p.x + _panel.size.x > size.x - 2:
		p.x = screen_pos.x / s - _panel.size.x - 4
	if p.y + _panel.size.y > size.y - 2:
		p.y = screen_pos.y / s - _panel.size.y - 4
	_panel.position = p.clamp(Vector2.ZERO, (size - _panel.size).max(Vector2.ZERO)).floor()


## Puts the hint's text in the panel and shows it, wrapped by words when the panel would be
## wider than `most` UI pixels (a long hint on an upright phone).
func _set_text(most: float) -> void:
	_label.text = _text
	var frame := _panel.get_combined_minimum_size().x - _label.get_combined_minimum_size().x
	var wide := UiStyle.text_width(_text) > most - frame
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide else TextServer.AUTOWRAP_OFF
	_label.custom_minimum_size.x = most - frame if wide else 0.0
	_panel.visible = true
	_panel.reset_size()


## Shows the hint centred over screen rect `r` (a held control), below it when there's no
## room above, kept on the screen.
func _show_over(r: Rect2) -> void:
	var s := _scale()
	scale = Vector2(s, s)
	size = (get_viewport_rect().size / s).floor()
	_set_text(size.x - 4)
	var top := r.position / s
	var bottom := r.end / s
	var p := Vector2((top.x + bottom.x - _panel.size.x) * 0.5, top.y - ABOVE - _panel.size.y)
	if p.y < 2:
		p.y = bottom.y + ABOVE
	_panel.position = p.clamp(Vector2(2, 2), (size - _panel.size - Vector2(2, 2)).max(Vector2.ZERO)).floor()


## The interface's scale: the HUD's, as the hint over the ground has it.
func _scale() -> float:
	if game.hud != null and game.hud.scale.x > 0.0:
		return game.hud.scale.x
	return 1.0


func _touch() -> bool:
	return game.controls == null or game.controls.touch
