#!/usr/bin/env python3
"""Draws the weeds that come up by themselves on beds (ideas 2г item 33, ActionsFarm, a plant of kind `weed`):
one sprite of three frames 8x24, a stage each, drawn as a few cards between a bed's crop rows (Foliage._weeds):
a sprout (two seed leaves), a rosette of jagged leaves flat on the ground (a dandelion's), and the grown weed, lower
than a ripe crop (it must not hide it), with toothed leaves on two stalks and two yellow heads. Its colour is a yellower, paler green than the
crops' so it reads apart from them. Lit from the upper left. The item `weeds` (what weeding gives) has its icon in
tools/art/icons/icon_nature_art.gd. Run from the repo:
    python3 tools/art/plants/weeds.py
Everything is written again; a picture named in the bundle's `hand` list is left as it is.
"""
import os
import sys

from PIL import Image

TOOLS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, TOOLS)
import hand_art  # noqa: E402

PLANTS = os.path.join(TOOLS, "..", "content", "plants")

PAL = {
    "d": (70, 104, 34, 255),  # leaf in shade
    "w": (108, 146, 46, 255),  # leaf
    "W": (156, 188, 74, 255),  # its lit side
    "s": (96, 122, 48, 255),  # stalk
    "y": (232, 196, 40, 255),  # yellow head
    "Y": (252, 236, 120, 255),  # its lit petals
    "o": (184, 132, 28, 255),  # its shade
}


def low(*rows):
    """A frame of the rows given, set on the ground (padded on top to 24 rows)."""
    return ["........"] * (24 - len(rows)) + list(rows)


FRAMES = [
    # A sprout: two seed leaves on a short stem.
    low("........", ".WW.ww..", "..Wsw...", "...s....", "...s...."),
    # A rosette of jagged leaves spread low.
    low("...W....", ".W.Ww.w.", "WWw.wdww", ".wWwswd.", "wdwWswdw", ".ddwsdd."),
    # Grown: toothed leaves up a stalk, two yellow heads, the rosette under it.
    low(".Y....Y.", "YyY.yYy.", ".o...o..", ".s.W.s..", "Ws.ws.w.", ".swWsd..", "WWwswdww", ".wWwswd.",
        "wdwWswdw", ".ddwsdd."),
]


def main():
    img = Image.new("RGBA", (8 * len(FRAMES), 24), (0, 0, 0, 0))
    for f, rows in enumerate(FRAMES):
        assert len(rows) == 24
        for y, row in enumerate(rows):
            assert len(row) == 8, (f, y, row)
            for x, ch in enumerate(row):
                if ch != ".":
                    img.putpixel((f * 8 + x, y), PAL[ch])
    path = os.path.join(PLANTS, "weeds", "sprites", "plants", "weeds.png")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    hand_art.save(img, path)
    print(path)


if __name__ == "__main__":
    main()
