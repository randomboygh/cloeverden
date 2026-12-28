extends Control
## The marks of one's own sacks on the screen (backlog 2р item 5, the user's pick): an amber plate with the sack on it
## (assets/ui/sack_mark.png, drawn by tools/art/things/sack_mark.py), its tip towards the sack, and under it how far it is
## («103 м»; «20 м ниже» for one in a cave). A sack off the screen keeps its mark where the way to it leaves the free
## part of the screen: off its edge and off the HUD's own parts (Hud.standing_parts), sliding along as the player goes
## round; one on the screen has the mark over it, the tip down. By the sack (SackWay.FOUND) the mark is gone: the words over the
## sack stand there. For WORDS_FOR seconds after a death the mark says whose it is («Ваш мешок · 103 м»). A tap on it
## opens the sack's card (SackCard). Under the rest of the interface, as HereMarks. `game` is the Main node.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const SackWay := preload("res://src/client/ui/map/sack_way.gd")
const PICTURE := preload("res://assets/ui/sack_mark.png")

## The turns of the tip in the picture, a row of it, and a turn's side in pixels.
const TURNS := 64
const ROW := 8
const SIDE := 45
## Pixels from the plate's middle to its rim and to its tip.
const RIM := 11.0
const TIP := 18.5
## UI pixels kept to the screen's edge, and to the parts of the HUD.
const INSET := 5.0
const KEEP := 4.0
## How high a sack is (as SignLabels.SACK_TOP), and how far over its top the tip stands (world units, the latter up the
## picture, as many at any tilt of the camera).
const SACK := 0.35
const RISE := 0.75
## Seconds the mark says whose sack it is after the player came back, and for which it comes and goes.
const WORDS_FOR := 10.0
const FADE := 0.3
## How fast the mark goes after its place, a share a second (it jumps over a part of the HUD otherwise), and how far
## behind it may be (UI pixels).
const EASE := 14.0
const LAG := 60.0
## How often a mark's place is worked out, and the HUD's parts are looked at (they move only as something comes or
## goes), ms.
const LOOK_EVERY := 66
const PARTS_EVERY := 250

var game
var way: SackWay
## The marks shown, by the last day of their sacks (SackWay.ends).
var _marks := {}
var _parts: Array[Rect2] = []
var _parts_at := -PARTS_EVERY
var _dead := false
var _words_till := 0


## One mark: a button drawn as the plate with its words.
class Mark extends BaseButton:
	var turn := -1
	var words: Array[String] = []
	## Whether the words stand over the plate (the tip points down), not under it.
	var over := false
	## Whether it hangs over the sack on the screen; else `goal` is where the plate's middle is to be, on the marks'
	## control, and `at` where it is.
	var hangs := false
	var goal := Vector2.ZERO
	var at := Vector2.INF
	var looked_at := -LOOK_EVERY
	var shown := 0.0
	## A line of the words, UI pixels.
	const LINE := UiStyle.FONT_SIZE + 3.0

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		modulate.a = 0.0

	## The plate's middle in the button, whose size holds the plate and its words.
	func middle() -> Vector2:
		return Vector2(size.x * 0.5, TIP + (words.size() * LINE if over else 0.0)).floor()

	func say(new_turn: int, new_words: Array[String], new_over: bool) -> void:
		if new_turn == turn and new_words == words and new_over == over:
			return
		turn = new_turn
		words = new_words
		over = new_over
		var wide := 2.0 * TIP
		for w in words:
			wide = maxf(wide, UiStyle.text_width(w) + 4.0)
		size = Vector2(2.0 * ceilf(wide * 0.5), 2.0 * TIP + words.size() * LINE)
		queue_redraw()

	func _draw() -> void:
		var mid := middle()
		draw_texture_rect_region(PICTURE, Rect2(mid - Vector2.ONE * (SIDE / 2), Vector2.ONE * SIDE),
			Rect2(turn % ROW * SIDE, turn / ROW * SIDE, SIDE, SIDE))
		var font := UiStyle.font()
		for i in words.size():
			var y := mid.y - RIM - 3.0 - (words.size() - 1 - i) * LINE if over else mid.y + RIM + (i + 1) * LINE
			var p := Vector2(floorf(size.x * 0.5 - UiStyle.text_width(words[i]) * 0.5), y)
			draw_string_outline(font, p, words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, 4, UiStyle.DARK_INK)
			draw_string(font, p, words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, UiStyle.INK)


func _init(g, w: SackWay) -> void:
	game = g
	way = w
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	if game.view == null or game.player == null:
		return
	var dead: bool = game.character.is_dead()
	if _dead and not dead:
		_words_till = Time.get_ticks_msec() + int(WORDS_FOR * 1000.0)
	_dead = dead
	var on := {}
	if not dead:
		for i in way.marked():
			# (Sacks of an old save have no last day: one mark for them all, the newest's.)
			if not on.has(way.ends(i)) and not way.found(i):
				on[way.ends(i)] = i
	if on.is_empty() and _marks.is_empty():
		return
	for day: float in on:
		if not _marks.has(day):
			var m := Mark.new()
			m.pressed.connect(_on_pressed.bind(day))
			add_child(m)
			_marks[day] = m
	for day: float in _marks.keys():
		var m: Mark = _marks[day]
		m.shown = move_toward(m.shown, 1.0 if on.has(day) else 0.0, delta / FADE)
		m.modulate.a = m.shown
		m.disabled = not on.has(day)
		if on.has(day):
			_place(m, on[day], delta)
		elif m.shown <= 0.0:
			_marks.erase(day)
			m.queue_free()


## Mark `m` where the way to sack `i` meets the edge of the free part of the screen, or over the sack on it. Where it
## stands and what it says is worked out every LOOK_EVERY ms; between, one at the edge eases to its place and one over
## the sack goes with the world.
func _place(m: Mark, i: int, delta: float) -> void:
	var now := Time.get_ticks_msec()
	if now - m.looked_at >= LOOK_EVERY:
		m.looked_at = now
		_look(m, i)
	var goal := _spot(i) if m.hangs else m.goal
	if not m.at.is_finite():
		m.at = goal
	m.at = goal + (m.at - goal).limit_length(LAG) * exp(-EASE * delta)
	m.position = (m.at - m.middle()).floor()


func _look(m: Mark, i: int) -> void:
	var words: Array[String] = [way.far(i)]
	var level := way.level(i)
	if level != "":
		words.append(level)
	if Time.get_ticks_msec() < _words_till:
		var whose := words.duplicate()
		whose[0] = Lang.f("[your_sack_far]", [words[0]])
		if _stand(m, i, whose):
			return
	_stand(m, i, words)


## Puts mark `m` of sack `i` where it is to be with `words`. False when it is not clear of the HUD's parts there: a
## large interface leaves no room for the long ones.
func _stand(m: Mark, i: int, words: Array[String]) -> bool:
	# The room it takes round the plate's middle, its words over it or under it.
	var half := TIP
	for w in words:
		half = maxf(half, UiStyle.text_width(w) * 0.5 + 2.0)
	var hi := Vector2(ceilf(half), TIP + words.size() * Mark.LINE)
	var lo := -hi
	var eyes: bool = game.view.first_person
	var from := size * 0.5 if eyes else _local(_body())
	var to := _spot(i) - from
	var parts := _standing()
	m.hangs = to.length() <= free_way(from, to.normalized(), lo, hi, size, parts)
	if m.hangs:
		m.say(TURNS / 2, words, true)
		return true
	var dir := direction(way.at(i) - game.player.position)
	m.goal = from + dir * free_way(from, dir, lo, hi, size, parts)
	# The tip looks at the sack itself where it lies just off the edge, else along the way.
	var aim := from + to + Vector2(0.0, TIP) - m.goal
	var turn := turn_of(aim if not game.view.perspective and aim.length() < 4.0 * TIP and aim.length() > TIP else dir)
	m.say(turn, words, absi(turn - TURNS / 2) < TURNS / 8)
	var box := Rect2(m.goal + lo, hi - lo)
	return not parts.any(func(r: Rect2) -> bool: return r.intersects(box))


func _body() -> Vector3:
	return game.player.position + Vector3(0.0, 0.5, 0.0)


## Where the plate's middle hangs over sack `i`; over its column on the player's own level when it is far below or above.
func _spot(i: int) -> Vector2:
	var foot := way.at(i)
	if way.level(i) != "":
		foot.y = _body().y
	return _local(foot + Vector3(0.0, SACK, 0.0) + PixelView.up_drawn(RISE)) - Vector2(0.0, TIP)


## Which way on the screen a thing lies `off` (world units) from the player, on the player's own level: so one in a
## cave under them does not send them past it.
static func direction(off: Vector3) -> Vector2:
	var way_there := PixelView.plane_of(Vector2(off.x, off.z))
	return way_there.normalized() if way_there.length() > 0.001 else Vector2.DOWN


## The turn of the picture whose tip points along `dir`.
static func turn_of(dir: Vector2) -> int:
	return posmod(roundi(atan2(dir.x, -dir.y) / TAU * TURNS), TURNS)


## How far from point `from` along `dir` a box `lo`..`hi` round its middle goes over a screen of `screen` before it
## leaves it (INSET) or meets one of `parts` (KEEP); a part it stands on already holds nothing.
static func free_way(from: Vector2, dir: Vector2, lo: Vector2, hi: Vector2, screen: Vector2, parts: Array[Rect2]) -> float:
	var far := INF
	for a in 2:
		if absf(dir[a]) > 0.0001:
			var edge := screen[a] - INSET - hi[a] if dir[a] > 0.0 else INSET - lo[a]
			far = minf(far, maxf(0.0, (edge - from[a]) / dir[a]))
	for r in parts:
		var enter := -INF
		var leave := INF
		for a in 2:
			var low := r.position[a] - hi[a] - KEEP
			var high := r.end[a] - lo[a] + KEEP
			if absf(dir[a]) < 0.0001:
				if from[a] < low or from[a] > high:
					enter = INF
				continue
			var t0 := (low - from[a]) / dir[a]
			var t1 := (high - from[a]) / dir[a]
			enter = maxf(enter, minf(t0, t1))
			leave = minf(leave, maxf(t0, t1))
		if enter > 0.0 and enter <= leave:
			far = minf(far, enter)
	return far


## The HUD's parts that stand on the screen, on this control.
func _standing() -> Array[Rect2]:
	var now := Time.get_ticks_msec()
	if now - _parts_at >= PARTS_EVERY:
		_parts_at = now
		_parts.clear()
		var inv := get_global_transform().affine_inverse()
		for c: Control in get_parent().standing_parts():
			_parts.append(inv * c.get_global_rect())
	return _parts


## Where world point `pos` is on this control.
func _local(pos: Vector3) -> Vector2:
	var t := get_global_transform()
	return (game.view.screen_of(pos) - t.origin) / t.get_scale()


func _on_pressed(day: float) -> void:
	var i := way.of_day(day)
	var m: Mark = _marks.get(day)
	if i >= 0 and m != null:
		game.hud.show_sack(i, m.get_global_transform() * m.middle())
