extends RefCounted
## The part of the screen the game's interface is laid out in while the phone's keyboard is up: a window keeps its size
## and moves (kit/keys_lift.gd). Apart from UiFit for the menu's own scene, which has no field to write in, to compile less.

const UiFit := preload("res://src/client/common/ui_fit.gd")

## The group of the windows (KitWindow) that keep their size and their layout while the phone's keyboard is up for a field of
## theirs: they only move for the field to stay in sight (kit/keys_lift.gd).
const KEEPS_SIZE := "keeps_size"
## How long after such a field let the keys go the browser's keyboard may still be on its way down, in milliseconds.
const KEYS_LEAVE := 1500
## On a phone's browser: the part seen and the whole canvas before the keyboard came up, and when a field last had the keys.
static var _rest := Rect2()
static var _rest_whole := Vector2.ZERO
static var _typed_at := -KEYS_LEAVE
static var _kept := false


## The part of the screen the interface is laid out in: what the player sees of it (UiFit.seen_rect), but for the phone's
## keyboard while a window's own field is written in (KEEPS_SIZE): the window would be laid out anew under the fingers.
## The chat's field stands on the game's screen, so the HUD still makes room for it.
static func safe_rect(screen: Viewport) -> Rect2:
	var field := UiFit.field_of(screen)
	var in_window := field != null and window_of(field) != null
	if not OS.has_feature("web"):
		return UiFit.app_rect(screen, not in_window)
	var seen := UiFit.seen_rect(screen)
	if not UiFit.turns():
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
