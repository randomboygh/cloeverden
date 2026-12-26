extends RefCounted
## The square a map is drawn in: its frame's width, its rounded corners, and the layers its ground and what lies over it
## are drawn as. The minimap, the big map and the map of the loading screen share it; apart from minimap.gd, as the
## loading screen belongs to the main menu, whose scene loads no more of the maps (src/client/start.gd).

const GROUND_SHADER := preload("res://shaders/map_ground.gdshader")
## The panel's frame round the map: its outline and highlight (UiStyle.panel, 4 px, its glint on
## them), then a sunken edge of one pixel.
const FRAME := 5
## The radius of the map's rounded corners, in UI pixels.
const CORNER := 4
## Land not seen yet.
const UNSEEN := Color(0.1, 0.1, 0.12)


## A child Control that `paint` draws (given the layer); the ground's carries its shader.
class Layer extends Control:
	var paint: Callable

	func _init(p: Callable) -> void:
		paint = p
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		paint.call(self)


## A layer for the ground of the map, its shader clipping to its own rectangle with
## corners of `radius` (see place_ground); `plain` for one whose colours are drawn as
## they are (the land claimed).
static func ground_layer(p: Callable, radius: int, plain := false) -> Layer:
	var l := Layer.new(p)
	var m := ShaderMaterial.new()
	m.shader = GROUND_SHADER
	m.set_shader_parameter("radius", float(radius))
	m.set_shader_parameter("plain", plain)
	l.material = m
	return l


static func paper_layer(p: Callable, radius: int) -> Layer:
	var l := ground_layer(p, radius)
	(l.material as ShaderMaterial).shader = preload("res://shaders/map_paper.gdshader")
	return l


## Puts a ground layer at `rect` of its parent.
static func place_ground(l: Layer, rect: Rect2) -> void:
	l.position = rect.position
	l.size = rect.size
	(l.material as ShaderMaterial).set_shader_parameter("clip", Vector4(0, 0, rect.size.x, rect.size.y))
	l.queue_redraw()


## Fills `rect` with `color`, its corners rounded by `radius` pixels as the shader
## rounds them (a pixel goes when its middle is outside the circle in the corner).
static func round_rect(canvas: CanvasItem, rect: Rect2, color: Color, radius: int) -> void:
	for y in radius:
		var cut := 0
		while cut < radius and Vector2(radius - cut - 0.5, radius - y - 0.5).length_squared() > radius * radius:
			cut += 1
		var row := Rect2(rect.position.x + cut, 0, rect.size.x - 2 * cut, 1)
		row.position.y = rect.position.y + y
		canvas.draw_rect(row, color)
		row.position.y = rect.end.y - 1 - y
		canvas.draw_rect(row, color)
	canvas.draw_rect(Rect2(rect.position.x, rect.position.y + radius, rect.size.x, rect.size.y - 2 * radius), color)
