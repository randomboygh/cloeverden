extends RefCounted
## An animal's picture by its record: the animals drawn in the world, the knowledge book's cards and the sparrow of the
## main menu read it here. Apart from creatures.gd, which the main menu's scene does not load (src/client/start.gd).

const Content := preload("res://src/shared/content/content.gd")
const Pictures := preload("res://src/shared/content/pictures.gd")

## The frames that stand in a row after those of the hop, by their fields in the species' record.
const AFTER_HOP := ["attack", "limp", "call", "kneel", "sit", "run", "hurt", "death", "leap", "ridden", "sits_up", "fetching", "root", "petted"]


## The picture of species `spec` (a record of AiRules.SPECIES); after a hot reload read
## from its file (Content.live).
static func picture(spec: Dictionary) -> Texture2D:
	var at := Content.real(picture_path(spec))
	if Content.live or not at.begins_with("res://"):
		var img := Content.picture(picture_path(spec))
		if img != null:
			return ImageTexture.create_from_image(img)
	return load(at) if at.begins_with("res://") and ResourceLoader.exists(at) else null


## What stands in for the picture of species `spec` where there is none (a server's or a mod's record names it all the
## same): magenta, as a missing texture.
static func missing(spec: Dictionary) -> Texture2D:
	var img := Image.create_empty(maxi(1, int(spec.frames)) * 16, rows_of(spec) * 16, false, Image.FORMAT_RGBA8)
	img.fill(Color.MAGENTA)
	return ImageTexture.create_from_image(img)


## The picture of species `spec` in the air (its `aloft`), null for none.
static func aloft(spec: Dictionary) -> Texture2D:
	return _beside(spec, spec.aloft)


## The picture of what one of species `spec` that is ridden wears (its `tack`), laid over it frame by frame: a row for each of
## its views under the saddle, then those with the bags on it; null for none.
static func tack(spec: Dictionary) -> Texture2D:
	return _beside(spec, spec.tack) if str(spec.get("tack", "")) != "" else null


static func _beside(spec: Dictionary, sprite: String) -> Texture2D:
	var path := Content.asset(spec, "sprites/creatures/%s.png" % sprite)
	var at := Content.real(path)
	if Content.live or not at.begins_with("res://"):
		var img := Content.picture(path)
		if img != null:
			return ImageTexture.create_from_image(img)
	return load(at) if at.begins_with("res://") and ResourceLoader.exists(at) else null


static func picture_path(spec: Dictionary) -> String:
	return Content.asset(spec, "sprites/creatures/%s.png" % spec.sprite)


## How many frames of species `spec`'s picture are its walk (or wing beat).
static func walk_frames(spec: Dictionary) -> int:
	var walk: int = spec.get("walk", -1)
	var most: int = spec.frames - 1 - spec.get("leap", 0) - spec.get("ridden", 0)
	return most if walk < 0 else mini(walk, most)


## The first frame of species `spec`'s hop on the ground (its `hop` frames stand before those of its blow, cry, rest, run,
## hurt and death), 0 when it has none.
static func hop_first(spec: Dictionary) -> int:
	var hop: int = spec.get("hop", 0)
	if hop <= 0:
		return 0
	var after := 0
	for what: String in AFTER_HOP:
		after += int(spec.get(what, 0))
	return maxi(0, int(spec.get("frames", 1)) - after - hop)


## How many rows species `spec`'s picture has: one for each of its `views`, over again for each of its `breeds`, and all
## those once for each look of its wool (`wool_looks`).
static func rows_of(spec: Dictionary) -> int:
	return maxi(1, int(spec.get("views", 1))) * maxi(1, spec.get("breeds", []).size()) * int(spec.get("wool_looks", 1))


## Species `spec` as the book and its card show it: the first frame of view `view` (0 its side, 1 its front) of its breed
## (or tint) `tint`, its wool in look `wool` (AiRules.wool_look), cut to what is drawn and lighter by its `shade`; null
## without a picture.
static func portrait(spec: Dictionary, tint := 0, wool := 0, view := 0) -> Image:
	var tex: Texture2D = picture(spec) if str(spec.get("sprite", "")) != "" else null
	var img := Pictures.image_of(tex) if tex != null else null
	if img == null:
		return null
	if img.is_compressed():
		img.decompress()
	var rows := rows_of(spec)
	var size := Vector2i(img.get_width() / maxi(1, int(spec.get("frames", 1))), img.get_height() / rows)
	var views := maxi(1, int(spec.get("views", 1)))
	var breeds := maxi(1, spec.get("breeds", []).size())
	var row := (wool * breeds + tint % breeds) * views + mini(view, views - 1)
	var frame := img.get_region(Rect2i(Vector2i(0, mini(row, rows - 1) * size.y), size))
	var used := frame.get_used_rect()
	if used.has_area():
		frame = frame.get_region(used)
	var shade: float = spec.get("shade", 1.0)
	if shade < 1.0:
		_lighten(frame, 1.0 / shade)
	return frame


## The colours of `img` as the sun of the game shows them, up to `by` times lighter; the dark lines stay as they are.
static func _lighten(img: Image, by: float) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.0:
				var k := lerpf(1.0, by, minf(1.0, c.v * 1.7))
				img.set_pixel(x, y, Color(minf(1.0, c.r * k), minf(1.0, c.g * k), minf(1.0, c.b * k), c.a))
