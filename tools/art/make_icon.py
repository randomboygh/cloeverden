"""Makes the game's icons out of the clover of the logo (tools/art/logo, which has the
drawing and its settings). Needs what tools/art/logo/README.md names; run from the project folder:

    python3 tools/art/make_icon.py

writes icon.png (the project's icon: the browser tab's icon, which the engine also sets
when it starts, and the apps'), assets/web/apple-touch-icon.png (a phone's home screen)
and assets/web/og.png (the picture a messenger shows under a link; the page's og: tags
are in export_presets.cfg, html/head_include). CI copies assets/web/ next to index.html.
The apps' icons go to assets/app/: icon.ico (the Windows program's, application/icon of
the Windows preset), android_192.png (an Android launcher's plain icon) and
android_front.png, android_back.png (the two layers of its adaptive icon, which the phone
cuts round or square), android_mono.png (its one-colour layer for themed icons), named by
the Android preset's launcher_icons/*.

    python3 tools/art/make_icon.py --avatar <file.png>

writes only the picture for the game's account in a social network.
"""

import os
import sys

from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/
import hand_art  # noqa: E402  (the pictures made by hand are left as they are)

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "logo"))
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
# What is under the logo on the link's card, 1200 x 630: the shot `link-card` of tools/shot.gd taken at that
# size; and a screen pixel of the line's letters, as large as the game's own there.
CARD_GROUND = "tools/art/logo/card_ground.png"
CARD_PX = 4
TAGLINE = "A survival sandbox"
# The picture of the game's account in a social network, which shows its middle circle, and the square of
# the card's ground behind the clover: its left, top and side.
AVATAR = 1080
AVATAR_FROM = (640, 250, 360)
EDGE = (0x1A, 0x10, 0x14)
# The dark blue behind the clover.
NIGHT = (0x1A, 0x26, 0x44)


def on_night(icon: Image.Image, size: int, scale: int, back: bool = True) -> Image.Image:
	"""The icon `scale` times as large in the middle of a square of `size`, on the night's
	darkest blue or on nothing."""
	img = Image.new("RGBA", (size, size), NIGHT + (255,) if back else (0, 0, 0, 0))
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
	hand_art.save(Image.new("RGBA", (LAYER, LAYER), NIGHT + (255,)), os.path.join(APP, "android_back.png"))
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


def avatar(icon: Image.Image) -> Image.Image:
	"""The clover over the night meadow of the link's card, large enough to read in a circle of a phone's list."""
	x, y, side = AVATAR_FROM
	c = Image.open(CARD_GROUND).convert("RGBA").crop((x, y, x + side, y + side)).resize((AVATAR, AVATAR), Image.NEAREST)
	c.alpha_composite(on_night(icon, AVATAR, 24, back=False))
	return c


def card() -> Image.Image:
	"""The picture a messenger shows under a link: a still of the game, the logo and a line under it."""
	c = Image.open(CARD_GROUND).convert("RGBA")
	logo = make_logo.picture_for(c.width)
	top = 24
	c.alpha_composite(logo, ((c.width - logo.width) // 2, top))
	font = ImageFont.truetype(FONT, 8)
	line = Image.new("RGBA", (int(font.getlength(TAGLINE)) + 8, 16), (0, 0, 0, 0))
	d = ImageDraw.Draw(line)
	d.fontmode = "1"
	d.text((4, 4), TAGLINE, font=font, fill=(0xFF, 0xF3, 0xD6), stroke_width=1, stroke_fill=EDGE)
	line = line.crop(line.getbbox())
	line = line.resize((line.width * CARD_PX, line.height * CARD_PX), Image.NEAREST)
	c.alpha_composite(line, ((c.width - line.width) // 2, top + logo.height + 12))
	return c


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
