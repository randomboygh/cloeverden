extends RefCounted
## One texture for the interface's small pictures: the frames of panels, buttons and slots
## (UiStyle's nine-patches) and the drawn icons. The renderer draws a run of pictures from
## one texture in one call and starts a new call at every change of texture, so a
## screen of buttons whose frames and icons all come from here costs a few calls instead
## of two a button (thread «Удешевить отрисовку интерфейса», 2026-12-02).
##
## `add(img)` copies an image in (rows of pictures, a clear pixel between them) and gives
## back an AtlasTexture of its place. The page grows downwards as it fills, keeping what
## is in it where it was; the changed image goes to the graphics card once a frame, just
## before drawing, not on each picture added. A picture that does not fit gets a texture
## of its own. A picture added again by its `key` (the mods' pictures read anew after a
## reload or a change of server, ItemIcons.forget) takes its old place when it is the same
## size, so the page does not grow by a set of icons each time (audit UI-104). Frames are drawn from here by PatchBox (a nine-patch as nine rects, which
## the renderer batches with the icons' rects; its own nine-patches it does not).

const WIDTH := 512
const FIRST_HEIGHT := 128
const MOST_HEIGHT := 4096
## The clear pixels round each picture, so a stretched edge never reads its neighbour.
const GAP := 1

static var _image: Image
static var _texture: ImageTexture
static var _x := GAP
static var _y := GAP
static var _row := 0
## The pictures added with a key: key -> their AtlasTexture.
static var _keyed := {}
static var _dirty := false
## The page's sends to the graphics card so far and the last one's time (µs): a page sent while the GPU still draws
## from it can hold the frame until the GPU is done (PerfPanel marks each send, «ui atlas», 2026-12-13).
static var sends := 0
static var send_us := 0


## The page's texture (made on first use).
static func texture() -> ImageTexture:
	_start()
	return _texture


## `img` copied into the page; its texture, a region of the page. A picture too big for
## the page, or one coming when the page is full, gets a texture of its own. One with a
## `key` added before at the same size is drawn over its old place, the same texture.
static func add(img: Image, key := "") -> Texture2D:
	_start()
	if img.get_format() != Image.FORMAT_RGBA8:
		img = img.duplicate()
		img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var old: AtlasTexture = _keyed.get(key) if key != "" else null
	if old != null and Vector2i(old.region.size) == img.get_size():
		var at := Vector2i(old.region.position)
		_image.fill_rect(Rect2i(at, img.get_size()), Color(0, 0, 0, 0))
		_image.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), at)
		_dirty = true
		return old
	if w + GAP * 2 > WIDTH:
		return ImageTexture.create_from_image(img)
	if _x + w + GAP > WIDTH:
		_x = GAP
		_y += _row + GAP
		_row = 0
	while _y + h + GAP > _image.get_height():
		if _image.get_height() * 2 > MOST_HEIGHT:
			return ImageTexture.create_from_image(img)
		var taller := Image.create_empty(WIDTH, _image.get_height() * 2, false, Image.FORMAT_RGBA8)
		taller.blit_rect(_image, Rect2i(Vector2i.ZERO, _image.get_size()), Vector2i.ZERO)
		_image = taller
	_image.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(_x, _y))
	var at := AtlasTexture.new()
	at.atlas = _texture
	at.region = Rect2(_x, _y, w, h)
	# Drawn as a region that never samples past its own pixels.
	at.filter_clip = true
	_x += w + GAP
	_row = maxi(_row, h)
	_dirty = true
	if key != "":
		_keyed[key] = at
	return at


## A white pixel of the page: a plain rect drawn from it (tinted) joins the pictures
## call, where draw_rect without a texture would start a call of its own.
static func white() -> Texture2D:
	if _white == null:
		var img := Image.create_empty(3, 3, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_white = add(img)
		if _white is AtlasTexture:
			# Its middle pixel, which no stretching reads past.
			var mid := AtlasTexture.new()
			mid.atlas = _texture
			mid.region = Rect2((_white as AtlasTexture).region.position + Vector2.ONE, Vector2.ONE)
			mid.filter_clip = true
			_white = mid
	return _white


static var _white: Texture2D


## The pixels of `t`, a picture of the page, from the page's own copy (no read off the GPU); null for one not on it.
static func image_of(t: Texture2D) -> Image:
	if not holds(t):
		return null
	return _image.get_region(Rect2i((t as AtlasTexture).region))


## Whether `t` is drawn from the page (an AtlasTexture of it).
static func holds(t: Texture2D) -> bool:
	return t is AtlasTexture and _texture != null and (t as AtlasTexture).atlas == _texture


static func _start() -> void:
	if _image != null:
		return
	_image = Image.create_empty(WIDTH, FIRST_HEIGHT, false, Image.FORMAT_RGBA8)
	_texture = ImageTexture.create_from_image(_image)
	RenderingServer.frame_pre_draw.connect(_send)


## Sends the page to the graphics card when pictures came in since the last frame. A
## grown page is set anew (the texture keeps its RID, so what was drawn from it stays).
static func _send() -> void:
	if not _dirty:
		return
	_dirty = false
	var t := Time.get_ticks_usec()
	if _image.get_size() == Vector2i(_texture.get_size()):
		_texture.update(_image)
	else:
		_texture.set_image(_image)
	sends += 1
	send_us = Time.get_ticks_usec() - t
