"""The marks on beds, dug earth lying in furrows: ridges crumbled into the furrow beside, clods, pebbles, cracks across the
dry ridges, a worm's hole. Tops only (a bed's sides are the soil's): eight large and sixteen small.

A picture's rows meet the furrows' (world.gdshader lays its middle on a ridge): row y is on the tile's row y % 4, the ridge
lit first, the bottom of the furrow last."""
import math

from art import Art, GREY, blob, crack, pebble

# The tile's own rows (tools/art/things/texture_art.gd _bed): what a factor over them starts from.
ROWS = (1.12, 1.0, 0.82, 0.7)
CLOD = (1.3, 1.08, 0.78)


def loose(a, r, x, y, k=0.94):
    """A texel of a furrow crumbled in: loose soil of shade `k`, its ridge and its furrow gone."""
    a.set(x, y, k * r.choice((0.95, 1.0, 1.0, 1.05)) / ROWS[y % 4])


def crumbled(a, r, cx, cy, rx, ry, k=0.94, broken=0.3):
    """A patch of ridges trodden and crumbled in, its edge broken; crumbs lie lit on it, its lower side in shade."""
    m = blob(r, cx, cy, rx, ry, 0.1)
    for (x, y), d in m.items():
        if d < broken and r.random() < 0.45:
            continue
        loose(a, r, x, y, k)
        if r.random() < 0.09:
            a.mul(x, y, 1.18)


def gap(a, r, x, y, n):
    """A ridge broken for `n` texels: soil slid from it into its furrow (y the row of its lit edge)."""
    for i in range(n):
        end = min(i, n - 1 - i)
        a.mul(x + i, y, 0.88 if end else 0.94)
        a.mul(x + i, y + 2, 1.12 if end else 1.06)
        a.mul(x + i, y + 3, 1.34 if end else 1.14)


def clod(a, r, x, y, w, h=2):
    """A clod `w` texels wide and `h` high: lit above, dark at its foot, its shadow under it."""
    a.stands = True
    for j in range(h):
        for i in range(w):
            if h > 1 and w > 2 and (j in (0, h - 1)) and i == (w - 1 if j == 0 else 0) and r.random() < 0.6:
                continue
            a.set(x + i, y + j, (CLOD[0] if j == 0 else CLOD[2] if j == h - 1 else CLOD[1]) / ROWS[(y + j) % 4])
    for i in range(w):
        a.set(x + i + (1 if i == w - 1 else 0), y + h, 0.56 / ROWS[(y + h) % 4])


def clods(a, r, cx, cy, rx, ry, n):
    """`n` clods strewn over a round, none on another."""
    taken = []
    for _ in range(n * 6):
        if len(taken) == n:
            return
        t, d = r.uniform(0, math.tau), math.sqrt(r.random())
        w, h = r.choice([(2, 1), (2, 2), (3, 2), (3, 2), (4, 2), (4, 3)])
        x, y = int(cx + math.cos(t) * d * rx), int(cy + math.sin(t) * d * ry)
        if all(abs(x - q[0]) > 5 or abs(y - q[1]) > 4 for q in taken):
            taken.append((x, y))
            clod(a, r, x, y, w, h)


def top_large(i, r):
    a = Art(32)
    if i == 0:
        crumbled(a, r, 14, 14, 10, 3.2)
        crumbled(a, r, 21, 19, 7, 2.2)
    elif i == 1:
        clods(a, r, 15, 15, 11, 8, 6)
    elif i == 2:
        for x, y, w, h in [(13, 12, 4, 2), (20, 17, 3, 2), (8, 19, 2, 2), (23, 10, 2, 1), (16, 22, 2, 1)]:
            pebble(a, x, y, w, h, GREY)
    elif i == 3:
        gap(a, r, 5, 12, 9)
        gap(a, r, 11, 16, 14)
        gap(a, r, 18, 20, 6)
    elif i == 4:
        crack(a, r, 12, 6, 1.4, 15, dark=0.7, branches=1, seg=(2, 4))
        crack(a, r, 21, 12, 1.75, 11, dark=0.74, branches=0, seg=(2, 4))
    elif i == 5:
        crumbled(a, r, 11, 12, 8, 2.4)
        crumbled(a, r, 21, 20, 8, 2.6)
    elif i == 6:
        clods(a, r, 16, 15, 12, 7, 4)
        for x, y, w, h in [(7, 21, 2, 1), (24, 9, 2, 2)]:
            pebble(a, x, y, w, h, GREY)
    else:
        gap(a, r, 8, 16, 8)
        gap(a, r, 17, 8, 7)
    return a


def top_small(i, r):
    a = Art(16)
    if i < 3:
        clod(a, r, 5 + i, 6 + i, [3, 4, 4][i], [2, 2, 3][i])
        if i:
            clod(a, r, 10 - i, 12 - i * 5, 2, 1)
    elif i < 6:
        for x, y, w, h in [[(5, 7, 3, 2)], [(4, 5, 2, 2), (9, 10, 2, 1)], [(7, 8, 2, 1), (3, 11, 1, 1), (11, 5, 2, 2)]][i - 3]:
            pebble(a, x, y, w, h, GREY)
    elif i < 10:
        gap(a, r, [4, 3, 5, 2][i - 6], [8, 4, 8, 4][i - 6], [6, 8, 5, 10][i - 6])
    elif i < 12:
        crumbled(a, r, 8, 8, 5.5 + (i - 10), 1.8 + (i - 10) * 0.6)
    elif i == 12:
        # A worm's hole and what it brought up.
        a.stands = True
        for x, y, k in [(7, 7, 0.5), (8, 7, 0.55), (6, 8, 1.24), (9, 8, 1.2), (7, 9, 1.26), (8, 9, 1.14), (10, 9, 1.1), (5, 9, 1.12)]:
            a.set(x, y, k)
    elif i == 13:
        crack(a, r, 8, 3, 1.5, 9, dark=0.72, branches=0, seg=(2, 3))
    elif i == 14:
        clods(a, r, 7, 7, 5, 4, 3)
    else:
        gap(a, r, 3, 4, 5)
        gap(a, r, 8, 8, 5)
    return a
