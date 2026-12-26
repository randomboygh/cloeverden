#!/usr/bin/env python3
"""Draws the ash and the hailstones that fall near the lens (assets/near_fall.png, read by shaders/near_fall.gdshader).

Five flakes of ash and three hailstones side by side, a row for each blur, sharp to soft. Red is how solid it is, green how light.
    python3 tools/art/near_fall/make_near_fall.py
"""
import math
import os
import random

from PIL import Image, ImageChops, ImageDraw, ImageFilter

CELL = 48
OVER = 6
BLURS = (0.0, 1.0, 1.9, 3.0)
ASH = 5
HAIL = 3
SIZE = CELL * OVER


def outline(rng, reach, rough, corners, flat):
    """A closed uneven line round the middle: `rough` how far its corners stand in and out, `flat` its height by its width."""
    out = []
    for i in range(corners):
        a = 2 * math.pi * (i + rng.uniform(-0.3, 0.3)) / corners
        r = reach * SIZE * rng.uniform(1 - rough, 1)
        out.append((SIZE / 2 + math.cos(a) * r, SIZE / 2 + math.sin(a) * r * flat))
    return out


def ash(rng):
    """A burnt scrap: ragged, bent along a crease, one side in shade, bitten through here and there."""
    solid = Image.new("L", (SIZE, SIZE), 0)
    light = Image.new("L", (SIZE, SIZE), 255)
    shape = outline(rng, 0.40, 0.45, 13, rng.uniform(0.6, 0.85))
    ImageDraw.Draw(solid).polygon(shape, fill=255)
    draw = ImageDraw.Draw(light)
    lean = rng.uniform(-0.5, 0.5)
    crease = [(x, SIZE * 0.5 + (x - SIZE / 2) * lean + rng.uniform(-0.05, 0.05) * SIZE) for x in range(0, SIZE + 1, SIZE // 6)]
    draw.polygon(crease + [(SIZE, SIZE), (0, SIZE)], fill=165)
    draw.line(crease, fill=115, width=OVER * 2)
    for _ in range(2):
        x, y = (SIZE * rng.uniform(0.34, 0.66) for _ in range(2))
        r = SIZE * rng.uniform(0.02, 0.045)
        ImageDraw.Draw(solid).ellipse([x - r, y - r, x + r, y + r], fill=0)
    return solid, light


def hail(rng):
    """A lump of ice: nearly round, lit from above on the left, its milky heart paler."""
    solid = Image.new("L", (SIZE, SIZE), 0)
    ImageDraw.Draw(solid).polygon(outline(rng, 0.37, 0.12, 11, 0.94), fill=255)
    solid = solid.filter(ImageFilter.GaussianBlur(OVER * 1.2)).point(lambda v: 255 if v > 127 else 0)
    light = Image.new("L", (SIZE, SIZE), 120)
    for reach, tone, off in ((0.33, 170, 0.035), (0.25, 215, 0.07), (0.10, 255, 0.12)):
        lump = Image.new("L", (SIZE, SIZE), 0)
        ImageDraw.Draw(lump).polygon(outline(rng, reach, 0.12, 10, 0.94), fill=255)
        lump = ImageChops.offset(lump, round(-off * SIZE), round(-off * SIZE))
        light.paste(tone, (0, 0), lump)
    return solid, light


def main():
    rng = random.Random(5)
    things = [ash(rng) for _ in range(ASH)] + [hail(rng) for _ in range(HAIL)]
    sheet = Image.new("RGB", (CELL * len(things), CELL * len(BLURS)))
    for x, (solid, light) in enumerate(things):
        solid, light = (i.resize((CELL, CELL), Image.LANCZOS) for i in (solid, light))
        for y, blur in enumerate(BLURS):
            soft = [i.filter(ImageFilter.GaussianBlur(blur)) for i in (solid, light)]
            sheet.paste(Image.merge("RGB", (*soft, Image.new("L", (CELL, CELL), 0))), (x * CELL, y * CELL))
    root = os.path.dirname(os.path.abspath(__file__))
    sheet.save(os.path.join(root, "..", "..", "..", "assets", "near_fall.png"))


if __name__ == "__main__":
    main()
