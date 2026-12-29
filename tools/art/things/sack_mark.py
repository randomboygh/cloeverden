#!/usr/bin/env python3
"""Draws the plates of the marks on the screen (src/client/ui/map/way_marks.gd). assets/ui/sack_mark.png, one's own sack: an
amber plate drawn out to a tip, in TURNS turns of the tip, ROW a row, the sack upright on each in an outline of its own
dark tone; the plate in a dark outline, its rim and its field lighter towards the upper left. assets/ui/point_mark.png, a point of the map: a smaller plate, bare and in greys, which the
game draws in the point's own colour with its picture on it (point_way.gd).

    python3 tools/art/things/sack_mark.py
"""

import math
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
TURNS = 64
ROW = 8
# The plate's radius, and how far its tip stands from its middle.
R = 11.0
TIP = 18.5
LINE = (15, 10, 6, 255)
RIM = ((255, 217, 138, 255), (185, 138, 44, 255))
FIELD = ((233, 180, 76, 255), (217, 162, 60, 255))
SACK_LINE = (74, 42, 20, 255)
AROUND = ((1, 0), (-1, 0), (0, 1), (0, -1))


# The bare plate of a point: smaller, in greys.
POINT_R = 9.0
POINT_TIP = 15.0
POINT_RIM = ((255, 255, 255, 255), (150, 150, 150, 255))
POINT_FIELD = ((238, 238, 238, 255), (218, 218, 218, 255))


def inside(x, y, dx, dy, r, tip):
    """Whether pixel (x, y) off the middle is of the plate whose tip points along (dx, dy)."""
    if math.hypot(x, y) <= r + 0.35:
        return True
    along = x * dx + y * dy
    if along < r * r / tip or along > tip:
        return False
    return abs(y * dx - x * dy) <= (tip - along) * math.tan(math.asin(r / tip)) + 0.35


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


def mark(turn, mid, r, tip, rim, field, face=None):
    angle = math.tau * turn / TURNS
    dx, dy = math.sin(angle), -math.cos(angle)
    left = {(x, y) for x in range(-mid, mid + 1) for y in range(-mid, mid + 1) if inside(x, y, dx, dy, r, tip)}
    img = Image.new("RGBA", (2 * mid + 1, 2 * mid + 1))
    for tones in ((LINE, LINE), rim):
        ring = {(x, y) for x, y in left if any((x + ax, y + ay) not in left for ax, ay in AROUND)}
        for x, y in ring:
            img.putpixel((x + mid, y + mid), tones[0] if x + y < 3 else tones[1])
        left -= ring
    for x, y in left:
        img.putpixel((x + mid, y + mid), field[0] if x + y < 2 else field[1])
    if face is not None:
        img.alpha_composite(face, (mid - face.width // 2, mid - face.height // 2))
    return img


def sheet(name, mid, *look):
    side = 2 * mid + 1
    out = Image.new("RGBA", (ROW * side, TURNS // ROW * side))
    for turn in range(TURNS):
        out.paste(mark(turn, mid, *look), (turn % ROW * side, turn // ROW * side))
    path = os.path.join(ROOT, "assets/ui", name)
    out.save(path)
    print("%s: %d turns, %d bytes" % (path, TURNS, os.path.getsize(path)))


def main():
    sack = outlined(Image.open(os.path.join(ROOT, "assets/ui/sack.png")).convert("RGBA"))
    sheet("sack_mark.png", 22, R, TIP, RIM, FIELD, sack)
    sheet("point_mark.png", 18, POINT_R, POINT_TIP, POINT_RIM, POINT_FIELD)


if __name__ == "__main__":
    main()
