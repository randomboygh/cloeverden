extends Control
## A canvas as it will look in its place (the painter's «In the room», user 2026-12-31): a painting or a hung rug on the
## wall of a furnished room, a woven rug on its floor, a banner on its pole before a house, a point a voxel, a voxel a
## pixel, in the game's own view (straight from the south, the height and the depth drawn as long as they are).
##
## It is drawn by hand into a picture, no 3D: the room has no shader to build, costs nothing once drawn, and its pixels are
## the game's. A voxel `x`, `y`, `z` (z to the viewer, 0 at the wall) shows its front at row `wall + z - y` and its top a row
## higher; of two in one pixel the one with the larger y + z is nearer. The room is drawn and lit once (`_build`), what
## is painted is laid over it each time it changes (`_lay`), a banner's cloth each time it waves.

const Content := preload("res://src/shared/content/content.gd")
const Items := preload("res://src/shared/content/items.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Picture := preload("res://src/shared/game/people/picture.gd")
const PixelTextures := preload("res://src/client/common/pixel_textures.gd")
const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")
const VoxelShade := preload("res://src/client/view/models/voxel_shade.gd")
const PaintingModel := preload("res://src/client/view/models/painting_model.gd")
const BannerModel := preload("res://src/client/view/models/banner_model.gd")

## The room across and its floor's depth, in voxels; its wall's height, and the height a picture hangs at.
const WIDE := 114
const DEEP := 52
const DEEPEST := 72
const TALL := 44
const TALLEST := 58
const HANGS := 12
## The materials of the walls to choose from, with the floor of each.
const WALLS := [["materials:log_wall", "materials:planks"], ["materials:whitewash", "materials:planks"], ["materials:cut_stone", "materials:planks"],
	["materials:brick", "materials:planks"]]
const LANTERN := "tools:lantern"
## A wall or a floor of a material no mod open has.
const BARE := Color("#8a6a48")
const GRASS := "core:grass"
## How light the sides of a thing are by day: its top and its front.
const TOP := 1.0
const FRONT := 0.86
## The evening: what is lit by no lamp, the lamp's colour, how far it reaches (voxels).
const DUSK := Color(0.30, 0.33, 0.52)
const LAMP := Color(1.0, 0.78, 0.48)
const REACH := 84.0
## The fire in the hearth's mouth: a column, a height over its floor, a colour.
const FIRE := [[5, 1, Color("#e8662a")], [6, 1, Color("#f59a34")], [7, 1, Color("#ffd873")], [8, 1, Color("#ffd873")], [9, 1, Color("#f59a34")],
	[10, 1, Color("#e8662a")], [6, 2, Color("#e8662a")], [7, 2, Color("#f59a34")], [8, 2, Color("#ffd873")], [9, 2, Color("#f59a34")],
	[7, 3, Color("#e8662a")], [8, 3, Color("#f59a34")], [8, 4, Color("#e8662a")]]
## The height written for what glows by itself (`_lit`).
const GLOWS := 1000
const DAY_SKY := Color("#a9d3ec")
const DUSK_SKY := Color("#232a4c")
## Seconds a phase of the cloth's wave is shown.
const WAVE := 0.11

## Which of WALLS the room has, and whether it is evening there.
var walls := 0
var evening := false
var _item := ""
var _text := ""
var _tall := TALL
var _deep := DEEP
## The rows there is room for (`fill`), 0 for as many as the room needs.
var _rows := 0
## Of each pixel of the room: how near (y + z), how high (y), its colour unlit.
var _near := PackedInt32Array()
var _high := PackedInt32Array()
var _unlit := PackedColorArray()
## The lamps: where, how bright.
var _lamps: Array = []
## The patch of sun on the floor: the corner by the wall and its size.
var _sun := Rect2i()
var _room: Image
## The room with the canvas in it, and the texture drawn of it.
var picture: Image
var _shown: ImageTexture
var _phase := -1


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


## Takes the room `px` UI pixels give: a taller wall and a deeper floor, for no bare strip over or under it.
func fill(px: Vector2i) -> void:
	var k := maxi(1, px.x / WIDE)
	if _rows == px.y / k:
		return
	_rows = px.y / k
	if _room != null:
		_build()
		_lay()


## The least height, in UI pixels, canvas `item`'s room takes drawn `wide` across.
static func least_for(wide: float, item: String) -> float:
	return (_tall_for(item) + DEEP - 8) * maxf(1.0, floorf(wide / WIDE))


## A picture of each of WALLS for its button.
func pictures() -> Array:
	return WALLS.map(func(w: Array) -> Texture2D:
		var tile := PixelTextures.texture_of(Mat.index(w[0]))
		if tile == null:
			# No mod open has it: the plain wood `_plane` draws then.
			tile = Image.create(PixelTextures.TILE * 2, PixelTextures.TILE, false, Image.FORMAT_RGBA8)
			tile.fill(BARE)
		return ImageTexture.create_from_image(tile.get_region(Rect2i(PixelTextures.TILE, 0, PixelTextures.TILE, PixelTextures.TILE))))


static func _tall_for(item: String) -> int:
	return TALL if Picture.lies(item) else maxi(TALL, HANGS + Picture.size_of(item).y + 6)


## Shows canvas `item` with picture text `text` in the room.
func show_canvas(item: String, text: String) -> void:
	_text = text
	if item != _item or _room == null:
		_item = item
		_build()
	_lay()


func set_walls(i: int) -> void:
	walls = posmod(i, WALLS.size())
	_build()
	_lay()


func set_evening(on: bool) -> void:
	evening = on
	_build()
	_lay()


func _draw() -> void:
	if _shown == null:
		return
	var s := Vector2(_shown.get_size())
	var k := maxf(1.0, floorf(minf(size.x / s.x, size.y / s.y)))
	draw_texture_rect(_shown, Rect2(((size - s * k) * 0.5).floor(), s * k), false)


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or _item == "" or not _waves():
		return
	var f := int(Time.get_ticks_msec() * 0.001 / WAVE) % BannerModel.FRAMES
	if f != _phase:
		_lay()


func _waves() -> bool:
	return Items.get_item(_item).get("banner", false)


## Draws the room anew, with nothing painted in it, and lights it.
func _build() -> void:
	_tall = _tall_for(_item)
	_deep = DEEP
	if _rows > 0:
		_tall = clampi(_rows - DEEP, _tall, maxi(_tall, TALLEST))
		_deep = clampi(_rows - _tall, DEEP - 8, DEEPEST)
	var n := WIDE * (_tall + _deep)
	_near.resize(n)
	_high.resize(n)
	_unlit.resize(n)
	_lamps = []
	_sun = Rect2i()
	var outside := _waves()
	_plane(WALLS[walls][0], false)
	_plane(GRASS if outside else WALLS[walls][1], true)
	if outside:
		_yard()
	elif Picture.lies(_item):
		_floor_room()
	else:
		_wall_room()
	_room = Image.create(WIDE, _tall + _deep, false, Image.FORMAT_RGBA8)
	for i in n:
		_room.set_pixel(i % WIDE, i / WIDE, _lit(_unlit[i], i, _near[i], _high[i]))


## The wall (or the floor) of material `id`: its side tile (its top one).
func _plane(id: String, is_floor: bool) -> void:
	var tile := PixelTextures.texture_of(Mat.index(id))
	var t := PixelTextures.TILE
	for v in (_deep if is_floor else _tall):
		for x in WIDE:
			var c := BARE
			if tile != null:
				c = tile.get_pixel(x % t + (0 if is_floor else t), v % t if is_floor else t - 1 - v % t)
			var i := (_tall + v if is_floor else _tall - 1 - v) * WIDE + x
			_unlit[i] = c if is_floor else c * FRONT
			# Just behind whatever stands or hangs there.
			_near[i] = (v if is_floor else v) - 1
			_high[i] = 0 if is_floor else v
	if is_floor:
		# The foot of the wall is in its shade.
		for v in 3:
			for x in WIDE:
				_unlit[(_tall + v) * WIDE + x] *= [0.78, 0.86, 0.94][v]


## Model `m` into the room with its corner at `at`.
func _put(m, at: Vector3i, shade := VoxelShade.STANDS) -> void:
	if m == null:
		return
	var feet := {}
	for p: Vector3i in m.voxels:
		var q := p + at
		if shade == VoxelShade.STANDS and q.y < 7:
			for dz in 3:
				for dx in range(-1, 2):
					var f := Vector2i(q.x + dx, q.z + dz)
					feet[f] = minf(feet.get(f, 1.0), 0.72 if dx == 0 and dz == 0 else 0.84)
	for f: Vector2i in feet:
		if f.x >= 0 and f.x < WIDE and f.y >= 0 and f.y < _deep:
			var i := (_tall + f.y) * WIDE + f.x
			if _high[i] == 0:
				_unlit[i] *= feet[f]
	var mine := {}
	_each(m, at, func(x: int, row: int, near: int, high: int, c: Color) -> void:
		var i := row * WIDE + x
		_near[i] = near
		_high[i] = high
		_unlit[i] = c
		mine[i] = near)
	# The dark line round it, as the things of the world have (VoxelContour).
	if shade == VoxelShade.STANDS:
		var line := {}
		for i: int in mine:
			for by: int in [-1, 1, -WIDE, WIDE]:
				var j := i + by
				if not mine.has(j) and j >= 0 and j < _near.size() and absi(j % WIDE - i % WIDE) <= 1 and _near[j] < mine[i]:
					line[j] = true
		for j: int in line:
			_unlit[j] = Color(_unlit[j] * 0.5, 1.0)


## Calls `put` (x, row, near, high, colour) for each pixel of model `m` at `at` nothing of the room stands before.
func _each(m, at: Vector3i, put: Callable) -> void:
	var rows := _tall + _deep
	for p: Vector3i in m.voxels:
		var q := p + at
		if q.x < 0 or q.x >= WIDE:
			continue
		var c: Color = m.voxels[p]
		if m.glass.has(p):
			c = (DUSK_SKY if evening else DAY_SKY).lightened(0.12 if (p.x + p.y) % 5 == 0 else 0.0)
		c.a = 1.0
		for top in 2:
			if m.voxels.has(p + (Vector3i.UP if top == 1 else Vector3i.BACK)):
				continue
			var row := _tall + q.z - q.y - top
			if row < 0 or row >= rows or _near[row * WIDE + q.x] > q.y + q.z:
				continue
			put.call(q.x, row, q.y + q.z, q.y, c if top == 1 else Color(c * FRONT, 1.0))


## Colour `c` of pixel `i` in the light of the hour, `near` and `high` as the pixel has them.
func _lit(c: Color, i: int, near: int, high: int) -> Color:
	if high == GLOWS:
		return c
	var x := i % WIDE
	var z := near - high
	if not evening:
		if _sun.has_area() and high == 0 and z >= _sun.position.y and z < _sun.end.y:
			# The window's light slants over the floor.
			var along := x - _sun.position.x - (z - _sun.position.y) / 2
			if along >= 0 and along < _sun.size.x and along % 8 != 7:
				c = c * Color(1.22, 1.17, 1.02)
		return Color(c, 1.0).clamp()
	var light := DUSK
	for l: Array in _lamps:
		var d: float = (Vector3(x, high, maxi(z, 0)) - Vector3(l[0])).length() / REACH
		light += LAMP * (l[1] * pow(maxf(0.0, 1.0 - d), 1.6))
	return Color(c * light, 1.0).clamp()


## The model of the thing of prop `kind`, null where no mod open has one.
static func _thing(kind: String):
	return VoxelProps.prop(kind) if Items.with_prop(kind) != "" else null


## A room with a wall for a picture: a window, a hearth, a table with chairs.
func _wall_room() -> void:
	_put(_thing("window_2x2"), Vector3i(4, 16, -4), VoxelShade.NONE)
	_sun = Rect2i(6, 3, 15, 26)
	_hearth(Vector3i(WIDE - 20, 0, 0))
	_put(_thing("wooden_bed"), Vector3i(3, 0, 6))
	_put(_thing("wooden_bench"), Vector3i(WIDE / 2 - 8, 0, 1))
	_put(_thing("table"), Vector3i(WIDE - 40, 0, 30))
	_put(_thing("stool"), Vector3i(WIDE - 50, 0, 34))
	_put(_thing("stool"), Vector3i(WIDE - 23, 0, 35))
	_put(_thing("chest"), Vector3i(8, 0, 32))
	_lantern(Vector3i(15, 10, 38))


## A room with the middle of its floor for a rug.
func _floor_room() -> void:
	_put(_thing("window_2x2"), Vector3i(WIDE / 2 - 30, 16, -4), VoxelShade.NONE)
	_sun = Rect2i(WIDE / 2 - 28, 3, 15, 26)
	_hearth(Vector3i(WIDE / 2 + 12, 0, 0))
	_put(_thing("tall_clock"), Vector3i(WIDE / 2 - 4, 0, 0))
	_put(_thing("wooden_bed"), Vector3i(3, 0, 1))
	_put(_thing("chest"), Vector3i(WIDE - 18, 0, 0))
	_put(_thing("rocking_chair"), Vector3i(WIDE - 24, 0, 20))
	_put(_thing("table"), Vector3i(6, 0, 30))
	_put(_thing("stool"), Vector3i(24, 0, 34))
	_lantern(Vector3i(14, 6, 38))


func _hearth(at: Vector3i) -> void:
	if _thing("fireplace") == null:
		return
	_put(_thing("fireplace"), at)
	_lamps.append([Vector3(at) + Vector3(8, 6, 12), 1.25])
	# The fire in its mouth, lit by nothing but itself.
	for f: Array in FIRE:
		var i: int = (_tall + at.z + 7 - f[1]) * WIDE + at.x + f[0]
		_unlit[i] = f[2]
		_near[i] = at.z + 7 + f[1]
		_high[i] = GLOWS


## A lantern standing at `at`.
func _lantern(at: Vector3i) -> void:
	if Items.has(LANTERN):
		_put(VoxelProps.standing(Items.get_item(LANTERN)), at, VoxelShade.HUNG)
		_lamps.append([Vector3(at) + Vector3(0, 6, 4), 0.8])


## Before a house: its door, a window, a bench by the wall.
func _yard() -> void:
	_put(_thing("window_2x2"), Vector3i(WIDE - 30, 12, -4), VoxelShade.NONE)
	_put(_thing("door"), Vector3i(WIDE / 2 + 6, 0, 0), VoxelShade.NONE)
	_put(_thing("wooden_bench"), Vector3i(WIDE - 30, 0, 2))
	_put(_thing("barrel"), Vector3i(4, 0, 2))
	_lantern(Vector3i(WIDE - 22, 4, 6))
	_lantern(Vector3i(8, 10, 8))


## Lays what is painted over the room.
func _lay() -> void:
	var img: Image = _room.duplicate()
	var put := func(x: int, row: int, near: int, high: int, c: Color) -> void:
		img.set_pixel(x, row, _lit(c, row * WIDE + x, near, high))
	# What is painted hides itself too: its farther voxels first.
	var rec := Items.get_item(_item)
	var size_ := Picture.size_of(_item)
	if _waves():
		_phase = int(Time.get_ticks_msec() * 0.001 / WAVE) % BannerModel.FRAMES
		var on_wall: bool = rec.get("wall", false)
		var at := Vector3i(WIDE / 2 - 30, 10, 0) if on_wall else Vector3i(WIDE / 2 - size_.x / 2 - 14, 0, 26)
		_each(VoxelProps.prop(rec.prop), at, put)
		var h: Array = rec.get("banner_hoist", [4.0, 30.0, 4.0])
		_each(BannerModel.frame(_item, _text, 1, _phase), at + Vector3i(int(h[0]) + 1, int(h[1]) - 1, int(h[2])), put)
	else:
		var m = PaintingModel.painted(VoxelProps.prop(rec.prop), _item, _text)
		if Picture.lies(_item):
			_each(m, Vector3i((WIDE - size_.x) / 2, 0, 16 + (_deep - 20 - size_.y) / 2), put)
		else:
			var low := Picture.bottom_of(_item)
			var at := Vector3i((WIDE - size_.x) / 2, maxi(HANGS, (_tall + 4 - size_.y) / 2) - low, 0)
			for x in range(at.x, at.x + size_.x + 2):
				# The frame's shade on the wall under it.
				var row := _tall - (at.y + low) + 1
				if row < _tall and _high[row * WIDE + x] > 0:
					img.set_pixel(x, row, img.get_pixel(x, row).darkened(0.35))
			_each(m, at, put)
	picture = img
	if _shown == null or Vector2i(_shown.get_size()) != img.get_size():
		_shown = ImageTexture.create_from_image(img)
	else:
		_shown.update(img)
	queue_redraw()
