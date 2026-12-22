from make_marks import *  # noqa
from marks_lib import *  # noqa
import make_marks as M


# --- shared -----------------------------------------------------------------------------------------------------

def ripples(a, r, x0, y0, w, rows, gap, amp=1.4, light=1.07, dark=0.9, lens=1.0):
    """Wind's ripples: wavy lines, lit on the crest, dark in the lee, shorter to the patch's top and foot."""
    ph, k = r.uniform(0, 6.28), r.uniform(0.28, 0.4)
    for j in range(rows):
        t = (j + 0.5) / rows * 2 - 1
        half = w / 2 * math.sqrt(max(0.05, 1 - t * t * lens))
        c = x0 + w / 2 + r.uniform(-1.5, 1.5)
        ph += r.uniform(-0.5, 0.5)
        hole = r.randint(int(c - half * 0.6), int(c + half * 0.6)) if half > 6 else -9
        for x in range(int(c - half), int(c + half)):
            if abs(x - hole) < 1:
                continue
            y = int(round(y0 + j * gap + amp * math.sin(x * k + ph)))
            end = min(x - int(c - half), int(c + half) - 1 - x)
            a.mul(x, y, light if end > 1 else 1 + (light - 1) * 0.5)
            a.mul(x, y + 1, dark if end > 1 else 1 - (1 - dark) * 0.5)


def hole(a, r, cx, cy, rx, ry, dark=0.42, crumbs=()):
    a.stands = True
    m = blob(r, cx, cy, rx, ry, 0.08)
    for (x, y), d in m.items():
        a.mul(x, y, dark if d > 0.28 else dark + 0.18)
    for (x, y) in m:
        if (x, y + 1) not in m:
            a.mul(x, y + 1, 1.12)
    for x, y, k in crumbs:
        a.mul(x, y, k)


def twig(a, r, x, y, ang, n, ramp, forks=2):
    p = line(x, y, x + math.cos(ang) * n, y + math.sin(ang) * n)
    for i, (px, py) in enumerate(p):
        a.put(px, py, ramp[1] if i % 5 else ramp[0])
        a.mul(px, py + 1, 0.74, over_own=False)
    for k in range(forks):
        i = r.randint(len(p) // 4, len(p) - 3)
        s = r.choice([-1, 1])
        q = line(p[i][0], p[i][1], p[i][0] + math.cos(ang + s * 0.8) * n * 0.28, p[i][1] + math.sin(ang + s * 0.8) * n * 0.28)
        for px, py in q[1:]:
            a.put(px, py, ramp[1] if s > 0 else ramp[0])


def net(a, r, cx, cy, rad, cell, line_f, lit=1.05, fade=0.55, squash=0.85, tone=0.02):
    """A patch of a net of cracks or ridges: whole in the middle, its lines fewer to the rim."""
    ids, gap = polygons(r, a.w, a.h, cell, squash=squash)
    tones = {}
    line_f = np.array(line_f, float) if not np.isscalar(line_f) else V(line_f)
    m = blob(r, cx, cy, rad, rad * squash, 0.2)
    edges = {}
    for (x, y), d in m.items():
        if not (0 <= x < a.w and 0 <= y < a.h):
            continue
        n = ids[y, x]
        rt = ids[y, (x + 1) % a.w]
        dn = ids[(y + 1) % a.h, x]
        if n != rt or n != dn:
            o = rt if n != rt else dn
            key = (min(n, o), max(n, o))
            if key not in edges:
                edges[key] = r.random()
            if edges[key] < d / fade + 0.25:
                a.mul(x, y, line_f)
                continue
        if n not in tones:
            tones[n] = 1 + r.uniform(-tone, tone)
        a.mul(x, y, tones[n])
        up = ids[(y - 1) % a.h, x] != n or ids[y, (x - 1) % a.w] != n
        if up and d > 0.2:
            a.mul(x, y, lit)


def flutes(a, r, x0, w, h, n, dark=0.88, light=1.07):
    """Grooves the rain has cut down a wall: dark, lit on their right side."""
    for k in range(n):
        x = x0 + int((k + 0.5) * w / n) + r.randint(-1, 1)
        top, end = r.randint(0, h // 5), h - r.randint(0, h // 3)
        for y in range(top, end):
            if r.random() < 0.1:
                x += r.choice([-1, 1])
            f = 0.5 if y < top + 2 or y > end - 3 else 1.0
            a.mul(x, y, 1 - (1 - dark) * f)
            a.mul(x + 1, y, 1 + (light - 1) * f)


def streak(a, r, cx, w, n, c):
    """A run down a wall: lanes of their own length, broken to their ends."""
    c = np.array(c, float)
    for x in range(int(cx - w / 2), int(cx + w / 2) + 1):
        side = 1 - abs(x - cx) / (w / 2 + 1)
        end = int(n * (0.35 + 0.65 * side) * r.uniform(0.7, 1.0))
        for y in range(0, end):
            if y > end * 0.7 and (x + y) % 2:
                continue
            a.mul(x, y, 1 + (c - 1) * (1.0 if side > 0.4 else 0.6))


def laminae(a, r, cx, cy, w, h, lean, gap=3, light=1.06, dark=0.92):
    """Slanted layers within a lens (a dune's inside)."""
    for (x, y), d in blob(r, cx, cy, w / 2, h / 2, 0.08).items():
        k = int(math.floor(y - (x - cx) * lean)) % gap
        if k == 0:
            a.mul(x, y, dark)
        elif k == 1:
            a.mul(x, y, light)


def specks(a, r, cx, cy, rx, ry, n, cs):
    for _ in range(n):
        t, d = r.uniform(0, 6.28), math.sqrt(r.random())
        c = r.choice(cs)
        x, y = int(cx + math.cos(t) * d * rx), int(cy + math.sin(t) * d * ry)
        if isinstance(c, tuple) and max(c) > 3:
            a.put(x, y, c)
        else:
            a.mul(x, y, c)


def leaf(a, x, y, c, flip=False):
    d = tuple(int(v * 0.72) for v in c)
    s = -1 if flip else 1
    a.put(x, y, c)
    a.put(x + s, y, c)
    a.put(x + s, y + 1, d)
    a.put(x + 2 * s, y + 1, d)
    a.mul(x, y + 1, 0.8, over_own=False)


# --- sand -------------------------------------------------------------------------------------------------------

SANDST = [(1.1, 1.12, 1.2), (0.95, 0.94, 0.99), (0.8, 0.77, 0.8), (0.64, 0.6, 0.62)]


def sand_ts(i, r):
    a = Art(16, 16)
    if i == 0:
        ripples(a, r, 1, 4, 14, 3, 4, amp=1.0)
    elif i == 1:
        pebble(a, 4, 5, 3, 2, SANDST)
        pebble(a, 9, 9, 2, 1, GREY)
        pebble(a, 6, 11, 2, 1, SANDST)
        pebble(a, 11, 4, 1, 1, GREY)
    elif i == 2:
        stone(a, r, 8, 8, 9, 6, SANDST, bury=0.3)
        for x in range(1, 6):
            a.mul(x, 11, 1.06)
    elif i == 3:
        stone(a, r, 5, 7, 5, 4, SANDST, bury=0.3)
        stone(a, r, 11, 10, 6, 4, SANDST, bury=0.3)
    elif i == 4:
        stain(a, r, 8, 8, 6.5, 4, (0.9, 0.88, 0.85))
    elif i == 5:
        hole(a, r, 8, 7, 2.6, 1.8, 0.5, [(5, 10, 1.08), (7, 11, 0.9), (9, 10, 1.1), (11, 11, 1.06), (6, 12, 1.08), (10, 12, 0.9)])
    elif i == 6:
        for x, y, c in [(4, 5, (236, 224, 200)), (5, 5, (212, 194, 164)), (10, 8, (150, 128, 98)), (7, 12, (236, 222, 196)), (12, 4, (158, 136, 106)), (13, 12, (228, 210, 180)), (12, 12, (236, 224, 200))]:
            a.put(x, y, c)
            a.mul(x, y + 1, 0.86, over_own=False)
    else:
        ripples(a, r, 2, 5, 11, 2, 5, amp=1.0)
    return a


def sand_tl(i, r):
    a = Art(32, 32)
    if i == 0:
        ripples(a, r, 2, 4, 28, 5, 5)
    elif i == 1:
        stone(a, r, 14, 14, 15, 9, SANDST, bury=0.32)
        stone(a, r, 25, 19, 5, 4, SANDST)
        pebble(a, 6, 22, 2, 1, GREY)
        pebble(a, 20, 24, 2, 1, SANDST)
        for x in range(4, 22):
            a.mul(x, 18 + (x % 3 == 0), 1.05)
    elif i == 2:
        # A long ridge the wind has blown, lit before its crest, in shade behind it.
        for x in range(1, 31):
            y = int(round(15 + 3.4 * math.sin(x * 0.2 + 0.6) + 1.2 * math.sin(x * 0.47)))
            end = min(x - 1, 30 - x)
            for k, f in enumerate([1.05, 1.09, 0.87, 0.93, 0.97]):
                if k < 2 + min(3, end // 3):
                    a.mul(x, y - 1 + k, f if end > 2 else 1 + (f - 1) * 0.5)
        ripples(a, r, 6, 22, 16, 1, 5)
    else:
        ripples(a, r, 1, 8, 22, 4, 5)
        stone(a, r, 23, 21, 6, 4, SANDST)
    return a


def sand_ws(i, r):
    a = Art(16, 16)
    if i == 0:
        laminae(a, r, 8, 8, 16, 9, 0.35)
    elif i == 1:
        for x, y in [(3, 6), (8, 4), (12, 7)]:
            hole(a, r, x, y, 1.7, 1.4, 0.5)
    elif i == 2:
        for x, y, w, h in [(1, 7, 2, 1), (4, 6, 2, 2), (7, 8, 2, 1), (10, 7, 3, 2), (14, 8, 1, 1), (6, 5, 1, 1)]:
            pebble(a, x, y, w, h, SANDST if (x % 2) else GREY)
    elif i == 3:
        crack(a, r, 8, 1, 1.5, 12, dark=0.72, branches=1, lip=(1, 0))
    elif i == 4:
        stone(a, r, 8, 8, 8, 6, SANDST, bury=0.0)
    elif i == 5:
        laminae(a, r, 8, 7, 15, 8, -0.3)
    elif i == 6:
        stain(a, r, 8, 8, 8, 2.4, (0.98, 0.88, 0.76))
    else:
        flutes(a, r, 2, 12, 15, 3, 0.9, 1.05)
    return a


def sand_wl(i, r):
    a = Art(32, 32)
    if i == 0:
        laminae(a, r, 16, 14, 32, 17, 0.32, gap=4)
    elif i == 1:
        for x, y in [(6, 8), (13, 6), (20, 9), (26, 7), (10, 14), (17, 15)]:
            hole(a, r, x, y, r.uniform(1.6, 2.2), 1.5, 0.48)
    elif i == 2:
        stone(a, r, 13, 14, 14, 9, SANDST, bury=0.0)
        pebble(a, 24, 18, 3, 2, SANDST)
        pebble(a, 5, 22, 2, 1, GREY)
    else:
        flutes(a, r, 3, 26, 30, 5, 0.9, 1.05)
    return a


# --- clay -------------------------------------------------------------------------------------------------------

def clay_ts(i, r):
    a = Art(16, 16)
    if i == 0:
        star(a, r, 8, 8, 3, 7)
    elif i == 1:
        pebble(a, 4, 5, 3, 2, RUST)
        pebble(a, 9, 9, 2, 2, RUST)
        pebble(a, 6, 12, 1, 1, RUST)
        pebble(a, 12, 4, 2, 1, RUST)
    elif i == 2:
        crack(a, r, 3, 5, 0.55, 12, dark=0.74, branches=1)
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
        stone(a, r, 8, 8, 8, 6, RUST)
    elif i == 6:
        crack(a, r, 12, 3, 2.2, 12, dark=0.74, branches=1)
    else:
        stain(a, r, 8, 8, 6, 3.6, (1.1, 1.11, 1.12))
    return a


def clay_tl(i, r):
    a = Art(32, 32)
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
        stone(a, r, 12, 12, 10, 7, RUST)
        stone(a, r, 21, 19, 6, 5, RUST)
        pebble(a, 8, 20, 3, 2, RUST)
        pebble(a, 24, 11, 2, 1, RUST)
    return a


def clay_ws(i, r):
    a = Art(16, 16)
    if i == 0:
        crack(a, r, 8, 0, 1.45, 14, dark=0.68, branches=1, lip=(1, 0))
    elif i == 1:
        flutes(a, r, 1, 14, 16, 3)
    elif i == 2:
        ledge(a, r, 1, 15, 7, 1.12, 0.76)
    elif i == 3:
        stone(a, r, 8, 8, 8, 6, RUST, bury=0.0)
    elif i == 4:
        hole(a, r, 8, 8, 2.8, 2.2, 0.48)
    elif i == 5:
        streak(a, r, 8, 6, 15, (1.14, 1.15, 1.16))
    elif i == 6:
        ledge(a, r, 2, 10, 4, 1.12, 0.78)
        ledge(a, r, 7, 15, 11, 1.12, 0.78)
    else:
        for x, y, w, h in [(2, 6, 2, 1), (5, 7, 3, 2), (10, 6, 2, 2), (13, 8, 2, 1)]:
            pebble(a, x, y, w, h, RUST)
    return a


def clay_wl(i, r):
    a = Art(32, 32)
    if i == 0:
        crack(a, r, 15, 0, 1.45, 31, dark=0.66, branches=2, lip=(1, 0))
    elif i == 1:
        flutes(a, r, 2, 28, 32, 6)
    elif i == 2:
        ledge(a, r, 1, 21, 10, 1.12, 0.74)
        ledge(a, r, 12, 31, 20, 1.12, 0.74)
    else:
        streak(a, r, 11, 9, 30, (1.13, 1.14, 1.15))
        streak(a, r, 22, 6, 20, (0.88, 0.85, 0.83))
    return a


# --- basalt -----------------------------------------------------------------------------------------------------

BAS_F = [(1.42, 1.42, 1.4), (1.18, 1.18, 1.18), (0.95, 0.95, 0.95), (0.7, 0.7, 0.72)]
RUSTY = (1.42, 1.04, 0.84)


def vesicles(a, r, cx, cy, rx, ry, n):
    for _ in range(n):
        t, d = r.uniform(0, 6.28), math.sqrt(r.random())
        x, y = int(cx + math.cos(t) * d * rx), int(cy + math.sin(t) * d * ry)
        a.mul(x, y, 0.62)
        if r.random() < 0.35:
            a.mul(x + 1, y, 0.62)
        a.mul(x, y + 1, 1.18)


def basalt_ts(i, r):
    # (Vesicles are lit on their near lip.)
    a = Art(16, 16)
    if i == 0:
        vesicles(a, r, 8, 8, 6, 5, 9)
    elif i == 1:
        stain(a, r, 8, 8, 6, 4, RUSTY)
    elif i == 2:
        crack(a, r, 3, 4, 0.7, 13, dark=0.6, light=1.16, branches=1)
    elif i == 3:
        specks(a, r, 8, 8, 6, 4, 16, [1.5, 1.35, 1.7])
    elif i == 4:
        net(a, r, 8, 8, 8, 8, 0.66, lit=1.14, tone=0.08, squash=0.9)
    elif i == 5:
        lichen(a, r, 7, 8, 4, (1.55, 1.6, 1.36))
        lichen(a, r, 12, 5, 2, (1.55, 1.6, 1.36))
    elif i == 6:
        stone(a, r, 6, 7, 6, 5, BAS_F)
        stone(a, r, 12, 11, 4, 3, BAS_F)
    else:
        lichen(a, r, 6, 6, 2.6, (1.75, 1.38, 0.9))
        lichen(a, r, 11, 10, 2, (1.75, 1.38, 0.9))
    return a


def basalt_tl(i, r):
    a = Art(32, 32)
    if i == 0:
        # The tops of columns: six-sided, one sunken, one higher.
        net(a, r, 16, 15, 16, 10, 0.62, lit=1.16, tone=0.1, squash=0.9, fade=0.4)
    elif i == 1:
        # Ropes of old lava: bent ridges one behind another.
        for k in range(7):
            rad = 7 + k * 3
            for t in range(-60, 61):
                an = math.radians(90 + t * 0.95)
                x, y = 16 + math.cos(an) * rad * 1.15, 1 + math.sin(an) * rad
                if abs(t) > 52 - k * 2 and r.random() < 0.5:
                    continue
                a.set(int(x), int(y), V(1.24))
                a.set(int(x), int(y) + 1, V(0.8))
    elif i == 2:
        crack(a, r, 3, 9, 0.5, 28, dark=0.56, light=1.18, branches=3)
    else:
        # Blocks come off the columns.
        for cx, cy, w, h in [(11, 11, 9, 7), (21, 18, 7, 6), (9, 22, 5, 4), (24, 9, 4, 3)]:
            stone(a, r, cx, cy, w, h, BAS_F, rough=0.16)
    return a


def basalt_ws(i, r):
    a = Art(16, 16)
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
        ledge(a, r, 2, 14, 7, 1.3, 0.7)
    elif i == 4:
        vesicles(a, r, 8, 8, 6, 5, 10)
    elif i == 5:
        crack(a, r, 8, 0, 1.5, 14, dark=0.5, light=1.24, branches=1, lip=(1, 0))
    elif i == 6:
        lichen(a, r, 6, 6, 2.4, (1.8, 1.42, 0.9))
        lichen(a, r, 11, 10, 1.8, (1.8, 1.42, 0.9))
    else:
        for x, y, w in [(2, 4, 4), (9, 9, 5)]:
            for k in range(w):
                a.mul(x + k, y, 1.34)
                a.mul(x + k, y + 1, 0.72)
    return a


def basalt_wl(i, r):
    a = Art(32, 32)
    if i == 0:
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


M.KINDS.update({
    "sand": (sand_ts, sand_tl, sand_ws, sand_wl),
    "clay": (clay_ts, clay_tl, clay_ws, clay_wl),
    "basalt": (basalt_ts, basalt_tl, basalt_ws, basalt_wl),
})
