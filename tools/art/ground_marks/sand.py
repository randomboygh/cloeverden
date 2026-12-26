"""Marks of the loose and the dried grounds: sand, clay, salt and ash. A kind has four functions, `top_small` and
`top_large` of level ground, `wall_small` and `wall_large` of walls, each drawing its picture number `i`."""
import math

from art import (Art, GREY, SAND_STONE, crack, dried, flutes, gravel, hole, laminae, ledge, net, pebble, ripples,
                 specks, stain, star, stone, streak)


# --- sand: the wind's ripples and ridges, stones half blown over, crumbs of shell, slanted layers ---------------------

def sand_top_small(i, r):
    a = Art(16)
    if i == 0:
        ripples(a, r, 1, 4, 14, 3, 4, amp=1.0)
    elif i == 1:
        pebble(a, 4, 5, 3, 2, SAND_STONE)
        pebble(a, 9, 9, 2, 1, GREY)
        pebble(a, 6, 11, 2, 1, SAND_STONE)
        pebble(a, 11, 4, 1, 1, GREY)
    elif i == 2:
        stone(a, r, 8, 8, 9, 6, SAND_STONE, bury=0.3)
        for x in range(1, 6):
            a.mul(x, 11, 1.06)
    elif i == 3:
        stone(a, r, 5, 7, 5, 4, SAND_STONE, bury=0.3)
        stone(a, r, 11, 10, 6, 4, SAND_STONE, bury=0.3)
    elif i == 4:
        stain(a, r, 8, 8, 6.5, 4, (0.9, 0.88, 0.85))
    elif i == 5:
        hole(a, r, 8, 7, 2.6, 1.8, 0.5, [(5, 10, 1.08), (7, 11, 0.9), (9, 10, 1.1), (11, 11, 1.06), (6, 12, 1.08),
                                         (10, 12, 0.9)])
    elif i == 6:
        # Crumbs of shell and grit.
        for x, y, c in [(4, 5, (236, 224, 200)), (5, 5, (212, 194, 164)), (10, 8, (150, 128, 98)),
                        (7, 12, (236, 222, 196)), (12, 4, (158, 136, 106)), (13, 12, (228, 210, 180)),
                        (12, 12, (236, 224, 200))]:
            a.put(x, y, c)
            a.mul(x, y + 1, 0.86, over_own=False)
    else:
        ripples(a, r, 2, 5, 11, 2, 5, amp=1.0)
    return a


def sand_top_large(i, r):
    a = Art(32)
    if i == 0:
        ripples(a, r, 2, 4, 28, 5, 5)
    elif i == 1:
        stone(a, r, 14, 14, 15, 9, SAND_STONE, bury=0.32)
        stone(a, r, 25, 19, 5, 4, SAND_STONE)
        pebble(a, 6, 22, 2, 1, GREY)
        pebble(a, 20, 24, 2, 1, SAND_STONE)
        for x in range(4, 22):
            a.mul(x, 18 + (x % 3 == 0), 1.05)
    elif i == 2:
        # A long ridge the wind has blown, lit before its crest, in shade behind it.
        for x in range(1, 31):
            y = int(round(15 + 3.4 * math.sin(x * 0.2 + 0.6) + 1.2 * math.sin(x * 0.47)))
            end = min(x - 1, 30 - x)
            for k, f in enumerate([1.05, 1.09, 0.87, 0.93, 0.97][:2 + min(3, end // 3)]):
                a.mul(x, y - 1 + k, f if end > 2 else 1 + (f - 1) * 0.5)
        ripples(a, r, 6, 22, 16, 1, 5)
    else:
        ripples(a, r, 1, 8, 22, 4, 5)
        stone(a, r, 23, 21, 6, 4, SAND_STONE)
    return a


def sand_wall_small(i, r):
    a = Art(16)
    if i == 0:
        laminae(a, r, 8, 8, 16, 9, 0.35)
    elif i == 1:
        # Burrows of bees.
        for x, y in [(3, 6), (8, 4), (12, 7)]:
            hole(a, r, x, y, 1.7, 1.4, 0.5)
    elif i == 2:
        for x, y, w, h in [(1, 7, 2, 1), (4, 6, 2, 2), (7, 8, 2, 1), (10, 7, 3, 2), (14, 8, 1, 1), (6, 5, 1, 1)]:
            pebble(a, x, y, w, h, SAND_STONE if x % 2 else GREY)
    elif i == 3:
        crack(a, r, 8, 1, 1.5, 12, dark=0.72, lip=(1, 0))
    elif i == 4:
        stone(a, r, 8, 8, 8, 6, SAND_STONE, bury=0.0)
    elif i == 5:
        laminae(a, r, 8, 7, 15, 8, -0.3)
    elif i == 6:
        stain(a, r, 8, 8, 8, 2.4, (0.98, 0.88, 0.76))
    else:
        flutes(a, r, 2, 12, 15, 3, 0.9, 1.05)
    return a


def sand_wall_large(i, r):
    a = Art(32)
    if i == 0:
        laminae(a, r, 16, 14, 32, 17, 0.32, gap=4)
    elif i == 1:
        for x, y in [(6, 8), (13, 6), (20, 9), (26, 7), (10, 14), (17, 15)]:
            hole(a, r, x, y, r.uniform(1.6, 2.2), 1.5, 0.48)
    elif i == 2:
        stone(a, r, 13, 14, 14, 9, SAND_STONE, bury=0.0)
        pebble(a, 24, 18, 3, 2, SAND_STONE)
        pebble(a, 5, 22, 2, 1, GREY)
    else:
        flutes(a, r, 3, 26, 30, 5, 0.9, 1.05)
    return a


# --- clay: cracks of dried mud, a puddle's trace, the rain's grooves --------------------------------------------------

RUST_STONE = [(196, 150, 126), (170, 124, 102), (140, 98, 80), (108, 74, 60)]


def clay_top_small(i, r):
    a = Art(16)
    if i == 0:
        star(a, r, 8, 8, 3, 7)
    elif i == 1:
        for x, y, w, h in [(4, 5, 3, 2), (9, 9, 2, 2), (6, 12, 1, 1), (12, 4, 2, 1)]:
            pebble(a, x, y, w, h, RUST_STONE)
    elif i == 2:
        crack(a, r, 3, 5, 0.55, 12, dark=0.74)
    elif i == 3:
        stain(a, r, 8, 8, 6.5, 4, (0.88, 0.85, 0.83))
    elif i == 4:
        # Flakes of dried mud, curled up at the rim.
        for x, y, w in [(3, 5, 4), (9, 8, 4), (5, 11, 3)]:
            for k in range(w):
                a.mul(x + k, y, 1.12)
                a.mul(x + k, y + 1, 1.04)
                a.mul(x + k, y + 2, 0.76)
    elif i == 5:
        stone(a, r, 8, 8, 8, 6, RUST_STONE)
    elif i == 6:
        crack(a, r, 12, 3, 2.2, 12, dark=0.74)
    else:
        stain(a, r, 8, 8, 6, 3.6, (1.1, 1.11, 1.12))
    return a


def clay_top_large(i, r):
    a = Art(32)
    if i == 0:
        star(a, r, 16, 15, 5, 13, dark=0.76)
    elif i == 1:
        crack(a, r, 4, 9, 0.45, 26, dark=0.74, branches=3)
    elif i == 2:
        # A puddle not long dried: darker mud with its first cracks.
        dried(a, r, [(12, 13, 9, 5.5), (21, 18, 8, 4.5)], (0.94, 0.92, 0.91))
        star(a, r, 13, 14, 3, 7, dark=0.8)
        star(a, r, 22, 18, 3, 5, dark=0.84)
    else:
        stone(a, r, 12, 12, 10, 7, RUST_STONE)
        stone(a, r, 21, 19, 6, 5, RUST_STONE)
        pebble(a, 8, 20, 3, 2, RUST_STONE)
        pebble(a, 24, 11, 2, 1, RUST_STONE)
    return a


def clay_wall_small(i, r):
    a = Art(16)
    if i == 0:
        crack(a, r, 8, 0, 1.45, 14, dark=0.68, lip=(1, 0))
    elif i == 1:
        flutes(a, r, 1, 14, 16, 3)
    elif i == 2:
        ledge(a, r, 1, 15, 7, 1.12, 0.76)
    elif i == 3:
        stone(a, r, 8, 8, 8, 6, RUST_STONE, bury=0.0)
    elif i == 4:
        hole(a, r, 8, 8, 2.8, 2.2, 0.48)
    elif i == 5:
        streak(a, r, 8, 6, 15, (1.14, 1.15, 1.16))
    elif i == 6:
        ledge(a, r, 2, 10, 4, 1.12, 0.78)
        ledge(a, r, 7, 15, 11, 1.12, 0.78)
    else:
        for x, y, w, h in [(2, 6, 2, 1), (5, 7, 3, 2), (10, 6, 2, 2), (13, 8, 2, 1)]:
            pebble(a, x, y, w, h, RUST_STONE)
    return a


def clay_wall_large(i, r):
    a = Art(32)
    if i == 0:
        crack(a, r, 15, 0, 1.45, 31, branches=2, lip=(1, 0))
    elif i == 1:
        flutes(a, r, 2, 28, 32, 6)
    elif i == 2:
        ledge(a, r, 1, 21, 10, 1.12, 0.74)
        ledge(a, r, 12, 31, 20, 1.12, 0.74)
    else:
        streak(a, r, 11, 9, 30, (1.13, 1.14, 1.15))
        streak(a, r, 22, 6, 20, (0.88, 0.85, 0.83))
    return a


# --- salt: a net of ridges, a dried pan, crystals, white runs down its walls ------------------------------------------

SALT_STONE = [(228, 224, 210), (206, 200, 184), (176, 169, 152), (142, 135, 120)]
SEAM = (1.0, 0.95, 0.88)  # a crack's own shade in the salt


RIDGE = (1.24, 1.25, 1.27)  # the white rim salt grows along the edges of its plates


def salt_top_small(i, r):
    a = Art(16)
    if i == 0:
        # A low swell of the crust.
        stain(a, r, 8, 7, 6, 2.6, (1.12, 1.13, 1.15))
        stain(a, r, 9, 10, 5.4, 1.4, (0.84, 0.83, 0.84))
    elif i == 1:
        # Crystals.
        for x, y in [(5, 6), (9, 8), (7, 11), (12, 5)]:
            a.mul(x, y, 1.26)
            a.mul(x + 1, y, 1.16)
            a.mul(x, y + 1, 0.92)
            a.mul(x + 1, y + 1, 0.76)
    elif i == 2:
        stain(a, r, 8, 8, 6.5, 4.2, (0.87, 0.85, 0.83))
    elif i == 3:
        crack(a, r, 3, 5, 0.5, 13, dark=0.72, tint=SEAM)
    elif i == 4:
        # Where a spring of brine came up: a damp eye in a white rim.
        dried(a, r, [(8, 8, 4.6, 3.2)], RIDGE)
        stain(a, r, 8, 8, 3.2, 2.0, (0.66, 0.66, 0.66))
    elif i == 5:
        # Damp come through in spots.
        for x, y, w in [(4, 6, 2.6), (10, 5, 1.8), (9, 11, 3.0)]:
            stain(a, r, x, y, w, w * 0.6, (0.88, 0.85, 0.84))
    elif i == 6:
        crack(a, r, 12, 3, 2.3, 13, dark=0.72, tint=SEAM)
    else:
        stain(a, r, 8, 8, 6, 4, (1.17, 1.18, 1.2))
    return a


def salt_top_large(i, r):
    a = Art(32)
    if i == 0:
        # Plates with raised white rims.
        net(a, r, 16, 15, 16, 9, RIDGE, lit=0.84, tone=0.04)
    elif i == 1:
        # A pan the brine stood in, rosy still, its shore white.
        dried(a, r, [(12, 13, 10, 6), (21, 18, 9, 5)], RIDGE)
        dried(a, r, [(12, 13, 8.6, 4.8), (21, 18, 7.6, 3.8)], (0.94, 0.87, 0.89))
        stain(a, r, 13, 14, 6, 3, (0.95, 0.91, 0.93))
    elif i == 2:
        net(a, r, 16, 16, 15, 12, (0.76, 0.72, 0.67), lit=1.09, tone=0.03)
    else:
        # A swell of the crust pushed up from below, broken along its top.
        stain(a, r, 16, 13, 12, 5.5, (1.13, 1.14, 1.16))
        stain(a, r, 17, 20, 11, 2.6, (0.86, 0.85, 0.86))
        crack(a, r, 5, 12, 0.12, 22, dark=0.68, branches=3, tint=SEAM)
    return a


def salt_wall_small(i, r):
    a = Art(16)
    if i == 0:
        ledge(a, r, 1, 15, 7, 1.2, 0.78)
    elif i == 1:
        crack(a, r, 8, 0, 1.45, 14, dark=0.68, lip=(1, 0))
    elif i == 2:
        streak(a, r, 8, 6, 15, (1.26, 1.27, 1.28))
    elif i == 3:
        stone(a, r, 8, 8, 6, 5, SALT_STONE, bury=0.0)
    elif i == 4:
        stain(a, r, 8, 8, 8, 2.4, (1.22, 1.23, 1.24))
    elif i == 5:
        flutes(a, r, 1, 14, 16, 3)
    elif i == 6:
        hole(a, r, 8, 8, 2.6, 2, 0.5)
    else:
        specks(a, r, 8, 8, 7, 6, 12, [1.3, 0.85])
    return a


def salt_wall_large(i, r):
    a = Art(32)
    if i == 0:
        streak(a, r, 11, 9, 30, (1.24, 1.25, 1.26))
        streak(a, r, 23, 6, 20, (1.24, 1.25, 1.26))
    elif i == 1:
        crack(a, r, 15, 0, 1.45, 31, branches=2, lip=(1, 0))
    elif i == 2:
        ledge(a, r, 1, 20, 9, 1.2, 0.76)
        ledge(a, r, 12, 31, 20, 1.2, 0.76)
    else:
        flutes(a, r, 2, 28, 32, 6)
    return a


# --- ash: cinders, ripples, what a few drops have pitted, layers of its falls -----------------------------------------

CINDER = [(98, 92, 90), (74, 69, 68), (56, 52, 52), (40, 37, 38)]


def ash_top_small(i, r):
    a = Art(16)
    if i == 0:
        for x, y, w, h in [(3, 5, 2, 2), (8, 4, 1, 1), (10, 8, 3, 2), (6, 11, 2, 1), (13, 5, 1, 1)]:
            pebble(a, x, y, w, h, CINDER)
    elif i == 1:
        ripples(a, r, 1, 4, 14, 3, 4, amp=1.0, light=1.08)
    elif i == 2:
        # Pits of the first drops of rain.
        for x, y in [(4, 5), (9, 7), (12, 4), (6, 11), (11, 12)]:
            a.mul(x, y, 0.72)
            a.mul(x, y + 1, 1.14)
            a.mul(x + 1, y, 0.86)
            a.mul(x - 1, y, 1.08)
    elif i == 3:
        stain(a, r, 8, 9, 5.4, 3.4, (0.86, 0.85, 0.85))
        pebble(a, 6, 6, 2, 1, CINDER)
        pebble(a, 10, 8, 2, 2, CINDER)
    elif i == 4:
        stone(a, r, 8, 8, 8, 6, CINDER)
    elif i == 5:
        stain(a, r, 8, 8, 6.4, 4, (0.8, 0.79, 0.79))
    elif i == 6:
        stain(a, r, 8, 8, 6.4, 3.8, (1.12, 1.11, 1.1))
    else:
        crack(a, r, 3, 5, 0.55, 13, dark=0.7)
    return a


def ash_top_large(i, r):
    a = Art(32)
    if i == 0:
        ripples(a, r, 2, 4, 28, 5, 5, light=1.08)
    elif i == 1:
        stone(a, r, 13, 13, 12, 9, CINDER)
        stone(a, r, 23, 19, 5, 4, CINDER)
        pebble(a, 6, 20, 2, 2, CINDER)
        pebble(a, 24, 9, 2, 1, CINDER)
    elif i == 2:
        crack(a, r, 4, 9, 0.45, 27, dark=0.68, branches=3)
    else:
        for _ in range(12):
            pebble(a, r.randint(4, 27), r.randint(5, 25), r.choice([1, 2, 2, 3]), r.choice([1, 1, 2]), CINDER)
    return a


def ash_wall_small(i, r):
    a = Art(16)
    if i == 0:
        for x, y, w, h in [(1, 7, 2, 1), (4, 6, 2, 2), (7, 8, 2, 1), (10, 7, 3, 2), (14, 8, 1, 1)]:
            pebble(a, x, y, w, h, CINDER)
    elif i == 1:
        stone(a, r, 8, 8, 8, 6, CINDER, bury=0.0)
        for x in range(4, 13):
            a.mul(x, 12, 0.84, over_own=False)
    elif i == 2:
        crack(a, r, 8, 0, 1.45, 14, lip=(1, 0))
    elif i == 3:
        stain(a, r, 8, 8, 8, 2.4, (0.72, 0.7, 0.7))
    elif i == 4:
        flutes(a, r, 1, 14, 16, 3, 0.87)
    elif i == 5:
        stain(a, r, 8, 8, 8, 2, (1.12, 1.02, 0.86))
    elif i == 6:
        hole(a, r, 8, 8, 2.6, 2, 0.5)
    else:
        laminae(a, r, 8, 8, 15, 9, 0.3)
    return a


def ash_wall_large(i, r):
    a = Art(32)
    if i == 0:
        stone(a, r, 14, 14, 13, 10, CINDER, bury=0.0)
        pebble(a, 24, 20, 3, 2, CINDER)
    elif i == 1:
        flutes(a, r, 2, 28, 32, 6, 0.87)
    elif i == 2:
        gravel(a, r, 14, 14, CINDER)
    else:
        crack(a, r, 15, 0, 1.45, 31, dark=0.64, branches=2, lip=(1, 0))
    return a


KINDS = {
    "sand": (sand_top_small, sand_top_large, sand_wall_small, sand_wall_large),
    "clay": (clay_top_small, clay_top_large, clay_wall_small, clay_wall_large),
    "salt": (salt_top_small, salt_top_large, salt_wall_small, salt_wall_large),
    "ash": (ash_top_small, ash_top_large, ash_wall_small, ash_wall_large),
}
