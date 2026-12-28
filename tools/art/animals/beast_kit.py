"""How a beast of beasts.py is put together from its parts and drawn.

A part is (column, row, rows of letters), a dot being nothing. The parts are fur alone: a dark outline goes round the whole
beast, and one more between a near leg and what stands behind it, so no part is drawn with an edge of its own.
"""
from PIL import Image

# What a leg of the far side is drawn with: each letter a tone darker.
DARKER = {"s": "m", "l": "m", "m": "d", "d": "D", "w": "v", "v": "V", "c": "C", "o": "O", "h": "H"}
AROUND = ((1, 0), (-1, 0), (0, 1), (0, -1))


def rows_of(text):
    rows = text.strip("\n").split("\n")
    wide = max(map(len, rows))
    return [r.rstrip().ljust(wide, ".") for r in rows]


def part(x, y, text):
    return (x, y, rows_of(text))


def halved(x, y, text):
    """A part alike on both sides: its left half is given, the middle column last."""
    return (x, y, [r + r[:-1][::-1] for r in rows_of(text)])


def moved(p, dx=0, dy=0):
    return (p[0] + dx, p[1] + dy, p[2])


def far(p, dx=0, dy=0):
    """The leg of the far side beside `p`, the near one."""
    return (p[0] + dx, p[1] + dy, ["".join(DARKER.get(c, c) for c in r) for r in p[2]])


def mirrored(p, wide):
    """Part `p` on the other side of a beast `wide` columns across."""
    return (wide - p[0] - len(p[2][0]), p[1], [r[::-1] for r in p[2]])


def drawn(back, body, near, head, arms=()):
    """The parts laid one over another with the outline: {(column, row): letter}. `arms`: laid last, outlined over what is behind."""
    cells = {}

    def lay(p, over=()):
        x, y, rows = p
        own = {(x + i, y + j): c for j, r in enumerate(rows) for i, c in enumerate(r) if c != "."}
        for a, b in own:
            for i, j in AROUND:
                at = (a + i, b + j)
                if at in over and at not in own:
                    cells[at] = "k"
        cells.update(own)
        return set(own)

    behind = set()
    for p in back:
        behind |= lay(p)
    for p in body:
        behind -= lay(p)
    for p in near:
        lay(p, behind)
    for p in head:
        lay(p)
    for p in arms:
        lay(p, set(cells))
    for a, b in list(cells):
        for i, j in AROUND:
            cells.setdefault((a + i, b + j), "k")
    return cells


def bounds(frames):
    """Left, top, right and bottom of all `frames` together, the last two just past them."""
    xs = [x for f in frames for x, _ in f]
    ys = [y for f in frames for _, y in f]
    return min(xs), min(ys), max(xs) + 1, max(ys) + 1


def picture(cells, palette, box):
    """`cells` drawn in the colours of `palette`, cut to `box` (as bounds gives it)."""
    left, top, right, bottom = box
    img = Image.new("RGBA", (right - left, bottom - top), (0, 0, 0, 0))
    for (x, y), c in cells.items():
        assert left <= x < right and top <= y < bottom, "cut by the cell"
        h = palette[c]
        img.putpixel((x - left, y - top), (int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16), 255))
    return img
