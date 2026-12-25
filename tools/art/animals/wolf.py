"""The wolf, drawn by hand from nothing (2026-12-23) to stand beside the hens: its coats and the kit its frames are put
together with. The frames are in wolf_side.py, wolf_front.py and wolf_back.py, the sheet is written by write_wolf.py.

A frame is a canvas of W by H letters. The wolf on it is put together from parts, each a few rows of letters with a place
of its own on the standing wolf (its ears' tips are row 0, its paws row 17): the legs of the far side, the tail and the
body, the legs of the near side, the head. The parts are fur alone. A dark outline goes round the whole wolf, and one more
between a near leg and the far one it passes over, so nothing is drawn with an edge of its own.
"""
from PIL import Image

W, H = 44, 30
# Where the parts' column 0 and row 0 fall on the canvas, and the canvas's row the paws stand on (the outline under them is
# the next one).
OX, OY = 9, 10
GROUND = OY + 17
# The columns the views from the front and the back, 13 wide, are moved by to stand in the middle of the canvas.
MIDDLE = 6

# The letters: k the outline; D d m l w the fur from the dark back to the light belly; o O the warm tan of the muzzle, the
# brow and the ears' insides, lit and in the shade; y the eye; n the nose and the shut eye; p P the tongue and the mouth; t the
# teeth; W the brightest fur. The coats by the names they have in the wolf's creatures.yaml (`breeds`).
COATS = {
    "grey": {"k": "#17151a", "D": "#373a45", "d": "#5a5f6b", "m": "#8b8f97", "l": "#bab9b3", "w": "#ece6d6", "W": "#ffffff",
             "o": "#bd8f60", "O": "#85684f", "y": "#f5b52e", "n": "#0b0a0e", "p": "#d65a54", "P": "#8f2f35", "t": "#ffffff"},
    "black": {"k": "#0f0e13", "D": "#1f2027", "d": "#31333d", "m": "#4a4d59", "l": "#686b76", "w": "#9a9a9e", "W": "#c8c8ca",
              "o": "#5a4a44", "O": "#3d3331", "y": "#f5b52e", "n": "#0b0a0e", "p": "#d65a54", "P": "#8f2f35", "t": "#ffffff"},
    "brown": {"k": "#1a1412", "D": "#41302a", "d": "#6b4d3a", "m": "#a07a55", "l": "#c9a97f", "w": "#efe0c4", "W": "#ffffff",
              "o": "#cf8f4f", "O": "#8f5f3a", "y": "#f5c33e", "n": "#0b0a0e", "p": "#d65a54", "P": "#8f2f35", "t": "#ffffff"},
    "white": {"k": "#2c2a30", "D": "#b3b1ad", "d": "#cfccc4", "m": "#e2dfd6", "l": "#f0ede5", "w": "#ffffff", "W": "#ffffff",
              "o": "#d8bd96", "O": "#b59a78", "y": "#e8a020", "n": "#0b0a0e", "p": "#d65a54", "P": "#8f2f35", "t": "#ffffff"},
}
# The fur of the legs of the far side, in the body's shade.
SHADE = {"m": "d", "l": "d", "d": "D", "w": "m", "W": "m", "o": "d"}


def rows(text):
    """The rows of letters of a drawing, all as long as the longest; a dot is nothing."""
    out = text.strip("\n").split("\n")
    wide = max(len(r) for r in out)
    return [r.ljust(wide, ".") for r in out]


def part(x, y, text):
    """A part: its rows of letters (or their text) with the column and the row they are laid at."""
    return x, y, rows(text) if isinstance(text, str) else text


def moved(p, dx=0, dy=0):
    return p[0] + dx, p[1] + dy, p[2]


def mirrored(p, wide):
    """The part on the other side of a view `wide` columns across."""
    x, y, r = p
    return wide - x - len(r[0]), y, [s[::-1] for s in r]


def shaded(p, dx=0, dy=0):
    """A near leg as the far one, `dx` columns on."""
    return p[0] + dx, p[1] + dy, ["".join(SHADE.get(c, c) for c in r) for r in p[2]]


def blank():
    return [["."] * W for _ in range(H)]


def lay(canvas, p, over=()):
    """Lays the part on the canvas, with a dark edge where it goes over the cells `over` of another; its own cells."""
    x, y, r = p
    cells = {}
    for j, row in enumerate(r):
        for i, c in enumerate(row):
            if c != "." and 0 <= x + i + OX < W and 0 <= y + j + OY < H:
                cells[x + i + OX, y + j + OY] = c
    if over:
        for a, b in cells:
            for q in ((a + 1, b), (a - 1, b), (a, b + 1), (a, b - 1)):
                if q in over and q not in cells:
                    canvas[q[1]][q[0]] = "k"
    for (a, b), c in cells.items():
        canvas[b][a] = c
    return set(cells)


def outlined(canvas):
    """The canvas with a dark pixel at every empty one beside the wolf."""
    out = [r[:] for r in canvas]
    for y in range(H):
        for x in range(W):
            if canvas[y][x] == "." and any(0 <= a < W and 0 <= b < H and canvas[b][a] != "."
                                           for a, b in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))):
                out[y][x] = "k"
    return out


def frame(far, body, near, head, front=(), x=0):
    """A frame of parts laid one over another, all `x` columns on: the far legs, the tail and the body, the near legs, what
    passes in front of them with an edge round it (`front`), the head."""
    canvas = blank()
    behind = set()
    for p in far:
        behind |= lay(canvas, moved(p, x))
    for p in body:
        lay(canvas, moved(p, x))
    legs = set()
    for p in near:
        legs |= lay(canvas, moved(p, x), behind)
    for p in front:
        lay(canvas, moved(p, x), legs | behind)
    for p in head:
        lay(canvas, moved(p, x))
    return outlined(canvas)


def picture(canvas, coat):
    """The frame as a picture in the coat of that name."""
    pal = {c: tuple(int(v[i:i + 2], 16) for i in (1, 3, 5)) + (255,) for c, v in COATS[coat].items()}
    im = Image.new("RGBA", (W, H))
    im.putdata([pal.get(c, (0, 0, 0, 0)) for r in canvas for c in r])
    return im
