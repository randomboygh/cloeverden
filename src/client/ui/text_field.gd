extends Node
## What every text field of the game's interface gets (TextField.fit), as the sign's lines
## first did on the phone (2026-11-09/11):
## - a field not being edited takes the keys (and the phone's keyboard comes up) as the finger
##   or the mouse button lifts over it, as every button acts (user 2026-12-15): a cover over it
##   (a Button with nothing drawn) takes the press, so a touch that began on it and went on to
##   scroll its list takes nothing (DragScroll lets the cover's press go), and a lift off it
##   takes nothing either; the caret goes after the text then, and a lift on the clear button
##   (PullSearch's cross) empties the field as it takes the keys. While the field is edited the
##   cover is away: a tap moves the caret, a drag selects;
## - the caret goes after the text written when the field takes the keys (a phone's keyboard
##   is shown it before the tap's own place), and nothing is selected then;
## - the caret is drawn while the field is edited even when the window has no focus: on the
##   web the keyboard's hidden input takes the page's focus from the canvas, and a LineEdit
##   hides its caret without it;
## - on the web, the browser's tab hidden or shown again takes the keys from the field and
##   closes the keyboard, so the next tap opens it as the first time did (on Android a tab
##   switched and back left the keyboard up with no letter reaching the field); in the APK the
##   game put away (another app, the phone locked) and back does the same, since the phone hides
##   its keyboard then without the engine seeing it go (its height stayed, CameraRig._safe_rect);
## - on a touch screen a touch that begins off the field being edited (on the world, on a
##   button, on the window's empty place) lets the field go as the finger lifts, after a
##   button's action, and so the keyboard closes; one that begins on the field never does,
##   wherever the keyboard coming up moved the field from under the finger. While
##   the keyboard is up a touch leaves the page's focus with it (tools/web_patch.py reads `up`
##   below), so the keyboard stays up under a finger on a button or on another field, and the
##   window does not move under the finger; once the phone puts the keyboard away (`up`
##   false) a touch gives the canvas the focus as the engine does, and the next tap on a field
##   opens the keyboard again;
## - on the web, the phone putting the keyboard away (its back key, the keyboard's own arrow)
##   lets the field go, so a tap on that same field opens the keyboard again: kept, the
##   field asked for the keyboard only a frame after the finger lifted, outside the touch's
##   handler, where a phone's browser may open none (tools/web_patch.py, 2026-12-04).
## This node, a child of the field, watches the page's count of tab switches while the field
## has the keys, and the touches.

const DragScroll := preload("res://src/client/ui/drag_scroll.gd")

## Counts the page's tab switches and tells whether the keyboard is up: the visible area
## lower than the tallest seen at this width (strict, no `arguments`: CLAUDE.md).
const TABS := """
(function () {
	'use strict';
	if (window.cloeverden_tabs) {
		return;
	}
	var me = { gen: 0, up: false, tall: 0, wide: 0 };
	document.addEventListener('visibilitychange', function () {
		me.gen += 1;
	});
	function seen() {
		var v = window.visualViewport;
		return v ? v.height : window.innerHeight;
	}
	function check() {
		if (window.innerWidth !== me.wide) {
			me.wide = window.innerWidth;
			me.tall = 0;
		}
		var h = seen();
		if (h > me.tall) {
			me.tall = h;
		}
		me.up = h < me.tall * 0.85;
	}
	if (window.visualViewport) {
		window.visualViewport.addEventListener('resize', check);
	}
	window.addEventListener('resize', check);
	check();
	window.cloeverden_tabs = me;
})();
"""
## How often the count is read while the field has the keys, in seconds.
const EVERY := 0.25

static var _tabs = null

var _field: LineEdit
var _seen := 0
## The keyboard was seen up while the field had the keys.
var _was_up := false
var _in := 0.0
## The touch began off the field while it had the keys: it lets it go as it lifts.
var _armed := false
## The cover over the field while it is not edited, and where its press was, in the field.
var _cover: Button
var _press_at := Vector2.ZERO
## A press on the field being edited inside a list that scrolls by finger (DragScroll): where
## it was on the screen, the caret and the selection before it, and whether it went on to
## scroll the list (then the field keeps them and takes none of the finger's moves).
var _scroll_press := false
var _scroll_from := Vector2.ZERO
var _scroll_caret := 0
var _scroll_sel := Vector2i(-1, -1)
var _scrolling := false


## Makes `f` behave as every text field of the game does (see the top); returns it.
static func fit(f: LineEdit) -> LineEdit:
	f.select_all_on_focus = false
	# A finger dragging the selected text scrolls the list instead (_on_field_input).
	f.drag_and_drop_selection_enabled = false
	f.focus_entered.connect(_to_end.bind(f))
	f.editing_toggled.connect(_force_caret.bind(f))
	if OS.has_feature("web"):
		if _tabs == null:
			JavaScriptBridge.eval(TABS, true)
			_tabs = JavaScriptBridge.get_interface("cloeverden_tabs")
	var watch = (load("res://src/client/ui/text_field.gd") as GDScript).new()
	watch._field = f
	watch._cover = _cover_of(f)
	watch._cover.gui_input.connect(watch._on_cover_input)
	watch._cover.pressed.connect(watch._take)
	f.gui_input.connect(watch._on_field_input)
	f.focus_entered.connect(watch._watch.bind(true))
	f.focus_exited.connect(watch._watch.bind(false))
	f.add_child(watch)
	return f


## A button over all of `f` with nothing drawn, acting as the press lifts (see the top).
static func _cover_of(f: LineEdit) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_IBEAM
	var none := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(state, none)
	b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	f.add_child(b, false, Node.INTERNAL_MODE_FRONT)
	return b


static func _to_end(f: LineEdit) -> void:
	f.caret_column = f.text.length()


static func _force_caret(on: bool, f: LineEdit) -> void:
	f.caret_force_displayed = on


func _ready() -> void:
	_watch(_field.has_focus())


func _on_cover_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_press_at = event.position


## The field being edited: a finger that drags from it past DragScroll's deadzone scrolls the list
## (DragScroll takes a touch that begins on a field) and the field keeps the keys, its caret and
## its selection as they were before the press (user 2026-12-15); a tap still moves the caret.
## The press, the moves and the lift reach this before the field itself (gui_input).
func _on_field_input(event: InputEvent) -> void:
	var b := event as InputEventMouseButton
	if b != null and b.button_index == MOUSE_BUTTON_LEFT:
		if b.pressed:
			_scroll_press = _in_scrolled_list()
			_scrolling = false
			_scroll_from = b.global_position
			_scroll_caret = _field.caret_column
			_scroll_sel = Vector2i(_field.get_selection_from_column(), _field.get_selection_to_column()) \
				if _field.has_selection() else Vector2i(-1, -1)
		elif _scrolling:
			_scroll_press = false
			_scrolling = false
			_field.accept_event()
			_keep_caret()
		else:
			_scroll_press = false
		return
	var m := event as InputEventMouseMotion
	if m == null or not _scroll_press or not (m.button_mask & MOUSE_BUTTON_MASK_LEFT):
		return
	if not _scrolling:
		var scale := _field.get_global_transform_with_canvas().get_scale().x
		if m.global_position.distance_to(_scroll_from) <= DragScroll.DEADZONE * maxf(scale, 1.0):
			return
		_scrolling = true
	_field.accept_event()
	_keep_caret()


## Puts the caret and the selection back as they were before the press that scrolled.
func _keep_caret() -> void:
	_field.deselect()
	_field.caret_column = _scroll_caret
	if _scroll_sel.x >= 0:
		_field.select(_scroll_sel.x, _scroll_sel.y)


## Whether the field stands in a list that scrolls by finger (Kit.scroll, DragScroll).
func _in_scrolled_list() -> bool:
	var n := _field.get_parent()
	while n != null:
		if n is ScrollContainer and DragScroll.of(n) != null:
			return true
		n = n.get_parent()
	return false


## The lift of a tap on the cover: the field takes the keys (its FOCUS_ENTER shows the
## keyboard, inside the touch's own handler on the web); one on the clear button empties it.
func _take() -> void:
	if _field.clear_button_enabled and _field.text != "" and _field.editable and _on_clear(_press_at):
		_field.clear()
	if _field.is_inside_tree():
		_field.grab_focus()


## Whether `at` (in the field) is over its clear button, as LineEdit tells it.
func _on_clear(at: Vector2) -> bool:
	var icon := _field.get_theme_icon("clear")
	var room := _field.get_theme_stylebox("normal").get_margin(SIDE_RIGHT)
	return icon != null and at.x > _field.size.x - icon.get_width() - room


## The phone app put away or back: the field lets the keys go (see the top).
func _notification(what: int) -> void:
	if (what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_RESUMED) \
			and _field != null and _field.has_focus():
		_field.release_focus()
		DisplayServer.virtual_keyboard_hide()


## Reads the count and the touches only while the field has the keys.
func _watch(on: bool) -> void:
	if _cover != null:
		_cover.visible = not on
	set_process(on and _tabs != null)
	set_process_input(on)
	_armed = false
	if on and _tabs != null:
		_seen = int(_tabs.gen)
		_in = EVERY
		_was_up = false


func _process(delta: float) -> void:
	_in -= delta
	if _in > 0.0:
		return
	_in = EVERY
	var gen := int(_tabs.gen)
	if gen != _seen:
		_seen = gen
		_field.release_focus()
		DisplayServer.virtual_keyboard_hide()
		return
	var up := bool(_tabs.up)
	if _was_up and not up:
		_field.release_focus()
		DisplayServer.virtual_keyboard_hide()
	_was_up = up


## A touch that began off the field lets it go as the finger lifts, once the interface has
## had the touch (a button acts first), unless the field took the keys again or another one
## did. Where the finger lifts does not matter: the keyboard coming up moves the field.
func _input(event: InputEvent) -> void:
	if not event is InputEventScreenTouch or event.index != 0:
		return
	if event.pressed:
		_armed = not _field.get_global_rect().has_point(event.position)
	elif _armed:
		_armed = false
		_let_go.call_deferred()


func _let_go() -> void:
	if _field.has_focus():
		_field.release_focus()
