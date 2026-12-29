#!/usr/bin/env python3
"""Draws what lies open on volcanic land (resources/volcanic, its data/plants.yaml): the sprites, 8x24 a frame,
in content/resources/volcanic/sprites/plants/: shards of obsidian sticking out of the basalt, the yellow crust
of sulphur by the vents and the hot springs, and lumps of pumice on the ash. Their icons are drawn in the items'
style by tools/art/make_icons.gd. Run from the repo:
    python3 tools/art/plants/volcanic.py
Everything is written again; a picture named in the bundle's `hand` list is left as it is.
"""
import os
import sys

TOOLS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, TOOLS)
sys.path.insert(0, os.path.join(TOOLS, "art"))
import make_plant_art as art  # noqa: E402

BUNDLE = os.path.join("..", "resources", "volcanic")

# Black glass: its shade, its body, a lit edge and a glint (an alpha of 200..240 sparkles in the sun).
GLASS = {"1": (16, 14, 26, 255), "2": (44, 40, 66, 255), "3": (104, 98, 150, 255), "4": (216, 218, 246, 220)}
# Sulphur: its shade, its body, its lit side and a crystal's glint.
SULFUR = {"1": (140, 100, 22, 255), "2": (208, 170, 36, 255), "3": (244, 220, 84, 255), "4": (255, 248, 186, 220)}
# Pumice: a pore, its shade, its body and its lit side.
PUMICE = {"1": (92, 86, 82, 255), "2": (142, 134, 126, 255), "3": (188, 180, 170, 255), "4": (226, 220, 210, 255)}

SHARDS = [
    art.low("....3...", "...321..", "...421..", "..3321..", "..321131", ".3321321", "33213211", "32112111", ".111111."),
    art.low("..3.....", ".321....", ".421..3.", ".321.321", "33213211", "32112111", ".11111.."),
    art.low(".....3..", "....321.", ".3..421.", "321.321.", "32133211", "21121111", ".11111.."),
]
CRUST = [
    art.low("...3....", "..342...", ".33223..", "33212242", "32133221", "12211211"),
    art.low(".....3..", ".3..342.", "342.3221", "32232213", "21121122", ".1111.1."),
    art.low("..3..3..", ".342342.", "33213221", "21322132", "12112211"),
]
LUMPS = [
    art.low("..44....", ".43332..", "4313322.", "33331224", "23132143", ".2222322"),
    art.low("....44..", "...43332", ".444313 2".replace(" ", ""), "43313322", "33122221", ".2222.2."),
    art.low(".44...4.", "43332443", "31333132", "23212322", ".22..22."),
]


def main():
    for name, frames, pal in [("obsidian_shards", SHARDS, GLASS), ("sulfur_crust", CRUST, SULFUR),
                              ("pumice_lumps", LUMPS, PUMICE)]:
        for rows in frames:
            for i, row in enumerate(rows):
                assert len(row) == 8, (name, i, row)
        art.PAL.update(pal)
        art.sprite(name, frames, BUNDLE)


if __name__ == "__main__":
    main()
