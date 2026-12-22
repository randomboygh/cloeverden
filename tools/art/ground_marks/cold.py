"""Marks of ice and snow. A kind has four functions, `top_small` and `top_large` of level ground, `wall_small` and
`wall_large` of walls, each drawing its picture number `i`."""
import math

import numpy as np

from art import Art, GREY, blob, crack, facet, ledge, line, ripples, specks, stain, stone, streak, zigzag


# --- ice: white cracks, bubbles, clear and frosted places -------------------------------------------------------------

WHITE = (1.42, 1.22, 1.12)
CLEAR = (0.84, 0.92, 0.97)  # where one looks deeper into it


def fissure(a, r, x, y, ang, length, branches=2):
    """A white crack in the ice: straight runs, a bluer shade beside it, another one hardly seen under it."""
    bend, seg = (0.1, 0.35), (4, 8)
    crack(a, r, x, y, ang, length, dark=1.0, light=1.0, branches=0, bend=bend, seg=seg)
    path, knots = zigzag(r, x, y, ang, length, bend, seg)
    lines = [path]
    for kx, ky in knots[1:-1][:branches]:
        side = ang + r.choice([-1, 1]) * r.uniform(0.6, 1.1)
        lines.append(zigzag(r, kx, ky, side, length * r.uniform(0.25, 0.45), bend, seg)[0][1:])
    seen = set()
    for q in lines:
        for k, p in enumerate(q):
            if p not in seen:
                seen.add(p)
                a.mul(*p, 1 + (np.array(WHITE) - 1) * (0.5 if k > len(q) - 3 else 1.0))
    for px, py in seen:
        if (px, py + 1) not in seen:
            a.mul(px, py + 1, (0.9, 0.95, 0.98))


def bubbles(a, r, cx, cy, rx, ry, n):
    for _ in range(n):
        t, d = r.uniform(0, 6.28), math.sqrt(r.random())
        x, y = int(cx + math.cos(t) * d * rx), int(cy + math.sin(t) * d * ry)
        a.mul(x, y, (1.4, 1.2, 1.1))
        if r.random() < 0.3:
            a.mul(x + 1, y, (1.2, 1.1, 1.05))
            a.mul(x + 1, y + 1, (0.88, 0.94, 0.98))


def frost(a, r, cx, cy, rx, ry):
    """Snow blown over the ice, thin at its rim."""
    for (x, y), d in blob(r, cx, cy, rx, ry, 0.25).items():
        if d > 0.4 or (d > 0.2 and (x + y) % 2) or ((x + 2 * y) % 4 == 0):
            if r.random() < 0.8:
                a.mul(x, y, (1.38, 1.2, 1.12))


def ice_top_small(i, r):
    a = Art(16)
    if i == 0:
        for k in range(5):
            fissure(a, r, 8, 8, k * 1.26 + r.uniform(-0.25, 0.25), r.uniform(4, 7), 0)
    elif i == 1:
        bubbles(a, r, 8, 8, 6, 5, 11)
    elif i == 2:
        stain(a, r, 8, 8, 6.5, 4.4, CLEAR)
    elif i == 3:
        frost(a, r, 8, 8, 6.5, 4.4)
    elif i == 4:
        fissure(a, r, 1, 5, 0.45, 15, 1)
    elif i == 5:
        fissure(a, r, 13, 2, 2.1, 14, 1)
    elif i == 6:
        # Scratches.
        for k in range(3):
            for x, y in line(3 + k * 3, 4 + k, 8 + k * 3, 9 + k):
                a.mul(x, y, (1.2, 1.1, 1.05))
    else:
        stain(a, r, 7, 8, 5, 3.4, CLEAR)
        bubbles(a, r, 9, 8, 5, 4, 6)
    return a


def ice_top_large(i, r):
    a = Art(32)
    if i == 0:
        fissure(a, r, 2, 8, 0.5, 31, 3)
    elif i == 1:
        fissure(a, r, 4, 26, -0.65, 32)
        fissure(a, r, 6, 6, 0.9, 18, 0)
    elif i == 2:
        stain(a, r, 16, 15, 13, 8.5, CLEAR)
        bubbles(a, r, 16, 15, 11, 7, 16)
    else:
        frost(a, r, 16, 15, 14, 8)
    return a


ICE_LIT, ICE_SHADE = (1.3, 1.16, 1.1), (0.8, 0.88, 0.94)


def ice_wall_small(i, r):
    a = Art(16)
    if i == 0:
        streak(a, r, 8, 6, 15, (1.26, 1.13, 1.07))
    elif i == 1:
        fissure(a, r, 8, 0, 1.4, 15, 1)
    elif i == 2:
        bubbles(a, r, 8, 8, 5, 6, 10)
    elif i == 3:
        stain(a, r, 8, 8, 8, 3, CLEAR)
    elif i == 4:
        stone(a, r, 8, 8, 6, 5, GREY, bury=0.0, shadow=0.85)
    elif i == 5:
        facet(a, r, 8, 8, 13, 14, 1.08, 0.92)
    elif i == 6:
        ledge(a, r, 1, 15, 7, ICE_LIT, ICE_SHADE)
    else:
        fissure(a, r, 2, 4, 0.75, 14, 1)
    return a


def ice_wall_large(i, r):
    a = Art(32)
    if i == 0:
        fissure(a, r, 13, 0, 1.35, 32, 3)
    elif i == 1:
        streak(a, r, 10, 8, 30, (1.24, 1.12, 1.06))
        streak(a, r, 22, 6, 22, (1.24, 1.12, 1.06))
    elif i == 2:
        facet(a, r, 11, 13, 19, 22, 1.08)
        facet(a, r, 24, 20, 12, 15, 1.07, 0.92)
    else:
        ledge(a, r, 1, 20, 9, ICE_LIT, ICE_SHADE)
        ledge(a, r, 12, 31, 20, ICE_LIT, ICE_SHADE)
    return a


# --- snow: the wind's ripples, stones showing, dry stems, a crack in the crust ----------------------------------------

SNOW_LIT, SNOW_SHADE = (1.1, 1.08, 1.05), (0.88, 0.92, 0.96)


def snow_top_small(i, r):
    a = Art(16)
    if i == 0:
        ripples(a, r, 1, 4, 14, 3, 4, 1.0, SNOW_LIT, SNOW_SHADE)
    elif i == 1:
        stone(a, r, 6, 7, 5, 4, GREY, bury=0.35, shadow=0.86)
        stone(a, r, 11, 10, 4, 3, GREY, bury=0.35, shadow=0.86)
    elif i == 2:
        stone(a, r, 8, 8, 7, 5, GREY, bury=0.3, shadow=0.86)
    elif i == 3:
        stain(a, r, 8, 8, 6, 3.6, SNOW_SHADE)
    elif i == 4:
        # Dry stems through the crust.
        for x, y, n in [(5, 9, 4), (8, 10, 6), (10, 9, 3)]:
            for k in range(n):
                a.put(x + (k > 2), y - k, (156, 136, 92) if k < n - 1 else (188, 166, 114))
            a.mul(x + 1, y + 1, 0.86, over_own=False)
    elif i == 5:
        crack(a, r, 3, 6, 0.45, 12, dark=0.84, tint=(0.96, 1.0, 1.04))
    elif i == 6:
        specks(a, r, 8, 8, 6, 5, 8, [1.14, 0.9])
    else:
        ripples(a, r, 1, 5, 14, 2, 4, 1.0, SNOW_LIT, SNOW_SHADE)
    return a


def snow_top_large(i, r):
    a = Art(32)
    if i == 0:
        ripples(a, r, 2, 4, 28, 5, 5, light=SNOW_LIT, dark=SNOW_SHADE)
    elif i == 1:
        stone(a, r, 13, 14, 12, 7, GREY, bury=0.35, shadow=0.86)
        stone(a, r, 23, 19, 6, 4, GREY, bury=0.3, shadow=0.86)
    elif i == 2:
        crack(a, r, 3, 10, 0.4, 28, dark=0.82, branches=2, tint=(0.96, 1.0, 1.04))
    else:
        stain(a, r, 16, 15, 13, 7, SNOW_SHADE)
    return a


def snow_wall_small(i, r):
    a = Art(16)
    if i == 0:
        ledge(a, r, 1, 15, 7, SNOW_LIT, 0.86)
    elif i == 1:
        crack(a, r, 8, 1, 1.5, 13, dark=0.8, lip=(1, 0), tint=(0.95, 1.0, 1.05))
    elif i == 2:
        stone(a, r, 8, 8, 6, 5, GREY, bury=0.0, shadow=0.86)
    elif i == 3:
        stain(a, r, 8, 8, 8, 2.6, (0.9, 0.88, 0.85))
    elif i == 4:
        streak(a, r, 8, 5, 14, (0.86, 0.94, 1.02))
    elif i == 5:
        facet(a, r, 8, 8, 13, 13, 1.06, 0.93)
    elif i == 6:
        ledge(a, r, 2, 10, 4, SNOW_LIT, 0.87)
        ledge(a, r, 7, 15, 11, SNOW_LIT, 0.87)
    else:
        specks(a, r, 8, 8, 7, 6, 12, [1.12, 0.88])
    return a


def snow_wall_large(i, r):
    a = Art(32)
    if i == 0:
        ledge(a, r, 1, 20, 8, SNOW_LIT, 0.86)
        ledge(a, r, 12, 31, 18, SNOW_LIT, 0.86)
    elif i == 1:
        crack(a, r, 14, 0, 1.4, 30, dark=0.78, branches=2, lip=(1, 0), tint=(0.95, 1.0, 1.05))
    elif i == 2:
        stain(a, r, 16, 12, 16, 3, (0.9, 0.88, 0.85))
        stain(a, r, 14, 22, 13, 2.4, (0.92, 0.9, 0.88))
    else:
        facet(a, r, 11, 13, 19, 21, 1.06, 0.93)
        facet(a, r, 24, 20, 12, 15, 1.06, 0.93)
    return a


KINDS = {
    "ice": (ice_top_small, ice_top_large, ice_wall_small, ice_wall_large),
    "snow": (snow_top_small, snow_top_large, snow_wall_small, snow_wall_large),
}
