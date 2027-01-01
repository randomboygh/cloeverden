extends Control
## How much of a thing on the list of needs (Errands) is gathered: what lies in the chests in amber, green once it is all
## there, and after it in pale what the player carries.

const UiStyle := preload("res://src/client/common/ui_style.gd")

const CARRIED := Color(UiStyle.INK, 0.45)

var _have := 0
var _carried := 0
var _need := 1
var _done := false


func _init(room: Vector2) -> void:
	custom_minimum_size = room
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows line `l` (Errands.lines) with `carried` of it in the bag.
func show_line(l: Dictionary, carried: int) -> void:
	_have = l.need if l.done else l.have
	_carried = carried
	_need = maxi(l.need, 1)
	_done = l.done
	queue_redraw()


func _draw() -> void:
	UiStyle.draw_bar(self, Rect2(Vector2.ZERO, size), float(_have + _carried) / _need, CARRIED)
	var full := roundf(size.x * minf(1.0, float(_have) / _need))
	if full > 0.0:
		# (The pale under it is covered whole.)
		draw_rect(Rect2(0.0, 0.0, full, size.y), UiStyle.WELL)
		draw_rect(Rect2(0.0, 0.0, full, size.y), UiStyle.GOOD if _done else UiStyle.ACCENT)
