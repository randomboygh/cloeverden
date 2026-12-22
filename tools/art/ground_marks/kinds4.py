from make_marks import *  # noqa
from marks_lib import *  # noqa
from kinds2 import *  # noqa
from kinds3 import *  # noqa
import make_marks as M

MOSSY = [(136, 138, 124), (118, 121, 107), (97, 101, 88), (73, 78, 64)]
LEAF_Y = (186, 156, 82)
LEAF_B = (150, 106, 66)


def clover(a, r, cx, cy, rx, ry, n):
    for _ in range(n):
        t, d = r.uniform(0, 6.28), math.sqrt(r.random())
        x, y = int(cx + math.cos(t) * d * rx), int(cy + math.sin(t) * d * ry)
        a.mul(x, y, (1.12, 1.14, 1.05))
        a.mul(x + 1, y, (1.12, 1.14, 1.05))
        a.mul(x, y + 1, (0.84, 0.88, 0.86))


def tufts(a, r, pts, light=(1.16, 1.12, 0.98), dark=(0.8, 0.84, 0.8)):
    """Small tufts: blades leaning out of a dark foot."""
    for x, y in pts:
        a.mul(x, y, dark)
        a.mul(x + 1, y, dark)
        a.mul(x - 1, y - 1, light)
        a.mul(x + 2, y - 1, light)
        a.mul(x, y - 1, light)
        a.mul(x + (r.random() < 0.5), y - 2, light)


def turf_ts(i, r):
    a = Art(16, 16)
    if i == 0:
        stone(a, r, 8, 8, 8, 6, MOSSY, shadow=0.74)
    elif i == 1:
        pebble(a, 4, 5, 3, 2, MOSSY)
        pebble(a, 10, 9, 2, 2, MOSSY)
        pebble(a, 6, 12, 2, 1, MOSSY)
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
        leaf(a, 4, 5, LEAF_Y)
        leaf(a, 11, 8, LEAF_B, True)
        leaf(a, 6, 11, LEAF_B)
    else:
        tufts(a, r, [(4, 6), (10, 5), (7, 11), (12, 11)])
    return a


def turf_tl(i, r):
    a = Art(32, 32)
    if i == 0:
        stone(a, r, 13, 13, 13, 9, MOSSY, shadow=0.72)
        stone(a, r, 23, 20, 6, 5, MOSSY, shadow=0.74)
        pebble(a, 7, 22, 2, 1, MOSSY)
    elif i == 1:
        clover(a, r, 16, 15, 12, 8, 30)
    elif i == 2:
        for x, y, c, f in [(6, 8, LEAF_B, 0), (13, 12, LEAF_Y, 1), (20, 7, LEAF_B, 1), (25, 16, LEAF_B, 0), (9, 19, LEAF_Y, 0), (18, 21, LEAF_B, 1), (12, 25, LEAF_B, 0)]:
            leaf(a, x, y, c, bool(f))
    else:
        stain(a, r, 16, 15, 13, 8, (1.12, 1.04, 0.87))
        tufts(a, r, [(9, 13), (17, 10), (22, 18), (13, 20)])
    return a


def moss_ts(i, r):
    a = Art(16, 16)
    if i == 0:
        stone(a, r, 8, 8, 8, 6, MOSSY, shadow=0.72)
        for x, y in [(6, 6), (7, 6), (9, 7)]:
            a.put(x, y, (104, 126, 70))
    elif i == 1:
        for x, y in [(4, 6), (9, 9), (6, 12)]:
            for dx, dy in [(0, 0), (1, 0), (2, 0), (3, -1), (1, -1), (2, -2)]:
                a.mul(x + dx, y + dy, (1.18, 1.2, 1.08))
            a.mul(x + 1, y + 1, 0.8)
            a.mul(x + 2, y + 1, 0.8)
    elif i == 2:
        # Needles.
        for x, y, n, s in [(3, 5, 4, 1), (8, 4, 4, -1), (10, 9, 4, 1), (4, 11, 3, -1), (12, 12, 3, 1)]:
            for k in range(n):
                a.put(x + k, y + (k // 2) * s, LEAF_B if k % 3 else (170, 126, 78))
    elif i == 3:
        for (x, y), d in blob(r, 8, 8, 5.4, 3.8, 0.18).items():
            a.mul(x, y, (1.16, 1.14, 1.06) if d > 0.35 and r.random() < 0.8 else ((0.84, 0.86, 0.86) if y > 9 and d < 0.3 else 1.06))
    elif i == 4:
        for x, y in [(4, 6), (7, 4), (10, 7), (6, 10), (12, 10), (9, 12)]:
            a.put(x, y, (164, 130, 72))
            a.mul(x, y + 1, 0.8, over_own=False)
    elif i == 5:
        leaf(a, 5, 6, LEAF_B)
        leaf(a, 11, 10, LEAF_Y, True)
    elif i == 6:
        for x, y in [(4, 6), (10, 5), (7, 10), (12, 11)]:
            # Cones, trodden in.
            a.put(x, y, (126, 92, 62))
            a.put(x + 1, y, (108, 78, 52))
            a.put(x, y + 1, (88, 62, 44))
            a.put(x + 1, y + 1, (74, 54, 40))
    else:
        stain(a, r, 8, 8, 6, 4, (0.84, 0.87, 0.88))
    return a


def moss_tl(i, r):
    a = Art(32, 32)
    if i == 0:
        for cx, cy, rx, ry in [(10, 10, 5, 3.4), (21, 12, 6, 4), (14, 20, 7, 4.4)]:
            for (x, y), d in blob(r, cx, cy, rx, ry, 0.22).items():
                a.mul(x, y, (0.86, 0.88, 0.9) if d > 0.25 or r.random() < 0.6 else 1.0)
    elif i == 1:
        stone(a, r, 13, 13, 13, 9, MOSSY, shadow=0.7)
        for x, y in [(9, 10), (10, 10), (11, 9), (12, 9), (10, 11), (15, 10), (16, 11)]:
            a.put(x, y, (104, 126, 70))
        stone(a, r, 23, 20, 6, 5, MOSSY, shadow=0.72)
    elif i == 2:
        for cx, cy, rx, ry in [(10, 11, 6, 4), (20, 15, 7, 4.6), (12, 21, 5, 3.4)]:
            for (x, y), d in blob(r, cx, cy, rx, ry, 0.18).items():
                a.mul(x, y, (1.15, 1.13, 1.05) if d > 0.35 and r.random() < 0.8 else ((0.84, 0.86, 0.86) if y > cy + 1 and d < 0.3 else 1.05))
    else:
        for _ in range(16):
            x, y, n, s = r.randint(3, 26), r.randint(4, 27), r.randint(3, 4), r.choice([1, -1])
            for k in range(n):
                a.put(x + k, y + (k // 2) * s, LEAF_B if k % 3 else (170, 126, 78))
    return a


def reef_ts(i, r):
    a = Art(16, 16)
    if i == 0:
        stain(a, r, 8, 8, 6.4, 4.2, (0.9, 0.95, 0.86))
    elif i == 1:
        stain(a, r, 8, 8, 6.4, 4, (0.98, 0.94, 0.8))
    elif i == 2:
        for x, y in [(4, 5), (8, 4), (11, 7), (6, 9), (10, 11), (3, 10)]:
            a.mul(x, y, 0.5)
            a.mul(x + 1, y, 0.56)
            a.mul(x, y - 1, 1.12)
            a.mul(x + 1, y - 1, 1.12)
    elif i == 3:
        stain(a, r, 8, 8, 5.6, 3.8, (0.72, 0.84, 0.66))
    elif i == 4:
        hole(a, r, 8, 8, 2.8, 2, 0.45)
    elif i == 5:
        crack(a, r, 12, 3, 2.3, 13, dark=0.62, branches=1)
    elif i == 6:
        crack(a, r, 3, 4, 0.7, 13, dark=0.62, branches=1)
    else:
        stone(a, r, 8, 8, 8, 6, SANDST)
    return a


def reef_tl(i, r):
    a = Art(32, 32)
    if i == 0:
        net(a, r, 16, 15, 15, 9, 0.68, lit=1.06)
    elif i == 1:
        crack(a, r, 4, 9, 0.5, 27, dark=0.6, branches=3)
    elif i == 2:
        stain(a, r, 16, 15, 13, 8, (0.98, 0.94, 0.8))
        specks(a, r, 16, 15, 11, 6, 9, [0.72, 1.16])
    else:
        stain(a, r, 12, 12, 7, 4.6, (0.72, 0.84, 0.66))
        stain(a, r, 22, 20, 4.6, 3.2, (0.72, 0.84, 0.66))
    return a


def reef_ws(i, r):
    a = Art(16, 16)
    if i == 0:
        ledge(a, r, 1, 15, 7, 1.12, 0.68)
    elif i == 1:
        crack(a, r, 8, 0, 1.45, 14, dark=0.58, branches=1, lip=(1, 0))
    elif i in (2, 5):
        return reef_ts(2, r)
    elif i == 3:
        return reef_ts(3, r)
    elif i == 4:
        crack(a, r, 2, 5, 0.7, 13, dark=0.6, branches=1)
    elif i == 6:
        hole(a, r, 8, 8, 3, 2.4, 0.4)
    else:
        stain(a, r, 8, 8, 8, 2.6, (0.84, 0.86, 0.86))
    return a


def reef_wl(i, r):
    a = Art(32, 32)
    if i == 0:
        ledge(a, r, 1, 20, 9, 1.12, 0.66)
        ledge(a, r, 12, 31, 20, 1.12, 0.66)
    elif i == 1:
        crack(a, r, 15, 0, 1.45, 31, dark=0.56, branches=2, lip=(1, 0))
    elif i == 2:
        for x, y in [(7, 8), (16, 13), (24, 8), (12, 21), (23, 22)]:
            hole(a, r, x, y, r.uniform(1.6, 2.8), r.uniform(1.4, 2.2), 0.42)
    else:
        return reef_tl(3, r)
    return a


M.KINDS.update({
    "turf": (turf_ts, turf_tl, M.soil_wall_small, M.soil_wall_large),
    "moss": (moss_ts, moss_tl, M.soil_wall_small, M.soil_wall_large),
    "reef": (reef_ts, reef_tl, reef_ws, reef_wl),
})
