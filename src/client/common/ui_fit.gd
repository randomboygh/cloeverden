extends RefCounted
## How large the interface is drawn and in which part of the screen: the game's (HudLayout.fit, CameraRig) and the main
## menu's scene, which loads neither (src/client/start.gd), so both come out the same to the pixel.

## UI height the scale aims for on the shorter side of the screen: on a phone exactly,
## so its windows fit any phone as they do the reference one (1200 px wide at ×3).
const TARGET_SIDE := 400.0
## The same on a computer's screen, held only one way: its interface is smaller, so a
## 1080 px tall screen gets ×1 (1920×1080 UI pixels), as much of the world shows around it.
const TARGET_SIDE_PC := 1080.0
## The steps along PC_SCALES the interface sizes (Choices.UI_SIZES) take on a computer.
const UI_STEPS := [-2, -1, 0, 1, 2]
const PC_SCALES := [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 8.0]
const Choices := preload("res://src/client/common/choices.gd")


## The interface's scale in `rect` (screen pixels) at interface size `ui_size`, and the screen's own, by which the touch
## controls go (HudLayout.touch_px): [scale, screen's scale]. On a computer the scale is a step of PC_SCALES picked
## from the shorter side (pc_scale); on a phone or a tablet (`turning`) it is a fraction of the whole
## `screen`'s shorter side (the whole screen, `rect` by default), so browser toolbars
## coming and going do not change it.
static func scales(rect: Rect2, ui_size: int, turning := false, screen := Vector2.ZERO) -> Array:
	if turning:
		var side := minf(screen.x, screen.y) if screen != Vector2.ZERO else minf(rect.size.x, rect.size.y)
		var own := side / TARGET_SIDE
		return [maxf(1.0, own * Choices.UI_SIZES[ui_size]), own]
	var short := minf(rect.size.x, rect.size.y)
	return [pc_scale(short, ui_size), pc_scale(short, 2)]


## The interface's scale on a computer whose screen (or window) is `side` pixels on its
## shorter side, at interface size `size`: the step of PC_SCALES nearest to
## side / TARGET_SIDE_PC (the lower one of two as near), moved by UI_STEPS[size].
static func pc_scale(side: float, size: int) -> float:
	var want := side / TARGET_SIDE_PC
	var at := 0
	for i in PC_SCALES.size():
		if absf(PC_SCALES[i] - want) < absf(PC_SCALES[at] - want) - 0.001:
			at = i
	return PC_SCALES[clampi(at + UI_STEPS[clampi(size, 0, UI_STEPS.size() - 1)], 0, PC_SCALES.size() - 1)]


## A screen held either way (a phone or a tablet): the world is as large in both.
static func turns() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


## The group of the windows (KitWindow) that keep their size and their layout while the phone's keyboard is up for a field of
## theirs: they only move for the field to stay in sight (kit/keys_lift.gd).
const KEEPS_SIZE := "keeps_size"
## How long after such a field let the keys go the browser's keyboard may still be on its way down, in milliseconds.
const KEYS_LEAVE := 1500
## A phone's keyboard made up for the tests and the pictures: this many screen pixels at the bottom while a field has the keys.
static var made_keys := 0.0
## On a phone's browser: the part seen and the whole canvas before the keyboard came up, and when a field last had the keys.
static var _rest := Rect2()
static var _rest_whole := Vector2.ZERO
static var _typed_at := -KEYS_LEAVE
static var _kept := false


## The part of the screen the interface is laid out in: what the player sees of it (seen_rect), but for the phone's
## keyboard while a window's own field is written in (KEEPS_SIZE): the window would be laid out anew under the fingers.
## The chat's field stands on the game's screen, so the HUD still makes room for it.
static func safe_rect(screen: Viewport) -> Rect2:
	var field := _field(screen)
	var in_window := field != null and window_of(field) != null
	if not OS.has_feature("web"):
		return _app_rect(screen, not in_window)
	var seen := seen_rect(screen)
	if not turns():
		return seen
	var whole := screen.get_visible_rect().size
	var now := Time.get_ticks_msec()
	if field != null:
		_typed_at = now
		_kept = in_window
	elif now - _typed_at > KEYS_LEAVE or seen.size.y >= _rest.size.y:
		_kept = false
		_rest = seen
		_rest_whole = whole
	if not _kept:
		return seen
	if _rest.size.y <= 0.0 or whole.x != _rest_whole.x:
		# The phone was turned with the keyboard up: how much of the canvas shows without it is not known.
		_rest = Rect2(Vector2.ZERO, whole)
		_rest_whole = whole
	return _rest


## The whole screen `safe_rect` is a part of: some browsers make the canvas itself lower for the keyboard, and the
## interface's scale goes by its shorter side.
static func whole(screen: Viewport) -> Vector2:
	var full := screen.get_visible_rect().size
	return full.max(_rest_whole) if _kept and full.x == _rest_whole.x else full


## The nearest window over control `c` that keeps its size under the keyboard; null for none.
static func window_of(c: Node) -> Control:
	while c != null and not c.is_in_group(KEEPS_SIZE):
		c = c.get_parent()
	return c as Control


## The part of the screen the player can see. Mobile browsers can lay the page out
## under their toolbars, so on the web this is the canvas clipped to the browser's
## visual viewport (which the phone's keyboard shortens); in a phone's app the screen
## without its camera cutout and above the keyboard, as the browser does it (the app's
## window keeps its size under the keyboard); elsewhere the whole window.
static func seen_rect(screen: Viewport) -> Rect2:
	if not OS.has_feature("web"):
		return _app_rect(screen, true)
	var full: Rect2 = Rect2(Vector2.ZERO, screen.get_visible_rect().size)
	var js: Variant = JavaScriptBridge.eval("""(function () {
		var c = document.querySelector('canvas'), v = window.visualViewport;
		if (!c || !v) return '';
		var b = c.getBoundingClientRect();
		if (b.width <= 0 || b.height <= 0) return '';
		var k = c.width / b.width;
		var x0 = Math.max(b.left, v.offsetLeft), y0 = Math.max(b.top, v.offsetTop);
		var x1 = Math.min(b.right, v.offsetLeft + v.width), y1 = Math.min(b.bottom, v.offsetTop + v.height);
		return [(x0 - b.left) * k, (y0 - b.top) * k, (x1 - x0) * k, (y1 - y0) * k].join(',');
	})()""", true)
	if typeof(js) != TYPE_STRING or js == "":
		return full
	var v: PackedFloat64Array = String(js).split_floats(",")
	if v.size() != 4:
		return full
	var r := full.intersection(Rect2(v[0], v[1], v[2], v[3]))
	return r if r.size.x > 100.0 and r.size.y > 100.0 else full


## The part of an app's window that is seen: on a phone less the camera's cutout and, with `keys`, less the keyboard.
static func _app_rect(screen: Viewport, keys: bool) -> Rect2:
	var full := Rect2(Vector2.ZERO, screen.get_visible_rect().size)
	var cut := full
	var up := made_keys
	if OS.has_feature("mobile"):
		cut = full.intersection(Rect2(DisplayServer.get_display_safe_area()))
		if cut.size.x <= 100.0 or cut.size.y <= 100.0:
			cut = full
		up = float(DisplayServer.virtual_keyboard_get_height())
	# Only while a text field has the keys: the engine hears the keyboard's height only as
	# it slides, so one put away by the phone while the game was away kept its height.
	if keys and up > 0.0 and _field(screen) != null:
		cut.size.y = minf(cut.size.y, full.size.y - up - cut.position.y)
	return cut if cut.size.y > 100.0 else full


## The text field that has the keys (the phone's keyboard may be up for it), null for none.
static func _field(screen: Viewport) -> Control:
	var f: Control = screen.gui_get_focus_owner()
	return f if f is LineEdit or f is TextEdit else null
