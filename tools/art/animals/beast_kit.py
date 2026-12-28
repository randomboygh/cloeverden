"""How a beast of beasts.py is put together from its parts and drawn.

A part is (column, row, rows of letters), a dot being nothing. The parts are fur alone: a dark outline goes round the whole
beast, and one more between a near leg and what stands behind it, so no part is drawn with an edge of its own.
"""
from math import cos, hypot, radians, sin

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


def drawn(back, body, near, head):
    """The parts laid one over another with the outline: {(column, row): letter}."""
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


def turned(parts, degrees, pivot=None):
    """`parts` as one turned by `degrees` (over 0 the end ahead goes down) round `pivot`, by default the lowest left corner of
    them all, where a neck grows from the body: what lies between two drawn poses of a head, a neck or a shell."""
    cells = [{(x + i, y + j): c for j, r in enumerate(rows) for i, c in enumerate(r) if c != "."} for x, y, rows in parts]
    every = [at for own in cells for at in own]
    if pivot is None:
        low = max(y for _, y in every)
        pivot = min(x for x, y in every if y >= low - 1), low
    a = radians(degrees)
    far_off = 2 + int(max(hypot(x - pivot[0], y - pivot[1]) for x, y in every))
    out = []
    for own in cells:
        laid = {}
        for dy in range(-far_off, far_off + 1):
            for dx in range(-far_off, far_off + 1):
                # Where this pixel was before the turn.
                at = round(pivot[0] + dx * cos(a) + dy * sin(a)), round(pivot[1] - dx * sin(a) + dy * cos(a))
                if at in own:
                    laid[(pivot[0] + dx, pivot[1] + dy)] = own[at]
        out.append(as_part(laid))
    return out


def raised(parts, degrees):
    """A head hanging down to the ground, `parts`, that much higher: turned round its nape, the upper left corner of them."""
    left, top, _ = min(parts, key=lambda p: p[0])
    return turned(parts, -degrees, (left + 1, top + 1))


def as_part(cells):
    """The letters {(column, row): letter} as a part."""
    left, top, right, bottom = bounds([cells])
    return (left, top, ["".join(cells.get((x, y), ".") for x in range(left, right)) for y in range(top, bottom)])


def drawn_in(parts, rows, keeps):
    """A neck `rows` rows shorter: `parts` as one that much lower, what goes under its foot cut off, the first `keeps` rows whole."""
    foot = max(y + len(r) for _, y, r in parts)
    top = min(y for _, y, _ in parts)
    rows = min(rows, max(0, foot - top - keeps))
    return [(x, y + rows, r[: foot - rows - y]) for x, y, r in parts if r[: foot - rows - y]]


def clipped(parts, ground):
    """`parts` without the rows from `ground` on: the foot of a neck that sank with its body."""
    return [(x, y, rows[: ground - y]) for x, y, rows in parts if y < ground]


def squashed(cells, share, over=False):
    """The frame `cells` `share` as high on the same ground, its outline laid anew; `over`: upside down. A body rolling over."""
    _left, top, _right, low = bounds([cells])
    flesh = {at: c for at, c in cells.items() if c != "k"}
    tall = low - top - 2
    high = max(2, round(tall * share))
    out = {}
    for j in range(high):
        was = min(tall - 1, int((j + 0.5) * tall / high))
        row = top + 1 + (tall - 1 - was if over else was)
        out.update({(x, low - 1 - high + j): c for (x, y), c in flesh.items() if y == row})
    return drawn([as_part(out)], [], [], [])
