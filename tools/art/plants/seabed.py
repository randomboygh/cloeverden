#!/usr/bin/env python3
"""Draws what a diver finds on the bed under the water (Grass.on_floor, `dive`): seaweed standing on the sea's floor
(resources/flotsam), sea clams and freshwater mussels half sunk in the sand (animals/shellfish), seashells and a piece of
amber lying there (materials/finds): sprites of 8x24 a frame in sprites/plants/ of the bundle. Run from the repo:
    python3 tools/art/plants/seabed.py
Everything is written again; a picture named in the bundle's `hand` list is left as it is.
"""
import os
import sys

TOOLS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, TOOLS)
sys.path.insert(0, os.path.join(TOOLS, "art"))
import make_plant_art as art  # noqa: E402

art.PAL.update({
    "1": (38, 62, 40, 255),  # seaweed, the shade
    "2": (74, 108, 52, 255),  # its blades
    "3": (128, 158, 74, 255),  # their lit edges
    "4": (112, 92, 88, 255),  # a shell, the shade
    "5": (206, 182, 160, 255),  # its body
    "6": (250, 236, 214, 255),  # its lit rim
    "7": (34, 34, 52, 255),  # a mussel, the shade
    "8": (70, 74, 104, 255),  # its body
    "9": (142, 152, 180, 255),  # its lit rim
    "a": (132, 66, 18, 255),  # amber, the shade
    "b": (226, 142, 36, 255),  # its body
    "c": (255, 214, 112, 255),  # its lit side
})
RED = {"1": (74, 34, 44, 255), "2": (128, 58, 62, 255), "3": (178, 98, 84, 255)}
PINK = {"4": (136, 84, 92, 255), "5": (226, 160, 152, 255), "6": (255, 218, 202, 255)}

SEAWEED = [
    ["........", "..3.....", "..23....", "..12....", "...23...", "...12.3.", "..23.23.", "..12.12.", ".23..23.", ".12.23..",
     "..2312..", "..12.23.", "3..2312.", "23.1223.", "12..212.", ".23.12..", ".12.23..", "..2312..", "..1223..", "...212..",
     "...12...", "..1212..", "...11...", "........"],
    ["........", "........", ".....3..", "....23..", "....12..", ".3...23.", ".23..12.", ".12.23..", "..2312..", "..12.23.",
     ".23..12.", ".12.23..", "..23123.", "..12.212", ".23..12.", ".12.23..", "..2312..", "..1223..", "...12...", "...23...",
     "..2122..", "...11...", "........", "........"],
]
CLAMS = [
    art.low("..666...", ".65656..", ".55555..", "4454546.", ".444.656", "....5555", "....4444"),
    art.low("....666.", "...65656", ".66.5555", "6565.444", "55554...", "4444...."),
]
MUSSELS = [
    art.low("...99...", "..98.99.", ".988988.", ".887887.", "9878878.", "88777777", "7777.77."),
    art.low("....9...", ".9.98.9.", "98.88988", "88787887", "8777877.", "77.777.."),
]
SHELL = [
    art.low("..6.6...", ".65656..", ".55555..", "..454...", "...4...."),
    art.low("....66..", "..6655..", ".6545...", "4444...."),
]
LUMP = [art.low("..66....", ".6555...", ".55554..", "..444...")]


def main():
    art.sprite("seaweed", SEAWEED, os.path.join("..", "resources", "flotsam"), shades=[RED])
    shellfish = os.path.join("..", "animals", "shellfish")
    art.sprite("clam_bed", CLAMS, shellfish)
    art.sprite("mussel_bed", MUSSELS, shellfish)
    finds = os.path.join("..", "materials", "finds")
    art.sprite("sunken_shell", SHELL, finds, shades=[PINK])
    art.sprite("sunken_amber", [[row.translate(str.maketrans("456", "abc")) for row in rows] for rows in LUMP], finds)


if __name__ == "__main__":
    main()
