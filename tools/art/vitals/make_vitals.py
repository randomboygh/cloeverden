#!/usr/bin/env python3
"""Draws assets/ui/state_panel.png, the pictures of the state's panel (src/client/ui/hud/vitals_panel.gd): the first row holds
PICTURES (a cell of CELL each, the picture in its top left corner), the second the digits 0..9 of the game's font, white,
DIGIT wide and tall with their outline. A picture is letters, a letter a ramp (dark, middle, light): what has nothing
under it is dark, what has nothing over it light; round it a dark outline.

    python3 tools/art/vitals/make_vitals.py
"""

import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
CELL = 18
DIGIT = 10
LINE = "#0f0a06"
RED = ("#8c2230", "#d8434a", "#ff8d7e")
ORANGE = ("#8f4f1f", "#e09040", "#ffcb80")
BLUE = ("#2c5a94", "#5aa2e2", "#aee0ff")
PLAIN_DARK = ("#3a2c28",) * 3
WHITE = ("#ffffff",) * 3
INKS = {
    "r": RED,
    "y": ("#4a7d35", "#83c25a", "#c4ec8e"),
    "a": ("#8a4522", "#cf7a3c", "#f2b070"),
    "b": ("#b8a88a", "#f3e7cc", "#ffffff"),
    "s": ("#35639c", "#6ba4dc", "#a9d6f8"),
    "u": ("#a9e2ff", "#c9efff", "#eafaff"),
    "n": ("#574a8c", "#9a88dc", "#d4c8ff"),
    "g": ("#a89878", "#d8caa8", "#f3e7cc"),
    "d": ("#4d6a86", "#9dbfd8", "#e4f6ff"),
    "c": ("#c9f3ff",) * 3,
    "o": ("#2f6f88",) * 3,
    "i": ("#59aeca",) * 3,
    "e": PLAIN_DARK,
    "t": ORANGE,
    "p": ("#7a4526", "#b06f3e", "#dba066"),
    "m": ("#33231c", "#4a352b", "#6b5040"),
    "w": WHITE,
}
ART = {
    "heart": [
        "..rrrr...rrrr..",
        ".rrrrrr.rrrrrr.",
        "rrwwrrrrrrrrrrr",
        "rrwrrrrrrrrrrrr",
        "rrrrrrrrrrrrrrr",
        "rrrrrrrrrrrrrrr",
        ".rrrrrrrrrrrrr.",
        "..rrrrrrrrrrr..",
        "...rrrrrrrrr...",
        "....rrrrrrr....",
        ".....rrrrr.....",
        "......rrr......",
        ".......r.......",
    ],
    "bolt": [
        ".....yyyy",
        "....yyyy.",
        "...yyyy..",
        "..yyyy...",
        ".yyyyyyyy",
        ".yyyyyyy.",
        "...yyyy..",
        "...yyy...",
        "..yyy....",
        "..yy.....",
        "..y......",
    ],
    "satiety": [
        "......aaaa..",
        "....aaaaaaa.",
        "...aawaaaaaa",
        "...awaaaaaaa",
        "...aaaaaaaaa",
        "...aaaaaaaa.",
        "...aaaaaaa..",
        "..baaaaa....",
        ".bb.........",
        "bbb.........",
        "bbbb........",
        ".bb.........",
    ],
    "water": [
        ".ssssssss...",
        "suuuuuuuus..",
        "ssuuuuuusss.",
        "ssssssssss.s",
        "sswsssssss.s",
        "sswsssssss.s",
        "ssssssssss.s",
        "sssssssssss.",
        "ssssssssss..",
        ".ssssssss...",
    ],
    "energy": [
        "....nnn....",
        "..nnnn.....",
        ".nnnn......",
        ".nnn.......",
        "nnnn.......",
        "nnnn.......",
        "nnnnn....n.",
        ".nnnnnnnnn.",
        ".nnnnnnnn..",
        "...nnnnn...",
    ],
    "warmth": [
        "..ggg..",
        ".gewg..",
        ".gewg..",
        ".getg..",
        ".getg..",
        ".getg..",
        "gettgg.",
        "gttttg.",
        "gtwttg.",
        "gttttg.",
        ".gggg..",
    ],
    "shield": [
        "....d....",
        ".dddddd..",
        "ddwwddddd",
        "ddwdddddd",
        "ddddddddd",
        "ddddddddd",
        "ddddddddd",
        ".ddddddd.",
        ".ddddddd.",
        "..ddddd..",
        "...ddd...",
        "....d....",
    ],
    "air": [
        "...cccc...",
        "..coooic..",
        ".coooooic.",
        "cowwooooic",
        "cowoooooic",
        "coooooooic",
        "coooooooic",
        ".coooooic.",
        "..ciiic...",
        "...cccc...",
    ],
    "steed": [
        "......p....",
        ".....ppp...",
        "...ppppmm..",
        "..ppeppmmm.",
        ".ppppppmmm.",
        "pppppppmmm.",
        "epppppppmmm",
        ".ppp.pppmmm",
        ".....ppppmm",
        "....pppppmm",
        "....pppppp.",
        "...ppppppp.",
    ],
}
# The pictures in their order in the row: the art, and the letters drawn in another ramp.
PICTURES = [
    ("heart", {}),
    ("bolt", {}),
    ("bolt", {"y": ("#8a4a1c", "#e08a35", "#ffc774")}),
    ("air", {}),
    ("shield", {}),
    ("satiety", {}),
    ("water", {}),
    ("warmth", {}),
    ("warmth", {"t": BLUE}),
    ("warmth", {"t": RED}),
    ("energy", {}),
    ("steed", {}),
]
AROUND = ((1, 0), (-1, 0), (0, 1), (0, -1))


def picture(name, other):
    rows = ART[name]
    wide, tall = max(map(len, rows)), len(rows)
    inks = {**INKS, **other}

    def at(x, y):
        return rows[y][x] if 0 <= y < tall and 0 <= x < len(rows[y]) else "."

    img = Image.new("RGBA", (wide + 2, tall + 2))
    for y in range(-1, tall + 1):
        for x in range(-1, wide + 1):
            c = at(x, y)
            if c == ".":
                if any(at(x + dx, y + dy) != "." for dx, dy in AROUND):
                    img.putpixel((x + 1, y + 1), rgba(LINE))
                continue
            tone = 1
            if at(x, y + 1) == "." or at(x + 1, y) == "." and at(x + 1, y + 1) == ".":
                tone = 0
            elif at(x, y - 1) == "." or at(x - 1, y) == "." and y < tall // 2:
                tone = 2
            img.putpixel((x + 1, y + 1), rgba(inks[c][tone]))
    return img


def digit(n, font):
    mask = Image.new("1", (DIGIT, DIGIT))
    ImageDraw.Draw(mask).text((1, 1), str(n), font=font, fill=1)
    img = Image.new("RGBA", (DIGIT, DIGIT))
    for y in range(DIGIT):
        for x in range(DIGIT):
            if mask.getpixel((x, y)):
                img.putpixel((x, y), (255, 255, 255, 255))
            elif any(
                0 <= x - dx < DIGIT and 0 <= y - dy < DIGIT and mask.getpixel((x - dx, y - dy))
                for dx, dy in AROUND + ((1, 1), (-1, 1))
            ):
                img.putpixel((x, y), rgba(LINE))
    return img


def rgba(colour):
    return tuple(int(colour[i : i + 2], 16) for i in (1, 3, 5)) + (255,)


def main():
    sheet = Image.new("RGBA", (CELL * len(PICTURES), CELL + DIGIT))
    for i, (name, other) in enumerate(PICTURES):
        sheet.paste(picture(name, other), (i * CELL, 0))
    font = ImageFont.truetype(os.path.join(ROOT, "assets/fonts/PressStart2P.ttf"), 8)
    for n in range(10):
        sheet.paste(digit(n, font), (n * DIGIT, CELL))
    sheet.save(os.path.join(ROOT, "assets/ui/state_panel.png"), optimize=True)


if __name__ == "__main__":
    main()
