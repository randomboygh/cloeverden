#!/usr/bin/env python3
"""Draws assets/ui/sack_mark.png, the marks of one's own sack at the screen's edge (src/client/ui/map/sack_marks.gd): an
amber plate drawn out to a tip, in TURNS turns of the tip, ROW a row, the sack upright on each in an outline of its own
dark tone; the plate in a dark outline, its rim and its field lighter towards the upper left.

    python3 tools/art/things/sack_mark.py
"""

import math
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
TURNS = 64
ROW = 8
SIDE = 45
MID = SIDE // 2
# The plate's radius, and how far its tip stands from its middle.
R = 11.0
TIP = 18.5
LINE = (15, 10, 6, 255)
RIM = ((255, 217, 138, 255), (185, 138, 44, 255))
FIELD = ((233, 180, 76, 255), (217, 162, 60, 255))
SACK_LINE = (74, 42, 20, 255)
AROUND = ((1, 0), (-1, 0), (0, 1), (0, -1))


def inside(x, y, dx, dy):
    """Whether pixel (x, y) off the middle is of the plate whose tip points along (dx, dy)."""
    if math.hypot(x, y) <= R + 0.35:
        return True
    along = x * dx + y * dy
    if along < R * R / TIP or along > TIP:
        return False
    return abs(y * dx - x * dy) <= (TIP - along) * math.tan(math.asin(R / TIP)) + 0.35


def outlined(pic):
    """`pic` in an outline of SACK_LINE, a pixel wider on every side."""
    w, h = pic.size
    out = Image.new("RGBA", (w + 2, h + 2))
    solid = {(x, y) for x in range(w) for y in range(h) if pic.getpixel((x, y))[3] > 127}
    for x, y in solid:
        for ax, ay in AROUND:
            out.putpixel((x + 1 + ax, y + 1 + ay), SACK_LINE)
    for x, y in solid:
        out.putpixel((x + 1, y + 1), pic.getpixel((x, y)))
    return out


def mark(turn, sack):
    angle = math.tau * turn / TURNS
    dx, dy = math.sin(angle), -math.cos(angle)
    left = {(x, y) for x in range(-MID, MID + 1) for y in range(-MID, MID + 1) if inside(x, y, dx, dy)}
    img = Image.new("RGBA", (SIDE, SIDE))
    for tones in ((LINE, LINE), RIM):
        ring = {(x, y) for x, y in left if any((x + ax, y + ay) not in left for ax, ay in AROUND)}
        for x, y in ring:
            img.putpixel((x + MID, y + MID), tones[0] if x + y < 3 else tones[1])
        left -= ring
    for x, y in left:
        img.putpixel((x + MID, y + MID), FIELD[0] if x + y < 2 else FIELD[1])
    img.alpha_composite(sack, (MID - sack.width // 2, MID - sack.height // 2))
    return img


def main():
    sack = outlined(Image.open(os.path.join(ROOT, "assets/ui/sack.png")).convert("RGBA"))
    sheet = Image.new("RGBA", (ROW * SIDE, TURNS // ROW * SIDE))
    for turn in range(TURNS):
        sheet.paste(mark(turn, sack), (turn % ROW * SIDE, turn // ROW * SIDE))
    path = os.path.join(ROOT, "assets/ui/sack_mark.png")
    sheet.save(path)
    print("%s: %d turns, %d bytes" % (path, TURNS, os.path.getsize(path)))


if __name__ == "__main__":
    main()
