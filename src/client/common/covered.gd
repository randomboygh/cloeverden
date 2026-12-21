extends RefCounted
## Whether a press at a screen position belongs to a control or to something drawn over it.
## The lists that scroll by finger (DragScroll, ScrollRow, ScrollColumn, SlotStrip) and the
## bag's sorting by hand (SlotDrag) watch every touch in `_input`, before the controls get it,
## and know a touch of theirs only by its place: without this a finger on the settings (or the
## pause's shade, or the map) over the bag scrolled the bag beneath. It asks what Godot's own
## GUI would: a visible control drawn later (a later sibling of the control or of one of its
## parents, or one in a canvas layer above) that takes the mouse (its filter is not IGNORE)
## and holds the point.


## Whether a control drawn over `control` takes a press at `pos` (a screen position, as the
## events give it). Only for presses: it walks what is drawn after the control.
static func at(control: Control, pos: Vector2) -> bool:
	var node: Node = control
	var layer: CanvasLayer = null
	while node != null:
		var parent := node.get_parent()
		if parent == null:
			break
		for i in range(node.get_index() + 1, parent.get_child_count()):
			if _takes(parent.get_child(i), pos):
				return true
		if parent is CanvasLayer:
			layer = parent
			break
		if parent is Viewport:
			break
		node = parent
	if layer == null or layer.get_parent() == null:
		return false
	# The canvas layers drawn above: a higher layer, or the same one added later.
	for other in layer.get_parent().get_children():
		var above := other as CanvasLayer
		if above == null or above == layer or not above.visible:
			continue
		if above.layer > layer.layer or above.layer == layer.layer and above.get_index() > layer.get_index():
			for c in above.get_children():
				if _takes(c, pos):
					return true
	return false


## Whether `node` or anything in it takes a press at `pos`.
static func _takes(node: Node, pos: Vector2) -> bool:
	var item := node as CanvasItem
	if item == null or not item.visible:
		return false
	var control := item as Control
	if control != null:
		# Out of the tree (a unit test) there is no canvas: its transform is the control's own.
		var xf := control.get_global_transform_with_canvas() if control.is_inside_tree() else control.get_global_transform()
		var inside := Rect2(Vector2.ZERO, control.size).has_point(xf.affine_inverse() * pos)
		if inside and control.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			return true
		# A clipped control's children are not seen outside it, nor touched there.
		if not inside and control.clip_contents:
			return false
	for c in node.get_children():
		if _takes(c, pos):
			return true
	return false
