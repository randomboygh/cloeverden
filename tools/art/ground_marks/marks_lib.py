"""Drawing helpers of the ground marks: small pixel pictures held as factors of the ground's own colour (a stain, a
crack) or as colours of their own (a stone, a root)."""
import math
import random

import numpy as np

NEUTRAL = 128
# The alpha of a factor's texel, and that of the first texel of a picture lit from above, which stands upright on the
# screen whichever way the camera looks (a crack or a root lies as it lies).
FLAT, STANDS = 128, 100


class Art:
    """A picture of w by h texels: `f` the factor of the ground's colour a texel, or where `own` its own colour."""

    def __init__(self, w, h, wrap=False):
        self.w, self.h, self.wrap = w, h, wrap
        self.f = np.ones((h, w, 3))
        self.own = np.zeros((h, w), bool)
        self.stands = False

    def _at(self, x, y):
        if self.wrap:
            return x % self.w, y % self.h
        if 0 <= x < self.w and 0 <= y < self.h:
            return x, y
        return None

    def mul(self, x, y, c, over_own=True):
        p = self._at(x, y)
        if p and (over_own or not self.own[p[1], p[0]]):
            self.f[p[1], p[0]] *= c

    def put(self, x, y, c):
        p = self._at(x, y)
        if p:
            self.f[p[1], p[0]] = np.array(c, float) / 255.0
            self.own[p[1], p[0]] = True

    def set(self, x, y, c):
        p = self._at(x, y)
        if p:
            self.f[p[1], p[0]] = c
            self.own[p[1], p[0]] = False

    def lay(self, x, y, c):
        """Colour `c` of its own, or factors of the ground's where it is no more than a few."""
        if max(c) > 4:
            self.put(x, y, c)
        else:
            self.set(x, y, np.array(c, float))

    def rgba(self):
        out = np.zeros((self.h, self.w, 4), np.uint8)
        scale = np.where(self.own[..., None], 255.0, float(NEUTRAL))
        out[..., :3] = np.clip(np.round(self.f * scale), 0, 255)
        out[..., 3] = np.where(self.own, 255, FLAT)
        if self.stands:
            assert not self.own[0, 0]
            out[0, 0, 3] = STANDS
        return out


def line(x0, y0, x1, y1):
    x0, y0, x1, y1 = (int(round(v)) for v in (x0, y0, x1, y1))
    dx, dy = abs(x1 - x0), -abs(y1 - y0)
    sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
    e = dx + dy
    out = []
    while True:
        out.append((x0, y0))
        if x0 == x1 and y0 == y1:
            return out
        e2 = 2 * e
        if e2 >= dy:
            e += dy
            x0 += sx
        if e2 <= dx:
            e += dx
            y0 += sy


def zigzag(r, x, y, ang, length, bend=(0.25, 0.65), seg=(3, 6)):
    """A crack's path: straight runs that turn to one side and back; the texels in order and the knots."""
    pts, knots = [], [(x, y, ang)]
    sgn = r.choice([-1, 1])
    left = length
    while left > 0:
        s = min(left, r.uniform(*seg))
        a = ang + sgn * r.uniform(*bend)
        sgn = -sgn
        nx, ny = x + math.cos(a) * s, y + math.sin(a) * s
        run = line(x, y, nx, ny)
        pts += run if not pts else run[1:]
        x, y = nx, ny
        knots.append((x, y, a))
        left -= s
    out = []
    for p in pts:
        if not out or out[-1] != p:
            out.append(p)
    return out, knots


def crack(art, r, x, y, ang, length, dark=0.66, light=1.08, branches=1, tint=(1.0, 0.98, 0.96), lip=(0, 1), bend=(0.25, 0.65), seg=(3, 6)):
    """A crack, dark in it, lit on the lip `lip` of it, thinner to its ends, with a branch or two."""
    path, knots = zigzag(r, x, y, ang, length, bend, seg)
    lines = [(path, dark)]
    ks = knots[1:-1]
    r.shuffle(ks)
    for kx, ky, ka in ks[:branches]:
        a = ang + r.choice([-1, 1]) * r.uniform(0.7, 1.2)
        p, _ = zigzag(r, kx, ky, a, length * r.uniform(0.25, 0.5), bend, seg)
        lines.append((p[1:], dark + (1 - dark) * 0.25))
    inside = {}
    for p, d in lines:
        n = len(p)
        for i, q in enumerate(p):
            end = min(i, n - 1 - i) if p is path else n - 1 - i
            k = d if end >= 2 else d + (1 - d) * (0.45 if end == 0 else 0.2)
            inside[q] = min(inside.get(q, 1.0), k)
    for (px, py), k in inside.items():
        art.mul(px, py, np.array(tint) * k)
    if light != 1.0:
        for (px, py) in inside:
            q = (px + lip[0], py + lip[1])
            if q not in inside and r.random() < 0.8:
                art.mul(q[0], q[1], light)
    return inside


def star(art, r, cx, cy, arms, length, dark=0.74, light=1.06, tint=(1.0, 0.98, 0.96)):
    """Cracks from one spot, as mud dries: `arms` of them, each bent a little, forked at its end now and then."""
    a0 = r.uniform(0, math.tau)
    inside = {}
    for k in range(arms):
        a = a0 + (k + r.uniform(-0.22, 0.22)) * math.tau / arms
        p, knots = zigzag(r, cx, cy, a, length * r.uniform(0.7, 1.1), (0.08, 0.35), (3, 5))
        lines = [p]
        if r.random() < 0.55 and len(knots) > 2:
            kx, ky, ka = knots[-2]
            lines.append(zigzag(r, kx, ky, a + r.choice([-1, 1]) * r.uniform(0.8, 1.1), length * 0.4, (0.05, 0.25), (3, 5))[0][1:])
        for q in lines:
            for i, xy in enumerate(q):
                d = dark if i < len(q) - 2 else dark + (1 - dark) * 0.45
                inside[xy] = d if abs(d - 1) > abs(inside.get(xy, 1.0) - 1) else inside[xy]
    for (x, y), d in inside.items():
        art.mul(x, y, np.array(tint) * d)
    for (x, y) in inside:
        if (x, y + 1) not in inside and r.random() < 0.8:
            art.mul(x, y + 1, light)


def radial(r, rough, n=4):
    """A smooth random radius over the angle, about 1."""
    hs = [(k, r.uniform(-1, 1) * rough / k ** 0.6, r.uniform(0, math.tau)) for k in range(2, 2 + n)]
    return lambda a: 1.0 + sum(m * math.sin(k * a + p) for k, m, p in hs)


def blob(r, cx, cy, rx, ry, rough=0.18):
    """The texels of a rounded patch, each with how deep in it is (0 at the rim, 1 in the middle)."""
    f = radial(r, rough)
    out = {}
    for y in range(int(cy - ry * 1.6) - 1, int(cy + ry * 1.6) + 2):
        for x in range(int(cx - rx * 1.6) - 1, int(cx + rx * 1.6) + 2):
            dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
            d = math.hypot(dx, dy) / f(math.atan2(dy, dx))
            if d < 1.0:
                out[(x, y)] = 1.0 - d
    return out


def dried(art, r, parts, c, rim=None, broken=0.5):
    """What a puddle leaves as it dries: a patch of several rounds `parts` (cx, cy, rx, ry), `rim` of its own in places."""
    m = {}
    for cx, cy, rx, ry in parts:
        for xy, d in blob(r, cx, cy, rx, ry, 0.2).items():
            m[xy] = max(d, m.get(xy, 0.0))
    for x, y in m:
        edge = any(q not in m for q in [(x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)])
        if edge and r.random() < (broken if rim is not None else 0.35):
            if rim is not None:
                art.mul(x, y, rim)
            continue
        art.mul(x, y, c)


def stain(art, r, cx, cy, rx, ry, c, rough=0.2, soft=0.25, drop=0.35):
    """A patch a shade off, its rim broken texel by texel."""
    c = np.array(c, float)
    for (x, y), d in blob(r, cx, cy, rx, ry, rough).items():
        if d < soft and r.random() < drop:
            continue
        art.mul(x, y, 1 + (c - 1) * (1.0 if d > soft else 0.7), over_own=False)


def shade_of(ramp, k):
    return ramp[max(0, min(len(ramp) - 1, int(k * len(ramp))))]


def stone(art, r, cx, cy, w, h, ramp, bury=0.25, shadow=0.7, rough=0.1, rim=0.86):
    """A stone sunk in the ground, light from above left: `ramp` its colours from the lit to the shaded. Its foot cut
    straight by the ground, a shadow under it."""
    art.stands = True
    f = radial(r, rough, 3)
    rx, ry = w / 2.0, h / 2.0
    mask = {}
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
            if dy > 1.0 - 2.0 * bury:
                continue
            p = 2.5
            d = (abs(dx) ** p + abs(dy) ** p) ** (1 / p) / f(math.atan2(dy, dx))
            if d < 1.0:
                mask[(x, y)] = (dx, dy)
    foot = {}
    for (x, y) in mask:
        foot[x] = max(foot.get(x, -99), y)
    for (x, y), (dx, dy) in mask.items():
        k = 0.48 + 0.12 * dx + 0.56 * dy
        if (x, y - 1) not in mask or (x - 1, y) not in mask and dy < 0:
            k -= 0.22
        if (x, y + 1) not in mask or (x + 1, y) not in mask:
            k += 0.2
        c = shade_of(ramp, min(max(k, 0.0), 0.999))
        art.lay(x, y, c)
    for x, y in foot.items():
        art.mul(x, y + 1, shadow, over_own=False)
    right = {}
    for (x, y) in mask:
        right[y] = max(right.get(y, -99), x)
    for y, x in right.items():
        if (x + 1, y) not in mask:
            art.mul(x + 1, y, rim if y < max(right) else shadow, over_own=False)
    return mask


def pebble(art, x, y, w, h, ramp, shadow=0.72):
    """A pebble of a few texels: lit above, shaded below, a shadow under it."""
    art.stands = True
    for j in range(h):
        for i in range(w):
            if w > 2 and h > 1 and (i in (0, w - 1)) and j == h - 1 and w > 3:
                continue
            k = 0 if (j == 0 and i < w - 1) else (len(ramp) - 1 if j == h - 1 and h > 1 else len(ramp) // 2)
            art.lay(x + i, y + j, ramp[k])
    for i in range(w):
        art.mul(x + i, y + h, shadow, over_own=False)


def wander(r, x, y, ang, length, turn=0.35, back=0.15):
    """A root's way: a slow random turn, back toward its heading; the texels in order."""
    base, out = ang, []
    fx, fy = x, y
    for _ in range(int(length * 2)):
        ang += r.uniform(-turn, turn) + (base - ang) * back
        fx += math.cos(ang) * 0.5
        fy += math.sin(ang) * 0.5
        p = (int(round(fx)), int(round(fy)))
        if not out or out[-1] != p:
            out.append(p)
    clean = []
    for p in out:
        # No elbows: a texel both of whose neighbours touch is left out.
        if len(clean) > 1 and abs(clean[-2][0] - p[0]) <= 1 and abs(clean[-2][1] - p[1]) <= 1:
            clean[-1] = p
        else:
            clean.append(p)
    return clean


def root(art, r, x, y, ang, length, ramp, thick=2, side=2, shadow=0.72):
    """A root come to the surface: light along its top, dark under it, thinner to its end, side roots off it."""
    p = wander(r, x, y, ang, length)
    n = len(p)
    kids = []
    for k in range(side):
        i = int(n * r.uniform(0.2, 0.75))
        a = ang + r.choice([-1, 1]) * r.uniform(0.6, 1.1)
        kids.append(wander(r, p[i][0], p[i][1], a, length * r.uniform(0.2, 0.4)))
    flat = abs(math.cos(ang)) > 0.6
    for q in kids:
        for i, (a, b) in enumerate(q):
            art.put(a, b, ramp[1] if i < len(q) * 0.6 else ramp[2])
            art.mul(a, b + 1, 0.82, over_own=False)
    for i, (a, b) in enumerate(p):
        t = i / max(1, n - 1)
        if t > 0.92:
            art.put(a, b, ramp[2])
            continue
        art.put(a, b, ramp[0] if t < 0.7 else ramp[1])
        if thick > 1 and t < 0.6:
            if flat:
                art.put(a, b + 1, ramp[2])
                art.mul(a, b + 2, shadow, over_own=False)
            else:
                art.put(a + 1, b, ramp[2])
                art.mul(a + 2, b, shadow, over_own=False)
        else:
            art.mul(a + (0 if flat else 1), b + (1 if flat else 0), shadow, over_own=False)


def moss(art, r, cx, cy, rx, ry, ramp, rough=0.2, shadow=0.8, put=True):
    """A cushion of moss: lit bumps above, dark at its foot."""
    art.stands = True
    m = blob(r, cx, cy, rx, ry, rough)
    for (x, y), d in m.items():
        low = (x, y + 1) not in m
        top = (x, y - 1) not in m
        k = r.random()
        c = ramp[2] if low else (ramp[0] if (top and k < 0.7) or (k < 0.22 and d > 0.15) else ramp[1])
        if put:
            art.put(x, y, c)
        else:
            art.mul(x, y, np.array(c, float), over_own=False)
        if low:
            art.mul(x, y + 1, shadow, over_own=False)


def lichen(art, r, cx, cy, rad, c, rough=0.3, full=0.9):
    """A crust of lichen: a patch of two lobes with gaps in it, some of it paler, crumbs of it about."""
    c = np.array(c, float)
    t = r.uniform(0, math.tau)
    m = blob(r, cx, cy, rad, rad * 0.8, rough)
    m.update(blob(r, cx + math.cos(t) * rad * 0.8, cy + math.sin(t) * rad * 0.55, rad * 0.62, rad * 0.5, rough))
    for x, y in m:
        if r.random() > full - 0.18:
            continue
        art.mul(x, y, 1 + (c - 1) * r.choice([1.0, 1.0, 0.72, 0.5]), over_own=False)
    for _ in range(int(rad)):
        t = r.uniform(0, 6.28)
        art.mul(int(cx + math.cos(t) * rad * 1.3), int(cy + math.sin(t) * rad * 1.15), 1 + (c - 1) * 0.6, over_own=False)


def polygons(r, w, h, cell, jitter=0.8, squash=1.0):
    """Voronoi cells wrapping at the edges: for each texel its cell's number and the distance to the border."""
    nx, ny = max(1, round(w / cell)), max(1, round(h / (cell * squash)))
    pts = []
    for j in range(ny):
        for i in range(nx):
            ox = 0.5 if j % 2 else 0.0
            pts.append((((i + 0.5 + ox + r.uniform(-0.5, 0.5) * jitter) % nx) * w / nx, ((j + 0.5 + r.uniform(-0.5, 0.5) * jitter) % ny) * h / ny))
    ids = np.zeros((h, w), int)
    gap = np.zeros((h, w))
    for y in range(h):
        for x in range(w):
            ds = []
            for n, (px, py) in enumerate(pts):
                dx = abs(x + 0.5 - px)
                dy = abs(y + 0.5 - py)
                dx, dy = min(dx, w - dx), min(dy, h - dy) / squash
                ds.append((math.hypot(dx, dy), n))
            ds.sort()
            ids[y, x] = ds[0][1]
            gap[y, x] = (ds[1][0] - ds[0][0]) / 2.0
    return ids, gap
