"""Draws the four floats a fishing rod may have (src/client/view/models/fishing_float.gd) into assets/fishing_float.png:
python3 -I -B tools/art/animals/fishing_float.py [another file]

LOOKS are the drawings, a letter a pixel (INK), as each lies on calm water: its first OVER rows are over the water. The sheet has
a row of cells WIDE by TALL for each look. Its cells go by how the float leans (LEANS: its top so many pixels aside, its foot a
little the other way), in each by how many rows deeper it is than when calm (DIPS), and in each of those two: what is over the
water, then what is under it, which the game draws dim. The water is WATER rows under a cell's top. The constants of
fishing_float.gd say the same: change both together.
"""
import os
import sys

from PIL import Image

WIDE, TALL = 12, 14
WATER = 9
OVER = 5
LEANS = range(-2, 3)
DIPS = range(-2, 9)
INK = {
    "k": (52, 40, 48), "b": (94, 58, 36), "B": (156, 102, 58), "c": (205, 154, 96),
    "R": (217, 41, 36), "r": (250, 112, 80), "D": (158, 24, 40),
    "W": (247, 244, 232), "G": (190, 200, 210), "g": (138, 158, 174), "o": (255, 170, 48),
}
LOOKS = [
    # Red over white.
    [".b.",
     "rRD",
     "RDD",
     "WWG",
     "WWG",
     "GGg",
     ".k."],
    # The same, round and larger.
    ["..b..",
     ".rRD.",
     "rRRRD",
     "WWWWG",
     ".WWG.",
     "..g..",
     "..k.."],
    # Striped, slender, with an orange tip.
    [".o.",
     ".k.",
     "rRD",
     "WWG",
     "RRD",
     ".W.",
     ".g."],
    # Of wood, with a red tip.
    [".r.",
     ".R.",
     "cBb",
     "cBb",
     "BBb",
     ".b.",
     ".k."],
]


def pixels(rows, lean, dip):
    """{(pixels right of its middle, rows down from the water's surface: 0 the first under it): colour}"""
    out = {}
    for j, row in enumerate(rows):
        up = OVER - 1 - j
        # Halves go the way it leans.
        aside = round(lean * up / (OVER - 1) + (0.001 if lean > 0 else -0.001))
        for i, letter in enumerate(row):
            if letter != ".":
                out[i - len(row) // 2 + aside, dip - up - 1] = INK[letter]
    return out


def sheet():
    cells = [(lean, dip, under) for lean in LEANS for dip in DIPS for under in (False, True)]
    image = Image.new("RGBA", (WIDE * len(cells), TALL * len(LOOKS)), (0, 0, 0, 0))
    for look, rows in enumerate(LOOKS):
        for n, (lean, dip, under) in enumerate(cells):
            for (x, y), colour in pixels(rows, lean, dip).items():
                x, down = x + WIDE // 2, y + WATER
                if (y >= 0) == under and 0 <= x < WIDE and 0 <= down < TALL:
                    image.putpixel((n * WIDE + x, look * TALL + down), colour + (255,))
    return image


if __name__ == "__main__":
    here = os.path.dirname(os.path.abspath(__file__))
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(here, "..", "..", "..", "assets", "fishing_float.png")
    image = sheet()
    image.save(out)
    print("%s: %d by %d" % (os.path.basename(out), *image.size))
