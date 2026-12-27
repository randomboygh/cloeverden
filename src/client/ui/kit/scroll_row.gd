extends ScrollContainer
## A row of small square buttons (the crafting tab's «Краситель» colours), ScrollColumn
## lying down: it shows as many of them as fit the width its owner gives it, never wraps
## and never widens the window; past that, thin arrows on the left and right and a finger
## dragged along it move the row a button at a time, as the hotbar's slots and the
## kinds' column do. The owner puts its buttons into `box`, shows or hides them by the meta
## `hidden`, and calls `refresh` after. It is a ScrollContainer that never scrolls only so
## that it asks no width for its buttons (a box would ask the width of all it shows, and a
## container never gives a child less than it asks, so the row could not narrow again).

const UiStyle := preload("res://src/client/common/ui_style.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const DragScroll := preload("res://src/client/ui/kit/drag_scroll.gd")
const Covered := preload("res://src/client/common/covered.gd")

## The width of an arrow, in UI pixels (as ScrollColumn's height).
const ARROW := 12

## The buttons' row between the arrows.
var box: HBoxContainer
var prev: Button
var next: Button
## How many buttons show at once now (as many as fit the width).
var shown := 1
## The first button shown.
var first := 0
## A button asked into view by reveal, -1 none.
var _want := -1
## The side of a button and the gap between them.
var _side := 20
var _gap := 4
## The finger dragging the row (-1 none) and its x where the row last moved.
var _swipe := -1
var _swipe_x := 0.0
## Whether the last touch on the row dragged it (its tap picked nothing).
var swiped := false


func _init(side: int, gap := 4) -> void:
	_side = side
	_gap = gap
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", gap)
	# As wide as the row: the arrows stand at its ends, where the window's other rows end,
	# the buttons in the middle between them (the room they leave split on both sides).
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(line)
	prev = TabRow.icon_button(UiStyle.icon("prev"), "[previous]", func() -> void: scroll(-1))
	prev.custom_minimum_size = Vector2(ARROW, side)
	line.add_child(prev)
	box = HBoxContainer.new()
	box.add_theme_constant_override("separation", gap)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(box)
	next = TabRow.icon_button(UiStyle.icon("next"), "[next]", func() -> void: scroll(1))
	next.custom_minimum_size = Vector2(ARROW, side)
	line.add_child(next)
	# The width the owner gives decides how many show.
	resized.connect(_show)
	_show()


## Moves the buttons shown `by` along; they stop at the ends.
func scroll(by: int) -> void:
	if (by > 0 and next.disabled) or (by < 0 and prev.disabled):
		return
	first = maxi(0, first + by)
	_show()


## Moves the row so button `i` (of those not hidden) is in view.
func reveal(i: int) -> void:
	if i < 0:
		return
	_want = i
	if i < first:
		first = i
	_show()


## Shows the buttons from the first in view, and the arrows when not all fit. Call after
## changing which buttons are hidden.
func refresh() -> void:
	_show()


## Whether not all the buttons fit (the arrows show).
func scrolls() -> bool:
	return prev.visible


## How many buttons fit `width` from the `from`-th of `widths` (each button's width): all of
## them, or as many as fit between the arrows (at least one).
func fitting(width: float, widths: Array, from := 0) -> int:
	var all := -float(_gap)
	for w: float in widths:
		all += w + _gap
	if all <= width:
		return widths.size()
	# The arrows as wide as they draw (their frame and picture may ask more than ARROW).
	var room := width - 2.0 * (maxf(ARROW, prev.get_combined_minimum_size().x) + _gap) + _gap
	var n := 0
	for k in range(from, widths.size()):
		room -= widths[k] + _gap
		if room < 0.0:
			break
		n += 1
	return maxi(1, n)


## The buttons that would show without the paging (those not hidden by their owner).
func _wanted() -> Array:
	return box.get_children().filter(func(c: Control) -> bool: return not c.has_meta("hidden"))


func _show() -> void:
	var wanted := _wanted()
	# Each button as wide as it asks (a ticked one may ask more than the side).
	var widths := wanted.map(func(c: Control) -> float: return maxf(c.custom_minimum_size.x, c.get_combined_minimum_size().x))
	first = clampi(first, 0, maxi(0, wanted.size() - 1))
	# Before the owner has given a width, one: the row asks no width for its buttons.
	shown = fitting(size.x, widths, first)
	# A button asked into view (reveal) that is past the last shown moves the row on.
	while _want >= first + shown and first < wanted.size() - 1:
		first += 1
		shown = fitting(size.x, widths, first)
	_want = -1
	# At the end, as many as fit before it (no room left empty).
	while first > 0 and fitting(size.x, widths, first - 1) > wanted.size() - first:
		first -= 1
		shown = fitting(size.x, widths, first)
	var paged := wanted.size() > shown
	if not paged:
		first = 0
	for c in box.get_children():
		var i := wanted.find(c)
		c.visible = i >= 0 and (not paged or (i >= first and i < first + shown))
	prev.visible = paged
	next.visible = paged
	prev.disabled = first <= 0
	next.disabled = first >= wanted.size() - shown


## A finger dragged along the row moves it a button for each button it passes; the press
## of the button it began on is let go, so the lift picks nothing.
func _input(event: InputEvent) -> void:
	if not prev.visible or not is_visible_in_tree():
		_swipe = -1
		return
	if event is InputEventScreenTouch:
		if event.pressed and _swipe < 0 and _on_box(event.position) and not Covered.at(self, event.position):
			_swipe = event.index
			_swipe_x = _box_x(event.position)
			swiped = false
		elif not event.pressed and event.index == _swipe:
			_swipe = -1
	elif event is InputEventScreenDrag and event.index == _swipe:
		var x := _box_x(event.position)
		if not swiped and absf(x - _swipe_x) > 6.0:
			swiped = true
			DragScroll._let_go(box)
		if swiped:
			var step := float(_side + _gap)
			while _swipe_x - x >= step:
				scroll(1)
				_swipe_x -= step
			while x - _swipe_x >= step:
				scroll(-1)
				_swipe_x += step


func _box_point(pos: Vector2) -> Vector2:
	return box.get_global_transform_with_canvas().affine_inverse() * pos


func _box_x(pos: Vector2) -> float:
	return _box_point(pos).x


func _on_box(pos: Vector2) -> bool:
	var p := _box_point(pos)
	return p.x >= 0.0 and p.x <= box.size.x and p.y >= 0.0 and p.y <= box.size.y
