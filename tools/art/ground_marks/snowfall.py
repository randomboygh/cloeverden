"""The marks on the snow that lies in winter over any natural ground: the wind's ripples and streaks, a crust with cracks,
hollows where lumps fell, mounds over tussocks, tips of dry grass. It has no walls of its own: the half of the picture
other kinds keep for walls holds more tops, eight large and sixteen small.

Factors of the snow's colour: in clear sun the snow is nearly white, a lighter texel does not show on it, so the shades do
the drawing (world.gdshader turns them blue there)."""
import math

from art import Art, GREY, blob, crack, specks

SHADE, SOFT, LIT = (0.82, 0.86, 0.92), (0.91, 0.94, 0.97), (1.07, 1.06, 1.04)
STRAW = [(172, 156, 120), (136, 118, 88), (98, 84, 66)]


def sastrugi(a, r, x0, y0, w, rows, gap, lean=0.0):
    """Ridges the wind cut: wavy lines dark in the lee, lit on the crest, a soft shade behind the bolder ones."""
    phase, k = r.uniform(0, 6.28), r.uniform(0.2, 0.32)
    for j in range(rows):
        t = (j + 0.5) / rows * 2 - 1
        half = w / 2 * math.sqrt(max(0.08, 1 - t * t)) * r.uniform(0.7, 1.0)
        c = x0 + w / 2 + r.uniform(-0.18, 0.18) * w
        phase += r.uniform(-0.7, 0.7)
        amp = r.uniform(0.8, 1.7)
        bold = r.random() < 0.6
        lo, hi = int(c - half), int(c + half)
        for x in range(lo, hi):
            end = min(x - lo, hi - 1 - x)
            y = int(round(y0 + j * gap + amp * math.sin(x * k + phase) + (x - c) * lean))
            a.mul(x, y - 1, LIT if end > 0 else 1.0, over_own=False)
            a.mul(x, y, SHADE if end > 1 else SOFT, over_own=False)
            if bold and end > 2 and math.sin(x * k * 1.7 + phase * 2.0) > -0.3:
                a.mul(x, y + 1, SOFT, over_own=False)


def hollow(a, r, cx, cy, rx, ry, deep=1.0):
    """A hollow: its side toward the light in shade, the far one lit, a low lip before it."""
    m = blob(r, cx, cy, rx, ry, 0.12)
    for (x, y), d in m.items():
        k = ((x + 0.5 - cx) / rx * 0.5 + (y + 0.5 - cy) / ry) * 0.6
        c = SHADE if k < -0.12 or (x, y - 1) not in m else SOFT if k < 0.3 else LIT
        a.mul(x, y, tuple(1 + (v - 1) * deep for v in c), over_own=False)
    for x, y in m:
        if (x, y + 1) not in m:
            a.mul(x, y + 1, LIT, over_own=False)


def mound(a, r, cx, cy, rx, ry):
    """A low mound over a tussock or a stone: lit above, shaded to its foot."""
    m = blob(r, cx, cy, rx, ry, 0.1)
    for (x, y), d in m.items():
        k = (x + 0.5 - cx) / rx * 0.45 + (y + 0.5 - cy) / ry
        if (x, y + 1) not in m:
            a.mul(x, y, SHADE, over_own=False)
        elif k > 0.45 or (x + 1, y) not in m and k > 0:
            a.mul(x, y, SOFT, over_own=False)
        elif k < -0.3:
            a.mul(x, y, LIT, over_own=False)


# Dry grass out of the snow, by letters of STRAW: its tips, its blades, its foot.
TUFTS = [
    ["......a....", ".a....b..a.", "..b..b...b.", "..b..b..b..", "...b.b.b...", "...bbb.b...", "....bcbb...", "....ccc...."],
    ["..a....", "..b..a.", "a.b.b..", ".bb.b..", "..bbb..", "..ccc.."],
    ["a...a...a", ".b..b..b.", ".bb.b.b..", "..bbbbb..", "...ccc..."],
    ["....a", "a..b.", ".b.b.", ".bb..", "..c.."],
    [".....a...", ".a..b....", "..b.b...a", "..b.b..b.", "..bbb.b..", "...bbbb..", "...ccc..."],
    ["a.a", "bb.", ".cc"],
]


def tuft(a, r, x, foot, kind, flip=False):
    """Dry grass with its foot at row `foot`, a little shade under it."""
    a.stands = True
    rows = [row[::-1] for row in TUFTS[kind]] if flip else TUFTS[kind]
    for j, row in enumerate(rows):
        for i, c in enumerate(row):
            if c != ".":
                a.put(x + i, foot - len(rows) + 1 + j, STRAW["abc".index(c)])
    feet = [i for i, c in enumerate(rows[-1]) if c != "."]
    for i in range(feet[0] - 1, feet[-1] + 4):
        a.mul(x + i, foot + 1, SHADE if feet[0] <= i <= feet[-1] + 1 else SOFT, over_own=False)
    a.mul(x + feet[-1] + 1, foot, SOFT, over_own=False)


def plate(a, r, cx, cy, rx, ry):
    """A plate of the crust, its edge away from the light a step down, broken here and there."""
    m = blob(r, cx, cy, rx, ry, 0.24)
    for x, y in m:
        if (x, y + 1) not in m:
            if r.random() < 0.88:
                a.mul(x, y + 1, SHADE, over_own=False)
                if r.random() < 0.5:
                    a.mul(x, y + 2, SOFT, over_own=False)
        elif (x + 1, y) not in m and r.random() < 0.8:
            a.mul(x + 1, y, SHADE, over_own=False)
        elif (x, y - 1) not in m or (x - 1, y) not in m:
            a.mul(x, y, LIT, over_own=False)


def capped(a, r, cx, cy, w, h):
    """A stone under a cap of snow: only its side shows."""
    a.stands = True
    for x in range(int(cx - w / 2), int(cx + w / 2) + 1):
        t = (x + 0.5 - cx) / (w / 2 + 0.5)
        top = int(round(cy + h * 0.1 + abs(t) ** 2 * h * 0.35 + r.uniform(-0.3, 0.3)))
        low = int(round(cy + h * 0.5 - abs(t) ** 3 * 1.4))
        for y in range(top, low + 1):
            a.put(x, y, GREY[min(3, int(1.2 + (y - top) / max(1, low - top + 1) * 2.0 + max(t, 0) * 1.3))])
        a.mul(x, low + 1, SHADE, over_own=False)
        a.mul(x, top - 1, LIT, over_own=False)


def streak(a, r, x0, y, w, n):
    """Streaks of snow driven over the crust: long soft shades, one under another, thinning out downwind."""
    for j in range(n):
        x, yy, l = x0 + r.randint(0, 5), y + j * r.choice([2, 3]), int(w * r.uniform(0.55, 1.0))
        for i in range(l):
            if i > l * 0.6 and r.random() < (i / l - 0.6) * 2.2:
                continue
            a.mul(x + i, yy, SOFT, over_own=False)


def top_small(i, r):
    a = Art(16)
    if i == 0:
        sastrugi(a, r, 0, 4, 15, 3, 4)
    elif i == 1:
        sastrugi(a, r, 0, 6, 15, 2, 4)
    elif i == 2:
        hollow(a, r, 8, 8, 4.4, 2.8)
    elif i == 3:
        hollow(a, r, 5, 6, 2.8, 1.9)
        hollow(a, r, 11, 10, 2.2, 1.6)
    elif i == 4:
        for x, y, k in [(4, 5, 1.5), (9, 4, 1.8), (7, 10, 2.2), (12, 9, 1.4)]:
            hollow(a, r, x, y, k, k * 0.75)
    elif i == 5:
        hollow(a, r, 7, 9, 3.4, 2.2)
    elif i == 6:
        tuft(a, r, 2, 11, 0)
    elif i == 7:
        tuft(a, r, 1, 8, 1)
        tuft(a, r, 9, 12, 3)
    elif i == 8:
        tuft(a, r, 6, 10, 5)
    elif i == 9:
        mound(a, r, 8, 10, 5.6, 3.2)
        tuft(a, r, 3, 9, 2)
    elif i == 10:
        mound(a, r, 8, 8, 5.8, 3.2)
    elif i == 11:
        mound(a, r, 6, 7, 3.8, 2.2)
        mound(a, r, 11, 11, 3.0, 1.8)
    elif i == 12:
        specks(a, r, 8, 8, 6, 5, 9, [SHADE, SOFT, LIT])
    elif i == 13:
        capped(a, r, 7.5, 8, 7, 5)
    elif i == 14:
        streak(a, r, 0, 5, 14, 3)
    else:
        crack(a, r, 2, 6, 0.4, 13, dark=0.86, light=1.05, tint=(0.97, 1.0, 1.03))
    return a


def top_large(i, r):
    a = Art(32)
    if i == 0:
        sastrugi(a, r, 1, 5, 30, 5, 5)
    elif i == 1:
        plate(a, r, 12, 11, 10, 6)
        plate(a, r, 21, 20, 8.5, 5)
    elif i == 2:
        tuft(a, r, 4, 12, 0)
        tuft(a, r, 17, 10, 3)
        tuft(a, r, 13, 21, 4)
        tuft(a, r, 24, 18, 1)
        tuft(a, r, 6, 24, 5)
        tuft(a, r, 22, 27, 2, True)
    elif i == 3:
        for x, y, k in [(8, 8, 3.2), (17, 6, 2.0), (22, 13, 3.6), (12, 18, 2.4), (24, 23, 2.2), (6, 24, 1.8)]:
            hollow(a, r, x, y, k, k * 0.7)
    elif i == 4:
        mound(a, r, 12, 13, 8, 4.6)
        tuft(a, r, 7, 13, 4)
        mound(a, r, 23, 22, 5.4, 3)
        tuft(a, r, 20, 21, 3, True)
    elif i == 5:
        tuft(a, r, 5, 13, 1, True)
        tuft(a, r, 14, 11, 5)
        tuft(a, r, 15, 23, 0, True)
    elif i == 6:
        mound(a, r, 10, 10, 7.5, 4)
        mound(a, r, 21, 15, 6, 3.4)
        mound(a, r, 13, 23, 5, 2.8)
    else:
        streak(a, r, 1, 6, 28, 5)
        capped(a, r, 20, 23, 9, 6)
    return a
