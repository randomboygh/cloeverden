extends RefCounted
## How long the main menu is let be: what is made behind it holds its picture for a while, so it waits for a moment when
## nobody presses, taps or moves the pointer (Rest, then WorldAhead, each asking every frame).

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
