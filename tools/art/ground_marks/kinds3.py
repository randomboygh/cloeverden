from make_marks import *  # noqa
from marks_lib import *  # noqa
from kinds2 import *  # noqa
import make_marks as M

ICE_W = (1.42, 1.22, 1.12)
ICE_D = (0.84, 0.92, 0.97)
ICY = [(214, 236, 248), (184, 218, 238), (150, 194, 222), (116, 164, 200)]
SALTY = [(228, 224, 210), (206, 200, 184), (176, 169, 152), (142, 135, 120)]
SCREES = [(168, 162, 156), (146, 140, 134), (118, 113, 108), (88, 84, 80)]
CINDER = [(98, 92, 90), (74, 69, 68), (56, 52, 52), (40, 37, 38)]
SPH_G = [(122, 124, 66), (98, 100, 54), (70, 72, 42)]
SPH_R = [(148, 88, 62), (122, 70, 50), (88, 52, 40)]
SPH_O = [(158, 128, 74), (130, 103, 58), (94, 74, 44)]
THREAD = (206, 194, 178)


# --- ice --------------------------------------------------------------------------------------------------------

def fissure(a, r, x, y, ang, n, w=ICE_W, branches=2, bend=(0.1, 0.35), seg=(4, 8)):
    """A white crack in the ice: straight runs, a bluer shade beside it."""
    ins = crack(a, r, x, y, ang, n, dark=1.0, light=1.0, branches=0, bend=bend, seg=seg)
    path, knots = zigzag(r, x, y, ang, n, bend, seg)
    lines = [path]
    for kx, ky, ka in knots[1:-1][:branches]:
        q, _ = zigzag(r, kx, ky, ang + r.choice([-1, 1]) * r.uniform(0.6, 1.1), n * r.uniform(0.25, 0.45), bend, seg)
        lines.append(q[1:])
    seen = set()
    for q in lines:
        for k, p in enumerate(q):
            if p in seen:
                continue
            seen.add(p)
            f = 0.5 if k > len(q) - 3 else 1.0
            a.mul(p[0], p[1], 1 + (np.array(w) - 1) * f)
    for x, y in list(seen):
        if (x, y + 1) not in seen:
            a.mul(x, y + 1, (0.9, 0.95, 0.98))


def bubbles(a, r, cx, cy, rx, ry, n):
    for _ in range(n):
        t, d = r.uniform(0, 6.28), math.sqrt(r.random())
        x, y = int(cx + math.cos(t) * d * rx), int(cy + math.sin(t) * d * ry)
        a.mul(x, y, (1.4, 1.2, 1.1))
        if r.random() < 0.3:
            a.mul(x + 1, y, (1.2, 1.1, 1.05))
            a.mul(x + 1, y + 1, (0.88, 0.94, 0.98))


def dust(a, r, cx, cy, rx, ry, c=(1.38, 1.2, 1.12), full=0.8):
    for (x, y), d in blob(r, cx, cy, rx, ry, 0.25).items():
        if d > 0.4 or (d > 0.2 and (x + y) % 2) or ((x + 2 * y) % 4 == 0):
            if r.random() < full:
                a.mul(x, y, c)


def ice_ts(i, r):
    a = Art(16, 16)
    if i == 0:
        for k in range(5):
            an = k * 1.26 + r.uniform(-0.25, 0.25)
            fissure(a, r, 8, 8, an, r.uniform(4, 7), branches=0)
    elif i == 1:
        bubbles(a, r, 8, 8, 6, 5, 11)
    elif i == 2:
        stain(a, r, 8, 8, 6.5, 4.4, ICE_D)
    elif i == 3:
        dust(a, r, 8, 8, 6.5, 4.4)
    elif i == 4:
        fissure(a, r, 1, 5, 0.45, 15, branches=1)
    elif i == 5:
        fissure(a, r, 13, 2, 2.1, 14, branches=1)
    elif i == 6:
        for k in range(3):
            for x, y in line(3 + k * 3, 4 + k, 8 + k * 3, 9 + k):
                a.mul(x, y, (1.2, 1.1, 1.05))
    else:
        stain(a, r, 7, 8, 5, 3.4, ICE_D)
        bubbles(a, r, 9, 8, 5, 4, 6)
    return a


def ice_tl(i, r):
    a = Art(32, 32)
    if i == 0:
        fissure(a, r, 2, 8, 0.5, 31, branches=3)
    elif i == 1:
        fissure(a, r, 4, 26, -0.65, 32, branches=2)
        fissure(a, r, 6, 6, 0.9, 18, branches=0)
    elif i == 2:
        stain(a, r, 16, 15, 13, 8.5, ICE_D)
        bubbles(a, r, 16, 15, 11, 7, 16)
    else:
        dust(a, r, 16, 15, 14, 8)
    return a


def ice_ws(i, r):
    a = Art(16, 16)
    if i == 0:
        streak(a, r, 8, 6, 15, (1.26, 1.13, 1.07))
    elif i == 1:
        fissure(a, r, 8, 0, 1.4, 15, branches=1)
    elif i == 2:
        bubbles(a, r, 8, 8, 5, 6, 10)
    elif i == 3:
        stain(a, r, 8, 8, 8, 3, ICE_D)
    elif i == 4:
        stone(a, r, 8, 8, 6, 5, GREY, bury=0.0, shadow=0.85)
    elif i == 5:
        facet(a, r, 8, 8, 13, 14, 1.08, 0.92)
    elif i == 6:
        ledge(a, r, 1, 15, 7, (1.3, 1.16, 1.1), (0.8, 0.88, 0.94))
    else:
        fissure(a, r, 2, 4, 0.75, 14, branches=1)
    return a


def ice_wl(i, r):
    a = Art(32, 32)
    if i == 0:
        fissure(a, r, 13, 0, 1.35, 32, branches=3)
    elif i == 1:
        streak(a, r, 10, 8, 30, (1.24, 1.12, 1.06))
        streak(a, r, 22, 6, 22, (1.24, 1.12, 1.06))
    elif i == 2:
        facet(a, r, 11, 13, 19, 22, 1.08, 0.9)
        facet(a, r, 24, 20, 12, 15, 1.07, 0.92)
    else:
        ledge(a, r, 1, 20, 9, (1.3, 1.16, 1.1), (0.8, 0.88, 0.94))
        ledge(a, r, 12, 31, 20, (1.3, 1.16, 1.1), (0.8, 0.88, 0.94))
    return a


# --- snow -------------------------------------------------------------------------------------------------------

SN_L = (1.1, 1.08, 1.05)
SN_D = (0.88, 0.92, 0.96)


def snow_ts(i, r):
    a = Art(16, 16)
    if i in (0, 7):
        ripples(a, r, 1, 4 + (i > 0), 14, 3 if i == 0 else 2, 4, amp=1.0, light=np.array(SN_L), dark=np.array(SN_D))
    elif i == 1:
        stone(a, r, 6, 7, 5, 4, GREY, bury=0.35, shadow=0.86)
        stone(a, r, 11, 10, 4, 3, GREY, bury=0.35, shadow=0.86)
    elif i == 2:
        stone(a, r, 8, 8, 7, 5, GREY, bury=0.3, shadow=0.86)
    elif i == 3:
        stain(a, r, 8, 8, 6, 3.6, SN_D)
    elif i == 4:
        # Dry stems through the crust.
        for x, y, n in [(5, 9, 4), (8, 10, 6), (10, 9, 3)]:
            for k in range(n):
                a.put(x + (k > 2), y - k, (156, 136, 92) if k < n - 1 else (188, 166, 114))
            a.mul(x + 1, y + 1, 0.86, over_own=False)
    elif i == 5:
        crack(a, r, 3, 6, 0.45, 12, dark=0.84, light=1.08, branches=1, tint=(0.96, 1.0, 1.04))
    else:
        specks(a, r, 8, 8, 6, 5, 8, [1.14, 0.9])
    return a


def snow_tl(i, r):
    a = Art(32, 32)
    if i == 0:
        ripples(a, r, 2, 4, 28, 5, 5, light=np.array(SN_L), dark=np.array(SN_D))
    elif i == 1:
        stone(a, r, 13, 14, 12, 7, GREY, bury=0.35, shadow=0.86)
        stone(a, r, 23, 19, 6, 4, GREY, bury=0.3, shadow=0.86)
    elif i == 2:
        crack(a, r, 3, 10, 0.4, 28, dark=0.82, light=1.08, branches=2, tint=(0.96, 1.0, 1.04))
    else:
        stain(a, r, 16, 15, 13, 7, SN_D)
    return a


def snow_ws(i, r):
    a = Art(16, 16)
    if i == 0:
        ledge(a, r, 1, 15, 7, SN_L, 0.86)
    elif i == 1:
        crack(a, r, 8, 1, 1.5, 13, dark=0.8, branches=1, lip=(1, 0), tint=(0.95, 1.0, 1.05))
    elif i == 2:
        stone(a, r, 8, 8, 6, 5, GREY, bury=0.0, shadow=0.86)
    elif i == 3:
        stain(a, r, 8, 8, 8, 2.6, (0.9, 0.88, 0.85))
    elif i == 4:
        streak(a, r, 8, 5, 14, (0.86, 0.94, 1.02))
    elif i == 5:
        facet(a, r, 8, 8, 13, 13, 1.06, 0.93)
    elif i == 6:
        ledge(a, r, 2, 10, 4, SN_L, 0.87)
        ledge(a, r, 7, 15, 11, SN_L, 0.87)
    else:
        specks(a, r, 8, 8, 7, 6, 12, [1.12, 0.88])
    return a


def snow_wl(i, r):
    a = Art(32, 32)
    if i == 0:
        ledge(a, r, 1, 20, 8, SN_L, 0.86)
        ledge(a, r, 12, 31, 18, SN_L, 0.86)
    elif i == 1:
        crack(a, r, 14, 0, 1.4, 30, dark=0.78, branches=2, lip=(1, 0), tint=(0.95, 1.0, 1.05))
    elif i == 2:
        stain(a, r, 16, 12, 16, 3, (0.9, 0.88, 0.85))
        stain(a, r, 14, 22, 13, 2.4, (0.92, 0.9, 0.88))
    else:
        facet(a, r, 11, 13, 19, 21, 1.06, 0.93)
        facet(a, r, 24, 20, 12, 15, 1.06, 0.93)
    return a


# --- salt -------------------------------------------------------------------------------------------------------

RIDGE = (1.17, 1.18, 1.2)


def salt_ts(i, r):
    a = Art(16, 16)
    if i == 0:
        star(a, r, 8, 8, 3, 8, dark=1.16, light=0.92, tint=(1.0, 1.01, 1.02))
    elif i == 1:
        for x, y in [(5, 6), (9, 8), (7, 11), (12, 5)]:
            a.put(x, y, (246, 244, 236))
            a.put(x + 1, y, (226, 222, 208))
            a.put(x, y + 1, (206, 200, 184))
            a.put(x + 1, y + 1, (168, 161, 146))
    elif i == 2:
        stain(a, r, 8, 8, 6.5, 4.2, (0.86, 0.83, 0.8))
    elif i == 3:
        crack(a, r, 3, 5, 0.5, 13, dark=0.72, branches=1, tint=(1.0, 0.95, 0.88))
    elif i == 4:
        hole(a, r, 8, 8, 2.4, 1.8, 0.62, [(5, 7, 1.14), (11, 8, 1.12), (6, 11, 1.12), (10, 5, 1.12)])
    elif i == 5:
        stone(a, r, 8, 8, 7, 5, SALTY)
    elif i == 6:
        crack(a, r, 12, 3, 2.3, 13, dark=0.72, branches=1, tint=(1.0, 0.95, 0.88))
    else:
        stain(a, r, 8, 8, 6, 4, (1.1, 1.11, 1.13))
    return a


def salt_tl(i, r):
    a = Art(32, 32)
    if i == 0:
        net(a, r, 16, 15, 16, 10, RIDGE, lit=0.92, tone=0.02)
    elif i == 1:
        dried(a, r, [(12, 13, 9, 5.5), (21, 18, 8, 4.5)], (0.88, 0.87, 0.86), (1.12, 1.13, 1.14), 0.6)
        specks(a, r, 16, 15, 9, 6, 7, [1.2])
    elif i == 2:
        crack(a, r, 4, 9, 0.45, 27, dark=0.72, branches=3, tint=(1.0, 0.95, 0.88))
    else:
        for cx, cy in [(10, 11), (20, 18), (22, 9), (9, 21), (15, 15)]:
            stone(a, r, cx, cy, r.choice([4, 5, 6]), r.choice([3, 4]), SALTY)
    return a


def salt_ws(i, r):
    a = Art(16, 16)
    if i == 0:
        ledge(a, r, 1, 15, 7, 1.2, 0.78)
    elif i == 1:
        crack(a, r, 8, 0, 1.45, 14, dark=0.68, branches=1, lip=(1, 0))
    elif i == 2:
        streak(a, r, 8, 6, 15, (1.26, 1.27, 1.28))
    elif i == 3:
        stone(a, r, 8, 8, 6, 5, SALTY, bury=0.0)
    elif i == 4:
        stain(a, r, 8, 8, 8, 2.4, (1.22, 1.23, 1.24))
    elif i == 5:
        flutes(a, r, 1, 14, 16, 3)
    elif i == 6:
        hole(a, r, 8, 8, 2.6, 2, 0.5)
    else:
        specks(a, r, 8, 8, 7, 6, 12, [1.3, 0.85])
    return a


def salt_wl(i, r):
    a = Art(32, 32)
    if i == 0:
        streak(a, r, 11, 9, 30, (1.24, 1.25, 1.26))
        streak(a, r, 23, 6, 20, (1.24, 1.25, 1.26))
    elif i == 1:
        crack(a, r, 15, 0, 1.45, 31, dark=0.66, branches=2, lip=(1, 0))
    elif i == 2:
        ledge(a, r, 1, 20, 9, 1.2, 0.76)
        ledge(a, r, 12, 31, 20, 1.2, 0.76)
    else:
        flutes(a, r, 2, 28, 32, 6)
    return a


# --- peat -------------------------------------------------------------------------------------------------------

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


def peat_ts(i, r):
    a = Art(16, 16)
    if i == 0:
        moss(a, r, 8, 8, 5.4, 3.8, SPH_G)
    elif i == 1:
        moss(a, r, 7, 8, 4.4, 3.2, SPH_R)
        moss(a, r, 12, 11, 2.2, 1.7, SPH_R)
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
        for x, y in [(4, 5), (9, 4), (12, 8), (6, 10), (10, 12)]:
            a.put(x, y, (232, 228, 214))
            a.put(x + 1, y, (206, 200, 184))
            a.mul(x, y + 1, 0.8, over_own=False)
    elif i == 5:
        root(a, r, 1, 7, 0.3, 13, WOOD, thick=1, side=2)
    elif i == 6:
        moss(a, r, 8, 7, 4.6, 3.4, SPH_O)
    else:
        stain(a, r, 8, 8, 6.4, 4.2, (0.76, 0.76, 0.78))
    return a


def peat_tl(i, r):
    a = Art(32, 32)
    if i == 0:
        moss(a, r, 11, 12, 7.5, 5, SPH_G)
        moss(a, r, 21, 18, 5.5, 3.8, SPH_R)
        moss(a, r, 22, 9, 3, 2.2, SPH_O)
    elif i == 1:
        pool(a, r, 16, 15, 11.5, 6.4)
        moss(a, r, 6, 21, 3.4, 2.4, SPH_G)
    elif i == 2:
        moss(a, r, 9, 19, 5.4, 3.4, SPH_G)
        moss(a, r, 19, 10, 6.4, 4, SPH_O)
        pool(a, r, 22, 21, 6, 3.6)
    else:
        root(a, r, 2, 9, 0.4, 28, WOOD, thick=2, side=4)
    return a


def peat_ws(i, r):
    a = Art(16, 16)
    if i == 0:
        # Fibres of old sedge.
        for x, y, n in [(2, 4, 6), (8, 6, 7), (4, 9, 5), (10, 11, 4), (1, 12, 4)]:
            for k in range(n):
                a.mul(x + k, y + (k > n // 2), 1.26 if k % 4 else 1.12)
    elif i == 1:
        root(a, r, 7, 0, 1.45, 14, WOOD, thick=1, side=2)
    elif i == 2:
        stain(a, r, 8, 8, 8, 2.6, (0.74, 0.74, 0.76))
    elif i == 3:
        # Hollows where the peat has crumbled out.
        hole(a, r, 6, 7, 2.6, 1.8, 0.62)
        hole(a, r, 11, 10, 1.8, 1.4, 0.66)
    elif i == 4:
        streak(a, r, 8, 5, 15, (0.76, 0.76, 0.78))
    elif i == 5:
        crack(a, r, 8, 0, 1.45, 14, dark=0.6, branches=1, lip=(1, 0))
    elif i == 6:
        stone(a, r, 8, 8, 6, 5, GREY, bury=0.0)
    else:
        root(a, r, 1, 6, 0.3, 14, WOOD, thick=1, side=1)
    return a


def peat_wl(i, r):
    a = Art(32, 32)
    if i == 0:
        root(a, r, 14, 0, 1.4, 28, WOOD, thick=2, side=4)
    elif i == 1:
        for _ in range(14):
            x, y, n = r.randint(0, 24), r.randint(3, 28), r.randint(4, 9)
            for k in range(n):
                a.mul(x + k, y + (k > n // 2), 1.24 if k % 4 else 1.12)
    elif i == 2:
        # A stem of an old bog pine lying in it, dark with age.
        for x in range(3, 29):
            y = 13 + round(x * 0.16 + 0.7 * math.sin(x * 0.4))
            for k, c in enumerate([(116, 88, 60), (98, 72, 48), (82, 58, 38), (64, 44, 30)]):
                if 3 <= x - (k == 0) - (k == 3) and x + (k in (0, 3)) < 29:
                    a.put(x, y + k, c if (x * 7 + k * 3) % 11 else (74, 52, 34))
            a.mul(x, y + 4, 0.8, over_own=False)
    else:
        streak(a, r, 11, 8, 30, (0.78, 0.78, 0.8))
        streak(a, r, 22, 5, 22, (0.78, 0.78, 0.8))
    return a


# --- ash --------------------------------------------------------------------------------------------------------

def ash_ts(i, r):
    a = Art(16, 16)
    if i == 0:
        for x, y, w, h in [(3, 5, 2, 2), (8, 4, 1, 1), (10, 8, 3, 2), (6, 11, 2, 1), (13, 5, 1, 1)]:
            pebble(a, x, y, w, h, CINDER)
    elif i == 1:
        ripples(a, r, 1, 4, 14, 3, 4, amp=1.0, light=1.08, dark=0.9)
    elif i == 2:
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
        crack(a, r, 3, 5, 0.55, 13, dark=0.7, branches=1)
    return a


def ash_tl(i, r):
    a = Art(32, 32)
    if i == 0:
        ripples(a, r, 2, 4, 28, 5, 5, light=1.08, dark=0.9)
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


def ash_ws(i, r):
    a = Art(16, 16)
    if i == 0:
        for x, y, w, h in [(1, 7, 2, 1), (4, 6, 2, 2), (7, 8, 2, 1), (10, 7, 3, 2), (14, 8, 1, 1)]:
            pebble(a, x, y, w, h, CINDER)
    elif i == 1:
        stone(a, r, 8, 8, 8, 6, CINDER, bury=0.0)
        for x in range(4, 13):
            a.mul(x, 12, 0.84, over_own=False)
    elif i == 2:
        crack(a, r, 8, 0, 1.45, 14, dark=0.66, branches=1, lip=(1, 0))
    elif i == 3:
        stain(a, r, 8, 8, 8, 2.4, (0.72, 0.7, 0.7))
    elif i == 4:
        flutes(a, r, 1, 14, 16, 3, 0.87, 1.07)
    elif i == 5:
        stain(a, r, 8, 8, 8, 2, (1.12, 1.02, 0.86))
    elif i == 6:
        hole(a, r, 8, 8, 2.6, 2, 0.5)
    else:
        laminae(a, r, 8, 8, 15, 9, 0.3)
    return a


def ash_wl(i, r):
    a = Art(32, 32)
    if i == 0:
        stone(a, r, 14, 14, 13, 10, CINDER, bury=0.0)
        pebble(a, 24, 20, 3, 2, CINDER)
    elif i == 1:
        flutes(a, r, 2, 28, 32, 6, 0.87, 1.07)
    elif i == 2:
        for _ in range(14):
            x = r.randint(1, 28)
            pebble(a, x, 14 + int(3 * math.sin(x * 0.16)) + r.randint(-2, 3), r.choice([1, 2, 2, 3]), r.choice([1, 2]), CINDER)
    else:
        crack(a, r, 15, 0, 1.45, 31, dark=0.64, branches=2, lip=(1, 0))
    return a


# --- scree ------------------------------------------------------------------------------------------------------

def scree_ts(i, r):
    a = Art(16, 16)
    if i == 0:
        stone(a, r, 8, 8, 9, 7, SCREES, shadow=0.6)
    elif i == 1:
        stone(a, r, 5, 6, 6, 5, SCREES, shadow=0.6)
        stone(a, r, 11, 10, 7, 5, SCREES, shadow=0.6)
    elif i == 2:
        stone(a, r, 8, 7, 7, 8, SCREES, shadow=0.6, rough=0.2)
    elif i == 3:
        for (x, y), d in blob(r, 8, 8, 4.4, 2.4, 0.2).items():
            a.mul(x, y, 0.62)
    elif i == 4:
        stone(a, r, 8, 8, 9, 7, SCREES, shadow=0.6)
        lichen(a, r, 7, 6, 2, (1.12, 1.18, 0.86))
    elif i == 5:
        for x, y, w, h in [(3, 4, 3, 2), (9, 6, 4, 2), (5, 10, 4, 2), (11, 11, 2, 2)]:
            pebble(a, x, y, w, h, SCREES, 0.62)
    elif i == 6:
        stain(a, r, 8, 8, 6.4, 4, (0.86, 0.87, 0.86))
    else:
        lichen(a, r, 8, 8, 4, (1.1, 1.16, 0.88))
    return a


def scree_tl(i, r):
    a = Art(32, 32)
    if i == 0:
        stone(a, r, 15, 14, 17, 12, SCREES, shadow=0.58)
        stone(a, r, 26, 22, 7, 5, SCREES, shadow=0.6)
    elif i == 1:
        for cx, cy, w, h in [(9, 9, 9, 7), (20, 11, 8, 6), (13, 20, 10, 7), (24, 21, 7, 6)]:
            stone(a, r, cx, cy, w, h, SCREES, shadow=0.6)
    elif i == 2:
        stone(a, r, 14, 15, 20, 8, SCREES, shadow=0.58, rough=0.14)
        lichen(a, r, 11, 13, 2.6, (1.12, 1.18, 0.86))
    else:
        for _ in range(9):
            stone(a, r, r.randint(6, 26), r.randint(6, 25), r.choice([4, 5, 6]), r.choice([3, 4]), SCREES, shadow=0.62)
    return a


def scree_ws(i, r):
    a = Art(16, 16)
    if i < 3:
        stone(a, r, 8, 8, [9, 7, 11][i], [7, 8, 6][i], SCREES, bury=0.0, shadow=0.55)
    elif i == 3:
        stone(a, r, 5, 6, 6, 5, SCREES, bury=0.0, shadow=0.58)
        stone(a, r, 11, 11, 7, 5, SCREES, bury=0.0, shadow=0.58)
    elif i == 4:
        for (x, y), d in blob(r, 8, 8, 4.4, 2.6, 0.2).items():
            a.mul(x, y, 0.55)
    elif i == 5:
        for x, y, w, h in [(3, 4, 3, 2), (9, 6, 4, 2), (5, 10, 4, 2), (11, 11, 2, 2)]:
            pebble(a, x, y, w, h, SCREES, 0.6)
    elif i == 6:
        stain(a, r, 8, 8, 7, 4, (0.84, 0.85, 0.84))
    else:
        lichen(a, r, 8, 8, 4, (1.1, 1.16, 0.88))
    return a


def scree_wl(i, r):
    a = Art(32, 32)
    if i == 0:
        stone(a, r, 15, 15, 17, 13, SCREES, bury=0.0, shadow=0.55)
    elif i == 1:
        for cx, cy, w, h in [(9, 9, 10, 8), (21, 12, 9, 7), (12, 21, 11, 8), (24, 23, 8, 7)]:
            stone(a, r, cx, cy, w, h, SCREES, bury=0.0, shadow=0.55)
    elif i == 2:
        stone(a, r, 14, 15, 21, 9, SCREES, bury=0.0, shadow=0.55, rough=0.14)
    else:
        for _ in range(9):
            stone(a, r, r.randint(6, 26), r.randint(6, 26), r.choice([4, 5, 6, 7]), r.choice([4, 5]), SCREES, bury=0.0, shadow=0.58)
    return a


# --- mycelium ---------------------------------------------------------------------------------------------------

CAP = [(214, 192, 156), (182, 152, 116), (140, 108, 80)]


def threads(a, r, x, y, ang, n, fans, c=THREAD):
    for k in range(fans):
        for i, (px, py) in enumerate(wander(r, x, y, ang + (k - (fans - 1) / 2) * 0.5 + r.uniform(-0.1, 0.1), n * r.uniform(0.6, 1.0), 0.3, 0.1)):
            if i % 5 != 4:
                a.put(px, py, c if i < n * 0.7 else (168, 154, 140))


def cap(a, x, y, w, ramp=CAP):
    for k in range(w):
        a.put(x + k, y, ramp[0] if 0 < k < w - 1 or w < 3 else ramp[1])
        if w > 2:
            a.put(x + k, y + 1, ramp[1] if 0 < k < w - 1 else ramp[2])
    m = x + w // 2
    a.put(m, y + (2 if w > 2 else 1), (206, 192, 170))
    a.mul(m + 1, y + (2 if w > 2 else 1), 0.7, over_own=False)


def myc_ts(i, r):
    a = Art(16, 16)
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
        specks(a, r, 8, 8, 6.5, 5, 18, [THREAD, (170, 156, 142)])
    elif i == 5:
        stone(a, r, 5, 7, 5, 4, GREY)
        stone(a, r, 11, 10, 6, 4, GREY)
    elif i == 6:
        root(a, r, 1, 7, 0.35, 13, WOOD, thick=1, side=2)
    else:
        stone(a, r, 8, 8, 7, 5, GREY)
    return a


def myc_tl(i, r):
    a = Art(32, 32)
    if i == 0:
        for k in range(8):
            threads(a, r, 16, 15, k * 0.785, 13, 1)
    elif i == 1:
        stain(a, r, 16, 15, 13, 8, (0.78, 0.77, 0.78))
        threads(a, r, 5, 14, 0.1, 20, 3)
    elif i == 2:
        threads(a, r, 2, 16, 0, 26, 5)
    else:
        root(a, r, 2, 9, 0.4, 28, WOOD, thick=2, side=4)
    return a


def myc_ws(i, r):
    a = Art(16, 16)
    if i in (0, 4):
        threads(a, r, 8, 0, 1.55, 13, 3 + (i > 0))
    elif i == 1:
        root(a, r, 7, 0, 1.45, 14, WOOD, thick=1, side=2)
    elif i == 2:
        stone(a, r, 8, 8, 7, 6, GREY, bury=0.0)
    elif i == 3:
        threads(a, r, 3, 0, 1.2, 13, 2)
    elif i == 5:
        stain(a, r, 8, 8, 8, 2.8, (0.76, 0.75, 0.76))
    elif i == 6:
        specks(a, r, 8, 8, 6.5, 6, 16, [THREAD, (170, 156, 142)])
    else:
        crack(a, r, 8, 0, 1.45, 14, dark=0.6, branches=1, lip=(1, 0))
    return a


def myc_wl(i, r):
    a = Art(32, 32)
    if i == 0:
        threads(a, r, 15, 0, 1.55, 27, 6)
    elif i == 1:
        root(a, r, 14, 0, 1.4, 28, WOOD, thick=2, side=4)
    elif i == 2:
        stone(a, r, 14, 14, 13, 10, GREY, bury=0.0)
    else:
        stain(a, r, 16, 12, 14, 5, (0.76, 0.75, 0.76))
        threads(a, r, 9, 0, 1.45, 24, 3)
    return a


M.KINDS.update({
    "ice": (ice_ts, ice_tl, ice_ws, ice_wl),
    "snow": (snow_ts, snow_tl, snow_ws, snow_wl),
    "salt": (salt_ts, salt_tl, salt_ws, salt_wl),
    "peat": (peat_ts, peat_tl, peat_ws, peat_wl),
    "ash": (ash_ts, ash_tl, ash_ws, ash_wl),
    "scree": (scree_ts, scree_tl, scree_ws, scree_wl),
    "mycelium": (myc_ts, myc_tl, myc_ws, myc_wl),
})
