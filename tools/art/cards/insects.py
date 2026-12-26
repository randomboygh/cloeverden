"""The insects of the collection's cards (docs/systems/cards.md): each a relief of model.py, seen from above, its head up. A
butterfly's wings are drawn once, the right ones, and mirrored; what lies on them goes by their own coordinates."""
import math
import numpy as np
from scipy import ndimage as ndi
from model import (H, W, SIZE, Place, Spine, Thing, area, away, curve, disc, dome, ease, edt, grain, grow, mix, noise, rgb, steps, table,
                   toned, xx, yy)


# ---------------------------------------------------------------- butterflies

def veins(root, ends, bend=.12):
    """Lines from a wing's root to its edge, a little bent."""
    out = []
    for x, y in ends:
        mx, my = (root[0] + x) / 2, (root[1] + y) / 2
        dx, dy = x - root[0], y - root[1]
        out.append(curve([root, (mx + dy * bend, my - dx * bend), (x, y)], 10))
    return out


class Wing:
    """One wing: its shape's points by their own coordinates (the root at 0, 0, x away from the body, y down)."""
    def __init__(self, at, outline, ends, rise=.10, cell=None):
        self.at = at
        self.line = curve(outline, 12, True)
        self.mask = area(at.on(self.line))
        self.u, self.v = at.of()
        self.r = np.hypot(self.u, self.v)
        self.lines = veins((0, 0), ends)
        self.vein = np.min([away(at.on(l)) for l in self.lines], axis=0) if ends else np.full(SIZE, 99.0)
        self.edge = edt(self.mask)
        self.rise = rise

    def spot(self, x, y, r, ry=None, turn=0.0):
        a = math.radians(turn)
        dx, dy = self.u - x, self.v - y
        p, q = dx * math.cos(a) + dy * math.sin(a), -dx * math.sin(a) + dy * math.cos(a)
        return self.mask & ((p / r) ** 2 + (q / (r if ry is None else ry)) ** 2 <= 1)

    def patch(self, pts, smooth=True):
        return self.mask & area(self.at.on(curve(pts, 10, True) if smooth else pts))

    def rim(self, pts):
        """How far each pixel is from the part of the wing's edge between the points."""
        return away(self.at.on(curve(pts, 10)))

    def relief(self, pleat=1.5):
        """The wing rises away from the body and is pleated between its veins."""
        return self.r * self.at.k * self.rise + np.minimum(self.vein, 4.0) * .25 * pleat


def antenna(f, a, b, bend, tip, colour='#2a2126', club=2.1):
    """A thin feeler with its club."""
    m = ((a[0] + b[0]) / 2 + bend[0], (a[1] + b[1]) / 2 + bend[1])
    s = Spine([a, m, b])
    on, h = s.tube(.75)
    f.put(on, colour, h * 1.0, 6)
    on, h = s.tube(lambda t: np.where(t > .88, club * np.sin(np.clip((t - .88) / .12, 0, 1) * math.pi * .86 + .3), 0))
    f.put(on, tip, h * 2, 6.5)


def body(f, at, long, wide, fur, dark, rings=7, head=5.0, eyes='#1b1218', high=9.0):
    """A butterfly's body from its head down: the head with its eyes, the furry chest, the ringed belly."""
    belly = Spine(at.on([(0, 6), (0, 6 + long * .5), (0, 6 + long)]))
    w = table((0, wide * .72), (.25, wide * .8), (.6, wide * .66), (.9, wide * .38), (1, wide * .18))
    on, h = belly.tube(lambda s: w(s) * at.k)
    ring = np.abs(((belly.s * rings) % 1) - .5) * 2
    f.put(on, mix(dark, fur, (.35 + .3 * ring)), h * high * .8, 3, .55, shade=.30)
    f.light(on & (ring > .72), -.16)
    chest = Spine(at.on([(0, -9), (0, 1), (0, 9)]))
    w2 = table((0, wide * .72), (.4, wide * 1.18), (.8, wide * .95), (1, wide * .5))
    on, h = chest.tube(lambda s: w2(s) * at.k)
    hair = noise(2, 5) * .6 + noise(1, 9) * .4
    f.put(on, mix(dark, fur, .25 + .9 * hair), h * high, 4, .5, shade=.25)
    hx, hy = at.on([(0, -12.5)])[0]
    m = disc(hx, hy, head * at.k, head * .85 * at.k)
    f.put(m, mix(dark, fur, .2 + .5 * hair), dome(m, head * at.k, 5), 4, .5, shade=.2)
    for side in (-1, 1):
        ex, ey = at.on([(side * head * .82, -13.4)])[0]
        m = disc(ex, ey, 2.4 * at.k, 2.9 * at.k)
        f.put(m, eyes, dome(m, 2.4 * at.k, 3), 6, .7)
        f.light(disc(ex - .8, ey - 1.2, .9), .5)


def scaled(m, col, seed=3, by=.06):
    """The dust of scales: neighbouring pixels differ a little."""
    n = (grain(seed) - .5) * 2 * by
    return np.clip(np.asarray(col, float) * (1 + n[..., None]), 0, 255)


def both(at):
    return ((at, 1), (at.mirrored(), 2))


def white():
    """Large white (Pieris brassicae): black tips, two black spots, a breath of yellow at the root."""
    f = Thing()
    at = Place(92, 104, -7, 1.0)
    for p, seed in both(at):
        hind = Wing(p, [(0, 2), (14, 3), (34, 8), (49, 20), (54, 36), (47, 52), (34, 60), (20, 57), (9, 42), (3, 22)],
                    [(48, 16), (54, 32), (50, 48), (38, 59), (24, 58), (11, 45)], .08)
        c = mix('#f4f3ea', '#e9e6bb', ease(34, 4, hind.r))
        c = mix(c, '#c9cdc6', ease(1.3, .2, hind.vein) * .75)
        c = mix(c, '#5c6068', ease(20, 2, hind.r) * .5)
        f.put(hind.mask, scaled(hind.mask, c, seed), hind.relief(), 1, .75)
        m = hind.spot(40, 11, 4.6, 3.6)
        f.tint(m, '#26242e', .92)
        fore = Wing(p, [(0, -3), (16, -20), (38, -39), (56, -50), (64, -48), (66, -38), (61, -20), (54, -4), (44, 6), (24, 8), (6, 6)],
                    [(63, -48), (66, -38), (64, -27), (59, -14), (53, -1), (40, 7)], .12)
        c = mix('#fbfaf3', '#ecebcf', ease(30, 2, fore.r) * .8)
        c = mix(c, '#c4c8c4', ease(1.3, .2, fore.vein) * .75)
        c = mix(c, '#565a63', ease(26, 2, fore.r) * .55)
        # The front edge is dusky, the tip black, its inner side a row of teeth along the veins.
        c = mix(c, '#5a5b60', ease(3.2, .4, fore.rim([(0, -3), (16, -20), (38, -39), (56, -50)])) * .6)
        tip = fore.rim([(50, -46), (60, -51), (66, -42), (65, -32), (60, -17)])
        deep = 13.5 * ease(-10, -42, fore.v) + 3.5 + (noise(5, 11) - .5) * 5 + np.where(fore.vein < 1.4, 2.6, 0)
        black = fore.mask & (tip < deep)
        c = np.where(black[..., None], mix('#25222d', '#575663', ease(deep - 3.5, deep, tip) + ease(1.0, .2, fore.vein) * .4), c)
        f.put(fore.mask, scaled(fore.mask, c, seed + 4), fore.relief(), 3, .75, shade=.30, reach=4)
        for x, y, r in ((42, -19, 5.0), (37, -3, 4.4)):
            m = fore.spot(x, y, r, r * .86, 20)
            f.tint(m, '#23212b', .95)
            f.tint(fore.spot(x, y, r + .9, r * .86 + .9, 20) & ~m, '#77777d', .55)
    body(f, at, 38, 6.2, '#d8d9d6', '#3d3f4a', 8)
    for side in (-1, 1):
        a, b = at.on([(side * 2.0, -16), (side * 20, -48)])
        antenna(f, a, b, (side * -1.5, -2.5), '#e9e4cf', '#3a3a42')
    return f


def yellow():
    """Brimstone (Gonepteryx rhamni): the wings cut to a point like leaves, an orange dot on each."""
    f = Thing()
    at = Place(92, 104, 6, 1.0)
    for p, seed in both(at):
        hind = Wing(p, [(0, 2), (16, 2), (36, 6), (51, 17), (56, 31), (49, 45), (43, 57), (34, 55), (20, 54), (9, 40), (3, 20)],
                    [(49, 13), (56, 28), (50, 44), (42, 56), (26, 56), (11, 43)], .08)
        c = mix('#eedf4c', '#cfd24a', ease(44, 10, hind.r) * .6)
        c = mix(c, '#b9b13a', ease(1.4, .2, hind.vein) * .7)
        c = mix(c, '#d99a34', ease(2.0, .3, hind.edge) * .55)
        f.put(hind.mask, scaled(hind.mask, c, seed), hind.relief(1.9), 1, .8)
        f.tint(hind.spot(31, 24, 3.4), '#e0702a', .95)
        f.tint(hind.spot(30.4, 23.2, 1.3), '#ffb45c', .9)
        fore = Wing(p, [(0, -3), (14, -20), (34, -37), (52, -46), (68, -52), (63, -40), (60, -24), (54, -6), (45, 5), (24, 8), (6, 6)],
                    [(66, -51), (62, -36), (60, -23), (55, -9), (47, 3), (32, 7)], .12)
        c = mix('#fdf05a', '#f2e24a', ease(20, 60, fore.r))
        c = mix(c, '#cdbf3a', ease(1.4, .2, fore.vein) * .7)
        c = mix(c, '#c2743a', ease(1.9, .3, fore.edge) * .6)
        c = mix(c, '#c9c04a', ease(16, 2, fore.r) * .6)
        f.put(fore.mask, scaled(fore.mask, c, seed + 4), fore.relief(1.9), 3, .8, shade=.30, reach=4)
        f.tint(fore.spot(35, -18, 3.2), '#e0702a', .95)
        f.tint(fore.spot(34.4, -18.8, 1.2), '#ffb45c', .9)
    body(f, at, 36, 6.4, '#e9e6d2', '#6f6a5c', 8, eyes='#33251d')
    for side in (-1, 1):
        a, b = at.on([(side * 2.0, -16), (side * 17, -42)])
        antenna(f, a, b, (side * 2.0, -1.5), '#c9586a', '#a5525e', 2.0)
    return f


def orange():
    """Small tortoiseshell (Aglais urticae): black and yellow bars in front, blue half-moons along the dark edge."""
    f = Thing()
    at = Place(92, 106, -4, 1.0)
    for p, seed in both(at):
        hind = Wing(p, [(0, 2), (15, 2), (34, 4), (47, 9), (54, 19), (51, 27), (55, 34), (48, 42), (42, 47), (36, 53), (26, 52), (19, 55), (10, 42), (3, 22)],
                    [(48, 9), (54, 20), (55, 33), (46, 45), (35, 53), (19, 54)], .08)
        edge = hind.rim([(40, 5), (54, 19), (55, 34), (42, 47), (36, 53), (19, 55), (10, 42)])
        c = mix('#e8672a', '#f08c34', ease(20, 46, hind.r))
        c = np.where((hind.r < 25 + 3 * noise(4, 8) + np.where(hind.vein < 1.2, 2, 0))[..., None], mix('#3a2620', '#6b4630', noise(2, 14)), c)
        c = np.where((edge < 9.2)[..., None], mix('#2b1c1f', '#4a2f28', noise(3, 4)), c)
        c = np.where((edge < 2.2)[..., None], rgb('#b9875a'), c)
        f.put(hind.mask, scaled(hind.mask, c, seed), hind.relief(), 1, .75)
        # A half-moon of blue in each cell of the edge.
        moon = hind.mask & (np.abs(edge - 5.6) < 1.9) & (hind.vein > 1.9)
        f.tint(moon, '#5f9ae0')
        f.tint(moon & (np.abs(edge - 6.6) < .9), '#a9d4ff')
        fore = Wing(p, [(0, -3), (15, -18), (34, -34), (52, -43), (61, -42), (60, -35), (64, -29), (59, -18), (57, -7), (50, 4), (42, 6), (24, 7), (6, 6)],
                    [(61, -41), (63, -30), (60, -18), (57, -7), (50, 3), (32, 7)], .12)
        edge = fore.rim([(56, -44), (61, -42), (60, -35), (64, -29), (59, -18), (57, -7), (50, 4), (42, 6)])
        front = fore.rim([(0, -3), (15, -18), (34, -34), (52, -43), (57, -44)])
        c = mix('#ee6a26', '#f58a30', ease(14, 50, fore.r))
        c = np.where((fore.r < 13)[..., None], mix('#5a3626', '#8a5230', noise(2, 21)), c)
        c = np.where((edge < 8.0)[..., None], mix('#2b1c1f', '#4a2f28', noise(3, 6)), c)
        c = np.where((edge < 2.0)[..., None], rgb('#b9875a'), c)
        f.put(fore.mask, scaled(fore.mask, c, seed + 4), fore.relief(), 3, .75, shade=.30, reach=4)
        moon = fore.mask & (np.abs(edge - 5.0) < 1.6) & (fore.vein > 1.8)
        f.tint(moon, '#5f9ae0')
        # The bars at the front edge by turns: black, yellow, black, yellow, black, white.
        way = fore.u * .72 - fore.v * .69
        bar = fore.mask & (front < 11.5 - 3 * ease(40, 66, way)) & (edge > 5)
        for a, b, col in ((14, 24, '#2a1a1d'), (24, 32, '#f7d25a'), (32, 43, '#2a1a1d'), (43, 51, '#f9dc74'), (51, 63, '#2a1a1d'), (63, 68, '#fff6e2')):
            f.tint(bar & (way >= a) & (way < b), col, .96)
        for x, y, r in ((29, 0, 4.2), (43, -9, 2.9), (43, -20, 2.9)):
            f.tint(fore.spot(x, y, r, r * .9), '#2a1a1d', .95)
        f.tint(fore.spot(36, 1.0, 3.0, 2.4), '#f7cf62', .8)
        f.tint(fore.mask & (front < 1.6), '#5d4a36', .8)
    body(f, at, 34, 6.0, '#a9764a', '#2e1f1f', 7)
    for side in (-1, 1):
        a, b = at.on([(side * 2.0, -16), (side * 22, -45)])
        antenna(f, a, b, (side * -1.0, -2.0), '#f2d28a', '#2a2126')
    return f


def blue():
    """Common blue (Polyommatus icarus): a sky of blue, a thin dark edge and a white fringe."""
    f = Thing()
    at = Place(92, 102, 9, 1.0)
    for p, seed in both(at):
        hind = Wing(p, [(0, 2), (15, 1), (34, 3), (47, 12), (53, 26), (50, 41), (40, 52), (28, 55), (17, 50), (8, 36), (3, 20)],
                    [(47, 11), (53, 25), (50, 40), (40, 51), (26, 54), (10, 40)], .08)
        c = steps(['#8fb2ff', '#5d84ec', '#4a63d8', '#5a5ad0'], ease(4, 56, hind.r))
        c = mix(c, '#2f3f9c', ease(1.5, .2, hind.vein) * .62)
        c = np.where((hind.edge < 4.4)[..., None], mix('#23264f', '#33406f', noise(2, 5)), c)
        c = np.where((hind.edge < 2.6)[..., None], rgb('#f7f8ff'), c)
        f.put(hind.mask, scaled(hind.mask, c, seed, .05), hind.relief(1.7), 1, .8)
        for x, y in ((45, 34), (37, 45), (26, 48)):
            f.tint(hind.spot(x, y, 1.7), '#1d2146', .9)
        fore = Wing(p, [(0, -3), (15, -20), (35, -37), (52, -47), (60, -44), (62, -32), (58, -16), (51, -2), (42, 6), (24, 7), (6, 5)],
                    [(60, -45), (62, -32), (59, -18), (53, -5), (43, 5), (28, 7)], .12)
        c = steps(['#a9c6ff', '#6f97f5', '#5476ea', '#5a66de'], ease(4, 66, fore.r))
        c = mix(c, '#33479f', ease(1.5, .2, fore.vein) * .62)
        c = mix(c, '#cfe0ff', ease(3.0, .6, fore.rim([(0, -3), (15, -20), (35, -37), (52, -47)])) * .7)
        rim = fore.rim([(54, -48), (60, -44), (62, -32), (58, -16), (51, -2), (42, 6), (24, 8)])
        c = np.where((rim < 4.6)[..., None], mix('#23264f', '#33406f', noise(2, 7)), c)
        c = np.where((rim < 2.6)[..., None], rgb('#fbfbff'), c)
        f.put(fore.mask, scaled(fore.mask, c, seed + 4, .05), fore.relief(1.7), 3, .8, shade=.30, reach=4)
    body(f, at, 32, 5.8, '#c3d3f2', '#3c456e', 7, eyes='#20243c')
    for side in (-1, 1):
        a, b = at.on([(side * 2.0, -16), (side * 18, -44)])
        antenna(f, a, b, (side * -1.5, -2.0), '#f0ead8', '#39405e')
    return f


def purple():
    """Purple emperor (Apatura iris): dark wings with a violet shine, a white band, an eye on each hind wing."""
    f = Thing()
    at = Place(92, 105, -5, 1.0)
    for p, seed in both(at):
        hind = Wing(p, [(0, 2), (16, 2), (36, 6), (49, 16), (55, 30), (52, 42), (47, 50), (38, 56), (30, 60), (22, 55), (9, 40), (3, 20)],
                    [(49, 14), (55, 28), (52, 43), (40, 56), (28, 59), (11, 44)], .08)
        edge = hind.rim([(44, 10), (55, 30), (47, 50), (30, 60), (20, 54)])
        shine = ease(8, 34, hind.r) * ease(4, 14, edge)
        c = mix('#2a1d2c', '#6d3bd2', shine * (.55 + .45 * noise(9, 31)))
        c = mix(c, '#241726', ease(1.4, .2, hind.vein) * .7)
        c = np.where((np.abs(edge - 3.2) < 1.1)[..., None], rgb('#8c6a5c'), c)
        c = np.where((edge < 1.6)[..., None], rgb('#e6dccf'), c)
        f.put(hind.mask, scaled(hind.mask, c, seed), hind.relief(), 1, .75)
        band = hind.patch([(12, 8), (24, 10), (36, 12), (46, 18), (44, 23), (33, 20), (22, 17), (15, 20), (14, 34), (10, 32), (9, 18)])
        f.tint(band, '#f6efff', .95)
        m = hind.spot(41, 41, 5.4)
        f.tint(m, '#f0913a')
        f.tint(hind.spot(41, 41, 3.4), '#241726')
        f.tint(hind.spot(40.2, 40.2, 1.3), '#cfd8ff')
        fore = Wing(p, [(0, -3), (15, -20), (36, -38), (54, -48), (63, -46), (62, -36), (57, -24), (57, -10), (52, 3), (43, 8), (24, 8), (6, 6)],
                    [(62, -46), (61, -34), (57, -22), (57, -9), (51, 4), (32, 8)], .12)
        edge = fore.rim([(56, -49), (63, -46), (62, -36), (57, -24), (57, -10), (52, 3), (43, 8)])
        shine = ease(8, 38, fore.r) * ease(3, 13, edge)
        c = mix('#2c1f30', '#7a45e6', shine * (.55 + .45 * noise(9, 37)))
        c = mix(c, '#231628', ease(1.4, .2, fore.vein) * .7)
        c = np.where((np.abs(edge - 3.4) < 1.0)[..., None], rgb('#7c5d58'), c)
        c = np.where((edge < 1.4)[..., None], rgb('#d9cdc4'), c)
        f.put(fore.mask, scaled(fore.mask, c, seed + 4), fore.relief(), 3, .75, shade=.32, reach=4)
        for x, y, r, q, a in ((27, -21, 4.4, 2.6, -38), (36, -24, 4.0, 2.7, -20), (44, -30, 3.2, 2.2, 10), (46, -14, 3.6, 2.8, 0), (38, -6, 3.4, 2.8, 0),
                              (30, 0, 3.4, 2.6, 0), (52, -38, 2.6, 1.8, 30), (54, -33, 2.0, 1.6, 0)):
            f.tint(fore.spot(x, y, r, q, a), '#fbf6ff', .96)
        f.tint(fore.spot(47, -1, 3.2), '#e0873e', .8)
        f.tint(fore.spot(47, -1, 1.8), '#241726')
    body(f, at, 36, 6.4, '#8f7a8e', '#241a28', 8)
    for side in (-1, 1):
        a, b = at.on([(side * 2.0, -16), (side * 21, -47)])
        antenna(f, a, b, (side * -1.0, -2.0), '#e9a65a', '#2a2126', 2.3)
    return f


# ---------------------------------------------------------------- beetles and the rest

def limb(f, pts, wide, col, high=3.0, base=1.0, shade=.25, n=20):
    """A leg or a horn along the points, `wide` (half its width, by its length 0..1)."""
    s = Spine(pts, n)
    w = table(*wide) if isinstance(wide, (list, tuple)) else wide
    on, h = s.tube(w)
    f.put(on, col, h * high, base, .8, shade=shade)
    return s, on


def leg(f, at, joints, thick, col, spines=0, claw=True, base=1.0):
    """A beetle's leg: a thick thigh, a shin with thorns, thin toes; the joints by the thing's own coordinates."""
    p = at.on(joints)
    k = at.k
    toes, _ = limb(f, [p[2], (p[2] + p[3]) / 2, p[3]], [(0, 1.3 * k), (1, .9 * k)], mix(col, '#000000', .25), 2, base)
    if claw:
        d = p[3] - p[2]
        d = d / max(np.hypot(*d), 1e-6)
        for q in (-.6, .6):
            c, s = math.cos(q), math.sin(q)
            e = p[3] + np.array([d[0] * c - d[1] * s, d[0] * s + d[1] * c]) * 4.2 * k
            limb(f, [p[3], (p[3] + e) / 2, e], [(0, .9 * k), (1, .6 * k)], mix(col, '#000000', .35), 1, base, 0)
    shin, _ = limb(f, [p[1], (p[1] + p[2]) / 2, p[2]], [(0, thick * .55 * k), (.7, thick * .62 * k), (1, thick * .5 * k)], col, 3, base + 1)
    for i in range(spines):
        s = .3 + .6 * i / max(spines - 1, 1)
        for side in ((-1, 1) if spines > 2 else (1,)):
            a, b = shin.on(s, side * thick * .5 * k), shin.on(min(s + .1, 1.05), side * (thick * .5 + 2.6) * k)
            limb(f, [a, (a + b) / 2, b], [(0, 1.0 * k), (1, .5 * k)], mix(col, '#000000', .2), 1, base, 0)
    limb(f, [p[0], (p[0] + p[1]) / 2, p[1]], [(0, thick * .8 * k), (.5, thick * k), (1, thick * .7 * k)], col, 4, base + 1.5)


def shell(f, at, pts, col, high, width, seam=True, split=0.0, base=6.0, gleam=.0, k=.62, dots=None):
    """A beetle's back out of its outline's right half: domed, a seam along its middle."""
    half = np.asarray(pts, float)
    line = np.vstack([curve(half, 14), curve(half, 14)[::-1] * (-1, 1)])
    m = area(at.on(line))
    u, v = at.of()
    h = dome(m, width * at.k, high)
    c = col(u, v, m) if callable(col) else col
    f.put(m, c, h, base, k, 1.4, shade=.4, reach=5)
    if seam:
        s = m & (np.abs(u) < .75)
        f.light(s, -.26)
        f.light(m & (np.abs(u - 1.4) < .75), .07)
    return m, u, v, h


def gleam(f, m, x, y, rx, ry, turn, by=.42):
    """The light of the sky on something smooth."""
    p = Place(x, y, turn)
    a, b = p.of()
    q = np.hypot(a / rx, b / ry)
    f.light(m & (q < 1), by * ease(1.0, .35, q))


def ladybird():
    """Seven-spot ladybird (Coccinella septempunctata)."""
    f = Thing()
    at = Place(92, 112, 14, 1.08)
    ink = '#2a2028'
    for side in (-1, 1):
        for j in (((20, -26), (39, -36), (46, -48), (53, -55)), ((26, 0), (47, -4), (59, 6), (67, 9)), ((20, 24), (39, 34), (46, 49), (54, 57))):
            leg(f, at, [(x * side, y) for x, y in j], 3.3, ink, 0)
        a, b = at.on([(side * 7, -52), (side * 20, -66)])
        antenna(f, a, b, (side * 3, 2), '#4a3830', '#4a3830', 2.0)
    head = area(at.on(curve([(0, -58), (9, -56), (13, -48), (10, -42), (0, -40), (-10, -42), (-13, -48), (-9, -56)], 8, True)))
    f.put(head, ink, dome(head, 9, 6), 4, .6, shade=.3)
    for side in (-1, 1):
        x, y = at.on([(side * 6.5, -53)])[0]
        f.tint(disc(x, y, 2.6, 2.0), '#f3ead2')
    neck, u, v, h = shell(f, at, [(0, -51), (12, -51), (24, -45), (29, -36), (26, -29), (0, -27)], ink, 9, 12, False, base=5)
    for side in (-1, 1):
        m = neck & area(at.on(curve([(side * 15, -49), (side * 24, -45), (side * 28, -36), (side * 23, -32), (side * 17, -38)], 8, True)))
        f.tint(m, '#fbf3dd')
    def red(u, v, m):
        return mix(steps(['#ff6a3c', '#ea3423', '#c21f26'], ease(-30, 46, v + u * .2)), '#7e1522', ease(6, 1.5, edt(m)) * .55)
    back, u, v, h = shell(f, at, [(0, -30), (15, -30), (31, -23), (41, -7), (41, 12), (33, 31), (18, 45), (0, 50)], red, 25, 31, base=6)
    for x, y, r in ((0, -22, 7.6), (22, -10, 7.0), (-22, -10, 7.0), (14, 11, 6.8), (-14, 11, 6.8), (27, 21, 5.6), (-27, 21, 5.6)):
        m = back & (((u - x) / r) ** 2 + ((v - y) / (r * 1.02)) ** 2 <= 1)
        f.tint(m, '#241a20')
    for side in (-1, 1):
        m = back & (((u - side * 7) / 5) ** 2 + ((v + 27) / 3) ** 2 <= 1) & (np.abs(u) > 5)
        f.tint(m, '#fff3e0')
    x, y = at.on([(-14, -8)])[0]
    gleam(f, back, x, y, 13, 8, -38, .40)
    return f


def stag():
    """Stag beetle (Lucanus cervus), a male: the jaws are as long as a third of him."""
    f = Thing()
    at = Place(92, 118, -8, 1.06)
    leather, jaw = '#6b2f22', '#7c2d1c'
    for side in (-1, 1):
        for j in (((22, -14), (42, -30), (47, -50), (56, -66)), ((24, 10), (49, 8), (62, 22), (73, 30)), ((19, 26), (42, 42), (49, 62), (58, 76))):
            leg(f, at, [(x * side, y) for x, y in j], 3.9, '#3d2320', 3)
        # Elbowed feelers with a comb at their end.
        e = at.on([(side * 20, -45), (side * 37, -52), (side * 46, -66)])
        limb(f, [e[0], (e[0] + e[1]) / 2, e[1]], [(0, 1.2), (1, 1.0)], '#3a2522', 1.5, 2)
        limb(f, [e[1], (e[1] + e[2]) / 2, e[2]], [(0, .9), (1, 1.0)], '#3a2522', 1.5, 2)
        for i in range(4):
            q = e[1] + (e[2] - e[1]) * (.62 + .13 * i)
            o = q + (at.on([(side * 5.5, 1.5)])[0] - at.on([(0, 0)])[0])
            limb(f, [q, (q + o) / 2, o], [(0, 1.0), (1, 1.2)], '#4a2c26', 1.5, 2, 0)
        # The jaw, its tooth on the inside, forked at the tip.
        j = [(side * 11, -48), (side * 25, -62), (side * 27, -82), (side * 15, -100)]
        for tooth in ([(side * 27, -78), (side * 18, -80), (side * 12, -78)], [(side * 21, -93), (side * 13, -94), (side * 7, -90)], [(side * 23, -66), (side * 18, -67), (side * 15, -66)]):
            limb(f, at.on(tooth), [(0, 3.4), (.6, 2.2), (1, .6)], jaw, 3.4, 4, .15)
        limb(f, at.on(j), [(0, 6.6), (.3, 5.4), (.7, 4.0), (1, .8)], lambda_col(at, jaw), 6, 5, .3)
    back, u, v, h = shell(f, at, [(0, -8), (13, -9), (24, -6), (28, 6), (27, 24), (21, 42), (11, 53), (0, 56)],
                          lambda u, v, m: mix(steps(['#8a3f28', '#6e2c20', '#4d1f1c'], ease(-6, 56, v)), '#2e1414', ease(5, 1, edt(m)) * .5), 15, 21, base=6)
    f.light(back & (np.abs(np.abs(u) - 11) < .7), -.06)
    neck, u, v, h = shell(f, at, [(0, -29), (17, -30), (27, -26), (30, -18), (26, -9), (0, -7)], '#38221f', 10, 11, False, base=7)
    f.light(neck & (np.abs(u) < 1.2) & (v > -26) & (v < -11), -.16)
    head, u, v, h = shell(f, at, [(0, -50), (15, -50), (22, -48), (31, -44), (32, -36), (25, -29), (0, -28)], '#40231e', 9, 9, False, base=8)
    ridge = head & (np.abs(v + 45 - np.abs(u) * .12) < 1.6)
    f.light(ridge, .18)
    for side in (-1, 1):
        x, y = at.on([(side * 29.5, -39)])[0]
        m = disc(x, y, 3.0)
        f.put(m, '#160f12', dome(m, 3, 3), 9, .6)
        f.light(disc(x - 1, y - 1, 1.1), .5)
    for m, x, y, a, b, t, by in ((back, -12, 6, 5, 17, 6, .30), (neck, -12, -21, 9, 3.2, -8, .28), (head, -10, -40, 9, 3, -6, .22)):
        x, y = at.on([(x, y)])[0]
        gleam(f, m, x, y, a, b, t + at_turn(at), by)
    return f


def at_turn(at):
    return math.degrees(math.atan2(at.s, at.c))


def lambda_col(at, dark):
    """A jaw's colour: redder and lighter to its tip."""
    u, v = at.of()
    return mix(dark, '#b0452a', ease(-60, -100, v))


def chafer():
    """Rose chafer (Cetonia aurata): green metal with a golden light and white strokes across the wing cases."""
    f = Thing()
    at = Place(92, 112, 10, 1.12)
    for side in (-1, 1):
        for j in (((20, -20), (38, -34), (43, -47), (51, -56)), ((25, 6), (46, 6), (57, 18), (66, 24)), ((20, 26), (38, 40), (44, 56), (52, 66))):
            leg(f, at, [(x * side, y) for x, y in j], 4.2, '#2f6a35', 3)
        e = at.on([(side * 9, -49), (side * 17, -56), (side * 23, -58)])
        limb(f, [e[0], (e[0] + e[1]) / 2, e[1]], [(0, 1.1), (1, .9)], '#3a3420', 1.5, 2)
        for i in (-1, 0, 1):
            o = e[1] + (at.on([(side * 7, -4 + i * 3.4)])[0] - at.on([(0, 0)])[0])
            limb(f, [e[1], (e[1] + o) / 2, o], [(0, 1.0), (1, 1.5)], '#5a4a24', 1.5, 2, 0)
    def green(u, v, m):
        c = steps(['#c8e24a', '#5fc23f', '#1f9a4c', '#137a5a'], ease(-34, 48, v * .8 + u * .55))
        c = mix(c, '#e8b54a', ease(.62, .95, noise(16, 77)) * .35)
        return mix(c, '#0d4a3c', ease(5, 1, edt(m)) * .55)
    head, *_ = shell(f, at, [(0, -56), (8, -56), (12, -53), (12, -44), (0, -41)], green, 6, 7, False, base=5)
    for side in (-1, 1):
        x, y = at.on([(side * 12.5, -46)])[0]
        m = disc(x, y, 2.6)
        f.put(m, '#1c1712', dome(m, 2.6, 3), 7, .6)
        f.light(disc(x - .8, y - .9, .9), .5)
    back, u, v, h = shell(f, at, [(0, -16), (16, -20), (29, -13), (32, 4), (31, 26), (25, 43), (12, 50), (0, 51)], green, 16, 20, base=6)
    # Two long low ribs and the white strokes.
    for side in (-1, 1):
        f.light(back & (np.abs(side * u - 13 - 2.0 * np.sin((v + 10) / 24)) < .8) & (v > -4), -.10)
        for x, y, a, b in ((20, 19, 6.0, 1.5), (13, 27, 4.4, 1.4), (24, 31, 4.6, 1.4), (17, 38, 4.0, 1.3), (27, 12, 2.6, 1.2), (9, 36, 2.6, 1.1)):
            q = side * u
            w = back & (np.abs(q - x) < a) & (np.abs(v - y - 1.4 * np.sin(q * .9)) < b)
            f.tint(w, '#f4f6da', .95)
    neck, u, v, h = shell(f, at, [(0, -45), (10, -44), (21, -36), (27, -24), (25, -17), (12, -15), (0, -17)], green, 11, 14, False, base=8)
    tri = area(at.on([(-7, -17), (7, -17), (0, -4)]))
    f.put(tri, green(u, v, tri), dome(tri, 4, 3), 21, .6, shade=.3)
    pits = (noise(2, 3) > .80) & neck
    f.light(pits, -.10)
    for m, x, y, a, b, t, by in ((back, -14, 4, 5.5, 15, 5, .34), (neck, -9, -34, 8, 4, -32, .36)):
        x, y = at.on([(x, y)])[0]
        gleam(f, m, x, y, a, b, t + at_turn(at), by)
    return f


def grasshopper():
    """Great green bush-cricket (Tettigonia viridissima), from the side."""
    f = Thing()
    at = Place(88, 122, -24, 1.12)
    green, dark = '#6fb83a', '#3f7f2c'
    P = at.on
    # The far legs.
    for j in (((-28, 6), (-40, 22), (-50, 38), (-56, 40)), ((-14, 8), (-20, 26), (-14, 44), (-19, 48))):
        leg(f, at, j, 2.4, '#4a8a30', 2)
    far = P([(4, 2), (30, -30), (54, 32), (62, 34)])
    limb(f, [far[1], (far[1] + far[2]) / 2, far[2]], [(0, 1.6), (1, 1.2)], '#4a8a30', 2, 1)
    limb(f, [far[0], (far[0] * .5 + far[1] * .5), far[1]], [(0, 5.2), (.4, 4.0), (1, 1.8)], '#4a8a30', 3, 2)
    # The belly under the wings, ringed, a sabre at its end.
    s, on = limb(f, P([(-18, 6), (10, 8), (38, 5), (50, 2)]), [(0, 10), (.5, 9.5), (.85, 6.5), (1, 4)], mix('#9ccf52', '#5b9c34', noise(3, 4)), 8, 2)
    f.light(on & (np.abs(((s.s * 9) % 1) - .5) > .40), -.16)
    limb(f, P([(46, 3), (62, 4), (78, 10)]), [(0, 2.6), (.6, 2.2), (1, .5)], '#7a6a34', 3, 1)
    # The long wings laid along the back.
    w = area(P(curve([(-26, -8), (-8, -14), (22, -13), (54, -6), (78, 2), (82, 6), (72, 9), (44, 9), (10, 6), (-16, 6)], 12, True)))
    u, v = at.of()
    c = mix(steps(['#a6d94c', '#74bd3c', '#4f9a36'], ease(-14, 9, v)), '#8a6a34', ease(-9, -13, v + np.abs(u - 20) * .02) * .7)
    f.put(w, c, dome(w, 9, 7) + noise(3, 9) * .8, 5, .55, shade=.35, reach=5)
    rib = np.min([away(P(curve(q, 10))) for q in ([(-22, -3), (20, -4), (78, 5)], [(-20, 1), (20, 2), (70, 8)], [(-20, -8), (16, -10), (66, 0)])], axis=0)
    f.light(w & (rib < .8), -.14)
    net = (np.abs(((u * .16 + v * .10) % 1) - .5) < .07) | (np.abs(((u * .16 - v * .22) % 1) - .5) < .07)
    f.light(w & net, -.07)
    # The saddle of the neck and the head.
    m = area(P(curve([(-44, -10), (-30, -14), (-16, -11), (-12, 0), (-16, 11), (-32, 11), (-42, 8)], 10, True)))
    f.put(m, steps(['#b9e05a', '#79c03e', '#4f9434'], ease(-12, 11, v)), dome(m, 11, 9), 6, .6, 1.0, shade=.35)
    f.tint(m & (v < -9.5), '#8f6636', .75)
    m = area(P(curve([(-58, -8), (-50, -14), (-41, -11), (-39, 2), (-43, 12), (-51, 15), (-57, 8), (-60, 0)], 10, True)))
    f.put(m, steps(['#c2e566', '#83c844', '#569a38'], ease(-13, 14, v)), dome(m, 9, 9), 7, .6, 1.0, shade=.35)
    x, y = P([(-52, -5)])[0]
    e = disc(x, y, 4.6, 3.8, 20)
    f.put(e, '#6b2f2c', dome(e, 4, 4), 14, .55, shade=.25)
    f.light(disc(x - 1.4, y - 1.6, 1.3), .55)
    f.light(m & (np.abs(u + 53) < 4) & (np.abs(v - 9) < .8), -.25)
    for b, bend in (((8, -74), (6, -16)), ((-34, -78), (-10, -8))):
        a, c = P([(-55, -12), b])
        q = Spine([a, ((a[0] + c[0]) / 2 + bend[0], (a[1] + c[1]) / 2 + bend[1]), c])
        on, h = q.tube(lambda s: 1.0 - .35 * s)
        f.put(on, mix('#7fae3a', '#8a5a2c', ease(.1, .8, q.s)), h, 12)
    # The near legs, the great jumping one last.
    leg(f, at, ((-34, 8), (-50, 18), (-62, 34), (-70, 36)), 2.7, green, 2, base=6)
    leg(f, at, ((-18, 9), (-30, 27), (-27, 46), (-34, 50)), 2.7, green, 2, base=6)
    near = P([(2, 5), (40, -36), (60, 38), (70, 42)])
    shin, _ = limb(f, [near[1], (near[1] + near[2]) / 2 + (1.5, 0), near[2]], [(0, 2.0), (.5, 1.6), (1, 1.5)], '#86b83e', 2.4, 8, .3)
    for i in range(7):
        t = .28 + .1 * i
        a, b = shin.on(t, 1.4), shin.on(t + .045, 4.4)
        limb(f, [a, (a + b) / 2, b], [(0, .9), (1, .6)], '#5c7a2c', 1, 8, 0)
    limb(f, [near[2], (near[2] + near[3]) / 2, near[3]], [(0, 1.5), (1, 1.1)], '#7a8a34', 2, 8)
    thigh, on = limb(f, [near[0], near[0] * .55 + near[1] * .45 + (-2.0, -2.0), near[1]], [(0, 6.0), (.22, 8.6), (.55, 5.6), (.85, 2.6), (1, 2.9)],
                     mix('#93d04a', '#4d9434', noise(4, 6) * .3), 7, 9, .4)
    # A herring-bone along the thigh.
    bone = np.abs(((thigh.s * 13 + np.abs(thigh.d) * .10) % 1) - .5) < .13
    f.light(on & bone & (thigh.s < .8), -.12)
    f.light(on & (np.abs(thigh.d) < .7) & (thigh.s < .85), -.14)
    f.tint(on & (thigh.s > .93), '#8a5a30', .7)
    return f


def dragonfly():
    """A hawker (Aeshna cyanea) in blue: four wings of glass with their net of veins, the great eyes, the marked belly."""
    f = Thing()
    at = Place(92, 100, 18, 1.0)
    for p, seed in both(at):
        for shape, front, base in (([(0, 6), (18, 7), (44, 13), (66, 22), (74, 30), (70, 37), (54, 38), (32, 33), (14, 24), (3, 14)], [(0, 6), (18, 7), (44, 13), (66, 22), (74, 30)], 3),
                                   ([(0, -8), (20, -18), (48, -31), (70, -40), (80, -38), (80, -29), (66, -20), (42, -11), (18, -2), (3, 1)], [(0, -8), (20, -18), (48, -31), (70, -40), (80, -38)], 5)):
            w = Wing(p, shape, [], .05)
            edge, lead = w.edge, w.rim(front)
            u, v = w.u, w.v
            c = mix('#dff1f8', '#a9d2e6', noise(12, 5 + seed))
            # The net: long veins along the wing, short ones across, finer to the back edge.
            line = np.abs(((lead / 4.2) % 1) - .5) > .42
            row = (lead / 4.2).astype(int)
            net = np.abs(((u / (6.4 - np.minimum(row, 5) * .5) + row * .5) % 1) - .5) > .43
            dark = w.mask & ((edge < 1.0) | (lead < 1.8) | ((line | net) & (edge > 1)))
            c = np.where(dark[..., None], rgb('#3f5a70'), c)
            c = np.where((w.mask & (lead < 1.8))[..., None], rgb('#2e4356'), c)
            shine = np.abs(((u + v * .7) / 26 + noise(20, 3) * .4) % 1 - .5) < .10
            f.put(w.mask, c, w.r * .05 + edge.clip(0, 2) * .3, base, .8, through=np.where(dark, .0, .50))
            f.light(w.mask & shine & ~dark, .24)
            m = w.mask & (lead > .6) & (lead < 4.4) & (np.abs(u - (58 if base == 3 else 66)) < 4.5)
            f.tint(m, '#2f2a2c')
            f.soft[m] = 0
            f.soft[w.mask & (w.r < 9)] = .15
            f.tint(w.mask & (w.r < 10) & ~dark, '#e0b35c', .5)
    # The belly in ten rings, blue marks on black.
    s, on = limb(f, at.on([(0, 8), (1, 34), (-1, 62), (2, 92)]), [(0, 6.4), (.1, 5.0), (.22, 3.4), (.5, 4.0), (.85, 4.6), (1, 3.0)], '#23303c', 7, 6, .35)
    ring = s.s * 10
    f.light(on & ((ring % 1) < .12), -.3)
    f.tint(on & ((ring % 1) > .42) & ((ring % 1) < .86) & (np.abs(s.d) > 1.0), '#3fa9e8')
    f.tint(on & ((ring % 1) > .16) & ((ring % 1) < .34) & (np.abs(s.d) > .8), '#8edc5a')
    f.tint(on & (ring > 7.4) & ((ring % 1) > .3), '#54bdf2')
    for side in (-1, 1):
        a, b = at.on([(side * 1.5 + 2, 91), (side * 5 + 2.5, 102)])
        limb(f, [a, (a + b) / 2, b], [(0, 1.3), (1, .7)], '#23303c', 1.5, 5, .1)
    chest = area(at.on(curve([(0, -17), (8, -15), (12, -5), (10, 6), (5, 13), (0, 15), (-5, 13), (-10, 6), (-12, -5), (-8, -15)], 8, True)))
    u, v = at.of()
    f.put(chest, mix('#2b2f2a', '#4c4a34', noise(3, 6)), dome(chest, 11, 11), 7, .55, 1.0, shade=.4)
    for side in (-1, 1):
        f.tint(chest & (np.abs(side * u - 5 - v * .12) < 1.9) & (np.abs(v + 3) < 9), '#8fd65a')
        f.tint(chest & (np.abs(side * u - 10) < 1.3) & (np.abs(v) < 6), '#46a8e0', .9)
    face = area(at.on(curve([(-5, -29), (5, -29), (7, -23), (0, -18), (-7, -23)], 6, True)))
    f.put(face, '#a8d65a', dome(face, 5, 4), 8, .6, shade=.3)
    for side in (-1, 1):
        x, y = at.on([(side * 6.6, -23.5)])[0]
        e = disc(x, y, 7.2, 6.2, side * 28 + at_turn(at))
        f.put(e, mix('#2f7fc2', '#6fd0d8', ease(y + 5, y - 5, yy)), dome(e, 7, 7), 9, .55, 1.0, shade=.3)
        dots = ((xx.astype(int) + yy.astype(int)) % 2 == 0) & e
        f.light(dots, -.05)
        f.light(disc(x - 2.0, y - 2.6, 1.9, 1.4), .5)
    return f


ALL = {'butterfly_white': white, 'butterfly_yellow': yellow, 'butterfly_orange': orange, 'butterfly_blue': blue, 'butterfly_purple': purple,
       'ladybird': ladybird, 'stag_beetle': stag, 'rose_chafer': chafer, 'grasshopper': grasshopper, 'dragonfly': dragonfly}
