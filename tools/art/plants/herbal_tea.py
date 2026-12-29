#!/usr/bin/env python3
"""Draws the pictures of the "Herbal tea" bundle (content/plants/herbal_tea): the ground plants'
sprites (8x24 a frame, two frames each, in sprites/plants/) of wild thyme (a low cushion of tiny
grey-green leaves under pink-lilac flower heads, on dry meadows and stony slopes) and mint (upright
square stems with pairs of bright leaves and pale lilac spikes on top, by the water), and the voxel
models (a row of 16x16 slices) of the two teas, a clay cup like the primrose tea's. Their icons are
drawn in the items' style by tools/art/make_icons.gd (tools/art/icons/icon_nature_art.gd). Run from the repo:
    python3 tools/art/plants/herbal_tea.py
Everything is written again; a picture named in the bundle's `hand` list is left as it is.
"""
import os
import sys

from PIL import Image

TOOLS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, TOOLS)
sys.path.insert(0, os.path.join(TOOLS, "art"))
import make_plant_art as art  # noqa: E402
import hand_art  # noqa: E402

BUNDLE = os.path.join(TOOLS, "..", "content", "plants", "herbal_tea")

art.PAL.update({
    "1": (92, 112, 70, 255),  # thyme leaf, grey green
    "2": (128, 148, 92, 255),  # its lit side
    "3": (66, 80, 52, 255),  # its shade
    "4": (196, 110, 170, 255),  # thyme flower, pink lilac
    "5": (232, 160, 206, 255),  # its light
    "6": (110, 72, 60, 255),  # thyme's woody stem
    "7": (70, 150, 70, 255),  # mint leaf, bright green
    "8": (120, 196, 100, 255),  # its lit side
    "9": (44, 104, 52, 255),  # its shade
    "0": (186, 170, 222, 255),  # mint spike, pale lilac
    "+": (226, 216, 246, 255),  # its light
    "=": (84, 120, 64, 255),  # mint stem
})

# Wild thyme: a low creeping cushion, flower heads dotted over it.
THYME = [
    art.low("..5.....", ".545.5..", "..4.454.", ".21.242.", "2112121.", "1311132.", "33163113", ".3.6.3.."),
    art.low(".....5..", "..5.454.", ".454.4..", ".141212.", ".212114.", "21131121", "3313613.", "..6..3.."),
]

# Mint: two or three upright stems, pairs of leaves, a pale spike at the top of each.
MINT = [
    art.low("..+.....", "..0..+..", "..0..0..", "..=..0..", ".8=7.=..", ".7=9.=8.", "..=.87=9", "87=9.=..",
            ".9=..=..", "..=.7=8.", ".8=9.=..", "..=..=..", "..=.=...", "...=...."),
    art.low(".....+..", ".+...0..", ".0...0..", ".0..8=7.", ".=...=9.", "8=7..=..", "9=..7=8.", ".=8..=9.",
            ".=9.8=..", "..=7.=..", ".8=.=9..", "..=.=...", "...=...."),
]


def save(img, *path):
    path = os.path.join(BUNDLE, *path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    hand_art.save(img, path)
    print(os.path.relpath(path))


def cup(liquid, shine):
    """A clay cup of three slices, `liquid` in it with a glint of `shine`."""
    clay, rim = (150, 96, 60, 255), (190, 130, 80, 255)

    def paint(level, x, y):
        d = (x - 7.5) ** 2 + (y - 7.5) ** 2
        if level == 0:
            return clay if d <= 9 else None
        if d <= 6:
            if level == 2:
                return shine if (x, y) == (6, 6) else liquid
            return clay
        return rim if d <= 12 else None
    img = Image.new("RGBA", (48, 16), (0, 0, 0, 0))
    for level in range(3):
        for y in range(16):
            for x in range(16):
                c = paint(level, x, y)
                if c:
                    img.putpixel((level * 16 + x, y), c)
    return img


def main():
    for name, frames in (("thyme", THYME), ("mint", MINT)):
        for rows in frames:
            for i, row in enumerate(rows):
                assert len(row) == 8, (name, i, row)
        art.sprite(name, frames, "herbal_tea")
    save(cup((168, 70, 44, 255), (230, 150, 110, 255)), "models", "thyme_tea.png")
    save(cup((150, 170, 70, 255), (210, 230, 150, 255)), "models", "mint_tea.png")


if __name__ == "__main__":
    main()
