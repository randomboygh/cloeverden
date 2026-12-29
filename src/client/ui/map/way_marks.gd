extends Control
## The marks on the screen of the player's own spots (WayTo): their sacks (SackWay, backlog 2р item 5, the user's pick), an
## amber plate with the sack on it, and the points of the map they keep on the screen (PointWay), a smaller plate in the
## point's own colour with its picture. The tip looks at the spot, and by the plate stands how far it is («103 м»; «20 м
## ниже» for a sack in a cave). A spot off the screen keeps its mark where the way to it leaves the free part of the
## screen: off its edge, off the HUD's own parts (Hud.standing_parts) and off the marks before it, sliding along as the
## player goes round; one on the screen has the mark over it, the tip down. By the spot (WayTo.found) the mark is gone.
## For WORDS_FOR seconds the mark says what it is («Ваш мешок · 103 м», «Дом · 103 м»): a sack's after a death, a
## point's as it appears. A tap on it opens its card (WayCard). Under the rest of the interface, as HereMarks. `game` is
## the Main node.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const WayTo := preload("res://src/client/ui/map/way_to.gd")

## The turns of the tip in a plate's picture (WayTo.sheet), and how many are in a row of it.
const TURNS := 64
const ROW := 8
## UI pixels kept to the screen's edge, and to the parts of the HUD.
const INSET := 5.0
const KEEP := 4.0
## The share of the way to the edge a mark keeps at the least as it steps back from those before it.
const CROWDED := 0.6
## How high a spot is (a sack: SignLabels.SACK_TOP), and how far over its top the tip stands (world units, the latter up the
## picture, as many at any tilt of the camera).
const HIGH := 0.35
const RISE := 0.75
## Seconds the mark says what it is after the player came back or it appeared, and for which it comes and goes.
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
## The kinds of spots, the first ones' marks standing nearest their way.
var ways: Array[WayTo] = []
## The marks shown, by the kind and what the spot is known by (WayTo.key).
var _marks := {}
var _parts: Array[Rect2] = []
var _parts_at := -PARTS_EVERY
## The room of the marks placed so far this frame.
var _boxes: Array[Rect2] = []
var _dead := false
var _words_till := 0


## One mark: a button drawn as the plate with its words.
class Mark extends BaseButton:
	var way: WayTo
	var key: Variant
	## The room it takes on the marks' control as it was last worked out, and till when it says what it is (msec).
	var box := Rect2()
	var words_till := 0
	var turn := -1
	var words: Array[String] = []
	var tint := Color.WHITE
	var face: Texture2D = null
	## Whether the words stand over the plate (the tip points down), not under it.
	var over := false
	## Whether it hangs over the spot on the screen; else `goal` is where the plate's middle is to be, on the marks'
	## control, and `at` where it is.
	var hangs := false
	var goal := Vector2.ZERO
	var at := Vector2.INF
	var looked_at := -LOOK_EVERY
	var shown := 0.0
	## A line of the words, UI pixels.
	const LINE := UiStyle.FONT_SIZE + 3.0

	func _init(w: WayTo, k: Variant) -> void:
		way = w
		key = k
		focus_mode = Control.FOCUS_NONE
		modulate.a = 0.0

	## The plate's middle in the button, whose size holds the plate and its words.
	func middle() -> Vector2:
		return Vector2(size.x * 0.5, way.tip + (words.size() * LINE if over else 0.0)).floor()

	## Its plate in `new_tint` with `new_face` on it.
	func dress(new_tint: Color, new_face: Texture2D) -> void:
		if new_tint != tint or new_face != face:
			tint = new_tint
			face = new_face
			queue_redraw()

	func say(new_turn: int, new_words: Array[String], new_over: bool) -> void:
		if new_turn == turn and new_words == words and new_over == over:
			return
		turn = new_turn
		words = new_words
		over = new_over
		var wide := 2.0 * way.tip
		for w in words:
			wide = maxf(wide, UiStyle.text_width(w) + 4.0)
		size = Vector2(2.0 * ceilf(wide * 0.5), 2.0 * way.tip + words.size() * LINE)
		queue_redraw()

	func _draw() -> void:
		var mid := middle()
		var side := way.side
		draw_texture_rect_region(way.sheet, Rect2(mid - Vector2.ONE * (side / 2), Vector2.ONE * side),
			Rect2(turn % ROW * side, turn / ROW * side, side, side), tint)
		if face != null:
			# (The plate's middle is a pixel, not a line between two.)
			draw_texture(face, mid - ((face.get_size() - Vector2.ONE) * 0.5).floor())
		var font := UiStyle.font()
		for i in words.size():
			var y := mid.y - way.rim - 3.0 - (words.size() - 1 - i) * LINE if over else mid.y + way.rim + (i + 1) * LINE
			var p := Vector2(floorf(size.x * 0.5 - UiStyle.text_width(words[i]) * 0.5), y)
			draw_string_outline(font, p, words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, 4, UiStyle.DARK_INK)
			draw_string(font, p, words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, UiStyle.INK)


func _init(g, of: Array[WayTo]) -> void:
	game = g
	ways = of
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
		for w in ways:
			for i in w.marked():
				# (Sacks of an old save have no last day: one mark for them all, the newest's.)
				var id := [w, w.key(i)]
				if not on.has(id) and not w.found(i):
					on[id] = i
	if on.is_empty() and _marks.is_empty():
		return
	for id: Array in on:
		if not _marks.has(id):
			var m := Mark.new(id[0], id[1])
			m.pressed.connect(_on_pressed.bind(m))
			add_child(m)
			_marks[id] = m
	# In the order of the spots: each keeps off those before it.
	_boxes.clear()
	for id: Array in on:
		var m: Mark = _marks[id]
		_place(m, on[id], delta)
		_boxes.append(m.box)
	for id: Array in _marks.keys():
		var m: Mark = _marks[id]
		m.shown = move_toward(m.shown, 1.0 if on.has(id) else 0.0, delta / FADE)
		m.modulate.a = m.shown
		m.disabled = not on.has(id)
		if m.disabled and m.shown <= 0.0:
			_marks.erase(id)
			m.queue_free()


## Mark `m` where the way to spot `i` meets the edge of the free part of the screen, or over the spot on it. Where it
## stands and what it says is worked out every LOOK_EVERY ms; between, one at the edge eases to its place and one over
## the spot goes with the world.
func _place(m: Mark, i: int, delta: float) -> void:
	var now := Time.get_ticks_msec()
	if now - m.looked_at >= LOOK_EVERY:
		m.looked_at = now
		_look(m, i)
	var goal := _spot(m.way, i) if m.hangs else m.goal
	if not m.at.is_finite():
		m.at = goal
	m.at = goal + (m.at - goal).limit_length(LAG) * exp(-EASE * delta)
	m.position = (m.at - m.middle()).floor()


func _look(m: Mark, i: int) -> void:
	var way := m.way
	m.dress(way.tint(i), way.face(i))
	var words: Array[String] = [way.far(i)]
	var level := way.level(i)
	if level != "":
		words.append(level)
	# (A mark that appears under the big map says it once the map is closed.)
	var map: Control = game.hud.map_view
	if way.names_new and (m.words_till == 0 or map.visible):
		m.words_till = Time.get_ticks_msec() + int(WORDS_FOR * 1000.0)
	if Time.get_ticks_msec() < maxi(_words_till, m.words_till):
		var whose := words.duplicate()
		whose[0] = way.named(i, words[0])
		if _stand(m, i, whose):
			return
	_stand(m, i, words)


## Puts mark `m` of spot `i` where it is to be with `words`. False when it is not clear of the HUD's parts there or
## the other marks push it up to the player: there is no room for the long ones.
func _stand(m: Mark, i: int, words: Array[String]) -> bool:
	var way := m.way
	var tip := way.tip
	# The room it takes round the plate's middle, its words over it or under it.
	var half := tip
	for w in words:
		half = maxf(half, UiStyle.text_width(w) * 0.5 + 2.0)
	var hi := Vector2(ceilf(half), tip + words.size() * Mark.LINE)
	var lo := -hi
	var eyes: bool = game.view.first_person
	var from := size * 0.5 if eyes else _local(_body())
	var to := _spot(way, i) - from
	var parts := _standing()
	m.hangs = to.length() <= free_way(from, to.normalized(), lo, hi, size, parts)
	if m.hangs:
		m.say(TURNS / 2, words, true)
		m.box = Rect2(from + to - hi, Vector2(2.0 * hi.x, hi.y + tip))
		return true
	var dir := direction(way.at(i) - game.player.position)
	var edge := free_way(from, dir, lo, hi, size, parts)
	var beside := free_way(from, dir, lo, hi, size, parts + _boxes)
	# Marks one way stand one before another, but never by the player: too near them this one goes over the others.
	var crowded := beside < edge * CROWDED
	m.goal = from + dir * (edge if crowded else beside)
	# The tip looks at the spot itself where it lies just off the edge, else along the way.
	var aim := from + to + Vector2(0.0, tip) - m.goal
	var turn := turn_of(aim if not game.view.perspective and aim.length() < 4.0 * tip and aim.length() > tip else dir)
	m.say(turn, words, absi(turn - TURNS / 2) < TURNS / 8)
	m.box = Rect2(m.goal + lo, hi - lo)
	return not crowded and not parts.any(func(r: Rect2) -> bool: return r.intersects(m.box))


func _body() -> Vector3:
	return game.player.position + Vector3(0.0, 0.5, 0.0)


## Where the plate's middle hangs over spot `i`; over its column on the player's own level when it is far below or above.
func _spot(way: WayTo, i: int) -> Vector2:
	var foot := way.at(i)
	if way.level(i) != "":
		foot.y = _body().y
	return _local(foot + Vector3(0.0, HIGH, 0.0) + PixelView.up_drawn(RISE)) - Vector2(0.0, way.tip)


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


func _on_pressed(m: Mark) -> void:
	var i := m.way.of_key(m.key)
	if i >= 0:
		game.hud.show_way(m.way, i, m.get_global_transform() * m.middle())
