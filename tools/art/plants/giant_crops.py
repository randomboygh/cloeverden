#!/usr/bin/env python3
"""Draws the giant crops (ideas 2г item 20): four ripe neighbouring beds of one vegetable now and then grow
together into one huge one (ActionsFarm, plants of kind `giant`). Each is one frame 32x24 px, four cards wide
(across: 4), standing over the middle of its 2x2 beds: a giant turnip (a purple and white bulb half out of the
ground under a crown of big leaves), a giant carrot (a fat orange shoulder out of the ground under a tall feathery
top) and a giant pumpkin (a ribbed orange ball as wide as two beds among vine leaves). Lit from the upper left, in
the colours of the crops' own sprites. Run from the repo:
    python3 tools/art/plants/giant_crops.py
Everything is written again; a picture named in the bundle's `hand` list is left as it is.
"""
import math
import os
import sys

from PIL import Image

TOOLS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, TOOLS)
import hand_art  # noqa: E402

PLANTS = os.path.join(TOOLS, "..", "content", "plants")
W, H = 32, 24

LEAF_DARK = (44, 92, 40, 255)
LEAF = (74, 132, 54, 255)
LEAF_LIT = (118, 170, 76, 255)
STALK = (92, 120, 46, 255)
SOIL = (92, 66, 44, 255)
SOIL_DARK = (66, 46, 32, 255)


def blank():
    return Image.new("RGBA", (W, H), (0, 0, 0, 0))


def put(img, x, y, c):
    if 0 <= x < W and 0 <= y < H:
        img.putpixel((x, y), c)


def ellipse(img, cx, cy, rx, ry, paint, top=-1, bottom=H):
    """Fills the ellipse round cx, cy with the colour paint(dx, dy) gives (dx, dy in -1..1, None leaves it),
    between rows `top` and `bottom`."""
    for y in range(max(0, top), min(H, bottom)):
        for x in range(W):
            dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
            if dx * dx + dy * dy <= 1.0:
                c = paint(dx, dy)
                if c is not None:
                    put(img, x, y, c)


def soil(img, x0, x1, y=H - 1):
    """A low heap of turned earth at the foot, from x0 to x1."""
    for x in range(x0, x1):
        put(img, x, y, SOIL_DARK if (x * 7) % 5 == 0 else SOIL)
    for x in range(x0 + 2, x1 - 2):
        if (x * 3) % 4:
            put(img, x, y - 1, SOIL)


def broad_leaf(img, x, y, length, angle, width=0.42):
    """A broad leaf from its foot x, y, `length` px long, tilted `angle` degrees from upright (minus to the
    left): an ellipse with a midrib, lit on the side toward the light (the upper left), dark on the other."""
    a = math.radians(angle)
    ux, uy = math.sin(a), -math.cos(a)
    for py in range(H):
        for px in range(W):
            vx, vy = px + 0.5 - x, py + 0.5 - y
            along = vx * ux + vy * uy
            side = vx * -uy + vy * ux
            if along < 0 or along > length:
                continue
            t = along / length
            half = length * width * math.sin(math.pi * min(1.0, t * 1.1)) * 0.5 + 0.4
            if abs(side) > half:
                continue
            if abs(side) < 0.6 and t < 0.85:
                c = LEAF_LIT if t > 0.15 else STALK
            elif side * (1 if angle >= 0 else 1) < 0:
                c = LEAF_LIT if abs(side) > half - 1.0 and t > 0.3 else LEAF
            else:
                c = LEAF_DARK if abs(side) > half - 1.2 else LEAF
            put(img, px, py, c)


def turnip():
    img = blank()
    purple, purple_lit, purple_dark = (150, 70, 140, 255), (186, 104, 172, 255), (104, 44, 98, 255)
    white, white_shade = (234, 222, 206, 255), (196, 182, 166, 255)
    # A crown of broad leaves behind the bulb's top.
    for x, length, angle in ((11, 12, -38), (21, 12, 38), (14, 13, -12), (18, 13, 14)):
        broad_leaf(img, x, 10, length, angle)
    cx, cy, rx, ry = 16.0, 15.5, 11.5, 8.5

    def paint(dx, dy):
        # The purple top meets the white in a soft wave.
        edge = 0.05 + 0.12 * math.sin(dx * 7.0)
        if dy < edge:
            if dx * dx + dy * dy > 0.74 and dx > 0.1:
                return purple_dark
            return purple_lit if -dx * 0.7 - dy * 0.6 > 0.45 else purple
        return white_shade if dx > 0.4 or dx * dx + dy * dy > 0.8 else white
    ellipse(img, cx, cy, rx, ry, paint, bottom=H - 1)
    # Leaf stalks in front of its top, and the earth round the foot.
    broad_leaf(img, 14, 9, 6, -40, 0.3)
    broad_leaf(img, 18, 9, 6, 40, 0.3)
    for x in (15, 16, 17):
        put(img, x, 8, STALK)
    soil(img, 3, 29)
    return img


def carrot():
    img = blank()
    orange, orange_lit, orange_dark = (222, 112, 28, 255), (250, 160, 64, 255), (164, 74, 20, 255)
    ring = (194, 94, 24, 255)
    top_dark, top, top_lit = (52, 104, 46, 255), (78, 146, 58, 255), (130, 190, 84, 255)
    # The feathery top: five fronds fanning out, each a stem with leaflets in pairs along it.
    for ang, n in ((-58, 9), (-28, 11), (0, 12), (28, 11), (58, 9)):
        a = math.radians(ang)
        for k in range(n):
            x = 16 + math.sin(a) * k
            y = 10 - math.cos(a) * k
            xi, yi = int(round(x)), int(round(y))
            put(img, xi, yi, top_dark if k < 4 else top)
            if k >= 3 and k % 2 == 1:
                # A pair of leaflets, the left one lit.
                ox, oy = int(round(math.cos(a) * 1.6)), int(round(math.sin(a) * 1.6))
                put(img, xi - ox, yi - oy, top_lit)
                put(img, xi - ox, yi - oy - 1, top_lit)
                put(img, xi + ox, yi + oy, top_dark)
                put(img, xi + ox, yi + oy - 1, top)
        put(img, int(round(16 + math.sin(a) * n)), int(round(10 - math.cos(a) * n)), top_lit)

    # The fat shoulder of the root out of the ground, rings across it.
    def paint(dx, dy):
        if dx > 0.5 or dx * dx + dy * dy > 0.8 and dx > 0.0:
            return orange_dark
        if dy > -0.7 and int((dy + 1.0) * 6.0) % 3 == 0:
            return ring if dx < 0.3 else orange_dark
        return orange_lit if dx < -0.25 and dy < 0.1 else orange
    ellipse(img, 16.0, 22.0, 8.5, 12.0, paint, top=10, bottom=H - 1)
    # The tops' foot over the shoulder.
    for x in (14, 15, 16, 17):
        put(img, x, 10, top_dark)
    soil(img, 4, 28)
    return img


def pumpkin():
    img = blank()
    body, light, rib, shade = (208, 106, 34, 255), (246, 156, 62, 255), (150, 66, 26, 255), (178, 86, 28, 255)
    stem, stem_dark = (104, 82, 42, 255), (76, 58, 30, 255)
    for x, length, angle in ((4, 8, -60), (28, 8, 60), (7, 9, -30), (25, 9, 30)):
        broad_leaf(img, x, H - 1, length, angle)
    cx, cy, rx, ry = 16.0, 15.0, 14.0, 9.0
    ribs = (-0.62, -0.2, 0.2, 0.62)

    def paint(dx, dy):
        # Where across the ball's curve this is (the ribs bend round it), and the segment.
        s = dx / max(0.3, math.sqrt(max(0.0, 1.0 - dy * dy)))
        if dy > 0.8 or dx * dx + dy * dy > 0.84 and dx > 0.15:
            return rib
        if min(abs(s - r) for r in ribs) < 0.06 and abs(dy) < 0.85:
            return shade if dx < 0 else rib
        # Each segment bulges: its middle lit on the left of the ball, its sides darker.
        edges = (-1.0,) + ribs + (1.0,)
        for a, b in zip(edges, edges[1:]):
            if a <= s <= b:
                mid = abs((s - (a + b) / 2) / ((b - a) / 2))
                break
        if dx > 0.4 or dy > 0.5:
            return shade
        if mid < 0.5 and dx < 0.1 and dy < 0.25:
            return light
        return body if mid < 0.85 or dx < -0.4 else shade
    ellipse(img, cx, cy, rx, ry, paint, bottom=H)
    # A thick curled stem on top, a small leaf by it.
    for x, y, c in ((15, 6, stem), (16, 6, stem_dark), (15, 5, stem), (16, 5, stem_dark), (15, 4, stem),
                    (14, 3, stem), (13, 3, stem)):
        put(img, x, y, c)
    broad_leaf(img, 17, 6, 5, 60, 0.5)
    # Leaves in front of its foot.
    broad_leaf(img, 8, H, 5, -55, 0.5)
    broad_leaf(img, 24, H, 5, 55, 0.5)
    return img


def save(img, bundle, name):
    path = os.path.join(PLANTS, bundle, "sprites", "plants", "%s.png" % name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    hand_art.save(img, path)
    print(os.path.relpath(path))


def main():
    save(turnip(), "turnip", "giant_turnip")
    save(carrot(), "carrot", "giant_carrot")
    save(pumpkin(), "pumpkin", "giant_pumpkin")


if __name__ == "__main__":
    main()
