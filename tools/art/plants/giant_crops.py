#!/usr/bin/env python3
"""Draws the giant crops (ideas 2г item 20): four ripe neighbouring beds of one vegetable now and then grow
together into one huge one (ActionsFarm, plants of kind `giant`). Each is one frame 16x24 px, two cards wide
(across: 2; user pick 2026-12-17: half the first draft's size), standing over the middle of its 2x2 beds: a giant
turnip (a purple and white bulb half out of the ground under a crown of big leaves), a giant carrot (a fat orange
shoulder out of the ground under a feathery top), a giant pumpkin (a ribbed orange ball among vine leaves), a
giant pea pod lying on the ground, and a giant sunflower (a head as wide as the frame on a short thick stalk). Lit from
above, the same on both sides (the plants are drawn mirrored at random, grass.gdshader), in the colours of the crops'
own sprites. Run from the repo:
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
W, H = 16, 24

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
    left): an ellipse with a midrib, lit on its upper edge (the light comes from above), dark on its lower one; an
    upright leaf's edges are both the leaf's own green."""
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
            elif abs(ux) < 0.2:
                c = LEAF
            elif side * ux < 0:
                c = LEAF_LIT if abs(side) > half - 1.0 and t > 0.3 else LEAF
            else:
                c = LEAF_DARK if abs(side) > half - 1.2 else LEAF
            put(img, px, py, c)


def turnip():
    img = blank()
    purple, purple_lit, purple_dark = (150, 70, 140, 255), (186, 104, 172, 255), (104, 44, 98, 255)
    white, white_shade = (234, 222, 206, 255), (196, 182, 166, 255)
    for x, length, angle in ((6, 7, -35), (10, 7, 35), (8, 8, 0)):
        broad_leaf(img, x, 15, length, angle, 0.5)

    def paint(dx, dy):
        if dy < 0.05 + 0.15 * math.sin(dx * 6.0):
            if dx * dx + dy * dy > 0.7 and abs(dx) > 0.45:
                return purple_dark
            return purple_lit if abs(dx) < 0.4 and dy < -0.45 else purple
        return white_shade if abs(dx) > 0.55 or dx * dx + dy * dy > 0.75 else white
    ellipse(img, 8.0, 19.0, 6.5, 5.0, paint, bottom=H - 1)
    put(img, 7, 14, STALK)
    put(img, 8, 14, STALK)
    soil(img, 1, 15)
    return img


def carrot():
    img = blank()
    orange, orange_lit, orange_dark = (222, 112, 28, 255), (250, 160, 64, 255), (164, 74, 20, 255)
    ring = (194, 94, 24, 255)
    top_dark, top, top_lit = (52, 104, 46, 255), (78, 146, 58, 255), (130, 190, 84, 255)
    for ang, n in ((-50, 6), (-18, 8), (18, 8), (50, 6)):
        a = math.radians(ang)
        out = 1 if ang > 0 else -1
        for k in range(n):
            xi, yi = int(round(8 + math.sin(a) * k)), int(round(15 - math.cos(a) * k))
            put(img, xi, yi, top_dark if k < 2 else top)
            if k >= 2 and k % 2 == 0:
                put(img, xi - out, yi, top_lit)
                put(img, xi + out, yi - 1, top)
        put(img, int(round(8 + math.sin(a) * n)), int(round(15 - math.cos(a) * n)), top_lit)

    def paint(dx, dy):
        if abs(dx) > 0.6:
            return orange_dark
        if dy > -0.6 and int((dy + 1.0) * 4.0) % 3 == 0:
            return ring
        return orange_lit if abs(dx) < 0.3 else orange
    ellipse(img, 8.0, 23.0, 5.0, 8.0, paint, top=15, bottom=H - 1)
    soil(img, 2, 14)
    return img


def pumpkin():
    img = blank()
    body, light, rib, shade = (208, 106, 34, 255), (246, 156, 62, 255), (150, 66, 26, 255), (178, 86, 28, 255)
    broad_leaf(img, 2, H, 5, -60, 0.5)
    broad_leaf(img, 14, H, 5, 60, 0.5)
    ribs = (-0.45, 0.0, 0.45)

    def paint(dx, dy):
        s = dx / max(0.3, math.sqrt(max(0.0, 1.0 - dy * dy)))
        if dy > 0.75 or dx * dx + dy * dy > 0.8 and abs(dx) > 0.5 and dy > -0.3:
            return rib
        if min(abs(s - r) for r in ribs) < 0.09 and abs(dy) < 0.8:
            return shade if dy < 0.2 else rib
        if abs(dx) > 0.6 or dy > 0.45:
            return shade
        if abs(dx) < 0.55 and dy < 0.1 and min(abs(s - r) for r in ribs) > 0.15:
            return light
        return body
    ellipse(img, 8.0, 18.5, 7.5, 5.5, paint, bottom=H)
    for x, y, c in ((8, 13, (104, 82, 42, 255)), (8, 12, (104, 82, 42, 255)), (7, 11, (104, 82, 42, 255)),
                    (9, 12, LEAF_LIT), (10, 12, LEAF)):
        put(img, x, y, c)
    return img


def peas():
    img = blank()
    pod_dark, pod, pod_lit = (54, 104, 44, 255), (100, 162, 70, 255), (150, 200, 96, 255)
    pea, pea_lit, pea_dark = (126, 186, 80, 255), (196, 230, 140, 255), (84, 144, 66, 255)
    # A long fat pod lying along the ground, split open on top, a row of big round peas in it.
    for x in range(1, 15):
        t = (x - 0.5) / 14.0
        h = max(1, int(round(5.0 * math.sin(math.pi * t) ** 0.6)))
        for k in range(h):
            y = 22 - k
            put(img, x, y, pod_dark if k == 0 or x in (1, 14) else (pod_lit if k == h - 1 else pod))
    for x in (2, 5, 8, 11):
        for dx, dy, c in ((0, 0, pea_dark), (1, 0, pea_dark), (2, 0, pea_dark), (0, -1, pea), (1, -1, pea_lit),
                          (2, -1, pea), (1, -2, pea_lit)):
            put(img, x + dx, 19 + dy, c)
    put(img, 0, 22, STALK)
    put(img, 0, 21, STALK)
    broad_leaf(img, 14, 22, 4, 50, 0.5)
    return img


def sunflower():
    img = blank()
    stalk, petal, petal_dark = (68, 108, 42, 255), (242, 194, 46, 255), (204, 140, 30, 255)
    seeds, seeds_lit = (70, 46, 26, 255), (122, 84, 42, 255)
    for y in range(13, H):
        put(img, 7, y, stalk)
        put(img, 8, y, stalk)
    broad_leaf(img, 7, 21, 6, -65, 0.5)
    broad_leaf(img, 8, 18, 6, 65, 0.5)

    def paint(dx, dy):
        r = math.sqrt(dx * dx + dy * dy)
        if r < 0.55:
            return seeds_lit if (int((dx + 1) * 6) + int((dy + 1) * 6)) % 2 == 0 and r < 0.4 else seeds
        ang = math.atan2(dy, dx)
        return petal_dark if math.sin(ang * 8.0) < -0.3 or dy > 0.45 else petal
    ellipse(img, 8.0, 7.0, 7.8, 7.0, paint)
    return img


def save(img, bundle, name):
    path = os.path.join(PLANTS, bundle, "sprites", "plants", "%s.png" % name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    hand_art.save(img, path)
    print(os.path.relpath(path))


def main():
    for bundle, draw in (("turnip", turnip), ("carrot", carrot), ("pumpkin", pumpkin), ("peas", peas),
                         ("sunflower", sunflower)):
        save(draw(), bundle, "giant_" + bundle)


if __name__ == "__main__":
    main()
