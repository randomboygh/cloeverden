"""The finds and gems of the collection's cards (docs/systems/cards.md): each a relief of model.py, lying as it was found."""
import math
import numpy as np
from scipy import ndimage as ndi
from scipy.spatial import cKDTree
from model import (H, W, SIZE, Place, Spine, Thing, area, away, curve, disc, dome, ease, edt, grain, grow, mix, noise, rgb, steps, table, xx, yy)


def rough(cx, cy, r, wob=.10, seed=1, n=26, ry=None, turn=0.0):
    """The outline of a stone: a round one with dents."""
    g = np.random.default_rng(seed)
    a = np.linspace(0, 2 * math.pi, n, endpoint=False)
    k = 1 + g.uniform(-wob, wob, n)
    k = (k + np.roll(k, 1) + np.roll(k, -1)) / 3 * .6 + k * .4
    p = np.stack([np.cos(a) * r * k, np.sin(a) * (ry or r) * k], 1)
    return Place(cx, cy, turn).on(p)


def cells(m, size, seed, box=None):
    """A field broken into faces: which face each pixel lies on, the way from its middle, how near the next one is."""
    g = np.random.default_rng(seed)
    pts = [(x + g.uniform(-.42, .42) * size, y + g.uniform(-.42, .42) * size) for y in np.arange(0, H + size, size) for x in np.arange(0, W + size, size)]
    pts = np.array(pts)
    d, i = cKDTree(pts).query(np.dstack([xx, yy]).reshape(-1, 2), 2)
    i0 = i[:, 0].reshape(SIZE)
    return i0, xx - pts[i0][..., 0], yy - pts[i0][..., 1], (d[:, 1] - d[:, 0]).reshape(SIZE)


def by_face(i, seed, lo=-1.0, hi=1.0):
    return np.random.default_rng(seed).uniform(lo, hi, int(i.max()) + 1)[i]


def star(f, x, y, r, by=.5):
    """A small glint."""
    dx, dy = np.abs(xx - x), np.abs(yy - y)
    m = f.on & ((dx < .8) & (dy < r) | (dy < .8) & (dx < r) | (dx + dy < r * .5))
    f.tint(m, '#ffffff', .85)
    f.t[m] = by


def ammonite():
    f = Thing()
    cx, cy, big = 90, 112, 76.0
    k = 2.05                      # how much wider the shell grows in a turn
    dx, dy = xx - cx, yy - cy
    r, a = np.hypot(dx, dy), np.arctan2(dy, dx) / (2 * math.pi)
    a0 = -.30                     # where its mouth is
    t = (a - a0) % 1.0
    # The whorl a pixel lies on, counted from the outer one, and how far across it (0 its inner side, 1 its outer).
    out = big * k ** (-t)
    q = np.log(np.maximum(out / np.maximum(r, .01), 1e-6)) / math.log(k)
    n = np.floor(q)
    m = (q >= 0) & (n < 5)
    across = 1 - (q - n)
    long = n + t                  # turns back from the mouth
    size = out * k ** -n
    h = np.sqrt(np.clip(1 - (across * 2 - 1) ** 2, 0, 1)) * size * .30
    ribs = np.cos(2 * math.pi * (long * 19 + .30 * np.sin(across * 3.1)))
    wide = np.clip(size / big, .15, 1)
    h = h + ribs * 2.3 * wide * np.sin(np.clip(across, 0, 1) * math.pi)
    c = steps(['#5b3f2a', '#8d6236', '#c08d4e', '#e0b877', '#f1dcae'], .30 + .48 * across + .10 * ribs + (noise(5, 3) - .5) * .30)
    # Where the shell is still there it is mother of pearl: green, red and blue fire.
    fire = steps(['#d8453a', '#f09a36', '#e9dc52', '#4fc46a', '#3a9ed6', '#7a58c8', '#d8453a'], (long * 1.7 + across * .5 + noise(18, 9) * .9) % 1)
    left = ease(.46, .60, noise(20, 5) * .7 + noise(7, 6) * .3)
    c = mix(c, fire, left * .62)
    f.put(m, c, h, 3, .62, .9, t=np.where(ribs < -.75, -.10, 0))
    f.light(m & (np.abs(q - n) < .035 * k), -.25)
    f.light(m & (across < .07), -.28)
    # The mouth: the stone it is filled with.
    e = m & (t < .035) & (n == 0)
    f.tint(e, '#6d5a48')
    for i in range(3):
        crack = curve([(cx + 72 * math.cos(b) * s, cy + 72 * math.sin(b) * s) for s, b in zip((.99, .7, .46), (1.1 + i * 1.9, 1.25 + i * 1.9, 1.12 + i * 1.9))], 8)
        f.light(m & (away(crack) < .8), -.22)
    for x, y, s in ((54, 74, 4), (124, 84, 3)):
        star(f, x, y, s)
    return f


def fossil_bone():
    f = Thing()
    at = Place(92, 110, -52)
    # A slab of stone it has not left yet.
    p = rough(94, 114, 58, .16, 4, 18, 74, 26)
    m = area(p)
    i, dx, dy, near = cells(m, 26, 8)
    c = mix(steps(['#6e6a68', '#8d8781', '#a69d90'], .5 + by_face(i, 5, -.4, .4)), '#5b5352', (noise(3, 6) > .72) * .5)
    f.put(m, c, dome(m, 9, 9) + by_face(i, 3, 0, 3) + dx * by_face(i, 1, -.12, .12) + dy * by_face(i, 2, -.12, .12), 0, .75)
    f.light(m & (near < 1.0), -.16)
    s = Spine(at.on([(-66, 6), (-30, -3), (12, -2), (62, 7)]))
    w = table((0, 9), (.10, 11), (.24, 8.6), (.5, 7.4), (.78, 8.8), (.92, 12), (1, 10))
    old = lambda q: steps(['#8a6a44', '#c0a070', '#e2cca0', '#f3e6c8'], q)
    ends = [(-70, -5, 13, 11), (-66, 13, 12, 10.5), (66, -4, 14, 12), (60, 16, 12.5, 11)]
    pit = noise(3, 12) * .6 + noise(2, 13) * .4
    on, h = s.tube(w)
    body = np.where(on, h * 13, 0.0)
    for x, y, a, b in ends:
        px, py = at.on([(x, y)])[0]
        q = disc(px, py, a, b, -52)
        r = np.sqrt(np.clip(1 - ((xx - px) ** 2 + (yy - py) ** 2) / (a * b), 0, 1)) * 13.5
        on, body = on | q, np.maximum(body, np.where(q, r, 0))
    f.put(on, old(.34 + noise(6, 2) * .22 + .30 * body / 13), body, 8, .55, 1.0, shade=.32, reach=5)
    f.light(on & (pit < .28), -.14)
    # Cracks along it and across.
    for j, (a, b, d) in enumerate(((.12, .52, -2.5), (.38, .9, 2.0), (.55, .84, -3.6), (.2, .4, 4.2))):
        q = np.linspace(a, b, 9)
        l = s.on(q, d + np.random.default_rng(j).uniform(-1.1, 1.1, 9))
        f.light(on & (away(l) < .75), -.28)
    for q in (.30, .63):
        l = s.on(np.array([q, q + .012, q - .008, q + .01]), np.array([-9, -3, 3, 9]))
        f.light(on & (away(l) < .8), -.30)
    # Earth in the dents.
    f.tint(f.on & (noise(5, 31) > .70) & (noise(2, 32) > .45), '#6d4c30', .45)
    return f


def leaf_fossil():
    f = Thing()
    p = rough(92, 110, 60, .10, 12, 11, 80, 8)
    for j, (dx, dy, c) in enumerate(((7, 8, '#5b5c66'), (4, 5, '#6e6f7a'), (0, 0, '#8b8c94'))):
        m = area(p * .985 + (dx + 1.4, dy + 1.6))
        n = noise(9, 3 + j) * .6 + noise(2, 7 + j) * .4
        f.put(m, mix(c, '#54525c', ease(.45, .8, n) * .5), dome(m, 3, 3) + n * 1.2, j * 3, .8, .7, shade=.3)
    slab = m
    # A fern pressed into it: the stalk and its feathers, brown with coal, a little under the stone's face.
    at = Place(90, 112, 12)
    stalk = Spine(at.on([(4, 66), (1, 30), (-2, -10), (6, -60)]))
    line, h = stalk.tube(lambda s: 1.9 - 1.3 * s)
    print_ = np.zeros(SIZE, bool)
    rib = np.zeros(SIZE, bool)
    for i in range(17):
        s = .10 + .86 * i / 16
        long = 40 * math.sin(math.pi * min(1, .16 + .84 * (1 - s) ** .8)) + 3
        for side in (-1, 1):
            a = stalk.on(s, 0)
            t = stalk.on(min(s + .02, 1), 0) - stalk.on(max(s - .02, 0), 0)
            t = t / max(np.hypot(*t), 1e-6)
            o = np.array([-t[1], t[0]]) * side
            b = a + o * long * .92 + t * long * .42
            q = Spine([a, (a + b) / 2 + t * long * .02 - o * 1.0, b], 10)
            w = table((0, 1.2), (.2, 3.0 if long > 14 else 2.0), (.7, 2.3 if long > 14 else 1.5), (1, .3))
            on, _ = q.tube(lambda u: w(u) * (1 + .28 * np.cos(u * long * .95)))
            print_ |= on
            rib |= on & (np.abs(q.d) < .55)
    print_ = (print_ | line) & slab
    deep = np.minimum(edt(print_), 2.2)
    c = mix('#5a3f2c', '#8f6a45', noise(3, 21))
    f.put(print_, c, -deep * .9, 8.4, 1.0, .5)
    f.tint((rib | line) & print_, '#2f221c', .85)
    # The stone broken in steps along the foot.
    for q in ([(36, 150), (60, 158), (84, 154), (112, 166), (140, 160)], [(44, 60), (56, 48), (80, 44)]):
        f.light(slab & ~print_ & (away(curve(np.array(q, float), 8)) < .9), -.2)
    return f


def lodestone():
    f = Thing()
    p = rough(92, 112, 47, .16, 21, 13, 42, -14)
    m = area(p)
    # Its iron dust stands on it like the needles of a hedgehog, longest at its two ends.
    g = np.random.default_rng(4)
    for i in range(150):
        a = g.uniform(0, 2 * math.pi)
        pole = abs(math.cos(a + math.radians(14))) ** 2.2
        if g.random() > .22 + pole:
            continue
        r0 = 38 + g.uniform(-6, 2)
        r1 = r0 + 8 + 17 * pole * g.uniform(.6, 1.1)
        b = a + g.uniform(-.12, .12) + .10 * math.sin(a * 2)
        q0 = np.array([92 + r0 * math.cos(a), 112 + r0 * .9 * math.sin(a)])
        q1 = np.array([92 + r1 * math.cos(b), 112 + r1 * .9 * math.sin(b)])
        s = Spine([q0, (q0 + q1) / 2, q1], 8)
        on, h = s.tube(lambda u: 1.5 - 1.0 * u)
        f.put(on, mix('#3d4250', '#8f9aac', g.uniform(0, 1)), h * 1.5, 2, .7, shade=.10)
    i, dx, dy, near = cells(m, 19, 14)
    tone = by_face(i, 5, 0, 1)
    c = steps(['#1a1c26', '#2f3442', '#4b5468', '#76839a'], .18 + tone * .62 + (noise(2, 5) - .5) * .16)
    nx, ny = by_face(i, 1, -.42, .42), by_face(i, 2, -.42, .42)
    h = dome(m, 34, 26) + dx * nx + dy * ny
    f.put(m, c, h, 4, .72, .6, shade=.35, reach=5)
    f.light(m & (near < 1.1), .10)
    f.tint(m & (noise(6, 40) > .74), '#7a4a30', .55)
    # A few needles over its face, a compass's among them.
    for a, b in (((70, 96), (62, 88)), ((74, 104), (64, 100)), ((112, 128), (122, 134)), ((108, 134), (116, 143)), ((118, 120), (129, 122))):
        s = Spine([np.array(a, float), (np.array(a) + b) / 2.0, np.array(b, float)], 8)
        on, h = s.tube(lambda u: 1.4 - .9 * u)
        f.put(on, '#a4b0c2', h * 1.6, 26, .7, shade=.3)
    star(f, 80, 92, 4)
    star(f, 110, 104, 3)
    return f


def geode():
    f = Thing()
    p = curve(rough(92, 110, 62, .07, 31, 16, 60, 0), 8, True)
    m = area(p)
    e = edt(m)
    rind = noise(4, 3) * .6 + noise(2, 4) * .4
    f.put(m, mix('#54493f', '#8d7d68', rind), dome(m, 10, 13) + rind * 3, 0, .7)
    cut = m & (e > 5.5)
    wave = e + (noise(12, 9) - .5) * 6 + (noise(5, 10) - .5) * 2
    band = steps(['#7f9cc4', '#e8eef7', '#a9bfe0', '#f7f7fb', '#8a86c4', '#d8d0f0', '#6b62b4', '#e6dcf7', '#7a4fae'], ease(5.0, 25.0, wave) * .999)
    f.put(cut, band, 0, 12, .5, 0)
    f.light(cut & (np.abs((wave / 2.6) % 1 - .5) > .40), -.10)
    f.light(cut & (e < 6.6), .16)
    # The hollow lined with amethyst.
    hollow = m & (wave > 24.5)
    hollow = ndi.binary_fill_holes(ndi.binary_opening(hollow, iterations=2))
    d = edt(hollow)
    f.light(cut & ~hollow & (ndi.distance_transform_edt(~hollow) < 1.6), -.22)
    i, dx, dy, near = cells(hollow, 10.5, 17)
    n = by_face(i, 9, 0, 1)
    a = np.arctan2(dy, dx) + n * 2
    face = np.floor((a / (2 * math.pi) % 1) * 6)
    lit = np.cos(face / 6 * 2 * math.pi + math.radians(30) - n * 2 - math.radians(234))
    far = np.hypot(xx - 92, yy - 110)
    c = steps(['#2a1152', '#532094', '#8a45cc', '#bd84ee', '#ecd0ff'], .40 + .26 * lit + .16 * n - .22 * ease(4, 26, d) + .22 * ease(2.2, .0, near) * 0)
    f.put(hollow, c, 0, 0, 0, 0, t=.16 * lit)
    f.z[hollow] = (10 - np.minimum(d, 18) * .9 + near.clip(0, 5) * .9)[hollow]
    f.light(hollow & (near < .9), -.30)
    f.light(hollow & (np.hypot(dx, dy) < 1.3) & (n > .3), .40)
    sh = hollow & (np.roll(np.roll(~hollow, 6, 0), 4, 1))
    f.light(sh, -.18)
    for x, y, s in ((84, 98, 5), (106, 120, 4), (74, 122, 3)):
        star(f, x, y, s)
    return f


def amber():
    f = Thing()
    m = area(curve(rough(92, 111, 52, .10, 44, 11, 62, 24), 10, True))
    e = edt(m)
    g = noise(16, 3) * .6 + noise(6, 4) * .4
    low = ((xx - 92) * .44 + (yy - 111) * .60) / 52          # the light goes through it and gathers at its far side
    c = steps(['#6b2408', '#a84409', '#dd7a14', '#f7ab2e', '#ffd663', '#fff0a4'], .40 + .34 * low + .16 * (g - .5) + .10 * ease(16, 3, e))
    f.put(m, c, dome(m, 32, 26), 3, .42, 1.6)
    # Swirls and bubbles.
    for q in ([(56, 92), (84, 80), (118, 92), (132, 118)], [(60, 128), (88, 142), (122, 136)]):
        l = away(curve(np.array(q, float), 10))
        f.light(m & (l < 1.1), .12)
        f.light(m & (np.abs(l - 2.6) < .9), -.06)
    # A gnat that stuck in it: the body, wings, legs like threads.
    dark = '#3a1a0c'
    for q in ([(92, 100), (78, 92), (66, 100)], [(92, 104), (76, 104), (64, 114)], [(94, 108), (80, 116), (72, 130)], [(100, 98), (112, 86), (124, 86)],
              [(102, 102), (118, 98), (130, 106)], [(102, 106), (116, 112), (120, 126)]):
        s = Spine(np.array(q, float), 10)
        on, h = s.tube(.75)
        f.tint(on & m, dark, .85)
        f.light(on & m, -.05)
    for a, b in (((94, 104), (66, 76)), ((100, 102), (116, 70))):
        s = Spine([np.array(a, float), (np.array(a) + b) / 2 + (3, 0), np.array(b, float)], 12)
        on, h = s.tube(table((0, 1.2), (.6, 6.0), (.9, 4.4), (1, 1.0)))
        f.tint(on & m, '#ffe9a8', .42)
        f.tint(on & m & ((np.abs(s.d) < .5) | (h < .35)), '#8a4a14', .6)
    s = Spine(np.array([(92, 96), (98, 108), (106, 122), (112, 134)], float), 12)
    on, h = s.tube(table((0, 4.6), (.2, 5.4), (.38, 3.0), (.7, 4.2), (1, 1.2)))
    f.tint(on & m, mix(dark, '#7a3c18', (np.abs(((s.s * 9) % 1) - .5) < .2) * .7), .95)
    f.light(on & m, -.10)
    q = disc(89, 91, 4.2)
    f.tint(q, dark, .95)
    f.light(disc(87.6, 89.4, 1.2), .3)
    for x, y, r in ((70, 142, 3.2), (78, 150, 2.0), (124, 134, 2.6), (116, 74, 1.8), (62, 116, 1.8)):
        b = disc(x, y, r)
        f.light(b, .16)
        f.light(b & ~disc(x + .8, y + 1, r - .6), -.22)
    p = Place(70, 82, -38)
    u, v = p.of()
    f.light(m & ((u / 17) ** 2 + (v / 6.5) ** 2 < 1), .22)
    f.light(m & ((u / 11) ** 2 + ((v + 1) / 3.2) ** 2 < 1), .26)
    f.light(m & (e < 3.2) & (low > .25), .20)
    star(f, 66, 78, 4)
    return f


def seashell():
    """A scallop, its hinge below."""
    f = Thing()
    at = Place(92, 112, -10, 1.0)
    u, v = at.of()
    x, y = u, 50 - v                       # up from the hinge
    a = np.arctan2(x, np.maximum(y, .01))  # 0 straight up
    r = np.hypot(x, y)
    ribs = 11
    top = 101 - 17 * np.abs(a / 1.02) ** 2.4 + 2.4 * np.cos(a / 1.02 * ribs * math.pi)
    fan = (np.abs(a) < 1.02) & (r < top) & (y > 0)
    for side in (-1, 1):
        ear = area(at.on([(0, 52), (side * 27, 47), (side * 30, 33), (side * 23, 26), (0, 38)]))
        f.put(ear, mix('#d99078', '#f6d2bc', noise(2, 5)), dome(ear, 5, 5) + (np.abs((y / 3) % 1 - .5) < .2) * .8, 1, .7, shade=.2)
    w = a / 1.02 * ribs / 2
    rib = np.cos(w * 2 * math.pi)
    grow_ = np.clip(r / top, 0, 1)
    rings = steps(['#b8504e', '#f0a48c', '#d8705e', '#fbd8c2', '#e88f78', '#fff0e2', '#ec9c86', '#fff6ec'], grow_ ** 1.2 * .999)
    c = mix(rings, '#a0463f', ease(-.2, -.95, rib) * .5)
    c = mix(c, '#ffffff', ease(.5, 1, rib) * .25)
    h = 17 * np.sin(np.clip(grow_, 0, 1) * math.pi * .80 + .25) * (1 - .45 * (a / 1.02) ** 2) + rib * (1.0 + 2.2 * grow_)
    f.put(fan, c, h, 4, .55, .7, shade=.35, reach=5)
    f.light(fan & (np.abs((grow_ * 9 + .12 * rib) % 1 - .5) > .43), -.10)
    f.light(fan & (r > top - 2.2), .12)
    x0, y0 = at.on([(0, 47)])[0]
    b = disc(x0, y0, 7, 5)
    f.put(b, '#e8a890', dome(b, 5, 6), 12, .6, shade=.3)
    star(f, 74, 62, 4)
    return f


def murex():
    """A murex: a whorled shell with a long canal and rows of thorns, purple inside."""
    f = Thing()
    at = Place(88, 96, 28, 1.0)
    P = at.on
    cream = lambda q: steps(['#9c6a52', '#d1a078', '#efd2ab', '#fff0d8'], q)
    def thorn(a, b, w):
        s = Spine(P([a, ((a[0] + b[0]) / 2 + (b[1] - a[1]) * .10, (a[1] + b[1]) / 2 - (b[0] - a[0]) * .10), b]), 10)
        on, h = s.tube(lambda u: w * (1 - u) + .5)
        f.put(on, mix(cream(.75), '#a35a78', ease(.35, 1, s.s) * .75), h * w * 1.3, 4, .7, shade=.28)
    # The canal below.
    s = Spine(P([(4, 30), (6, 56), (0, 92)]), 16)
    on, h = s.tube(table((0, 13), (.35, 7), (1, 2.6)))
    f.put(on, cream(.40 + .4 * h), h * 9, 2, .6, .9, shade=.3)
    f.light(on & (np.abs(s.d + 1) < .9), -.28)
    f.light(on & (np.abs((s.s * 15) % 1 - .5) > .40), -.10)
    for i, (y, w) in enumerate(((44, 20), (57, 17), (70, 14), (82, 11))):
        for side in (-1, 1):
            thorn((4 + side * 4, y), (4 + side * (6 + w), y - 8), 2.6)
    # The spire: whorls one over another, each with its thorns.
    whorls = [(-3, -56, 9, 7), (-2, -45, 16, 9), (0, -31, 25, 13)]
    for x, y, a, b in whorls:
        for side in (-1, 1):
            thorn((x + side * a * .8, y), (x + side * (a + 11 + a * .25), y - 11), 3.0)
        q = disc(*P([(x, y)])[0], a, b, 28)
        f.put(q, cream(.45 + noise(3, 8) * .35), dome(q, b * .9, b * .8), 5, .55, 1, shade=.3)
        u, v = at.of()
        f.light(q & (np.abs(((v - y + (u - x) * .16) / 3.4) % 1 - .5) > .42), -.10)
        f.tint(q & (np.abs(((v - y + (u - x) * .16) / 6.8) % 1 - .5) > .36), '#b06a4e', .5)
    # The last whorl, the largest.
    for (a, b, w) in (((-26, -14), (-58, -30), 4.6), ((-30, 2), (-64, -4), 4.6), ((-26, 18), (-56, 26), 4.2), ((-16, 30), (-38, 48), 3.6),
                      ((30, -12), (56, -34), 4.2), ((34, 4), (66, -6), 4.4), ((30, 20), (58, 24), 4.0), ((-10, -20), (-22, -48), 3.6), ((14, -20), (30, -48), 3.6)):
        thorn(a, b, w)
    q = area(P(curve([(-30, -12), (-10, -24), (16, -22), (34, -6), (34, 16), (20, 34), (4, 42), (-14, 34), (-30, 14)], 10, True)))
    u, v = at.of()
    turn = v + u * .22
    f.put(q, cream(.42 + noise(3, 11) * .34), dome(q, 26, 22), 7, .55, 1.2, shade=.35, reach=5)
    f.light(q & (np.abs((turn / 5.2) % 1 - .5) > .42), -.10)
    f.tint(q & (np.abs((turn / 10.4) % 1 - .5) > .34), '#b06a4e', .5)
    # Its mouth, purple.
    e = area(P(curve([(10, -8), (22, -6), (27, 8), (20, 24), (10, 36), (4, 24), (3, 6)], 10, True)))
    rim = grow(e, 3.0) & q
    f.put(rim, '#fff0dc', dome(rim, 4, 4), 26, .6, shade=.3)
    f.put(e, steps(['#3a0f42', '#7a2a86', '#b75cc0', '#f0b0e6'], ease(3, 27, u) * .9 + noise(4, 2) * .1), -np.minimum(edt(e), 7) * 1.0, 26, .5)
    for i, (x, y) in enumerate(((-14, -4), (-18, 12), (-8, 22), (0, -14))):
        a = P([(x, y)])[0]
        k = disc(*a, 3.4)
        f.put(k, cream(.85), dome(k, 3.4, 5), 26, .6, shade=.35)
    star(f, 70, 88, 3)
    return f


def pearl():
    """A pearl in the open shell of a freshwater mussel."""
    f = Thing()
    at = Place(92, 116, -16, 1.0)
    out = np.array([(-64, 4), (-52, -24), (-22, -40), (16, -40), (48, -26), (66, -2), (58, 22), (30, 38), (-8, 42), (-44, 30)], float)
    m = area(at.on(curve(out, 10, True)))
    e = edt(m)
    u, v = at.of()
    f.put(m, mix('#3a2a24', '#6b5140', noise(3, 2)), dome(m, 5, 8), 0, .7)
    f.light(m & (np.abs((e / 1.6) % 1 - .5) > .3), -.10)
    inn = m & (e > 4)
    r = np.hypot(u - 6, (v - 10) * 1.25)
    nacre = steps(['#f7f4ff', '#cfe6f2', '#f6d6ea', '#d6f2e2', '#e2d6f8', '#fff0dc', '#c6dcf6', '#f6e2f0'], (r / 74 + noise(16, 4) * .30) % 1)
    f.put(inn, nacre, -np.sqrt(np.clip(e - 4, 0, 40)) * 2.6, 9, .55, 1.4)
    f.light(inn & (np.abs(((r + noise(14, 6) * 8) / 7.5) % 1 - .5) > .44), -.07)
    f.light(m & (e > 3.2) & (e < 4.6), .22)
    c = at.on([(4, 2)])[0]
    ball = disc(c[0], c[1], 24)
    d = ndi.distance_transform_edt(~(np.roll(np.roll(ball, 7, 0), 5, 1)))
    f.light(inn & ~ball & (d < 4), -.12)
    f.light(inn & ~ball & (d < 1), -.14)
    q = np.hypot(xx - c[0], yy - c[1]) / 24
    a = np.arctan2(yy - c[1], xx - c[0])
    hue = steps(['#ffe4ee', '#fff6ea', '#e4f4f0', '#e2e6fb', '#f8e0f2', '#ffe4ee'], (a / (2 * math.pi) + q * .5) % 1)
    f.put(ball, mix('#fdfaf6', hue, .25 + .75 * q), np.sqrt(np.clip(1 - q ** 2, 0, 1)) * 24, 9, .52, 1.6, shade=.2)
    f.light(ball & (q > .74) & (a > .1) & (a < 1.7), .12)
    p = Place(c[0] - 9, c[1] - 10, -44)
    x, y = p.of()
    f.light(ball & ((x / 8) ** 2 + (y / 4.6) ** 2 < 1), .30)
    star(f, c[0] - 10, c[1] - 11, 4)
    star(f, 128, 96, 3)
    return f


def feather():
    """A long feather, barred, a little ruffled."""
    f = Thing()
    s = Spine(np.array([(44, 196), (70, 150), (100, 96), (122, 24)], float), 40)
    k = s.s
    wl, wr = table((0, 0), (.17, .4), (.24, 9), (.40, 19), (.62, 23), (.82, 19), (.94, 11), (1, 1)), table((0, 0), (.17, .4), (.24, 7), (.40, 13), (.62, 15), (.82, 13), (.94, 8), (1, 1))
    side = s.d < 0
    # The barbs run slanting to the tip; here and there two of them come apart.
    slant = k * s.long - np.abs(s.d) * .95
    w = np.where(side, wl(np.clip(slant / s.long + .06, 0, 1)), wr(np.clip(slant / s.long + .06, 0, 1)))
    gap = np.zeros(SIZE, bool)
    for a, b, l in ((.46, 2.6, True), (.70, 3.2, False), (.33, 2.2, False), (.80, 2.4, True)):
        gap |= (side == l) & (np.abs(slant - a * s.long) < b * (np.abs(s.d) / 20)) & (np.abs(s.d) > 5)
    m = (np.abs(s.d) < w) & (k > .17) & ~gap & (s.over < 1)
    bar = np.abs(((slant / 17.0) % 1) - .5)
    c = mix('#f6f2ea', '#cfc8c4', noise(3, 3) * .5 + .4 * (np.abs(s.d) / 24))
    c = np.where((bar < .17)[..., None], mix('#6e5b50', '#4c3e3a', noise(2, 5)), c)
    c = np.where((k > .93)[..., None], rgb('#fffdf7'), c)
    c = np.where((k < .30)[..., None], mix(c, '#ffffff', .6), c)
    fine = np.abs(((slant / 2.6) % 1) - .5)
    h = 6 * np.sqrt(np.clip(1 - (np.abs(s.d) / np.maximum(w, 1)) ** 2, 0, 1)) + ease(.5, .1, fine) * .8 + np.abs(s.d) * .25
    f.put(m, c, h, 2, .7, .5)
    f.light(m & (fine > .40), -.09)
    # Down at its foot.
    g = np.random.default_rng(3)
    for i in range(26):
        a = s.on(.17 + .10 * g.random(), 0)
        b = a + (g.uniform(-15, 15), g.uniform(-4, 12))
        q = Spine([a, (a + b) / 2 + (g.uniform(-3, 3), 3), b], 8)
        on, h = q.tube(.8)
        on &= np.hypot(xx - a[0], yy - a[1]) < 17
        f.put(on, '#ffffff', h, 1, .5, t=-.02)
    on, h = s.tube(lambda t: np.where(t < .965, 2.5 - 1.9 * t, 0))
    f.put(on, steps(['#e8dcc0', '#cdb996', '#8f7a5e'], k), h * 3, 8, .6, shade=.25)
    return f


def mammoth_tusk():
    f = Thing()
    s = Spine(np.array([(134, 176), (74, 184), (40, 136), (52, 78), (104, 44), (136, 56)], float), 40)
    w = table((0, 15), (.12, 15.5), (.45, 13.5), (.8, 8.0), (1, 1.6))
    on, h = s.tube(w)
    k = s.s
    c = steps(['#7a5636', '#b48a58', '#e0c496', '#f4e4c4', '#fdf4de', '#f2dcb4'], .10 + .78 * ease(0, .55, k) + (noise(8, 2) - .5) * .20)
    c = mix(c, '#8a6238', ease(.2, .9, -np.sign(s.d) * (np.abs(s.d) / np.maximum(w(k), 1))) * .35)
    f.put(on, c, h * 17, 3, .55, 1.0)
    # Rings of its years, cracks along it.
    f.light(on & (np.abs(((k * 34 + .12 * np.cos(s.d * .22)) % 1) - .5) > .43), -.10)
    for j, (a, b, d) in enumerate(((.03, .42, -4), (.12, .62, 3), (.30, .74, -1.5), (.02, .22, 7.5), (.5, .86, 4.0))):
        q = np.linspace(a, b, 14)
        l = s.on(q, d * (1 - .5 * q) + np.random.default_rng(j + 7).uniform(-1.0, 1.0, 14))
        f.light(on & (away(l) < .72), -.26)
        f.tint(on & (away(l) < 1.4), '#7a5230', .35)
    # Its root, broken off, hollow.
    x, y = s.on(.0, 0)
    e = disc(x + 1, y, 9, 15.5, 8)
    f.put(e, mix('#a88458', '#d8bc8c', noise(3, 5)), dome(e, 3, 3), 12, .6, shade=.2)
    q = disc(x + 2, y, 5, 9.5, 8)
    f.put(q, '#3f2a1c', -np.minimum(edt(q), 4), 14, .6)
    f.light(on & (np.abs(s.d + w(k) * .42) < 1.5) & (k > .1) & (k < .93) & ((k * 60) % 5 < 3.8), .20)
    star(f, 57, 80, 4)
    return f


# ---------------------------------------------------------------- crystals

def prism(f, foot, tip, wide, ramp, point=.30, faces=(.30, .72), base=4.0, seed=1, clear=.35, cut=0.0, shade=.55):
    """A six-sided crystal from its foot to its tip: three of its faces are seen, each with a light of its own, and three
    of the point's. `cut`: its point is flat, that much of it left."""
    a, b = np.asarray(foot, float), np.asarray(tip, float)
    d = b - a
    long = np.hypot(*d)
    t = d / long
    n = np.array([-t[1], t[0]])
    if n[0] < 0:
        n = -n                    # to the right
    at = lambda s, o: a + t * s * long + n * o * wide
    u = ((xx - a[0]) * t[0] + (yy - a[1]) * t[1]) / long
    v = ((xx - a[0]) * n[0] + (yy - a[1]) * n[1]) / wide
    top = 1 - point
    p, q = -1 + 2 * faces[0], -1 + 2 * faces[1]
    k = cut
    end = [at(1, p * k + (1 - k) * .1 - (1 - k) * .1), at(1, q * k)] if k else [b, b]
    whole = area([at(0, -1), at(top - point * .10, -1), end[0], end[1], at(top - point * .18, 1), at(0, 1)])
    if not whole.any():
        return whole
    g = np.random.default_rng(seed)
    if shade:
        dd = ndi.distance_transform_edt(~(np.roll(np.roll(whole, 3, 0), 2, 1) | whole))
        f.tint(f.on & ~whole & (dd < 5), ramp[0], np.clip(1 - dd / 5.0, 0, 1) * shade)
    three = [([at(0, -1), at(0, p), at(top + point * .10, p), at(top - point * .10, -1)], .60, (-.55, -.1)),
             ([at(0, p), at(0, q), at(top + point * .02, q), at(top + point * .10, p)], .78, (0, -.05)),
             ([at(0, q), at(0, 1), at(top - point * .18, 1), at(top + point * .02, q)], .26, (.6, .1)),
             ([at(top - point * .10, -1), at(top + point * .10, p), end[0]], .86, (-.5, -.5)),
             ([at(top + point * .10, p), at(top + point * .02, q), end[1], end[0]], .98, (0, -.6)),
             ([at(top + point * .02, q), at(top - point * .18, 1), end[1]], .42, (.6, -.3))]
    cloud = noise(7, seed + 3) * .6 + noise(3, seed + 4) * .4
    f.on |= whole
    for i, (pts, lit, nn) in enumerate(three):
        m = area(pts) & whole
        # Light goes through it: brighter to the foot at the far side, veils and streaks inside.
        inner = clear * (.5 - u) * (1.2 if i == 2 else .4) + (cloud - .5) * .30
        streak = (np.abs(((v * 3.1 + u * 1.7 + g.random()) % 1) - .5) < .07) * .16
        val = np.clip(lit + inner + streak - .08 * (i == 1) * ease(.2, .9, u), 0, .999)
        val = np.floor(val * 9 + .5) / 9
        f.put(m, steps(ramp, val), 0, base, 0, 0)
        f.n[m] = nn
    # Flat light: the ramp has it all.
    lam = np.array([-.4357, -.5873, .6820])
    nz = np.dstack([f.n, np.ones(SIZE)])
    nz /= np.linalg.norm(nz, axis=2, keepdims=True)
    f.t[whole] = -((nz @ lam - lam[2]) * .82)[whole]
    f.z[whole] = (base + (1 - np.abs(v)) * wide * .8 + np.clip(u, 0, 1) * long * .12)[whole]
    # The edges between the faces catch the light.
    for i, (l, by) in enumerate((([at(0, p), at(top + point * .10, p), end[0]], .22), ([at(0, q), at(top + point * .02, q), end[1]], .14),
                                 ([at(top - point * .10, -1), at(top + point * .10, p), at(top + point * .02, q), at(top - point * .18, 1)], .20))):
        e = whole & (away(np.array(l)) < .62)
        f.tint(e, ramp[-1], .55)
        f.t[e] += by * .5
    return whole


def bed(f, cx, cy, r, ry, col, dark, seed, size=13):
    """The stone a druse grows on."""
    m = area(rough(cx, cy, r, .13, seed, 15, ry))
    i, dx, dy, near = cells(m, size, seed)
    c = mix(mix(dark, col, by_face(i, seed + 1, .1, 1)), dark, (noise(2, seed) > .74) * .5)
    f.put(m, c, dome(m, 9, 11) + dx * by_face(i, seed + 2, -.4, .4) + dy * by_face(i, seed + 3, -.4, .4), 0, .7, .6)
    f.light(m & (near < .9), -.14)
    return m


ICE = ['#3b4a78', '#6b82b4', '#a4bde0', '#d3e4f6', '#f3faff', '#ffffff']


def druse(many, ramp, stone, seed, chips=0, **more):
    """A bed of stone with crystals, the farthest first: [foot, tip, half its width], ..."""
    f = Thing()
    bed(f, *stone[0], *stone[1:], seed)
    for i, (a, b, w) in enumerate(many):
        prism(f, a, b, w, ramp, base=6 + i * .8, seed=seed + i * 5, **more)
    g = np.random.default_rng(seed)
    for i in range(chips):
        x, y = g.uniform(48, 136), g.uniform(164, 182)
        t = g.uniform(-.6, .6)
        prism(f, (x, y), (x + math.sin(t) * 13, y - math.cos(t) * 13), g.uniform(3, 4.6), ramp, base=14, seed=i + 40, **more)
    return f


def crystal():
    f = druse([((112, 158), (136, 74), 10), ((72, 156), (44, 82), 10), ((98, 160), (106, 34), 14), ((126, 166), (152, 112), 8.5), ((60, 166), (30, 120), 8),
               ((84, 168), (76, 66), 12.5), ((106, 172), (120, 108), 9.5), ((70, 174), (58, 126), 7.5)],
              ICE, ((92, 168, 54, 22), '#9aa2b4', '#4c5266'), 3, 5, clear=.45)
    for x, y, s in ((104, 52, 6), (74, 84, 4), (134, 84, 4), (46, 92, 3)):
        star(f, x, y, s)
    return f


def amethyst():
    f = druse([((60, 158), (38, 84), 12), ((126, 156), (146, 88), 12), ((94, 156), (92, 40), 17), ((76, 164), (62, 70), 13), ((112, 164), (124, 66), 14),
               ((48, 172), (26, 128), 9), ((138, 172), (160, 128), 9), ((94, 176), (96, 100), 13), ((72, 180), (62, 134), 9), ((116, 180), (128, 132), 9.5)],
              ['#2c0f52', '#54219a', '#8a48d0', '#b981ee', '#e2bcff', '#fbeeff'], ((92, 170, 58, 20), '#a99cb8', '#51465e'), 7, 6, point=.36, clear=.55)
    for x, y, s in ((90, 62, 6), (122, 84, 4), (62, 90, 4)):
        star(f, x, y, s)
    return f


def emerald():
    f = druse([((62, 150), (42, 76), 14), ((120, 152), (142, 80), 13), ((94, 156), (100, 42), 18), ((76, 168), (68, 98), 12), ((126, 172), (146, 126), 10), ((104, 174), (112, 112), 13)],
              ['#043826', '#0b6b44', '#18a267', '#4fd594', '#a6f5c8', '#eafff2'], ((92, 166, 60, 24), '#e6e2da', '#8e877f'), 11, 4, point=.10, cut=.92, clear=.5)
    for x, y, s in ((92, 56, 6), (48, 88, 4), (136, 92, 4)):
        star(f, x, y, s)
    return f


def topaz():
    f = druse([((58, 158), (34, 96), 13), ((128, 160), (150, 104), 12), ((94, 162), (90, 36), 25), ((126, 176), (134, 124), 10), ((62, 178), (52, 132), 10)],
              ['#6b2b06', '#b45a0c', '#ea9420', '#ffc54e', '#ffe79c', '#fffbe6'], ((92, 170, 56, 20), '#c9b8a2', '#6e5c4c'), 15, 4, point=.26, clear=.55, faces=(.26, .70))
    for x, y, s in ((82, 62, 7), (102, 108, 4), (142, 116, 3)):
        star(f, x, y, s)
    return f


def ruby():
    f = druse([((60, 152), (48, 88), 16), ((124, 154), (140, 92), 15), ((92, 158), (92, 54), 21), ((72, 172), (62, 120), 12), ((116, 174), (126, 122), 13), ((94, 180), (96, 138), 11)],
              ['#4a0420', '#93103c', '#d42a5c', '#f8628a', '#ffaac0', '#fff0f4'], ((92, 168, 58, 22), '#b9b4b6', '#5a5258'), 19, 4, point=.08, cut=.96, clear=.5, faces=(.28, .74))
    for x, y, s in ((84, 70, 6), (132, 106, 4), (54, 102, 4)):
        star(f, x, y, s)
    return f


def turquoise():
    """Turquoise in its brown stone: smooth sky-blue lumps with a net of dark veins."""
    f = Thing()
    bed(f, 92, 126, 64, 52, '#8f6a4a', '#4a3226', 23, 17)
    blobs = [(66, 100, 27, 22, -20), (118, 96, 25, 21, 24), (92, 132, 32, 25, 6), (52, 138, 18, 15, 12), (134, 140, 19, 17, -14), (92, 74, 17, 13, 0), (104, 164, 15, 10, 0)]
    for j, (x, y, a, b, t) in enumerate(blobs):
        m = area(curve(rough(x, y, a, .09, 50 + j, 12, b, t), 8, True))
        i, dx, dy, near = cells(m, 13, 60 + j)
        c = steps(['#1a7f96', '#2fb4bf', '#5fdcd4', '#a4f5e6'], .30 + .45 * noise(9, 30 + j) + .16 * by_face(i, 5 + j, -1, 1))
        f.put(m, c, dome(m, b * .9, b * .72), 7, .5, 1.3, shade=.4, reach=5)
        w = near + (noise(3, 70 + j) - .5) * 2.4
        f.tint(m & (w < 1.5), '#4a2f22', .9)
        f.tint(m & (w >= 1.5) & (w < 2.5) & (noise(2, 80 + j) > .55), '#7a5236', .6)
        p = Place(x - a * .32, y - b * .40, t - 24)
        u, v = p.of()
        f.light(m & ((u / (a * .34)) ** 2 + (v / (b * .20)) ** 2 < 1), .32)
    for x, y, s in ((58, 90, 4), (82, 120, 5), (112, 86, 3)):
        star(f, x, y, s)
    return f


ALL = {'ammonite': ammonite, 'fossil_bone': fossil_bone, 'leaf_fossil': leaf_fossil, 'lodestone': lodestone, 'geode': geode, 'amber': amber,
       'seashell': seashell, 'murex': murex, 'pearl': pearl, 'feather': feather, 'mammoth_tusk': mammoth_tusk,
       'crystal': crystal, 'amethyst': amethyst, 'emerald': emerald, 'topaz': topaz, 'ruby': ruby, 'turquoise': turquoise}
