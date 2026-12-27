extends RefCounted
## The square a map is drawn in: its frame's width, its rounded corners, and the layers its ground and what lies over it
## are drawn as. The minimap, the big map and the map of the loading screen share it; apart from minimap.gd, as the
## loading screen belongs to the main menu, whose scene loads no more of the maps (src/client/start.gd).

const GROUND_SHADER := preload("res://shaders/map_ground.gdshader")
const SKY_SHADER := preload("res://shaders/map_sky.gdshader")
## The panel's frame round the map: its outline and highlight (UiStyle.panel, 4 px, its glint on
## them), then a sunken edge of one pixel.
const FRAME := 5
## The radius of the map's rounded corners, in UI pixels.
const CORNER := 4
## What a map lies on: seen round the caves, and round the land under its stars (Stars) before they are drawn.
const UNSEEN := Color(0.1, 0.1, 0.12)


## A child Control that `paint` draws (given the layer); the ground's carries its shader.
class Layer extends Control:
	var paint: Callable

	func _init(p: Callable) -> void:
		paint = p
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		paint.call(self)


## The starry sky laid over the ground wherever nothing is explored (shaders/map_sky.gdshader), its ragged edge over the
## land. `paint` calls show_sky.
class Stars extends Layer:
	## The stars and the edge's noise repeat after so many pixels (WRAP in the shader).
	const WRAP := 65536
	## Chunks of the map known round what is shown, for the edge's distance.
	const ROOM := 2

	## The chunks explored round what is shown (Minimap.explored), what they were taken for, and their texture.
	var _asked := []
	var _explored: ImageTexture

	## `wide`: the whole map, with frost along its frame and a candle by night.
	func _init(p: Callable, radius: int, wide := false) -> void:
		super(p)
		var m := ShaderMaterial.new()
		m.shader = SKY_SHADER
		m.set_shader_parameter("radius", float(radius))
		m.set_shader_parameter("wide", wide)
		material = m
		set_process(false)
		process_mode = Node.PROCESS_MODE_ALWAYS

	## Awake only while a chunk comes up out of the stars.
	func _process(_delta: float) -> void:
		set_process(false)
		queue_redraw()

	## Draws the sky of `map` (a Minimap) over the whole layer, the ground under it drawn by Minimap.draw_ground for the
	## same `centre` and `zoom`; none under the ground.
	func show_sky(map: Control, centre: Vector2, zoom: float) -> void:
		if map.underground:
			return
		var chunk: float = map.CHUNK_PX * zoom
		# Where the world's column (0, 0) is drawn, from the layer's corner, on the pixel draw_ground puts it on.
		var home: Vector2 = (size * 0.5 - centre / map.STEP * zoom).floor()
		var from := Vector2i((-home / chunk).floor()) - Vector2i(ROOM, ROOM)
		var many := Vector2i((size / chunk).ceil()) + Vector2i(2 * ROOM + 1, 2 * ROOM + 1)
		var fades: bool = map.fading(Rect2i(from, many))
		set_process(fades)
		var asked := [from, many, map.get_instance_id(), map.explored_stamp]
		if fades or asked != _asked:
			_asked = asked
			var img: Image = map.explored(Rect2i(from, many))
			if _explored != null and Vector2i(_explored.get_size()) == many:
				_explored.update(img)
			else:
				_explored = ImageTexture.create_from_image(img)
		var m := material as ShaderMaterial
		m.set_shader_parameter("explored", _explored)
		m.set_shader_parameter("start", -home - Vector2(from) * chunk)
		m.set_shader_parameter("zoom", zoom)
		m.set_shader_parameter("world_corner", Vector2(_wrapped(from.x * map.CHUNK_PX), _wrapped(from.y * map.CHUNK_PX)))
		m.set_shader_parameter("fine_corner", Vector2(_wrapped(roundi(from.x * chunk)), _wrapped(roundi(from.y * chunk))))
		m.set_shader_parameter("night", map.night)
		draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)

	## `v` pixels from the start of the world as the shader has them: the seam of the pattern lies far from it.
	static func _wrapped(v: int) -> float:
		return float(posmod(v + WRAP / 2, WRAP))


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
