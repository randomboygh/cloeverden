extends RefCounted
## The words' edge of the UI kit (docs/systems/ui/kit.md «The words' edge»): in a raised panel (a window, a card, a window
## opened on the map) whatever has a frame of its own (a button, a field, a well, a slot) reaches the panel's pad, and
## bare words that begin a line, a switch's caption too, stand UiStyle.BAR_GAP further in; those that end one keep as much
## on the right, and as much over the first line and under the last of a panel. `keep(box)` holds to it for the column that fills a panel, whatever is added to it later: every window
## (KitWindow) and card (AskCard) does it by itself, a panel made by hand calls it. A list that is inset (UiStyle.inset,
## Kit.scroll) has the room already and is left as it is; so is a line begun by a bare picture, which is put into
## UiStyle.inset whole. In a sunken well (UiStyle.well) words and buttons stand on its one edge. tests/text_edges.gd looks
## at every window the tests open.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Switch := preload("res://src/client/ui/kit/switch.gd")

## What `keep` watches, by a meta of the node: [whether its left side is the panel's, whether its right one is,
## the rooms over its first line and under its last, where its top and bottom are the panel's].
const KEPT := &"words_edge"


static func keep(box: Container, left := true, right := true, ends := false) -> void:
	var rooms: Array = box.get_meta(KEPT)[2] if box.has_meta(KEPT) else []
	if not box.has_meta(KEPT):
		box.child_order_changed.connect(_fill.bind(box))
	var made := ends and rooms.is_empty()
	if made:
		for i in 2:
			rooms.append(Control.new())
			rooms[i].custom_minimum_size.y = maxf(0.0, UiStyle.BAR_GAP - box.get_theme_constant("separation"))
			rooms[i].mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_meta(KEPT, [left, right, rooms])
	if made:
		box.add_child(rooms[0], false, Node.INTERNAL_MODE_FRONT)
		box.add_child(rooms[1], false, Node.INTERNAL_MODE_BACK)
	_fill(box)


static func _fill(box: Container) -> void:
	if box.is_queued_for_deletion():
		return
	var sides: Array = box.get_meta(KEPT)
	var parts := box.get_children().filter(func(c: Node) -> bool: return c is Control and not c.is_queued_for_deletion())
	var columns := 1
	if box is GridContainer:
		columns = box.columns
	elif box is HBoxContainer or box is BoxContainer and not box is VBoxContainer and not box.vertical:
		columns = maxi(parts.size(), 1)
	for i in parts.size():
		var l: bool = sides[0] and i % columns == 0
		var r: bool = sides[1] and i % columns == columns - 1
		var c: Control = parts[i]
		# A column beside another has buttons and words of its own: both its sides are kept, wherever it stands (halves of a
		# window go one under the other on a narrow screen).
		if c is VBoxContainer:
			keep(c)
		elif (l or r) and (c is Label or c is Switch and c.text != ""):
			room(c, l, r)
		elif c is BoxContainer or c is GridContainer:
			keep(c, l, r)
	if not sides[2].is_empty():
		for c: Control in parts:
			if not c.visibility_changed.is_connected(_ends):
				c.visibility_changed.connect(_ends.bind(box))
		_ends(box)


## The room over the first line of `box` and under its last, held only while that line is bare words.
static func _ends(box: Container) -> void:
	var parts := box.get_children().filter(func(c: Node) -> bool: return c is Control and c.visible)
	var rooms: Array = box.get_meta(KEPT)[2]
	for i in 2:
		if is_instance_valid(rooms[i]):
			rooms[i].visible = not parts.is_empty() and bare(parts[-i])


## Whether `c` is words and pictures alone, with nothing framed among them.
static func bare(c: Node) -> bool:
	return c is Label or c is TextureRect or c is ColorRect or (c is BoxContainer or c is GridContainer or c is MarginContainer) \
		and c.get_children().all(func(p: Node) -> bool: return p is CanvasItem and not p.visible or bare(p))


## The room beside words `c`, on the sides it lies at.
static func room(c: Control, left := true, right := true) -> void:
	if c is Switch:
		# (Its track is framed: it reaches the pad, as a button does.)
		if left:
			c.indent(UiStyle.BAR_GAP)
		return
	if c.has_theme_stylebox_override("normal"):
		# (A look of its own stays; the room it has already is never taken back.)
		var has: Variant = _boxes.find_key(c.get_theme_stylebox("normal"))
		if has == null:
			return
		left = left or has & 1
		right = right or has & 2
	var key := int(left) + 2 * int(right)
	if not _boxes.has(key):
		_boxes[key] = StyleBoxEmpty.new()
		_boxes[key].content_margin_left = UiStyle.BAR_GAP if left else 0
		_boxes[key].content_margin_right = UiStyle.BAR_GAP if right else 0
	c.add_theme_stylebox_override("normal", _boxes[key])


static var _boxes := {}

