extends RefCounted
## When the main menu's picture may stand for a while: what is made behind it holds it, for a frame or for as long as a
## phone's browser builds a shader. A picture that stands is seen to stand only while something in it moves. So the work
## (Rest, then WorldAhead, and the chunks under the menu of a paused game, each asking every frame) waits while the menu is in
## use (ms) and while something moves in it (moving), and tells that it goes on (work): what the menu moves by itself, the
## sparrow and the glint, then comes in short turns, each begun once nothing holds the picture (MenuBackdrop).

## Once the menu is let be so long (msec), the time a shader program the browser builds behind it may be thought to take
## (msec), the longest first: a phone's picture stands meanwhile (tools/web_programs.js, `behind`).
const PATIENCE := [[10000, 60000], [3000, 1500], [250, 150]]

static var _pointer := Vector2.ZERO
static var _used_at := 0
## The frames something last moved in, the work last went on in, and a program was last under way in.
static var _moved_in := -10
static var _worked_in := -10
static var _built_in := -10


## The ms since the last tap, key or move of the pointer over `viewport`.
static func ms(viewport: Viewport) -> int:
	var at := viewport.get_mouse_position()
	var now := Time.get_ticks_msec()
	if at != _pointer or Input.is_anything_pressed():
		_pointer = at
		_used_at = now
	return now - _used_at


## A list flies on or the like, as the finger left it: the menu is in use still.
static func use() -> void:
	_used_at = Time.get_ticks_msec()


## Something moves in the menu this frame, or is about to.
static func move() -> void:
	_moved_in = Engine.get_process_frames()


static func moving() -> bool:
	return Engine.get_process_frames() - _moved_in <= 1


## There is work to do behind the menu this frame; `building`: the browser builds a program, and shows no frame till it is done.
static func work(building := false) -> void:
	_worked_in = Engine.get_process_frames()
	if building:
		_built_in = _worked_in


static func working() -> bool:
	return Engine.get_process_frames() - _worked_in <= 1


static func building() -> bool:
	return Engine.get_process_frames() - _built_in <= 1


## Whether a movement may begin: at once with no work behind the menu, else once the work has seen that one is about to
## (move, the frame before) and no program is under way.
static func may_move() -> bool:
	return not working() or moving() and not building()


## The ms a program may take once the menu is let be for `calm` ms, 0 for none.
static func patience(calm: int) -> int:
	for p: Array in PATIENCE:
		if calm >= p[0]:
			return p[1]
	return 0
