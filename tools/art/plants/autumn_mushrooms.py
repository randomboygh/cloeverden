#!/usr/bin/env python3
"""Draws the ground plants' sprites (8x24 a frame, two frames each, in sprites/plants/) of the autumn
mushrooms of the "Mushrooms" bundle (content/plants/mushrooms), which come up in a wave in autumn
(Plants `autumn`): honey fungus (a crowd of small honey caps on thin stems, against stumps and trunks),
porcini (a brown bun cap on a fat pale stem), chanterelles (yellow funnels with wavy rims) and fly
agaric (a red cap with white flecks, a skirt on its white stem). Their icons are drawn in the items'
style by tools/make_icons.gd (tools/art/icon_nature_art.gd). Run from the repo:
    python3 tools/art/plants/autumn_mushrooms.py
Everything is written again; a picture named in the bundle's `hand` list is left as it is.
"""
import os
import sys

TOOLS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, TOOLS)
import make_plant_art as art  # noqa: E402

art.PAL.update({
    "1": (122, 74, 34, 255),  # honey fungus cap, its dark middle
    "2": (190, 132, 60, 255),  # the cap, honey brown
    "3": (230, 186, 104, 255),  # its lit rim
    "4": (226, 212, 172, 255),  # its stem, pale
    "5": (156, 132, 92, 255),  # the stem's shade
    "6": (92, 54, 28, 255),  # porcini cap, its shade
    "7": (142, 88, 46, 255),  # the cap, chestnut
    "8": (186, 128, 70, 255),  # its light
    "9": (222, 202, 140, 255),  # the cap's underside, cream
    "0": (240, 232, 212, 255),  # porcini stem, white
    "+": (186, 172, 140, 255),  # its shade
    "a": (232, 156, 36, 255),  # chanterelle, egg yellow
    "b": (252, 202, 84, 255),  # its light
    "e": (184, 110, 20, 255),  # its shade, the ridges under the rim
    "h": (204, 40, 30, 255),  # fly agaric cap, red
    "i": (240, 86, 58, 255),  # its light
    "j": (132, 22, 22, 255),  # its shade
    "w": (250, 246, 236, 255),  # its white flecks, the stem, the skirt
    "x": (188, 178, 158, 255),  # the stem's shade
    "y": (226, 218, 196, 255),  # the gills under the cap
})

low = art.low

# Honey fungus: a crowd of small caps on long thin stems out of one foot, then a smaller crowd.
HONEY = [
    low("..32....", ".3221.3.", "..54.322", ".32.4.5.", "32214.4.", ".54.54..", "..5454..", "..5554.."),
    low("....32..", "...3221.", ".32.54..", "3221.4..", ".4..54..", ".54.4...", "..554..."),
]

# Porcini: a big bun cap on a fat stem, then a young one, its cap hardly wider than its stem.
PORCINI = [
    low("..7887..", ".778877.", "67777776", ".999999.", "..+00+..", ".+0000+.", ".+0000+.", "..+00+.."),
    low("...88...", "..7887..", "..9999..", "..+00+..", "..+00+..", "...00..."),
]

# Chanterelles: a pair of funnels with wavy rims, then one bigger.
CHANTERELLE = [
    low("bbbb....", "aeea.bb.", ".ee.bbbb", ".aa.aeea", ".aa..ee.", ".....aa."),
    low("..bbbb..", ".abbbba.", "..eaae..", "...ee...", "...aa..."),
]

# Fly agaric: an open cap over a skirted stem with a bulb at its foot, then a young round one.
FLY_AGARIC = [
    low("..iwii..", ".hiihwh.", "jhwhhhhj", ".yyyyyy.", "...ww...", "..xwwx..", "...ww...", "...ww...", "..xwwx.."),
    low("...ii...", "..hiwh..", "..jhhj..", "..ywwy..", "...ww...", "..xwwx.."),
]

def main():
    for name, frames in (("honey_fungus", HONEY), ("porcini", PORCINI), ("chanterelle", CHANTERELLE),
                         ("fly_agaric", FLY_AGARIC)):
        for rows in frames:
            for i, row in enumerate(rows):
                assert len(row) == 8, (name, i, row)
        art.sprite(name, frames, "mushrooms")


if __name__ == "__main__":
    main()
