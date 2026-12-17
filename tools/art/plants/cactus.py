#!/usr/bin/env python3
"""Draws content/plants/cactus/sprites/plants/cactus.png: the cacti of the deserts and oases (a frame 16 x 24 px,
two cards wide, `across: 2`): a tall saguaro with arms and a yellow bud, a prickly pear of round pads with red
flowers, and a low barrel cactus crowned with yellow. Each is drawn as its outline (`#` the green body, `e` a pale
spine on it, `a` / `f` / `g` buds and flowers over it), shaded by `shade`: lit from above, the same on both sides
(the plants are drawn mirrored at random, grass.gdshader): a body's top edge light, its sides dark. Run from the repo:
    python3 tools/art/plants/cactus.py
Everything is written again; a picture named in the bundle's `hand` list is left as it is.
"""
import os
import sys

TOOLS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, TOOLS)
import make_plant_art as art  # noqa: E402

art.PAL.update({
    "1": (118, 166, 80, 255),  # the body's light: its top and the ridge
    "2": (79, 130, 64, 255),  # the body, green
    "3": (53, 89, 47, 255),  # its shade, both sides
    "e": (221, 213, 168, 255),  # a spine
    "a": (240, 207, 72, 255),  # a yellow bud
    "f": (184, 52, 78, 255),  # a red flower
    "g": (126, 34, 56, 255),  # its dark heart
})

low16 = art.low16

OUTLINES = [
    low16(".......a........", ".......#........", "......###.......", "......###.......", "......###..#....",
          ".....e###.##....", "...#..###.##....", "...##.###.##e...", "...##.###e##....", "..e##.###.##....",
          "...##.######....", "...##e######....", "...##.###.......", "...######.......", "...######.......",
          "......###e......", "......###.......", ".....e###.......", "......###.......", "......###.......",
          "......###e......", "......###.......", "......###......."),
    low16(".......f........", "......#g#.......", ".....##e##......", ".....#####.f....", "....f######g....",
          "...#g########...", "..#####.#####...", "..##e##.#####...", "..#####.###e#...", "..#####.#####...",
          "..##########....", "...#####e#......", "....#e#####.....", "....#######.....", "....#####e#.....",
          ".....#####......", "......###......."),
    low16(".......aa.......", "......a##a......", ".....###e##.....", "....#e######....", "....######e#....",
          "....########....", "....########....", "....#e#e####....", "....######e#....", ".....######....."),
]


def shade(rows):
    """The outline `rows` shaded: a body texel ('#', or a spine 'e' kept) with no body over it is lit ("1"); one at
    either end of its row's run dark ("3"), of a run two wide (an arm) only the one farther from the frame's middle;
    the rest the body ("2")."""
    middle = (len(rows[0]) - 1) / 2.0
    body = [[ch in "#e" for ch in row] for row in rows]
    out = []
    for y, row in enumerate(rows):
        line = list(row)
        x = 0
        while x < len(row):
            if not body[y][x]:
                x += 1
                continue
            end = x
            while end < len(row) and body[y][end]:
                end += 1
            n = end - x
            for i in range(x, end):
                if row[i] == "e":
                    continue
                edge = min(i - x, end - 1 - i)
                if y == 0 or not body[y - 1][i]:
                    line[i] = "1"
                elif n > 2 and edge == 0:
                    line[i] = "3"
                elif n == 2 and abs(i - middle) > abs((x if i == end - 1 else end - 1) - middle):
                    line[i] = "3"
                else:
                    line[i] = "2"
            x = end
        out.append("".join(line))
    return out


def main():
    art.sprite("cactus", [shade(rows) for rows in OUTLINES], "cactus", 2)


if __name__ == "__main__":
    main()
