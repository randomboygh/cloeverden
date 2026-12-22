"""The drawing kit of the ground marks (make_ground_marks.py): a small picture of texels, the paths and the patches
they follow, and the shapes the kinds of ground share. `r` is the picture's own random.Random, `ramp` a list of
colours from the lit to the shaded: 0..255 each, or factors of the ground's own colour where none is above 4."""
import math

import numpy as np

NEUTRAL = 128  # a factor of 1 as it is written into the picture
# The alpha of a texel that holds a factor of the ground's colour (one with a colour of its own is opaque), and that of
# the first texel of a picture lit from above: the shader stands such a one upright on the screen however the camera is
# turned, as the game's sprites are (a crack or a root turns with the ground).
FLAT, STANDS = 128, 100

GREY = [(172, 165, 156), (147, 140, 132), (122, 115, 108), (94, 88, 82)]
WOOD = [(168, 131, 92), (136, 101, 68), (98, 70, 46)]
# The stones of sand and reef, as factors: black sand has black ones.
SAND_STONE = [(1.1, 1.12, 1.2), (0.95, 0.94, 0.99), (0.8, 0.77, 0.8), (0.64, 0.6, 0.62)]


class Art:
    """A picture `size` texels square: `f` a factor of the ground's colour a texel, or where `own` its own colour."""

    def __init__(self, size):
        self.size = size
        self.f = np.ones((size, size, 3))
        self.own = np.zeros((size, size), bool)
        self.stands = False

    def _inside(self, x, y):
        return 0 <= x < self.size and 0 <= y < self.size

    def mul(self, x, y, c, over_own=True):
        """The texel darker or lighter by `c`, not one of its own colour where `over_own` is false."""
        if self._inside(x, y) and (over_own or not self.own[y, x]):
            self.f[y, x] *= c

    def put(self, x, y, c):
        """A colour of its own, 0..255."""
        if self._inside(x, y):
            self.f[y, x] = np.array(c, float) / 255.0
            self.own[y, x] = True

    def set(self, x, y, c):
        """A factor in place of what was there."""
        if self._inside(x, y):
            self.f[y, x] = c
            self.own[y, x] = False

    def lay(self, x, y, c):
        """A colour of a ramp: one of its own or a factor."""
        if max(c) > 4:
            self.put(x, y, c)
        else:
            self.set(x, y, c)

    def rgba(self):
        out = np.zeros((self.size, self.size, 4), np.uint8)
        out[..., :3] = np.clip(np.round(self.f * np.where(self.own[..., None], 255.0, float(NEUTRAL))), 0, 255)
        out[..., 3] = np.where(self.own, 255, FLAT)
        if self.stands:
            assert not self.own[0, 0], "the first texel says that the picture stands"
            out[0, 0, 3] = STANDS
        return out


# --- paths and patches ------------------------------------------------------------------------------------------------

def line(x0, y0, x1, y1):
    """The texels from one point to another."""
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
    """A crack's path: straight runs `seg` long that turn by `bend` to one side and back; the texels in order and the
    knots."""
    pts, knots = [], [(x, y)]
    side = r.choice([-1, 1])
    left = length
    while left > 0:
        s = min(left, r.uniform(*seg))
        a = ang + side * r.uniform(*bend)
        side = -side
        nx, ny = x + math.cos(a) * s, y + math.sin(a) * s
        run = line(x, y, nx, ny)
        pts += run if not pts else run[1:]
        x, y = nx, ny
        knots.append((x, y))
        left -= s
    return [p for i, p in enumerate(pts) if i == 0 or pts[i - 1] != p], knots


def wander(r, x, y, ang, length, turn=0.35, back=0.15):
    """A root's way: a slow random turn, `back` toward its heading; the texels in order."""
    base, steps = ang, []
    fx, fy = x, y
    for _ in range(int(length * 2)):
        ang += r.uniform(-turn, turn) + (base - ang) * back
        fx += math.cos(ang) * 0.5
        fy += math.sin(ang) * 0.5
        p = (int(round(fx)), int(round(fy)))
        if not steps or steps[-1] != p:
            steps.append(p)
    out = []
    for p in steps:
        # No elbows: a texel both of whose neighbours touch is left out.
        if len(out) > 1 and abs(out[-2][0] - p[0]) <= 1 and abs(out[-2][1] - p[1]) <= 1:
            out[-1] = p
        else:
            out.append(p)
    return out


def radial(r, rough, n=4):
    """A smooth random radius over the angle, about 1."""
    waves = [(k, r.uniform(-1, 1) * rough / k ** 0.6, r.uniform(0, math.tau)) for k in range(2, 2 + n)]
    return lambda a: 1.0 + sum(m * math.sin(k * a + p) for k, m, p in waves)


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


def polygons(r, size, cell, squash=1.0):
    """The number of the many-sided cell each texel lies in: cells about `cell` wide, in rows, lower by `squash`."""
    nx, ny = max(1, round(size / cell)), max(1, round(size / (cell * squash)))
    pts = []
    for j in range(ny):
        for i in range(nx):
            shift = 0.5 if j % 2 else 0.0
            pts.append((((i + 0.5 + shift + r.uniform(-0.5, 0.5) * 0.8) % nx) * size / nx,
                        ((j + 0.5 + r.uniform(-0.5, 0.5) * 0.8) % ny) * size / ny))
    ids = np.zeros((size, size), int)
    for y in range(size):
        for x in range(size):
            far = []
            for px, py in pts:
                dx, dy = abs(x + 0.5 - px), abs(y + 0.5 - py)
                far.append(math.hypot(min(dx, size - dx), min(dy, size - dy) / squash))
            ids[y, x] = far.index(min(far))
    return ids


# --- cracks -----------------------------------------------------------------------------------------------------------

DRY = (1.0, 0.98, 0.96)  # a crack's own shade, a little warm


def crack(a, r, x, y, ang, length, dark=0.66, light=1.08, branches=1, tint=DRY, lip=(0, 1), bend=(0.25, 0.65),
          seg=(3, 6)):
    """A crack, dark in it, lit on the lip `lip` of it, thinner to its ends, with a branch or two."""
    path, knots = zigzag(r, x, y, ang, length, bend, seg)
    lines = [(path, dark)]
    forks = knots[1:-1]
    r.shuffle(forks)
    for kx, ky in forks[:branches]:
        side = ang + r.choice([-1, 1]) * r.uniform(0.7, 1.2)
        p, _ = zigzag(r, kx, ky, side, length * r.uniform(0.25, 0.5), bend, seg)
        lines.append((p[1:], dark + (1 - dark) * 0.25))
    inside = {}
    for p, d in lines:
        for i, q in enumerate(p):
            end = min(i, len(p) - 1 - i) if p is path else len(p) - 1 - i
            k = d if end >= 2 else d + (1 - d) * (0.45 if end == 0 else 0.2)
            inside[q] = min(inside.get(q, 1.0), k)
    for (px, py), k in inside.items():
        a.mul(px, py, np.array(tint) * k)
    if light != 1.0:
        for px, py in inside:
            q = (px + lip[0], py + lip[1])
            if q not in inside and r.random() < 0.8:
                a.mul(q[0], q[1], light)


def star(a, r, cx, cy, arms, length, dark=0.74, light=1.06, tint=DRY):
    """Cracks from one spot, as mud dries: `arms` of them, each bent a little, forked at its end now and then."""
    first = r.uniform(0, math.tau)
    inside = {}
    for k in range(arms):
        ang = first + (k + r.uniform(-0.22, 0.22)) * math.tau / arms
        path, knots = zigzag(r, cx, cy, ang, length * r.uniform(0.7, 1.1), (0.08, 0.35), (3, 5))
        lines = [path]
        if r.random() < 0.55 and len(knots) > 2:
            side = ang + r.choice([-1, 1]) * r.uniform(0.8, 1.1)
            lines.append(zigzag(r, *knots[-2], side, length * 0.4, (0.05, 0.25), (3, 5))[0][1:])
        for q in lines:
            for i, p in enumerate(q):
                d = dark if i < len(q) - 2 else dark + (1 - dark) * 0.45
                inside[p] = d if abs(d - 1) > abs(inside.get(p, 1.0) - 1) else inside[p]
    for (x, y), d in inside.items():
        a.mul(x, y, np.array(tint) * d)
    for x, y in inside:
        if (x, y + 1) not in inside and r.random() < 0.8:
            a.mul(x, y + 1, light)


def net(a, r, cx, cy, rad, cell, seam, lit=1.05, fade=0.55, squash=0.85, tone=0.02):
    """A patch of a net of cracks or ridges `seam`: whole in the middle, its lines fewer to the rim, a cell's upper
    edge `lit`, its middle off by up to `tone`."""
    ids = polygons(r, a.size, cell, squash)
    tones, drawn = {}, {}
    n = a.size
    for (x, y), d in blob(r, cx, cy, rad, rad * squash, 0.2).items():
        if not (0 <= x < n and 0 <= y < n):
            continue
        k, right, under = ids[y, x], ids[y, (x + 1) % n], ids[(y + 1) % n, x]
        if k != right or k != under:
            other = right if k != right else under
            side = (min(k, other), max(k, other))
            if side not in drawn:
                drawn[side] = r.random()
            if drawn[side] < d / fade + 0.25:
                a.mul(x, y, seam)
                continue
        if k not in tones:
            tones[k] = 1 + r.uniform(-tone, tone)
        a.mul(x, y, tones[k])
        if d > 0.2 and (ids[(y - 1) % n, x] != k or ids[y, (x - 1) % n] != k):
            a.mul(x, y, lit)


# --- patches, specks and holes ----------------------------------------------------------------------------------------

def stain(a, r, cx, cy, rx, ry, c, soft=0.25):
    """A patch a shade off, its rim broken texel by texel."""
    c = np.array(c, float)
    for (x, y), d in blob(r, cx, cy, rx, ry, 0.2).items():
        if d < soft and r.random() < 0.35:
            continue
        a.mul(x, y, 1 + (c - 1) * (1.0 if d > soft else 0.7), over_own=False)


def dried(a, r, parts, c, rim=None, broken=0.35):
    """What a puddle leaves as it dries: a patch of several rounds `parts` (cx, cy, rx, ry), its edge left out or of
    the shade `rim` in a share `broken` of its texels."""
    m = {}
    for cx, cy, rx, ry in parts:
        for p, d in blob(r, cx, cy, rx, ry, 0.2).items():
            m[p] = max(d, m.get(p, 0.0))
    for x, y in m:
        edge = any(q not in m for q in [(x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)])
        if edge and r.random() < broken:
            if rim is not None:
                a.mul(x, y, rim)
            continue
        a.mul(x, y, c)


def specks(a, r, cx, cy, rx, ry, n, shades):
    """`n` single texels strewn over a round, each of one of `shades` (a colour of its own or a factor)."""
    for _ in range(n):
        t, d = r.uniform(0, 6.28), math.sqrt(r.random())
        c = r.choice(shades)
        x, y = int(cx + math.cos(t) * d * rx), int(cy + math.sin(t) * d * ry)
        if isinstance(c, tuple) and max(c) > 3:
            a.put(x, y, c)
        else:
            a.mul(x, y, c)


def hole(a, r, cx, cy, rx, ry, dark=0.42, crumbs=()):
    """A hole, its near lip lit, crumbs (x, y, shade) thrown out before it."""
    a.stands = True
    m = blob(r, cx, cy, rx, ry, 0.08)
    for (x, y), d in m.items():
        a.mul(x, y, dark if d > 0.28 else dark + 0.18)
    for x, y in m:
        if (x, y + 1) not in m:
            a.mul(x, y + 1, 1.12)
    for x, y, k in crumbs:
        a.mul(x, y, k)


# --- things lying on the ground and in it -----------------------------------------------------------------------------

def stone(a, r, cx, cy, w, h, ramp, bury=0.25, shadow=0.7, rough=0.1):
    """A stone sunk in the ground, light from above left: its foot cut straight by the ground (the share `bury` of its
    height under it), a shadow under it."""
    a.stands = True
    f = radial(r, rough, 3)
    rx, ry = w / 2.0, h / 2.0
    m = {}
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
            if dy > 1.0 - 2.0 * bury:
                continue
            if (abs(dx) ** 2.5 + abs(dy) ** 2.5) ** (1 / 2.5) / f(math.atan2(dy, dx)) < 1.0:
                m[(x, y)] = (dx, dy)
    foot, right = {}, {}
    for x, y in m:
        foot[x] = max(foot.get(x, -99), y)
        right[y] = max(right.get(y, -99), x)
    for (x, y), (dx, dy) in m.items():
        k = 0.48 + 0.12 * dx + 0.56 * dy
        if (x, y - 1) not in m or (x - 1, y) not in m and dy < 0:
            k -= 0.22
        if (x, y + 1) not in m or (x + 1, y) not in m:
            k += 0.2
        a.lay(x, y, ramp[int(min(max(k, 0.0), 0.999) * len(ramp))])
    for x, y in foot.items():
        a.mul(x, y + 1, shadow, over_own=False)
    for y, x in right.items():
        a.mul(x + 1, y, 0.86 if y < max(right) else shadow, over_own=False)


def pebble(a, x, y, w, h, ramp, shadow=0.72):
    """A pebble of a few texels: lit above, shaded below, a shadow under it."""
    a.stands = True
    for j in range(h):
        for i in range(w):
            if w > 3 and h > 1 and i in (0, w - 1) and j == h - 1:
                continue
            k = 0 if j == 0 and i < w - 1 else len(ramp) - 1 if j == h - 1 and h > 1 else len(ramp) // 2
            a.lay(x + i, y + j, ramp[k])
    for i in range(w):
        a.mul(x + i, y + h, shadow, over_own=False)


def gravel(a, r, n, y, ramp):
    """A bent layer of `n` pebbles across a wall."""
    for _ in range(n):
        x = r.randint(1, 28)
        pebble(a, x, y + int(3 * math.sin(x * 0.16)) + r.randint(-2, 3), r.choice([1, 2, 2, 3]), r.choice([1, 2]), ramp)


def root(a, r, x, y, ang, length, ramp, thick=2, side=2):
    """A root come to the surface: light along its top, dark under it, thinner to its end, `side` roots off it."""
    p = wander(r, x, y, ang, length)
    kids = []
    for _ in range(side):
        i = int(len(p) * r.uniform(0.2, 0.75))
        away = ang + r.choice([-1, 1]) * r.uniform(0.6, 1.1)
        kids.append(wander(r, *p[i], away, length * r.uniform(0.2, 0.4)))
    for q in kids:
        for i, (px, py) in enumerate(q):
            a.put(px, py, ramp[1] if i < len(q) * 0.6 else ramp[2])
            a.mul(px, py + 1, 0.82, over_own=False)
    dx, dy = (0, 1) if abs(math.cos(ang)) > 0.6 else (1, 0)  # its shaded side
    for i, (px, py) in enumerate(p):
        t = i / max(1, len(p) - 1)
        if t > 0.92:
            a.put(px, py, ramp[2])
            continue
        a.put(px, py, ramp[0] if t < 0.7 else ramp[1])
        if thick > 1 and t < 0.6:
            a.put(px + dx, py + dy, ramp[2])
            a.mul(px + dx * 2, py + dy * 2, 0.72, over_own=False)
        else:
            a.mul(px + dx, py + dy, 0.72, over_own=False)


def cushion(a, r, cx, cy, rx, ry, ramp):
    """A cushion of moss: lit bumps above, dark at its foot."""
    a.stands = True
    m = blob(r, cx, cy, rx, ry, 0.2)
    for (x, y), d in m.items():
        low = (x, y + 1) not in m
        k = r.random()
        lit = (x, y - 1) not in m and k < 0.7 or k < 0.22 and d > 0.15
        a.put(x, y, ramp[2] if low else ramp[0] if lit else ramp[1])
        if low:
            a.mul(x, y + 1, 0.8, over_own=False)


def lichen(a, r, cx, cy, rad, c):
    """A crust of lichen: a patch of two lobes with gaps in it, some of it paler, crumbs of it about."""
    c = np.array(c, float)
    t = r.uniform(0, math.tau)
    m = blob(r, cx, cy, rad, rad * 0.8, 0.3)
    m.update(blob(r, cx + math.cos(t) * rad * 0.8, cy + math.sin(t) * rad * 0.55, rad * 0.62, rad * 0.5, 0.3))
    for x, y in m:
        if r.random() > 0.72:
            continue
        a.mul(x, y, 1 + (c - 1) * r.choice([1.0, 1.0, 0.72, 0.5]), over_own=False)
    for _ in range(int(rad)):
        t = r.uniform(0, 6.28)
        a.mul(int(cx + math.cos(t) * rad * 1.3), int(cy + math.sin(t) * rad * 1.15), 1 + (c - 1) * 0.6, over_own=False)


def leaf(a, x, y, c, flip=False):
    """A fallen leaf of four texels."""
    dark = tuple(int(v * 0.72) for v in c)
    s = -1 if flip else 1
    a.put(x, y, c)
    a.put(x + s, y, c)
    a.put(x + s, y + 1, dark)
    a.put(x + 2 * s, y + 1, dark)
    a.mul(x, y + 1, 0.8, over_own=False)


# --- the relief of walls and of what the wind lays --------------------------------------------------------------------

def ledge(a, r, x0, x1, y, light=1.16, dark=0.7):
    """A step in a rock's face: a lit edge, its shadow under it."""
    light, dark = np.ones(3) * light, np.ones(3) * dark
    h = y
    for x in range(x0, x1):
        if r.random() < 0.18:
            h = max(y - 2, min(y + 2, h + r.choice([-1, 1])))
        end = min(x - x0, x1 - 1 - x)
        a.mul(x, h, light if end > 0 else 1 + (light - 1) * 0.4)
        if end > 0:
            a.mul(x, h + 1, dark)
        if end > 2:
            a.mul(x, h + 2, 1 - (1 - dark) * 0.35)


def facet(a, r, cx, cy, w, h, light=1.07, dark=0.9):
    """A broken face of the rock: a lit plane beside a shaded one, along a slanted edge."""
    lean = r.uniform(-0.5, 0.5)
    for x, y in blob(r, cx, cy, w / 2, h / 2, 0.25):
        a.mul(x, y, light if (x - cx) - (y - cy) * lean < 0 else dark)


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


def laminae(a, r, cx, cy, w, h, lean, gap=3):
    """Slanted layers within a lens (a dune's inside)."""
    for x, y in blob(r, cx, cy, w / 2, h / 2, 0.08):
        k = int(math.floor(y - (x - cx) * lean)) % gap
        if k < 2:
            a.mul(x, y, (0.92, 1.06)[k])


def ripples(a, r, x0, y0, w, rows, gap, amp=1.4, light=1.07, dark=0.9):
    """Wind's ripples: wavy lines, lit on the crest, dark in the lee, shorter to the patch's top and foot."""
    light, dark = np.ones(3) * light, np.ones(3) * dark
    phase, k = r.uniform(0, 6.28), r.uniform(0.28, 0.4)
    for j in range(rows):
        t = (j + 0.5) / rows * 2 - 1
        half = w / 2 * math.sqrt(max(0.05, 1 - t * t))
        c = x0 + w / 2 + r.uniform(-1.5, 1.5)
        phase += r.uniform(-0.5, 0.5)
        gone = r.randint(int(c - half * 0.6), int(c + half * 0.6)) if half > 6 else None  # a break in the line
        for x in range(int(c - half), int(c + half)):
            if x == gone:
                continue
            y = int(round(y0 + j * gap + amp * math.sin(x * k + phase)))
            f = 1.0 if min(x - int(c - half), int(c + half) - 1 - x) > 1 else 0.5
            a.mul(x, y, 1 + (light - 1) * f)
            a.mul(x, y + 1, 1 - (1 - dark) * f)
