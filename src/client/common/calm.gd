extends RefCounted
## How long the main menu is let be: what is made behind it holds its picture for a while, so it waits for a moment when
## nobody presses, taps or moves the pointer (Rest, then WorldAhead, each asking every frame).

## Once the menu is let be so long (msec), the time a shader program the browser builds behind it may be thought to take
## (msec), the longest first: a phone's picture stands meanwhile (tools/web_programs.js, `behind`).
const PATIENCE := [[10000, 60000], [3000, 1500], [250, 150]]

static var _pointer := Vector2.ZERO
static var _used_at := 0


## The ms since the last tap, key or move of the pointer over `viewport`.
static func ms(viewport: Viewport) -> int:
	var at := viewport.get_mouse_position()
	var now := Time.get_ticks_msec()
	if at != _pointer or Input.is_anything_pressed():
		_pointer = at
		_used_at = now
	return now - _used_at


## The ms a program may take once the menu is let be for `calm` ms, 0 for none.
static func patience(calm: int) -> int:
	for p: Array in PATIENCE:
		if calm >= p[0]:
			return p[1]
	return 0
