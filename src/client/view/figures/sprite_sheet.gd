extends RefCounted
## A sheet of animation frames for an upright sprite, described by data: a grid of
## frames with one row per drawn direction, the directions that are mirrors of a
## drawn one, and named animations as lists of columns. Whoever draws the frames (see
## Figure) puts them into one texture, so a sprite is one quad with one texture
## whatever it wears and holds. The description is shaped like the data a mod will
## carry (see plan/architecture/modding.md), so it can move there as is.
##
## Description keys:
##   frame: [width, height] of a frame in pixels; the feet stand on the row above the last.
##   directions: drawn directions, one row each, e.g. ["s", "se", "e", "ne", "n"].
##   mirror: {direction: drawn direction} for directions shown flipped.
##   animations: {name: {"frames": [column, ...], "fps": float}}.
##   outline: the colour (html) of the line round the figure, left out for none (see outline_rect).

## All eight directions in order of the compass turned clockwise from south, so
## direction_of() can pick one by angle.
const COMPASS := ["s", "sw", "w", "nw", "n", "ne", "e", "se"]

var frame_size: Vector2i
var directions: Array
var mirror: Dictionary
var animations: Dictionary
var outline: bool
var outline_colour: Color
var texture: ImageTexture
## The columns the texture has, from column `first` on: all of them, or a few (Figure.only). Every other column's
## number (an animation's frames, spots, tips, shifts) counts from the whole sheet's first.
var columns := 1
var first := 0
## Where the lights held burn in each frame they show in: {Vector2i(column, row): their
## pixels in the frame, one a hand, as Vector3i(x, y, 1 when the hand holds it behind
## the body else 0)} (see Figure).
var spots := {}
## Where the tip of a rod held is, by frame (Vector2i(column, row)): the pixel of it
## farthest from the hand (see Figure), for the fishing line to hang from.
var tips := {}
## Where the reel of a kite in the hand in use is, by frame (Vector2i(column, row)): its middle pixel (see Figure), for its
## cord to run from.
var grips := {}
## How many pixels to the right of where its frame is drawn a body that fell lies, by frame
## (Vector2i(column, row)): one longer than the frame has room for beside its feet is drawn
## inside it and moved by this much (Figure.fallen).
var shifts := {}
## Whether the deaths' columns are drawn (Figure.falls).
var falls_made := false
## Whether the dances' columns are drawn (Figure.dances).
var dances_made := false
## Images filled with one colour, by size and colour (filled).
static var _filled := {}


func _init(description: Dictionary) -> void:
	frame_size = Vector2i(description.frame[0], description.frame[1])
	directions = description.directions
	mirror = description.get("mirror", {})
	animations = description.animations
	outline = description.has("outline")
	outline_colour = Color.html(str(description.get("outline", "000000")))
	for anim in animations.values():
		for col in anim.frames:
			columns = maxi(columns, col + 1)


## The size of the whole grid in pixels.
func image_size() -> Vector2i:
	return Vector2i(frame_size.x * columns, frame_size.y * directions.size())


## Puts the drawn grid into the texture: made the first time, drawn over the one there when it is as big, else a
## texture of the new size. A texture the screen draws now is not drawn over while the graphics card may still draw the
## frames queued (the bag's figure draws into one of its own ring instead, FigurePreview._show_image).
func show(img: Image) -> void:
	if texture == null:
		texture = ImageTexture.create_from_image(img)
	elif Vector2i(texture.get_size()) == img.get_size() and texture.get_format() == img.get_format() \
			and not img.has_mipmaps():
		texture.update(img)
	else:
		texture.set_image(img)


## The eight-way direction a movement wish points to (x east, y south).
static func direction_of(move: Vector2) -> String:
	# Clockwise from south: south is 0, west a quarter turn, north a half.
	var turn := fposmod(atan2(-move.x, move.y) / TAU, 1.0)
	return COMPASS[roundi(turn * 8.0) % 8]


## UV rectangle (offset x, y, size x, y) of the frame to show: direction `dir`,
## animation `anim` at time `t` seconds. A mirrored direction gets a negative width,
## so the shader samples the drawn direction flipped.
func frame_uv(dir: String, anim: String, t: float) -> Vector4:
	var f := frame_at(dir, anim, t)
	var w := 1.0 / columns
	var h := 1.0 / directions.size()
	var x := f.x - first
	if f.z == 1:
		return Vector4((x + 1) * w, f.y * h, -w, h)
	return Vector4(x * w, f.y * h, w, h)


## The frame to show (see frame_uv): its column, its row and 1 when it is shown
## flipped, else 0.
func frame_at(dir: String, anim: String, t: float) -> Vector3i:
	var flipped := mirror.has(dir)
	var drawn: String = mirror[dir] if flipped else dir
	var row := maxi(0, directions.find(drawn))
	var a: Dictionary = animations[anim]
	var frames: Array = a.frames
	var col: int = frames[int(t * a.fps) % frames.size()]
	if col >= first + columns and animations.has("idle"):
		# Not made in this sheet (Figure._columns_wanted): one stands till the sheet with it is there.
		col = animations.idle.frames[0]
	return Vector3i(col, row, 1 if flipped else 0)


## Draws `colour` on every clear pixel of `r` next to a drawn one (4 neighbours): the figure is stamped
## in it one pixel each way under itself. The outermost pixels of a frame have to stay clear, or the
## outline would spill into the next frame.
static func outline_rect(img: Image, r: Rect2i, colour: Color) -> void:
	var part := img.get_region(r)
	var whole := Rect2i(Vector2i.ZERO, r.size)
	var out := Image.create_empty(r.size.x, r.size.y, false, Image.FORMAT_RGBA8)
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		out.blit_rect_mask(filled(r.size, colour), part, whole, d)
	out.blend_rect(part, whole, Vector2i.ZERO)
	img.blit_rect(out, whole, r.position)


## A picture of `size` all of `colour`, kept.
static func filled(size: Vector2i, colour: Color) -> Image:
	var key := [size, colour]
	if not _filled.has(key):
		var img := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
		img.fill(colour)
		_filled[key] = img
	return _filled[key]
