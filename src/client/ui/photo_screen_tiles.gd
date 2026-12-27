extends RefCounted
## The small pictures of the photo mode's screen effects (PhotoMode's strips of Crt's looks, palettes and
## pixel sizes): the middle of the world's picture at the moment the strips open, read once and made
## over on the CPU in the manner of each effect (grade.gdshader's crt_* and retro*), SIZE pixels
## square. Close enough to tell them apart; the real effect shows on the world as it is picked.

const SIZE := 40
## The CGA palette's four colours (Crt.RETRO_CGA).
const CGA := [Color(0, 0, 0), Color(0.33, 1.0, 1.0), Color(1.0, 0.33, 1.0), Color(1, 1, 1)]
## The LCD look's paper and ink (lcd.gdshader).
const LCD_PAPER := Color(0.729, 0.765, 0.627)
const LCD_INK := Color(0.11, 0.129, 0.078)
## The lilac palette, the darkest first (lilac.gdshaderinc).
const LILAC := [Color(0.016, 0.016, 0.047), Color(0.29, 0.141, 0.863), Color(0.494, 0.424, 0.949), Color(0.659, 0.557, 0.98),
	Color(0.82, 0.686, 0.996), Color(0.988, 0.89, 0.784)]
## Ordered dithering's thresholds, 4×4.
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]


## The middle of `world` (the world's picture), square, SIZE pixels.
static func base(world: Image) -> Image:
	var side := mini(world.get_width(), world.get_height()) / 2
	var img := world.get_region(Rect2i((world.get_width() - side) / 2, (world.get_height() - side) / 2, side, side))
	img.convert(Image.FORMAT_RGBA8)
	img.resize(SIZE, SIZE, Image.INTERPOLATE_NEAREST)
	return img


## Look `i` of Crt.LOOKS (0 none, 1 a soft tube, 2 an old tube, 3 a tape, 4 and 5 the LCD, plain
## and inverted, 6 the ink drawing) over `src`.
static func look(src: Image, i: int) -> Texture2D:
	var img := src.duplicate()
	if i == 0:
		return ImageTexture.create_from_image(img)
	if i >= 4:
		return _lcd(src, i == 5, LILAC[5] if i == 6 else LCD_PAPER, LILAC[1] if i == 6 else LCD_INK)
	var scan: float = [0.0, 0.15, 0.4, 0.12][i]
	var vignette: float = [0.0, 0.2, 0.5, 0.35][i]
	var shift: int = [0, 0, 1, 1][i]
	for y in SIZE:
		for x in SIZE:
			var c := src.get_pixel(x, y)
			if shift > 0:
				c.r = src.get_pixel(clampi(x + shift, 0, SIZE - 1), y).r
				c.b = src.get_pixel(clampi(x - shift, 0, SIZE - 1), y).b
			if i == 3:
				# The tape: rows torn sideways in a band near the bottom, colour smeared, noise.
				if y > SIZE - 9 and y < SIZE - 4:
					c = src.get_pixel(clampi(x - 2 - (y % 2) * 2, 0, SIZE - 1), y).lerp(Color(1, 1, 1), 0.25)
				c = c.lerp(Color(c.v, c.v, c.v), 0.2)
				c = c.lerp(Color(1, 1, 1) if (x * 13 + y * 7) % 11 == 0 else c, 0.15)
			# Bright pixels glow.
			if c.v > 0.7:
				c = c.lightened(0.15)
			if y % 2 == 1:
				c = c.darkened(scan)
			var d := Vector2(x + 0.5 - SIZE * 0.5, y + 0.5 - SIZE * 0.5).length() / (SIZE * 0.7)
			c = c.darkened(vignette * smoothstep(0.5, 1.0, d))
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


## The LCD look over `src`: two colours, `paper` and `dark`, lines where the picture steps and dots in its darks.
static func _lcd(src: Image, inverted: bool, paper: Color, dark: Color) -> Texture2D:
	var img := src.duplicate()
	for y in SIZE:
		for x in SIZE:
			var l := src.get_pixel(x, y).get_luminance()
			var step := maxf(absf(src.get_pixel(mini(x + 1, SIZE - 1), y).get_luminance() - l),
				absf(src.get_pixel(x, mini(y + 1, SIZE - 1)).get_luminance() - l))
			var ink := step > 0.12 or (l < 0.3 and (x + y) % 2 == 0)
			img.set_pixel(x, y, dark if ink != inverted else paper)
	return ImageTexture.create_from_image(img)


## Palette `p` of Crt.PALETTES (0 none, 1 NES, 2 one bit, 3 CGA, 4 lilac) over `src`.
static func palette(src: Image, p: int) -> Texture2D:
	var img := src.duplicate()
	if p == 0:
		return ImageTexture.create_from_image(img)
	for y in SIZE:
		for x in SIZE:
			var c := src.get_pixel(x, y)
			var t: float = (BAYER[(y % 4) * 4 + x % 4] + 0.5) / 16.0 - 0.5
			match p:
				1:
					# The NES's few colours: each channel in four steps, a little more colour.
					c = c.lerp(Color(c.v, c.v, c.v), -0.2)
					c = Color(_step(c.r + t * 0.25, 3), _step(c.g + t * 0.25, 3), _step(c.b + t * 0.25, 3))
				2:
					var l := c.r * 0.3 + c.g * 0.59 + c.b * 0.11
					c = Color(1, 1, 1) if l + t * 0.8 > 0.5 else Color(0, 0, 0)
				3:
					var best := 0
					for k in CGA.size():
						if _far(c, CGA[k], t) < _far(c, CGA[best], t):
							best = k
					c = CGA[best]
				4:
					c = LILAC[clampi(roundi(pow(c.get_luminance(), 0.55) * 5.8 + t), 0, 5)]
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


## The pixel's size `px` (Crt.PIXELS: 1, 2, 4 pixels of the picture to one) over `src`.
static func pixels(src: Image, px: int) -> Texture2D:
	var img := src.duplicate()
	for y in SIZE:
		for x in SIZE:
			img.set_pixel(x, y, src.get_pixel(x - x % px, y - y % px))
	return ImageTexture.create_from_image(img)


static func _step(v: float, n: int) -> float:
	return clampf(roundf(v * n) / n, 0.0, 1.0)


static func _far(a: Color, b: Color, t: float) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length() + t * 0.3 * (b.v - 0.5)
