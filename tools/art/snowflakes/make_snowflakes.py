#!/usr/bin/env python3
"""Draws the snowflakes that fall near the lens (assets/snowflakes.png, read by shaders/snowfall.gdshader).

Six kinds side by side, a row for each blur, sharp to soft. Red is the flake, green its soft shade below it.
    python3 tools/art/snowflakes/make_snowflakes.py
"""
import math
import os

from PIL import Image, ImageChops, ImageDraw, ImageFilter

CELL = 64
OVER = 8
REACH = 0.36
BLURS = (0.0, 1.5, 2.7, 4.2)
# Each kind: (how thick an arm is, [(how far along the arm, how long its two twigs are)], the plate in the middle)
KINDS = (
    (0.075, ((0.42, 0.30), (0.70, 0.24)), 0.16),
    (0.085, ((0.58, 0.38),), 0.10),
    (0.070, ((0.34, 0.20), (0.56, 0.30), (0.80, 0.16)), 0.0),
    (0.100, ((0.74, 0.28),), 0.26),
    (0.080, ((0.50, 0.42), (0.84, 0.16)), 0.20),
    (0.120, ((0.62, 0.26),), 0.34),
)


def flake(kind):
    size = CELL * OVER
    img = Image.new("L", (size, size), 0)
    draw = ImageDraw.Draw(img)
    mid, reach = size / 2, REACH * size
    thick, twigs, plate = kind

    def line(a, b, w):
        draw.line([a, b], fill=255, width=round(w))
        for p in (a, b):
            draw.ellipse([p[0] - w / 2, p[1] - w / 2, p[0] + w / 2, p[1] + w / 2], fill=255)

    for i in range(6):
        way = math.radians(60 * i + 90)
        at = lambda r, w=way: (mid + math.cos(w) * r * reach, mid + math.sin(w) * r * reach)
        line((mid, mid), at(1.0), thick * reach * 1.5)
        for far, long in twigs:
            root = at(far)
            for side in (-1, 1):
                turn = way + side * math.radians(60)
                line(root, (root[0] + math.cos(turn) * long * reach, root[1] + math.sin(turn) * long * reach), thick * reach * 1.25)
    if plate:
        draw.polygon([(mid + math.cos(math.radians(60 * i)) * plate * reach, mid + math.sin(math.radians(60 * i)) * plate * reach)
                      for i in range(6)], fill=255)
    return img.resize((CELL, CELL), Image.LANCZOS)


def main():
    sheet = Image.new("RGB", (CELL * len(KINDS), CELL * len(BLURS)))
    for x, kind in enumerate(KINDS):
        sharp = flake(kind)
        for y, blur in enumerate(BLURS):
            # A blurred flake keeps its middle bright, as one out of focus does.
            white = sharp.filter(ImageFilter.GaussianBlur(blur)).point(lambda v, k=1.0 + blur * 0.16: min(255, round(v * k)))
            shade = ImageChops.offset(sharp, 1, 3).filter(ImageFilter.GaussianBlur(blur + 2.2))
            sheet.paste(Image.merge("RGB", (white, shade, Image.new("L", white.size, 0))), (x * CELL, y * CELL))
    root = os.path.dirname(os.path.abspath(__file__))
    sheet.save(os.path.join(root, "..", "..", "..", "assets", "snowflakes.png"))


if __name__ == "__main__":
    main()
