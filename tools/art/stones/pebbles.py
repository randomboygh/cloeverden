#!/usr/bin/env python3
"""Draws the pebbles lying on the ground (the plant records pebbles, pebbles_bare and
flint_pebbles of the "Stone" bundle): three frames of PLANT_W x PLANT_H px, a frame a
cell, the stones at the bottom rows (the ground line). Each stone is a letter grid:
o outline, d shade, m middle, l light, h highlight, k flint (dark glassy), '.' none.
Run from the repo:  python3 tools/art/stones/pebbles.py
"""
import os

from PIL import Image

W, H = 8, 24
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..",
                   "content", "resources", "stone", "sprites", "plants", "pebbles.png")

PAL = {
    "o": (62, 60, 58, 255),
    "d": (104, 101, 96, 255),
    "m": (138, 134, 127, 255),
    "l": (166, 162, 154, 255),
    "h": (192, 189, 181, 255),
    "k": (58, 60, 70, 255),
    "K": (92, 98, 112, 255),
}

# Each frame: rows from the top of its picture down to the ground line (the last row).
FRAMES = [
    [
        "........",
        "..ooo...",
        ".ohlmo..",
        ".ollmdoo",
        ".omddoho",
        "..ooo.oo",
    ],
    [
        "........",
        "....ooo.",
        "...ohlmo",
        "oo.olmdo",
        "hmo.odo.",
        "oo...o..",
    ],
    [
        "........",
        "........",
        ".oo..oo.",
        "ohmo.oKo",
        "omdooKko",
        ".oo..oo.",
    ],
]


def main():
    img = Image.new("RGBA", (W * len(FRAMES), H), (0, 0, 0, 0))
    for f, rows in enumerate(FRAMES):
        top = H - len(rows)
        for y, row in enumerate(rows):
            for x, ch in enumerate(row):
                if ch in PAL:
                    img.putpixel((f * W + x, top + y), PAL[ch])
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    img.save(OUT)
    print("wrote", os.path.normpath(OUT))


if __name__ == "__main__":
    main()
