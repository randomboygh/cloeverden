"""The kit the birds of the flocks are put together with on the ground (goose.py, crane.py, swan.py): parts of letters laid
on a page, a dark pixel round the whole bird but for its legs; and the tones both they and the birds in the air
(flight_view.py) are coloured in."""
from PIL import Image

# The game's sun lights a picture by about a third: its tones are laid so much darker. The outline and the eye keep theirs,
# the beak and the legs most of it.
SHADE = 0.8
OWN = {"k": 1.0, "e": 1.0, "o": 0.9, "O": 0.9, "r": 0.9, "R": 0.9}
# The legs: no outline goes round them.
LEGS = "rR"


def tone(colour, letter):
    k = OWN.get(letter, SHADE)
    return tuple(round(int(colour[i:i + 2], 16) * k) for i in (1, 3, 5)) + (255,)


def rows(text):
    r = text.strip("\n").split("\n")
    w = max(map(len, r))
    return [x.ljust(w, ".") for x in r]


def mir(half):
    """The whole of a bird seen from its front or its back, of its left half with the middle column."""
    return [r + r[-2::-1] for r in half]


class Page:
    """A frame `w` by `h`; the parts are laid `top` rows lower than they are told."""

    def __init__(self, w, h, top=0):
        self.w, self.h, self.top = w, h, top
        self.cells = [["."] * w for _ in range(h)]

    def lay(self, x, y, part):
        for j, r in enumerate(part, y + self.top):
            for i, letter in enumerate(r, x):
                if letter != "." and 0 <= j < self.h and 0 <= i < self.w:
                    self.cells[j][i] = letter
        return self

    def edge(self):
        """The dark pixel round all that is laid."""
        out = [r[:] for r in self.cells]
        for y in range(self.h):
            for x in range(self.w):
                beside = ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))
                if self.cells[y][x] == "." and any(self._body(a, b) for a, b in beside):
                    out[y][x] = "k"
        self.cells = out
        return self

    def _body(self, x, y):
        return 0 <= x < self.w and 0 <= y < self.h and self.cells[y][x] not in "." + LEGS

    def flip(self):
        self.cells = [r[::-1] for r in self.cells]
        return self

    def picture(self, palette):
        im = Image.new("RGBA", (self.w, self.h))
        im.putdata([(0, 0, 0, 0) if c == "." else tone(palette[c], c) for r in self.cells for c in r])
        return im


def sheet(table, palette):
    """The pages of `table` (its rows) side by side."""
    w, h = table[0][0].w, table[0][0].h
    im = Image.new("RGBA", (w * len(table[0]), h * len(table)))
    for j, row in enumerate(table):
        for i, page in enumerate(row):
            im.paste(page.picture(palette), (i * w, j * h))
    return im
