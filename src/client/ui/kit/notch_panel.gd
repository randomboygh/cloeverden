extends PanelContainer
## A sunken panel (UiStyle.well) with its top right corner cut out for controls that belong to the window round it, not
## to what it shows (the owner's ask, 2026-12-22: the bag's switches by the panel of the chosen thing): they stand on
## the window's own ground, the panel's frame going round them. What it shows goes into `rows`, the first line into
## `head`, which ends where the cut begins. With those controls hidden the panel is whole.

const UiStyle := preload("res://src/client/common/ui_style.gd")
## Between the controls in the corner and the frame round them, as between the parts of a window.
const GAP := 6
## Between the lines of `rows`, and between the parts of `head`.
const LINES := 4
const PARTS := 6

## What stands in the cut.
var corner: Control
## The first line, and the column it heads.
var head := HBoxContainer.new()
var rows := VBoxContainer.new()
## The end of the first line: as much of it as the cut takes.
var _room := Control.new()
var _cut := -Vector2.ONE


func _init(in_corner: Control) -> void:
	corner = in_corner
	corner.size_flags_horizontal = Control.SIZE_SHRINK_END
	corner.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	rows.add_theme_constant_override("separation", LINES)
	head.add_theme_constant_override("separation", PARTS)
	head.add_child(_room, false, Node.INTERNAL_MODE_BACK)
	rows.add_child(head)
	add_child(rows)
	add_child(corner)
	corner.minimum_size_changed.connect(_cut_out)
	corner.visibility_changed.connect(_cut_out)
	_cut_out()


## What the corner takes of the panel: its controls and the gap round them, nothing while they are hidden.
func cut() -> Vector2:
	return corner.get_combined_minimum_size() + Vector2(GAP, GAP) if corner.visible else Vector2.ZERO


func _cut_out() -> void:
	var now := cut()
	if now == _cut:
		return
	_cut = now
	add_theme_stylebox_override("panel", UiStyle.notched_well(now))
	_room.visible = now != Vector2.ZERO
	# The line under the first one as far from the frame as the first one is from the panel's top.
	_room.custom_minimum_size = Vector2(now.x - PARTS, now.y - LINES)


## The container lays the corner's controls inside its frame with the rest; they go to the panel's very corner.
func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		corner.position = Vector2(size.x - corner.size.x, 0.0)
