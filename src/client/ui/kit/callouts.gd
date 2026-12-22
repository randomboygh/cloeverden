extends Control
## What the parts of the screen do, said at the parts themselves (part of the UI kit, kit.gd; the user's pick
## 2026-12-22 for the controls card): a shade over everything, the controls explained bright above it, each with a
## paper tag (Kit.paper) beside it and a line from the tag to it. A light may be left in the shade (`shade.light`)
## with a balloon (Kit.balloon) over it.
##
## A card extends this script and says in `explain` what it holds: `light(control)` keeps a control bright,
## `keep_off(control)` asks the tags to stay off one left in the dark, `say(…)` adds a tag, a balloon or a button by
## what it is about. The card finds the room (`spot`): on the first side with any, as near its middle as can be, over
## nothing bright or said before, the words in one line, or in two or three; where not all fit, all are drawn smaller
## (`attempts`), so a screen with a large interface holds them too. When something it stands by moves (a phone turned,
## another size of the interface) it is laid out anew.
##
## A tap anywhere closes it, and its button, Esc, Enter or Space (`key_does`), but not in its first GRACE seconds: a
## finger may still be tapping its way through a menu. A press on a control kept bright closes it and goes on to that
## control, so what was read there is done at once.

## The card went: by the player (`close`), not put away (`put_away`).
signal closed

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Shade := preload("res://src/client/ui/kit/shade.gd")

const SHADE := Color(0.03, 0.03, 0.04, 0.62)
## The z_index of what is kept bright and of what is said: over the shade, which is the parent's last child.
const LIT_Z := 1
const SAID_Z := 2
## Seconds in which it takes no tap and no key after it opened, and in which it comes in.
const GRACE := 0.6
const FADE_IN := 0.25
## The room kept from the screen's edges, round a control kept bright, one left dark and a thing said, UI pixels.
const MARGIN := 4.0
const LIT_ROOM := 2.0
const DARK_ROOM := 1.0
const SAID_ROOM := 3.0
## How far from what it is about a tag may stand, the first tried first: the line is as long.
const GAPS := [9.0, 6.0, 20.0, 32.0, 44.0, 58.0, 74.0]
## The least of a line's end from the corners of the tag and of the control.
const TAG_CORNER := 5.0
const LIT_CORNER := 4.0
## How many lines a tag's words may take.
const LINES := [1, 2, 3]
## The share of the usual size of a letter on this screen that what is said keeps at the least (`scales`).
const LEAST_SHARE := 0.6
## Seconds between two looks whether what it stands by has moved.
const LOOK_EVERY := 0.2

var shade: Shade
## The controls kept bright: control -> its own z_index.
var _lit := {}
## The dark ones the tags keep off.
var _dark: Array[Control] = []
## What is said, in the order it takes room (`say`).
var _said: Array[Dictionary] = []
## The rects taken by what is said now, by id, in the card's pixels.
var _rects := {}
## The lines from the tags to the controls: [from, to], and the pixel they are drawn with.
var _lines: Array = []
var _pen := 1.0
var _lines_layer: Control
var _seen := []
var _look_left := LOOK_EVERY
var _age := 0.0
## When it was stepped last (Time.get_ticks_usec), 0 before: `_age` goes by the clock. The engine tells a frame of seconds
## as 0.13 s, and on a slow device the card stayed deaf to taps for many such frames.
var _stepped := 0
## A press of this card's own is held: letting it go closes the card.
var _pressed := false
var _gone := false


## What the card holds, by a card that extends this one: `light`, `keep_off`, `say`.
func explain() -> void:
	pass


## How the card may be drawn, the first tried first: [the scale of what is said with `main`, the scale of the rest,
## whether it all stays off the dark controls]. The last is taken with what has no room there left out.
func attempts() -> Array:
	return [[1.0, 1.0, true], [1.0, 1.0, false]]


## How large what is said may be drawn on a screen whose usual interface takes `usual` screen pixels a pixel
## (HudLayout.touch_px), the largest first: [as large as the interface is now, or less down to the usual size, smaller
## still, down to LEAST_SHARE of it]. Whole screen pixels to a pixel, so no line of a letter is thicker than the next.
func scales(usual: float) -> Array[Array]:
	var up := Kit.up_of(self)
	var good := [1.0]
	var small := []
	for px in range(ceili(up) - 1, 0, -1):
		if px >= usual - 0.01:
			good.append(px / up)
		elif px >= usual * LEAST_SHARE:
			small.append(px / up)
	return [good, small]


## What key press `event` does: "close" closes the card and is taken by it, "pass" closes it and goes on to do its own
## work, "" leaves it.
func key_does(event: InputEventKey) -> String:
	return "close" if event.physical_keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] else ""


## What else than the size and the controls the card is laid out for (`_state`): a change lays it out anew.
func also_seen() -> Array:
	return []


# --- What it holds ---------------------------------------------------------------


## Keeps control `c` bright over the shade, its press going to it (null: nothing).
func light(c: Control) -> void:
	if c != null and not _lit.has(c):
		_lit[c] = c.z_index
		c.z_index = LIT_Z


## The tags stay off control `c`, left dark, where there is room (null or hidden: nothing).
func keep_off(c: Control) -> void:
	if c != null and c.is_visible_in_tree() and not c in _dark:
		_dark.append(c)


## Something said by `near`: a control, a rect of the card's pixels, or the id of a thing said before. `make(lines)`
## makes it with its words in at most `lines` lines; it goes on one of `sides` ("up", "down", "left", "right"), the first
## tried first. `how`: "line": false draws no line to `near`; "gaps", "lines": others than GAPS and LINES; "slide": false
## keeps it at the very middle of its side; "tail": true: it is a balloon (Kit.balloon) over `near`, its tail put to
## point at it wherever the balloon stands; "main": true draws it at the first scale of `attempts`.
func say(id: String, make: Callable, near: Variant, sides: Array, how := {}) -> void:
	_said.append({"id": id, "make": make, "near": near, "sides": sides, "line": how.get("line", true),
		"gaps": how.get("gaps", GAPS), "lines": how.get("lines", LINES), "slide": how.get("slide", true),
		"tail": how.get("tail", false), "main": how.get("main", false), "made": {}})


## The rect taken by what is said as `id`, in the card's pixels; empty when it had no room.
func rect_said(id: String) -> Rect2:
	return _rects.get(id, Rect2())


## Control `c`'s rect in the card's pixels.
func rect_of(c: Control) -> Rect2:
	return get_global_transform().affine_inverse() * c.get_global_rect()


# --- Its life --------------------------------------------------------------------


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	modulate.a = 0.0
	shade = Shade.new(SHADE)
	add_child(shade)
	lay_out()


func _process(delta: float) -> void:
	if _gone:
		return
	var now := Time.get_ticks_usec()
	_age += maxf(delta, (now - _stepped) / 1e6) if _stepped > 0 else delta
	_stepped = now
	modulate.a = minf(1.0, _age / FADE_IN)
	_look_left -= delta
	if _look_left <= 0.0:
		_look_left = LOOK_EVERY
		if _state() != _seen:
			lay_out()


## The player has read it: it goes, and says so.
func close() -> void:
	if _gone:
		return
	put_away()
	closed.emit()


## It goes without having been read (another window came): the controls get their own places back.
func put_away() -> void:
	_gone = true
	visible = false
	_clear()
	queue_free()


## Whether it takes taps and keys already (GRACE).
func takes() -> bool:
	return not _gone and _age >= GRACE


func _input(event: InputEvent) -> void:
	if _gone or not is_visible_in_tree():
		return
	var key := event as InputEventKey
	if key != null:
		if not key.pressed or key.echo:
			return
		var does := key_does(key)
		if does == "":
			return
		if does == "close" or not takes():
			get_viewport().set_input_as_handled()
		if takes():
			close()
		return
	var down: bool = (event is InputEventScreenTouch or event is InputEventMouseButton \
		and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]) and event.pressed
	if not down or not takes():
		return
	# Before the interface hands the press out: with the card gone it is the control's own.
	if _over_lit(make_input_local(event).position):
		close()


## Over a control kept bright the card is not there for the pointer: a press needs its button under the pointer already
## (BaseButton), and with a mouse it lights up as it does without the card.
func _has_point(point: Vector2) -> bool:
	return not (takes() and _over_lit(point))


## Whether `point` of the card is over a control kept bright.
func _over_lit(point: Vector2) -> bool:
	for c: Control in _lit:
		if is_instance_valid(c) and c.is_visible_in_tree() and rect_of(c).has_point(point):
			return true
	return false


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch or event is InputEventMouseButton and event.button_index in [
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]):
		return
	accept_event()
	if event.pressed:
		_pressed = takes()
	elif _pressed:
		close()


# --- Its layout ------------------------------------------------------------------


func _clear() -> void:
	for c: Control in _lit:
		if is_instance_valid(c):
			c.z_index = _lit[c]
	_lit.clear()
	_dark.clear()
	for s in _said:
		for made: Control in s.made.values():
			made.queue_free()
	_said.clear()
	_rects.clear()
	_lines.clear()


## What the card is laid out for: its size and the places of all it stands by.
func _state() -> Array:
	var out := [size, get_global_transform()] + also_seen()
	for c: Control in _lit.keys() + _dark:
		out.append(rect_of(c) if is_instance_valid(c) and c.is_visible_in_tree() else Rect2())
	return out


## Asks the card what it holds and puts it where there is room.
func lay_out() -> void:
	_clear()
	explain()
	_seen = _state()
	var tries := attempts()
	for i in tries.size():
		var t: Array = tries[i]
		if _place(t[0], t[1], t[2], i == tries.size() - 1):
			break
	if _lines_layer == null:
		_lines_layer = Control.new()
		_lines_layer.z_index = SAID_Z
		_lines_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lines_layer.draw.connect(_draw_lines)
		add_child(_lines_layer)
	_lines_layer.queue_redraw()


## Finds a place for all that is said, `main` and `rest` the scales it is drawn at, off the dark controls if `clear`,
## and puts it there; false, nothing put, when one has none (`anyhow`: that one is left out).
func _place(main: float, rest: float, clear: bool, anyhow: bool) -> bool:
	var screen := Rect2(Vector2.ZERO, size).grow(-MARGIN)
	var taken: Array[Rect2] = []
	for c: Control in _lit:
		if c.is_visible_in_tree():
			taken.append(rect_of(c).grow(LIT_ROOM))
	if clear:
		for c in _dark:
			taken.append(rect_of(c).grow(DARK_ROOM))
	if shade.light_r > 0:
		taken.append(Rect2(shade.light_at, Vector2.ZERO).grow(shade.light_r))
	_rects.clear()
	_lines.clear()
	_pen = rest
	var put := []
	for s in _said:
		var k: float = main if s.main else rest
		var found := _room_for(s, k, taken, screen)
		if found.is_empty():
			if not anyhow:
				return false
			continue
		_rects[s.id] = found.rect
		taken.append((found.rect as Rect2).grow(SAID_ROOM))
		if s.line:
			_lines.append([found.from, found.to])
		if s.tail:
			Kit.point_tail(found.made, roundi((found.from.x - (found.rect as Rect2).get_center().x) / k))
		put.append([found.made, k, found.rect])
	for s in _said:
		for made: Control in s.made.values():
			made.visible = false
	for p: Array in put:
		var made: Control = p[0]
		made.visible = true
		made.scale = Vector2(p[1], p[1])
		made.position = (p[2] as Rect2).position
		made.size = made.get_combined_minimum_size()
	return true


## Where thing said `s` goes at scale `k`: {"made", "rect", "from", "to"}; {} with no room.
func _room_for(s: Dictionary, k: float, taken: Array[Rect2], screen: Rect2) -> Dictionary:
	var at: Rect2
	if s.near is Control:
		at = rect_of(s.near)
	elif s.near is String:
		if not _rects.has(s.near):
			return {}
		at = _rects[s.near]
	else:
		at = s.near
	for lines: int in s.lines:
		if not s.made.has(lines):
			var made: Control = s.make.call(lines)
			made.z_index = SAID_Z
			add_child(made)
			s.made[lines] = made
		var c: Control = s.made[lines]
		var wide: Vector2 = c.get_combined_minimum_size() * k
		for gap: float in s.gaps:
			for side: String in s.sides:
				# However small it is drawn, no nearer than what is said keeps from the rest.
				var found := spot(at, wide, side, maxf(gap * k, SAID_ROOM), taken, screen, s.slide, s.line)
				if not found.is_empty():
					return {"made": c, "rect": Rect2(found[0], wide), "from": found[1], "to": found[2]}
	return {}


## Where a box `s` large goes on side `side` of rect `at`, `gap` from it: [its corner, the ends of the line from it to
## `at`]; [] with no room. It keeps inside `screen` and clear of the rects `taken`, its line too if it has one (`line`;
## but for those `at` lies in). It stands by the middle of `at`, or as little off it as need be (`slide`), the line still
## straight.
static func spot(at: Rect2, s: Vector2, side: String, gap: float, taken: Array[Rect2], screen: Rect2, slide := true,
		line := true) -> Array:
	# `o` is the axis the box goes off `at` along, `i` the one it slides along.
	var o := 0 if side in ["left", "right"] else 1
	var i := 1 - o
	var before := side in ["left", "up"]
	var p := Vector2.ZERO
	p[o] = floorf(at.position[o] - gap - s[o]) if before else ceilf(at.end[o] + gap)
	if p[o] < screen.position[o] or p[o] + s[o] > screen.end[o]:
		return []
	var middle := floorf(at.get_center()[i])
	var least := maxf(screen.position[i], at.position[i] + LIT_CORNER + TAG_CORNER - s[i])
	var most := minf(screen.end[i] - s[i], at.end[i] - LIT_CORNER - TAG_CORNER)
	var home := floorf(middle - s[i] * 0.5)
	var tries: Array[float] = [home]
	if slide:
		if least > most:
			return []
		tries = [clampf(home, ceilf(least), floorf(most))]
		# Else just beside one of those in the way.
		for t in taken:
			if t.position[o] < p[o] + s[o] and t.end[o] > p[o]:
				for x: float in [floorf(t.position[i] - s[i]), ceilf(t.end[i])]:
					if x >= least and x <= most:
						tries.append(x)
		tries.sort_custom(func(a: float, b: float) -> bool: return absf(a - home) < absf(b - home))
	elif home < screen.position[i] or home + s[i] > screen.end[i]:
		return []
	for x in tries:
		p[i] = x
		var box := Rect2(p, s)
		var from := Vector2.ZERO
		from[i] = clampf(middle, x + TAG_CORNER, x + s[i] - TAG_CORNER)
		var to := from
		from[o] = p[o] + s[o] if before else p[o]
		to[o] = at.position[o] if before else at.end[o]
		var way := Rect2(from, Vector2.ZERO).expand(to).grow(1.0)
		var free := true
		for t in taken:
			if t.intersects(box) or (line and t.intersects(way) and not t.encloses(at)):
				free = false
				break
		if free:
			return [p, from.floor(), to.floor()]
	return []


## The lines: cream in a dark edge as the tags, a lit square where they reach the control.
func _draw_lines() -> void:
	var u := _pen
	for l: Array in _lines:
		var from: Vector2 = l[0]
		var to: Vector2 = l[1]
		var way := Rect2(from, Vector2.ZERO).expand(to)
		var end := Rect2(to, Vector2.ZERO)
		_lines_layer.draw_rect(way.grow(2.0 * u), UiStyle.EDGE)
		_lines_layer.draw_rect(end.grow(4.0 * u), UiStyle.EDGE)
		_lines_layer.draw_rect(way.grow(u), UiStyle.INK)
		_lines_layer.draw_rect(end.grow(3.0 * u), UiStyle.ACCENT)
