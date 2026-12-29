extends Control
## The one sign of a press being held (Press): a ring of pixels that fills round the finger, over everything of the HUD.
## Nothing is drawn, and nothing counted but one number a frame, while no press waits.

const Press := preload("res://src/client/common/press.gd")

var _shown := -1.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 60


func _process(_delta: float) -> void:
	var now := Press.share()
	if now < 0.0 and _shown < 0.0:
		return
	_shown = now
	queue_redraw()


func _draw() -> void:
	if _shown >= 0.0:
		Press.draw_ring(self, get_global_transform_with_canvas().affine_inverse() * Press.at(), _shown)
