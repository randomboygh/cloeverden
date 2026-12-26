"""Marks of the grounds things grow in: soil, turf, moss, peat and mycelium. A kind has four functions, `top_small` and
`top_large` of level ground, `wall_small` and `wall_large` of walls, each drawing its picture number `i`."""
import math

from art import (Art, GREY, WOOD, blob, crack, cushion, gravel, hole, leaf, net, pebble, root, specks, stain, stone, streak,
                 wander)


# --- soil: stones, roots, dry cracks, a mouse's hole ------------------------------------------------------------------

def soil_top_small(i, r):
    a = Art(16)
    if i == 0:
        stone(a, r, 7.5, 8, 9, 7, GREY)
        pebble(a, 13, 11, 2, 1, GREY)
    elif i == 1:
        for x, y, w, h in [(3, 4, 3, 2), (9, 8, 2, 2), (5, 11, 2, 1), (12, 3, 1, 1)]:
            pebble(a, x, y, w, h, GREY)
    elif i == 2:
        crack(a, r, 3, 5, 0.5, 11, dark=0.68)
    elif i == 3:
        root(a, r, 1, 6, 0.35, 13, WOOD, side=1)
    elif i == 4:
        stain(a, r, 8, 8, 6.5, 4, (0.84, 0.83, 0.82))
    elif i == 5:
        # A mouse's hole: dark, crumbs of the soil thrown out before it.
        for (x, y), d in blob(r, 8, 7, 3.2, 2.3, 0.08).items():
            a.mul(x, y, 0.42 if d > 0.3 else 0.6)
        for x, y, k in [(5, 10, 1.2), (7, 11, 1.14), (9, 10, 1.22), (11, 11, 1.12), (4, 8, 1.12), (12, 9, 1.16),
                        (8, 12, 1.1), (10, 12, 1.18)]:
            a.mul(x, y, k)
    elif i == 6:
        # Clods: lumps lit above, dark under.
        for cx, cy, w in [(4, 5, 4), (9, 8, 5), (6, 12, 3), (12, 4, 3)]:
            for x in range(w):
                a.mul(cx + x, cy, 1.13)
                a.mul(cx + x + (0 if x else 1), cy + 1, 0.8)
    else:
        crack(a, r, 12, 4, 2.4, 11, dark=0.7)
        pebble(a, 4, 5, 2, 1, GREY)
        pebble(a, 11, 11, 2, 2, GREY)
    return a


def soil_top_large(i, r):
    a = Art(32)
    if i == 0:
        crack(a, r, 4, 9, 0.5, 26, dark=0.68, branches=3)
    elif i == 1:
        stone(a, r, 11, 12, 12, 9, GREY)
        stone(a, r, 22, 19, 7, 6, GREY)
        for x, y, w, h in [(18, 8, 3, 2), (8, 21, 2, 2), (26, 12, 2, 1), (14, 24, 2, 1)]:
            pebble(a, x, y, w, h, GREY)
    elif i == 2:
        root(a, r, 2, 9, 0.45, 27, WOOD, side=3)
    else:
        stain(a, r, 16, 15, 13, 8, (0.86, 0.85, 0.84))
        for _ in range(7):
            pebble(a, r.randint(6, 25), r.randint(8, 22), r.choice([1, 2, 2, 3]), r.choice([1, 1, 2]), GREY)
    return a


def soil_wall_small(i, r):
    a = Art(16)
    if i == 0:
        stone(a, r, 8, 8, 9, 8, GREY, bury=0.0, shadow=0.66)
    elif i == 1:
        stone(a, r, 5, 6, 5, 4, GREY, bury=0.0)
        stone(a, r, 11, 10, 6, 5, GREY, bury=0.0)
    elif i == 2:
        root(a, r, 7, 0, 1.45, 14, WOOD, thick=1)
    elif i == 3:
        # A lens of gravel.
        for x, y, w, h in [(1, 7, 2, 1), (3, 6, 3, 2), (7, 7, 2, 2), (6, 9, 2, 1), (10, 6, 2, 2), (13, 7, 2, 1),
                           (4, 9, 1, 1), (12, 9, 1, 1)]:
            pebble(a, x, y, w, h, GREY)
    elif i == 4:
        for (x, y), d in blob(r, 8, 8, 3, 2.6, 0.08).items():
            a.mul(x, y, 0.4 if d > 0.28 else 0.58)
        for x in range(6, 10):
            a.mul(x, 11, 1.14)
    elif i == 5:
        crack(a, r, 8, 1, 1.5, 12, lip=(1, 0))
    elif i == 6:
        stain(a, r, 8, 8, 7, 3, (0.85, 0.83, 0.8))
    else:
        for x, y, w, h in [(3, 4, 3, 2), (10, 11, 2, 2), (12, 5, 1, 1), (5, 12, 1, 1)]:
            pebble(a, x, y, w, h, GREY)
    return a


def soil_wall_large(i, r):
    a = Art(32)
    if i == 0:
        stone(a, r, 14, 14, 15, 12, GREY, bury=0.0, shadow=0.64)
        stone(a, r, 26, 21, 6, 5, GREY, bury=0.0)
        pebble(a, 4, 22, 3, 2, GREY)
    elif i == 1:
        root(a, r, 14, 0, 1.4, 28, WOOD, side=4)
    elif i == 2:
        gravel(a, r, 16, 13, GREY)
    else:
        crack(a, r, 15, 2, 1.45, 26, branches=2, lip=(1, 0))
        stone(a, r, 24, 9, 6, 5, GREY, bury=0.0)
    return a


# --- turf: stones, clover, tufts, a mole's hill, fallen leaves (its walls are the soil's) -----------------------------

MOSSY = [(136, 138, 124), (118, 121, 107), (97, 101, 88), (73, 78, 64)]  # stones long in the grass
LEAF_YELLOW, LEAF_BROWN = (186, 156, 82), (150, 106, 66)


def clover(a, r, cx, cy, rx, ry, n):
    for _ in range(n):
        t, d = r.uniform(0, 6.28), math.sqrt(r.random())
        x, y = int(cx + math.cos(t) * d * rx), int(cy + math.sin(t) * d * ry)
        a.mul(x, y, (1.12, 1.14, 1.05))
        a.mul(x + 1, y, (1.12, 1.14, 1.05))
        a.mul(x, y + 1, (0.84, 0.88, 0.86))


def tufts(a, r, feet):
    """Small tufts: blades leaning out of a dark foot."""
    light, dark = (1.16, 1.12, 0.98), (0.8, 0.84, 0.8)
    for x, y in feet:
        a.mul(x, y, dark)
        a.mul(x + 1, y, dark)
        for dx in (-1, 2, 0):
            a.mul(x + dx, y - 1, light)
        a.mul(x + (r.random() < 0.5), y - 2, light)


def turf_top_small(i, r):
    a = Art(16)
    if i == 0:
        stone(a, r, 8, 8, 8, 6, MOSSY, shadow=0.74)
    elif i == 1:
        for x, y, w, h in [(4, 5, 3, 2), (10, 9, 2, 2), (6, 12, 2, 1)]:
            pebble(a, x, y, w, h, MOSSY)
    elif i == 2:
        # A lush spot, greener than the turf round it.
        stain(a, r, 8, 8, 6, 3.8, (0.88, 0.94, 0.9))
        tufts(a, r, [(6, 7), (10, 10)])
    elif i == 3:
        clover(a, r, 8, 8, 5.5, 4, 9)
    elif i == 4:
        # A mole's hill: crumbs of soil, lit above, spilt over the turf round it.
        for (x, y), d in blob(r, 8, 8, 5, 3.4, 0.2).items():
            if d < 0.22 and r.random() < 0.45:
                continue
            k = 1.0 + 0.3 * (0.5 - (y - 4.6) / 6.8) + r.uniform(-0.09, 0.09)
            a.put(x, y, (114 * k, 88 * k, 65 * k))
        for x in range(5, 12):
            a.mul(x, 11 + (x in (7, 8, 9)), 0.8, over_own=False)
    elif i == 5:
        stain(a, r, 8, 8, 6.4, 4.2, (1.14, 1.05, 0.86))
    elif i == 6:
        leaf(a, 4, 5, LEAF_YELLOW)
        leaf(a, 11, 8, LEAF_BROWN, True)
        leaf(a, 6, 11, LEAF_BROWN)
    else:
        tufts(a, r, [(4, 6), (10, 5), (7, 11), (12, 11)])
    return a


def turf_top_large(i, r):
    a = Art(32)
    if i == 0:
        stone(a, r, 13, 13, 13, 9, MOSSY, shadow=0.72)
        stone(a, r, 23, 20, 6, 5, MOSSY, shadow=0.74)
        pebble(a, 7, 22, 2, 1, MOSSY)
    elif i == 1:
        clover(a, r, 16, 15, 12, 8, 30)
    elif i == 2:
        for x, y in [(6, 8), (25, 16), (12, 25)]:
            leaf(a, x, y, LEAF_BROWN)
        for x, y in [(20, 7), (18, 21)]:
            leaf(a, x, y, LEAF_BROWN, True)
        leaf(a, 13, 12, LEAF_YELLOW, True)
        leaf(a, 9, 19, LEAF_YELLOW)
    else:
        stain(a, r, 16, 15, 13, 8, (1.12, 1.04, 0.87))
        tufts(a, r, [(9, 13), (17, 10), (22, 18), (13, 20)])
    return a


# --- moss: hummocks, needles, trodden cones, mossy stones (its walls are the soil's) ----------------------------------

NEEDLE_LIT = (170, 126, 78)
STONE_MOSS = (104, 126, 70)


def needles(a, x, y, n, slope):
    for k in range(n):
        a.put(x + k, y + (k // 2) * slope, LEAF_BROWN if k % 3 else NEEDLE_LIT)


def hummock(a, r, cx, cy, rx, ry, light, level):
    """A lump of the moss: lit on its top, in shade at its foot, `level` between them."""
    for (x, y), d in blob(r, cx, cy, rx, ry, 0.18).items():
        lit = d > 0.35 and r.random() < 0.8
        a.mul(x, y, light if lit else (0.84, 0.86, 0.86) if y > cy + 1 and d < 0.3 else level)


def moss_top_small(i, r):
    a = Art(16)
    if i == 0:
        stone(a, r, 8, 8, 8, 6, MOSSY, shadow=0.72)
        for x, y in [(6, 6), (7, 6), (9, 7)]:
            a.put(x, y, STONE_MOSS)
    elif i == 1:
        # Fronds.
        for x, y in [(4, 6), (9, 9), (6, 12)]:
            for dx, dy in [(0, 0), (1, 0), (2, 0), (3, -1), (1, -1), (2, -2)]:
                a.mul(x + dx, y + dy, (1.18, 1.2, 1.08))
            a.mul(x + 1, y + 1, 0.8)
            a.mul(x + 2, y + 1, 0.8)
    elif i == 2:
        for x, y, n, slope in [(3, 5, 4, 1), (8, 4, 4, -1), (10, 9, 4, 1), (4, 11, 3, -1), (12, 12, 3, 1)]:
            needles(a, x, y, n, slope)
    elif i == 3:
        hummock(a, r, 8, 8, 5.4, 3.8, (1.16, 1.14, 1.06), 1.06)
    elif i == 4:
        # Seeds of the moss on their stalks.
        for x, y in [(4, 6), (7, 4), (10, 7), (6, 10), (12, 10), (9, 12)]:
            a.put(x, y, (164, 130, 72))
            a.mul(x, y + 1, 0.8, over_own=False)
    elif i == 5:
        leaf(a, 5, 6, LEAF_BROWN)
        leaf(a, 11, 10, LEAF_YELLOW, True)
    elif i == 6:
        # Cones, trodden in.
        for x, y in [(4, 6), (10, 5), (7, 10), (12, 11)]:
            a.put(x, y, (126, 92, 62))
            a.put(x + 1, y, (108, 78, 52))
            a.put(x, y + 1, (88, 62, 44))
            a.put(x + 1, y + 1, (74, 54, 40))
    else:
        stain(a, r, 8, 8, 6, 4, (0.84, 0.87, 0.88))
    return a


def moss_top_large(i, r):
    a = Art(32)
    if i == 0:
        for cx, cy, rx, ry in [(10, 10, 5, 3.4), (21, 12, 6, 4), (14, 20, 7, 4.4)]:
            for (x, y), d in blob(r, cx, cy, rx, ry, 0.22).items():
                if d > 0.25 or r.random() < 0.6:
                    a.mul(x, y, (0.86, 0.88, 0.9))
    elif i == 1:
        stone(a, r, 13, 13, 13, 9, MOSSY)
        for x, y in [(9, 10), (10, 10), (11, 9), (12, 9), (10, 11), (15, 10), (16, 11)]:
            a.put(x, y, STONE_MOSS)
        stone(a, r, 23, 20, 6, 5, MOSSY, shadow=0.72)
    elif i == 2:
        for cx, cy, rx, ry in [(10, 11, 6, 4), (20, 15, 7, 4.6), (12, 21, 5, 3.4)]:
            hummock(a, r, cx, cy, rx, ry, (1.15, 1.13, 1.05), 1.05)
    else:
        for _ in range(16):
            needles(a, r.randint(3, 26), r.randint(4, 27), r.randint(3, 4), r.choice([1, -1]))
    return a


# --- peat: cushions of sphagnum, wet hollows, sedge, a bog pine -------------------------------------------------------

SPHAGNUM_GREEN = [(122, 124, 66), (98, 100, 54), (70, 72, 42)]
SPHAGNUM_RED = [(148, 88, 62), (122, 70, 50), (88, 52, 40)]
SPHAGNUM_OCHRE = [(158, 128, 74), (130, 103, 58), (94, 74, 44)]
BOG_PINE = [(116, 88, 60), (98, 72, 48), (82, 58, 38), (64, 44, 30)]


def pool(a, r, cx, cy, rx, ry):
    """A wet hollow in the peat: dark, its near lip lit, a glint or two."""
    m = blob(r, cx, cy, rx, ry, 0.14)
    for (x, y), d in m.items():
        if d < 0.16 and (x, y - 1) not in m:
            a.mul(x, y, 0.6)
        else:
            a.mul(x, y, (0.5, 0.52, 0.58) if d > 0.35 else (0.62, 0.63, 0.66))
    for (x, y), d in m.items():
        if 0.4 < d < 0.62 and y < cy and (x + y * 3) % 7 < 2 and x < cx:
            a.mul(x, y, (1.5, 1.6, 1.7))
        if (x, y + 1) not in m:
            a.mul(x, y + 1, 1.14)


def peat_top_small(i, r):
    a = Art(16)
    if i == 0:
        cushion(a, r, 8, 8, 5.4, 3.8, SPHAGNUM_GREEN)
    elif i == 1:
        cushion(a, r, 7, 8, 4.4, 3.2, SPHAGNUM_RED)
        cushion(a, r, 12, 11, 2.2, 1.7, SPHAGNUM_RED)
    elif i == 2:
        pool(a, r, 8, 8, 5.2, 3.2)
    elif i == 3:
        # Tufts of sedge.
        for x, y in [(5, 9), (10, 7), (8, 12)]:
            a.mul(x, y, 0.7)
            a.mul(x + 1, y, 0.7)
            for dx, dy in [(-2, -2), (-1, -3), (0, -1), (1, -4), (2, -1), (3, -2), (0, -2), (1, -2)]:
                a.mul(x + dx, y + dy, (1.3, 1.36, 1.1))
    elif i == 4:
        # Down of the cotton grass.
        for x, y in [(4, 5), (9, 4), (12, 8), (6, 10), (10, 12)]:
            a.put(x, y, (232, 228, 214))
            a.put(x + 1, y, (206, 200, 184))
            a.mul(x, y + 1, 0.8, over_own=False)
    elif i == 5:
        root(a, r, 1, 7, 0.3, 13, WOOD, thick=1)
    elif i == 6:
        cushion(a, r, 8, 7, 4.6, 3.4, SPHAGNUM_OCHRE)
    else:
        stain(a, r, 8, 8, 6.4, 4.2, (0.76, 0.76, 0.78))
    return a


def peat_top_large(i, r):
    a = Art(32)
    if i == 0:
        # A carpet of sphagnum, its colours running into each other.
        cushion(a, r, 11, 13, 9, 6, SPHAGNUM_GREEN)
        cushion(a, r, 21, 18, 6.5, 4.4, SPHAGNUM_RED)
        cushion(a, r, 20, 9, 5, 3.2, SPHAGNUM_OCHRE)
    elif i == 1:
        pool(a, r, 16, 15, 11.5, 6.4)
        cushion(a, r, 6, 21, 3.4, 2.4, SPHAGNUM_GREEN)
        cushion(a, r, 26, 10, 2.8, 2.0, SPHAGNUM_RED)
    elif i == 2:
        # Peat that has dried: plates, a lit edge each, dust on them.
        stain(a, r, 16, 15, 14, 10, (1.14, 1.12, 1.08))
        net(a, r, 16, 15, 14, 9, (0.6, 0.6, 0.62), lit=1.12, tone=0.05)
    else:
        root(a, r, 2, 9, 0.4, 28, WOOD, side=4)
    return a


def fibre(a, x, y, n, light):
    """A stem of old sedge pressed in the peat."""
    for k in range(n):
        a.mul(x + k, y + (k > n // 2), light if k % 4 else 1.12)


def peat_wall_small(i, r):
    a = Art(16)
    if i == 0:
        for x, y, n in [(2, 4, 6), (8, 6, 7), (4, 9, 5), (10, 11, 4), (1, 12, 4)]:
            fibre(a, x, y, n, 1.26)
    elif i == 1:
        root(a, r, 7, 0, 1.45, 14, WOOD, thick=1)
    elif i == 2:
        stain(a, r, 8, 8, 8, 2.6, (0.74, 0.74, 0.76))
    elif i == 3:
        # Hollows where the peat has crumbled out.
        hole(a, r, 6, 7, 2.6, 1.8, 0.62)
        hole(a, r, 11, 10, 1.8, 1.4, 0.66)
    elif i == 4:
        streak(a, r, 8, 5, 15, (0.76, 0.76, 0.78))
    elif i == 5:
        crack(a, r, 8, 0, 1.45, 14, dark=0.6, lip=(1, 0))
    elif i == 6:
        stone(a, r, 8, 8, 6, 5, GREY, bury=0.0)
    else:
        root(a, r, 1, 6, 0.3, 14, WOOD, thick=1, side=1)
    return a


def peat_wall_large(i, r):
    a = Art(32)
    if i == 0:
        root(a, r, 14, 0, 1.4, 28, WOOD, side=4)
    elif i == 1:
        for _ in range(14):
            fibre(a, r.randint(0, 24), r.randint(3, 28), r.randint(4, 9), 1.24)
    elif i == 2:
        # A stem of an old bog pine lying in it, dark with age.
        for x in range(3, 29):
            y = 13 + round(x * 0.16 + 0.7 * math.sin(x * 0.4))
            for k, c in enumerate(BOG_PINE):
                if 3 <= x - (k in (0, 3)) and x + (k in (0, 3)) < 29:
                    a.put(x, y + k, c if (x * 7 + k * 3) % 11 else (74, 52, 34))
            a.mul(x, y + 4, 0.8, over_own=False)
    else:
        streak(a, r, 11, 8, 30, (0.78, 0.78, 0.8))
        streak(a, r, 22, 5, 22, (0.78, 0.78, 0.8))
    return a


# --- mycelium: white threads and what they grow over ------------------------------------------------------------------

THREAD, THREAD_END, THREAD_SPECK = (206, 194, 178), (168, 154, 140), (170, 156, 142)


def threads(a, r, x, y, ang, n, fans):
    """A fan of `fans` threads from one spot, broken here and there, paler to their ends."""
    for k in range(fans):
        way = ang + (k - (fans - 1) / 2) * 0.5 + r.uniform(-0.1, 0.1)
        for i, (px, py) in enumerate(wander(r, x, y, way, n * r.uniform(0.6, 1.0), 0.3, 0.1)):
            if i % 5 != 4:
                a.put(px, py, THREAD if i < n * 0.7 else THREAD_END)


def mycelium_top_small(i, r):
    a = Art(16)
    if i == 0:
        threads(a, r, 2, 8, 0, 12, 4)
    elif i == 1:
        for k in range(5):
            threads(a, r, 8, 8, k * 1.257 + 0.3, 7, 1)
    elif i == 2:
        threads(a, r, 8, 2, 1.5, 12, 3)
    elif i == 3:
        stain(a, r, 8, 8, 6, 4, (0.76, 0.75, 0.76))
    elif i == 4:
        specks(a, r, 8, 8, 6.5, 5, 18, [THREAD, THREAD_SPECK])
    elif i == 5:
        stone(a, r, 5, 7, 5, 4, GREY)
        stone(a, r, 11, 10, 6, 4, GREY)
    elif i == 6:
        root(a, r, 1, 7, 0.35, 13, WOOD, thick=1)
    else:
        stone(a, r, 8, 8, 7, 5, GREY)
    return a


def mycelium_top_large(i, r):
    a = Art(32)
    if i == 0:
        for k in range(8):
            threads(a, r, 16, 15, k * 0.785, 13, 1)
    elif i == 1:
        stain(a, r, 16, 15, 13, 8, (0.78, 0.77, 0.78))
        threads(a, r, 5, 14, 0.1, 20, 3)
    elif i == 2:
        threads(a, r, 2, 16, 0, 26, 5)
    else:
        root(a, r, 2, 9, 0.4, 28, WOOD, side=4)
    return a


def mycelium_wall_small(i, r):
    a = Art(16)
    if i in (0, 4):
        threads(a, r, 8, 0, 1.55, 13, 3 + (i > 0))
    elif i == 1:
        root(a, r, 7, 0, 1.45, 14, WOOD, thick=1)
    elif i == 2:
        stone(a, r, 8, 8, 7, 6, GREY, bury=0.0)
    elif i == 3:
        threads(a, r, 3, 0, 1.2, 13, 2)
    elif i == 5:
        stain(a, r, 8, 8, 8, 2.8, (0.76, 0.75, 0.76))
    elif i == 6:
        specks(a, r, 8, 8, 6.5, 6, 16, [THREAD, THREAD_SPECK])
    else:
        crack(a, r, 8, 0, 1.45, 14, dark=0.6, lip=(1, 0))
    return a


def mycelium_wall_large(i, r):
    a = Art(32)
    if i == 0:
        threads(a, r, 15, 0, 1.55, 27, 6)
    elif i == 1:
        root(a, r, 14, 0, 1.4, 28, WOOD, side=4)
    elif i == 2:
        stone(a, r, 14, 14, 13, 10, GREY, bury=0.0)
    else:
        stain(a, r, 16, 12, 14, 5, (0.76, 0.75, 0.76))
        threads(a, r, 9, 0, 1.45, 24, 3)
    return a


KINDS = {
    "soil": (soil_top_small, soil_top_large, soil_wall_small, soil_wall_large),
    "turf": (turf_top_small, turf_top_large, soil_wall_small, soil_wall_large),
    "moss": (moss_top_small, moss_top_large, soil_wall_small, soil_wall_large),
    "peat": (peat_top_small, peat_top_large, peat_wall_small, peat_wall_large),
    "mycelium": (mycelium_top_small, mycelium_top_large, mycelium_wall_small, mycelium_wall_large),
}
