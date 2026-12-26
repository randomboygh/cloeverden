extends Container
## What a strip folds (FoldStrip), opening and folding under it with a movement (UI kit, the owner's ask of 2026-12-26):
## room opens under the strip, its arrow turning, and the rows come into it one after another from the top, each out of
## nothing and down into its place. The window (KitWindow) grows along as far as it may, and its list scrolls for as much
## of the part to be in sight as there is room for, the strip no higher than the list's top. Folding, the rows go from the
## last to the first and the room closes after them. A tap on the strip meanwhile turns the movement round.
##
## The owner puts the part after its strip, fills `column` and calls `turn` (`put` for one that is open as it shows). A
## folded part takes no room and shows nothing, yet its rows are laid out: rows put there ahead cost nothing as it opens.
## Its owner ends the movement (`finish`) before it shows something else in its place.

const FoldStrip := preload("res://src/client/ui/kit/fold_strip.gd")
const DragScroll := preload("res://src/client/ui/drag_scroll.gd")
const ScrollKeep := preload("res://src/client/ui/kit/scroll_keep.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")

## Seconds the part takes to open: the least, and one more for each PACE UI pixels of its way, up to the most; folding is
## FOLDING times as long.
const LEAST := 0.3
const MOST := 0.5
const PACE := 2200.0
const FOLDING := 0.7
## The share of that time in which the room opens, and that after which it begins to close.
const ROOM := 0.75
const CLOSING := 0.2
## A row comes up over this much of the way down of the last one coming, in UI pixels, and from so far over its place.
const FADE := 110.0
const DROP := 12.0

var strip: FoldStrip
## The rows.
var column: VBoxContainer
## Open, or on the way to it.
var open := false
## How much of the room is there, and how much of the way down the rows have come: 0 folded, 1 open.
var _room := 0.0
var _come := 0.0
## Both as the movement began.
var _from := Vector2.ZERO
## How much of the part can be in sight: the rows past it are there once the part stands.
var _reach := 0.0
var _tween: Tween
## The window that grows with it and the list it stands in; whether the list is as tall as its window makes it (else it
## fills the window, KitWindow.full, and keeps its height); how tall its view stands and where it is scrolled, folded (x)
## and open (y); how often it was touched as the movement began (DragScroll.touched).
var _window: Control
var _list: ScrollContainer
var _sized := true
var _tall := Vector2.ZERO
var _at := Vector2.ZERO
var _touched := 0
## The rows in sight: [its box, its top in the box that holds it, its top in the column, how opaque it stands].
var _rows := []


## `gap` parts the rows of the part.
func _init(over: FoldStrip, gap := 4) -> void:
	strip = over
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	column = Kit.column(gap)
	add_child(column)
	strip.show_open(false)


func _get_minimum_size() -> Vector2:
	var most := column.get_combined_minimum_size()
	return Vector2(most.x, roundf(_reach * _room) if moving() else most.y if open else 0.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		fit_child_in_rect(column, Rect2(0, 0, size.x, column.get_combined_minimum_size().y))
	elif what == NOTIFICATION_EXIT_TREE and moving():
		_tween.kill()
		_window.rides = false


## The part is open (`on`) or folded, at once.
func put(on: bool) -> void:
	finish()
	open = on
	_stand()


## The part opens (`on`) or folds in the list `list` of the window `window`, with a movement.
func turn(on: bool, window: Control, list: ScrollContainer) -> void:
	if on == open:
		return
	if moving():
		open = on
		strip.open = on
		_go()
		return
	if not is_visible_in_tree():
		put(on)
		return
	_window = window
	_list = list
	_sized = (list.size_flags_vertical & Control.SIZE_EXPAND) == 0
	var tall := list.custom_minimum_size.y if _sized else list.size.y
	var at := float(list.scroll_vertical)
	var top := _top_in_list()
	var under := top + strip.size.y + (get_parent() as Control).get_theme_constant("separation")
	var full := column.get_combined_minimum_size().y
	# How the window stands with the part as it is to be.
	open = on
	_stand()
	window.fit()
	var room := list.custom_minimum_size.y if _sized else tall
	var end := maxf(0.0, (list.get_child(0) as Control).get_combined_minimum_size().y - room)
	# Opened, the list goes as far as the part's end, or as its strip has room to; folded, it stays where it can.
	var to := minf(minf(maxf(at, under + full - room), top) if on else at, end)
	_tall = Vector2(tall, room) if on else Vector2(room, tall)
	_at = Vector2(at, to) if on else Vector2(to, at)
	_reach = clampf(ceilf(_tall.y - (under - _at.y)), 0.0, full)
	_touched = DragScroll.of(list).touched
	if on:
		# Rows built right before the tap are laid out now, not at the end of the frame: they come into their places.
		_lay_out(column)
	_rows = _in_sight()
	_room = 0.0 if on else 1.0
	_come = _room
	window.rides = true
	clip_contents = true
	# A list whose rows all fit may stand unscrolled, as tall as they are.
	list.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	# The list knows how far it may scroll once it has laid out the part as large as it is now.
	list.sort_children.connect(_scroll)
	_go()
	_step(0.0)


## The movement ends at once, where it was going.
func finish() -> void:
	if moving():
		_tween.kill()
		_end()


func moving() -> bool:
	return _tween != null and _tween.is_valid()


## Moves on from where the part is to where it is to be.
func _go() -> void:
	if moving():
		_tween.kill()
	_from = Vector2(_room, _come)
	var time := clampf(LEAST + maxf(_reach, absf(_at.y - _at.x)) / PACE, LEAST, MOST)
	_tween = create_tween()
	_tween.tween_method(_step, 0.0, 1.0, time if open else time * FOLDING)
	_tween.tween_callback(_end)


## The movement `t` of its time on: the room, the rows in it, the window and its list.
func _step(t: float) -> void:
	if open:
		_room = lerpf(_from.x, 1.0, _eased(t / ROOM))
		_come = lerpf(_from.y, 1.0, sin(t * PI * 0.5))
	else:
		_room = lerpf(_from.x, 0.0, _eased((t - CLOSING) / (1.0 - CLOSING)))
		_come = lerpf(_from.y, 0.0, _eased(t / (1.0 - CLOSING)))
	strip.lean(_room)
	update_minimum_size()
	for r: Array in _rows:
		if is_instance_valid(r[0]):
			var k := clampf((_come * (_reach + FADE) - r[2]) / FADE, 0.0, 1.0)
			r[0].modulate.a = r[3] * k
			r[0].position.y = r[1] - roundf(DROP * (1.0 - k) * (1.0 - k))
	if _sized:
		_list.custom_minimum_size.y = roundf(lerpf(_tall.x, _tall.y, _room))
	_window.fit()
	_scroll()


## A share `t` of a way that ends slowly.
static func _eased(t: float) -> float:
	return 1.0 - pow(1.0 - clampf(t, 0.0, 1.0), 3.0)


## The list goes along, till a finger or the wheel takes it.
func _scroll() -> void:
	if DragScroll.of(_list).touched == _touched:
		_list.scroll_vertical = roundi(lerpf(_at.x, _at.y, _room))


func _end() -> void:
	_tween = null
	for r: Array in _rows:
		if is_instance_valid(r[0]):
			r[0].modulate.a = r[3]
			r[0].position.y = r[1]
	_rows = []
	_window.rides = false
	_list.sort_children.disconnect(_scroll)
	_stand()
	_window.fit()
	if DragScroll.of(_list).touched == _touched:
		ScrollKeep.put(_list, roundi(_at.y if open else _at.x))


## The part as it stands still.
func _stand() -> void:
	clip_contents = not open
	strip.show_open(open)
	update_minimum_size()
	queue_sort()


## Lays out what stands in `box` now, down to the last row.
static func _lay_out(box: Control) -> void:
	if box is Container:
		box.notification(NOTIFICATION_SORT_CHILDREN)
	for c in box.get_children():
		if c is Control and c.visible:
			_lay_out(c)


## The strip's top in what the list holds.
func _top_in_list() -> float:
	var held: Control = _list.get_child(0)
	return (held.get_global_transform().affine_inverse() * strip.get_global_transform().origin).y


## The rows that can be in sight, a grid's each by itself.
func _in_sight() -> Array:
	var out := []
	for c: Control in column.get_children():
		if c.position.y > _reach:
			break
		if c is GridContainer:
			for r: Control in c.get_children():
				out.append([r, r.position.y, c.position.y + r.position.y, r.modulate.a])
		else:
			out.append([c, c.position.y, c.position.y, c.modulate.a])
	return out
