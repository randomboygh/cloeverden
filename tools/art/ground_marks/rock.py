"""Marks of what the pick breaks: rock (the ores' stone too), basalt, scree and reef. A kind has four functions,
`top_small` and `top_large` of level ground, `wall_small` and `wall_large` of walls, each drawing its picture
number `i`."""
import math

from art import (Art, SAND_STONE, blob, crack, facet, hole, ledge, lichen, net, pebble, specks, stain, stone, streak,
                 zigzag)


# --- rock: cracks, lichen, ledges, a vein of quartz -------------------------------------------------------------------

ROCK_STONE = [(1.17, 1.17, 1.16), (1.05, 1.05, 1.05), (0.92, 0.92, 0.93), (0.76, 0.76, 0.79)]
SAGE, OCHRE, PALE = (1.17, 1.2, 0.93), (1.24, 1.06, 0.72), (1.24, 1.24, 1.16)  # its lichens


def rock_top_small(i, r):
    a = Art(16)
    if i == 0:
        crack(a, r, 2, 4, 0.6, 14, dark=0.62)
    elif i == 1:
        lichen(a, r, 7, 7, 4.2, SAGE)
        lichen(a, r, 12, 11, 2.2, SAGE)
    elif i == 2:
        lichen(a, r, 6, 8, 2.8, OCHRE)
        lichen(a, r, 11, 6, 1.8, OCHRE)
        lichen(a, r, 9, 12, 1.4, OCHRE)
    elif i == 3:
        stone(a, r, 6, 7, 7, 5, ROCK_STONE)
        stone(a, r, 12, 10, 4, 3, ROCK_STONE)
    elif i == 4:
        # A flake broken off: a lower, darker place, its far edge in shade, its near edge lit.
        m = blob(r, 8, 8, 6, 4.2, 0.2)
        for x, y in m:
            a.mul(x, y, 0.94)
            if (x, y - 1) not in m:
                a.mul(x, y, 0.74)
            elif (x, y + 1) not in m:
                a.mul(x, y, 1.16)
    elif i == 5:
        crack(a, r, 11, 2, 1.9, 12, dark=0.62, lip=(1, 0))
    elif i == 6:
        for x, y, w, h in [(3, 5, 2, 2), (7, 9, 3, 2), (11, 5, 2, 1), (5, 12, 1, 1), (12, 11, 2, 2)]:
            for dx in range(w):
                for dy in range(h):
                    a.mul(x + dx, y + dy, 1.14 if dy == 0 else 0.9)
                a.mul(x + dx, y + h, 0.76)
    else:
        lichen(a, r, 8, 8, 4.6, PALE)
    return a


def rock_top_large(i, r):
    a = Art(32)
    if i == 0:
        crack(a, r, 3, 8, 0.5, 29, dark=0.6, branches=3)
    elif i == 1:
        # A vein of quartz, a texel or two wide.
        path, _ = zigzag(r, 3, 25, -0.7, 34, (0.1, 0.3), (4, 8))
        for n, (x, y) in enumerate(path):
            a.mul(x, y, (1.24, 1.22, 1.18))
            if (n // 5) % 3 != 1:
                a.mul(x + 1, y, (1.14, 1.13, 1.1))
            a.mul(x, y + 1, 0.9)
    elif i == 2:
        lichen(a, r, 12, 13, 7, SAGE)
        lichen(a, r, 22, 19, 4, SAGE)
        lichen(a, r, 21, 8, 2.6, OCHRE)
        lichen(a, r, 8, 24, 2, OCHRE)
    else:
        crack(a, r, 5, 22, -0.55, 27, dark=0.62, branches=2)
        stone(a, r, 22, 21, 7, 5, ROCK_STONE)
        stone(a, r, 13, 9, 5, 4, ROCK_STONE)
    return a


def rock_wall_small(i, r):
    a = Art(16)
    if i == 0:
        ledge(a, r, 1, 15, 7)
    elif i == 1:
        crack(a, r, 8, 0, 1.45, 14, dark=0.58, lip=(1, 0))
    elif i == 2:
        lichen(a, r, 7, 7, 4, SAGE)
        lichen(a, r, 12, 12, 2, SAGE)
    elif i == 3:
        facet(a, r, 8, 8, 13, 13)
    elif i == 4:
        lichen(a, r, 6, 6, 2.6, OCHRE)
        lichen(a, r, 11, 9, 1.8, OCHRE)
    elif i == 5:
        ledge(a, r, 2, 11, 4)
        ledge(a, r, 7, 15, 11)
    elif i == 6:
        # A run of water, dark, narrower as it goes down.
        for x in range(5, 11):
            n = 15 - abs(x - 7) * 3 - r.randint(0, 3)
            for y in range(0, max(2, n)):
                a.mul(x, y, 0.88 if y < n - 3 or (x + y) % 2 == 0 else 1.0)
    else:
        crack(a, r, 2, 5, 0.7, 13, dark=0.6)
    return a


def rock_wall_large(i, r):
    a = Art(32)
    if i == 0:
        crack(a, r, 14, 0, 1.4, 31, dark=0.56, branches=3, lip=(1, 0))
    elif i == 1:
        ledge(a, r, 1, 20, 9)
        ledge(a, r, 11, 31, 19)
        crack(a, r, 15, 10, 1.7, 9, dark=0.62, branches=0, lip=(1, 0))
    elif i == 2:
        facet(a, r, 11, 13, 19, 21)
        facet(a, r, 24, 20, 12, 15)
        crack(a, r, 12, 3, 1.3, 20, dark=0.62, lip=(1, 0))
    else:
        for x in range(8, 24):
            n = 31 - int(abs(x - 15) * 1.7) - r.randint(0, 6)
            for y in range(0, max(2, n)):
                a.mul(x, y, 0.9 if y < n - 5 or (x + y) % 2 == 0 else 1.0)
        for x in range(13, 17):
            for y in range(0, 24 - abs(x - 15) * 4):
                a.mul(x, y, 0.93)
    return a


# --- basalt: bubbles of the lava, the tops of its columns, ropes, rust ------------------------------------------------
# (Darker than the rest: its factors reach further from 1.)

BASALT_STONE = [(1.42, 1.42, 1.4), (1.18, 1.18, 1.18), (0.95, 0.95, 0.95), (0.7, 0.7, 0.72)]
RUSTY = (1.42, 1.04, 0.84)
SILVER, EMBER, GOLD = (1.55, 1.6, 1.36), (1.75, 1.38, 0.9), (1.8, 1.42, 0.9)  # its lichens


def vesicles(a, r, cx, cy, rx, ry, n):
    """Holes the lava's bubbles have left, lit on their near lip."""
    for _ in range(n):
        t, d = r.uniform(0, 6.28), math.sqrt(r.random())
        x, y = int(cx + math.cos(t) * d * rx), int(cy + math.sin(t) * d * ry)
        a.mul(x, y, 0.62)
        if r.random() < 0.35:
            a.mul(x + 1, y, 0.62)
        a.mul(x, y + 1, 1.18)


def basalt_top_small(i, r):
    a = Art(16)
    if i == 0:
        vesicles(a, r, 8, 8, 6, 5, 9)
    elif i == 1:
        stain(a, r, 8, 8, 6, 4, RUSTY)
    elif i == 2:
        crack(a, r, 3, 4, 0.7, 13, dark=0.6, light=1.16)
    elif i == 3:
        specks(a, r, 8, 8, 6, 4, 16, [1.5, 1.35, 1.7])
    elif i == 4:
        net(a, r, 8, 8, 8, 8, 0.66, lit=1.14, tone=0.08, squash=0.9)
    elif i == 5:
        lichen(a, r, 7, 8, 4, SILVER)
        lichen(a, r, 12, 5, 2, SILVER)
    elif i == 6:
        stone(a, r, 6, 7, 6, 5, BASALT_STONE)
        stone(a, r, 12, 11, 4, 3, BASALT_STONE)
    else:
        lichen(a, r, 6, 6, 2.6, EMBER)
        lichen(a, r, 11, 10, 2, EMBER)
    return a


def basalt_top_large(i, r):
    a = Art(32)
    if i == 0:
        # The tops of columns: many-sided, one sunken, one higher.
        net(a, r, 16, 15, 16, 10, 0.62, lit=1.16, tone=0.1, squash=0.9, fade=0.4)
    elif i == 1:
        # Ropes of old lava: bent ridges one behind another.
        for k in range(7):
            rad = 7 + k * 3
            for t in range(-60, 61):
                ang = math.radians(90 + t * 0.95)
                x, y = 16 + math.cos(ang) * rad * 1.15, 1 + math.sin(ang) * rad
                if abs(t) > 52 - k * 2 and r.random() < 0.5:
                    continue
                a.set(int(x), int(y), 1.24)
                a.set(int(x), int(y) + 1, 0.8)
    elif i == 2:
        crack(a, r, 3, 9, 0.5, 28, dark=0.56, light=1.18, branches=3)
    else:
        # Blocks come off the columns.
        for cx, cy, w, h in [(11, 11, 9, 7), (21, 18, 7, 6), (9, 22, 5, 4), (24, 9, 4, 3)]:
            stone(a, r, cx, cy, w, h, BASALT_STONE, rough=0.16)
    return a


def basalt_wall_small(i, r):
    a = Art(16)
    if i == 0:
        # A piece fallen out of a column.
        for y in range(4, 11):
            for x in range(4, 9):
                a.mul(x, y, 0.62)
            a.mul(9, y, 1.3)
        for x in range(4, 9):
            a.mul(x, 11, 1.34)
    elif i == 1:
        streak(a, r, 8, 6, 15, RUSTY)
    elif i == 2:
        lichen(a, r, 7, 7, 3.6, (1.6, 1.66, 1.36))
    elif i == 3:
        ledge(a, r, 2, 14, 7, 1.3)
    elif i == 4:
        vesicles(a, r, 8, 8, 6, 5, 10)
    elif i == 5:
        crack(a, r, 8, 0, 1.5, 14, dark=0.5, light=1.24, lip=(1, 0))
    elif i == 6:
        lichen(a, r, 6, 6, 2.4, GOLD)
        lichen(a, r, 11, 10, 1.8, GOLD)
    else:
        # Joints across two columns.
        for x, y, w in [(2, 4, 4), (9, 9, 5)]:
            for k in range(w):
                a.mul(x + k, y, 1.34)
                a.mul(x + k, y + 1, 0.72)
    return a


def basalt_wall_large(i, r):
    a = Art(32)
    if i == 0:
        # Pieces fallen out of three columns.
        for x0, x1, y0, y1 in [(5, 9, 6, 17), (10, 14, 10, 20), (19, 23, 3, 12)]:
            for y in range(y0, y1):
                for x in range(x0, x1):
                    a.mul(x, y, 0.62 if y > y0 + 1 else 0.5)
                a.mul(x1, y, 1.26)
            for x in range(x0, x1):
                a.mul(x, y1, 1.4)
    elif i == 1:
        streak(a, r, 13, 13, 30, RUSTY)
    elif i == 2:
        crack(a, r, 14, 0, 1.4, 31, dark=0.5, light=1.24, branches=2, lip=(1, 0))
    else:
        ledge(a, r, 1, 18, 10, 1.3, 0.66)
        ledge(a, r, 13, 31, 21, 1.3, 0.66)
    return a


# --- scree: bigger stones among the small, gaps between them ----------------------------------------------------------

SCREE_STONE = [(168, 162, 156), (146, 140, 134), (118, 113, 108), (88, 84, 80)]
SCREE_LICHEN, SCREE_CRUST = (1.12, 1.18, 0.86), (1.1, 1.16, 0.88)


def scree_top_small(i, r):
    a = Art(16)
    if i == 0:
        stone(a, r, 8, 8, 9, 7, SCREE_STONE, shadow=0.6)
    elif i == 1:
        stone(a, r, 5, 6, 6, 5, SCREE_STONE, shadow=0.6)
        stone(a, r, 11, 10, 7, 5, SCREE_STONE, shadow=0.6)
    elif i == 2:
        stone(a, r, 8, 7, 7, 8, SCREE_STONE, shadow=0.6, rough=0.2)
    elif i == 3:
        for x, y in blob(r, 8, 8, 4.4, 2.4, 0.2):
            a.mul(x, y, 0.62)
    elif i == 4:
        stone(a, r, 8, 8, 9, 7, SCREE_STONE, shadow=0.6)
        lichen(a, r, 7, 6, 2, SCREE_LICHEN)
    elif i == 5:
        for x, y, w, h in [(3, 4, 3, 2), (9, 6, 4, 2), (5, 10, 4, 2), (11, 11, 2, 2)]:
            pebble(a, x, y, w, h, SCREE_STONE, 0.62)
    elif i == 6:
        stain(a, r, 8, 8, 6.4, 4, (0.86, 0.87, 0.86))
    else:
        lichen(a, r, 8, 8, 4, SCREE_CRUST)
    return a


def scree_top_large(i, r):
    a = Art(32)
    if i == 0:
        stone(a, r, 15, 14, 17, 12, SCREE_STONE, shadow=0.58)
        stone(a, r, 26, 22, 7, 5, SCREE_STONE, shadow=0.6)
    elif i == 1:
        for cx, cy, w, h in [(9, 9, 9, 7), (20, 11, 8, 6), (13, 20, 10, 7), (24, 21, 7, 6)]:
            stone(a, r, cx, cy, w, h, SCREE_STONE, shadow=0.6)
    elif i == 2:
        stone(a, r, 14, 15, 20, 8, SCREE_STONE, shadow=0.58, rough=0.14)
        lichen(a, r, 11, 13, 2.6, SCREE_LICHEN)
    else:
        for _ in range(9):
            stone(a, r, r.randint(6, 26), r.randint(6, 25), r.choice([4, 5, 6]), r.choice([3, 4]), SCREE_STONE,
                  shadow=0.62)
    return a


def scree_wall_small(i, r):
    a = Art(16)
    if i < 3:
        stone(a, r, 8, 8, [9, 7, 11][i], [7, 8, 6][i], SCREE_STONE, bury=0.0, shadow=0.55)
    elif i == 3:
        stone(a, r, 5, 6, 6, 5, SCREE_STONE, bury=0.0, shadow=0.58)
        stone(a, r, 11, 11, 7, 5, SCREE_STONE, bury=0.0, shadow=0.58)
    elif i == 4:
        for x, y in blob(r, 8, 8, 4.4, 2.6, 0.2):
            a.mul(x, y, 0.55)
    elif i == 5:
        for x, y, w, h in [(3, 4, 3, 2), (9, 6, 4, 2), (5, 10, 4, 2), (11, 11, 2, 2)]:
            pebble(a, x, y, w, h, SCREE_STONE, 0.6)
    elif i == 6:
        stain(a, r, 8, 8, 7, 4, (0.84, 0.85, 0.84))
    else:
        lichen(a, r, 8, 8, 4, SCREE_CRUST)
    return a


def scree_wall_large(i, r):
    a = Art(32)
    if i == 0:
        stone(a, r, 15, 15, 17, 13, SCREE_STONE, bury=0.0, shadow=0.55)
    elif i == 1:
        for cx, cy, w, h in [(9, 9, 10, 8), (21, 12, 9, 7), (12, 21, 11, 8), (24, 23, 8, 7)]:
            stone(a, r, cx, cy, w, h, SCREE_STONE, bury=0.0, shadow=0.55)
    elif i == 2:
        stone(a, r, 14, 15, 21, 9, SCREE_STONE, bury=0.0, shadow=0.55, rough=0.14)
    else:
        for _ in range(9):
            stone(a, r, r.randint(6, 26), r.randint(6, 26), r.choice([4, 5, 6, 7]), r.choice([4, 5]), SCREE_STONE,
                  bury=0.0, shadow=0.58)
    return a


# --- reef: pores, holes, crusts of algae, sand in its hollows ---------------------------------------------------------

ALGAE, SILT = (0.72, 0.84, 0.66), (0.98, 0.94, 0.8)


def reef_top_small(i, r):
    a = Art(16)
    if i == 0:
        stain(a, r, 8, 8, 6.4, 4.2, (0.9, 0.95, 0.86))
    elif i == 1:
        stain(a, r, 8, 8, 6.4, 4, SILT)
    elif i == 2:
        for x, y in [(4, 5), (8, 4), (11, 7), (6, 9), (10, 11), (3, 10)]:
            a.mul(x, y, 0.5)
            a.mul(x + 1, y, 0.56)
            a.mul(x, y - 1, 1.12)
            a.mul(x + 1, y - 1, 1.12)
    elif i == 3:
        stain(a, r, 8, 8, 5.6, 3.8, ALGAE)
    elif i == 4:
        hole(a, r, 8, 8, 2.8, 2, 0.45)
    elif i == 5:
        crack(a, r, 12, 3, 2.3, 13, dark=0.62)
    elif i == 6:
        crack(a, r, 3, 4, 0.7, 13, dark=0.62)
    else:
        stone(a, r, 8, 8, 8, 6, SAND_STONE)
    return a


def reef_top_large(i, r):
    a = Art(32)
    if i == 0:
        net(a, r, 16, 15, 15, 9, 0.68, lit=1.06)
    elif i == 1:
        crack(a, r, 4, 9, 0.5, 27, dark=0.6, branches=3)
    elif i == 2:
        stain(a, r, 16, 15, 13, 8, SILT)
        specks(a, r, 16, 15, 11, 6, 9, [0.72, 1.16])
    else:
        stain(a, r, 12, 12, 7, 4.6, ALGAE)
        stain(a, r, 22, 20, 4.6, 3.2, ALGAE)
    return a


def reef_wall_small(i, r):
    a = Art(16)
    if i == 0:
        ledge(a, r, 1, 15, 7, 1.12, 0.68)
    elif i == 1:
        crack(a, r, 8, 0, 1.45, 14, dark=0.58, lip=(1, 0))
    elif i in (2, 5):
        return reef_top_small(2, r)
    elif i == 3:
        return reef_top_small(3, r)
    elif i == 4:
        crack(a, r, 2, 5, 0.7, 13, dark=0.6)
    elif i == 6:
        hole(a, r, 8, 8, 3, 2.4, 0.4)
    else:
        stain(a, r, 8, 8, 8, 2.6, (0.84, 0.86, 0.86))
    return a


def reef_wall_large(i, r):
    a = Art(32)
    if i == 0:
        ledge(a, r, 1, 20, 9, 1.12, 0.66)
        ledge(a, r, 12, 31, 20, 1.12, 0.66)
    elif i == 1:
        crack(a, r, 15, 0, 1.45, 31, dark=0.56, branches=2, lip=(1, 0))
    elif i == 2:
        for x, y in [(7, 8), (16, 13), (24, 8), (12, 21), (23, 22)]:
            hole(a, r, x, y, r.uniform(1.6, 2.8), r.uniform(1.4, 2.2))
    else:
        return reef_top_large(3, r)
    return a


KINDS = {
    "rock": (rock_top_small, rock_top_large, rock_wall_small, rock_wall_large),
    "basalt": (basalt_top_small, basalt_top_large, basalt_wall_small, basalt_wall_large),
    "scree": (scree_top_small, scree_top_large, scree_wall_small, scree_wall_large),
    "reef": (reef_top_small, reef_top_large, reef_wall_small, reef_wall_large),
}
