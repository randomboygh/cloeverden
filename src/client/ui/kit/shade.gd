extends Control
## A shade over what is behind (part of the UI kit, kit.gd): it darkens the whole window,
## past the safe rect the interface is laid out in (a phone's camera cutout, a browser's
## toolbars), though it is only as large as its parent. Behind a KitWindow, the pause
## menu, the sleep screen; the map and the death screen draw theirs with window_rect.

## How dark, and in what colour.
var color: Color
## The colour once the world behind is blurred and darkened by a system window
## (world_blur 1): a window over it need not darken as much. Its alpha < 0: unused.
var over_blur := Color(0, 0, 0, -1)
var _blur_drawn := -1.0
## A light left in it: an octagon round `light_at` (its own pixels) whose sides are `light_r` from there, the shade
## coming on over its last LIGHT_EDGE pixels in steps; none at 0 (`light`).
var light_at := Vector2.ZERO
var light_r := 0
const LIGHT_EDGE := 6

## How far the world behind is blurred and darkened now, 0..1 (CameraRig.ease_menu_blur).
static var world_blur := 0.0


func _init(c: Color) -> void:
	color = c
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# Drawn again when the interface moves with the safe rect, not only when it resizes.
	set_notify_transform(true)


func _ready() -> void:
	set_process(over_blur.a >= 0.0 and is_visible_in_tree())


func _process(_delta: float) -> void:
	if world_blur != _blur_drawn:
		queue_redraw()


## The whole window in the local coordinates of `c`, a pixel past each edge.
static func window_rect(c: CanvasItem) -> Rect2:
	return (c.get_global_transform().affine_inverse() * c.get_viewport_rect()).grow(2)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		queue_redraw()
	elif what == NOTIFICATION_VISIBILITY_CHANGED:
		# Follows the blur only while shown.
		set_process(over_blur.a >= 0.0 and is_visible_in_tree())


## Leaves a light `r` from its middle `at` to its sides in the shade (Callouts: the player's figure); 0: none.
func light(at: Vector2, r: int) -> void:
	at = at.floor()
	if at == light_at and r == light_r:
		return
	light_at = at
	light_r = r
	queue_redraw()


func _draw() -> void:
	var c := color
	if over_blur.a >= 0.0:
		_blur_drawn = world_blur
		c = color.lerp(over_blur, world_blur)
	var all := window_rect(self)
	if light_r <= 0:
		draw_rect(all, c)
		return
	# The rows of the octagon: the shade whole outside it, two paler steps inside its edge.
	var top := light_at.y - light_r
	var end := light_at.y + light_r
	draw_rect(Rect2(all.position, Vector2(all.size.x, maxf(0.0, top - all.position.y))), c)
	draw_rect(Rect2(all.position.x, end, all.size.x, maxf(0.0, all.end.y - end)), c)
	for y in range(-light_r, light_r):
		var row := light_at.y + y
		var outer := octagon_half(light_r, y)
		draw_rect(Rect2(all.position.x, row, light_at.x - outer - all.position.x, 1), c)
		draw_rect(Rect2(light_at.x + outer, row, all.end.x - light_at.x - outer, 1), c)
		for step: Array in [[LIGHT_EDGE / 2, 0.62], [LIGHT_EDGE, 0.3]]:
			var inner := octagon_half(light_r - int(step[0]), y)
			var pale := Color(c, c.a * float(step[1]))
			draw_rect(Rect2(light_at.x - outer, row, outer - inner, 1), pale)
			draw_rect(Rect2(light_at.x + inner, row, outer - inner, 1), pale)
			outer = inner


## Half the width of an octagon whose sides are `r` from its middle, on the row `y` from it (0 past it).
static func octagon_half(r: int, y: int) -> float:
	var off := absf(y + 0.5)
	if off >= r:
		return 0.0
	var side := roundf(r * 0.42)
	return float(r) if off <= side else floorf(r - (off - side))
