extends RefCounted
## One streak of light to a line of frames (the owner's rule, 2026-12-22): where the streaks of the frames that catch
## the sun's or the moon's light (PatchBox.glint) would stand on one horizontal or on one vertical, only one is drawn,
## and it runs through every frame of that line as the light goes over the sky. Whoever draws such a frame tells of it
## (`meet`) and draws the pieces of the streaks that fall on it (Frame.lit); nothing is marked by hand.
##
## What stands in one window (in its frame, however deep) is parted into lines (`_rows`); so are the parts of the
## game's screen (`set_screen`), those along its top and those along its bottom apart:
## - the frames whose tops stand level are one surface: a streak lies on their upper edges at the light's place along
##   the lengths of them all together (UiLight.place), so it leaves one frame's end and comes in at the next one's start;
## - the frames down the light's side share an upright streak on their lit sides in the same way, at the light's height
##   (UiLight.rise), while the light is well to one side;
## - what stands under a line that has a streak, or behind an upright one, has none.
## A window's own frame keeps only its lit edges where something inside it catches the light.
##
## The lines are laid once what is shown has moved, come or gone (looked for every LOOK_EVERY frames), the pieces moved
## as the light does; only the frames whose pieces changed are drawn anew.

const UiLight := preload("res://src/client/common/ui_light.gd")

## Pixels of the interface the tops of two frames may differ by and still stand on one line; the same for their lit
## sides (the rows of a window end a little apart: its tabs, a list's rows, its buttons).
const LEVEL := 12.0
const PLUMB := 32.0
## Pixels two frames of one line may lie over each other (joined buttons share their outlines); what shares more of the
## line's stretch stands under it (behind it).
const JOINED := 4.0
## A strip lower than this (the bag's meter over the hotbar, the clock under it) is too thin for a streak.
const THIN := 20.0
## Frames between two looks at whether something has moved.
const LOOK_EVERY := 8
## The streak `======== ==`: its length as a share of the line's, the least and the most of it (long enough to lie on two
## or three buttons at once: the owner's pick, 2026-12-22), the gap and the tail.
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
## frames, however deep, are the screen's, and those that come and go over it.
static var _standing := {}
static var _passing := {}


## A frame that catches the light, as it was last drawn.
class Frame:
	var item: Control
	## The frame in the item's own pixels, and the pixels at the ends of its upper edge (x) and of its sides (y) that
	## its corners take.
	var rect := Rect2()
	var ends := Vector2.ZERO
	## The pieces of the streaks on it now, and where the lit end of one is (INF: not here), in the item's pixels.
	var lit: Array[Rect2] = []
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


	## Its stretch along a line, in pixels of the interface.
	func along(upright: bool) -> Vector2:
		return Vector2(at.position.y, at.end.y) / up if upright else Vector2(at.position.x, at.end.x) / up


	func edge(upright: bool) -> Vector2:
		return side if upright else top


## What stands round a frame, one for all that one control holds: the part of the screen they are in sight in, the
## outermost lit frame that holds them (null: none), whether they are of the game's screen or of what comes and goes over
## it (`set_screen`).
class Place:
	var clip := Rect2(-1e6, -1e6, 2e6, 2e6)
	var ground: Frame
	var on_screen := false
	var passes := false


## A line: its frames in order along it, the length of the edge of each and whether it stands upright.
class Line:
	var frames: Array[Frame] = []
	var lengths: Array[float] = []
	var long := 0.0
	var upright := false
	var right := false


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
static var _far := false


## The Hud tells which of its parts are the game's screen (`standing`) and which come and go over it (`passing`, the
## messages and the chat): these have lit edges only, or each message would move the streaks.
static func set_screen(standing: Array, passing: Array) -> void:
	_standing = {}
	for n: Node in standing:
		_standing[n.get_instance_id()] = true
	_passing = {}
	for n: Node in passing:
		_passing[n.get_instance_id()] = true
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
		if f.seen:
			f.place = _place_in(f.item.get_parent(), known)
			if not f.place.passes and not _passing.has(id):
				_find(f, f.item.get_global_transform())
				_shown.append(f)
	# The game's screen, along its top and along its bottom; the windows (the frames no other holds, by what they stand
	# in) and what each of them holds.
	var top: Array[Frame] = []
	var bottom: Array[Frame] = []
	var windows := {}
	var held := {}
	for f in _shown:
		if f.place.on_screen or _standing.has(f.item.get_instance_id()):
			(top if f.at.get_center().y < f.item.get_viewport_rect().size.y * 0.5 else bottom).append(f)
		elif f.place.ground != null:
			_put_in(held, f.place.ground, f)
		else:
			_put_in(windows, _list_of(f.item), f)
	_part(top)
	_part(bottom)
	for box: Variant in windows:
		for layer: Array[Frame] in _layers(windows[box]):
			# Windows side by side are as one; of windows one under another (cards in a list) only the top one is lit.
			for row: Array in _rows(layer, false):
				var inside: Array[Frame] = []
				for f: Frame in row:
					if held.has(f):
						inside.append_array(held[f])
					else:
						inside.append(f)
				_part(inside)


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


## What `item` stands in together with its like: its parent, or the list that has it in a holder of its own.
static func _list_of(item: Control) -> Node:
	var box := item.get_parent()
	while box.get_child_count() == 1 and box.get_parent() is Container:
		box = box.get_parent()
	return box


static func _put_in(groups: Dictionary, key: Variant, f: Frame) -> void:
	if not groups.has(key):
		groups[key] = [] as Array[Frame]
	groups[key].append(f)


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


## Adds the lines of `frames`, which stand together.
static func _part(frames: Array[Frame]) -> void:
	for upright: bool in [false, true]:
		for row: Array in _rows(frames, upright):
			_lines.append(_line(row, upright))


## The lines of `frames` that have a streak, each an array: from the top down (`upright`: from the light's side) those
## level with the first (LEVEL, PLUMB) that do not lie over one another, then the same of what stands clear of them, not
## under (behind) them.
static func _rows(frames: Array[Frame], upright: bool) -> Array:
	var out := []
	var reach := PLUMB if upright else LEVEL
	var rest := frames.filter(func(f: Frame) -> bool: return f.edge(upright).y > 0.0)
	rest.sort_custom(func(a: Frame, b: Frame) -> bool: return _rank(a, upright) < _rank(b, upright))
	while not rest.is_empty():
		var row: Array[Frame] = []
		var first := _rank(rest[0], upright)
		var span := Vector2(INF, -INF)
		for f: Frame in rest:
			if _rank(f, upright) - first > reach:
				break
			var s := f.along(upright)
			if row.all(func(o: Frame) -> bool: return _shared(o.along(upright), s) <= JOINED):
				row.append(f)
				span = Vector2(minf(span.x, s.x), maxf(span.y, s.y))
		out.append(row)
		rest = rest.filter(func(f: Frame) -> bool: return _shared(span, f.along(upright)) <= JOINED)
	return out


static func _shared(a: Vector2, b: Vector2) -> float:
	return minf(a.y, b.y) - maxf(a.x, b.x)


## Where `f` stands on the way the lines are told apart by: its top, or its lit side counted from the light.
static func _rank(f: Frame, upright: bool) -> float:
	if not upright:
		return f.at.position.y / f.up
	return -f.at.end.x / f.up if _right else f.at.position.x / f.up


## The line of the frames of `row`, in order along it.
static func _line(row: Array, upright: bool) -> Line:
	var l := Line.new()
	l.upright = upright
	l.right = _right
	row.sort_custom(func(a: Frame, b: Frame) -> bool: return a.along(upright).x < b.along(upright).x)
	for f: Frame in row:
		l.frames.append(f)
		l.lengths.append(f.edge(upright).y)
		l.long += l.lengths[-1]
	return l


## The straight part in sight of `f`'s upper edge (`upright`: of its lit side), in its own pixels: where it begins from
## the frame's corner and how long it is (0: none).
static func _edge(f: Frame, upright: bool) -> Vector2:
	if f.rect.size.y < THIN:
		return Vector2.ZERO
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


## Puts the streaks where the light is now, and draws the frames whose pieces changed anew.
static func _put() -> void:
	_place = UiLight.place
	_rise = UiLight.rise
	if _right != (UiLight.side >= 0.5):
		_lay()
	_far = UiLight.far()
	var was := {}
	for f in _shown:
		was[f] = [f.lit, f.tip]
		f.lit = []
		f.tip = Vector2.INF
	for l in _lines:
		if l.upright:
			if _far:
				_put_upright(l)
		else:
			_put_across(l)
	for f: Frame in was:
		if (was[f][0] != f.lit or was[f][1] != f.tip) and is_instance_valid(f.item):
			f.item.queue_redraw()


static func _put_across(l: Line) -> void:
	var streak := clampf(roundf(l.long * LONG), LONG_LEAST, LONG_MOST)
	var run := streak + GAP + TAIL
	if run > l.long:
		return
	var at := roundf((l.long - run) * UiLight.place)
	# Mirrored when the light is on the right: the tail points away from it.
	var bits := [Vector2(at, TAIL), Vector2(at + TAIL + GAP, streak)] if l.right \
		else [Vector2(at, streak), Vector2(at + streak + GAP, TAIL)]
	var tip := at + run - 1.0 if l.right else at
	var passed := 0.0
	for i in l.frames.size():
		var f := l.frames[i]
		var n := l.lengths[i]
		for b: Vector2 in bits:
			_light(f, b.x - passed, b.y, n, false)
		if tip >= passed and tip < passed + n:
			f.tip = f.rect.position.floor() + Vector2(f.top.x + tip - passed, BAND_IN - 1.0)
		passed += n


static func _put_upright(l: Line) -> void:
	var tall := clampf(roundf(l.long * TALL), TALL_LEAST, TALL_MOST)
	if tall > l.long:
		return
	var at := roundf((l.long - tall) * (1.0 - UiLight.rise))
	var passed := 0.0
	for i in l.frames.size():
		_light(l.frames[i], at - passed, tall, l.lengths[i], true)
		passed += l.lengths[i]


## Lights `long` pixels from `from` on the straight edge of `f`, `whole` long, what of them falls on it.
static func _light(f: Frame, from: float, long: float, whole: float, upright: bool) -> void:
	var a := maxf(0.0, from)
	var b := minf(whole, from + long)
	if b <= a:
		return
	var p := f.rect.position.floor()
	var start := f.edge(upright).x
	if upright:
		var x := floorf(f.rect.size.x) - BAND_IN - BAND if _right else BAND_IN
		f.lit.append(Rect2(p + Vector2(x, start + a), Vector2(BAND, b - a)))
	else:
		f.lit.append(Rect2(p + Vector2(start + a, BAND_IN), Vector2(b - a, BAND)))


## The frames shown with their windows (the previews' and the tests' look at them).
static func told() -> Array:
	return _shown.map(func(f: Frame) -> Array:
		return [f.item, Rect2(f.at.position / f.up, f.at.size / f.up), f.place.ground.item if f.place.ground != null else null, f.lit])
