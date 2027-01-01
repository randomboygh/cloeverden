extends RefCounted
## One streak of light to a line of edges (the owner's rule, 2026-12-22): every edge of a frame that faces the sun or the
## moon (PatchBox.glint: the upper one, and the side towards the light while it is well to one side) has a streak, and
## the edges that stand on one line, across or upright, share one, which runs through them all as the light goes over
## the sky. Whoever draws such a frame tells of it (`meet`) and draws the pieces of the streaks that fall on it
## (Frame.lit); nothing is marked by hand.
##
## A streak lies at the light's place along the lengths of its line's edges all together (UiLight.place, upright
## UiLight.rise), so it leaves one frame's end and comes in at the next one's start. The lines of the windows, of the
## game's screen behind them and of what comes and goes over it (`set_screen`) are apart, and so are those of a window
## that lies over another.
##
## The lines are laid once what is shown has moved, come or gone (looked for every LOOK_EVERY frames), the pieces moved
## as the light does; only the frames whose pieces changed are drawn anew.

const UiLight := preload("res://src/client/common/ui_light.gd")

## Pixels of the interface two edges may differ by and still stand on one line.
const SAME := 3.0
## Pixels two windows may lie over each other and still stand side by side (joined frames share their outlines).
const JOINED := 4.0
## Frames between two looks at whether something has moved.
const LOOK_EVERY := 8
## The streak `======== ==`: its length as a share of the line's, the least and the most of it (the owner's pick,
## 2026-12-22: in a row of buttons it lies on two or three at once), the gap and the tail.
const LONG := 0.24
const LONG_LEAST := 6.0
const LONG_MOST := 60.0
const GAP := 2.0
const TAIL := 2.0
## The upright one.
const TALL := 0.27
const TALL_LEAST := 5.0
const TALL_MOST := 43.0
## The band the streaks lie on: pixels in from the frame's edge, and its width (PatchBox draws the frame's own light there).
const BAND_IN := 2.0
const BAND := 2.0

## The parts of the game's screen by their instances' ids (`set_screen`): those that stand there all the time, whose
## frames, however deep, are the screen's, those that come and go over it, and those that come and go in a row with what
## stands, each lit by itself.
static var _standing := {}
static var _passing := {}
static var _alone := {}


## A frame that catches the light, as it was last drawn.
class Frame:
	var item: Control
	## The frame in the item's own pixels, and the pixels at the ends of its upper edge (x) and of its sides (y) that
	## its corners take.
	var rect := Rect2()
	var ends := Vector2.ZERO
	## The pieces of the streaks on its upper edge and on its lit side now, and where the lit end of the upper one is
	## (INF: not here), in the item's pixels.
	var across: Array[Rect2] = []
	var upright: Array[Rect2] = []
	var tip := Vector2.INF
	## As the lines were last laid: whether it was shown and in use, where it stood on the screen, the pixels of the
	## screen to one of its own, the straight parts in sight of its upper edge and of its sides (`_edge`), and what it
	## stands in.
	var seen := false
	var origin := Vector2.INF
	var at := Rect2()
	var up := 1.0
	var top := Vector2.ZERO
	var side := Vector2.ZERO
	var place := Place.new()


	func edge(on_side: bool) -> Vector2:
		return side if on_side else top


## What stands round a frame, one for all that one control holds: the part of the screen they are in sight in, the
## outermost lit frame that holds them (null: none), whether they are of the game's screen or of what comes and goes over
## it (`set_screen`), and the part lit by itself that holds them, by its id (0: none).
class Place:
	var clip := Rect2(-1e6, -1e6, 2e6, 2e6)
	var ground: Frame
	var on_screen := false
	var passes := false
	var alone := 0


## A line: its frames in order along it, the length of the edge of each and of them all, whether it stands upright, and
## where along it its streak was last put (NOWHERE: it has none now).
class Line:
	var frames: Array[Frame] = []
	var lengths: Array[float] = []
	var long := 0.0
	var upright := false
	var at := INF


const NOWHERE := -1.0


## The frames known, by the item that draws them, those shown when the lines were last laid, and the lines.
static var _frames := {}
static var _shown: Array[Frame] = []
static var _lines: Array[Line] = []
static var _stale := false
static var _ticking := false
static var _wait := 0
## The light the pieces were last put by.
static var _place := -1.0
static var _rise := -1.0
static var _right := false


## The Hud tells which of its parts are the game's screen (`standing`) and which come and go over it (`passing`, the
## messages and the chat): these have lines of their own, or each message would move the streaks of the screen. So has
## each of `alone`, a panel that comes and goes beside the buttons (the state, which the bag brings up).
static func set_screen(standing: Array, passing: Array, alone: Array) -> void:
	_standing = {}
	for n: Node in standing:
		_standing[n.get_instance_id()] = true
	_passing = {}
	for n: Node in passing:
		_passing[n.get_instance_id()] = true
	_alone = {}
	for n: Node in alone:
		_alone[n.get_instance_id()] = true
	_stale = true


## The frame `item` draws now at `rect` (in its own pixels), its corners taking `ends` of its edges; what of the
## streaks falls on it is in the answer's `lit` and `tip`.
static func meet(item: Control, rect: Rect2, ends: Vector2) -> Frame:
	var id := item.get_instance_id()
	var f: Frame = _frames.get(id)
	if f == null:
		f = Frame.new()
		f.item = item
		_frames[id] = f
	if f.rect != rect or f.ends != ends or not f.seen:
		f.rect = rect
		f.ends = ends
		_stale = true
		if not _ticking:
			var tree := Engine.get_main_loop() as SceneTree
			if tree != null:
				tree.process_frame.connect(_tick)
				_ticking = true
	return f


static func _tick() -> void:
	_wait += 1
	if not _stale and _wait >= LOOK_EVERY:
		_wait = 0
		_stale = _shown.any(_moved)
	if _stale:
		_stale = false
		_lay()
	elif _place == UiLight.place and _rise == UiLight.rise:
		return
	_put()


static func _in_use(f: Frame) -> bool:
	return f.item.is_visible_in_tree() and not (f.item is BaseButton and (f.item as BaseButton).disabled)


static func _moved(f: Frame) -> bool:
	return not is_instance_valid(f.item) or not _in_use(f) or f.item.get_global_transform().origin != f.origin


## Parts what is shown into lines.
static func _lay() -> void:
	_shown = []
	_lines = []
	_right = UiLight.side >= 0.5
	var known := {}
	for id: int in _frames.keys():
		var f: Frame = _frames[id]
		if not is_instance_valid(f.item):
			_frames.erase(id)
			continue
		f.seen = _in_use(f)
		if not f.seen:
			continue
		f.place = _place_in(f.item.get_parent(), known)
		_find(f, f.item.get_global_transform())
		_shown.append(f)
	_sort(_shown)


## Parts `shown` into what stands together and adds the lines of each.
static func _sort(shown: Array[Frame]) -> void:
	var screen: Array[Frame] = []
	var passing: Array[Frame] = []
	var by_itself := {}
	# The windows (the frames no other holds) and what each of them holds.
	var windows: Array[Frame] = []
	var held := {}
	for f in shown:
		var id := f.item.get_instance_id()
		var own := id if _alone.has(id) else f.place.alone
		if own != 0:
			if not by_itself.has(own):
				by_itself[own] = [] as Array[Frame]
			by_itself[own].append(f)
		elif f.place.passes or _passing.has(id):
			passing.append(f)
		elif f.place.on_screen or _standing.has(id):
			screen.append(f)
		elif f.place.ground == null:
			windows.append(f)
		else:
			if not held.has(f.place.ground):
				held[f.place.ground] = [] as Array[Frame]
			held[f.place.ground].append(f)
	_part(screen)
	_part(passing)
	for frames: Array[Frame] in by_itself.values():
		_part(frames)
	for layer: Array[Frame] in _layers(windows):
		var frames: Array[Frame] = []
		for f in layer:
			frames.append(f)
			frames.append_array(held.get(f, []))
		_part(frames)


## `frames` parted so that none lies over another of its part: a window opened over a window is lit by itself.
static func _layers(frames: Array[Frame]) -> Array:
	var out := []
	for f in frames:
		var free := out.filter(func(layer: Array[Frame]) -> bool:
			return not layer.any(func(o: Frame) -> bool: return o.at.grow(-JOINED * o.up).intersects(f.at)))
		if free.is_empty():
			out.append([] as Array[Frame])
			free = [out[-1]]
		free[0].append(f)
	return out


## The place of what `box` holds; `known`: those found already.
static func _place_in(box: Node, known: Dictionary) -> Place:
	if box == null:
		return Place.new()
	if known.has(box):
		return known[box]
	var over := _place_in(box.get_parent(), known)
	var out := Place.new()
	out.clip = over.clip
	out.ground = over.ground
	out.on_screen = over.on_screen or _standing.has(box.get_instance_id())
	out.alone = box.get_instance_id() if _alone.has(box.get_instance_id()) else over.alone
	out.passes = over.passes or _passing.has(box.get_instance_id())
	var c := box as Control
	if c != null:
		if c.clip_contents or c is ScrollContainer:
			out.clip = out.clip.intersection(c.get_global_rect())
		var g: Frame = _frames.get(c.get_instance_id())
		if out.ground == null and g != null and is_instance_valid(g.item) and _in_use(g):
			out.ground = g
	known[box] = out
	return out


## Finds where `f` stands on the screen, its item standing there by `xf`, and what of its edges is in sight.
static func _find(f: Frame, xf: Transform2D) -> void:
	f.origin = xf.origin
	f.up = maxf(xf.get_scale().x, 0.001)
	f.at = Rect2(xf * f.rect.position, f.rect.size * f.up)
	f.top = _edge(f, false)
	f.side = _edge(f, true)


## Adds the lines of `frames`, which stand together: the upper edges on one level, and the lit sides on one upright.
static func _part(frames: Array[Frame]) -> void:
	for upright: bool in [false, true]:
		var line: Line
		var first := 0.0
		var edges := frames.filter(func(f: Frame) -> bool: return f.edge(upright).y > 0.0)
		edges.sort_custom(func(a: Frame, b: Frame) -> bool: return _across(a, upright) < _across(b, upright))
		for f: Frame in edges:
			if line == null or _across(f, upright) - first > SAME * f.up:
				line = Line.new()
				line.upright = upright
				first = _across(f, upright)
				_lines.append(line)
			line.frames.append(f)
	for l in _lines:
		if l.lengths.is_empty():
			var axis := Vector2.AXIS_Y if l.upright else Vector2.AXIS_X
			l.frames.sort_custom(func(a: Frame, b: Frame) -> bool: return a.at.position[axis] < b.at.position[axis])
			for f in l.frames:
				l.lengths.append(f.edge(l.upright).y)
				l.long += l.lengths[-1]


## Where the edge of `f` stands on the way the lines are told apart by: its top, or its lit side, on the screen.
static func _across(f: Frame, upright: bool) -> float:
	if not upright:
		return f.at.position.y
	return f.at.end.x if _right else f.at.position.x


## The straight part in sight of `f`'s upper edge (`upright`: of its lit side), in its own pixels: where it begins from
## the frame's corner and how long it is (0: none).
static func _edge(f: Frame, upright: bool) -> Vector2:
	var end := f.ends.y if upright else f.ends.x
	var whole := floorf(f.rect.size.y if upright else f.rect.size.x)
	var from := end
	var to := whole - end
	var sight := f.at.intersection(f.place.clip)
	if sight != f.at:
		var a := (sight.position - f.at.position) / f.up
		var b := (sight.end - f.at.position) / f.up
		if upright:
			from = maxf(from, ceilf(a.y))
			to = minf(to, floorf(b.y))
			if a.x > BAND_IN or b.x < f.rect.size.x - BAND_IN:
				return Vector2.ZERO
		else:
			from = maxf(from, ceilf(a.x))
			to = minf(to, floorf(b.x))
			if a.y > BAND_IN or b.y < BAND_IN + BAND:
				return Vector2.ZERO
	return Vector2(from, maxf(0.0, to - from))


## Puts the streaks where the light is now.
static func _put() -> void:
	_place = UiLight.place
	_rise = UiLight.rise
	if _right != (UiLight.side >= 0.5):
		_lay()
	var far := UiLight.aside() > 0.0
	for l in _lines:
		if l.upright:
			_put_upright(l, far)
		else:
			_put_across(l)
	for f in _shown:
		if f.top.y <= 0.0:
			_light(f, false, [])
		if f.side.y <= 0.0:
			_light(f, true, [])


static func _put_across(l: Line) -> void:
	var streak := clampf(roundf(l.long * LONG), LONG_LEAST, LONG_MOST)
	var run := streak + GAP + TAIL
	var at := UiLight.whole((l.long - run) * UiLight.place) if run <= l.long else NOWHERE
	if at == l.at:
		return
	l.at = at
	# The tail points away from the light: it comes first when the light is on the right.
	var first := UiLight.whole(lerpf(streak, TAIL, UiLight.turned()))
	var bits := [] if at == NOWHERE else [Vector2(at, first), Vector2(at + first + GAP, streak + TAIL - first)]
	var tip := at + run - 1.0 if _right else at
	var passed := 0.0
	for i in l.frames.size():
		var f := l.frames[i]
		var n := l.lengths[i]
		var from := f.rect.position.floor() + Vector2(f.top.x, BAND_IN)
		var pieces: Array[Rect2] = []
		for b: Vector2 in bits:
			var part := _part_of(b.x - passed, b.y, n)
			if part.y > 0.0:
				pieces.append(Rect2(from + Vector2(part.x, 0.0), Vector2(part.y, BAND)))
		var here := at != NOWHERE and tip >= passed and tip < passed + n
		_light(f, false, pieces, from + Vector2(tip - passed, -1.0) if here else Vector2.INF)
		passed += n


static func _put_upright(l: Line, far: bool) -> void:
	var tall := clampf(roundf(l.long * TALL), TALL_LEAST, TALL_MOST)
	var at := UiLight.whole((l.long - tall) * (1.0 - UiLight.rise)) if far and tall <= l.long else NOWHERE
	if at == l.at:
		return
	l.at = at
	var passed := 0.0
	for i in l.frames.size():
		var f := l.frames[i]
		var x := floorf(f.rect.size.x) - BAND_IN - BAND if _right else BAND_IN
		var part := _part_of(at - passed, tall, l.lengths[i]) if at != NOWHERE else Vector2.ZERO
		var pieces: Array[Rect2] = []
		if part.y > 0.0:
			pieces.append(Rect2(f.rect.position.floor() + Vector2(x, f.side.x + part.x), Vector2(BAND, part.y)))
		_light(f, true, pieces)
		passed += l.lengths[i]


## What of `long` pixels from `from` on falls on an edge `whole` long: from where, and how much (0 or less: nothing).
static func _part_of(from: float, long: float, whole: float) -> Vector2:
	var a := maxf(0.0, from)
	return Vector2(a, minf(whole, from + long) - a)


## Gives `f` its pieces of a streak, across or upright, and draws it anew if they changed.
static func _light(f: Frame, upright: bool, pieces: Array[Rect2], tip := Vector2.INF) -> void:
	if upright:
		if f.upright == pieces:
			return
		f.upright = pieces
	else:
		if f.across == pieces and f.tip == tip:
			return
		f.across = pieces
		f.tip = tip
	if is_instance_valid(f.item):
		f.item.queue_redraw()
