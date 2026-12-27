extends Container
## What a strip folds (FoldStrip), opening and folding under it with a movement (UI kit, the owner's ask of 2026-12-26):
## room opens under the strip, its arrow turning, and the rows come into it one after another from the top, each out of
## nothing and down into its place. The window (KitWindow) grows along as far as it may, and its list scrolls for as much
## of the part to be in sight as there is room for, the strip no higher than the list's top. Folding, the rows go from the
## last to the first and the room closes after them. A tap on the strip meanwhile turns the movement round.
##
## The owner puts the part after its strip, or both in one box of a list of many (`boxed`), fills `column` and calls `turn`
## (`put` for one that is open as it shows). Parts stand in parts: a heading's (HeadStrip) holds the strips under it with
## theirs. A folded part takes no room and shows nothing, yet its rows are laid out: rows put there ahead cost nothing as
## it opens (but those that `sleep`). One part of a list moves at a time. Its owner ends the movement (`finish`) before it
## shows something else in its place.

const FoldStrip := preload("res://src/client/ui/kit/fold_strip.gd")
const DragScroll := preload("res://src/client/ui/kit/drag_scroll.gd")
const HotbarSlot := preload("res://src/client/ui/bag/hotbar_slot.gd")
const ScrollKeep := preload("res://src/client/ui/kit/scroll_keep.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")

## A strip with its part right under it, one thing of a list (`boxed`).
class Pair extends VBoxContainer:
	pass


## A row of the part in sight while that moves.
class Row:
	var box: Control
	## Its top in the box that holds it, and in the part.
	var y := 0.0
	var top := 0.0
	## How opaque it stands, how much of it has come, and how opaque it is by that.
	var alpha := 1.0
	var come := -1.0
	var shown := 1.0

	func _init(c: Control, at: float) -> void:
		box = c
		y = c.position.y
		top = at
		alpha = c.modulate.a
		shown = alpha

	## `share` of the row has come. Its owner may have made it pale or bright meanwhile: so it stands from then on.
	func show_by(share: float) -> void:
		if not is_instance_valid(box):
			return
		if box.modulate.a != shown:
			alpha = box.modulate.a
		elif share == come:
			return
		come = share
		if box is HotbarSlot:
			box.show_by(alpha * share)
		else:
			box.modulate.a = alpha * share
		shown = box.modulate.a
		box.position.y = y - roundf(DROP * (1.0 - share) * (1.0 - share))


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
## The most of a frame's time the movement takes, in seconds: the frame that draws the rows for the first time is a long
## one on a phone, and the way does not jump on over it.
const LONGEST := 0.04
## The meta of a list with the part of it that moves.
const MOVES := &"fold_moves"

var strip: FoldStrip
## The rows.
var column: VBoxContainer
## Open, or on the way to it.
var open := false
## Folded, its rows are hidden and not laid out: rows there from the start, that nobody keeps as they are meanwhile (the
## slots of the storages near, InventoryWindow).
var sleep := false:
	set(on):
		sleep = on
		column.visible = open or not on
## The room between the strip and the first row, folded with them.
var _under := 0
## How much of the room is there, and how much of the way down the rows have come: 0 folded, 1 open.
var _room := 0.0
var _come := 0.0
## Both as the movement began.
var _from := Vector2.ZERO
## How much of the part can be in sight: the rows past it are there once the part stands.
var _reach := 0.0
## The seconds the movement takes (0: the part stands) and the share of them gone.
var _time := 0.0
var _gone := 0.0
## The window that grows with it (null where only the list moves) and the list it stands in; whether the list is as tall as
## its window makes it (else it fills the window, KitWindow.full, and keeps its height); how tall its view stands and where
## it is scrolled, folded (x) and open (y); how often it was touched as the movement began (DragScroll.touched).
var _window: Control
var _list: ScrollContainer
var _sized := true
var _tall := Vector2.ZERO
var _at := Vector2.ZERO
var _touched := 0
var _rows: Array[Row] = []


## `gap` parts the rows of the part; the first of them stands `under` pixels below the strip.
func _init(over: FoldStrip, gap := 4, under := 0) -> void:
	strip = over
	_under = under
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	column = Kit.column(gap)
	add_child(column)
	strip.show_open(false)
	strip.visibility_changed.connect(_refit)


func _ready() -> void:
	set_process(moving())


func _get_minimum_size() -> Vector2:
	var most := _whole()
	return Vector2(most.x, roundf(_reach * _room) if moving() else most.y if open else 0.0)


## How large the part is open. With no strip over it (it stands hidden) there is no room under it either.
func _whole() -> Vector2:
	return column.get_combined_minimum_size() + Vector2(0, _lead())


func _lead() -> int:
	return _under if strip.visible else 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		fit_child_in_rect(column, Rect2(0, _lead(), size.x, column.get_combined_minimum_size().y))
	elif what == NOTIFICATION_EXIT_TREE and moving():
		_time = 0.0
		_list.sort_children.disconnect(_scroll)
		if _window != null:
			_window.rides = false


func _process(delta: float) -> void:
	_gone = minf(_gone + minf(delta, LONGEST) / _time, 1.0)
	_step(_gone)
	if _gone >= 1.0:
		_end()


## The strip and the part in one box, nothing between them: folded, it is as tall as the strip alone.
func boxed() -> Pair:
	var box := Pair.new()
	box.add_theme_constant_override("separation", 0)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(strip)
	box.add_child(self)
	return box


## How much taller the part is open than it is now: a list that keeps its height with parts of it folded counts it in.
func folded_away() -> float:
	return _whole().y - _get_minimum_size().y


## Whether a part of `list` is on the move.
static func moves(list: ScrollContainer) -> bool:
	if not list.has_meta(MOVES):
		return false
	var part: Variant = list.get_meta(MOVES)
	return is_instance_valid(part) and part.moving()


## The part is open (`on`) or folded, at once.
func put(on: bool) -> void:
	finish()
	open = on
	column.visible = on or not sleep
	_stand()


## The part opens (`on`) or folds in the list `list` of the window `window`, with a movement. No window: the list keeps its
## height whatever is folded in it, and only scrolls. `to_top`: opened, its strip goes to the list's top.
func turn(on: bool, window: Control, list: ScrollContainer, to_top := false) -> void:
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
	if moves(list):
		list.get_meta(MOVES).finish()
	list.set_meta(MOVES, self)
	_window = window
	_list = list
	_sized = window != null and (list.size_flags_vertical & Control.SIZE_EXPAND) == 0
	var tall := list.custom_minimum_size.y if _sized else list.size.y
	var at := float(list.scroll_vertical)
	var top := _top_in_list()
	var under := top + strip.size.y + (get_parent() as Control).get_theme_constant("separation")
	var full := _whole().y
	# How the window stands with the part as it is to be.
	open = on
	_stand()
	if window != null:
		window.fit()
	var room := list.custom_minimum_size.y if _sized else tall
	var end := maxf(0.0, _held().get_combined_minimum_size().y - room)
	# Opened, the list goes as far as the part's end, or as its strip has room to; folded, it stays where it can.
	var to := minf((top if to_top else minf(maxf(at, under + full - room), top)) if on else at, end)
	_tall = Vector2(tall, room) if on else Vector2(room, tall)
	_at = Vector2(at, to) if on else Vector2(to, at)
	_reach = clampf(ceilf(_tall.y - (under - _at.y)), 0.0, full)
	_touched = DragScroll.of(list).touched
	if on:
		# Rows shown now or built right before the tap are laid out now, not at the end of the frame: they come into their places.
		column.visible = true
		_lay_out(column)
	_rows = []
	_find_rows(column, _lead())
	_room = 0.0 if on else 1.0
	_come = _room
	if window != null:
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
		_end()


func moving() -> bool:
	return _time > 0.0


## Moves on from where the part is to where it is to be.
func _go() -> void:
	_from = Vector2(_room, _come)
	_time = clampf(LEAST + maxf(_reach, absf(_at.y - _at.x)) / PACE, LEAST, MOST) * (1.0 if open else FOLDING)
	_gone = 0.0
	set_process(true)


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
	for r in _rows:
		r.show_by(clampf((_come * (_reach + FADE) - r.top) / FADE, 0.0, 1.0))
	if _sized:
		_list.custom_minimum_size.y = roundf(lerpf(_tall.x, _tall.y, _room))
	if _window != null:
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
	_time = 0.0
	set_process(false)
	for r in _rows:
		r.show_by(1.0)
	_rows = []
	_list.sort_children.disconnect(_scroll)
	if _window != null:
		_window.rides = false
	column.visible = open or not sleep
	_stand()
	if _window != null:
		_window.fit()
	if DragScroll.of(_list).touched == _touched:
		ScrollKeep.put(_list, roundi(_at.y if open else _at.x))


## The part as it stands still.
func _stand() -> void:
	clip_contents = not open
	strip.show_open(open)
	_refit()


func _refit() -> void:
	update_minimum_size()
	queue_sort()


## What the list holds.
func _held() -> Control:
	return _list.get_children().filter(func(c: Node) -> bool: return c is Control and not c.top_level)[0]


## The strip's top in what the list holds.
func _top_in_list() -> float:
	return (_held().get_global_transform().affine_inverse() * strip.get_global_transform().origin).y


## The rows of `box` that can be in sight, `top` the top of it in the part: a grid's each by itself, and the strips and rows
## of the parts under it.
func _find_rows(box: Control, top: float) -> void:
	for c: Control in box.get_children():
		var at := top + c.position.y
		if at > _reach:
			break
		if not c.visible:
			continue
		if c is GridContainer or c is Pair:
			_find_rows(c, at)
		elif c.get_script() != get_script():
			_rows.append(Row.new(c, at))
		elif c.open:
			_find_rows(c.column, at + c.column.position.y)


## Lays out what stands in `box` now, down to the last row.
static func _lay_out(box: Control) -> void:
	if box is Container:
		box.notification(NOTIFICATION_SORT_CHILDREN)
	for c in box.get_children():
		if c is Control and c.visible:
			_lay_out(c)
