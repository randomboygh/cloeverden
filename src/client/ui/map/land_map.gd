extends PanelContainer
## A map of a world's land drawn by its generator (WorldGen.lay_out), seen from above, in
## the frame of the character's figure (UiStyle.stage): «Новая игра» shows the land round
## the middle of the world being set up (WorldSetup), «Загрузить игру» the land round
## where the character of a saved world stood (WorldList). It is drawn a few rows a frame
## (MAP_BUDGET_US), never all at once. Four arrows at the middles of the frame's sides
## move it MOVE of its size that way: the part still in sight is moved over, only the new
## strip is drawn. A dot marks a place on it: the start, looked for a little each frame
## once the map is drawn (`seek`), or a cell given (show_land `at`); out of sight it sits on
## the edge, showing which way it is. A start in a biome the player chose (the world setting
## `start`) lies far from the middle as a rule: it is looked for first and the map drawn round
## it. What lies near the start is read then (`near`). The land of the bundles given: their biomes are used
## for the rows drawn only, the game's own put back after each frame's rows.

const TableLock := preload("res://src/shared/content/table_lock.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Measure := preload("res://src/client/common/measure.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const WorldGen := preload("res://src/shared/world/world_gen.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const StartLook := preload("res://src/shared/world/start_look.gd")

## The start is looked for, was found, or what lies near it was read (`marked`, `near`), or the biome chosen turned out
## to have no place for one (`missed`).
signal start_changed

## Screen pixels a pixel of the map where its frame is wide enough (WIDE_FROM), else one.
const PIXELS := 2
const WIDE_FROM := 200
## The side of the arrows that move the map, at the middles of its frame's sides.
const ARROW := 22
## The part of the map an arrow moves it by.
const MOVE := 2.0 / 3.0
## The map where it is not drawn yet.
const BLANK := Color(0.1, 0.1, 0.12)
## Time the map may take a frame, in microseconds.
const MAP_BUDGET_US := 4000
## Time the search for the start may take a frame while nothing is drawn: nothing else moves meanwhile.
const SEEK_BUDGET_US := 9000

## Cells of the world a pixel of the map.
var step := 32
## The tooltip: a key taking how wide the land is.
var tip := "[the_land_round_the_middle]"
## Whether the dot is the start, looked for once the map is drawn.
var seek := true
## The map's size in its pixels, and screen pixels a pixel of it.
var map_size := Vector2i(112, 112)
var pixels := PIXELS
## The cell at the middle of the map.
var middle := Vector2i.ZERO
## The place marked, in cells (x, z), once known.
var marked_at := Vector2i.ZERO
var marked := false
## What lies near the start, once read (with `seek`), and whether the biome chosen has no place
## fit for one (the start is a meadow's then).
var near: StartLook = null
var missed := false

var _map: TextureRect
var _image: Image
var _texture: ImageTexture
var _marker: Control
## The world shown: its seed, settings and bundles (null: those of the game).
var _seed := 0
var _options := {}
var _bundles: Variant = null
## Whether a world is given yet (nothing is drawn before).
var _has_land := false
## The world the map is drawn from, and the parts of the map (in its pixels) still to
## draw, the first drawn first.
var _gen: WorldGen
var _todo: Array[Rect2i] = []
## Whether the map goes to the start once it is found out of sight, and whether nothing is drawn before that.
var _to_start := false
var _start_first := false
## The biomes of the bundles shown (Biomes.tables), and the bundles they are of.
var _biomes: Array = []
var _biomes_of: Variant = []


func _init() -> void:
	add_theme_stylebox_override("panel", UiStyle.stage())
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var mid := CenterContainer.new()
	add_child(mid)
	_map = TextureRect.new()
	_map.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_map.stretch_mode = TextureRect.STRETCH_SCALE
	_map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mid.add_child(_map)
	_size_map(map_size, pixels)
	_marker = Control.new()
	_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marker.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marker.draw.connect(_draw_marker)
	_map.add_child(_marker)
	# The arrows at the middles of the frame's sides, pinned there with zero offsets and
	# growing inward (sized by the theme only in the tree).
	for a: Array in [["up", "[move_the_map_north]", Vector2i(0, -1), Control.PRESET_CENTER_TOP],
			["down", "[move_the_map_south]", Vector2i(0, 1), Control.PRESET_CENTER_BOTTOM],
			["prev", "[move_the_map_west]", Vector2i(-1, 0), Control.PRESET_CENTER_LEFT],
			["next", "[move_the_map_east]", Vector2i(1, 0), Control.PRESET_CENTER_RIGHT]]:
		var b := Kit.icon_button(a[0], a[1], move.bind(a[2]), ARROW)
		b.focus_mode = Control.FOCUS_NONE
		_map.add_child(b)
		b.set_anchors_preset(a[3], true)
		var d: Vector2i = a[2]
		b.grow_horizontal = Control.GROW_DIRECTION_BOTH if d.x == 0 else (Control.GROW_DIRECTION_END if d.x < 0 else Control.GROW_DIRECTION_BEGIN)
		b.grow_vertical = Control.GROW_DIRECTION_BOTH if d.y == 0 else (Control.GROW_DIRECTION_END if d.y < 0 else Control.GROW_DIRECTION_BEGIN)


## Shows the land of the world of seed `seed_value`, settings `options` and bundles
## `bundles` (null: the game's own) round cell `around`, drawn anew; `at` (a Vector2i
## cell) is marked on it, or with null the start once found (when `seek`; `to_start`: the map
## goes to it where it is out of sight).
func show_land(seed_value: int, options: Dictionary, bundles: Variant, around: Vector2i, at: Variant = null, to_start := false) -> void:
	_seed = seed_value
	_options = options
	_bundles = bundles
	_has_land = true
	middle = around
	marked = at is Vector2i
	if marked:
		marked_at = at
	_to_start = to_start
	_start_first = seek and int(options.get("start", 0)) != 0
	near = null
	missed = false
	_gen = null
	_todo.clear()
	_image.fill(BLANK)
	_texture.update(_image)
	_marker.queue_redraw()
	start_changed.emit()


## Nothing shown: the frame blank.
func clear() -> void:
	_has_land = false
	_gen = null
	_todo.clear()
	marked = false
	_image.fill(BLANK)
	_texture.update(_image)
	_marker.queue_redraw()


## The frame `outer` large, the map filling it in whole pixels of PIXELS screen pixels
## (one in a narrow frame): drawn anew when its size changes.
func fit_to(outer: Vector2) -> void:
	custom_minimum_size = outer
	var inner := outer - get_theme_stylebox("panel").get_minimum_size()
	var px := PIXELS if inner.x >= WIDE_FROM else 1
	var size := Vector2i(inner / px)
	if size != map_size or px != pixels:
		_size_map(size, px)
		if _has_land:
			show_land(_seed, _options, _bundles, middle, marked_at if marked and not seek else null, _to_start)


## A map `size` of its pixels, each `px` screen pixels, blank.
func _size_map(size: Vector2i, px: int) -> void:
	map_size = size
	pixels = px
	_image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGB8)
	_image.fill(BLANK)
	_texture = ImageTexture.create_from_image(_image)
	_map.texture = _texture
	_map.custom_minimum_size = Vector2(size * px)
	_map.tooltip_text = Lang.f(tip, [Measure.distance(size.x * step * WorldData.CELL)])


## Whether the map is drawn whole (and the start found, when looked for).
func drawn() -> bool:
	return _gen != null and _todo.is_empty() and not _gen.seeking


## Whether cell `at` is on the map, not at its very edge.
func in_sight(at: Vector2i) -> bool:
	return Rect2i(corner(), map_size * step).grow(-4 * step).has_point(at)


## The map moved MOVE of its size towards `dir` (x east, y south).
func move(dir: Vector2i) -> void:
	# Moved by the player: it goes to the start by itself no more.
	_to_start = false
	_shift(Vector2i(roundi(map_size.x * MOVE) * dir.x, roundi(map_size.y * MOVE) * dir.y))


## The map moved `by` of its pixels: what stays in sight is moved over, the strips come into
## sight are drawn (and the parts not drawn yet go along).
func _shift(by: Vector2i) -> void:
	middle += by * step
	var old := _image.duplicate() as Image
	_image.fill(BLANK)
	_image.blit_rect(old, Rect2i(Vector2i.ZERO, map_size), -by)
	_texture.update(_image)
	if _gen == null:
		# Not started yet: it starts round the new middle.
		_marker.queue_redraw()
		return
	var whole := Rect2i(Vector2i.ZERO, map_size)
	var todo: Array[Rect2i] = []
	for r in _todo:
		var moved := Rect2i(r.position - by, r.size).intersection(whole)
		if moved.has_area():
			todo.append(moved)
	# The strips come into sight, on the sides moved towards: across the whole height first, then
	# what is left of the width.
	var across := clampi(absi(by.x), 0, map_size.x)
	var down := clampi(absi(by.y), 0, map_size.y)
	var strips: Array[Rect2i] = [Rect2i(map_size.x - across if by.x > 0 else 0, 0, across, map_size.y),
		Rect2i(0 if by.x > 0 else across, map_size.y - down if by.y > 0 else 0, map_size.x - across, down)]
	for strip in strips:
		if strip.has_area():
			todo.push_front(strip)
	_todo = todo
	_marker.queue_redraw()


## The cell at the map's top left corner.
func corner() -> Vector2i:
	return middle - map_size / 2 * step


## The dot, clamped to the map's edge when it is out of sight (it shows which way it is).
func _draw_marker() -> void:
	if not marked:
		return
	var px := Vector2(marked_at - corner()) / step
	px = px.clamp(Vector2(1, 1), Vector2(map_size) - Vector2(2, 2)).floor()
	var at := (px + Vector2(0.5, 0.5)) * pixels
	_marker.draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), UiStyle.DARK_INK)
	_marker.draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), UiStyle.ACCENT)


func _process(_delta: float) -> void:
	if not _has_land or not is_visible_in_tree():
		return
	var t0 := Time.get_ticks_usec()
	if _gen != null and _todo.is_empty() and not _gen.seeking and (near != null or not seek):
		return
	# The land of the bundles shown: their biomes in place of those the game plays with,
	# for this frame's rows only.
	# No chunk worker reads the biomes meanwhile (the menu's world behind the map).
	TableLock.pause()
	var own := Biomes.tables()
	if _gen == null and (_bundles != _biomes_of or _biomes.is_empty()):
		_biomes_of = _bundles
		Biomes.refresh(_bundles)
		_biomes = Biomes.tables()
	Biomes.use(_biomes)
	if _gen == null:
		# Its spawn is looked for a little each frame once the map is drawn (a seed far
		# from good land took seconds on a phone).
		_gen = WorldGen.new(_seed, 48, _options, false)
		if not seek:
			_gen.seeking = false
		if not _start_first:
			_todo = [Rect2i(Vector2i.ZERO, map_size)]
	if _start_first:
		if _gen.seek_spawn(SEEK_BUDGET_US):
			_start_found()
		elif _gen.start_missed:
			# No place for a start in the biome chosen: the map as without a choice.
			_start_first = false
			missed = true
			_todo = [Rect2i(Vector2i.ZERO, map_size)]
			start_changed.emit()
	var top_left := corner()
	var drew := false
	while not _todo.is_empty() and Time.get_ticks_usec() - t0 < MAP_BUDGET_US:
		# A few rows of the first part at once, about a map's width of columns (a narrow
		# strip of a move sideways would take many small windows).
		var r: Rect2i = _todo[0]
		var rows := clampi(map_size.x / r.size.x, 1, r.size.y)
		# A river narrower than a pixel is still drawn, a pixel wide.
		_gen.net_least = step * 0.6 if step > 2 else 0.0
		var lay := _gen.lay_out(top_left.x + r.position.x * step, top_left.y + r.position.y * step,
			r.size.x, rows, step)
		_gen.net_least = 0.0
		for j in rows:
			for i in r.size.x:
				_image.set_pixel(r.position.x + i, r.position.y + j, _gen.column_color(lay, j * r.size.x + i))
		drew = true
		if rows < r.size.y:
			_todo[0] = Rect2i(r.position.x, r.position.y + rows, r.size.x, r.size.y - rows)
		else:
			_todo.pop_front()
	if drew:
		_texture.update(_image)
	var left := maxi((MAP_BUDGET_US if drew else SEEK_BUDGET_US) - (Time.get_ticks_usec() - t0), 0)
	if seek and _todo.is_empty() and not _start_first:
		if _gen.seeking:
			if _gen.seek_spawn(left):
				_start_found()
		elif near == null and _gen.look_round(left):
			near = _gen.start_look
			start_changed.emit()
	Biomes.use(own)
	TableLock.resume()


## The start is found: marked, and the map goes to it where it should.
func _start_found() -> void:
	var at: Vector3i = _gen.spawn_guess
	marked_at = Vector2i(at.x, at.z)
	marked = true
	missed = _gen.start_missed
	if _start_first:
		_start_first = false
		if _to_start or not in_sight(marked_at):
			middle = marked_at
		_todo = [Rect2i(Vector2i.ZERO, map_size)]
	elif _to_start and not in_sight(marked_at):
		_shift((marked_at - middle) / step)
	_marker.queue_redraw()
	start_changed.emit()
