extends Node
## Lets a finger (or the mouse) carry a stack from one cell of a list that scrolls to
## another, the way a phone's lists do: a press held still for LIFT_MS on a cell it may
## lift (`can_lift`) takes the stack up (the list's DragScroll lets go of that finger,
## `drop_finger`); one that moves first scrolls the list as before. A copy of the cell follows
## the finger (on a touch a little above it, so the thumb does not hide it), the cell under
## the copy is framed, and the lift drops it there (`dropped`). Held near the top or the
## foot of the list (EDGE of it, or past it), the list glides that way, faster the deeper
## the finger goes, so a stack reaches any row. A press held still stays the cell's own (its
## tap; a stack taken up and let go where it was goes nowhere, the cell's hold, its card,
## never comes: HotbarSlot). Add it as a child of the ScrollContainer, set `cells` (what the
## drop may land on) and `can_lift`, and `far` for cells outside the list a stack may be
## carried to too (the HUD's hotbar and hands); InventoryWindow moves the bag's stacks with it.

const HotbarSlot := preload("res://src/client/ui/bag/hotbar_slot.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const DragScroll := preload("res://src/client/ui/kit/drag_scroll.gd")
const Press := preload("res://src/client/common/press.gd")
const Covered := preload("res://src/client/common/covered.gd")

## How far a finger goes before the press carries the stack, in UI pixels (as DragScroll's).
const DEADZONE := 6.0
## How far from the list's top or foot the finger makes it glide, in UI pixels.
const EDGE := 36.0
## The fastest it glides, with the finger at the edge or past it, in UI pixels a second.
const EDGE_SPEED := 720.0
## How far above a finger the copy of the cell rides, as a part of the cell's height.
const LIFT := 0.6
## How long a press stays still on a cell before it takes the stack up.
const LIFT_MS := Press.HOLD_MS

## A stack was carried from cell `from` and dropped on cell `to` (never the same).
signal dropped(from: Control, to: Control)
## A stack was taken up from cell `from`.
signal lifted(from: Control)
## A stack taken up from cell `from` was let go where it was, the finger never having gone anywhere: its menu opens.
signal rested(from: Control)
## A stack carried was let go (on a cell or not, after `dropped`'s cell is known).
signal put_down

## Returns the cells a drop may land on (an Array of Controls in the list).
var cells: Callable
## Returns the cells outside the list a drop may land on too, anywhere on the screen (an
## Array of Controls; unset for none). Over one the list does not glide.
var far: Callable
## Whether the stack of a cell may be taken up: (cell) -> bool.
var can_lift: Callable
## For tests: the time in ms instead of the clock's, while not negative.
var now_ms := -1

## The finger (-2 the mouse) pressed on a cell or carrying it, -1 none; the cell; where it
## pressed (list pixels) and when.
var _finger := -1
var _from: Control = null
var _at := Vector2.ZERO
var _since := 0
## Whether the stack is carried (else the press may still be a tap); the finger's place in
## the list's pixels; the cell under the copy.
var _carrying := false
## Whether the finger went off the place it pressed since the stack was taken up.
var _went := false
var _finger_at := Vector2.ZERO
var _touch := false
var _target: Control = null
## Whether the list may glide up (down): the finger was out of that edge once, or went
## toward it, so a stack taken from a row at an edge does not set it gliding at once.
var _arm_up := false
var _arm_down := false
## The glide's fraction of a pixel left over.
var _rest := 0.0
## The copy following the finger and the frame on the cell under it (a holder above all,
## the copy inside it, so the copy's words layer stays with it: HotbarSlot._ink).
var _holder: Control = null
var _ghost = null
var _frame: Control = null
var _list: ScrollContainer = null


func _ready() -> void:
	set_process(false)
	_list = get_parent() as ScrollContainer


## Whether a stack is carried now.
func carrying() -> bool:
	return _carrying


## Whether a full cell is pressed or its stack carried: the cells stay as they are till the lift.
func pressed() -> bool:
	return _finger != -1


func _input(event: InputEvent) -> void:
	if _list == null or not _list.is_visible_in_tree():
		cancel()
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			press(event.index, event.position, true)
		else:
			release(event.index, event.position)
	elif event is InputEventScreenDrag:
		move(event.index, event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT \
			and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.pressed:
			press(-2, event.position, false)
		else:
			release(-2, event.position)
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		move(-2, event.position)


## A finger (`index`, -2 the mouse) pressed at screen position `pos`.
func press(index: int, pos: Vector2, touch: bool) -> void:
	if _finger != -1:
		return
	var cell := _lift_cell(pos)
	if cell == null:
		return
	_finger = index
	_from = cell
	_touch = touch
	_at = _local(pos)
	_finger_at = _at
	_since = _now()
	_went = false
	Press.begin(self, pos)
	set_process(true)


func move(index: int, pos: Vector2) -> void:
	if index != _finger or _finger == -1:
		return
	_finger_at = _local(pos)
	if not _carrying:
		if _finger_at.distance_to(_at) > DEADZONE or not is_instance_valid(_from):
			# Moved before the lift: the list's drag, not the stack's.
			_end()
		return
	_went = _went or _finger_at.distance_to(_at) > Press.SLIP
	_follow()


func release(index: int, pos: Vector2) -> void:
	if index != _finger or _finger == -1:
		return
	if _carrying:
		_finger_at = _local(pos)
		_follow()
		var from := _from
		var to := _target
		_end()
		if to != null and is_instance_valid(to) and to != from and is_instance_valid(from):
			dropped.emit(from, to)
		elif not _went and is_instance_valid(from):
			rested.emit(from)
	else:
		_end()


## Forgets the press or drops the stack nowhere.
func cancel() -> void:
	if _finger != -1:
		_end()


func _process(delta: float) -> void:
	step(minf(delta, 0.1))


## Takes the stack up once a press held still long enough, and glides the list by
## `delta` seconds of the finger held at an edge.
func step(delta: float) -> void:
	if _finger == -1 or _list == null:
		return
	if not _carrying:
		if _now() - _since < LIFT_MS:
			return
		var scroll = DragScroll.of(_list)
		if not is_instance_valid(_from) or scroll != null and scroll.dragged:
			# The press stopped a flying list, or scrolled it: no lift.
			_end()
			return
		if scroll != null:
			scroll.drop_finger()
		_take_up()
		_follow()
		return
	var speed := 0.0 if _is_far(_target) else edge_speed(_finger_at.y, _list.size.y, _arm_up, _arm_down)
	if speed == 0.0:
		_rest = 0.0
		# The window may have moved or refit under a still finger (the chosen stack's panel):
		# the copy and the frame follow its cells every frame.
		_follow()
		return
	var bar := _list.get_v_scroll_bar()
	var most := maxf(bar.max_value - bar.page, 0.0)
	_rest += speed * delta
	var by := int(_rest)
	_rest -= by
	if by != 0:
		_list.scroll_vertical = clampi(_list.scroll_vertical + by, 0, int(most))
	_follow()


## How fast (UI pixels a second, + down) a list `height` tall glides with the finger at `y`
## in it: nothing in the middle, from the edge zone in growing as the square of how deep
## the finger is, EDGE_SPEED at the edge and past it; only toward an armed edge.
static func edge_speed(y: float, height: float, up: bool, down: bool) -> float:
	var edge := minf(EDGE, height * 0.25)
	if edge <= 0.0:
		return 0.0
	if up and y < edge:
		var k := clampf((edge - y) / edge, 0.0, 1.0)
		return -EDGE_SPEED * k * k
	if down and y > height - edge:
		var k := clampf((y - (height - edge)) / edge, 0.0, 1.0)
		return EDGE_SPEED * k * k
	return 0.0


func _take_up() -> void:
	_carrying = true
	Press.end(self)
	if _from is HotbarSlot:
		# Its lift and its hold are not a tap or a hold any more.
		_from.cancel_tap()
	var edge := minf(EDGE, _list.size.y * 0.25)
	_arm_up = _at.y >= edge
	_arm_down = _at.y <= _list.size.y - edge
	_rest = 0.0
	_make_ghost()
	set_process(true)
	lifted.emit(_from)


## Moves the copy to the finger, finds the cell under it and frames it; arms the edges.
func _follow() -> void:
	var edge := minf(EDGE, _list.size.y * 0.25)
	if _finger_at.y >= edge or _finger_at.y < _at.y - edge * 0.5:
		_arm_up = true
	if _finger_at.y <= _list.size.y - edge or _finger_at.y > _at.y + edge * 0.5:
		_arm_down = true
	var centre := _ghost_centre()
	_target = _cell_at(_canvas_xf(_list) * centre)
	if _holder == null:
		return
	var xf := _list.get_global_transform()
	var side: Vector2 = _from.size if is_instance_valid(_from) else _ghost.size
	_holder.scale = xf.get_scale()
	_holder.global_position = xf * (centre - side * 0.5)
	_frame.visible = _target != null and _target != _from
	if _frame.visible:
		_frame.scale = _target.get_global_transform().get_scale()
		_frame.global_position = _target.get_global_transform().origin
		_frame.size = _target.size


## Where the copy's centre is, in the list's pixels: the finger, a touch's a little below it.
func _ghost_centre() -> Vector2:
	var high: float = _from.size.y if is_instance_valid(_from) else 0.0
	return _finger_at - Vector2(0, high * LIFT if _touch else 0.0)


func _make_ghost() -> void:
	if _list.get_parent() == null:
		return
	_holder = Control.new()
	_holder.top_level = true
	_holder.z_index = 100
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame = _Frame.new()
	_frame.top_level = true
	_frame.z_index = 99
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.visible = false
	# Beside the list, not in it: a ScrollContainer takes its first child for its content.
	_list.get_parent().add_child(_frame)
	_list.get_parent().add_child(_holder)
	var side: Vector2 = _from.size
	var g = HotbarSlot.new(int(side.y))
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.size = side
	if _from is HotbarSlot:
		for p: String in ["texture", "icon_size", "number", "tag", "tag_color", "grade", "star", "liked", "strip", "fill", "fill_color"]:
			g.set(p, _from.get(p))
	g.selected = true
	# Its shadow on the cells under it: lifted off them.
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.35)
	shade.position = Vector2(3, 3)
	shade.size = side
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.add_child(shade)
	_holder.add_child(g)
	_ghost = g


func _end() -> void:
	var was := _carrying
	Press.end(self)
	_finger = -1
	_carrying = false
	_from = null
	_target = null
	set_process(false)
	for n: Node in [_holder, _frame]:
		if n != null and is_instance_valid(n):
			n.get_parent().remove_child(n)
			n.queue_free()
	_holder = null
	_frame = null
	_ghost = null
	if was:
		put_down.emit()


## The cell a press at screen position `pos` takes a stack up from, or null.
func _lift_cell(pos: Vector2) -> Control:
	if _list == null or not cells.is_valid() or not can_lift.is_valid():
		return null
	if not Rect2(Vector2.ZERO, _list.size).has_point(_local(pos)) or Covered.at(_list, pos):
		return null
	var cell := _list_cell_at(pos)
	return cell if cell != null and can_lift.call(cell) else null


## The cell under screen position `pos`: one of `far`, else one of `cells` inside the list;
## null for none.
func _cell_at(pos: Vector2) -> Control:
	if far.is_valid():
		var out := _under(pos, far.call())
		if out != null:
			return out
	return _list_cell_at(pos)


## Whether `cell` is one of the cells outside the list.
func _is_far(cell: Control) -> bool:
	return cell != null and far.is_valid() and far.call().has(cell)


## The cell of `cells` shown under screen position `pos` inside the list, or null.
func _list_cell_at(pos: Vector2) -> Control:
	if not Rect2(Vector2.ZERO, _list.size).has_point(_local(pos)):
		return null
	return _under(pos, cells.call())


## The cell of `among` shown under screen position `pos`, or null.
static func _under(pos: Vector2, among: Array) -> Control:
	for c in among:
		var cell := c as Control
		if cell == null or not (cell.is_visible_in_tree() if cell.is_inside_tree() else cell.visible):
			continue
		if _holds(cell, pos) and not _cut(cell, pos):
			return cell
	return null


static func _holds(c: Control, pos: Vector2) -> bool:
	return Rect2(Vector2.ZERO, c.size).has_point(_canvas_xf(c).affine_inverse() * pos)


## Whether what holds `cell` cuts it off at `pos`: a part of the list folding or opening (FoldPart).
static func _cut(cell: Control, pos: Vector2) -> bool:
	var up := cell.get_parent() as Control
	while up != null:
		if up.clip_contents and not _holds(up, pos):
			return true
		up = up.get_parent() as Control
	return false


func _local(pos: Vector2) -> Vector2:
	return _canvas_xf(_list).affine_inverse() * pos


## `c`'s transform to the screen (to its canvas outside the tree: tests).
static func _canvas_xf(c: CanvasItem) -> Transform2D:
	return c.get_global_transform_with_canvas() if c.is_inside_tree() else c.get_global_transform()


func _now() -> int:
	return now_ms if now_ms >= 0 else Time.get_ticks_msec()


## The frame round the cell a stack would drop on: two amber pixels inside its edge.
class _Frame extends Control:
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r.grow(-1.0), UiStyle.ACCENT, false, 2.0)
