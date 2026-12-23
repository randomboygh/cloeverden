"""The ores in the rock: what each metal's ore looks like, drawn once over a piece of rock WIDE by TALL texels that goes on
into itself on every side, one for level ground and one for walls. Copper lies in nests under a green crust, tin in black
crystals, iron in rusty bands, silver grows in twigs, gold sits in veins of quartz, platinum in beads in dark rock.

A texel says how rich the ore must be there for it to show (Ore.need): the shader takes the ore as rich inside a deposit
and poorer toward its edges, so a lump of ore thins out into the rock instead of ending along the cells."""
import math
import random

import numpy as np

from art import blob, wander

WIDE, TALL = 128, 64
NEUTRAL = 128
# How a texel is written: its alpha 0 nothing; 1..ROCK the rock's colour times this one's factor, OWN..255 the ore's own
# colour, each from what shows in the poorest ore to what shows in the richest only.
ROCK, OWN = 120, 128


class Ore:
    """A piece of ore: `f` a factor of the rock's colour or, where `own`, a colour 0..1; `need` how rich the ore has to
    be for the texel to show (0 always .. 1 only in the richest; over 1 nothing here)."""

    def __init__(self):
        self.f = np.ones((TALL, WIDE, 3))
        self.own = np.zeros((TALL, WIDE), bool)
        self.need = np.full((TALL, WIDE), 2.0)

    def at(self, x, y):
        return int(math.floor(y)) % TALL, int(math.floor(x)) % WIDE

    def taken(self, x, y):
        return self.own[self.at(x, y)]

    def put(self, x, y, c, need):
        """A texel of the ore's own colour, 0..255."""
        p = self.at(x, y)
        self.f[p] = np.array(c, float) / 255.0
        self.own[p] = True
        self.need[p] = min(max(need, 0.0), 1.0)

    def mul(self, x, y, c, need):
        """The rock darker or lighter by `c`, under what lies there already."""
        p = self.at(x, y)
        if self.own[p]:
            return
        if self.need[p] > 1.0:
            self.need[p] = min(max(need, 0.0), 1.0)
        else:
            self.need[p] = min(self.need[p], max(need, 0.0))
        self.f[p] *= c

    def rgba(self):
        out = np.zeros((TALL, WIDE, 4), np.uint8)
        k = np.where(self.own[..., None], 255.0, float(NEUTRAL))
        out[..., :3] = np.clip(np.round(self.f * k), 0, 255)
        rich = np.clip(self.need, 0.0, 1.0)
        a = np.where(self.own, OWN + np.round(rich * (255 - OWN)), 1 + np.round(rich * (ROCK - 1)))
        out[..., 3] = np.where(self.need > 1.0, 0, a)
        return out


# --- shapes -----------------------------------------------------------------------------------------------------------

def lump(o, r, cx, cy, w, h, ramp, need=(0.1, 0.5), rough=0.2, shadow=0.66, mask=None):
    """A lump of metal in the rock, light from above left: `ramp` from its glint to its shade, a dark line under it.
    `need` from its middle to its rim."""
    m = mask if mask is not None else blob(r, cx, cy, w / 2.0, h / 2.0, rough)
    deep = max(m.values()) if m else 1.0
    for (x, y), d in m.items():
        up, left = (x, y - 1) in m, (x - 1, y) in m
        down, right = (x, y + 1) in m, (x + 1, y) in m
        dx, dy = (x + 0.5 - cx) / max(w, 1), (y + 0.5 - cy) / max(h, 1)
        k = 0.42 + 0.35 * dx + 0.8 * dy
        k += (0.0 if up else -0.2) + (0.0 if left else -0.12) + (0.0 if down else 0.3) + (0.0 if right else 0.16)
        n = need[1] + (need[0] - need[1]) * min(d / max(deep, 0.01), 1.0)
        o.put(x, y, ramp[int(min(max(k, 0.0), 0.999) * len(ramp))], n)
    for x, y in m:
        if (x, y + 1) not in m:
            o.mul(x, y + 1, shadow, need[1])
        elif (x + 1, y) not in m:
            o.mul(x + 1, y, 1 - (1 - shadow) * 0.5, need[1])


def halo(o, r, cx, cy, w, h, c, need=0.6):
    """The rock round a nest, stained: two or three spots grown together, ragged at the rim."""
    m = {}
    for i in range(3):
        a, k = r.uniform(0, math.tau), 0.0 if i == 0 else 0.3
        for p, d in blob(r, cx + math.cos(a) * w * k, cy + math.sin(a) * h * k, w * (0.42 - 0.08 * i), h * (0.42 - 0.08 * i), 0.36).items():
            m[p] = max(m.get(p, 0.0), d)
    for (x, y), d in m.items():
        if d < 0.3 and r.random() < 0.55:
            continue
        o.mul(x, y, c, need + (0.35 if d < 0.35 else 0.0))


def grains(o, r, n, ramp, need=(0.35, 0.95), room=2):
    """`n` single grains of one to three texels where nothing lies yet, one a square of a loose grid."""
    cols = max(1, round(math.sqrt(n * WIDE / TALL)))
    rows = max(1, round(n / cols))
    for j in range(rows):
        for i in range(cols):
            x = int((i + r.random()) * WIDE / cols)
            y = int((j + r.random()) * TALL / rows)
            if any(o.taken(x + dx, y + dy) for dx in range(-room, room + 2) for dy in range(-room, room + 2)):
                continue
            k = r.uniform(*need)
            o.put(x, y, ramp[0], k)
            if r.random() < 0.55:
                o.put(x + 1, y, ramp[1], k + 0.05)
            if r.random() < 0.4:
                o.put(x, y + 1, ramp[-1], k + 0.05)
            else:
                o.mul(x, y + 1, 0.74, k)


def spread(r, n, squash=1.0, tries=9):
    """`n` places strewn over the piece, none right beside another."""
    pts = []
    for _ in range(n):
        best, far = None, -1.0
        for _ in range(tries):
            p = (r.uniform(0, WIDE), r.uniform(0, TALL))
            d = 1e9
            for q in pts:
                dx, dy = abs(p[0] - q[0]), abs(p[1] - q[1])
                d = min(d, math.hypot(min(dx, WIDE - dx), min(dy, TALL - dy) / squash))
            if d > far:
                best, far = p, d
        pts.append(best)
    return pts


def swell(r, waves, wide=WIDE, tall=TALL, spread=3):
    """A smooth random field over the piece that goes on into itself: the sum of `waves` waves, about -1..1; a greater
    `spread` makes smaller spots."""
    out = np.zeros((tall, wide))
    ys, xs = np.mgrid[0:tall, 0:wide]
    total = 0.0
    for _ in range(waves):
        i, j = r.randint(-spread, spread), r.randint(-spread + 1, spread - 1)
        if i == 0 and j == 0:
            i = 1
        k = 1.0 / math.hypot(i, j * wide / tall) ** 0.7
        out += k * np.sin(math.tau * (i * xs / wide + j * ys / tall) + r.uniform(0, math.tau))
        total += k * k
    return out / math.sqrt(max(total, 1e-6))


def ranks(field):
    """A field by the share of its texels that lie lower, 0..1."""
    order = np.argsort(field, axis=None)
    out = np.empty(field.size)
    out[order] = np.arange(field.size) / field.size
    return out.reshape(field.shape)


def body(o, r, tones, need=(0.1, 0.9)):
    """The rock of a deposit, tinted: the first of `tones` over all of it, the others in stretches over that. Its rim goes
    now into the deposit, now out of it, so from afar it is one spot of no square shape."""
    where = ranks(swell(r, 14, spread=6))
    for k, tone in enumerate(tones):
        part = ranks(swell(r, 9, spread=4))
        for y in range(TALL):
            for x in range(WIDE):
                if k and part[y, x] + r.uniform(-0.05, 0.05) > 0.4:
                    continue
                o.mul(x, y, tone, need[0] + (need[1] - need[0]) * where[y, x] + r.uniform(-0.04, 0.04))


# How rich an ore is so many texels in from its edge, in the poorest deposit: ore_texel of world.gdshader.
POOREST = [0.6 * min(0.5 + 0.1 * deep, 1.0) for deep in range(4)]
CRUMBS = [["a"], ["ab"], ["a", "c"], ["ab", "c."], ["ab", "cc"], [".a", "bc"], ["ab.", ".bc"], ["aab", "bcc"], [".ab", "abc", ".c."]]


def everywhere(o, r, ramp, least=5):
    """A cell of ore that stands alone, in the poorest deposit too, shows its metal: crumbs of it where it would not."""
    ramp = [ramp[0], ramp[1], ramp[min(2, len(ramp) - 1)]]
    for by in range(0, TALL, 8):
        for bx in range(0, WIDE, 8):
            for _ in range(4):
                seen = 0
                for y in range(8):
                    for x in range(8):
                        p = (by + y, bx + x)
                        seen += o.own[p] and o.need[p] <= POOREST[min(x, 7 - x, y, 7 - y, 3)]
                if seen >= least:
                    break
                rows = r.choice(CRUMBS)
                sprite(o, bx + r.randint(0, 8 - len(rows[0])), by + r.randint(0, 8 - len(rows)), rows, ramp, r.uniform(0.02, 0.28), 0.74)


def sprite(o, x, y, rows, ramp, need, shadow=0.6, flip=False):
    """A small drawing by letters, `a` the lightest of `ramp`, a dot nothing; a shadow under it."""
    x, y = int(round(x)), int(round(y))
    m = {}
    for j, row in enumerate(rows):
        for i, c in enumerate(row[::-1] if flip else row):
            if c != ".":
                m[(x + i, y + j)] = ramp["abcdef".index(c)]
    for p, c in m.items():
        o.put(*p, c, need)
    for px, py in m:
        if (px, py + 1) not in m:
            o.mul(px, py + 1, shadow, need)


# --- copper: nests of native metal under a green crust ----------------------------------------------------------------

COPPER = [(248, 186, 128), (224, 142, 84), (184, 102, 58), (128, 64, 42)]
MALACHITE = [(138, 190, 154), (94, 152, 122), (60, 108, 92)]


def nest(o, r, cx, cy, size, ramp, need, squash=0.7):
    """A nest of metal `size` texels wide: lumps grown together, the lower ones over the upper."""
    n = max(1, int(size / 3.2))
    parts = []
    for i in range(n):
        a, d = r.uniform(0, math.tau), math.sqrt(r.random()) * (size * 0.5 - 1.5) if i else 0.0
        w = r.uniform(3.4, 5.4) if i else min(size * 0.72, 7.0)
        parts.append((cy + math.sin(a) * d * squash, cx + math.cos(a) * d, w, 0.03 + 0.3 * d / size))
    for y, x, w, q in sorted(parts):
        lump(o, r, x, y, w, max(2.4, w * r.uniform(0.7, 0.9)), ramp, (need + q, need + q + 0.25))


def copper(wall, r):
    o = Ore()
    body(o, r, [(0.95, 0.91, 0.85), (0.89, 1.0, 0.94)])
    for cx, cy in spread(r, 32, 0.9):
        size = r.choice([5, 6, 7, 8, 10, 13, 16])
        halo(o, r, cx, cy, size + 7, size * 0.8 + 5, (0.9, 0.9, 0.88), 0.5)
        # The crust: a few green crumbs on one side of the nest.
        t = r.uniform(-0.5, 0.8) + r.choice([0, math.pi])
        for (x, y), d in blob(r, cx + math.cos(t) * size * 0.42, cy + math.sin(t) * size * 0.32, size * 0.3 + 0.6, size * 0.24 + 0.6, 0.45).items():
            if r.random() < 0.35 + d:
                o.put(x, y, MALACHITE[0 if r.random() < 0.2 else 1 if d > 0.3 else 2], 0.4 + 0.4 * r.random())
        nest(o, r, cx, cy, size * 0.95, COPPER, 0.03)
    grains(o, r, 44, COPPER[:3], (0.2, 0.95))
    grains(o, r, 26, MALACHITE, (0.5, 0.95))
    everywhere(o, r, COPPER)
    return o


# --- tin: black crystals, a pale facet on each, in darkened rock ------------------------------------------------------

TIN = [(232, 238, 246), (160, 168, 184), (98, 98, 110), (62, 57, 64), (36, 33, 39)]
CRYSTALS = [
    ["bd", "de"],
    ["add", "cde", ".ee"],
    ["abd", "cde", "dee"],
    [".add", "acde", "cdde", ".eee"],
    ["abdd", "bcdde", "cddee", ".eee."],
    [".abd.", "abcdd", "bcdde", "cddee", ".eee."],
    [".abdd.", "abcdde", "bcddde", "cdddee", ".eeee."],
    ["..ad..", ".abdd.", "abcdde", "bcddde", "cdddee", ".eeee."],
]


def tin(wall, r):
    o = Ore()
    body(o, r, [(0.86, 0.86, 0.89), (0.9, 0.9, 0.93)])
    for cx, cy in spread(r, 32, 0.9):
        size = r.choice([5, 7, 9, 10, 12, 15])
        halo(o, r, cx, cy, size + 7, size * 0.75 + 5, (0.84, 0.84, 0.87), 0.35)
        parts = []
        for i in range(max(2, int(size / 2.6))):
            a, d = r.uniform(0, math.tau), math.sqrt(r.random()) * size * 0.5 if i else 0.0
            kind = r.choice(CRYSTALS[-4:]) if i == 0 and size > 6 else r.choice(CRYSTALS[:6])
            parts.append((cy + math.sin(a) * d * 0.7, cx + math.cos(a) * d, kind, 0.05 + 0.45 * d / size))
        for y, x, kind, q in sorted(parts, key=lambda p: p[0]):
            sprite(o, x - len(kind[0]) / 2, y - len(kind) / 2, kind, TIN, q, flip=False)
    grains(o, r, 70, [TIN[0], TIN[1], TIN[4]], (0.2, 0.95))
    grains(o, r, 40, [TIN[4], TIN[3], TIN[4]], (0.4, 0.95))
    everywhere(o, r, TIN)
    return o


# --- iron: rusty bands, along the wall or bent like those of an agate on level ground ---------------------------------

RUST = [(214, 130, 82), (176, 90, 56), (134, 62, 42), (82, 42, 36)]
OCHRE = (200, 148, 90)


def iron(wall, r):
    """Bands along the lines of one height of a smooth field, thicker and thinner, gone where another field is low."""
    o = Ore()
    bend, thick, tone, gone = swell(r, 7), swell(r, 9), swell(r, 9), swell(r, 12)
    fine = swell(r, 5)
    ys, _ = np.mgrid[0:TALL, 0:WIDE]
    lines = ys / 64.0 * 6.0 + bend * 0.5 + fine * 0.12 if wall else ys / 64.0 * 5.0 + bend * 0.95 + fine * 0.2
    # The width of a band goes by how fast the lines run there, so it is as many texels wide where they bend.
    dy = (np.roll(lines, -1, 0) - lines + 0.5) % 1.0 - 0.5
    dx = (np.roll(lines, -1, 1) - lines + 0.5) % 1.0 - 0.5
    slope = np.maximum(np.hypot(dx, dy), 0.02)
    texels = np.clip(2.4 + 1.5 * thick, 0.6, 4.6)
    part = (lines - np.floor(lines)) / slope
    solid = (part < texels) & (gone > -0.8)
    body(o, r, [(1.0, 0.9, 0.84), (1.0, 0.94, 0.89)])
    for y in range(TALL):
        for x in range(WIDE):
            if not solid[y, x]:
                continue
            up, down = solid[y - 1, x], solid[(y + 1) % TALL, x]
            q = min(max(0.34 - 0.36 * gone[y, x] + r.uniform(-0.1, 0.1), 0.02), 1.0)
            if not up:
                c = RUST[0] if r.random() < 0.5 else OCHRE if r.random() < 0.35 else RUST[1]
            elif not down:
                c = RUST[3] if r.random() < 0.5 else RUST[2]
            else:
                c = RUST[2] if tone[y, x] > 0.55 or r.random() < 0.16 else RUST[1]
            o.put(x, y, c, q)
    for y in range(TALL):
        for x in range(WIDE):
            if solid[y, x] and not solid[(y + 1) % TALL, x]:
                o.mul(x, y + 1, 0.74, o.need[y, x])
    for cx, cy in spread(r, 24, 0.9):
        size = r.choice([3, 4, 5, 7])
        if not o.taken(cx, cy):
            nest(o, r, cx, cy, size, RUST, 0.1)
    grains(o, r, 60, RUST[:3], (0.2, 0.95), 1)
    everywhere(o, r, RUST)
    return o


# --- silver: twigs of native metal ------------------------------------------------------------------------------------

SILVER = [(252, 254, 255), (212, 222, 236), (158, 170, 192), (100, 108, 128)]


def twig(o, r, x, y, ang, length, need, level=0):
    """A twig of metal, bent, with smaller ones off it now to one side, now to the other."""
    fx, fy, bend, side = x, y, r.uniform(-0.09, 0.09), r.choice([-1, 1])
    last = 0
    for i in range(int(length)):
        ang += bend + r.uniform(-0.16, 0.16)
        fx += math.cos(ang)
        fy += math.sin(ang)
        q = need + 0.42 * i / max(1.0, length)
        end = i > length * 0.7
        o.put(fx, fy, SILVER[0 if level == 0 and not end else 1 if level < 2 and not end else 2], q)
        if level == 0 and i < length * 0.55:
            o.put(fx, fy + 1, SILVER[2], q)
            o.mul(fx, fy + 2, 0.68, q)
        else:
            o.mul(fx, fy + 1, 0.68, q)
        if level < 2 and i - last >= r.choice([2, 2, 3]) and length - i > 1.5:
            last = i
            twig(o, r, fx, fy, ang + side * r.uniform(0.75, 1.15), max(2.0, (length - i) * r.uniform(0.45, 0.75)), q + 0.08, level + 1)
            side = -side


def silver(wall, r):
    o = Ore()
    body(o, r, [(0.87, 0.88, 0.91), (0.9, 0.92, 0.95)])
    for cx, cy in spread(r, 26, 0.9):
        a = r.uniform(0, math.tau)
        size = r.choice([6, 8, 9, 11, 13])
        halo(o, r, cx, cy, size * 1.9, size * 1.5, (0.88, 0.9, 0.93), 0.45)
        n = r.choice([2, 3, 3]) if size < 12 else r.choice([3, 4])
        for k in range(n):
            twig(o, r, cx, cy, a + k * math.tau / n + r.uniform(-0.4, 0.4), size * r.uniform(0.7, 1.1), 0.05 + 0.08 * k)
        lump(o, r, cx, cy, 4.4, 3.2, SILVER, (0.0, 0.1))
    grains(o, r, 64, SILVER[:3], (0.2, 0.95))
    everywhere(o, r, SILVER)
    return o


# --- gold: nuggets in veins of quartz ---------------------------------------------------------------------------------

QUARTZ = [(244, 240, 230), (224, 218, 206), (196, 189, 178), (164, 156, 150)]
GOLD = [(255, 240, 156), (250, 206, 76), (222, 160, 44), (146, 92, 34)]


def vein(o, r, x, y, ang, length, thick, need, forks=0):
    """A vein of quartz: thicker and thinner, a lit edge and a shaded one, thin veins off it; gold where it swells."""
    pts = wander(r, x, y, ang, length, 0.3, 0.1)
    n = len(pts)
    body = {}
    p1, p2 = r.uniform(0, 6.28), r.uniform(0, 6.28)
    swells = []
    for i, (px, py) in enumerate(pts):
        end = min(1.0, min(i, n - 1 - i) / max(1.0, n * 0.16))
        w = thick * (0.72 + 0.38 * math.sin(i * 0.33 + p1) + 0.2 * math.sin(i * 0.83 + p2)) * (0.3 + 0.7 * end)
        swells.append(w)
        rad = max(0.5, w / 2.0)
        for j in range(-3, 4):
            for k in range(-3, 4):
                if math.hypot(j, k * 1.15) <= rad:
                    q = (px + j, py + k)
                    body[q] = min(body.get(q, 9.0), need + 0.45 * (1 - end) + 0.1 * math.hypot(j, k))
    for (px, py), q in sorted(body.items(), key=lambda b: b[0][1]):
        up, down = (px, py - 1) in body, (px, py + 1) in body
        c = QUARTZ[0] if not up else QUARTZ[2] if not down else QUARTZ[1]
        if r.random() < 0.07:
            c = QUARTZ[3]
        o.put(px, py, c, q)
        if not down:
            o.mul(px, py + 1, 0.7, q)
    for _ in range(forks):
        i = r.randrange(int(n * 0.15), int(n * 0.85))
        vein(o, r, *pts[i], ang + r.choice([-1, 1]) * r.uniform(0.6, 1.2), length * r.uniform(0.22, 0.4), max(1.0, thick * 0.45), need + 0.3)
    return pts, swells


def gold(wall, r):
    o = Ore()
    body(o, r, [(0.95, 0.91, 0.86), (0.93, 0.92, 0.9)])
    nuggets = []
    for k, (cx, cy) in enumerate(spread(r, 7, 0.6, 30)):
        ang = (0.55 if k % 3 else -0.6) + r.uniform(-0.25, 0.25)
        n = r.uniform(34, 52)
        pts, swells = vein(o, r, cx - math.cos(ang) * n / 2, cy - math.sin(ang) * n / 2, ang, n, r.uniform(2.6, 4.0), 0.12, 2)
        last = -9
        for i in range(2, len(pts) - 2):
            if swells[i] > 2.6 and i - last > r.randint(5, 9) or i - last > 13:
                nuggets.append((pts[i][1] + r.uniform(-1.2, 1.2), pts[i][0] + r.uniform(-1, 1), r.choice([4, 5, 6, 8])))
                last = i
    for y, x, size in sorted(nuggets):
        nest(o, r, x, y, size, GOLD, 0.0, 0.6)
    for x, y in spread(r, 16):
        if not o.taken(x, y):
            nest(o, r, x, y, r.choice([3, 4, 5]), GOLD, 0.15, 0.6)
    grains(o, r, 36, GOLD[:3], (0.1, 0.95))
    everywhere(o, r, GOLD)
    return o


# --- platinum: beads of heavy metal in dark rock ----------------------------------------------------------------------

PLATINUM = [(236, 250, 248), (188, 212, 212), (128, 156, 162), (70, 92, 102)]


def platinum(wall, r):
    o = Ore()
    body(o, r, [(0.85, 0.88, 0.87), (0.9, 0.92, 0.92)])
    for cx, cy in spread(r, 28, 0.9):
        size = r.choice([5, 7, 8, 10, 13, 16])
        halo(o, r, cx, cy, size + 8, size * 0.75 + 6, (0.72, 0.75, 0.76), 0.3)
        halo(o, r, cx, cy, size, size * 0.7, (0.86, 0.88, 0.88), 0.2)
        got = []
        for i in range(max(2, int(size * 0.62))):
            for _ in range(14):
                t, d = r.uniform(0, math.tau), math.sqrt(r.random()) * size * 0.52 if i else 0.0
                w = r.choice([2, 3, 3, 4]) if i else min(5.0, size * 0.55)
                x, y = cx + math.cos(t) * d, cy + math.sin(t) * d * 0.72
                if all(math.hypot(x - a, (y - b) * 1.15) > (w + v) / 2 + 0.5 for a, b, v in got):
                    got.append((x, y, w))
                    q = 0.02 + 0.5 * d / size
                    lump(o, r, x, y, w, max(2.0, w * 0.86), PLATINUM, (q, q + 0.08), 0.05, 0.55)
                    break
    grains(o, r, 60, PLATINUM[:3], (0.2, 0.95))
    everywhere(o, r, PLATINUM)
    return o


ORES = ["copper", "tin", "iron", "silver", "gold", "platinum"]
DRAWN = {"copper": copper, "tin": tin, "iron": iron, "silver": silver, "gold": gold, "platinum": platinum}


def draw(kind):
    """The two pieces of an ore, level ground's and walls'."""
    return tuple(DRAWN[kind](wall, random.Random(f"{kind}{wall}")).rgba() for wall in (False, True))
