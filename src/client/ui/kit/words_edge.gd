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

## What `keep` watches, by a meta of the node: [whether its left side is the panel's, whether its right one is].
const KEPT := &"words_edge"
## The columns that hold the room under the last line of a panel now, by a meta of the column that fills the panel.
const LOW := &"words_low"
## The rooms of a column, by metas of it: over its first line and under its last.
const ROOMS: Array[StringName] = [&"words_over", &"words_under"]
## The panel's column a column on the way to its last line was looked at for.
const WATCHED := &"words_watched"


## Holds `box` to the edge; `ends`: it fills a panel, whose top and bottom are its own (`ends_of`).
static func keep(box: Container, left := true, right := true, ends := false) -> void:
	if not box.has_meta(KEPT):
		box.child_order_changed.connect(_fill.bind(box))
	box.set_meta(KEPT, [left, right])
	if ends and not box.has_meta(LOW):
		box.set_meta(LOW, [])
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
	if box.has_meta(LOW):
		for c: Control in parts:
			if not c.visibility_changed.is_connected(ends_of):
				c.visibility_changed.connect(ends_of.bind(box))
		ends_of(box)


## Gives the panel `box` fills the room over its first line and under its last, held only while that line is bare words. The
## last one is looked for through columns, halves and a list that ends the panel (Kit.scroll), and the room stands in its
## own column, so a list scrolled to its end shows it too. Looked at anew whenever a column on the way is laid out (a row
## filled later, a page shown, a button hidden), and by a window before it is measured (KitWindow).
static func ends_of(box: Container) -> void:
	if box.is_queued_for_deletion():
		return
	var first := _shown(box)
	_hold(box, 0, not first.is_empty() and bare(first[0]))
	var low: Array[Container] = []
	lowest(box, box, low)
	for c: Variant in box.get_meta(LOW):
		if is_instance_valid(c) and not c in low:
			_hold(c, 1, false)
	for c in low:
		_hold(c, 1, true)
	box.set_meta(LOW, low)


## Adds to `out` the columns in `box` whose last line is bare words at the bottom of the panel `top` fills (null: only asked).
static func lowest(box: Container, top: Container, out: Array[Container]) -> void:
	if top != null and not box.has_meta(WATCHED):
		box.set_meta(WATCHED, true)
		box.pre_sort_children.connect(ends_of.bind(top))
	var parts := _shown(box)
	var c: Control = null if parts.is_empty() else parts[-1]
	# (An empty row shown after it keeps its gap: room enough.)
	if c == null or box.get_theme_constant("separation") >= UiStyle.BAR_GAP and _shown(box, true)[-1] != c:
		return
	while c is ScrollContainer or c is MarginContainer:
		var held := _shown(c)
		if held.is_empty() or c is MarginContainer and c.get_theme_constant("margin_bottom") >= UiStyle.BAR_GAP:
			return
		c = held[-1]
	if c is BoxContainer and c.vertical:
		lowest(c, top, out)
	elif c is BoxContainer and _shown(c).all(func(h: Control) -> bool: return h is BoxContainer and h.vertical): # halves, a last line each
		for half: Container in _shown(c):
			lowest(half, top, out)
	elif bare(c):
		out.append(box)


## What `box` shows, top to bottom; a row with nothing in it is none of its lines, unless `empty` ones are asked for too.
static func _shown(box: Container, empty := false) -> Array:
	return box.get_children().filter(func(c: Node) -> bool: return c is Control and c.visible and not c.is_queued_for_deletion() \
		and (empty or not ((c is BoxContainer or c is GridContainer) and _shown(c).is_empty())))


## Shows or hides (`on`) the room of column `box` at its top (`at` 0) or bottom (1).
static func _hold(box: Container, at: int, on: bool) -> void:
	if on and not box.has_meta(ROOMS[at]):
		var made := Control.new()
		made.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.set_meta(ROOMS[at], made)
		box.add_child(made, false, Node.INTERNAL_MODE_BACK if at == 1 else Node.INTERNAL_MODE_FRONT)
	if box.has_meta(ROOMS[at]) and is_instance_valid(box.get_meta(ROOMS[at])):
		box.get_meta(ROOMS[at]).custom_minimum_size.y = maxf(0.0, UiStyle.BAR_GAP - box.get_theme_constant("separation"))
		box.get_meta(ROOMS[at]).visible = on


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

