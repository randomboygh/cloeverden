extends PanelContainer
## The size of the figure a stroke of the build mode draws (backlog 2з item 11, the user's ask of 2026-12-22): a thin
## panel over the figure while a finger or the mouse leads it, with its sides and its height in cells («8×6×3», red for
## one too big to draw), then the picture of its block and how many it takes with its legs, red when the bag and the
## chests near have too few. BuildBlueprint tells it all (Hud.show_stroke_size); the panel stays over the figure on the
## screen, clear of the finger, and goes with the stroke. `game` is the Main node.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

## UI pixels between the panel and the figure, between the panel and the screen's edges, and from a finger up to it.
const GAP := 6.0
const EDGE := 8.0
const FINGER := 40.0
## The side of the block's picture, in UI pixels.
const ICON := 16

var game
var _row := HBoxContainer.new()
var _sides := UiStyle.label()
var _icon := TextureRect.new()
var _count := UiStyle.label()
## The figure's box in the world, from its lowest corner to its highest.
var _low := Vector3.ZERO
var _high := Vector3.ZERO


func _init(g) -> void:
	game = g
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", UiStyle.panel(Vector4(6, 4, 6, 4)))
	_row.add_theme_constant_override("separation", 6)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.custom_minimum_size = Vector2(ICON, ICON)
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Control in [_sides, _icon, _count]:
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_row.add_child(part)
	add_child(_row)
	visible = false
	set_process(false)


## Shows the size of a figure from cell `low` to cell `high`: `sides` in words («8×6×3»), red when it is `too_big`;
## `count` blocks of `item` (none told below 0), red when it is `short` of them.
func tell(low: Vector3i, high: Vector3i, sides: String, too_big: bool, item := "", count := -1, short := false) -> void:
	_low = Vector3(low) * WorldData.CELL
	_high = Vector3(high + Vector3i.ONE) * WorldData.CELL
	_sides.text = sides
	_sides.add_theme_color_override("font_color", UiStyle.DANGER if too_big else UiStyle.INK)
	_icon.visible = count >= 0
	_count.visible = count >= 0
	if count >= 0:
		_icon.texture = ItemIcons.of_item(item)
		_count.text = "×%d" % count
		_count.add_theme_color_override("font_color", UiStyle.DANGER if short else UiStyle.INK)
	visible = true
	reset_size()
	_place()
	set_process(true)


func _process(_delta: float) -> void:
	if not game.build.on or game.controls.figure_point() == null:
		visible = false
		set_process(false)
		return
	_place()


## Over the middle of the figure's top on the screen, over the finger where that is higher, inside the screen.
func _place() -> void:
	var hud := get_parent() as Control
	var t := hud.get_global_transform()
	var box := Rect2()
	for i in 8:
		var corner := Vector3(_high.x if i & 1 else _low.x, _high.y if i & 2 else _low.y, _high.z if i & 4 else _low.z)
		var at: Vector2 = (game.view.screen_of(corner) - t.origin) / t.get_scale()
		box = Rect2(at, Vector2.ZERO) if i == 0 else box.expand(at)
	var top := box.position.y - GAP
	var led: Variant = game.controls.figure_point()
	if game.controls.touch and led != null:
		top = minf(top, (led.y - t.origin.y) / t.get_scale().y - FINGER)
	position = Vector2(clampf(box.get_center().x - size.x * 0.5, EDGE, maxf(EDGE, hud.size.x - size.x - EDGE)),
		clampf(top - size.y, EDGE, maxf(EDGE, hud.size.y - size.y - EDGE))).floor()
