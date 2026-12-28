#!/usr/bin/env python3
"""Draws the corals of the reefs round far islands (materials/coral; they stand on the reef's floor under the
sea, Grass.on_floor): the plant's sprite, 8x24 a frame, two shapes (a branching staghorn coral and a low round
head with a sea fan behind it), each in pink, then again in orange and in violet (`shades`), six frames in
all, in content/materials/coral/sprites/plants/coral.png. Their icon and the coral things are drawn in the
items' style by tools/art/make_icons.gd. Run from the repo:
    python3 tools/art/plants/coral.py
Everything is written again; a picture named in the bundle's `hand` list is left as it is.
"""
import os
import sys

TOOLS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, TOOLS)
sys.path.insert(0, os.path.join(TOOLS, "art"))
import make_plant_art as art  # noqa: E402

art.PAL.update({
    "1": (122, 40, 62, 255),  # pink coral, the shade
    "2": (214, 92, 116, 255),  # its body
    "3": (248, 160, 172, 255),  # its lit tips
})
ORANGE = {"1": (136, 62, 28, 255), "2": (226, 120, 52, 255), "3": (252, 186, 112, 255)}
VIOLET = {"1": (78, 44, 120, 255), "2": (150, 96, 206, 255), "3": (204, 164, 240, 255)}

CORAL = [
    # Staghorn: forked arms up from a short trunk, pale tips.
    art.low("..3...3.", "3.2..32.", "2.2.32..", "22.22..3", ".2122.32", "..1221..", "3.121...", "2..12.3.",
            "122.1.2.", ".1211212", "..1121..", "...11..."),
    # A round head with a fan behind it.
    art.low("........", ".3.3.3..", "3232323.", ".2121212", "..1.1.1.", "........", "..3333..", ".323232.",
            "32222223", "21212121", ".111111."),
]


def main():
    for rows in CORAL:
        for i, row in enumerate(rows):
            assert len(row) == 8, (i, row)
    art.sprite("coral", CORAL, os.path.join("..", "materials", "coral"), shades=[ORANGE, VIOLET])


if __name__ == "__main__":
    main()
