#!/usr/bin/env python3
"""Draws the pictures of the "Ivy" bundle (content/plants/ivy): the wild ivy creeping over the ground of the woods (four
frames of 16x24, sprites/plants/ivy.png) and the voxel model of a cutting (a row of 16x16 slices, models/ivy.png), in the
greens of the ivy on walls (src/client/view/models/ivy_model.gd). The cutting's icon is drawn in the items' style by
tools/art/make_icons.gd (tools/art/icons/icon_nature_art.gd). Run from the repo:
    python3 tools/art/plants/ivy.py
"""
import os
import random
import sys

TOOLS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, TOOLS)
sys.path.insert(0, os.path.join(TOOLS, "art"))
from PIL import Image  # noqa: E402
import make_plant_art as art  # noqa: E402
import hand_art  # noqa: E402

BUNDLE = os.path.join(TOOLS, "..", "content", "plants", "ivy")
# Dark to light, then the stem.
TONES = ["#24402a", "#34592f", "#4a7a38", "#6c9d47", "#98be5f"]
STEM = ["#5d4937", "#7b6249"]
art.PAL.update({k: tuple(bytes.fromhex(c[1:])) + (255,) for k, c in zip("01234", TONES)})
art.PAL.update({k: tuple(bytes.fromhex(c[1:])) + (255,) for k, c in zip("56", STEM)})

# A lobed leaf: [x, y down, tone added].
LEAF = [(0, 0, 1), (2, 0, 0), (0, 1, 0), (1, 1, 0), (2, 1, -1), (1, 2, -1)]
WIDE, HIGH = 16, 24


def mat(seed):
    """A frame of the wild ivy: stems along the ground, leaves in three rows over each other, the lit ones on top."""
    rng = random.Random(seed)
    rows = [["."] * WIDE for _ in range(HIGH)]
    for x in range(1, WIDE - 1):
        if rng.random() < 0.7:
            rows[HIGH - 1][x] = rng.choice("56")
    spots = []
    for level, (count, tone) in enumerate(((4, 1), (3, 2), (2, 3))):
        for i in range(count):
            x = int((i + rng.random() * 0.8) * (WIDE - 3) / count)
            spots.append((x, HIGH - 3 - level * 2 - rng.randrange(2), tone))
    for x, y, tone in spots:
        for dx, dy, more in LEAF:
            rows[y + dy][min(x + dx, WIDE - 1)] = str(max(0, min(4, tone + more)))
    # A shoot held up.
    x = rng.randrange(3, WIDE - 4)
    for k in range(8):
        if rows[HIGH - 2 - k][x] == ".":
            rows[HIGH - 2 - k][x] = "6"
    for dx, dy, tone in ((0, 0, "4"), (1, 1, "3"), (-1, 2, "3")):
        rows[HIGH - 10 + dy][x + dx] = tone
    return ["".join(r) for r in rows]


def cutting():
    """A stem lying with its leaves to either side, two slices high."""
    img = Image.new("RGBA", (32, 16), (0, 0, 0, 0))

    def dot(level, x, y, colour):
        img.putpixel((level * 16 + x, y), tuple(bytes.fromhex(colour[1:])) + (255,))
    for x in range(2, 14):
        dot(0, x, 8 + (x // 4) % 2, STEM[x % 2])
    for i, (x, y) in enumerate(((3, 5), (5, 9), (8, 5), (10, 9), (12, 6))):
        for dx, dy, more in LEAF:
            dot(1 if (dx, dy) == (1, 1) else 0, min(x + dx, 15), y + dy, TONES[2 + (i % 2) + more])
    return img


def main():
    art.sprite("ivy", [mat(seed) for seed in (3, 8, 21, 34)], across=2)
    path = os.path.join(BUNDLE, "models", "ivy.png")
    hand_art.save(cutting(), path)
    print(os.path.relpath(path))


if __name__ == "__main__":
    main()
