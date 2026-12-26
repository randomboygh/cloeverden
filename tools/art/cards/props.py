"""What lies beside the things of the collections' cards (looks.py `THINGS`): flowers, leaves, a log, reeds, splashes, stones, shells,
snow. Each puts its pieces into a Thing of model.py; pictures.py `still` lays them over the scene, under the thing or before it."""
import math
import numpy as np
from scipy import ndimage as ndi
from finds import cells, by_face, rough
from model import (H, W, SIZE, Place, Spine, Thing, area, away, curve, disc, dome, ease, edt, grow, mix, noise, rgb, steps, table, xx, yy)


def petal(f, x, y, turn, long, wide, col, vein=None, base=2, tip=.5, cup=.0, t=0.0):
    """One petal from (x, y) outwards: `tip` where it is widest, `cup` how its end is notched."""
    p = Place(x, y, turn)
    pts = [(0, -wide * .16), (long * tip * .6, -wide * .42), (long * tip, -wide * .5), (long * .92, -wide * .30), (long * (1 - cup), 0),
           (long * .92, wide * .30), (long * tip, wide * .5), (long * tip * .6, wide * .42), (0, wide * .16)]
    m = area(p.on(curve(pts, 6, True)))
    u, v = p.of()
    c = steps(col, np.clip(u / long, 0, 1))
    f.put(m, c, dome(m, max(wide * .34, 1.5), max(wide * .20, 1.0)) + np.clip(u / long, 0, 1) * 2, base, .6, .7, t=t, shade=.24)
    if vein:
        f.light(m & (np.abs(((v / max(wide, 1) * vein) % 1) - .5) < .12) & (u > long * .12) & (u < long * .86), -.09)
    return m


def flower(f, x, y, r, col, n=8, wide=.62, rings=1, heart=('#f4c23a', '#b9731c'), core=.24, seed=1, turn=0.0, squash=1.0, vein=3, tip=.62, cup=.0, base=2):
    """A flower seen from above: `rings` of `n` petals, its heart `core` of its radius wide."""
    g = np.random.default_rng(seed)
    for j in range(rings):
        k = 1 - j * .26
        for i in range(n):
            a = turn + 360 / n * (i + .5 * (j % 2)) + g.uniform(-6, 6)
            petal(f, x, y, a, r * k * g.uniform(.92, 1.06), r * wide * k, col, vein, base + j * 2, tip, cup, g.uniform(-.05, .05))
    if core:
        m = disc(x, y, r * core)
        f.put(m, mix(heart[0], heart[1], noise(2, seed + 9) * .9), dome(m, r * core, r * core * .7), base + rings * 2, .5, shade=.3)
        f.light(m & (noise(1.6, seed + 3) > .72), .16)


def poppy(f, x, y, r, seed=1, col=('#5a0d14', '#c71f22', '#ef4634', '#ff7a55')):
    g = np.random.default_rng(seed)
    for a in (20, 200, 110, 290):
        petal(f, x, y, a + g.uniform(-14, 14) + seed * 23, r, r * 1.35, col, 7, 2, .66, .06, g.uniform(-.05, .05))
    m = disc(x, y, r * .20)
    for i in range(18):
        b = math.radians(i * 20 + g.uniform(-6, 6))
        q = disc(x + math.cos(b) * r * .30, y + math.sin(b) * r * .30, max(r * .045, .9))
        f.put(q, '#1d1420', 0, 6, 0, t=.0)
    f.put(m, '#8fae5a', dome(m, r * .2, r * .14), 6, .5, shade=.4)
    for i in range(6):
        b = math.radians(i * 30 + 8)
        s = np.array([(x - math.cos(b) * r * .18, y - math.sin(b) * r * .18), (x + math.cos(b) * r * .18, y + math.sin(b) * r * .18)])
        f.light(m & (away(s) < .6), -.18)


def rose(f, x, y, r, col=('#7c1740', '#c93a6c', '#f27ba0', '#ffc0d0'), seed=1):
    """A full rose from above: petals in rounds, tighter and tighter to its heart."""
    g = np.random.default_rng(seed)
    for j, (k, n) in enumerate(((1.0, 6), (.82, 6), (.64, 5), (.47, 5), (.32, 4), (.19, 3))):
        for i in range(n):
            a = 360 / n * i + j * 34 + g.uniform(-9, 9)
            cx, cy = x + math.cos(math.radians(a)) * r * k * .44, y + math.sin(math.radians(a)) * r * k * .44
            m = area(curve(rough(cx, cy, r * k * .60, .05, seed * 9 + i + j * 7, 12, r * k * .50, a), 6, True))
            d = np.hypot(xx - x, yy - y) / (r * k)
            f.put(m, steps(col, np.clip(d * .95 + .08 * g.uniform(-1, 1) - j * .02, 0, 1)), dome(m, r * k * .22, r * .10), 2 + j * 2.4, .7, .8, shade=.42, reach=max(5 * k, 2.2))
            f.light(m & (edt(m) < 1.4) & (d > .55), .14)


def leaf(f, foot, tip, wide, col=('#2f6a2c', '#5c9a3a', '#a6cf5c'), base=2, veins=7, teeth=0.0, bend=0.0, lobes=0, seed=1, t=0.0):
    """A leaf from its foot to its tip; `lobes`: an oak's; `teeth`: how saw-edged."""
    a, b = np.asarray(foot, float), np.asarray(tip, float)
    n = np.array([-(b - a)[1], (b - a)[0]]) / max(np.hypot(*(b - a)), 1)
    s = Spine([a, (a + b) / 2 + n * bend, b], 20)
    long = s.long
    w = table((0, .08), (.12, .55), (.38, 1), (.66, .82), (.88, .36), (1, .02))
    ww = w(s.s) * wide
    if lobes:
        ww = ww * (.70 + .30 * np.cos((s.s * lobes + .5) * 2 * math.pi)) + 1.2
    if teeth:
        ww = ww + ((s.s * long / 5.0 + np.abs(s.d) * .05) % 1 - .5) * teeth
    m = (np.abs(s.d) < ww) & (s.over < 1)
    side = np.where(s.d < 0, .10, -.10)
    way = s.s * long - np.abs(s.d) * .75
    vein = np.abs(((way / long * veins) % 1) - .5)
    c = steps(col, np.clip(.45 + side * 2 + (noise(7, seed) - .5) * .35 + .20 * np.abs(s.d) / max(wide, 1), 0, 1))
    f.put(m, c, np.sqrt(np.clip(1 - (np.abs(s.d) / np.maximum(ww, 1)) ** 2, 0, 1)) * wide * .14 + ease(.5, .2, vein) * 1.2, base, .7, .7, t=t, shade=.32, reach=4)
    f.light(m & (vein > .455), .12)
    q = m & (np.abs(s.d) < np.maximum(1.5 - s.s * 1.1, .6))
    f.tint(q, col[-1], .7)
    f.light(q, .10)
    return s, m


def stem(f, pts, wide, col=('#3f6a2a', '#8bb04c'), base=1, thin=.35):
    s = Spine(np.array(pts, float), 20)
    on, h = s.tube(lambda t: wide * (1 - thin * t))
    f.put(on, steps(col, .35 + .5 * h), h * wide * 1.3, base, .6, shade=.28)
    return s, on


def blade(f, foot, tip, wide, bend, col=('#3c7030', '#7fb548', '#c2e06a'), base=1):
    a, b = np.asarray(foot, float), np.asarray(tip, float)
    n = np.array([-(b - a)[1], (b - a)[0]]) / max(np.hypot(*(b - a)), 1)
    s = Spine([a, (a * .45 + b * .55) + n * bend, b], 20)
    w = table((0, .8), (.3, 1), (.7, .7), (1, .05))
    on = (np.abs(s.d) < w(s.s) * wide) & (s.over < 1)
    f.put(on, steps(col, np.clip(.30 + .45 * s.s + np.where(s.d < 0, .16, -.12), 0, 1)), np.abs(s.d) * .5, base, .5, shade=.25)
    f.light(on & (np.abs(s.d) < .6), -.12)
    return s, on


def dew(f, x, y, r):
    """A drop of water on a leaf."""
    m = disc(x, y, r, r * .92)
    f.light(m, -.08)
    f.tint(m, '#dff4ff', .22)
    d = np.hypot(xx - x, yy - y) / r
    f.light(m & (d > .62) & (yy > y) & (xx > x - r * .4), .26)
    f.light(m & (d > .80) & (yy < y), -.12)
    q = disc(x - r * .34, y - r * .36, max(r * .26, .8))
    f.tint(q, '#ffffff', .95)
    f.light(q, .5)


def log(f, a, b, wide, seed=3, base=1):
    """A fallen trunk with its bark, cut at the end `b`."""
    s = Spine([np.asarray(a, float), np.asarray(b, float)])
    m = (np.abs(s.d) < wide + (noise(9, seed) - .5) * 3) & (s.over < 1)
    u = np.clip(1 - (s.d / wide) ** 2, 0, 1)
    long = s.s * s.long
    way = s.d + (noise(16, seed + 1) - .5) * 7 + (noise(7, seed + 2) - .5) * 3
    ridge = np.abs(((way / 6.4) % 1) - .5) * 2
    crack = noise(5, seed + 4)
    c = steps(['#2f211c', '#5a4030', '#8a6848', '#b39068'], np.clip(.14 + .66 * ridge + (crack - .5) * .5, 0, 1))
    f.put(m, c, np.sqrt(u) * wide * .8 + ridge * 2.6, base, .62, .8)
    f.light(m & (ridge < .18), -.18)
    f.light(m & (np.abs(((long / 11 + noise(8, seed + 6)) % 1) - .5) < .05) & (crack > .45), -.18)
    # Moss on its upper side.
    moss = m & (ease(-.2, -.9, s.d / wide) * .8 + noise(6, seed + 7) * .7 > .98)
    f.tint(moss, mix('#49702a', '#8fb04a', noise(2, seed + 8)), .9)
    f.light(moss & (noise(2, seed + 9) > .6), .12)


def acorn(f, x, y, turn, k=1.0, base=3):
    p = Place(x, y, turn, k)
    m = area(p.on(curve([(0, -8), (6, -3), (6, 6), (0, 14), (-6, 6), (-6, -3)], 6, True)))
    f.put(m, mix('#8a5a22', '#d99a48', noise(4, 3)), dome(m, 6, 7), base, .5, 1, shade=.4)
    c = area(p.on(curve([(-8, -2), (-7, -8), (0, -12), (7, -8), (8, -2), (0, 0)], 6, True)))
    f.put(c, mix('#5a452c', '#9a7c50', noise(2, 5)), dome(c, 5, 6), base + 2, .5, shade=.3)
    s, on = stem(f, p.on([(0, -11), (1, -16), (4, -19)]), 1.3 * k, ('#5a452c', '#9a7c50'), base + 2)


def cattail(f, foot, tip, head, wide=5.0, base=2):
    a, b = np.asarray(foot, float), np.asarray(tip, float)
    s, _ = stem(f, [a, (a + b) / 2 + (2, 0), b], 1.8, ('#4d6a34', '#a3b562'), base)
    p, q = s.on(1 - head[0]), s.on(1 - head[1])
    t = Spine([p, q])
    on, h = t.tube(wide)
    f.put(on, mix('#4a2814', '#94602f', noise(2, 4) * .5 + h * .5), h * wide * 1.3, base + 2, .5, shade=.3)


def pad(f, x, y, r, turn=30.0, squash=.62, col=('#2f7a4a', '#4fa35a', '#93cf74'), base=1):
    """A water lily's leaf on the water."""
    p = Place(x, y, 0)
    u, v = p.of()
    v = v / squash
    a = np.degrees(np.arctan2(v, u))
    d = np.hypot(u, v) / r
    cut = np.abs((a - turn + 180) % 360 - 180) < 13 * ease(0, .5, d) + 3
    m = (d < 1) & ~cut
    vein = np.abs(((a - turn) / 27.0 % 1) - .5)
    f.put(m, steps(col, np.clip(.45 + (noise(8, 3) - .5) * .5 + .2 * d, 0, 1)), dome(m, 3, 2), base, .7, shade=.45, reach=4)
    f.light(m & (vein > .47) & (d < .93), .12)
    f.light(m & (d > .90), .14)
    return m


def lily(f, x, y, r):
    for j, (k, n) in enumerate(((1, 8), (.78, 7), (.52, 6))):
        for i in range(n):
            a = 360 / n * i + j * 22
            p = petal(f, x, y - j * r * .10, a, r * k, r * .42 * k, ('#f29ab8', '#ffdbe6', '#ffffff'), 2, 3 + j * 2, .55)
    m = disc(x, y - r * .22, r * .18)
    f.put(m, mix('#e89a1c', '#ffd84a', noise(2, 4)), dome(m, r * .18, 3), 10, .5, shade=.2)


# ---------------------------------------------------------------- water, sand, stones, snow

def ring(x, y, r, squash=.42):
    return np.hypot(xx - x, (yy - y) / squash) - r


def ripples(a, x, y, rs, light=(236, 250, 255), dark=(20, 52, 84), squash=.42, by=.75):
    """Rings on the water, in its own colours: painted over the picture `a`."""
    a = a.copy()
    for i, r in enumerate(rs):
        d = ring(x, y, r, squash) + (noise(9, 40 + i) - .5) * 3.0
        w = 1.5 - .10 * i
        k = by * (1 - i / (len(rs) + 1.5))
        gone = noise(7, 60 + i) < .16 + .10 * i
        a = np.where(((np.abs(d) < w) & ~gone)[..., None], a + (np.array(light) - a) * k, a)
        a = np.where(((np.abs(d - 2.6) < w) & ~gone)[..., None], a + (np.array(dark) - a) * k * .42, a)
    return a


def splash(f, x, y, r, seed=1, tall=1.0, col=('#7fb7d4', '#c9e8f4', '#ffffff')):
    """The crown of water round what leaps out of it, and its drops."""
    g = np.random.default_rng(seed)
    n = 15
    for i in range(n):
        q = -math.pi * (i + .5) / n if i % 2 else -math.pi * (i + .5) / n
        a = math.cos(q)
        long = r * tall * g.uniform(.55, 1.15) * (1 - .42 * abs(a))
        p = np.array([x + a * r * .66, y + r * .10 * (1 - abs(a))])
        b = p + (a * r * .46 + g.uniform(-3, 3), -long)
        s = Spine([p, (p + b) / 2 + (a * 3, -2), b], 10)
        on, h = s.tube(lambda t: r * .115 * (1 - t) ** .8 + .7)
        f.put(on, steps(col, .25 + .75 * h), h * 3, 6, .5, 1, shade=.05)
    foam = (np.abs(ring(x, y, r * .74, .40) + (noise(4, seed) - .5) * 9) < r * .16) & (noise(2.4, seed + 1) > .24)
    f.put(foam, mix('#c4e4f2', '#ffffff', noise(2, seed + 2)), dome(foam, 3, 3), 7, .6)
    drops(f, x, y, r, seed, col)


def drops(f, x, y, r, seed=1, col=('#7fb7d4', '#c9e8f4', '#ffffff'), n=26, high=2.4):
    g = np.random.default_rng(seed + 50)
    for i in range(n):
        a = -math.pi * g.uniform(.06, .94)
        d = r * g.uniform(.8, high)
        px, py = x + math.cos(a) * d * .8, y + math.sin(a) * d
        k = max(3.1 * (1.1 - d / (r * high)) * g.uniform(.6, 1.3), .75)
        m = disc(px, py, k, k * 1.15)
        f.put(m, col[1], dome(m, k, k * 1.2), 8, .4, 1)
        f.light(disc(px - k * .3, py - k * .3, max(k * .42, .7)) & m, .4)


def pebbles(f, many, seed=1, box=(0, 150, W, H), size=(4, 10), cols=('#6d6a72', '#8f8a88', '#b3a99c', '#7c7f8c', '#a08a78'), base=1):
    g = np.random.default_rng(seed)
    x0, y0, x1, y1 = box
    put = []
    for i in range(many * 6):
        if len(put) >= many:
            break
        r = g.uniform(*size)
        x, y = g.uniform(x0, x1), g.uniform(y0, y1)
        if any(math.hypot(x - a, (y - b) * 1.3) < (r + c) * .86 for a, b, c in put):
            continue
        put.append((x, y, r))
    for i, (x, y, r) in enumerate(sorted(put, key=lambda q: q[1])):
        m = area(curve(rough(x, y, r, .10, seed * 31 + i, 9, r * .74, g.uniform(-30, 30)), 6, True))
        f.put(m, mix(cols[i % len(cols)], '#ffffff', noise(3, i) * .16), dome(m, r * .8, r * .62), base, .55, 1, shade=.42, reach=4)


def starfish(f, x, y, r, turn=10.0, col=('#a33a24', '#e2703a', '#ffb070'), base=2):
    s = np.zeros(SIZE, bool)
    h = np.zeros(SIZE)
    for i in range(5):
        a = math.radians(turn + i * 72)
        q = Spine([np.array([x, y], float), np.array([x + math.cos(a) * r, y + math.sin(a) * r * .86])])
        on, k = q.tube(table((0, r * .30), (.5, r * .19), (1, r * .07)))
        s |= on
        h = np.maximum(h, np.where(on, k * r * .30 * (1 - .4 * q.s), 0))
    f.put(s, steps(col, np.clip(.25 + h / (r * .30) * .7, 0, 1)), h, base, .6, 1, shade=.4, reach=4)
    f.light(s & (noise(2, 8) > .70), .20)


def snow(f, y, seed=1, high=9, base=2, wave=9.0):
    """A drift along the foot of the picture, its edge at `y`."""
    top = y + (noise(30, seed) - .5) * wave * 2 + (noise(10, seed + 1) - .5) * 4
    m = yy > top
    d = np.clip((yy - top) / 26, 0, 1)
    f.put(m, mix('#ffffff', '#b9cbe6', np.clip(d * .8 + (noise(12, seed + 2) - .5) * .5, 0, 1)), np.sqrt(d) * high + noise(14, seed + 3) * 5, base, .9, 1.4, shade=.25, reach=5)
    f.light(m & (noise(1.4, seed + 5) > .92), .25)


def fern(f, foot, tip, wide, bend=8.0, col=('#1f5a2c', '#4a943c', '#9fd05c'), base=1, n=15):
    a, b = np.asarray(foot, float), np.asarray(tip, float)
    k = np.array([-(b - a)[1], (b - a)[0]]) / max(np.hypot(*(b - a)), 1)
    s = Spine([a, (a + b) / 2 + k * bend, b], 20)
    for i in range(n):
        u = .10 + .88 * i / (n - 1)
        o = s.on(u)
        t = s.on(min(u + .03, 1)) - s.on(max(u - .03, 0))
        t = t / max(np.hypot(*t), 1e-6)
        long = wide * math.sin(math.pi * min(1, .20 + .80 * (1 - u) ** .8)) + 2
        for side in (-1, 1):
            e = o + np.array([-t[1], t[0]]) * side * long * .9 + t * long * .45
            q = Spine([o, (o + e) / 2 + t * 1.0, e], 8)
            on, h = q.tube(lambda v: max(long * .13, 1.1) * (1 - v * .8) + .3)
            f.put(on, steps(col, np.clip(.30 + .5 * h + (.12 if side < 0 else -.08), 0, 1)), h * 1.6, base, .5, shade=.12)
    on, h = s.tube(lambda v: 1.5 - v)
    f.put(on, col[-1], h, base + 1, .5)


def cone(f, x, y, turn, r=11.0, base=3):
    """A pine cone."""
    p = Place(x, y, turn)
    u, v = p.of()
    m = (u / (r * .72)) ** 2 + (v / r) ** 2 < 1
    row = np.floor(v / (r * .26))
    q = np.abs((u / (r * .36) + (row % 2) * .5) % 1 - .5) * 2
    e = (v / (r * .26)) % 1
    f.put(m, steps(['#3b2416', '#7a4e2c', '#c08a52'], np.clip(.25 + .6 * (1 - q) * e, 0, 1)), dome(m, r * .7, r * .6) + (1 - q) * e * 2.4, base, .5, shade=.4, reach=4)


def shards(f, many, ramp, seed=1, box=(20, 168, 164, 200), base=2):
    """Splinters of a crystal strewn on the ground."""
    from finds import prism
    g = np.random.default_rng(seed)
    for i in range(many):
        x, y = g.uniform(box[0], box[2]), g.uniform(box[1], box[3])
        a = g.uniform(-1.3, 1.3)
        l = g.uniform(7, 13)
        prism(f, (x, y), (x + math.sin(a) * l, y - math.cos(a) * l * .8), g.uniform(2.4, 4.2), ramp, base=base, seed=seed + i)
