extends Control
## The character drawn big («Персонаж» and its windows, and the tab of «Создать сервер» and
## «Присоединиться», CharacterPage; the inventory's «Персонаж», PersonPanel): the figure's
## sheet (Figure) in look `look` (Figure.dressed), with what its hands hold (`hold`), in
## the colours of the looks picked (paint), breathing (its `idle` frames), `pixels` screen
## pixels a pixel of it, a short shadow of it falling to the north-west on its stand.
## A finger or the mouse dragged across turns it through the eight directions (a step
## each TURN_DRAG pixels, the front following the finger); a tap on its left or right
## half turns it a step that way; `turn` does it from keys. It stands on a round stand
## (_draw_stand) that swings round with it, a lit mark at its front, drawn as one picture made anew only
## when its marks move. Only the standing frames are built (Figure.only, `idle`'s columns: the rest of the
## sheet would go unseen, and a hand's thing changed builds it anew), a few parts of a row a frame
## (Figure.step, BUILD_BUDGET_US), so opening the tab never stops the menu for a frame of its own; kept by look and what
## is held (KEPT), shown again at once. Each picture shown goes into a texture of its own small ring that the screen has
## not drawn lately (RING, IDLE_FRAMES): neither a texture made anew nor the one shown, which the graphics card may still
## be drawing frames behind.

const Figure := preload("res://src/client/view/figures/figure.gd")
const SpriteSheet := preload("res://src/client/view/figures/sprite_sheet.gd")
const PreviewShader := preload("res://shaders/figure_preview.gdshader")

## Pixels of drag that turn it a step.
const TURN_DRAG := 24.0
## Time the building of the sheet may take a frame, in microseconds.
const BUILD_BUDGET_US := 3000
## The time every preview spent building (µs, its picture sent with the last step): PerfPanel marks a frame it took.
static var built_us := 0
## The sheets built before kept, by look and what is held (the image of each): a hand's thing changed back shows its
## sheet again at once, without building it.
const KEPT := 6
## The textures the pictures shown go into in turn, and the frames one must have gone undrawn to be drawn into: a
## picture drawn into the texture shown held a PC's frame of a tap in the bag ~70 ms in «rest: input» (GTX 1650: the
## driver waiting for the frames queued that draw it, ~3 frames, 2026-12-16; a texture made anew instead held it in
## «engine», #1313).
const RING := 3
const IDLE_FRAMES := 5
## The pictures sent to the textures (_show_image) and the time it took, µs, by every preview: PerfPanel marks a frame.
static var sends := 0
static var send_us := 0
## The direction it faces at first: three quarters, as the camera sees the world.
const FIRST := "se"
## The round stand it turns on, in the figure's pixels: half its width and depth across
## the top, how deep its side is, and how far under the frame's bottom row it reaches
## (room kept for it below the frame).
const STAND_RX := 11
const STAND_RY := 4
const STAND_SIDE := 2
const STAND_BELOW := STAND_RY + STAND_SIDE + 1
## Its colours: the top, its rim, the side, the marks that show it turn, and the one at
## the front.
const STAND_TOP := Color("#c9b896")
const STAND_RIM := Color("#a8956f")
const STAND_SIDE_COLOR := Color("#5b4630")
const STAND_MARK := Color("#8a7756")
const STAND_FRONT := Color("#e9b44c")
## How fast the stand swings to the way the figure faces (the figure turns at once).
const STAND_SPEED := 14.0
## The shadow on the stand's top, to the north-west (up and to the left on the screen)
## whichever way the figure faces: each pixel of the figure darkens the stand's pixel
## SHADOW_SLANT from its foot for each pixel of its height (short, and flat as the stand's
## top is seen, STAND_RY of STAND_RX), only where the stand's top is; dark, see-through.
const SHADOW_SLANT := Vector2(-0.45, -0.18)
const SHADOW := Color(0.22, 0.14, 0.06, 0.35)
## The way each direction faces on the screen (x right, y down: south towards the viewer).
const WAYS := {"s": Vector2(0, 1), "sw": Vector2(-1, 1), "w": Vector2(-1, 0), "nw": Vector2(-1, -1),
	"n": Vector2(0, -1), "ne": Vector2(1, -1), "e": Vector2(1, 0), "se": Vector2(1, 1)}

var look: Array = []
## What the hands hold (Player.held: "left", "right" as Hands.look, "active"); {} for nothing.
var held := {}
var pixels := 4
## The part of the frame drawn, in its pixels (the figure's frame, Figure.data: the room
## round the body that only the things held reach can be left out to draw it bigger);
## empty: the whole frame. Its bottom is the frame's: the stand stays under the feet.
var crop := Rect2i()
## The sheet shown; null until built.
var sheet: SpriteSheet = null
## The ring's textures (made as they are first needed, RING at most) and the frame each was drawn last
## (Engine.get_frames_drawn); a picture waiting for one of them to come free (_show_image), null when none.
var _ring: Array[ImageTexture] = []
var _drawn_in: Array[int] = []
var _waiting: Image = null
## The figure being built (Figure), null when done.
var _build = null
## What the sheet under way is built for (look and what is held) and the images of those built before (KEPT).
var _build_key := ""
var _kept := {}
## The standing frames of the sheet shown (its first columns, those of `idle`), read for
## the shadow, and the shadow of each frame shown so far (see _shadow).
var _image: Image = null
var _shadows := {}
var _dir := SpriteSheet.COMPASS.find(FIRST)
var _time := 0.0
## Where a press began (x) and whether it has turned the figure since.
var _from := 0.0
var _down := false
var _dragged := false
## The angle the stand shows (radians on the screen), swinging to the facing's.
var _stand := WAYS[FIRST].angle()
## The stand's picture, a texel a pixel of it (_draw_stand), and the marks it was made with.
var _stand_tex: ImageTexture = null
var _stand_marks := {}


func _init(worn := [], scale_px := 4, part := Rect2i()) -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	crop = part
	set_pixels(scale_px)
	dress(worn if not worn.is_empty() else Figure.dressed({}))


## Draws it `scale_px` screen pixels a pixel of it.
func set_pixels(scale_px: int) -> void:
	pixels = scale_px
	var part := shown()
	custom_minimum_size = Vector2(part.size.x, part.size.y + STAND_BELOW) * pixels
	queue_redraw()


## The part of the frame drawn (crop, else the whole frame), in its pixels.
func shown() -> Rect2i:
	if crop.has_area():
		return crop
	var frame: Array = Figure.data().frame
	return Rect2i(0, 0, frame[0], frame[1])


## Shows the figure in look `worn`: the sheet is built anew over the next frames.
func dress(worn: Array) -> void:
	if worn == look and (sheet != null or _build != null):
		return
	look = worn
	_rebuild()


## Shows `left` and `right` in its hands (Hands.look, {} for an empty hand), `active` the
## hand in use ("left", "right"), as the world's figure holds them (Player.hold): the sheet
## is built anew over the next frames.
func hold(left: Dictionary, right: Dictionary, active: String) -> void:
	var next := {"left": left, "right": right, "active": active}
	if str(next) == str(held):
		return
	held = next
	_rebuild()


## The sheet built anew in look and with what is held, or the one built before for them shown again (_kept); the one
## shown stays till the new one is done, which is drawn into the same texture (SpriteSheet.show), not a new one.
func _rebuild() -> void:
	var key := str(look) + str(held)
	if sheet != null and _kept.has(key):
		_build = null
		_show_image(_kept[key])
		return
	_build = Figure.new(look, held)
	_build.keep_image = true
	# Its picture goes into the ring (_show_image), not into a texture of the build's.
	_build.shows = false
	# The standing frames alone: the first columns, those `idle` shows (and no falls).
	_build.only = _standing_columns()
	_build.falls = false
	_build_key = key


## Shows `img`, the image of a sheet built (its standing frames), and reads it for the shadow: drawn into a texture of
## the ring the screen has not drawn for IDLE_FRAMES frames; while each was drawn lately (changes a frame or two apart)
## it waits, the picture before still shown (_process).
func _show_image(img: Image) -> void:
	var t0 := Time.get_ticks_usec()
	var tex := _free_texture(img)
	_waiting = null if tex != null else img
	if tex == null:
		return
	sends += 1
	send_us += Time.get_ticks_usec() - t0
	sheet.texture = tex
	_take(img)
	queue_redraw()


## A texture of the ring with `img` drawn into it: one the screen has not drawn for IDLE_FRAMES frames, else a new one
## while the ring is not full; null while each was drawn lately.
func _free_texture(img: Image) -> ImageTexture:
	var now := Engine.get_frames_drawn()
	for i in _ring.size():
		if now - _drawn_in[i] <= IDLE_FRAMES:
			continue
		var tex := _ring[i]
		if Vector2i(tex.get_size()) == img.get_size() and tex.get_format() == img.get_format() and not img.has_mipmaps():
			tex.update(img)
		else:
			tex.set_image(img)
		return tex
	if _ring.size() >= RING:
		return null
	_ring.append(ImageTexture.create_from_image(img))
	_drawn_in.append(now - IDLE_FRAMES - 1)
	return _ring[-1]


## The standing frames of image `img` kept to be read for the shadow (_shadow).
func _take(img: Image) -> void:
	var fs: Vector2i = sheet.frame_size
	_image = img.get_region(Rect2i(0, 0, _standing_columns() * fs.x, img.get_height()))
	_shadows.clear()


## How many of the sheet's first columns the standing frames take (`idle`'s).
static func _standing_columns() -> int:
	return (Figure.data().animations.idle.frames as Array).max() + 1


## Shows the colours of the character's looks `looks` (Looks, Figure.paint) and of the
## clothes of `gear` dyed `dyes` (Figure.dye_colours): swapped by its shader, the sheet
## stays.
func paint(looks: Dictionary, gear := {}, dyes := {}) -> void:
	if material == null:
		material = ShaderMaterial.new()
		material.shader = PreviewShader
	Figure.paint(material, looks, gear, dyes)


## The direction it faces (SpriteSheet.COMPASS).
func facing() -> String:
	return SpriteSheet.COMPASS[_dir]


## Turns it `steps` eighths: positive brings its front to the right of the screen.
func turn(steps: int) -> void:
	# COMPASS goes clockwise from the south (as seen from above): a front moving right
	# of the screen goes the other way.
	_dir = posmod(_dir - steps, SpriteSheet.COMPASS.size())
	queue_redraw()


func _process(delta: float) -> void:
	# Hidden (a tab or a window not shown) it neither builds nor breathes.
	if not is_visible_in_tree():
		return
	if _waiting != null and sheet != null:
		_show_image(_waiting)
	build_for(BUILD_BUDGET_US)
	_time += delta
	_stand = lerp_angle(_stand, WAYS[facing()].angle(), minf(delta * STAND_SPEED, 1.0))
	queue_redraw()


## Builds the sheet under way for `budget_us` (a step past it at most) and shows it once it is done, kept (KEPT).
func build_for(budget_us: int) -> void:
	if _build == null:
		return
	var t0 := Time.get_ticks_usec()
	while _build != null and Time.get_ticks_usec() - t0 < budget_us:
		if _build.step():
			# The new sheet shows the picture before till its own is in a texture of the ring.
			var before: ImageTexture = sheet.texture if sheet != null else null
			sheet = _build.target
			sheet.texture = before
			if _kept.size() >= KEPT and not _kept.has(_build_key):
				_kept.erase(_kept.keys()[0])
			_kept[_build_key] = _build.image
			var img: Image = _build.image
			_build = null
			built_us += Time.get_ticks_usec() - t0
			_show_image(img)
			return
	built_us += Time.get_ticks_usec() - t0


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_from = event.position.x
			_down = true
			_dragged = false
		elif _down:
			_down = false
			if not _dragged:
				turn(1 if event.position.x >= size.x * 0.5 else -1)
		accept_event()
	elif event is InputEventMouseMotion and _down:
		var dx: float = event.position.x - _from
		while absf(dx) >= TURN_DRAG:
			var s := 1 if dx > 0.0 else -1
			turn(s)
			_from += s * TURN_DRAG
			dx -= s * TURN_DRAG
			_dragged = true
		accept_event()


func _draw() -> void:
	if sheet == null or sheet.texture == null:
		return
	var f := sheet.frame_at(facing(), "idle", _time)
	var fs := Vector2(sheet.frame_size)
	var part := shown()
	# A frame drawn mirrored shows the other side of its picture.
	var left: float = part.position.x if f.z != 1 else fs.x - part.end.x
	var src := Rect2(Vector2(f.x, f.y) * fs + Vector2(left, part.position.y), Vector2(part.size))
	var drawn := Vector2(part.size) * pixels
	# The part drawn and the stand under it, centred together.
	var whole := Vector2(part.size.x, part.size.y + STAND_BELOW) * pixels
	var at := ((size - whole) * 0.5).floor()
	var centre := at + (Vector2(fs.x * 0.5, fs.y - 1.0) - Vector2(part.position)) * pixels
	_draw_stand(centre)
	for run: Vector3i in _shadow(f, sheet.frame_size):
		draw_rect(Rect2(centre + Vector2(run.x - 0.5, run.y) * pixels, Vector2(run.z, 1) * pixels), SHADOW)
	if f.z == 1:
		draw_set_transform(at + Vector2(drawn.x, 0.0), 0.0, Vector2(-1.0, 1.0))
	else:
		draw_set_transform(at)
	draw_texture_rect_region(sheet.texture, Rect2(Vector2.ZERO, drawn), src)
	draw_set_transform(Vector2.ZERO)
	var i := _ring.find(sheet.texture)
	if i >= 0:
		_drawn_in[i] = Engine.get_frames_drawn()


## The shadow of frame `f` (SpriteSheet.frame_at; `fs` its size) on the stand's top: runs
## of the stand's pixels it darkens along a row (x, y from the top's centre as
## _draw_stand counts them, and how many), worked out the first time the frame shows.
func _shadow(f: Vector3i, fs: Vector2i) -> Array:
	if _shadows.has(f):
		return _shadows[f]
	if _image == null or (f.x + 1) * fs.x > _image.get_width():
		return []
	var cells := {}
	for y in fs.y:
		var h := fs.y - 1 - y
		for x in fs.x:
			# The frame as drawn: a mirrored one shows its picture the other way.
			var from := f.x * fs.x + (fs.x - 1 - x if f.z == 1 else x)
			if _image.get_pixel(from, f.y * fs.y + y).a < 0.5:
				continue
			var p := Vector2i(x - (fs.x >> 1) + roundi(h * SHADOW_SLANT.x), roundi(h * SHADOW_SLANT.y))
			if _inside(p.x, p.y):
				cells[p] = true
	var runs := []
	for y in range(-STAND_RY, STAND_RY + 1):
		var x := -STAND_RX
		while x <= STAND_RX:
			if not cells.has(Vector2i(x, y)):
				x += 1
				continue
			var x0 := x
			while cells.has(Vector2i(x, y)):
				x += 1
			runs.append(Vector3i(x0, y, x - x0))
	_shadows[f] = runs
	return runs


## The round stand under the feet (its top's centre at `centre`), drawn in the figure's
## pixels: a top with a rim, a side under it, and eight marks round it, the front one
## lit, turned by `_stand` so the stand turns with the figure.
func _draw_stand(centre: Vector2) -> void:
	var marks := {}
	for k in 8:
		var a := _stand + k * TAU / 8.0
		var p := Vector2i(roundi(cos(a) * (STAND_RX - 2)), roundi(sin(a) * (STAND_RY - 1)))
		# The front's mark wins a pixel two share.
		if k == 0 or not marks.has(p):
			marks[p] = STAND_FRONT if k == 0 else STAND_MARK
	# Its picture made anew only when a mark moved (a pixel a rect each frame was ~250 rects, PC 0.5 ms).
	if _stand_tex == null or marks != _stand_marks:
		_stand_marks = marks
		var img := Image.create_empty(2 * STAND_RX + 1, 2 * STAND_RY + STAND_SIDE + 1, false, Image.FORMAT_RGBA8)
		for y in range(-STAND_RY, STAND_RY + STAND_SIDE + 1):
			for x in range(-STAND_RX, STAND_RX + 1):
				img.set_pixel(x + STAND_RX, y + STAND_RY, _stand_pixel(x, y, marks))
		if _stand_tex == null:
			_stand_tex = ImageTexture.create_from_image(img)
		else:
			_stand_tex.update(img)
	draw_texture_rect(_stand_tex, Rect2(centre + Vector2(-STAND_RX - 0.5, -STAND_RY) * pixels,
		Vector2(_stand_tex.get_size()) * pixels), false)


## The colour of the stand's pixel (x, y) from its top's centre (none: clear).
func _stand_pixel(x: int, y: int, marks: Dictionary) -> Color:
	var on_top := _inside(x, y)
	if on_top:
		if not _inside(x, y + 1) or not _inside(x - 1, y) or not _inside(x + 1, y) or not _inside(x, y - 1):
			return STAND_RIM
		return marks.get(Vector2i(x, y), STAND_TOP)
	for d in range(1, STAND_SIDE + 1):
		if _inside(x, y - d) and y > 0:
			return STAND_SIDE_COLOR
	return Color(0, 0, 0, 0)


## Whether (x, y) is on the stand's top, an ellipse STAND_RX by STAND_RY.
func _inside(x: int, y: int) -> bool:
	var fx := float(x) / (STAND_RX + 0.5)
	var fy := float(y) / (STAND_RY + 0.5)
	return fx * fx + fy * fy <= 1.0
