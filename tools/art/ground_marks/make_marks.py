"""The marks of the natural ground: per kind of ground a strip of pictures (see README)."""
import math
import random
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, __file__.rsplit("/", 1)[0])
from marks_lib import *  # noqa: F401,F403

GREY = [(172, 165, 156), (147, 140, 132), (122, 115, 108), (94, 88, 82)]
TAN = [(214, 190, 150), (188, 162, 122), (158, 133, 98), (126, 104, 76)]
RUST = [(196, 150, 126), (170, 124, 102), (140, 98, 80), (108, 74, 60)]
WOOD = [(168, 131, 92), (136, 101, 68), (98, 70, 46)]
OLDWOOD = [(176, 164, 144), (142, 128, 108), (104, 90, 74)]
MOSS = [(118, 146, 74), (92, 120, 58), (66, 90, 46)]
ROCK_F = [(1.17, 1.17, 1.16), (1.05, 1.05, 1.05), (0.92, 0.92, 0.93), (0.76, 0.76, 0.79)]
ONE = np.ones(3)


def V(x):
    return np.array((x, x, x), float)


def seeds(base, n):
    return [random.Random(f"{base}:{i}") for i in range(n)]


# --- soil -------------------------------------------------------------------------------------------------------

def soil_top_small(i, r):
    a = Art(16, 16)
    if i == 0:
        stone(a, r, 7.5, 8, 9, 7, GREY)
        pebble(a, 13, 11, 2, 1, GREY)
    elif i == 1:
        pebble(a, 3, 4, 3, 2, GREY)
        pebble(a, 9, 8, 2, 2, GREY)
        pebble(a, 5, 11, 2, 1, GREY)
        pebble(a, 12, 3, 1, 1, GREY)
    elif i == 2:
        crack(a, r, 3, 5, 0.5, 11, dark=0.68, branches=1)
    elif i == 3:
        root(a, r, 1, 6, 0.35, 13, WOOD, thick=2, side=1)
    elif i == 4:
        stain(a, r, 8, 8, 6.5, 4, (0.84, 0.83, 0.82))
    elif i == 5:
        # A mouse's hole: dark, crumbs of the soil thrown out before it.
        for (x, y), d in blob(r, 8, 7, 3.2, 2.3, 0.08).items():
            a.mul(x, y, 0.42 if d > 0.3 else 0.6)
        for x, y, k in [(5, 10, 1.2), (7, 11, 1.14), (9, 10, 1.22), (11, 11, 1.12), (4, 8, 1.12), (12, 9, 1.16), (8, 12, 1.1), (10, 12, 1.18)]:
            a.mul(x, y, k)
    elif i == 6:
        # Clods: lumps lit above, dark under.
        for cx, cy, w in [(4, 5, 4), (9, 8, 5), (6, 12, 3), (12, 4, 3)]:
            for x in range(w):
                a.mul(cx + x, cy, 1.13)
                a.mul(cx + x + (0 if x else 1), cy + 1, 0.8)
    else:
        crack(a, r, 12, 4, 2.4, 11, dark=0.7, branches=1)
        pebble(a, 4, 5, 2, 1, GREY)
        pebble(a, 11, 11, 2, 2, GREY)
    return a


def soil_top_large(i, r):
    a = Art(32, 32)
    if i == 0:
        crack(a, r, 4, 9, 0.5, 26, dark=0.68, branches=3)
    elif i == 1:
        stone(a, r, 11, 12, 12, 9, GREY)
        stone(a, r, 22, 19, 7, 6, GREY)
        pebble(a, 18, 8, 3, 2, GREY)
        pebble(a, 8, 21, 2, 2, GREY)
        pebble(a, 26, 12, 2, 1, GREY)
        pebble(a, 14, 24, 2, 1, GREY)
    elif i == 2:
        root(a, r, 2, 9, 0.45, 27, WOOD, thick=2, side=3)
    else:
        stain(a, r, 16, 15, 13, 8, (0.86, 0.85, 0.84))
        for _ in range(7):
            pebble(a, r.randint(6, 25), r.randint(8, 22), r.choice([1, 2, 2, 3]), r.choice([1, 1, 2]), GREY)
    return a


def soil_wall_small(i, r):
    a = Art(16, 16)
    if i == 0:
        stone(a, r, 8, 8, 9, 8, GREY, bury=0.0, shadow=0.66)
    elif i == 1:
        stone(a, r, 5, 6, 5, 4, GREY, bury=0.0)
        stone(a, r, 11, 10, 6, 5, GREY, bury=0.0)
    elif i == 2:
        root(a, r, 7, 0, 1.45, 14, WOOD, thick=1, side=2)
    elif i == 3:
        # A lens of gravel.
        for x, y, w, h in [(1, 7, 2, 1), (3, 6, 3, 2), (7, 7, 2, 2), (6, 9, 2, 1), (10, 6, 2, 2), (13, 7, 2, 1), (4, 9, 1, 1), (12, 9, 1, 1)]:
            pebble(a, x, y, w, h, GREY)
    elif i == 4:
        for (x, y), d in blob(r, 8, 8, 3, 2.6, 0.08).items():
            a.mul(x, y, 0.4 if d > 0.28 else 0.58)
        for x in range(6, 10):
            a.mul(x, 11, 1.14)
    elif i == 5:
        crack(a, r, 8, 1, 1.5, 12, dark=0.66, branches=1, lip=(1, 0))
    elif i == 6:
        stain(a, r, 8, 8, 7, 3, (0.85, 0.83, 0.8))
    else:
        for x, y, w, h in [(3, 4, 3, 2), (10, 11, 2, 2), (12, 5, 1, 1), (5, 12, 1, 1)]:
            pebble(a, x, y, w, h, GREY)
    return a


def soil_wall_large(i, r):
    a = Art(32, 32)
    if i == 0:
        stone(a, r, 14, 14, 15, 12, GREY, bury=0.0, shadow=0.64)
        stone(a, r, 26, 21, 6, 5, GREY, bury=0.0)
        pebble(a, 4, 22, 3, 2, GREY)
    elif i == 1:
        root(a, r, 14, 0, 1.4, 28, WOOD, thick=2, side=4)
    elif i == 2:
        for _ in range(16):
            x = r.randint(1, 28)
            pebble(a, x, 13 + int(3 * math.sin(x * 0.16)) + r.randint(-2, 3), r.choice([1, 2, 2, 3]), r.choice([1, 2]), GREY)
    else:
        crack(a, r, 15, 2, 1.45, 26, dark=0.66, branches=2, lip=(1, 0))
        stone(a, r, 24, 9, 6, 5, GREY, bury=0.0)
    return a


# --- rock --------------------------------------------------------------------------------------------------------

SAGE = (1.17, 1.2, 0.93)
OCHRE = (1.24, 1.06, 0.72)
PALE = (1.24, 1.24, 1.16)
DARKL = (0.8, 0.84, 0.76)


def ledge(a, r, x0, x1, y, light=1.16, dark=0.7, wave=1):
    """A step in the rock's face: a lit edge, its shadow under it."""
    light, dark = np.ones(3) * light, np.ones(3) * dark
    h = y
    for x in range(x0, x1):
        if r.random() < 0.18:
            h += r.choice([-1, 1]) * wave
            h = max(y - 2, min(y + 2, h))
        end = min(x - x0, x1 - 1 - x)
        a.mul(x, h, light if end > 0 else 1 + (light - 1) * 0.4)
        if end > 0:
            a.mul(x, h + 1, dark)
        if end > 2:
            a.mul(x, h + 2, 1 - (1 - dark) * 0.35)


def facet(a, r, cx, cy, w, h, light=1.07, dark=0.9):
    """A broken face of the rock: a lit plane beside a shaded one, along a slanted edge."""
    lean = r.uniform(-0.5, 0.5)
    for (x, y), d in blob(r, cx, cy, w / 2, h / 2, 0.25).items():
        side = (x - cx) - (y - cy) * lean
        a.mul(x, y, light if side < 0 else dark)


def rock_top_small(i, r):
    a = Art(16, 16)
    if i == 0:
        crack(a, r, 2, 4, 0.6, 14, dark=0.62, branches=1)
    elif i == 1:
        lichen(a, r, 7, 7, 4.2, SAGE)
        lichen(a, r, 12, 11, 2.2, SAGE)
    elif i == 2:
        lichen(a, r, 6, 8, 2.8, OCHRE)
        lichen(a, r, 11, 6, 1.8, OCHRE)
        lichen(a, r, 9, 12, 1.4, OCHRE)
    elif i == 3:
        stone(a, r, 6, 7, 7, 5, ROCK_F)
        stone(a, r, 12, 10, 4, 3, ROCK_F)
    elif i == 4:
        # A flake broken off: a lit edge bent round a lower, darker place.
        for (x, y), d in blob(r, 8, 8, 6, 4.2, 0.2).items():
            a.mul(x, y, 0.94)
        m = blob(random.Random(3), 8, 8, 6, 4.2, 0.2)
        for (x, y) in m:
            if (x, y - 1) not in m:
                a.mul(x, y, 0.74)
            elif (x, y + 1) not in m:
                a.mul(x, y, 1.16)
    elif i == 5:
        crack(a, r, 11, 2, 1.9, 12, dark=0.62, branches=1, lip=(1, 0))
    elif i == 6:
        for x, y, w, h in [(3, 5, 2, 2), (7, 9, 3, 2), (11, 5, 2, 1), (5, 12, 1, 1), (12, 11, 2, 2)]:
            for jj in range(h):
                for ii in range(w):
                    a.mul(x + ii, y + jj, 1.14 if jj == 0 else 0.9)
            for ii in range(w):
                a.mul(x + ii, y + h, 0.76)
    else:
        lichen(a, r, 8, 8, 4.6, PALE)
    return a


def rock_top_large(i, r):
    a = Art(32, 32)
    if i == 0:
        crack(a, r, 3, 8, 0.5, 29, dark=0.6, branches=3)
    elif i == 1:
        # A quartz vein across, a texel or two wide.
        p, _ = zigzag(r, 3, 25, -0.7, 34, (0.1, 0.3), (4, 8))
        for n, (x, y) in enumerate(p):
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
        stone(a, r, 22, 21, 7, 5, ROCK_F)
        stone(a, r, 13, 9, 5, 4, ROCK_F)
    return a


def rock_wall_small(i, r):
    a = Art(16, 16)
    if i == 0:
        ledge(a, r, 1, 15, 7)
    elif i == 1:
        crack(a, r, 8, 0, 1.45, 14, dark=0.58, branches=1, lip=(1, 0))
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
        crack(a, r, 2, 5, 0.7, 13, dark=0.6, branches=1)
    return a


def rock_wall_large(i, r):
    a = Art(32, 32)
    if i == 0:
        crack(a, r, 14, 0, 1.4, 31, dark=0.56, branches=3, lip=(1, 0))
    elif i == 1:
        ledge(a, r, 1, 20, 9)
        ledge(a, r, 11, 31, 19)
        crack(a, r, 15, 10, 1.7, 9, dark=0.62, branches=0, lip=(1, 0))
    elif i == 2:
        facet(a, r, 11, 13, 19, 21)
        facet(a, r, 24, 20, 12, 15)
        crack(a, r, 12, 3, 1.3, 20, dark=0.62, branches=1, lip=(1, 0))
    else:
        for x in range(8, 24):
            n = 31 - int(abs(x - 15) * 1.7) - r.randint(0, 6)
            for y in range(0, max(2, n)):
                a.mul(x, y, 0.9 if y < n - 5 or (x + y) % 2 == 0 else 1.0)
        for x in range(13, 17):
            for y in range(0, 24 - abs(x - 15) * 4):
                a.mul(x, y, 0.93)
    return a


KINDS = {
    "soil": (soil_top_small, soil_top_large, soil_wall_small, soil_wall_large),
    "rock": (rock_top_small, rock_top_large, rock_wall_small, rock_wall_large),
}


def strip(kind):
    ts, tl, ws, wl = KINDS[kind]
    return {
        "ts": [ts(i, random.Random(f"{kind}ts{i}")) for i in range(8)],
        "tl": [tl(i, random.Random(f"{kind}tl{i}")) for i in range(4)],
        "ws": [ws(i, random.Random(f"{kind}ws{i}")) for i in range(8)],
        "wl": [wl(i, random.Random(f"{kind}wl{i}")) for i in range(4)],
    }
