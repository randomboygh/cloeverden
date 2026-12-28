"""The kit the animals are put together with: parts of letters laid one over another, a dark pixel round the whole beast.

A part is (column, row, rows of letters), "." empty; a letter is an ink of the animal's palette (inks.py). A frame is
{(column, row): letter}.
"""
from beast_kit import clipped, drawn_in, halved as half, mirrored, moved, part, raised, rows_of as rows, turned  # noqa: F401 (the others take them from here)

OUTLINE = "k"


def recoloured(p, inks):
    """The part with some of its letters changed for others."""
    return p[0], p[1], ["".join(inks.get(letter, letter) for letter in row) for row in p[2]]


def spotted(p, patches, inks):
    """The part with its letters changed where the map `patches` has a #."""
    if not patches:
        return p
    where = rows(patches)
    marked = lambda i, j: j < len(where) and i < len(where[j]) and where[j][i] == "#"
    return p[0], p[1], ["".join(inks.get(c, c) if marked(i, j) else c for i, c in enumerate(row)) for j, row in enumerate(p[2])]


def around(cell):
    x, y = cell
    return (x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)


def frame(back, body, near, head, bare=""):
    """The frame of parts laid in this order: the far legs and the tail, the body, the near legs (with a dark edge over what
    lies behind the body, so that they stand out from the far ones), the head; round the whole a dark pixel, but not round the
    letters `bare` (a bird's thin legs)."""
    cells = {}
    behind = set()

    def lay(p, edged=()):
        x, y, drawn = p
        own = {(x + i, y + j): c for j, row in enumerate(drawn) for i, c in enumerate(row) if c != "."}
        for cell in own:
            for beside in around(cell):
                if beside in edged and beside not in own:
                    cells[beside] = OUTLINE
        cells.update(own)
        return set(own)

    for p in back:
        behind |= lay(p)
    for p in body:
        behind -= lay(p)
    for p in near:
        lay(p, behind)
    for p in head:
        lay(p)
    return outlined(cells, bare)


def outlined(cells, bare=""):
    out = dict(cells)
    for cell, letter in cells.items():
        if letter not in bare:
            for beside in around(cell):
                out.setdefault(beside, OUTLINE)
    return out
