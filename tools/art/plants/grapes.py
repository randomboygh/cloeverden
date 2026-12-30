#!/usr/bin/env python3
"""Draws the wild vine of the "Grapes" bundle (content/plants/grapes): a vine sprawling over the ground of the leafy woods (four
frames of 16x24, sprites/plants/wild_grape.png). The trellises, the grapes and the cuttings are voxel models of
tools/art/voxels/voxel_grape_art.gd, the icons are in tools/art/icons/icon_grape_art.gd. Run from the repo:
    python3 tools/art/plants/grapes.py
"""
import os
import random
import sys

TOOLS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, TOOLS)
sys.path.insert(0, os.path.join(TOOLS, "art"))
import make_plant_art as art  # noqa: E402

# The leaves from dark to light, the wood, the berries (as on the trellises).
COLOURS = dict(zip("0123456789", ["#1f4a22", "#38702c", "#5c993d", "#8cbf4d", "#c0dc74", "#4f3521", "#7a5636",
                                  "#3d2466", "#66429e", "#a884db"]))
art.PAL.update({k: tuple(bytes.fromhex(c[1:])) + (255,) for k, c in COLOURS.items()})

WIDE, HIGH = 16, 24
# A broad leaf with three lobes: [x, y down, tone added].
LEAF = [(1, 0, 1), (0, 1, 1), (1, 1, 0), (2, 1, 0), (0, 2, 0), (2, 2, -1), (1, 2, -1)]
BUNCH = [(0, 0, "9"), (1, 0, "8"), (2, 0, "7"), (0, 1, "8"), (1, 1, "9"), (2, 1, "7"), (1, 2, "7")]


def vine(seed, berries):
    """A frame: an arching shoot from the ground and back, broad leaves along it, a bunch under it in some."""
    rng = random.Random(seed)
    rows = [["."] * WIDE for _ in range(HIGH)]
    top = rng.randrange(8, 11)
    lean = rng.choice((-1, 1))
    path = []
    for x in range(1, WIDE - 1):
        k = (x - 1) / (WIDE - 3)
        k = k if lean > 0 else 1 - k
        y = HIGH - 1 - round(top * (1 - (2 * k - 0.8) ** 2)) if k < 0.9 else HIGH - 2
        path.append((x, max(4, min(HIGH - 1, y))))
    for i, (x, y) in enumerate(path):
        rows[y][x] = "5" if i % 3 else "6"
        if i:
            for between in range(min(y, path[i - 1][1]) + 1, max(y, path[i - 1][1])):
                rows[between][x] = "5"

    def leaf(x, y, tone):
        for dx, dy, more in LEAF:
            at, down = x + dx, y + dy
            if 0 <= at < WIDE and 0 <= down < HIGH:
                rows[down][at] = str(max(0, min(4, tone + more)))
    for i in range(5):
        leaf(int(i * 2.8 + rng.random() * 1.5), HIGH - 3 - rng.randrange(2), 1)
    for i, (x, y) in enumerate(path[::2]):
        leaf(x - 1, y - 2 + (i % 2) * 3, 2 + (i + 1) % 2)
    leaf(5, HIGH - 6, 2)
    leaf(9, HIGH - 5, 1)
    if berries:
        x, y = path[len(path) // 2]
        for dx, dy, ink in BUNCH:
            rows[min(HIGH - 1, y + 2 + dy)][min(WIDE - 1, x + dx - 1)] = ink
    return ["".join(r) for r in rows]


def main():
    art.sprite("wild_grape", [vine(5, False), vine(12, True), vine(23, False), vine(31, True)], "grapes", across=2)


if __name__ == "__main__":
    main()
