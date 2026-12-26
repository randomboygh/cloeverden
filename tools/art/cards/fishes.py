"""The trophy fish of the collection's cards (docs/systems/cards.md): each a relief of model.py, leaping out of its water. A fish is
told by its own coordinates: `s` along its back from the snout (0) to the root of the tail (1), `v` across it from the back
(-1) to the belly (1); its fins hang on them, so it bends as one."""
import math
import numpy as np
from scipy import ndimage as ndi
from model import (SIZE, Place, Spine, Thing, area, away, curve, disc, dome, ease, edt, grain, lies, mix, noise, rgb, steps, table, xx, yy)


class Fish:
    """`long`: the body's length in pixels; `up`, `low`: how high it is over and under its line, in shares of the length;
    `bend`: how its line is curved (degrees from head to tail); `turn`: how steeply it leaps; `flip`: it looks to the right."""
    def __init__(self, long, up, low, bend=34.0, turn=52.0, flip=False, at=(92, 104), high=15.0):
        self.f = Thing()
        self.long, self.flip, self.high = long, flip, high
        n = 40
        a = np.radians(np.linspace(-bend * .5, bend * .5, n))
        step = np.stack([np.cos(a), np.sin(a)], 1) * long / (n - 1)
        p = np.cumsum(step, 0)
        p -= (p[0] + p[-1]) / 2 + (0, (p[:, 1].max() - p[:, 1].min()) * .25)
        self.at = Place(at[0], at[1], -turn if flip else turn, 1.0, flip)
        self.line = Spine(self.at.on(p[::4]), 12)
        self.side = -1.0 if flip else 1.0
        self.up, self.low = table(*up), table(*low)
        l = self.line
        self.s, self.d = l.s, l.d * self.side
        # Before the snout and past the tail's root nothing is of the body.
        w = np.where(self.d < 0, self.up(self.s), self.low(self.s)) * long
        self.v = np.clip(self.d / np.maximum(w, .1), -1.6, 1.6)
        self.mask = (np.abs(self.v) <= 1) & (l.over < .8) & (w > .3)
        self.px = self.s * long

    def on(self, s, d):
        """The spot at `s` and `d` pixels under the body's line."""
        s, d = np.asarray(s, float), np.asarray(d, float) * self.side
        p = self.line.on(np.clip(s, 0, 1), d)
        t = np.stack([np.interp(np.clip(s, 0, 1), self.line.at, self.line.t[:, i]) for i in (0, 1)], -1)
        return p + t * ((s - np.clip(s, 0, 1)) * self.long)[..., None]

    def edge(self, s, under):
        """How far the body's own edge is from its line there."""
        return (self.low(np.clip(s, 0, 1)) if under else -self.up(np.clip(s, 0, 1))) * self.long

    def fin(self, pts, col, root=None, rays=12, spiny=False, under=None, base=1.0, dark=.20, tip=None, tips=6.0, shade=.0, marks=None, high=2.0):
        """A fin by its outline: [s, how far off the body's edge (or, with `under` None, off its line)], ...; `root`: the
        spot its rays come from."""
        q = np.array([(s, d + (self.edge(s, under) if under is not None else 0)) for s, d in pts], float)
        if under is not None:
            # Its foot goes along the body, inside of it.
            foot = np.linspace(pts[-1][0], pts[0][0], 9)[1:-1]
            q = np.vstack([q, np.stack([foot, self.edge(foot, under) + (-3 if under else 3)], 1)])
        line = self.on(q[:, 0], q[:, 1])
        m = area(line if spiny else curve(line, 8, True))
        r = self.on(*root) if root is not None else line.mean(0)
        a = np.arctan2(yy - r[1], xx - r[0])
        mid = np.arctan2(line[:, 1].mean() - r[1], line[:, 0].mean() - r[0])
        a = (a - mid + math.pi) % (2 * math.pi) - math.pi
        wide = np.ptp(a[m]) if m.any() else 1.0
        ray = np.abs(((a / max(wide, .1) * rays) % 1) - .5) * 2
        e = edt(m)
        far = np.hypot(xx - r[0], yy - r[1])
        far = far / max(far[m].max() if m.any() else 1, 1)
        c = mix(col, mix(col, '#000000', .35), ease(.62, .95, ray) * dark * 2.2)
        if tip:
            c = mix(c, tip, ease(tips, 1.0, e) * ease(.5, .8, far))
        if marks is not None:
            c = marks(c, m, far, a, e)
        self.f.put(m, c, ease(.9, .2, ray) * high * .4 + far * high, base, .6, .8, shade=shade)
        return m

    def tail(self, spread, long, fork, col, rays=16, round_=0.0, **more):
        """The tail's fin: how far it spreads and reaches in pixels, how deep it is forked."""
        w0, w1 = self.edge(1, False), self.edge(1, True)
        k = 1 / self.long
        pts = [(.985, w0), (1 + long * .45 * k, -spread * .62), (1 + long * k, -spread), (1 + (long * (1.02 + round_ * .10)) * k, -spread * .72),
               (1 + (long - fork) * k, 0), (1 + (long * (1.02 + round_ * .10)) * k, spread * .72), (1 + long * k, spread), (1 + long * .45 * k, spread * .62), (.985, w1)]
        return self.fin(pts, col, (.94, 0), rays, **more)

    def body(self, skin, scale=5.0, seen=.10, line=.0, line_col=None, head=.23, high=None):
        """Lays the body: `skin(s, v)` its colours; `scale` how large its scales are, `seen` how plain they are."""
        f, m, s, v = self.f, self.mask, self.s, self.v
        h = np.sqrt(np.clip(1 - v ** 2, 0, 1)) * (high or self.high) * np.clip(ease(-.02, .22, s) * .55 + .45, 0, 1)
        c = skin(s, v)
        if scale:
            # Rows of scales by turns, each a little arc open to the head.
            row = np.floor(self.d / (scale * .62) + 40)
            a = (self.px / scale + (row % 2) * .5)
            q = (a % 1) - .5
            b = ((self.d / (scale * .62)) + 40) % 1 - .5
            arc = np.hypot(q * .9, b * .95)
            rim = (arc > .40) & (q > -.05)
            on = m & (s > head + .015 * np.cos(v * 1.6)) & (np.abs(v) < .93)
            h = h + np.where(on, (.42 - arc) * 1.2, 0)
            c = np.where((on & rim)[..., None], c * (1 - seen * 1.9), np.where((on & (arc < .24))[..., None], c + (255 - c) * seen * .7, c))
        f.put(m, c, h, 4, .62, .8, shade=.30, reach=4)
        if line:
            y = -.10 - .22 * ease(.55, .15, s)
            w = m & (np.abs(self.d - y * self.long * self.up(.45)) < .7) & (s > head) & ((self.px % 4) < 2.6)
            f.tint(w, line_col or '#1d2a30', line)
        return h

    def face(self, eye=(.10, -.30, 4.0), iris='#e8b545', gill=.225, mouth=(.075, .22), lip='#5b3b34', cheek=None, bend=.30, pupil=.52):
        """The gill's lid, the mouth and the eye."""
        f, m, s, v = self.f, self.mask, self.s, self.v
        g = gill - bend * .16 * v ** 2
        k = self.long
        f.light(m & (np.abs(s - g) * k < .9) & (np.abs(v) < .86), -.26)
        f.light(m & (np.abs(s - g + 2.0 / k) * k < .9) & (np.abs(v) < .84), .10)
        g2 = gill * .70 - bend * .10 * v ** 2
        f.light(m & (np.abs(s - g2) * k < .8) & (v > -.15) & (v < .85), -.12)
        if cheek:
            f.tint(m & (s < gill) & (s > gill * .55) & (v > -.05) & (v < .8), cheek, .35)
        # The mouth: a dark line from the snout back.
        a = [self.on(t * mouth[0], (mouth[1] * t ** 1.3) * self.long * float(self.low(.09))) for t in np.linspace(0, 1, 6)]
        w = away(np.array(a)) < .95
        f.tint(w & m, lip, .9)
        f.light(w & m, -.12)
        s0, v0, r = eye
        x, y = self.on(s0, v0 * float(self.up(s0)) * self.long)
        ring = disc(x, y, r + .9)
        f.light(ring & m, -.22)
        e = disc(x, y, r)
        f.put(e, iris, dome(e, r, 2.0), self.high + 3, .5)
        f.tint(disc(x, y, r * pupil), '#120e14')
        f.t[disc(x, y, r * pupil)] = -.2
        f.tint(disc(x - r * .34, y - r * .42, max(.8, r * .26)), '#ffffff')
        f.t[disc(x - r * .34, y - r * .42, max(.8, r * .26))] = .5

    def whisker(self, s, d, to, bend, wide=1.0, col='#4a463c'):
        """A feeler from the spot (s, d) to one by the same measure."""
        a, b = self.on(s, d), self.on(*to)
        m = (a + b) / 2 + np.array(bend) * (self.side, 1)
        q = Spine([a, m, b])
        on, h = q.tube(lambda t: wide * (1.15 - .75 * t))
        self.f.put(on, col, h * 1.6, self.high + 1, .7, shade=.12)

    def shine(self, v=-.42, wide=.10, by=.20, s0=.24, s1=.94):
        """The sky's light along the back."""
        self.f.light(self.mask & (np.abs(self.v - v - .05 * np.sin(self.s * 9)) < wide) & (self.s > s0) & (self.s < s1) & (((self.px + self.d * .4) % 9) < 6.4), by)

    def spots(self, col, cells, r, where, seed, ring=None, by=.9, tall=1.0, shift=.32):
        """Spots strewn over the body, `cells` pixels apart, only where `where(s, v)` holds."""
        rng = np.random.default_rng(seed)
        f, m = self.f, self.mask
        for i in range(int(self.long / cells) + 2):
            for j in range(-8, 9):
                x = (i + .5 * (j % 2) + rng.uniform(-shift, shift)) * cells
                y = (j + rng.uniform(-shift, shift)) * cells * .82
                s0 = x / self.long
                w = self.up(np.clip(s0, 0, 1)) if y < 0 else self.low(np.clip(s0, 0, 1))
                v0 = y / max(float(w) * self.long, .1)
                if not 0 < s0 < 1 or abs(v0) > .93 or not where(s0, v0):
                    continue
                k = r * rng.uniform(.75, 1.2)
                q = np.hypot((self.px - x) / k, (self.d - y) / (k * tall))
                if ring:
                    f.tint(m & (q < 1.75), ring, .55)
                f.tint(m & (q < 1), col, by)


FLAT = ((0, .008), (.04, .030), (.12, .070), (.25, .115), (.42, .140), (.6, .118), (.8, .062), (.93, .038), (1, .040))


def skin(*rows):
    """Colours across a fish: [v, colour], ... from its back to its belly."""
    at, cols = [r[0] for r in rows], np.array([rgb(r[1]) for r in rows])
    return lambda s, v: np.stack([np.interp(v, at, cols[:, i]) for i in range(3)], -1)


def roach():
    x = Fish(140, FLAT, ((0, .010), (.04, .034), (.12, .080), (.28, .130), (.45, .152), (.62, .120), (.8, .060), (.93, .037), (1, .040)), flip=True)
    red = '#e2563a'
    x.tail(30, 34, 16, red, tip='#8c2f2c')
    x.fin([(.42, 2), (.46, -24), (.51, -27), (.60, -11), (.62, 2)], '#c8573f', (.50, 0), 9, under=False, tip='#7d3a3c')
    x.fin([(.66, -2), (.70, 17), (.75, 18), (.84, 6), (.86, -2)], red, (.72, 0), 9, under=True)
    x.fin([(.44, -2), (.47, 17), (.52, 20), (.55, 8), (.53, -2)], red, (.46, 0), 7, under=True)
    x.body(skin((-1, '#3c5a72'), (-.62, '#5f8aa0'), (-.25, '#a9c6d2'), (.2, '#dfeaee'), (1, '#ffffff')), 7.0, .13, .5, '#5a7686')
    x.shine()
    x.fin([(.245, 5), (.27, 12), (.36, 19), (.385, 15), (.34, 7)], '#ee8a5e', (.24, 7), 7, base=16, shade=.25)
    x.face((.105, -.22, 5.4), '#e8472e', mouth=(.05, .10))
    return x.f


def perch():
    x = Fish(142, ((0, .010), (.05, .046), (.13, .094), (.26, .150), (.42, .162), (.6, .122), (.8, .060), (.93, .038), (1, .042)),
             ((0, .010), (.05, .038), (.13, .078), (.28, .122), (.45, .136), (.62, .108), (.8, .056), (.93, .036), (1, .040)))
    red = '#e8502c'
    x.tail(27, 32, 11, red, tip='#f09a4a')
    spines = [(.24, 3)]
    for i in range(12):
        a = .27 + .27 * i / 11
        t = i / 11
        h = -26 * math.sin(math.pi * (.22 + .72 * t))
        spines += [(a, h), (a + .012, h * .74)]
    spines += [(.565, 3)]
    def mark(c, m, far, a, e):
        q = self_spot(x, .535, -x.long * float(x.up(.53)) - 6)
        return np.where((q < 5)[..., None], rgb('#1b1d1c'), c)
    x.fin(spines, '#7d8a4a', (.42, 0), 22, True, False, dark=.26, marks=mark)
    x.fin([(.60, 2), (.62, -17), (.68, -19), (.76, -8), (.78, 2)], '#98a052', (.66, 0), 9, under=False)
    x.fin([(.64, -2), (.67, 17), (.73, 17), (.78, 6), (.79, -2)], red, (.69, 0), 8, under=True)
    x.fin([(.31, -2), (.34, 17), (.40, 21), (.43, 9), (.40, -2)], red, (.33, 0), 7, under=True)
    base = skin((-1, '#3a4f23'), (-.6, '#5f7f2e'), (-.1, '#9db347'), (.35, '#dfd98a'), (.7, '#fbf3d2'), (1, '#fffaf0'))
    def bars(s, v):
        c = base(s, v)
        for i, (a, w, low) in enumerate(((.27, .024, .30), (.37, .026, .62), (.47, .025, .50), (.57, .025, .64), (.67, .023, .55), (.77, .021, .7), (.88, .020, .8))):
            k = ease(1.0, .55, np.abs(s - a - .018 * np.sin(v * 3 + i)) / (w * (1.15 - .45 * ease(-.2, low, v)))) * ease(low + .22, low - .06, v)
            c = mix(c, '#22301c', k * .88)
        return c
    x.body(bars, 5.0, .09)
    x.shine(-.50, .09, .16)
    x.fin([(.255, 6), (.28, 11), (.355, 17), (.375, 11), (.335, 5)], '#e8a04e', (.25, 7), 7, base=16, shade=.25)
    x.face((.115, -.34, 5.0), '#f0b93c', mouth=(.085, .30), cheek='#c9cf6a')
    return x.f


def self_spot(x, s, d):
    p = x.on(s, d)
    return np.hypot(xx - p[0], yy - p[1])


def pike():
    x = Fish(172, ((0, .018), (.05, .025), (.12, .036), (.2, .056), (.32, .070), (.55, .074), (.74, .066), (.86, .040), (.95, .028), (1, .032)),
             ((0, .016), (.05, .026), (.12, .039), (.22, .060), (.35, .078), (.55, .080), (.74, .064), (.86, .038), (.95, .027), (1, .031)), 40, 54, True, (92, 106), 12)
    fin = '#b8703c'
    def bars(c, m, far, a, e):
        return mix(c, '#4a2f24', (np.abs(((far * 4.2 + noise(4, 6) * .5) % 1) - .5) < .17) * .7)
    x.tail(26, 33, 14, fin, marks=bars)
    x.fin([(.70, 2), (.735, -21), (.79, -25), (.87, -12), (.885, 2)], fin, (.77, 0), 10, under=False, marks=bars)
    x.fin([(.72, -2), (.755, 18), (.80, 21), (.87, 9), (.88, -2)], fin, (.78, 0), 10, under=True, marks=bars)
    x.fin([(.46, -2), (.485, 14), (.525, 17), (.545, 7), (.53, -2)], fin, (.48, 0), 7, under=True)
    x.body(skin((-1, '#2f4420'), (-.55, '#4c6a2a'), (0, '#7c943c'), (.45, '#c3bd6c'), (.8, '#f2ecc8'), (1, '#fffbe8')), 3.4, .05, head=.25)
    x.spots('#e9e58e', 7.4, 2.3, lambda s, v: s > .24 and v < .52, 12, by=.85, tall=.72)
    f, m, s, v = x.f, x.mask, x.s, x.v
    for a, b, q in ((.06, .20, -.15), (.16, .24, .1)):
        f.light(m & (s > a) & (s < b) & (np.abs(v - q - (s - a) * 1.2) < .10), -.12)
    x.shine(-.5, .10, .14, .27)
    x.fin([(.265, 5), (.285, 9), (.345, 14), (.36, 9), (.33, 4)], '#c98a4c', (.26, 6), 7, base=13, shade=.25)
    x.face((.128, -.52, 3.9), '#f2c94a', .245, (.115, .34), '#2c2a1c', bend=.20)
    # Teeth in the open bill.
    for i in range(7):
        p = x.on(.012 + .013 * i, .30 * (i / 7) ** 1.3 * x.long * float(x.low(.09)))
        f.tint(disc(p[0], p[1] + .6, .8), '#fffdf0')
    return f


def tench():
    x = Fish(136, ((0, .014), (.05, .046), (.13, .090), (.28, .138), (.45, .150), (.64, .124), (.82, .080), (.94, .064), (1, .066)),
             ((0, .014), (.05, .042), (.13, .086), (.28, .134), (.45, .152), (.64, .124), (.82, .078), (.94, .062), (1, .064)), 32, 50)
    fin = '#54502c'
    x.tail(25, 29, 3, fin, round_=1.0)
    x.fin([(.40, 3), (.42, -20), (.48, -28), (.56, -24), (.61, -9), (.62, 3)], fin, (.50, 0), 9, under=False)
    x.fin([(.64, -3), (.67, 15), (.73, 21), (.80, 13), (.82, -3)], fin, (.71, 0), 8, under=True)
    x.fin([(.42, -3), (.44, 14), (.50, 22), (.56, 15), (.55, -3)], fin, (.46, 0), 7, under=True)
    x.body(skin((-1, '#3a3a1a'), (-.55, '#5f5c24'), (0, '#9a8a34'), (.5, '#d0ab4a'), (1, '#f0cf78')), 3.2, .10, .35, '#4a4420')
    x.shine(-.45, .13, .16)
    x.fin([(.25, 6), (.27, 13), (.34, 23), (.385, 17), (.35, 6)], '#6a6432', (.25, 8), 7, base=16, shade=.25)
    x.face((.115, -.30, 3.9), '#e8552c', mouth=(.05, .22), lip='#6b4a34')
    x.whisker(.045, 4, (.035, 11), (3, 1), .9, '#8a7a3c')
    return x.f


def burbot():
    x = Fish(162, ((0, .014), (.05, .036), (.12, .056), (.24, .074), (.4, .072), (.62, .056), (.82, .036), (.95, .022), (1, .022)),
             ((0, .016), (.05, .040), (.12, .066), (.24, .092), (.4, .090), (.62, .058), (.82, .036), (.95, .022), (1, .022)), 58, 50, True, (92, 108), 13)
    fin = '#6d5534'
    def marble(c, m, far, a, e):
        return mix(c, '#2f2418', (noise(4, 8) > .56) * .6)
    x.tail(14, 21, -2, fin, 12, 1.0, marks=marble)
    x.fin([(.34, 2), (.36, -10), (.42, -11), (.45, 2)], fin, (.40, 0), 7, under=False, marks=marble)
    x.fin([(.46, 2), (.49, -11), (.65, -12), (.85, -11), (.97, -8), (.985, 1)], fin, (.72, 60), 24, under=False, marks=marble)
    x.fin([(.50, -2), (.53, 10), (.68, 11), (.86, 10), (.97, 7), (.985, -1)], fin, (.72, -60), 24, under=True, marks=marble)
    x.fin([(.20, -2), (.22, 12), (.27, 19), (.28, 9), (.26, -2)], '#a08a5c', (.21, 0), 5, under=True)
    base = skin((-1, '#3f3220'), (-.4, '#6b5532'), (.15, '#a08654'), (.6, '#dcc894'), (1, '#f7eccb'))
    def cloud(s, v):
        n = noise(7, 21) * .6 + noise(3, 22) * .4
        c = base(s, v)
        c = mix(c, '#2c2217', ease(.50, .58, n) * ease(.75, .2, v) * .82)
        return mix(c, '#c9b074', ease(.40, .33, n) * ease(.6, .0, v) * .5)
    x.body(cloud, 0, head=.2)
    x.shine(-.42, .13, .13, .2)
    x.fin([(.215, 3), (.235, 10), (.31, 17), (.34, 11), (.30, 2)], '#7d6740', (.215, 5), 7, base=14, shade=.25)
    x.face((.095, -.45, 3.4), '#d9a94a', .20, (.085, .30), '#3a2a20', bend=.22)
    x.whisker(.035, 5.5, (.045, 17), (3, 0), 1.0, '#c9b27c')
    x.whisker(.022, -2.5, (.0, -8), (-1, -1), .9, '#6d5534')
    return x.f


def catfish():
    x = Fish(168, ((0, .024), (.04, .052), (.12, .080), (.22, .096), (.36, .088), (.58, .062), (.8, .036), (.95, .020), (1, .020)),
             ((0, .026), (.04, .062), (.12, .098), (.24, .120), (.38, .108), (.55, .060), (.8, .034), (.95, .020), (1, .020)), 62, 50, False, (94, 108), 17)
    fin = '#4a4a44'
    x.tail(15, 21, 0, fin, 11, 1.0)
    x.fin([(.27, 3), (.285, -13), (.315, -16), (.34, -6), (.34, 3)], fin, (.29, 0), 5, under=False)
    x.fin([(.44, -2), (.48, 13), (.62, 15), (.82, 13), (.97, 9), (.99, -1)], '#5a564c', (.70, -80), 34, under=True, tip='#2f2e30')
    x.fin([(.36, -2), (.38, 11), (.42, 15), (.44, 6), (.42, -2)], fin, (.38, 0), 5, under=True)
    base = skin((-1, '#23282a'), (-.45, '#3f4a48'), (.1, '#6d7468'), (.5, '#b5ae96'), (.8, '#ebe2cd'), (1, '#fff8ea'))
    def cloud(s, v):
        n = noise(8, 41) * .6 + noise(3, 42) * .4
        c = base(s, v)
        c = mix(c, '#1b2022', ease(.50, .60, n) * ease(.65, .1, v) * .7)
        return mix(c, '#98a08a', ease(.38, .30, n) * ease(.5, -.1, v) * .45)
    x.body(cloud, 0, head=.24)
    x.shine(-.42, .14, .16, .06)
    x.fin([(.235, 7), (.25, 15), (.325, 25), (.365, 18), (.325, 6)], '#57584e', (.235, 9), 7, base=17, shade=.28)
    x.face((.085, -.36, 2.9), '#d8b14a', .235, (.10, .34), '#2a2426', bend=.16)
    x.f.light(x.mask & (x.s < .10) & (np.abs(x.v - .30 - x.s * 1.6) < .06), .14)
    x.whisker(.030, -3, (.10, -37), (-13, -3), 1.7, '#4a504b')
    x.whisker(.035, 1, (-.09, 36), (-15, 4), 1.7, '#5d6158')
    for a, b in ((.05, (.02, 21)), (.075, (.075, 23))):
        x.whisker(a, 9, b, (2, 1), 1.1, '#a89f86')
    return x.f


def spindle(up=1.0, low=1.0, hump=0.0):
    """A salmon's build; `hump`: the back of a male in the autumn."""
    u = [(0, .012), (.05, .036), (.12, .062), (.25, .092), (.42, .104), (.6, .090), (.8, .050), (.92, .031), (1, .035)]
    l = [(0, .012), (.05, .036), (.12, .064), (.25, .098), (.42, .112), (.6, .094), (.8, .050), (.92, .031), (1, .035)]
    bump = lambda s: hump * math.exp(-((s - .31) / .11) ** 2)
    return [(s, w * up + bump(s)) for s, w in u], [(s, w * low) for s, w in l]


def salmon_fins(x, col, tip=None, spots=None, tail=('', 30, 34, 13), belly=None):
    x.tail(tail[1], tail[2], tail[3], tail[0] or col, tip=tip, marks=spots)
    x.fin([(.42, 3), (.445, -19), (.50, -22), (.565, -8), (.575, 3)], col, (.50, 0), 10, under=False, tip=tip, marks=spots)
    x.fin([(.80, 2), (.822, -7), (.85, -8), (.845, -2), (.835, 2)], col, (.82, 0), 3, under=False)
    x.fin([(.69, -2), (.715, 16), (.76, 18), (.81, 7), (.82, -2)], belly or col, (.74, 0), 9, under=True)
    x.fin([(.49, -2), (.515, 14), (.56, 16), (.575, 7), (.56, -2)], belly or col, (.51, 0), 7, under=True)


def kype(x, col, tooth='#fff8e6', big=1.0):
    """The hooked jaws of a male in his wedding dress."""
    k = x.long * big
    top = [x.on(.07, -.030 * k), x.on(.01, -.030 * k), x.on(-.035, -.012 * k), x.on(-.052, .020 * k), x.on(-.040, .034 * k), x.on(-.026, .016 * k), x.on(.0, .002 * k), x.on(.07, .006 * k)]
    low = [x.on(.09, .034 * k), x.on(.03, .044 * k), x.on(-.012, .040 * k), x.on(-.034, .022 * k), x.on(-.030, .006 * k), x.on(-.014, .022 * k), x.on(.03, .024 * k), x.on(.09, .016 * k)]
    gap = area(np.array([x.on(.055, .004 * k), x.on(-.030, .010 * k), x.on(-.032, .024 * k), x.on(.055, .030 * k)]))
    x.f.put(gap, '#3a1218', 0, 9, 0, t=-.12)
    for pts, c in ((low, mix(col, '#000000', .18)), (top, rgb(col))):
        m = area(curve(np.array(pts), 8, True))
        x.f.put(m, c, dome(m, 5, 6), 10, .6, shade=.25)
    # A few teeth, a pixel wide each.
    for s, d, up in ((-.020, .006, 1), (.008, .007, 1), (.034, .009, 1), (-.006, .026, -1), (.022, .027, -1)):
        q = x.on(np.array([s, s - .003]), np.array([d * k, d * k + 2.4 * up]))
        for px, py in lies(q):
            m = np.zeros(SIZE, bool)
            m[int(py), int(px)] = True
            x.f.put(m, tooth, 0, 14, 0, t=.05)


def salmon():
    up, low = spindle()
    x = Fish(162, up, low, 42, 54, True, (92, 106), 14)
    salmon_fins(x, '#6f7f92', '#3d4a5e', None, belly='#c3b9bd')
    x.body(skin((-1, '#33506a'), (-.6, '#54788e'), (-.25, '#a3bfca'), (.1, '#dfe4ea'), (.4, '#f3d9dc'), (.75, '#fff6f4'), (1, '#ffffff')), 4.0, .10, .4, '#7892a0')
    x.spots('#20303c', 9.0, 1.5, lambda s, v: v < -.18 and s > .05, 5, by=.9)
    x.shine(-.34, .12, .20)
    x.fin([(.235, 5), (.255, 11), (.325, 18), (.35, 12), (.315, 4)], '#8d9aa8', (.235, 7), 7, base=15, shade=.25)
    x.face((.088, -.28, 3.9), '#e4d38a', .215, (.09, .34), '#4a3f4a')
    return x.f


def cod():
    x = Fish(150, ((0, .014), (.05, .046), (.12, .078), (.24, .112), (.4, .118), (.6, .086), (.8, .044), (.94, .026), (1, .030)),
             ((0, .016), (.05, .052), (.12, .090), (.25, .134), (.4, .134), (.6, .086), (.8, .042), (.94, .026), (1, .030)), 40, 50, False, (92, 106), 16)
    fin = '#7d7340'
    def fleck(c, m, far, a, e):
        return mix(c, '#4a421f', (noise(3, 18) > .58) * .5)
    x.tail(22, 26, 3, fin, 13, marks=fleck)
    for a, b, h in ((.27, .42, 21), (.45, .65, 18), (.69, .87, 14)):
        x.fin([(a, 3), (a + (b - a) * .22, -h), (a + (b - a) * .5, -h * .82), (b, -h * .2), (b, 3)], fin, ((a + b) / 2, 4), 11, under=False, marks=fleck)
    for a, b, h in ((.50, .67, 16), (.71, .87, 13)):
        x.fin([(a, -3), (a + (b - a) * .25, h), (a + (b - a) * .55, h * .8), (b, h * .25), (b, -3)], '#a3965a', ((a + b) / 2, -4), 10, under=True)
    x.fin([(.20, -3), (.215, 12), (.255, 17), (.265, 7), (.25, -3)], '#b5a868', (.21, 0), 5, under=True)
    base = skin((-1, '#54501f'), (-.5, '#7d7634'), (0, '#a99f58'), (.45, '#d8cf9c'), (.75, '#f6f0da'), (1, '#ffffff'))
    x.body(base, 3.0, .05, head=.24)
    x.spots('#5b4a1c', 6.4, 1.8, lambda s, v: v < .30 and s > .04, 8, by=.62)
    f, m = x.f, x.mask
    y = x.on(np.linspace(.2, 1, 30), -.012 * x.long - .052 * x.long * ease(.60, .25, np.linspace(.2, 1, 30)))
    f.tint(m & (away(y) < 1.0), '#f8f3dc', .95)
    x.shine(-.60, .09, .13)
    x.fin([(.245, 4), (.265, 10), (.335, 16), (.36, 10), (.325, 3)], '#968a4c', (.245, 6), 7, base=17, shade=.25)
    x.face((.100, -.32, 4.9), '#cfd3b2', .235, (.095, .40), '#5a4632', pupil=.6)
    x.whisker(.035, 7, (.045, 18), (3, 0), 1.0, '#d9cf9c')
    return f


def parrotfish():
    x = Fish(140, ((0, .022), (.04, .060), (.12, .110), (.26, .152), (.44, .156), (.64, .122), (.82, .068), (.94, .052), (1, .058)),
             ((0, .020), (.04, .052), (.12, .098), (.26, .140), (.44, .150), (.64, .118), (.82, .066), (.94, .050), (1, .056)), 32, 50, True, (92, 104))
    def band(c, m, far, a, e):
        c = np.where((e < 3.0)[..., None], rgb('#2fa8e8'), c)
        return np.where(((e >= 3.0) & (e < 5.4))[..., None], rgb('#ff86b4'), c)
    x.tail(27, 28, 9, '#35c8b4', marks=band)
    x.fin([(.24, 3), (.27, -13), (.45, -15), (.70, -14), (.80, -9), (.81, 3)], '#f59ab8', (.52, 60), 24, under=False, marks=band)
    x.fin([(.56, -3), (.59, 12), (.70, 13), (.80, 8), (.81, -3)], '#f59ab8', (.69, -40), 14, under=True, marks=band)
    x.fin([(.31, -3), (.33, 12), (.39, 17), (.41, 7), (.39, -3)], '#46c9d6', (.33, 0), 6, under=True)
    x.body(skin((-1, '#127a86'), (-.5, '#1fa9a4'), (0, '#3fd2ba'), (.5, '#86ecc4'), (1, '#d2ffdc')), 9.0, .16)
    f, m, s, v = x.f, x.mask, x.s, x.v
    f.tint(m & (s > .26) & (np.abs(((x.px / 9.0 + (np.floor(x.d / 5.58 + 40) % 2) * .5) % 1) - .92) < .09), '#ff8fb8', .72)
    f.tint(m & (s < .22), '#36c7c2', .5)
    for a, b, q, r in ((.02, .22, -.62, .10), (.02, .21, .28, .09), (.05, .22, .62, .08)):
        f.tint(m & (s > a) & (s < b) & (np.abs(v - q - .12 * np.sin(s * 28)) < r), '#ff79aa', .92)
    x.shine(-.45, .10, .22)
    x.fin([(.255, 3), (.28, 7), (.38, 12), (.395, 3), (.33, -3)], '#ffd25a', (.255, 4), 8, base=16, shade=.25)
    x.face((.125, -.34, 4.4), '#ffb03c', .232, (.05, .10), '#1f5f74')
    beak = m & (s < .040) | area([x.on(.05, -5), x.on(-.012, -3), x.on(-.012, 4), x.on(.05, 6)])
    f.put(beak, '#e8f7ee', dome(beak, 4, 4), 13, .6, shade=.2)
    f.light(beak & (np.abs(x.d) < .8), -.34)
    return f


def spawning_sockeye():
    up, low = spindle(1.04, .98, .062)
    x = Fish(156, up, low, 38, 52, False, (96, 106), 16)
    salmon_fins(x, '#a8242c', '#4a3a2c', None, ('#5f7038', 30, 33, 11), belly='#c23a34')
    x.body(skin((-1, '#8c1420'), (-.5, '#c21f27'), (0, '#ec3a2e'), (.5, '#f4583c'), (1, '#e8806a')), 4.4, .10, .35, '#7a1420')
    f, m, s, v = x.f, x.mask, x.s, x.v
    head = m & (s < .222 - .035 * v ** 2)
    f.tint(head, mix('#3f5a2c', '#8ca04c', ease(-.9, .7, v)))
    f.tint(head & (v > .42), '#dfe0b0', .75)
    f.tint(m & (s > .92), '#6f5a30', .55)
    x.shine(-.42, .12, .22)
    x.fin([(.235, 5), (.255, 12), (.33, 20), (.355, 13), (.32, 4)], '#b23230', (.235, 7), 7, base=17, shade=.25)
    kype(x, '#5f7a38')
    x.face((.092, -.34, 3.9), '#f0cf52', .222, (.10, .36), '#22301c')
    return f


def roe_sockeye():
    up, low = spindle(1.0, 1.16)
    x = Fish(156, up, low, 40, 52, True, (92, 106), 16)
    salmon_fins(x, '#a53a36', '#5a3a30', None, ('#6b6a3c', 29, 32, 12), belly='#cf6a58')
    x.body(skin((-1, '#7a2026'), (-.5, '#ad3230'), (0, '#d95a48'), (.5, '#ee8c74'), (1, '#f7c4ae')), 4.4, .10, .35, '#7a2a28')
    f, m, s, v = x.f, x.mask, x.s, x.v
    head = m & (s < .215 - .035 * v ** 2)
    f.tint(head, mix('#4a6034', '#93a45c', ease(-.9, .7, v)))
    f.tint(head & (v > .40), '#e8e6bf', .8)
    x.shine(-.42, .12, .20)
    x.fin([(.235, 5), (.255, 12), (.33, 19), (.35, 12), (.315, 4)], '#b8504a', (.235, 7), 7, base=17, shade=.25)
    x.face((.088, -.30, 3.9), '#f0cf52', .215, (.085, .34), '#2c3a22')
    return f


def spawning_atlantic():
    up, low = spindle(1.04, 1.0, .018)
    x = Fish(162, up, low, 42, 54, False, (96, 106), 15)
    salmon_fins(x, '#6d4a2c', '#33241a', None, ('#7a5530', 31, 34, 9), belly='#b5763e')
    x.body(skin((-1, '#3f2a17'), (-.5, '#6e4a22'), (0, '#a8743a'), (.45, '#d59a54'), (.8, '#efc98a'), (1, '#f9e3b8')), 4.0, .10, .35, '#4a3018')
    x.spots('#d9392a', 11.5, 2.2, lambda s, v: s > .22 and v < .55, 3, ring='#f2c98c', by=.95)
    x.spots('#241a14', 10.5, 1.8, lambda s, v: v < .10, 6, by=.9)
    x.shine(-.40, .11, .18)
    x.fin([(.235, 5), (.255, 11), (.325, 18), (.35, 12), (.315, 4)], '#8a5c34', (.235, 7), 7, base=16, shade=.25)
    kype(x, '#7d5a2e')
    x.face((.090, -.30, 3.9), '#e8c15a', .215, (.10, .34), '#2f2016')
    return x.f


def roe_atlantic():
    up, low = spindle(1.0, 1.18)
    x = Fish(160, up, low, 42, 54, True, (92, 106), 16)
    salmon_fins(x, '#5c5648', '#33302c', None, ('', 30, 33, 12), belly='#a3977c')
    x.body(skin((-1, '#37342b'), (-.5, '#5f5a45'), (0, '#98907a'), (.4, '#cbbfa6'), (.75, '#efe2cc'), (1, '#fff6e8')), 4.0, .10, .35, '#4a4536')
    x.spots('#211e1c', 10.0, 1.9, lambda s, v: v < .22, 7, by=.9)
    x.spots('#b5513a', 15.0, 1.6, lambda s, v: s > .25 and -.3 < v < .5, 9, by=.6)
    x.shine(-.38, .12, .18)
    x.fin([(.235, 5), (.255, 11), (.325, 18), (.35, 12), (.315, 4)], '#7d7560', (.235, 7), 7, base=16, shade=.25)
    x.face((.088, -.30, 3.9), '#dcc77a', .215, (.09, .34), '#38302a')
    return x.f


def spawning_pink():
    up, low = spindle(1.05, 1.0, .118)
    x = Fish(150, up, low, 34, 50, False, (97, 108), 18)
    def dots(c, m, far, a, e):
        return mix(c, '#2b3230', (np.abs(((far * 5) % 1) - .5) < .2) * (np.abs(((a * 7) % 1) - .5) < .25) * .8)
    salmon_fins(x, '#5b6a5c', '#38443c', None, ('#64735c', 29, 32, 11), belly='#c98a86')
    x.body(skin((-1, '#36463f'), (-.55, '#5d7264'), (-.1, '#9a9a8a'), (.25, '#d99a98'), (.55, '#f2cfc6'), (.8, '#ffffff'), (1, '#ffffff')), 3.6, .08, .3, '#4a5a50')
    x.spots('#222c28', 10.5, 2.4, lambda s, v: v < -.05 and s > .12, 4, by=.86, tall=.74)
    f, m, s, v = x.f, x.mask, x.s, x.v
    f.tint(m & (s > .25) & (np.abs(((s * 11 + .3 * np.sin(v * 3)) % 1) - .5) < .16) & (v > -.1) & (v < .5), '#a8606c', .5)
    x.shine(-.46, .10, .18)
    x.fin([(.235, 6), (.255, 13), (.33, 20), (.355, 13), (.32, 5)], '#7f8a78', (.235, 8), 7, base=19, shade=.25)
    kype(x, '#5c6e5e')
    x.face((.092, -.34, 3.7), '#e6d27a', .222, (.10, .36), '#28302c')
    return f


def roe_pink():
    up, low = spindle(1.02, 1.16)
    x = Fish(150, up, low, 36, 52, True, (92, 106), 16)
    salmon_fins(x, '#5f7264', '#3a4a42', None, ('#64785f', 28, 31, 12), belly='#b9a9a4')
    x.body(skin((-1, '#3a5248'), (-.55, '#5f8070'), (-.1, '#9db4a4'), (.25, '#d3c3c0'), (.55, '#f5e6df'), (.8, '#ffffff'), (1, '#ffffff')), 3.6, .08, .3, '#5a7266')
    x.spots('#24332c', 10.0, 2.2, lambda s, v: v < -.15 and s > .10, 4, by=.86, tall=.74)
    x.shine(-.40, .11, .18)
    x.fin([(.235, 5), (.255, 11), (.325, 18), (.35, 12), (.315, 4)], '#84968a', (.235, 7), 7, base=17, shade=.25)
    x.face((.088, -.30, 3.7), '#e6d27a', .215, (.085, .34), '#34403a')
    return x.f


ALL = {'roach': roach, 'perch': perch, 'pike': pike, 'tench': tench, 'burbot': burbot, 'catfish': catfish, 'salmon': salmon, 'cod': cod,
       'parrotfish': parrotfish, 'spawning_sockeye': spawning_sockeye, 'roe_sockeye': roe_sockeye, 'spawning_atlantic': spawning_atlantic,
       'roe_atlantic': roe_atlantic, 'spawning_pink': spawning_pink, 'roe_pink': roe_pink}
