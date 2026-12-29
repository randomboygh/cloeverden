## Draws the picture of the cave spider's web: the same orb as hangs on the bushes after the dew (src/client/view/effects/dew.gd
## `_pictures`), on threads run down to the floor. Pale, see-through by its alpha: a thread, a ring's thread, a drop.
##   python3 tools/art/things/web_sprite.py [sheet.png]
## One look for all four views and four stages (Props._add_sprite takes a sheet of them).
import math
import os
import random
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
W, H = 40, 24
SPOKE, RING, DROP = 97, 150, 255
# A dim blue-white: a lamp beside it shines the threads up, not out.
SILK, DEW = (150, 166, 186), (226, 236, 245)
MIDDLE = (20, 11)
RIM = 10.0


def thread(im, a, b, alpha):
    steps = max(1, math.ceil(max(abs(b[0] - a[0]), abs(b[1] - a[1]))))
    for i in range(steps + 1):
        x = round(a[0] + (b[0] - a[0]) * i / steps)
        y = round(a[1] + (b[1] - a[1]) * i / steps)
        if 0 <= x < W and 0 <= y < H and im.getpixel((x, y))[3] < alpha:
            im.putpixel((x, y), (*SILK, alpha))


def web():
    rng = random.Random(13)
    im = Image.new('RGBA', (W, H), (*SILK, 0))
    cx, cy = MIDDLE
    ends = [(round(math.cos(math.tau * i / 8) * RIM), round(math.sin(math.tau * i / 8) * RIM)) for i in range(8)]
    for x, y in ends:
        thread(im, MIDDLE, (cx + x, cy + y), SPOKE)
    for i in (0, 1, 3, 4, 5, 7):
        x, y = ends[i]
        thread(im, (cx + x, cy + y), (cx + math.copysign(18, x), cy + min(11, round(y * 0.4 + 8))), SPOKE)
    for r in (10, 7, 4):
        at = [(cx + round(x / RIM * r), cy + round(y / RIM * r)) for x, y in ends]
        for i in range(8):
            if rng.random() > 0.07:
                thread(im, at[i], at[(i + 1) % 8], RING)
                if rng.random() < 0.75:
                    im.putpixel(at[i], (*DEW, DROP))
    return im


sheet = Image.new('RGBA', (W * 4, H * 4), (*SILK, 0))
for row in range(4):
    for col in range(4):
        sheet.paste(web(), (col * W, row * H))
sys.path.insert(0, os.path.join(HERE, '..', '..'))
import hand_art  # noqa: E402  (the pictures made by hand are left as they are)
out = os.path.join(HERE, '../../../content/animals/cave_spider/sprites/things/spider_web.png')
hand_art.save(sheet, sys.argv[1] if len(sys.argv) > 1 else out)
