"""The cattle, drawn by hand from nothing (2026-12-23) to stand beside the hens and the wolf: the coats and the kit the frames
of the cow, the bull and the calf are put together with. The frames are in cattle_side.py, cattle_front.py, cattle_back.py and
calf.py, the maps of the coats' patches in cattle_spots.py, the sheets are written by write_cattle.py.

A frame is a canvas of W by H letters, put together from parts as the wolf's (wolf.py): the legs of the far side, the tail and
the body, the legs of the near side, the head; one dark outline goes round the whole beast. What is new is the coat: a part of
the body remembers where on the map of patches each of its cells lies, so a patch stays on its place as the body moves and one
drawing wears every coat.

The letters: 1 2 3 4 the body's fur from the lit back to the belly, s the back's rim; C c v and F f g the face, its sides and
its blaze; L l m the lower legs, H G the hooves; W w V the tail, t T its tuft; x the ears, y their insides; h j J the horns;
p P q r n the muzzle, u U the udder, z Z the open mouth and the tongue; e E the eye; i I the grass in its mouth; k the outline.
"""
from PIL import Image

W, H = 62, 42
# Where the parts' column 0 and row 0 fall on the canvas, and the canvas's row the hooves stand on (the outline under them is
# the next one).
OX, OY = 14, 16
GROUND = OY + 19


def rows(text):
    """The rows of letters of a drawing, all as long as the longest; a dot is nothing."""
    out = text.strip("\n").split("\n")
    wide = max(len(r) for r in out)
    return [r.ljust(wide, ".") for r in out]


class Part:
    """Rows of letters laid at a column and a row; `spots` names the map of the coat its cells lie on, `at` where on that map
    its first cell is."""

    def __init__(self, x, y, text, spots="", at=(0, 0)):
        self.x, self.y = x, y
        self.rows = rows(text) if isinstance(text, str) else text
        self.spots, self.at = spots, at

    def moved(self, dx=0, dy=0):
        return Part(self.x + dx, self.y + dy, self.rows, self.spots, self.at)

    def shaded(self, dx=0, dy=0):
        """A near leg as the far one, `dx` columns on."""
        dark = ["".join(SHADE.get(c, c) for c in r) for r in self.rows]
        return Part(self.x + dx, self.y + dy, dark, self.spots, self.at)

    def mirrored(self, wide):
        """The part on the other side of a view `wide` columns across."""
        return Part(wide - self.x - len(self.rows[0]), self.y, [s[::-1] for s in self.rows], self.spots, self.at)


# The legs of the far side, in the body's shade; the body's fur where the coat has a patch.
SHADE = {"1": "3", "2": "3", "3": "4", "L": "l", "l": "m", "H": "G", "s": "3"}
PATCH = {"1": "a", "s": "a", "2": "b", "3": "c", "4": "d"}


def lay(canvas, part, over=()):
    """Lays the part on the canvas, with a dark edge where it passes over the cells of `over`; returns the cells it took."""
    cells = {}
    for j, row in enumerate(part.rows):
        for i, c in enumerate(row):
            x, y = part.x + i + OX, part.y + j + OY
            if c != "." and 0 <= x < W and 0 <= y < H:
                cells[x, y] = (c, (part.spots, part.at[0] + i, part.at[1] + j) if part.spots else None)
    if over:
        for a, b in cells:
            for q in ((a + 1, b), (a - 1, b), (a, b + 1), (a, b - 1)):
                if q in over and q not in cells:
                    canvas[q[1]][q[0]] = ("k", None)
    for (a, b), c in cells.items():
        canvas[b][a] = c
    return set(cells)


def outlined(canvas):
    """The canvas with the dark line round all that is on it."""
    out = [r[:] for r in canvas]
    for y in range(H):
        for x in range(W):
            if canvas[y][x][0] == "." and any(0 <= a < W and 0 <= b < H and canvas[b][a][0] != "."
                                              for a, b in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))):
                out[y][x] = ("k", None)
    return out


def frame(far, body, near, head, x=0, y=0):
    """A frame of the parts in the order they are laid: the far legs, the tail and the body, the near legs, the head; all of
    them `x` columns and `y` rows on."""
    canvas = [[(".", None)] * W for _ in range(H)]
    behind = set()
    for p in far:
        behind |= lay(canvas, p.moved(x, y))
    for p in body:
        lay(canvas, p.moved(x, y))
    for p in near:
        lay(canvas, p.moved(x, y), behind)
    for p in head:
        lay(canvas, p.moved(x, y))
    return outlined(canvas)


# The muzzles, the horns and what every coat has.
PINK = {"p": "#efb3a4", "P": "#efb3a4", "q": "#d98f84", "r": "#ad625c", "n": "#5d2f35"}
DARK = {"p": "#e0cba9", "P": "#57464a", "q": "#c0a67f", "r": "#8f7a66", "n": "#120d10"}
GREYISH = {"p": "#8d7a7c", "P": "#6d5c60", "q": "#6d5c60", "r": "#4c4046", "n": "#141116"}
COMMON = {"h": "#f1e4c0", "j": "#cdb27c", "J": "#6e5a44", "i": "#7fae45", "I": "#567f35", "k": "#1b181d", "e": "#0d0b10",
          "E": "#ffffff", "H": "#3c333a", "G": "#262026", "u": "#efaa9e", "U": "#cc8078", "y": "#d9958a", "Z": "#9a4a4e",
          "z": "#5d2f35"}


def coat(body, patch, face, blaze, low, tail, tuft, muzzle, **more):
    """The inks of a coat: the body's four tones and those of its patches, three each of the face, the blaze, the lower legs
    and the tail, two of the tail's tuft."""
    inks = dict(COMMON)
    for letters, tones in (("1234", body), ("abcd", patch), ("Ccv", face), ("Ffg", blaze), ("Llm", low), ("tT", tuft),
                           ("WwV", tail)):
        inks.update(zip(letters, tones))
    inks.update(muzzle)
    inks.update({"s": body[0], "x": face[1]}, **more)
    return inks


WHITE = ["#fbf7ee", "#e9e3d8", "#c5bfba", "#97929a"]
BLACK = ["#4d4954", "#38353f", "#2a2730", "#1f1d25"]
RED = ["#bd6a40", "#a05231", "#7e3c26", "#5c2b1e"]
BROWN = ["#a5633c", "#8a4d30", "#693725", "#49271d"]
FAWN = ["#e8bd8f", "#d4a273", "#b38258", "#8a6043"]
NIGHT = ["#54443f", "#3d3130", "#2e2526", "#211a1c"]
STOCKINGS = [WHITE[0], "#d9d3c9", "#a39ea3"]
# The coats by the names they have in the cow's creatures.yaml (`breeds`).
COATS = {
    "wild": coat(BROWN, BROWN, BROWN[1:], BROWN, ["#4d2f27", "#3c241f", "#2c1a18"], ["#6d3a28", "#532d21", "#3f231c"],
                 ["#33201d", "#261817"], DARK),
    "pied": coat(WHITE, BLACK, BLACK, WHITE, STOCKINGS, [BLACK[0], BLACK[1], "#8d8890"], ["#e9e3d8", "#b9b3b0"], PINK),
    "red_pied": coat(WHITE, RED, RED, WHITE, STOCKINGS, [RED[0], RED[1], "#a99b96"], ["#e9e3d8", "#b9b3b0"], PINK),
    "fawn": coat(FAWN, FAWN, FAWN[1:], FAWN, FAWN[1:], FAWN[1:], ["#6b4837", "#4f352b"], DARK),
    "belted": coat(BLACK, WHITE, BLACK, BLACK, BLACK[1:], ["#5d5864", "#4a4651", "#201e26"], ["#5d5864", "#38353f"],
                   GREYISH),
}
# A bull wears the same but for the wild one, nearly black with a tan line down its back.
BULLS = dict(COATS)
BULLS["wild"] = coat(NIGHT, NIGHT, NIGHT, ["#6b4c3e", "#54443f", "#3d3130"], ["#2e2526", "#241c1e", "#1a1416"],
                     ["#54443f", "#3d3130", "#1a1416"], ["#241c1e", "#1a1416"], DARK, s="#a5704a")


def picture(canvas, inks, spots):
    """The frame in a coat: its inks and its maps of patches."""
    rgb = {c: tuple(int(v[i:i + 2], 16) for i in (1, 3, 5)) + (255,) for c, v in inks.items()}
    out = []
    for r in canvas:
        for c, at in r:
            if at and c in PATCH:
                m = spots.get(at[0], ())
                if 0 <= at[2] < len(m) and 0 <= at[1] < len(m[at[2]]) and m[at[2]][at[1]] == "#":
                    c = PATCH[c]
            out.append((0, 0, 0, 0) if c == "." else rgb[c])
    im = Image.new("RGBA", (W, H))
    im.putdata(out)
    return im
