#!/usr/bin/env python3
"""Draws the pictures of what comes up on a burn after a forest fire (Wildfire; the stages of a
burn in content/resources/soil): the ground plants' sprites (8x24 a frame, two frames each, in
sprites/plants/) of morels (a honeycombed brown cone on a pale hollow stem, on an old burn) and
fireweed (a tall red stem with narrow willow leaves and a spike of pink-purple flowers, buds at
its top, on a burn that greens over), morels in the "Mushrooms" bundle (content/plants/mushrooms),
fireweed in the "Herbal tea" one (content/plants/herbal_tea), and the voxel model (a row of 16x16 slices) of fireweed
tea, a clay cup like the herbal teas'. Their icons are drawn in the items' style by
tools/art/make_icons.gd (tools/art/icons/icon_nature_art.gd). Run from the repo:
    python3 tools/art/plants/fireweed.py
Everything is written again; a picture named in the bundle's `hand` list is left as it is.
"""
import os
import sys

TOOLS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, TOOLS)
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(TOOLS, "art"))
import make_plant_art as art  # noqa: E402
import herbal_tea  # noqa: E402
import hand_art  # noqa: E402

TEA = os.path.join(TOOLS, "..", "content", "plants", "herbal_tea")

art.PAL.update({
    "1": (70, 48, 30, 255),  # morel cap, the pits' shade
    "2": (128, 94, 56, 255),  # its ridges
    "3": (176, 140, 88, 255),  # the ridges' light
    "4": (222, 208, 176, 255),  # morel stem, pale
    "5": (168, 150, 120, 255),  # its shade
    "6": (184, 66, 132, 255),  # fireweed flower, pink purple
    "7": (232, 128, 184, 255),  # its light
    "8": (120, 44, 84, 255),  # a bud, dark
    "9": (128, 58, 52, 255),  # fireweed stem, red brown
    "0": (62, 104, 50, 255),  # its narrow leaf
    "+": (104, 148, 72, 255),  # the leaf's lit side
})

# Morels: one tall cone, then a pair, a small and a bigger one.
MOREL = [
    art.low("...3....", "..323...", "..2131..", ".231231.", ".213121.", ".132131.", ".212312.", "..2121..",
            "..4445..", "..4445..", ".44455.."),
    art.low("........", "........", ".....3..", "....323.", "..3.213.", ".323132.", ".213212.", ".132.4..",
            ".212445.", "..4.445.", ".445445."),
]

# Fireweed: a red stem, narrow leaves all the way up, the spike of flowers, buds at its tip.
FIREWEED = [
    art.low("...8....", "...7....", "..878...", "..767...", ".7696...", "..697...", ".67967..", "..696...",
            ".6.9.6..", "...9....", "+..9..0.", ".+.9.0..", "..+90...", "0..9..+.", ".0.9+...", "..+9.0..",
            "...9....", "..09....", "...9...."),
    art.low("....8...", "....7...", "...878..", "...767..", "8.6967..", "7..696..", "76.9.67.", "69.9....",
            "96..9...", "9..+9.0.", "9...90..", "9+.09...", ".9..9.+.", "09.+9...", ".9+.9.0.", "..9.9...",
            "..990...", "...9...."),
]


def main():
    for name, frames, bundle in (("morel", MOREL, "mushrooms"), ("fireweed", FIREWEED, "herbal_tea")):
        for rows in frames:
            for i, row in enumerate(rows):
                assert len(row) == 8, (name, i, row)
        art.sprite(name, frames, bundle)
    img = herbal_tea.cup((176, 92, 60, 255), (236, 170, 120, 255))
    path = os.path.join(TEA, "models", "fireweed_tea.png")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    hand_art.save(img, path)
    print(os.path.relpath(path))


if __name__ == "__main__":
    main()
