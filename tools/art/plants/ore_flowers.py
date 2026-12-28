#!/usr/bin/env python3
"""Draws the ground plants that grow only above ore veins (Grass: a custom plant's `over_ore`): the ground plants'
sprites (8x24 a frame, two frames each, in sprites/plants/) of copperwort, a low tuft of verdigris blue-green leaves
with small violet flowers, in the "Copper" bundle (content/materials/copper), rustwort, upright rust-red stems
with small yellow heads, in the "Iron" bundle (content/materials/iron), tinwort, slender grey-blue blades with white
stars ("Tin"), silverweed, a low rosette of silver leaves with small yellow flowers ("Silver"), and goldbloom, a leafy
bush of deep gold flowers ("Gold"). Run from the repo:
    python3 tools/art/plants/ore_flowers.py
Everything is written again; a picture named in the bundle's `hand` list is left as it is.
"""
import os
import sys

TOOLS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, TOOLS)
sys.path.insert(0, os.path.join(TOOLS, "art"))
import make_plant_art as art  # noqa: E402
import hand_art  # noqa: E402
from PIL import Image  # noqa: E402

MATERIALS = os.path.join(TOOLS, "..", "content", "materials")

PAL = {
    "1": (36, 84, 78, 255),  # copperwort leaf, dark
    "2": (62, 132, 116, 255),  # its leaf, verdigris
    "3": (118, 186, 158, 255),  # the leaf's lit side
    "4": (106, 80, 186, 255),  # its flower, violet
    "5": (172, 150, 236, 255),  # the flower's light
    "6": (98, 46, 30, 255),  # rustwort stem, dark rust
    "7": (150, 76, 38, 255),  # its stem and leaf, rust
    "8": (196, 116, 58, 255),  # the leaf's lit side
    "9": (226, 180, 52, 255),  # its flower head, yellow
    "0": (250, 226, 120, 255),  # the head's light
    "a": (56, 76, 100, 255),  # tinwort blade, slate blue in shade
    "b": (88, 116, 146, 255),  # its blade
    "c": (134, 164, 194, 255),  # the blade's lit side
    "d": (240, 244, 248, 255),  # its star flower, white
    "e": (96, 108, 104, 255),  # silverweed leaf in shade
    "f": (164, 176, 170, 255),  # its silvery leaf
    "g": (214, 222, 218, 255),  # the leaf's silver light
    "h": (238, 206, 64, 255),  # its small yellow flower
    "i": (54, 92, 40, 255),  # goldbloom leaf, dark green
    "j": (92, 134, 56, 255),  # its lit side
    "k": (214, 128, 28, 255),  # its flower, deep gold
    "l": (250, 196, 52, 255),  # the flower's gold
    "m": (255, 238, 150, 255),  # the flower's shine
}

# Copperwort: a low spreading tuft, small violet flowers above it.
COPPERWORT = [
    art.low(".5....5.", ".4..4.4.", "..2.5.2.", "3.2..2..", ".32.23.3", "2.3223.2", ".213312.", "21221312",
            ".112211."),
    art.low("...5....", "5..4..5.", "4.32..4.", ".2.3.22.", "..2232.3", "32.213.2", ".231122.", "1212.132",
            ".121121."),
]

# Rustwort: two or three upright rust stems, narrow leaves, small yellow heads at the tips.
RUSTWORT = [
    art.low("..0..0..", ".090.9..", "..7..70.", "..7.89..", ".87.7...", "..7.7.8.", "8.7.77..", ".77.7...",
            "..776...", "..7.7.8.", ".8776...", "..76....", "..66...."),
    art.low("...0....", "..090.0.", "...7.090", ".8.7..7.", "..77..7.", "...7.87.", ".0.78.7.", ".9.7..7.",
            ".7.77.6.", "..8776..", "..7.6...", "...76...", "...66..."),
]

# Tinwort: slender grey-blue blades in a fan, tiny white stars at a few tips.
TINWORT = [
    art.low(".d....d.", ".c..d.c.", ".b..c.b.", "..b.b.b.", "c.b.b.b.", ".bcb.bc.", "..bbcb..", ".abbba..",
            "..aba..."),
    art.low("..d.....", "..c..d..", "d.b..c..", "c.b.b..d", ".bb.b.c.", "..bcbbb.", ".cbbcb..", "..abba..",
            "..aaba.."),
]

# Silverweed: a low rosette of feathery silver leaves, two small yellow flowers on short stalks.
SILVERWEED = [
    art.low("..h..h..", ".hjh.h..", "..j..j..", "g.f.gf.g", "fgfefgf.", ".efgfef.", "egfefgfe", ".efeefe."),
    art.low("...h....", "..hjh.h.", "...j..j.", ".gf.fg..", "gfefgfeg", "efgfefg.", ".eeffee.", "..eee..."),
]

# Goldbloom: a round leafy bush with deep gold flowers, bright at their hearts.
GOLDBLOOM = [
    art.low(".lk..kl.", "kmlk.lmk", ".lk.j.k.", "..ijkl..", ".jikmlk.", "ji.ilkj.", ".ijiij.i", "iijjiji.",
            ".iiiji.."),
    art.low("..kl....", ".kmlklk.", "..lkmlk.", ".j.ijlk.", "lkjij..j", "mlkiijji", ".kijiij.", ".iijjii.",
            "..iiii.."),
]


def sprite(name, frames, bundle):
    img = Image.new("RGBA", (8 * len(frames), 24), (0, 0, 0, 0))
    for f, rows in enumerate(frames):
        assert len(rows) == 24, name
        for y, row in enumerate(rows):
            assert len(row) == 8, (name, y, row)
            for x, ch in enumerate(row):
                if ch != ".":
                    img.putpixel((f * 8 + x, y), PAL[ch])
    path = os.path.join(MATERIALS, bundle, "sprites", "plants", name + ".png")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    hand_art.save(img, path)
    print(os.path.relpath(path))


def main():
    sprite("copperwort", COPPERWORT, "copper")
    sprite("rustwort", RUSTWORT, "iron")
    sprite("tinwort", TINWORT, "tin")
    sprite("silverweed", SILVERWEED, "silver")
    sprite("goldbloom", GOLDBLOOM, "gold")


if __name__ == "__main__":
    main()
