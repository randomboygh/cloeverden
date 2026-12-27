"""Makes the game's icons out of the clover of the logo (tools/art/logo, which has the
drawing and its settings). Needs what tools/art/logo/README.md names; run from the project folder:

    python3 tools/make_icon.py

writes icon.png (the project's icon: the browser tab's icon, which the engine also sets
when it starts, and the apps'), assets/web/apple-touch-icon.png (a phone's home screen)
and assets/web/og.png (the picture a messenger shows under a link; the page's og: tags
are in export_presets.cfg, html/head_include). CI copies assets/web/ next to index.html.
The apps' icons go to assets/app/: icon.ico (the Windows program's, application/icon of
the Windows preset), android_192.png (an Android launcher's plain icon) and
android_front.png, android_back.png (the two layers of its adaptive icon, which the phone
cuts round or square), android_mono.png (its one-colour layer for themed icons), named by
the Android preset's launcher_icons/*.

    python3 tools/make_icon.py --avatar <file.png>

writes only the picture for the game's account in a social network.
"""

import math
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFont
import hand_art  # noqa: E402  (the pictures made by hand are left as they are)

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "art", "logo"))
import make_logo  # noqa: E402

FONT = "assets/fonts/PressStart2P.ttf"
# Files the web export does not make itself, put next to index.html by CI.
WEB = "assets/web"
TOUCH = 180
APP = "assets/app"
# An Android launcher icon, and the layers of an adaptive one: the phone shows the middle
# 66 % of them, so the clover keeps inside a circle of 288 px.
LAUNCHER = 192
LAYER = 432
CARD_W, CARD_H = 1200, 630
CARD_PX = 3
TAGLINE = ["A survival sandbox"]
# The picture of the game's account in a social network, which shows its middle circle, and a pixel of its sky.
AVATAR = 1080
AVATAR_PX = 12
EDGE = (0x1A, 0x10, 0x14)
WOOD = [(0xC8, 0x8A, 0x52), (0x9A, 0x5E, 0x34), (0x6E, 0x3E, 0x24), (0x4A, 0x28, 0x18)]
PINE = [(0x5C, 0xB0, 0x5A), (0x2E, 0x84, 0x4A), (0x1C, 0x5A, 0x3C), (0x12, 0x3C, 0x2E)]
NIGHT = [(0x3C, 0x5C, 0x8E), (0x2C, 0x44, 0x72), (0x22, 0x34, 0x5A), (0x1A, 0x26, 0x44)]
MOON = [(0xFF, 0xFA, 0xE0), (0xF2, 0xE2, 0xA8)]


class Canvas:
	def __init__(self, w: int, h: int) -> None:
		self.w, self.h = w, h
		self.px = [[None] * w for _ in range(h)]

	def put(self, x: int, y: int, c) -> None:
		if 0 <= x < self.w and 0 <= y < self.h:
			self.px[y][x] = c

	def get(self, x: int, y: int):
		if 0 <= x < self.w and 0 <= y < self.h:
			return self.px[y][x]
		return None

	def fill(self, inside, shade) -> None:
		"""Paints every pixel whose centre `inside(x, y)` holds with `shade(x, y)`."""
		for y in range(self.h):
			for x in range(self.w):
				if inside(x + 0.5, y + 0.5):
					self.put(x, y, shade(x + 0.5, y + 0.5))

	def outline(self, colour=EDGE) -> None:
		"""A dark pixel round the shape on its four sides, as the world's cells have."""
		add = []
		for y in range(self.h):
			for x in range(self.w):
				if self.px[y][x] is None and any(
					self.get(x + dx, y + dy) not in (None, colour)
					for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
				):
					add.append((x, y))
		for x, y in add:
			self.px[y][x] = colour

	def image(self) -> Image.Image:
		img = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
		for y in range(self.h):
			for x in range(self.w):
				c = self.px[y][x]
				if c is not None:
					img.putpixel((x, y), c + (255,) if len(c) == 3 else c)
		return img


def tone(tones: list, light: float, steps: list):
	"""The tone for `light` (1 lit .. -1 shaded): steps are where one tone turns into
	the next, from the lit end."""
	for i, s in enumerate(steps):
		if light > s:
			return tones[i]
	return tones[len(steps)]


def spruce(c: Canvas, cx, top, h, w) -> None:
	"""A spruce: three tiers of needles, lit from the left, on a short trunk."""
	c.fill(lambda x, y: abs(x - cx) <= 1.2 and top + h * 0.8 <= y <= top + h + 2.5,
		lambda x, y: WOOD[1] if x < cx else WOOD[2])
	for i in range(3):
		t0 = top + i * h * 0.26
		th = h * 0.42
		half = w * (0.5 + 0.25 * i)

		def inside(x, y, t0=t0, th=th, half=half):
			t = (y - t0) / th
			return 0 <= t <= 1 and abs(x - cx) <= half * t + 0.5

		def shade(x, y, t0=t0, th=th, half=half):
			t = (y - t0) / th
			u = (x - cx) / max(0.8, half * t + 0.5)
			light = -u * 0.9 - (t - 0.5) * 0.8
			return tone(PINE, light, [0.55, -0.05, -0.55])

		c.fill(inside, shade)


def on_night(icon: Image.Image, size: int, scale: int, back: bool = True) -> Image.Image:
	"""The icon `scale` times as large in the middle of a square of `size`, on the night's
	darkest blue or on nothing."""
	img = Image.new("RGBA", (size, size), NIGHT[3] + (255,) if back else (0, 0, 0, 0))
	big = icon.resize((icon.width * scale, icon.height * scale), Image.NEAREST)
	img.alpha_composite(big, ((size - big.width) // 2, (size - big.height) // 2))
	return img


def app_icons(icon: Image.Image) -> None:
	"""The Windows program's icon at the sizes Windows asks for, the small ones drawn on
	their own pixels, and Android's."""
	os.makedirs(APP, exist_ok=True)
	sizes = [16, 24, 32, 48, 64, 128, 256]
	frames = [make_logo.icon_picture(s) for s in sizes]
	hand_art.save(frames[-1], os.path.join(APP, "icon.ico"), sizes=[(s, s) for s in sizes], append_images=frames[:-1])
	hand_art.save(on_night(icon, LAUNCHER, 5), os.path.join(APP, "android_192.png"))
	hand_art.save(on_night(icon, LAYER, 8, back=False), os.path.join(APP, "android_front.png"))
	hand_art.save(Image.new("RGBA", (LAYER, LAYER), NIGHT[3] + (255,)), os.path.join(APP, "android_back.png"))
	hand_art.save(on_night(monochrome(icon), LAYER, 8, back=False), os.path.join(APP, "android_mono.png"))


def monochrome(icon: Image.Image) -> Image.Image:
	"""The clover in one colour for a phone's themed icons: its leaves and stem, parted by
	what is dark in the icon."""
	out = Image.new("RGBA", icon.size, (0, 0, 0, 0))
	px = icon.load()
	for y in range(icon.height):
		for x in range(icon.width):
			r, g, b, a = px[x, y]
			if a > 0 and r * 0.3 + g * 0.59 + b * 0.11 > 40:
				out.putpixel((x, y), (255, 255, 255, 255))
	return out


def sky(w: int, h: int, stars: int, rng: random.Random) -> Image.Image:
	"""The night sky in bands with stars over its upper part."""
	c = Image.new("RGBA", (w, h), NIGHT[3] + (255,))
	d = ImageDraw.Draw(c)
	bands = [NIGHT[3], NIGHT[2], NIGHT[1], NIGHT[0], (0x4F, 0x6C, 0x96)]
	for i, col in enumerate(bands):
		d.rectangle((0, i * h // 7, w, h), fill=col)
	for i in range(stars):
		x, y = rng.randrange(w), rng.randrange(h * 3 // 5)
		c.putpixel((x, y), MOON[i % 2] + (255,))
	return c


def avatar(icon: Image.Image) -> Image.Image:
	"""The clover over the night sky, large enough to read in a circle of a phone's list."""
	side = AVATAR // AVATAR_PX
	c = sky(side, side, 34, random.Random(4)).resize((AVATAR, AVATAR), Image.NEAREST)
	c.alpha_composite(on_night(icon, AVATAR, AVATAR_PX * 2, back=False))
	return c


def card() -> Image.Image:
	"""The picture a messenger shows under a link: a night sky in bands as the loading
	page's, stars, spruces along the bottom, the logo and a line under it.
	Drawn CARD_PX times smaller and scaled up, so all its pixels are as coarse."""
	w, h = CARD_W // CARD_PX, CARD_H // CARD_PX
	rng = random.Random(7)
	c = sky(w, h, 80, rng)
	d = ImageDraw.Draw(c)
	# A row of spruces on a dark hill along the bottom, the near ones taller.
	trees = Canvas(w, 56)
	x = -4
	while x < w + 8:
		height = rng.randint(18, 34)
		spruce(trees, x, 52 - height, height, height * 0.24)
		x += rng.randint(8, 14)
	trees.fill(lambda x, y: y > 51 - 1.5 * math.sin(x / 23.0), lambda x, y: PINE[3])
	trees.outline()
	c.alpha_composite(trees.image(), (0, h - 56))
	logo = make_logo.picture()
	if logo.width > w:
		raise SystemExit("the logo is wider than the card: a smaller CARD_PX")
	top = 42
	c.alpha_composite(logo, ((w - logo.width) // 2, top))
	font = ImageFont.truetype(FONT, 16)
	d.fontmode = "1"
	for i, line in enumerate(TAGLINE):
		x = (w - int(d.textlength(line, font=font))) // 2
		d.text((x, top + logo.height + 12 + 22 * i), line, font=font, fill=(0xF3, 0xE7, 0xCC), stroke_width=2, stroke_fill=EDGE)
	return c.resize((w * CARD_PX, h * CARD_PX), Image.NEAREST)


def main() -> None:
	icon = make_logo.icon_picture(32)
	if len(sys.argv) > 2 and sys.argv[1] == "--avatar":
		avatar(icon).convert("RGB").save(sys.argv[2])
		return
	icon.save("icon.png")
	hand_art.save(on_night(icon, TOUCH, 5), os.path.join(WEB, "apple-touch-icon.png"))
	hand_art.save(card().convert("RGB"), os.path.join(WEB, "og.png"))
	app_icons(icon)


if __name__ == "__main__":
	main()
