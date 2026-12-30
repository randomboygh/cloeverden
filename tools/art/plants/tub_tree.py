#!/usr/bin/env python3
"""Draws the wild lemon of the "Fruit trees in tubs" bundle (content/plants/tub_tree): a low evergreen bush of the oases (four
frames of 16x24, sprites/plants/wild_lemon.png), with its yellow fruit in three of them. The tubs, the little trees and the lemon are voxel models of
tools/art/voxels/voxel_tub_art.gd, the icons are in tools/art/icons/icon_tub_art.gd. Run from the repo:
    python3 tools/art/plants/tub_tree.py
"""
import os
import random
import sys

TOOLS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, TOOLS)
sys.path.insert(0, os.path.join(TOOLS, "art"))
import make_plant_art as art  # noqa: E402

# The leaves from dark to light, the wood, the fruit, the flower (as on the tree in a tub).
COLOURS = dict(zip("0123456789", ["#21592f", "#3b8038", "#66a842", "#93c95a", "#5a4830", "#8f7854", "#b8860e", "#f0c42c",
                                  "#fff080", "#fffff2"]))
art.PAL.update({k: tuple(bytes.fromhex(c[1:])) + (255,) for k, c in COLOURS.items()})

WIDE, HIGH = 16, 24


def bush(seed, fruit, flowers):
    """A frame: two bent stems under a round crown of leaves, lit from the upper left, with `fruit` and `flowers` on it."""
    rng = random.Random(seed)
    rows = [["."] * WIDE for _ in range(HIGH)]
    for x, lean in ((6, -1), (9, 1)):
        for i in range(8):
            rows[HIGH - 1 - i][x + (lean if i > 4 else 0)] = "5" if lean < 0 else "4"
    clumps = [(7.5, 13 + rng.random(), 5.2, 4.2), (4 + rng.random(), 17, 3.6, 3.0), (11.5, 16.5 + rng.random(), 3.6, 3.0)]
    skin = []
    for y in range(HIGH - 2):
        for x in range(WIDE):
            tone = None
            for cx, cy, w, h in clumps:
                dx, dy = (x - cx) / w, (y - cy) / h
                if dx * dx + dy * dy <= 1 - 0.25 * rng.random():
                    lit = -dy * 0.8 - dx * 0.5 + (rng.random() - 0.5) * 0.9
                    tone = max(tone if tone is not None else 0, 3 if lit > 0.75 else 2 if lit > 0.2 else 1 if lit > -0.5 else 0)
            if tone is not None:
                rows[y][x] = str(tone)
                skin.append((x, y))
    taken = []
    for i in range(400):
        if len(taken) == fruit + flowers:
            break
        x, y = rng.choice(skin)
        if not (1 < x < WIDE - 3 and 10 < y < HIGH - 5) or any(abs(x - a) + abs(y - b) < 5 for a, b in taken):
            continue
        taken.append((x, y))
        if len(taken) <= fruit:
            for dx, dy, ink in ((0, 0, "8"), (1, 0, "7"), (0, 1, "7"), (1, 1, "7"), (2, 1, "6"), (1, 2, "6")):
                rows[y + dy][x + dx] = ink
        else:
            rows[y][x] = rows[y][x + 1] = "9"
    return ["".join(r) for r in rows]


def main():
    art.sprite("wild_lemon", [bush(3, 3, 2), bush(8, 2, 3), bush(15, 0, 4), bush(21, 3, 1)], "tub_tree", across=2)


if __name__ == "__main__":
    main()
