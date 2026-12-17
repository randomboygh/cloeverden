#!/usr/bin/env python3
"""Draws content/plants/water_lily/sprites/plants/water_lily.png: water lilies lying flat
on still water (Plants `grows: water`, grass.gdshader lays the card flat).

Each frame is `across` 2 columns of 8 px (16 px wide) and 24 px tall; only its lower
16 rows show (grass.gdshader FLAT_ROWS), as the water's surface seen from above, north
up: round pads with a notch cut to the middle, lit from the north (the same on both sides: the plants
are drawn mirrored at random, grass.gdshader), a darker rim
where they meet the water; two of the six frames carry a flower (white, pink). Run from the repo root:
    python3 tools/art/plants/water_lily.py
"""
import math
import os
import random

from PIL import Image

OUT = "content/plants/water_lily/sprites/plants/water_lily.png"
FRAME_W = 16
FRAME_H = 24
TOP = 8  # rows above the flat picture (not shown)

PAD = (78, 122, 54)
PAD_LIGHT = (108, 152, 68)
PAD_DARK = (50, 86, 40)
PAD_OLD = (122, 128, 58)
PETAL = (238, 236, 226)
PETAL_SHADE = (198, 202, 200)
PINK = (236, 168, 186)
PINK_SHADE = (198, 124, 150)
HEART = (236, 196, 64)

# Frames: pads as (x, y, radius, notch angle in degrees), flowers as (x, y, colour).
FRAMES = [
    {"pads": [(7.0, 7.5, 5.2, 300), (13.5, 13.5, 2.4, 120)], "flowers": []},
    {"pads": [(5.0, 5.0, 4.0, 230), (11.0, 11.0, 3.8, 20)], "flowers": []},
    {"pads": [(6.0, 9.0, 4.4, 70), (12.5, 4.0, 2.6, 200), (13.0, 12.5, 2.0, 300)], "flowers": []},
    {"pads": [(9.0, 6.5, 3.6, 190), (4.0, 12.0, 3.2, 10), (12.0, 13.0, 2.2, 110)], "flowers": []},
    {"pads": [(8.0, 8.0, 4.6, 160), (2.5, 13.0, 2.2, 60)], "flowers": [(8.0, 7.0, "white")]},
    {"pads": [(9.5, 9.0, 4.4, 330), (3.0, 3.5, 2.6, 250)], "flowers": [(9.0, 8.0, "pink")]},
]

def pad(img, ox, cx, cy, r, notch, rng):
    """One pad drawn on its own layer, then laid over the frame (its notch shows the water
    or the pads under it, not a hole in them)."""
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    _pad(layer, ox, cx, cy, r, notch, rng)
    img.alpha_composite(layer)


def _pad(img, ox, cx, cy, r, notch, rng):
    old = rng.random() < 0.25
    for y in range(16):
        for x in range(FRAME_W):
            dx, dy = x + 0.5 - cx, y + 0.5 - cy
            d = math.hypot(dx, dy)
            if d > r:
                continue
            col = PAD_OLD if old and d > r - 1.2 and dy > 0 else PAD
            if d > r - 1.0 and dy > 0.45:
                col = PAD_DARK
            elif d > r - 1.2 and dy < -0.45:
                col = PAD_LIGHT
            img.putpixel((ox + x, TOP + y), col + (255,))
    # The notch: a slit a texel wide from near the middle out through the rim.
    ax, ay = math.cos(math.radians(notch)), -math.sin(math.radians(notch))
    for y in range(16):
        for x in range(FRAME_W):
            dx, dy = x + 0.5 - cx, y + 0.5 - cy
            along = dx * ax + dy * ay
            if along > 0.8 and abs(dx * ay - dy * ax) < 0.55 + 0.25 * (along > r - 1.5):
                img.putpixel((ox + x, TOP + y), (0, 0, 0, 0))


def flower(img, ox, cx, cy, kind):
    petal, shade = (PETAL, PETAL_SHADE) if kind == "white" else (PINK, PINK_SHADE)
    x0, y0 = int(cx), int(cy)
    pts = {(0, -1): petal, (-1, 0): petal, (1, 0): petal, (0, 1): shade, (-1, -1): petal, (1, -1): petal,
           (-1, 1): shade, (1, 1): shade, (0, -2): petal, (-2, 0): petal, (2, 0): petal, (0, 2): shade}
    for (dx, dy), c in pts.items():
        img.putpixel((ox + x0 + dx, TOP + y0 + dy), c + (255,))
    img.putpixel((ox + x0, TOP + y0), HEART + (255,))


def main():
    rng = random.Random(7)
    img = Image.new("RGBA", (FRAME_W * len(FRAMES), FRAME_H), (0, 0, 0, 0))
    for i, f in enumerate(FRAMES):
        ox = i * FRAME_W
        for p in f["pads"]:
            pad(img, ox, *p, rng)
        for fl in f["flowers"]:
            flower(img, ox, *fl)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    img.save(OUT)


if __name__ == "__main__":
    main()
