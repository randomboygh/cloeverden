extends Node
## The list a cell opens when held (backlog 2м item 9, decision 223; every slot of the character: the owner's ask
## 2026-12-24): what the hand or the slot of the body the cell stands for may take instead (HandTools, WearList give the
## rows: `fill`, and do what was picked: `take`). A press held on the cell (HotbarSlot.holds) opens a HoldList by it;
## the finger, still down, slides to a row and lets go to take it. Let go on the cell, the list stays for a tap; let go
## or pressed anywhere else, it closes, and so does a tap on the cell (its owner asks `is_open`), the cell going out of
## sight and the screen turned. It goes with its cell when that moves (a tab springing back). `game` is the Main node.

const Press := preload("res://src/client/common/press.gd")
const HoldList := preload("res://src/client/ui/kit/hold_list.gd")
const DragScroll := preload("res://src/client/ui/kit/drag_scroll.gd")

## How long a cell is held to open the list, ms (user 2026-12-20: as the quick needs).
const HOLD_MS := Press.HOLD_MS
## The room kept between the list and the screen's edges, UI px.
const EDGE := 4

var game
## Where the list goes (the HUD), so it lies over the rest; null, this node's parent.
var host: Control
## The list (null when closed) and the cell it is of.
var list: HoldList
var cell: Control
## The finger last pressed on a cell (its touch index, HoldList.MOUSE, -1 none).
var _finger := -1
## Where the cell and how large the screen was when the list was put by it.
var _by := Rect2()
var _screen := Vector2.ZERO


func _init(g = null) -> void:
	game = g


func _ready() -> void:
	set_process(false)


## The cell `slot` (HotbarSlot), of what `key` says (the hand's number, the body's slot), opens the list when held;
## its finger is followed from then on.
func attach(slot, key: Variant) -> void:
	slot.on_release = true
	slot.holds = true
	slot.hold_ms = HOLD_MS
	slot.held.connect(_held.bind(slot, key))
	slot.gui_input.connect(_on_slot_input)


func _held(slot: Control, key: Variant) -> void:
	open_by(slot, key)
	if list == null:
		return
	Press.done(self, game)
	list.follow(_finger, slot)
	# The tab the cell stands in scrolls no more with this finger: it slides over the list now.
	var over := slot.get_parent()
	while over != null:
		var drag = DragScroll.of(over) if over is ScrollContainer else null
		if drag != null:
			drag.drop_finger()
		over = over.get_parent()


## The cell's own presses note the finger that may hold it (the list follows it once open).
func _on_slot_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_finger = event.index
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and event.device != InputEvent.DEVICE_ID_EMULATION:
		_finger = HoldList.MOUSE


## A press elsewhere than the list and the cell closes the list.
func _input(event: InputEvent) -> void:
	if list == null or not (event is InputEventScreenTouch or event is InputEventMouseButton) or not event.pressed:
		return
	var at: Vector2 = list.get_viewport_transform().affine_inverse() * event.position
	if not list.has(at) and not cell.get_global_rect().has_point(at):
		close()


## Opens the list of `key` by the cell `slot`.
func open_by(slot: Control, key: Variant) -> void:
	close()
	if game == null:
		return
	var made := HoldList.new()
	made.solid = over_window(slot)
	if not fill(made, key):
		made.free()
		return
	made.picked.connect(_pick.bind(key))
	made.left.connect(close)
	list = made
	cell = slot
	var over: Control = host if host != null else get_parent()
	over.add_child(list)
	# As large as the cell is drawn: a window that does not fit its screen is drawn smaller.
	list.scale = slot.get_global_transform().get_scale() / over.get_global_transform().get_scale()
	_by = slot.get_global_rect()
	_screen = over.size
	place(over.get_global_transform().affine_inverse() * _by, _room())
	set_process(true)


## Where the list may stand, in the host's pixels.
func _room() -> Rect2:
	return Rect2(Vector2.ZERO, _screen).grow(-EDGE)


## Whether the cell `_slot` stands in a window, whose words would show through the list's frames.
func over_window(_slot: Control) -> bool:
	return true


## What the list of `key` offers, its rows put into `_into`; false when there is nothing to offer.
func fill(_into: HoldList, _key: Variant) -> bool:
	return false


## Does what row `_value` of the list of `_key` says.
func take(_value: Variant, _key: Variant) -> void:
	pass


## Stands the new list by its cell at `at` within `room` (both in the host's pixels).
func place(at: Rect2, room: Rect2) -> void:
	list.stand(at, room, [HoldList.OVER, HoldList.RIGHT, HoldList.LEFT])


func _pick(value: Variant, key: Variant) -> void:
	close()
	take(value, key)


func close() -> void:
	if list != null:
		list.queue_free()
	list = null
	cell = null
	set_process(false)


func _process(_delta: float) -> void:
	if list == null:
		return
	var over: Control = list.get_parent()
	if not cell.is_visible_in_tree() or over.size != _screen:
		close()
	elif cell.get_global_rect() != _by:
		_by = cell.get_global_rect()
		list.move_to(over.get_global_transform().affine_inverse() * _by, _room())


func is_open() -> bool:
	return list != null


## Whether a tap at `p` (canvas pixels) is on the list.
func covers(p: Vector2, room: float) -> bool:
	return list != null and list.has(p, room)
