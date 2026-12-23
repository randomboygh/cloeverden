"""The marks a land strews over its turf and moss, by its biome's `marks` (content/biomes): needles and roots in spruce
and pine woods, old leaves in woods of broad leaves, tussocks and bare crust in the steppe, lichens, stones and frost
boils in the tundra. Tops only: eight large and sixteen small of each, as the snowfall's."""
import math
import random

import numpy as np

from art import Art, blob, crack, hole, lichen, line, net, pebble, stain, stone, wander
from soil import MOSSY, STONE_MOSS

LANDS = ["needles", "leaves", "dry", "lichen"]


# --- needles: carpets under the crowns, roots, mossy stones -----------------------------------------------------------

NEEDLE = [(150, 114, 76), (130, 96, 64), (110, 80, 54), (92, 68, 48)]
ROOT_BARK = (128, 104, 78)


def needle(a, r, x, y, n=0):
    """A needle: a dash of two or three texels, lying any way."""
    n = n or r.choice([2, 2, 3])
    t = r.choice([0.0, 0.0, 0.5, -0.5, 0.95, -0.95])
    c = r.choice(NEEDLE[:3])
    for p in line(x, y, x + math.cos(t) * (n - 1), y + math.sin(t) * (n - 1)):
        a.put(*p, c)


def carpet(a, r, cx, cy, rx, ry, thick=1.0):
    """Fallen needles lying thick: a brown patch, whole in its middle, the turf showing through toward its edge."""
    m = blob(r, cx, cy, rx, ry, 0.3)
    for (x, y), d in m.items():
        if r.random() > (0.2 + d * 2.4) * thick:
            continue
        k = r.random()
        if d > 0.2:
            a.put(x, y, NEEDLE[0] if k < 0.14 else NEEDLE[1] if k < 0.5 else NEEDLE[2] if k < 0.85 else NEEDLE[3])
        else:
            a.mul(x, y, (0.98, 0.84, 0.74))
    for (x, y), d in m.items():
        if d < 0.3 and r.random() < 0.09:
            needle(a, r, x, y)


def ridge(a, r, x, y, ang, length, fork=True):
    """A root under the moss: a low ridge lit above, in shade below, sinking at both ends; a texel of bark here and there."""
    p = wander(r, x, y, ang, length, 0.28)
    for i, (px, py) in enumerate(p):
        t = i / max(1, len(p) - 1)
        up = min(1.0, min(t, 1 - t) * 4)
        a.mul(px, py, 1 + 0.2 * up, over_own=False)
        a.mul(px, py + 1, 1 - 0.06 * up, over_own=False)
        a.mul(px, py + 2, 1 - 0.26 * up, over_own=False)
        if up == 1.0 and r.random() < 0.16:
            a.put(px, py, ROOT_BARK)
    if fork:
        i = int(len(p) * r.uniform(0.35, 0.6))
        ridge(a, r, *p[i], ang + r.choice([-0.7, 0.7]), length * 0.45, False)


def moss(a, r, cx, cy, rx, ry):
    """A hummock of moss: the ground's own colour turned a little yellow, lit above, in shade at its foot."""
    a.stands = True
    m = blob(r, cx, cy, rx, ry, 0.16)
    for (x, y), d in m.items():
        k = r.random()
        t = 0.74 if (x, y + 1) not in m else 0.9 if (x, y + 2) not in m else 1.2 if (x, y - 1) not in m and k < 0.8 or k < 0.2 else 1.08
        a.set(x, y, (t * 1.06, t, t * 0.86))
        if (x, y + 1) not in m:
            a.mul(x, y + 1, 0.86, over_own=False)


def needles_large(i, r):
    a = Art(32)
    if i == 0:
        carpet(a, r, 16, 15, 14, 9)
    elif i == 1:
        carpet(a, r, 17, 19, 12, 6.5)
        ridge(a, r, 3, 9, 0.3, 26)
    elif i == 2:
        ridge(a, r, 3, 14, -0.15, 25)
        carpet(a, r, 20, 22, 7, 4, 0.8)
    elif i == 3:
        carpet(a, r, 18, 19, 11, 6.5)
        stone(a, r, 12, 12, 12, 9, MOSSY)
        for x, y in [(8, 9), (9, 9), (10, 8), (11, 8), (9, 10), (14, 9), (15, 10), (13, 8)]:
            a.put(x, y, STONE_MOSS)
    elif i == 4:
        carpet(a, r, 9, 10, 7.5, 5)
        carpet(a, r, 22, 20, 8, 5.4)
    elif i == 5:
        carpet(a, r, 16, 16, 13, 10, 0.42)
    elif i == 6:
        carpet(a, r, 15, 18, 11, 6, 0.8)
        for cx, cy, rx, ry in [(9, 11, 5, 3.4), (19, 9, 4, 2.8), (23, 18, 5.4, 3.6)]:
            moss(a, r, cx, cy, rx, ry)
    else:
        carpet(a, r, 16, 16, 9, 11)
    return a


def needles_small(i, r):
    a = Art(16)
    if i in (0, 1):
        for _ in range(6 + 3 * i):
            needle(a, r, r.randint(1, 13), r.randint(2, 13))
    elif i < 9:
        carpet(a, r, 8, 8, 4.6 + i % 3 * 0.8, 3.4 + i % 2, 0.7 + 0.1 * (i % 4))
    elif i < 12:
        moss(a, r, 7, 7, 4.6 + (i - 9) * 0.6, 3.2)
        moss(a, r, 12, 11, 2.6, 1.8)
    elif i == 12:
        stone(a, r, 8, 8, 9, 7, MOSSY)
        for x, y in [(5, 5), (6, 5), (7, 5), (6, 6), (9, 6)]:
            a.put(x, y, STONE_MOSS)
    elif i == 13:
        ridge(a, r, 1, 7, 0.1, 14, False)
    elif i == 14:
        stain(a, r, 8, 8, 6.4, 4.4, (0.84, 0.8, 0.76))
    else:
        for x, y, w, h in [(4, 5, 3, 2), (10, 9, 2, 2), (6, 12, 2, 1)]:
            pebble(a, x, y, w, h, MOSSY)
    return a


# --- leaves: last year's, brown, lying thick in hollows and one by one ------------------------------------------------

OLD_LEAVES = [(138, 110, 78), (124, 94, 66), (110, 82, 58), (96, 72, 52), (130, 98, 68), (118, 88, 62)]
LEAF_SHAPES = [["ab", "bc"], ["ab.", "bbc"], [".ab", "bbc"], ["ab", ".c"], ["ab"], ["aab", ".bc"]]


def old_leaf(a, r, x, y):
    """A dry leaf of three to five texels, one of LEAF_SHAPES, its shade beside it."""
    c = r.choice(OLD_LEAVES)
    tones = {"a": tuple(min(255, int(v * 1.08)) for v in c), "b": c, "c": tuple(int(v * 0.72) for v in c)}
    rows = r.choice(LEAF_SHAPES)
    if r.random() < 0.5:
        rows = [row[::-1] for row in rows]
    for j, row in enumerate(rows):
        for k, v in enumerate(row):
            if v != ".":
                a.put(x + k, y + j, tones[v])
    a.mul(x + len(rows[-1]) - 1, y + len(rows), 0.8, over_own=False)


def strew(a, r, n, spot, apart=5):
    """`n` leaves one by one, at the places `spot` gives, none touching another."""
    laid = []
    for _ in range(n * 6):
        x, y = spot()
        if len(laid) < n and all(abs(x - p) >= apart or abs(y - q) >= apart - 1 for p, q in laid):
            laid.append((x, y))
            old_leaf(a, r, x, y)


def litter(a, r, cx, cy, rx, ry, thick=0.16):
    """Leaves lying thick, the ground dark and damp under them."""
    m = blob(r, cx, cy, rx, ry, 0.28)
    for (x, y), d in m.items():
        if r.random() < 0.25 + d * 1.6:
            a.mul(x, y, (0.9, 0.76, 0.66) if d > 0.25 else (0.94, 0.88, 0.82))
    for (x, y), d in sorted(m.items(), key=lambda p: p[0][1]):
        if r.random() < (0.25 + d) * thick:
            old_leaf(a, r, x, y)


def leaves_large(i, r):
    a = Art(32)
    if i == 0:
        litter(a, r, 15, 15, 13.5, 9)
    elif i == 1:
        # Blown together along a line.
        def spot():
            t = r.uniform(-1, 1)
            return int(15 + t * 12), int(16 + t * 5 - 5 * t * t + r.gauss(0, 2.2))
        strew(a, r, 15, spot, 4)
    elif i == 2:
        strew(a, r, 11, lambda: (r.randint(3, 26), r.randint(4, 26)), 6)
    elif i == 3:
        litter(a, r, 18, 20, 10, 6)
        ridge(a, r, 3, 9, 0.2, 25)
    elif i == 4:
        stone(a, r, 12, 11, 11, 8, MOSSY)
        for x, y in [(8, 8), (9, 8), (10, 7), (9, 9), (14, 8)]:
            a.put(x, y, STONE_MOSS)
        litter(a, r, 18, 19, 9, 5, 0.18)
    elif i == 5:
        stain(a, r, 16, 15, 12, 7.5, (0.8, 0.7, 0.62))
        strew(a, r, 10, lambda: (r.randint(4, 25), r.randint(7, 22)), 4)
    elif i == 6:
        litter(a, r, 16, 16, 12, 5, 0.12)
    else:
        litter(a, r, 12, 12, 9, 5.6, 0.13)
        litter(a, r, 21, 22, 7.5, 4.6, 0.15)
    return a


def leaves_small(i, r):
    a = Art(16)
    if i < 6:
        strew(a, r, 2 + i % 3, lambda: (r.randint(2, 11), r.randint(3, 12)))
    elif i < 11:
        litter(a, r, 8, 8, 5 + (i % 3) * 0.7, 3.8 + (i % 2) * 0.8, 0.2)
    elif i == 11:
        litter(a, r, 8, 8, 6, 3.4, 0.26)
    elif i == 12:
        stone(a, r, 8, 7, 8, 6, MOSSY)
        old_leaf(a, r, 3, 11)
        old_leaf(a, r, 10, 12)
    elif i == 13:
        stain(a, r, 8, 8, 6.4, 4.4, (0.76, 0.68, 0.62))
        old_leaf(a, r, 5, 6)
        old_leaf(a, r, 9, 9)
    elif i == 14:
        moss(a, r, 8, 8, 5.4, 3.6)
        old_leaf(a, r, 11, 10)
    else:
        hole(a, r, 8, 7, 3.0, 2.1, crumbs=[(5, 10, 1.2), (7, 11, 1.14), (10, 10, 1.2), (4, 8, 1.12), (12, 9, 1.14)])
        old_leaf(a, r, 3, 12)
        old_leaf(a, r, 11, 12)
    return a


# --- dry: tussocks of feather grass, bare crust, lying stalks ---------------------------------------------------------

STRAW = [(222, 200, 136), (190, 162, 100), (150, 122, 76), (110, 86, 58)]
CRUST = (168, 144, 106)
DRY_STONE = [(196, 180, 156), (166, 148, 124), (130, 114, 94), (98, 84, 70)]
# Tussocks by letters of STRAW: the tips, the blades, their shade, the foot.
TUSSOCKS = [
    [".....a.......", ".a...b...a...", "..b..b..b..a.", "a.b.ab.b..b..", ".b.b.bb.bb..a", "..bbcbbcb.bb.", "..bcbcbbcbb..",
     "...cddcddc..."],
    ["...a.....", ".a.b..a..", "..bb.b..a", "a.bcbb.b.", ".bbcbcbb.", "..cdddc.."],
    ["....a......", "a...b..a...", ".b.bb.b..a.", "..bbcbb.b..", ".abcbbcbb..", "..cdccddc.."],
    ["..a..", "a.b.a", ".bbb.", ".cbc.", ".ddc."],
    ["a...a..", ".b.b..a", ".bbb.b.", "..bcbb.", "..ddc.."],
]


def tussock(a, r, x, foot, kind, flip=False):
    """A tussock of dry grass, its foot at row `foot`, a shade before it."""
    a.stands = True
    rows = [row[::-1] for row in TUSSOCKS[kind]] if flip else TUSSOCKS[kind]
    for j, row in enumerate(rows):
        for i, c in enumerate(row):
            if c != ".":
                a.put(x + i, foot - len(rows) + 1 + j, STRAW["abcd".index(c)])
    feet = [i for i, c in enumerate(rows[-1]) if c != "."]
    for i in range(feet[0], feet[-1] + 2):
        a.mul(x + i, foot + 1, (0.78, 0.76, 0.74), over_own=False)


def crust(a, r, cx, cy, rx, ry, cell=6.0):
    """A bare spot where the soil dried to a crust, cracked in a net, its rim crumbling into the grass."""
    m = blob(r, cx, cy, rx, ry, 0.26)
    for (x, y), d in m.items():
        if d > 0.16 or r.random() < 0.5:
            a.put(x, y, tuple(int(v * r.choice([0.97, 1.0, 1.0, 1.03])) for v in CRUST))
    seams = Art(a.size)
    net(seams, r, cx, cy, max(rx, ry) * 1.1, cell, (0.84, 0.82, 0.8), lit=1.04, fade=0.7, squash=min(rx, ry) / max(rx, ry))
    for (x, y), d in m.items():
        if 0 <= x < a.size and 0 <= y < a.size and a.own[y, x]:
            a.f[y, x] *= seams.f[y, x]


def stalks(a, r, cx, cy, rx, ry, n, lean):
    """Grass the wind laid down: long pale stalks, all about one way."""
    for (x, y), d in blob(r, cx, cy, rx, ry, 0.2).items():
        if r.random() < 0.4 + d:
            a.mul(x, y, (1.05, 0.99, 0.84))
    for _ in range(n):
        t, d = r.uniform(0, math.tau), math.sqrt(r.random())
        x, y = cx + math.cos(t) * d * rx * 0.7, cy + math.sin(t) * d * ry * 0.8
        k = r.randint(4, 7)
        for j, p in enumerate(line(x, y, x + k, y + k * (lean + r.uniform(-0.15, 0.15)))):
            a.put(*p, STRAW[0] if j > 1 and j < k - 1 else STRAW[1])
            if j == 1:
                a.mul(p[0], p[1] + 1, 0.84, over_own=False)


def dry_large(i, r):
    a = Art(32)
    if i == 0:
        crust(a, r, 16, 16, 13, 8.5)
        tussock(a, r, 1, 13, 3)
    elif i == 1:
        tussock(a, r, 3, 13, 0)
        tussock(a, r, 17, 18, 2, True)
        tussock(a, r, 7, 25, 1)
    elif i == 2:
        crust(a, r, 19, 19, 9, 6, 5.0)
        tussock(a, r, 4, 13, 2)
    elif i == 3:
        stalks(a, r, 15, 16, 12, 7, 22, 0.25)
    elif i == 4:
        for x, y, w, h in [(8, 9, 4, 3), (18, 7, 2, 2), (23, 14, 3, 2), (12, 19, 2, 1), (20, 22, 2, 2), (5, 18, 2, 1)]:
            pebble(a, x, y, w, h, DRY_STONE)
        tussock(a, r, 11, 17, 4)
    elif i == 5:
        # The old tussock dead in its middle, a ring of it growing on.
        crust(a, r, 16, 16, 7, 4.4, 5.0)
        for x, foot, k, f in [(3, 15, 4, False), (9, 11, 3, False), (16, 11, 4, True), (23, 14, 3, True), (22, 22, 4, True), (13, 25, 3, False), (5, 22, 3, False)]:
            tussock(a, r, x, foot, k, f)
    elif i == 6:
        stalks(a, r, 12, 11, 9, 5, 14, -0.2)
        stalks(a, r, 21, 21, 8, 4.4, 12, 0.3)
        tussock(a, r, 3, 25, 4)
    else:
        for x, foot, k, f in [(2, 10, 4, False), (12, 8, 3, True), (21, 13, 1, True), (7, 20, 3, False), (17, 24, 4, False)]:
            tussock(a, r, x, foot, k, f)
    return a


def dry_small(i, r):
    a = Art(16)
    if i < 7:
        k = [0, 1, 2, 3, 4, 1, 2][i]
        tussock(a, r, (16 - len(TUSSOCKS[k][0])) // 2, 11, k, i > 4)
        if k > 2:
            tussock(a, r, 9 if i % 2 else 1, 14, 3)
    elif i < 10:
        crust(a, r, 8, 8, 5.4 + i % 2, 3.8, 4.5)
    elif i < 12:
        stalks(a, r, 7, 8, 5, 4, 8, 0.3 - 0.6 * (i - 10))
    elif i < 14:
        for x, y, w, h in [(4, 5, 3, 2), (10, 8, 2, 2), (6, 12, 2, 1), (12, 4, 1, 1)][:2 + 2 * (i - 12)]:
            pebble(a, x, y, w, h, DRY_STONE)
    elif i == 14:
        crack(a, r, 2, 6, 0.4, 12, dark=0.72)
        tussock(a, r, 8, 14, 3)
    else:
        stain(a, r, 8, 8, 6.4, 4.2, (1.1, 1.0, 0.8))
    return a


# --- lichen: reindeer moss, stones in rings, frost boils, red cushions of the bearberry -------------------------------

PALE = [(158, 166, 134), (138, 147, 116), (118, 128, 100), (94, 104, 80)]
RED = [(146, 92, 70), (122, 76, 60), (96, 62, 52)]
FROST = (142, 130, 110)
ORANGE, SULPHUR = (164, 122, 78), (162, 164, 108)
# Its stones, a little darker than those of the grey ground: the tundra's light is bright.
TUNDRA_STONE = [(154, 150, 142), (132, 128, 120), (110, 106, 98), (86, 82, 76)]


def reindeer(a, r, cx, cy, rx, ry):
    """Reindeer moss: a pale spongy cushion of small lumps, the ground dark between them, thinning out to its edge."""
    m = blob(r, cx, cy, rx, ry, 0.3)
    lumps = [(r.uniform(-1, 1) * rx, r.uniform(-1, 1) * ry, r.uniform(0.8, 1.7)) for _ in range(int(rx * ry * 0.55) + 3)]
    for (x, y), d in m.items():
        k = r.random()
        if d < 0.28 and k < 0.8 - d * 2.2:
            continue
        near = min((math.hypot(x - cx - lx, (y - cy - ly) * 1.25) / size, y - cy - ly) for lx, ly, size in lumps)
        if (x, y + 1) not in m:
            tone = 3
            a.mul(x, y + 1, 0.88, over_own=False)
        elif near[0] < 1.0:
            tone = 0 if near[1] < 0.3 else 1
        else:
            tone = 2 if near[0] < 1.7 or k < 0.6 else 3
        a.put(x, y, PALE[tone])


def spotted(a, r, cx, cy, w, h):
    """A stone with lichens on it, orange, sulphur and pale."""
    stone(a, r, cx, cy, w, h, TUNDRA_STONE)
    for _ in range(max(2, int(w * h / 26))):
        c = r.choice([ORANGE, SULPHUR, PALE[0], PALE[0]])
        x, y = int(cx + r.uniform(-0.36, 0.3) * w), int(cy + r.uniform(-0.4, 0.05) * h)
        for dx, dy in [(0, 0), (1, 0), (0, 1), (1, 1)][:r.randint(2, 4)]:
            if 0 <= x + dx < a.size and 0 <= y + dy < a.size and a.own[y + dy, x + dx]:
                a.put(x + dx, y + dy, c)


def bearberry(a, r, cx, cy, rx, ry):
    """Low leaves gone red, some still green."""
    for (x, y), d in blob(r, cx, cy, rx, ry, 0.26).items():
        k = r.random()
        if d < 0.2 and k < 0.5 or k < 0.12:
            continue
        a.put(x, y, RED[0] if k > 0.72 else RED[1] if k > 0.34 else RED[2] if k > 0.22 else (112, 118, 74))


def boil(a, r, cx, cy, rx, ry):
    """A frost boil: bare soil heaved up in a round, cracked, small stones pushed to its rim."""
    m = blob(r, cx, cy, rx, ry, 0.1)
    for (x, y), d in m.items():
        if d > 0.1 or r.random() < 0.6:
            a.put(x, y, tuple(int(v * r.choice([0.96, 1.0, 1.04])) for v in FROST))
    crack(a, r, cx - rx * 0.6, cy - 1, 0.2, rx * 1.2, dark=0.76, branches=2)
    n = int((rx + ry) * 0.9)
    for k in range(n):
        t = (k + r.uniform(-0.3, 0.3)) * math.tau / n
        pebble(a, int(cx + math.cos(t) * rx * 1.04 - 1), int(cy + math.sin(t) * ry * 1.06), r.choice([1, 2, 2, 3]), r.choice([1, 2]), TUNDRA_STONE)


def lichen_large(i, r):
    a = Art(32)
    if i == 0:
        reindeer(a, r, 16, 15, 12, 7.5)
    elif i == 1:
        for cx, cy, rx, ry in [(9, 10, 6, 4), (21, 13, 6.6, 4.4), (13, 22, 5, 3.2)]:
            reindeer(a, r, cx, cy, rx, ry)
    elif i == 2:
        spotted(a, r, 13, 13, 16, 12)
        spotted(a, r, 24, 21, 7, 5)
        reindeer(a, r, 8, 24, 4, 2.4)
    elif i == 3:
        # A ring of stones the frost has sorted.
        for k in range(15):
            t = k * math.tau / 15 + r.uniform(-0.12, 0.12)
            pebble(a, int(15 + math.cos(t) * 11.5), int(15 + math.sin(t) * 8.4), r.choice([2, 2, 3, 4]), r.choice([1, 2, 2]), TUNDRA_STONE)
        stain(a, r, 16, 16, 8.4, 5.4, (0.95, 0.9, 0.86))
        reindeer(a, r, 13, 14, 3, 2)
    elif i == 4:
        bearberry(a, r, 14, 14, 11, 6.5)
        bearberry(a, r, 25, 22, 4.4, 3)
    elif i == 5:
        boil(a, r, 16, 15, 10, 7)
    elif i == 6:
        bearberry(a, r, 20, 20, 8, 5)
        reindeer(a, r, 11, 11, 7, 4.6)
    else:
        for cx, cy, rx, ry in [(6, 8, 3, 2), (17, 7, 4, 2.6), (25, 15, 3.4, 2.2), (10, 18, 4, 2.6), (20, 25, 3, 2)]:
            reindeer(a, r, cx, cy, rx, ry)
    return a


def lichen_small(i, r):
    a = Art(16)
    if i < 5:
        reindeer(a, r, 8, 8, 4 + i * 0.6, 2.8 + i * 0.35)
    elif i < 7:
        reindeer(a, r, 5, 6, 3, 2.2)
        reindeer(a, r, 11, 11, 3.4, 2.2)
    elif i < 10:
        spotted(a, r, 8, 8, 7 + i - 7, 6)
    elif i < 13:
        bearberry(a, r, 8, 8, 4.4 + (i - 10) * 0.8, 3 + (i - 10) * 0.4)
    elif i == 13:
        boil(a, r, 8, 8, 4.6, 3.2)
    elif i == 14:
        for x, y, w, h in [(3, 5, 3, 2), (9, 8, 2, 2), (5, 11, 2, 1), (12, 4, 2, 1)]:
            pebble(a, x, y, w, h, TUNDRA_STONE)
    else:
        lichen(a, r, 8, 8, 5, (1.26, 1.28, 1.2))
    return a


TOPS = {"needles": (needles_large, needles_small), "leaves": (leaves_large, leaves_small), "dry": (dry_large, dry_small),
        "lichen": (lichen_large, lichen_small)}


def draw(land):
    """The 256 by 48 texels of a land: eight tops 32 texels square, under them sixteen 16 square."""
    large, small = TOPS[land]
    out = np.zeros((48, 256, 4), np.uint8)
    for i in range(8):
        out[:32, i * 32:i * 32 + 32] = large(i, random.Random(f"{land}tl{i}")).rgba()
    for i in range(16):
        out[32:, i * 16:i * 16 + 16] = small(i, random.Random(f"{land}ts{i}")).rgba()
    return out
