#!/usr/bin/env python3
"""The cover pictures of the sample books every bookcase shows (the Library, backlog 2g item 27: the
`book_samples` of content/tools/books/data/items.yaml), each a 24x24 picture drawn by the shapes below and
written as Picture text (src/shared/game/people/picture.gd: the dyes by id, ";", a digit a point, "." bare page).
`python3 sample_books.py` prints each sample's `picture` line; paste them into items.yaml after a change.
`--png DIR` also writes each cover as a PNG (8x) to look at."""

import sys

DIGITS = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ-_"
N = 24

# The dyes' shades as a painter has them (light, middle, dark: the dye items' `paint`), for the PNG only.
PAINT = {
    "black": ["#585458", "#302c30", "#100e10"], "yellow": ["#fff080", "#f8d030", "#c89c10"],
    "violet": ["#b8a0f0", "#8868d8", "#5840a0"], "brown": ["#c08c58", "#8c5c30", "#5c3a1c"],
    "white": ["#ffffff", "#e4e4e0", "#c4c4bc"], "grey": ["#b4b4b4", "#888888", "#5c5c5c"],
    "green": ["#98d860", "#48a838", "#24702a"], "ochre": ["#ffb868", "#f08830", "#b85c18"],
    "red": ["#ff6858", "#e02c24", "#a01818"], "blue": ["#80b8f8", "#3878e0", "#1c40a0"],
}
BARE = "#e8dcc0"


class Cover:
    def __init__(self):
        self.p = [[None] * N for _ in range(N)]

    def put(self, x, y, c):
        if 0 <= x < N and 0 <= y < N:
            self.p[y][x] = c

    def rect(self, x0, y0, x1, y1, c):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.put(x, y, c)

    def frame(self, c, inset=0):
        for i in range(inset, N - inset):
            self.put(i, inset, c)
            self.put(i, N - 1 - inset, c)
            self.put(inset, i, c)
            self.put(N - 1 - inset, i, c)

    def rows(self, rows, x0, y0, keys):
        for dy, row in enumerate(rows):
            for dx, ch in enumerate(row):
                if ch in keys:
                    self.put(x0 + dx, y0 + dy, keys[ch])

    def text(self):
        dyes = []
        out = ""
        for row in self.p:
            for c in row:
                if c is None:
                    out += "."
                    continue
                dye, shade = c
                if dye not in dyes:
                    dyes.append(dye)
                out += DIGITS[1 + 3 * dyes.index(dye) + shade]
        return ",".join("plants:dye_" + d for d in dyes) + ";" + out


def paper():
    """How to make paper: a sheaf of fibre tied with cord beside a written sheet, a brown border."""
    c = Cover()
    c.frame(("brown", 1))
    c.frame(("ochre", 0), 1)
    # The sheaf of fibre: stalks with their heads splaying at the top, tied with a red cord.
    c.rows([
        "y.Y..y.",
        ".yY.yY.",
        "y.yYy.Y",
        ".o.o.o.",
        "..ooo..",
        "..o.o..",
        "..ooo..",
        "..ooo..",
        "..rrr..",
        "..ooo..",
        "..o.o..",
        ".o.o.o.",
        ".oo.oo.",
        "o.o.o.o",
    ], 2, 5, {"y": ("yellow", 0), "Y": ("ochre", 0), "o": ("ochre", 1), "r": ("red", 2)})
    # The sheet: white with written lines, its corner turned.
    c.rect(11, 4, 20, 19, ("white", 0))
    c.rect(12, 5, 20, 19, ("white", 0))
    for x in range(11, 21):
        c.put(x, 20, ("grey", 0))
    for y in range(5, 21):
        c.put(21, y, ("grey", 0))
    c.put(20, 4, None)
    c.put(19, 4, ("white", 1))
    c.put(20, 5, ("white", 1))
    for y, (a, b) in zip(range(7, 19, 2), [(12, 19), (12, 18), (12, 19), (12, 17), (12, 19), (12, 15)]):
        for x in range(a + 1, b + 1):
            c.put(x, y, ("black", 0) if (x + y) % 5 else None)
    return c


def fir():
    """The tale of the old fir: a big fir under the moon and stars, a house with a lit window in the snow."""
    c = Cover()
    c.rect(0, 0, N - 1, N - 1, ("blue", 2))
    for x, y in ((2, 2), (6, 5), (14, 1), (21, 9), (3, 10), (17, 6), (11, 3)):
        c.put(x, y, ("yellow", 0))
    # The moon.
    c.rows([".ww.", "wwwW", "wwWW", ".WW."], 18, 1, {"w": ("white", 0), "W": ("white", 1)})
    # The fir: five tiers, each hanging over the next, light on the left, its trunk.
    c.rows([
        "......y......",
        "......g......",
        ".....ggd.....",
        "....gggdd....",
        "...ggggddd...",
        ".....ggd.....",
        "....gggdd....",
        "...ggggddd...",
        "..gggggdddd..",
        "....gggdd....",
        "...ggggddd...",
        "..gggggdddd..",
        ".ggggggddddd.",
        "...ggggddd...",
        "..gggggdddd..",
        ".ggggggddddd.",
        "gggggggdddddd",
        "......o......",
        "......o......",
    ], 3, 3, {"y": ("yellow", 1), "g": ("green", 1), "d": ("green", 2), "o": ("brown", 1)})
    # The snow.
    c.rect(0, 21, N - 1, N - 1, ("white", 0))
    c.rect(0, 22, 5, 22, ("white", 1))
    c.rect(13, 23, 23, 23, ("white", 1))
    # The house: log walls, a red roof capped with snow, a lit window, smoke.
    c.rows([
        "....ww....",
        "...wwrr...",
        "..wwrrrr..",
        ".wrrrrrrr.",
        "rrrrrrrrrr",
        ".OOOOOOOO.",
        ".OooOOOOO.",
        ".OOOOOyYO.",
        ".OooOOYyO.",
        ".OOOOOOOO.",
    ], 14, 12, {"w": ("white", 0), "r": ("red", 2), "O": ("brown", 1), "o": ("brown", 2),
                "y": ("yellow", 0), "Y": ("yellow", 1)})
    c.rows([".g", "g.", ".g", "cc", "cc"], 20, 8, {"g": ("grey", 1), "c": ("grey", 2)})
    return c


def lake():
    """The way to the lake: a map in a brown frame, the lake, spruces, a dotted path to a red cross."""
    c = Cover()
    c.frame(("brown", 2))
    c.frame(("brown", 0), 1)
    c.rows([
        "...bbbbb...",
        "..bBBBBBbb.",
        ".bBBBnBBBBb",
        ".bBBBBBBBnb",
        "bBBnBBBBBBb",
        ".bBBBBBBBb.",
        "..bbBBBbb..",
        "....bbb....",
    ], 6, 3, {"b": ("blue", 0), "B": ("blue", 1), "n": ("blue", 2)})
    spruce = {"g": ("green", 1), "d": ("green", 2), "o": ("brown", 1)}
    for x, y in ((3, 4), (18, 3), (4, 12), (15, 13), (19, 17), (3, 18), (9, 17)):
        c.rows([".g.", "gdd", ".o."], x, y, spruce)
    path = [(11, 11), (11, 12), (12, 13), (12, 14), (13, 15), (13, 16), (14, 17), (15, 18), (16, 19)]
    for i, (x, y) in enumerate(path):
        if i % 3 != 2:
            c.put(x, y, ("brown", 1))
    c.rows(["r.r", ".r.", "r.r"], 17, 19, {"r": ("red", 1)})
    # A compass rose's north in the corner.
    c.rows([".k.", "kkk", ".k."], 19, 8, {"k": ("black", 1)})
    c.put(20, 7, ("red", 1))
    return c


COVERS = (("paper", paper), ("fir", fir), ("lake", lake))


def write_png(c, path):
    from PIL import Image
    img = Image.new("RGB", (N, N))
    for y in range(N):
        for x in range(N):
            v = c.p[y][x]
            img.putpixel((x, y), tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) if (h := (BARE if v is None else PAINT[v[0]][v[1]])) else 0)
    img.resize((N * 8, N * 8), Image.NEAREST).save(path)


if __name__ == "__main__":
    out = sys.argv[sys.argv.index("--png") + 1] if "--png" in sys.argv else ""
    for name, draw in COVERS:
        c = draw()
        print("%s: %s" % (name, c.text()))
        if out:
            write_png(c, "%s/%s.png" % (out, name))
