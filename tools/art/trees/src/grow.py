"""Oak, birch and spruce grown from nothing: a skeleton by each species' own habit, leaf sprays and needle boughs on
its real twigs, bark maps of their own. python3 grow.py <repo> [keys]"""
import json, os, sys, math, random, types
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import export_p3d as E, p3d_wood as WD, p3d_seasons as PS3, where
UP = np.array([0.0, 1.0, 0.0])
S, CX, CY = 30, 13, 14
def unit(v):
    v = np.asarray(v, float); return v / max(1e-9, float(np.linalg.norm(v)))
def az(a, el): return np.array([math.cos(a) * math.cos(el), math.sin(el), math.sin(a) * math.cos(el)])

class Limb:
    """A curved limb: points every px from p along d; `lift` turns it up (or down) a px, `wander` its crookedness."""
    def __init__(self, p, d, L, r0, r1, rng, lift=0.0, wander=0.0, taper=1.0, kind='limb', wave=9.0, lift2=None):
        self.kind = kind; self.r0 = r0
        n = max(3, int(round(L))); h = L / n
        pts = [np.asarray(p, float)]; d = unit(d)
        w = np.zeros(3); goal = np.zeros(3)
        for i in range(n):
            if i % max(2, int(wave)) == 0: goal = np.array([rng.gauss(0, 1), rng.gauss(0, 0.6), rng.gauss(0, 1)]) * wander
            w = w * 0.7 + goal * 0.3
            f = i / n
            l = lift if lift2 is None else lift + (lift2 - lift) * f
            d = unit(d + w + UP * l)
            pts.append(pts[-1] + d * h)
        self.P = np.array(pts); t = np.linspace(0, 1, n + 1)
        self.R = r1 + (r0 - r1) * (1 - t) ** taper
        self.L = L
    def at(self, t):
        x = t * (len(self.P) - 1); i = min(int(x), len(self.P) - 2)
        return self.P[i] + (self.P[i + 1] - self.P[i]) * (x - i)
    def dir(self, t):
        i = min(int(t * (len(self.P) - 1)), len(self.P) - 2)
        return unit(self.P[i + 1] - self.P[i])
    def r(self, t): return float(np.interp(t * (len(self.P) - 1), np.arange(len(self.P)), self.R))

def side(d, a):
    e1 = unit(np.cross(d, UP if abs(d[1]) < 0.95 else [1.0, 0, 0])); e2 = np.cross(e1, d)
    return math.cos(a) * e1 + math.sin(a) * e2      # a=0/pi level to the sides, pi/2 up

def flare(l, k, h):
    y = np.arange(len(l.P)) * l.L / (len(l.P) - 1)
    l.R = l.R * (1 + k * np.exp(-y / h))

def roots(n, r, L, rng, y0=1.6):
    out = []; a0 = rng.uniform(0, 6.28)
    for i in range(n):
        a = a0 + math.tau * (i + rng.uniform(-.25, .25)) / n
        p = az(a, 0) * r * 0.55 + UP * y0
        out.append(Limb(p, az(a, -0.10), L * rng.uniform(.5, .85), min(2.9, r * rng.uniform(.26, .36)), 0.6, rng, lift=-0.035, wander=.05, kind='root'))
    return out

class Tree:
    def __init__(s): s.limbs, s.twigs, s.tips = [], [], []   # tips: point, normal, curvature, deep

# ---------------------------------------------------------------- the oak
def oak(s, v):
    rng = random.Random(311 + 17 * v + int(s * 100)); t = Tree()
    big = s > 0.8; mid = s > 0.5
    H = OWN.get('H', 98 * s ** .85)
    r = OWN.get('r') or {0.42: 3.3, 0.68: 6.0, 1.0: 10.6}[s]
    fork = H * .30
    tr = Limb([0, -2, 0], [rng.uniform(-.05, .05), 1, rng.uniform(-.05, .05)], H * .54, r, r * .42, rng, wander=.012 if s < 1 else .02, taper=.7, kind='trunk')
    flare(tr, .36, 5 * s + 2); t.limbs.append(tr); t.limbs += roots(6 if big else 4, r * 1.15, r * 1.5 + 2, rng)
    n = 9 if big else (7 if mid else 5)
    a0 = rng.uniform(0, 6.28)
    bs = []
    for i in range(n):
        f = i / n
        a = a0 + i * 2.399 + rng.uniform(-.25, .25)
        t0 = .64 + .34 * f
        el = .52 + .42 * f + rng.uniform(-.08, .1)
        L = H * (.70 - .22 * f) * rng.uniform(.85, 1.1)
        b = Limb(tr.at(t0), az(a, el), L, tr.r(t0) * .5, max(.7, .08 * r), rng, lift=-.034, lift2=.03, wander=.085, taper=.8, wave=11)
        far = np.hypot(b.P[:, 0], b.P[:, 2]) > 45 * s ** .75        # no bough past the crown
        if far.any():
            k = max(6, int(far.argmax())); b.L *= k / (len(b.P) - 1); b.P = b.P[:k + 1]
            b.R = np.interp(np.linspace(0, 1, k + 1), np.linspace(0, 1, len(b.R)), b.R)
        bs.append((b, .36))
    top = Limb(tr.at(1), unit(tr.dir(1) + az(a0 + 1, 0) * .35), H * .42, tr.r(1), .8, rng, wander=.10, taper=.8)
    bs.append((top, .30))
    for b, t0 in bs:
        t.limbs.append(b)
        m = max(4, int(b.L / (4.9 if big else 4.2)))
        for j in range(m):
            q = t0 + (1 - t0) * (j + rng.uniform(.1, .7)) / m
            d = b.dir(q); sg = math.pi * (j % 2)
            up = rng.uniform(.0, .9) if j % 3 else rng.uniform(1.0, 1.7)
            sd = side(d, up if sg == 0 else math.pi - up)
            L2 = b.L * (.42 - .14 * q) * rng.uniform(.8, 1.25)
            tw = Limb(b.at(q), unit(d * .55 + sd), L2, max(.8, b.r(q) * .55), .55, rng, lift=.012, wander=.13, wave=6)
            (t.limbs if tw.r0 > 1.45 else t.twigs).append(tw)
            for tt, ang in ((1.0, None), (.55, rng.uniform(.3, 2.8)), (.7, rng.uniform(-2.6, -.4)), (.85, rng.uniform(.8, 2.3))):
                p = tw.at(tt)
                if ang is not None:
                    e = unit(tw.dir(tt) * .7 + side(tw.dir(tt), ang)); L3 = rng.uniform(5, 9) * (.6 + .4 * s)
                    x = Limb(p, e, L3, .7, .45, rng, wander=.1); t.twigs.append(x); p = x.at(1)
                t.tips.append((p, b.at(q) - UP * 5 * s, 1.0 if ang is None else .8, b))
        t.tips.append((b.at(1), b.at(.75) - UP * 4, 1.2, b))
    return t, dict(gap=7.1 if big else 6.6, max=118 if big else (72 if mid else 44), low=H * .41, cy=H * .62, out=60 * s ** .75, k=.055)

# ---------------------------------------------------------------- the birch
def birch(s, v):
    rng = random.Random(77 + 31 * v + int(s * 100)); t = Tree()
    big = s > .8; mid = s > .5
    H = OWN.get('H', 118 * s ** .82)
    r = OWN.get('r') or {0.42: 1.9, 0.68: 3.4, 1.0: 6.4}[s]
    a0 = rng.uniform(0, 6.28)
    tr = Limb([0, -2, 0], unit(UP + az(a0, 0) * .05), H, r, .5, rng, lift=.02, wander=.020, taper=.85, kind='trunk', wave=14)
    flare(tr, .28, 4 * s + 1); t.limbs.append(tr); t.limbs += roots(5 if big else 3, r * 1.1, r * 1.5 + 2, rng)
    n = int(21 * s + 6)
    for i in range(n):
        f = (i + rng.uniform(-.3, .3)) / n
        q = .30 + .62 * max(0, f)
        a = a0 + i * 2.399 + rng.uniform(-.3, .3)
        h = (q - .30) / .7
        prof = (1 - h) ** .75 * min(1, .72 + 1.6 * h)
        L = (H * .33 * prof + 7) * rng.uniform(.74, 1.0)
        b = Limb(tr.at(q), az(a, .72 - .15 * h + rng.uniform(-.1, .1)), L, max(.7, tr.r(q) * .30), .45, rng, lift=.012, lift2=-.10, wander=.05, wave=8)
        t.limbs.append(b)
        m = max(2, int(b.L / 7.5))
        for j in range(m):
            u = .35 + .65 * (j + rng.uniform(.2, .8)) / m
            d = b.dir(u)
            sd = side(d, rng.uniform(-.2, .7) if j % 2 else math.pi - rng.uniform(-.2, .7))
            x = Limb(b.at(u), unit(d * .8 + sd), b.L * .30 * rng.uniform(.7, 1.3) + 3, .7, .42, rng, lift=-.09, wander=.06)
            t.twigs.append(x)
            t.tips.append((x.at(.75), b.at(max(0, u - .25)) - UP * 7 * s, 1.0, b))
        # what hangs from its end
        e = b.at(1)
        w = Limb(e, unit(b.dir(1) * .7 - UP * .5), rng.uniform(8, 15) * (.5 + .5 * s), .6, .4, rng, lift=-.12, wander=.03)
        t.twigs.append(w)
        t.tips.append((e, b.at(.6) - UP * 6 * s, 1.2, b)); t.tips.append((w.at(.8), b.at(.5) - UP * 2, .7, b))
    for i in range(int(24 + 14 * s)):
        q = rng.uniform(.42, .9); a = rng.uniform(0, 6.28); p = tr.at(q) + az(a, .2) * rng.uniform(5, 15) * (1.2 - q) * 1.6
        t.tips.append((p, tr.at(q) - UP * 4, .8, tr))
    t.tips.append((tr.at(.985), tr.at(.9), 1.2, tr)); t.tips.append((tr.at(.93), tr.at(.8), 1.0, tr))
    return t, dict(gap=6.4 if big else 6.0, max=128 if big else (80 if mid else 48), low=H * .35, out=99, cy=H * .6, k=.06)

# ---------------------------------------------------------------- the other broadleaves
def measures(key, kind='tree'):
    """How big a species stands by size, px: {size: (its top, its crown's half width, its foot's radius)}, the young
    tree's as size YOUNG: ref/sizes.json, measured on the trees drawn before these, as the server's data (the trunks'
    cells of log, the stumps' cuts) keeps to them."""
    got = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'ref', 'sizes.json')))
    return {YOUNG if k == 'young' else float(k): m for k, m in got[key if kind == 'tree' else 'bush ' + key].items()}
YOUNG = E.YOUNG
MEASURES = {}
OWN = {}            # the oak's, the birch's and the spruce's height and foot, half width where not their own rule's (the young tree)
# base: where its crown begins (a part of its height); shape: its outline (outline()); boughs: how many at size 1; el: their
# rise out of the trunk, the lowest's and the top's; lift: how they turn as they go (up +), at their foot and end; wander:
# crooked; fork: where on the trunk the boughs start and end; lead: the trunk's length; dense: sprays' gap, px; droop: its twigs';
# fill: sprays inside the crown; tip: how far its twigs stand out
HABIT = {
    'linden': dict(base=0.44, shape='egg', boughs=15, el=(.45, 1.0), lift=(-.012, .02), wander=.05, fork=(.30, .86), lead=.80, gap=7.6, max=124, droop=-.03, fill=26, wide=.92),
    'poplar': dict(base=0.21, shape='column', boughs=22, el=(1.02, 1.25), lift=(.012, .02), wander=.03, fork=(.16, .86), lead=.93, gap=7.4, max=112, droop=.03, fill=14, wide=.74),
    'maple': dict(base=0.44, shape='dome', boughs=12, el=(.45, 1.0), lift=(-.012, .03), wander=.06, fork=(.36, .85), lead=.72, gap=8.2, max=118, droop=.0, fill=22, wide=.95),
    'red_maple': dict(base=0.42, shape='egg', boughs=11, el=(.55, 1.1), lift=(.0, .02), wander=.06, fork=(.36, .85), lead=.74, gap=8.2, max=110, droop=.0, fill=20, wide=.90),
    'apple': dict(base=.48, shape='dome', boughs=12, el=(.55, 1.05), lift=(-.02, .008), wander=.12, fork=(.45, .98), lead=.54, gap=7.4, max=112, droop=-.03, fill=34, wide=.95),
    'cherry': dict(base=0.46, shape='vase', boughs=9, el=(.75, 1.05), lift=(-.016, .0), wander=.06, fork=(.42, .92), lead=.58, gap=7.6, max=96, droop=-.02, fill=16, wide=.94),
    'bird_cherry': dict(base=0.51, shape='ball', boughs=12, el=(.70, 1.1), lift=(-.01, -.05), wander=.06, fork=(.24, .90), lead=.70, gap=7.4, max=104, droop=-.06, fill=18, wide=.94),
    'rowan': dict(base=0.45, shape='ball', boughs=9, el=(.75, 1.1), lift=(.0, -.03), wander=.06, fork=(.42, .92), lead=.72, gap=7.6, max=78, droop=-.03, fill=10, wide=.94),
    'pear': dict(base=0.37, shape='cone', boughs=14, el=(.75, 1.1), lift=(.004, .02), wander=.07, fork=(.30, .90), lead=.86, gap=7.5, max=96, droop=.0, fill=18, wide=.94),
    'plum': dict(base=0.43, shape='ball', boughs=9, el=(.60, 1.05), lift=(-.01, .01), wander=.10, fork=(.42, .92), lead=.60, gap=7.4, max=84, droop=-.01, fill=14, wide=.94),
    'acacia': dict(base=.80, shape='table', boughs=13, el=(.75, 1.0), lift=(-.002, -.020), wander=.05, fork=(.50, .98), lead=.60, gap=6.4, max=128, droop=.0, fill=16, wide=.95),
    'ceiba': dict(straight=1, base=.60, shape='table', boughs=11, el=(.50, .95), lift=(-.012, .0), wander=.05, fork=(.62, .98), lead=.72, gap=8.4, max=130, droop=.0, fill=18, wide=.95, plates=5),
    'hevea': dict(straight=1, base=.46, shape='egg', boughs=11, el=(.65, 1.1), lift=(.0, .01), wander=.05, fork=(.48, .92), lead=.84, gap=8.2, max=84, droop=-.03, fill=16, wide=.94),
    'mahogany': dict(base=.56, shape='dome', boughs=14, el=(.75, 1.1), lift=(-.008, .01), wander=.03, fork=(.54, .96), lead=.84, gap=8.0, max=134, straight=1, droop=.0, fill=24, wide=.95, plates=4),
    'mangrove': dict(base=.44, shape='dome', boughs=10, el=(.50, 1.0), lift=(-.012, .02), wander=.10, fork=(.48, .95), lead=.68, gap=8.0, max=92, droop=.0, fill=14, wide=.95, stilts=11),
    'willow': dict(base=.10, shape='ball', boughs=13, el=(.75, 1.15), lift=(-.010, -.030), wander=.06, fork=(.34, .92), lead=.62, gap=8.4, max=135, droop=-.16, fill=0, wide=.84, hang=1),
}
def outline(shape, h):
    """How wide a crown is (a part of its half width) at h of its height, 0 its foot, 1 its top."""
    h = min(1, max(0, h))
    if shape == 'column': return (min(1, h * 5 + .35) * (1 - h ** 3.2) ** .7)
    if shape == 'egg': return math.sin(math.pi * h ** .72) ** .62 if h < 1 else 0
    if shape == 'cone': return min(1, h * 4 + .45) * (1 - h ** 1.35) ** .85
    if shape == 'vase': return math.sin(math.pi * min(1, h ** 1.35 * .97 + .06)) ** .6
    if shape == 'dome': return min(1, h * 4 + .55) * math.sqrt(max(0, 1 - h ** 2.3))
    if shape == 'table': return min(1, h * 1.9 + .35) * (1 - h ** 5) ** .8
    return math.sin(math.pi * min(1, h * .92 + .06)) ** .55
def buttress(n, r, rng, tall, L):
    out = []; a0 = rng.uniform(0, 6.28)
    for i in range(n):
        a = a0 + math.tau * (i + rng.uniform(-.2, .2)) / n
        for k in (0, 1, 2):
            p = az(a, 0) * r * .5 + UP * tall * (1 - .30 * k); q = az(a + .04 * k, 0) * (r + L * (.55 + .22 * k)) - UP * 1.5
            l = Limb(p, q - p, float(np.linalg.norm(q - p)), r * .28, r * .13, rng, kind='root'); t = np.linspace(0, 1, len(l.P))[:, None]
            l.P = p + (q - p) * t - UP * (np.sin(t * math.pi) * tall * .16); out.append(l)
    return out
def stilts(n, tr, r, y, R, rng):
    out = []; a0 = rng.uniform(0, 6.28)
    for i in range(n):
        a = a0 + math.tau * (i + rng.uniform(-.3, .3)) / n; y0 = y * rng.uniform(.45, 1.0); L = R * rng.uniform(.65, 1.05) * (.5 + .5 * y0 / y)
        t = np.linspace(0, 1, 14)[:, None]; p = np.array([0, y0, 0]) + az(a, 0) * r * .4
        l = Limb(p, UP, 13, r * .30, r * .16, rng, kind='root'); l.P = p + az(a, 0) * L * t ** .75 + UP * (-(y0 + 2) * t ** 2.2 + y0 * .10 * np.sin(t * math.pi)); l.L = L * 1.5; out.append(l)
    return out
def broad(key, s, v):
    o = HABIT[key]; H, W, rf = MEASURES[key][s]; H -= 9; W = (W - 9) * o['wide'] * (.93 + .14 * v)
    rng = random.Random(sum(map(ord, key)) * 7 + 31 * v + int(s * 100)); t = Tree()
    big = s > .8; mid = s > .5; r = rf / 1.34; k_ = 1.0 if big else (.72 if mid else .5)
    yb = H * o['base']; y1 = H
    a0 = rng.uniform(0, 6.28)
    tr = Limb([0, -2, 0], UP + az(a0, 0) * .04, H * o['lead'] + 2, r, r * (.10 if o['lead'] > .8 else .34), rng, lift=.02 if not o.get('straight') else .04, wander=.02 + o['wander'] * .12 if not o.get('straight') else .006, taper=.8, kind='trunk', wave=13)
    flare(tr, .34, 5 * s + 1.5); t.limbs.append(tr)
    if o.get('stilts'): t.limbs += stilts(int(o['stilts'] * k_) + 1, tr, r * 1.3, H * .30, W * .62, rng)
    elif o.get('plates') and mid: t.limbs += buttress(o['plates'], r, rng, H * .13, r * 1.1)
    else: t.limbs += roots(6 if big else 4, r * 1.15, r * 1.5 + 2, rng)
    def inside(p, k=1.0):
        h = (p[1] - yb) / (y1 - yb)
        return h < 1.02 and (h < 0 or math.hypot(p[0] - tr.P[-1][0] * .5, p[2] - tr.P[-1][2] * .5) < W * k * outline(o['shape'], h))
    n = max(4, int(round(o['boughs'] * (.45 + .55 * k_))))
    bs = []
    for i in range(n + 1):
        f = (i + rng.uniform(-.3, .3)) / n if i < n else 1.0
        f = min(1, max(0, f)); f0 = max(o['fork'][0], min(.8, (o['base'] - .05) / o['lead'])) if not o.get('hang') else o['fork'][0]; q = f0 + (o['fork'][1] - f0) * f if i < n else 1.0
        el = o['el'][0] + (o['el'][1] - o['el'][0]) * f + rng.uniform(-.1, .1)
        d = az(a0 + i * 2.399 + rng.uniform(-.3, .3), el) if i < n else unit(tr.dir(1) + az(a0, 0) * .15)
        b = Limb(tr.at(q), d, W * 1.9 + H * .25, max(.8, tr.r(q) * (.5 if i < n else .95)), max(.5, .07 * r), rng, lift=o['lift'][0], lift2=o['lift'][1], wander=o['wander'], taper=.8, wave=10)
        # as far as its crown reaches that way
        out = [j for j in range(8, len(b.P)) if not inside(b.P[j], rng.uniform(.98, 1.02))]
        k = max(7, int((out[0] if out else len(b.P) - 1) * rng.uniform(.80, .98)))
        b.R = np.interp(np.linspace(0, 1, k + 1), np.linspace(0, 1, len(b.R)), b.R); b.L *= k / (len(b.P) - 1); b.P = b.P[:k + 1]
        t.limbs.append(b); bs.append(b)
        m = max(3, int(b.L / (5.2 if big else 4.6)))
        for j in range(m):
            u = .32 + .68 * (j + rng.uniform(.1, .8)) / m; dd = b.dir(u)
            up = rng.uniform(-.2, .9) if j % 3 else rng.uniform(1.0, 1.8)
            sd = side(dd, up if j % 2 else math.pi - up)
            tw = Limb(b.at(u), unit(dd * .55 + sd), (b.L * (.40 - .16 * u) + 3) * rng.uniform(.75, 1.2), max(.7, b.r(u) * .5), .45, rng, lift=o['droop'] * .5, lift2=o['droop'], wander=.08 + o['wander'] * .4, wave=6)
            if not inside(tw.at(1), 1.10): continue
            (t.limbs if tw.r0 > 1.45 else t.twigs).append(tw)
            base = b.at(max(0, u - .1)) - UP * 5 * s
            t.tips.append((tw.at(1), base, 1.0, b))
            for tt in (.55, .8):
                x = Limb(tw.at(tt), unit(tw.dir(tt) * .6 + side(tw.dir(tt), rng.uniform(.2, 2.9) if j % 2 else -rng.uniform(.3, 2.8))), rng.uniform(5, 9) * (.6 + .4 * s), .65, .42, rng, lift=o['droop'], wander=.08)
                t.twigs.append(x)
                if inside(x.at(1), 1.06): t.tips.append((x.at(1), base, .85, b))
        t.tips.append((b.at(1), b.at(.7) - UP * 4 * s, 1.15, b))
    for i in range(int(o['fill'] * (.6 + .4 * k_))):
        h = rng.uniform(.12, .92); a = rng.uniform(0, 6.28); w = W * outline(o['shape'], h) * rng.uniform(.35, .8)
        p = np.array([0, yb + h * (y1 - yb), 0]) + az(a, 0) * w
        t.tips.append((p, p * [.6, 1, .6] - UP * 5 * s, .62, bs[0]))
    if o.get('hang'):         # the willow's: strands down off its boughs' outer halves, nearly to the ground
        t.tips = [x for x in t.tips if x[0][1] > H * .55]
        for b in bs:
            for j in range(max(3, int(b.L / 8))):
                u = rng.uniform(.40, 1.0) if j else 1.0; p = b.at(u); a = rng.uniform(0, 6.28)
                out_d = unit([p[0], 0, p[2]]) * .8 + az(a, 0) * .8
                y_end = H * rng.uniform(.06, .30); L = max(12, p[1] - y_end)
                x = Limb(p, unit(out_d + UP * .4), L + 8, .8, .45, rng, lift=-.16, wander=.02)
                keep = x.P[:, 1] > y_end; x.P = x.P[keep]; x.R = x.R[keep]; x.L = float(len(x.P))
                if len(x.P) < 6: continue
                t.twigs.append(x)
                for y in np.arange(5, len(x.P) - 4, 13.0):
                    c = x.P[int(y)]; t.tips.append((c, c - unit([c[0], 0, c[2]]) * 12 - UP * 2, 1.0 + rng.uniform(-.1, .1), b))
    c = STYLE.get(key, key)
    return t, dict(gap=o['gap'] * (1 if big else .92), max=int(o['max'] * (.42 + .58 * k_)), low=(yb if not o.get('hang') else H * .10), out=W * 1.1 + 2, cy=(yb + y1) / 2 - (y1 - yb) * .08, k=.055, free=bool(o.get('hang')))

# ---------------------------------------------------------------- the dead tree
def dead(s, v):
    """A grey skeleton: broken-off boughs with splintered stubs, crooked bare twigs, a snapped top."""
    H, W, rf = MEASURES['deadwood'][s]; rng = random.Random(501 + 17 * v + int(s * 100)); t = Tree(); r = rf / 1.34
    big = s > .8; a0 = rng.uniform(0, 6.28)
    tr = Limb([0, -2, 0], UP + az(a0, 0) * .05, H * .88, r, r * .20, rng, lift=.03, wander=.016, taper=.75, kind='trunk', wave=12)
    flare(tr, .36, 5 * s + 1.5); t.limbs.append(tr); t.limbs += roots(7 if big else 4, r * 1.15, r * 1.9 + 3, rng)
    def branch(l, q, d, L, r0, deep):
        b = Limb(l.at(q), d, L, max(r0, .8), max(.42, r0 * .22), rng, lift=rng.uniform(.0, .03), wander=.13, taper=.9, wave=6)
        if rng.random() < .16 and deep < 2:       # broken off
            k = max(4, int(len(b.P) * rng.uniform(.25, .5))); b.P = b.P[:k]; b.R = b.R[:k]; b.L *= k / (L + 1)
            t.limbs.append(b); return
        t.limbs.append(b)
        if deep >= 3: return
        for j in range(max(2, int(L / (8 + 2 * deep)))):
            u = rng.uniform(.3, .95); dd = b.dir(u)
            branch(b, u, unit(dd * .8 + side(dd, rng.uniform(0, 6.28)) * .8 + UP * .15), L * rng.uniform(.3, .5), max(.42, b.r(u) * .55), deep + 1)
    n = 11 if big else (9 if s > .5 else 7)
    for i in range(n):
        f = i / (n - 1); q = .33 + .62 * f
        branch(tr, q, az(a0 + i * 2.4 + rng.uniform(-.4, .4), .45 + .55 * f), W * (1.65 - .65 * f) * rng.uniform(.8, 1.15), tr.r(q) * .5, 1)
    return t

# ---------------------------------------------------------------- the other conifers
FROND = {'spruce': dict(), 'fir': dict(half=9, step=2.3, a=1.15, shape=.35, needle=2.4), 'larch': dict(half=10, step=3.2, a=.80, shape=.5, needle=2.6, tufts=1),
         'pine': dict(half=15, step=3.0, a=.62, shape=.34, needle=3.4, dark=9), 'juniper': dict(half=7, step=3.0, a=.55, shape=.5, needle=2.2)}
def conifer(key, s, v):
    H, W, rf = MEASURES[key][s]; rng = random.Random(sum(map(ord, key)) * 3 + 13 * v + int(s * 100)); t = Tree(); r = rf / 1.34
    big = s > .8; H -= 6; W -= 5; a0 = rng.uniform(0, 6.28); larch = key == 'larch'
    tr = Limb([0, -2, 0], UP + az(a0, 0) * .012, H - 8, r, .5, rng, lift=.03, wander=.004 if not larch else .010, taper=.95, kind='trunk')
    flare(tr, .34, 5 * s + 1); t.limbs.append(tr); t.limbs += roots(6 if big else 4, r * 1.15, r * 1.5 + 2, rng)
    base = .10 if key == 'fir' else .15; y = H * base; cards = []; k = 0
    while y < H - 12:
        h = (y - H * base) / (H * (1 - base))
        n = max(3, int(round(((8.6 if key == 'fir' else 5.2) * (1 - h) ** .5 + 1) * (1 if big else .85))))
        ring = W * (1 - h) ** (.80 if key == 'fir' else .92) * rng.uniform(.95, 1.03 if key == 'fir' else 1.08) + 3
        ph = a0 + k * 1.13 + rng.uniform(-.2, .2)
        for i in range(n):
            a = ph + math.tau * (i + rng.uniform(-.15, .15) * (1 if key == 'fir' else 2)) / n
            L = ring * (rng.uniform(.88, 1.04) if key == 'fir' else rng.uniform(.62, 1.08))
            yy = y + rng.uniform(-1.4, 1.4) * (1 if key == 'fir' else 2.2)
            if yy > H - 10: continue
            el = (-.04 + .55 * h if key == 'fir' else .10 + .55 * h) + rng.uniform(-.05, .05)
            q = float(np.clip((yy + 2) / (H - 8), 0, .99)); p = tr.at(q)
            b = Limb(p, az(a, el), L, max(.7, tr.r(q) * (.22 if not larch else .13)), .5, rng, lift=(.003 if key == 'fir' else -.020), lift2=(.008 if key == 'fir' else .035), wander=.012 if key == 'fir' else .03)
            sl = math.radians(rng.uniform(46, 66) + 14 * h)
            if larch:
                (t.limbs if L > 26 else t.twigs).append(b)
                for u, sg, sc_ in ((1.0, 0, 1.1), (.66, 1, .8), (.54, -1, .8), (.34, 1, .7), (.12, 0, .8)):
                    if .13 < u < 1 and L < 20: continue
                    if .13 < u < .4 and L < 30: continue
                    sc = float(np.clip(L / 38 * sc_, .40, .95)); ln = 32 * sc
                    if u == 1.0: root = b.at(max(0, 1 - ln * .9 / L)); d = unit(b.at(1) - root)
                    else: root = b.at(u); d = unit(b.dir(u) * .9 + side(b.dir(u), 0 if sg > 0 else math.pi) * .8 - UP * .22)
                    cards.append([*root, *d, sc, 0, int(u < .4), sl])
                    if .13 < u < 1: x = Limb(root, d, ln * .8, .6, .4, rng, lift=-.03, wander=.05); t.twigs.append(x)
                for j in range(int(L / 7)):
                    u = rng.uniform(.25, 1); x = Limb(b.at(u), unit(b.dir(u) + side(b.dir(u), rng.uniform(0, 6.28)) - UP * .3), rng.uniform(4, 9), .5, .4, rng, lift=-.05, wander=.06); t.twigs.append(x)
            else:
                sc = float(np.clip(L / 33.5, .40, 1.05)); ln = 32 * sc; u0 = max(0.0, 1 - ln * .96 / L)
                cards.append([*b.at(u0), *unit(b.at(1) - b.at(u0)), sc, 0, 0, sl])
                if L > 30:
                    for sg in (-1, 1):
                        u = rng.uniform(.22, .36); d = b.dir(u)
                        cards.append([*b.at(u), *unit(d + side(d, 0 if sg > 0 else math.pi) * rng.uniform(.55, .75) - UP * .06), float(np.clip(L * .56 / 32, .4, .8)), 0, int(sg > 0), sl - .1])
        y += ((10.5 if key == 'fir' else 14.5) * (1 - h) + 7.0 * h) * (.62 + .38 * s) * rng.uniform(.92, 1.1); k += 1
    cards.append([*(tr.at(1) - UP * 9), *UP, .62, 1, 0, 1.2])
    for i in range(3): cards.append([*(tr.at(1) - UP * 6), *az(a0 + i * 2.1, .75), .36, 0, 0, 1.1])
    return t, cards, H, W
def tuft(root, d, sc, deep, cen, rx, ry):
    """A frond lit by its cushion's ball (export_p3d.vertices' pine)."""
    e = unit(np.cross(d, UP)); o = [int(np.clip(round(float(x)), -128, 127)) for x in np.linalg.solve(np.stack([d, e, UP], 1), cen - root)]
    return [*root, *d, sc, deep, int(round(2 * rx)), int(round(2 * ry)), *o]
def pine(s, v):
    """A tall bare trunk, crooked boughs from its upper half, each ending in a few flat cushions of needle brushes."""
    H, W, rf = MEASURES['pine'][s]; rng = random.Random(733 + 19 * v + int(s * 100)); t = Tree(); r = rf / 1.34
    big = s > .8; H -= 8; W -= 8; a0 = rng.uniform(0, 6.28); cards = []
    tr = Limb([0, -2, 0], UP + az(a0, 0) * .03, H * .93, r, r * .22, rng, lift=.03, wander=.008, taper=.9, kind='trunk', wave=22)
    flare(tr, .30, 5 * s + 1); t.limbs.append(tr); t.limbs += roots(6 if big else 4, r * 1.15, r * 1.6 + 2, rng)
    pads = []
    n = 17 if big else (13 if s > .5 else 9); b0 = .52 if s > .5 else .34
    for i in range(n + 1):
        f = i / n; q = b0 + (1 - b0) * f ** .85; h = f
        L = W * (.55 + 1.5 * h * (1 - h)) * (1 - .55 * h ** 2.5) * rng.uniform(.6, .95) if i < n else 5
        b = Limb(tr.at(q), az(a0 + i * 2.399 + rng.uniform(-.3, .3), .22 + .65 * h + rng.uniform(-.1, .1)), L, max(.8, tr.r(q) * .34), .5, rng, lift=.0, lift2=.035, wander=.055, taper=.8, wave=8)
        t.limbs.append(b); pads.append((b.at(1), b, 1.0))
        if L > 24: pads.append((b.at(.62) + UP * 2.5, b, .8))
        for j in range(int(L / 17)):
            u = rng.uniform(.38, .9); d = b.dir(u)
            x = Limb(b.at(u), unit(d * .6 + side(d, rng.uniform(.1, .9) if j % 2 else math.pi - rng.uniform(.1, .9))), L * rng.uniform(.28, .46), max(.7, b.r(u) * .6), .5, rng, lift=.03, wander=.06)
            pads.append((x.at(1), x, .85))      # its twig hidden in its needles
    for p, b, w in pads:
        # a flat cushion: a ring of sprays round its rim, looking out and up, and one on its top
        k = w * (1 if big else .8); m = 6 if w > .9 else 5; a1 = rng.uniform(0, 6.28); R = 12.5 * k
        for j in range(m):
            a = a1 + math.tau * (j + rng.uniform(-.15, .15)) / m
            cards.append([*(p + az(a, 0) * R + UP * rng.uniform(-2.5, .5)), *az(a, rng.uniform(.45, .65)), rng.randrange(8), .06])
        cards.append([*(p + UP * 4.5 * k), *unit(UP + az(a1, 0) * .15), rng.randrange(8), .06])
    return t, cards, H, W

# ---------------------------------------------------------------- the palms
def palm_crown(key, s, v, C, R, rng):
    """[a leaf (palm22.Leaf)]: a young upright tuft, the crown's arching leaves, the old ones hanging down against the trunk."""
    import palm22 as P2
    fan = key == 'fan_palm'; out = []; a0 = rng.uniform(0, 360); k = .62 + .38 * s
    lay = ((4, 72, 30, .74, 0), (6, 50, -22, 1.0, 0), (6, 26, -52, 1.0, 0), (6, -4, -80, .84, 1)) if not fan else \
        ((4, 72, 48, .80, 0), (7, 44, 4, 1.0, 0), (7, 14, -34, 1.0, 0), (6, -22, -72, .92, 1))
    for i, (n, e0, e1, L, layer) in enumerate(lay):
        n = max(3, round(n * k))
        for j in range(n):
            l = R * L * rng.uniform(.90, 1.10) * (1.22 if not fan else 1.0)
            lf = P2.Leaf(a0 + 360 * (j + .5 * (i % 2) + rng.uniform(-.18, .18)) / n + i * 11, l, (l * .20 + 1.5) if not fan else l * .58,
                         e0 + rng.uniform(-9, 9), e1 + rng.uniform(-9, 9), q=1.25, arch=.5 if not fan else .22, layer=layer, kind='fan' if fan else 'feather', r0=1.0, seed=rng.randrange(9999))
            lf.width = (lambda s_: np.ones_like(np.asarray(s_, float))) if fan else (lambda s_: np.clip(np.asarray(s_, float) / .16, .12, 1) ** .7 * np.maximum(.02, 1 - np.clip((np.asarray(s_, float) - .45) / .55, 0, 1) ** 2.0))
            out.append(lf)
    return out
def palm(key, s, v):
    top, W, rf = PALM_NOW[key][s]; rng = random.Random(77 + 31 * v + int(s * 100) + len(key)); t = Tree(); a0 = rng.uniform(-.6, .6) + (math.pi if v else 0)
    fan = key == 'fan_palm'; r = rf / (1.25 if fan else 1.4)
    tr = Limb([0, -2, 0], UP + az(a0, 0) * (.05 if fan else .34), top + 2, r, r * (.86 if fan else .62), rng, lift=.0 if fan else .012, wander=.004, taper=1.0, kind='trunk')
    flare(tr, .30 if fan else .42, 4 * s + 1.5); t.limbs.append(tr); C = tr.P[-1] + UP * 1
    for i in range(int(9 * s) + 4):        # its roots' skirt
        a = math.tau * i / (int(9 * s) + 4) + rng.uniform(-.2, .2); p = az(a, 0) * r * .9 + UP * 2.2; q = az(a, 0) * (r * 1.5 + rng.uniform(1, 3)) - UP * 1.2
        l = Limb(p, q - p, float(np.linalg.norm(q - p)), 1.0, .6, rng, kind='root'); t.limbs.append(l)
    cards = []; pts = []
    for lf in palm_crown(key, s, v, C, W, rng):
        nw, aw = E.palm_leaf_words(lf, C); bits = lf.layer + (2 if fan else 0)
        aw = (int(aw) & 1023) + 1024 * (rng.randrange(64) + 64 * rng.randrange(64))
        n = 5 if fan else 8
        for q in E.palm_leaf_quads(lf, C, ss=np.linspace(.0 if not fan else .0, 1, n + 1), vs=(-1, 0, 1), margin=0):
            cards.append([c + [bits, nw, aw] for c in q]); pts += [c[:3] for c in q]
    core = E.ball_quads(C + UP * .5, r * .95) if hasattr(E, 'ball_quads') else []
    return t, cards, core, np.array(pts)
PALM_NOW = {}
def palm_now(key):
    """What the drawn palm measures now: {size: (its trunk's top, its leaves' length, its foot's radius)}, px."""
    import palmtree22 as PT2, palm22 as P2
    out = {}
    for s in (E.YOUNG_PALM, *E.SIZES):
        p = E.palm_build(key, s, 0); C = np.asarray(p.trunk.top(), float); out[s] = (float(C[1]), max(lf.L for lf in p.crown.leaves), float(p.trunk.r_foot))
    return out

# ---------------------------------------------------------------- leaf sprays
LEAF = {'oak': dict(L=7.6, W=5.2, twigs=6, reach=9.0, step=3.6, droop=.10, form='oak'),
        'birch': dict(L=4.4, W=3.2, twigs=6, reach=10.0, step=2.3, droop=.42),
        'linden': dict(L=5.8, W=5.0, twigs=6, reach=9.6, step=2.9, droop=.28, form='heart'),
        'maple': dict(L=5.4, W=5.6, twigs=7, reach=9.4, step=3.0, droop=.20, form='maple'),
        'fruit': dict(L=5.6, W=3.5, twigs=7, reach=9.2, step=2.7, droop=.08),
        'rowan': dict(L=3.6, W=2.0, twigs=7, reach=11.5, step=2.0, droop=.20, pairs=1),
        'acacia': dict(L=2.6, W=1.9, twigs=9, reach=11.5, step=1.8, droop=.0, flat=.62, pairs=1),
        'tropic': dict(L=9.4, W=4.4, twigs=6, reach=8.4, step=3.6, droop=.34, form='vein'),
        'pine': dict(L=4.6, W=1.5, twigs=8, reach=9.0, step=1.5, droop=-.25, pairs=1),
        'willow': dict(L=5.4, W=1.9, twigs=6, reach=20.0, step=2.3, droop=1.0, hang=1),
        'raspberry': dict(L=4.8, W=3.6, twigs=5, reach=4.4, step=2.5, droop=.20),
        'currant': dict(L=5.2, W=5.2, twigs=5, reach=4.2, step=3.2, droop=.12, form='maple'),
        'rosehip': dict(L=2.8, W=1.9, twigs=6, reach=5.4, step=1.8, droop=.16, pairs=1),
        'blueberry': dict(L=2.7, W=2.0, twigs=6, reach=4.2, step=1.7, droop=.0),
        'shrub': dict(L=4.6, W=2.6, twigs=6, reach=5.0, step=2.2, droop=.10),
        'viburnum': dict(L=5.8, W=5.6, twigs=5, reach=4.6, step=3.4, droop=.24, form='maple'),
        'cocoa': dict(L=10.0, W=4.4, twigs=5, reach=5.4, step=3.4, droop=.75, form='vein')}
STYLE = dict(poplar='linden', red_maple='maple', apple='fruit', pear='fruit', plum='fruit', cherry='fruit', bird_cherry='fruit',
             ceiba='tropic', hevea='tropic', mahogany='tropic', mangrove='tropic')
def style_of(key): return STYLE.get(key, key)

def blade(o, u, q, xs=None):
    """How far a leaf reaches to its sides at u of its length (parts of half its width)."""
    f = o.get('form'); c = np.clip(u, 0, 1)
    if f == 'oak': return np.sin(np.pi * c ** 1.3) ** .62 * (.93 + .12 * np.cos(u * math.tau * 2.0 + math.pi))
    if f == 'heart': return np.sin(np.pi * c ** .55) ** .8
    return np.sin(np.pi * c ** .72) ** .9
def spray(key, rng, cx):
    """A spray seen from outside: twiglets out of its middle, leaves by turns on both sides of each (`pairs`: two at a
    place, a feathered leaf), its end leaf last; a leaf in the shade along its lower edge alone, its upper side catching
    the light. `hang`: strands down from its top."""
    o = LEAF[key]; ys, xs = np.mgrid[0:S, 0:S].astype(float)
    leaf = -np.ones((S, S), int); role = np.zeros((S, S), int); cents = []; todo = []
    a0 = rng.uniform(0, 6.28); fl = o.get('flat', 1.0)
    for i in range(o['twigs']):
        if o.get('hang'):
            x = cx - 8.5 + 17.0 * (i + rng.uniform(.2, .8)) / o['twigs']; y = CY - 9.0 + rng.uniform(0, 5) + abs(x - cx) * .35
            L = min(28 - y, o['reach'] * rng.uniform(.75, 1.15)); m = int(L / o['step'])
            for j in range(m + 1):
                sg = 1 if j % 2 else -1
                todo.append((j * o['step'] - y * .2, x + math.sin(j * .5 + i) * .7, y + j * o['step'] * .8, math.pi / 2 - (0 if j == m else sg * rng.uniform(.35, .75)), rng.uniform(.85, 1.1)))
            continue
        a = a0 + math.tau * (i + rng.uniform(-.28, .28)) / o['twigs']
        L = o['reach'] * rng.uniform(.72, 1.12); x, y = float(cx), float(CY); d = a; m = max(2, int(L / o['step']))
        for j in range(m + 1):
            f = j / m
            dx, dy = math.cos(d), math.sin(d) * fl + o['droop'] * f * 1.6
            n_ = math.hypot(dx, dy); dx, dy = dx / n_, dy / n_
            ld = math.atan2(dy, dx)
            for sg in ((0,) if j == m else ((-1, 1) if o.get('pairs') else (1 if j % 2 else -1,))):
                todo.append((f * L + rng.uniform(-1, 1), x, y, ld + sg * rng.uniform(.65, 1.15), rng.uniform(.82, 1.12)))
            x += dx * L / m * .72; y += dy * L / m * .72
    todo.sort(key=lambda q: -q[0])
    for _, x0, y0, d, k_ in todo:
        dx, dy = math.cos(d), math.sin(d) + (0 if o.get('hang') else o['droop']); n_ = math.hypot(dx, dy); dx, dy = dx / n_, dy / n_
        l, w = o['L'] * k_, o['W'] * k_
        u = ((xs - x0) * dx + (ys - y0) * dy) / l; q = (-(xs - x0) * dy + (ys - y0) * dx) / (w / 2)
        if o.get('form') == 'maple':
            # five points out of the leaf's foot third
            px, py = (u - .38) * 2, q; th = np.arctan2(py, px); rr = np.hypot(px, py)
            m = rr <= .62 + .52 * np.maximum(0, np.cos(th * 2.5 * np.where(np.abs(th) < 2.2, 1, .6))) ** 1.6
        else: m = (u >= 0) & (u <= 1) & (np.abs(q) <= blade(o, u, q))
        if m.sum() < 2: continue
        leaf[m] = len(cents); role[m] = 1
        low = m & ~np.roll(m, -1, 0)
        if m.sum() > 4: role[low] = 0
        if o.get('form') in ('oak', 'vein', 'maple'): role[m & (np.abs(q) < .2) & (u > .1) & (u < .8) & ~low] = 2
        role[m & ~low & (u > .45) & (u < .9) & ~np.roll(m, 1, 0)] = 5
        cents.append((x0 + dx * l / 2, y0 + dy * l / 2))
    disc = {'willow': 3.0, 'acacia': 4.0, 'rowan': 4.2}.get(key, 5.2 if o['reach'] > 8 else 3.2)
    img = np.zeros((S, S, 4), np.uint8)
    for y in range(S):
        for x in range(S):
            k = leaf[y, x]; a = 128
            if k >= 0:
                dx, dy = cents[k][0] - cx, cents[k][1] - CY
                img[y, x, 0] = int(np.clip(round(128 + dx), 0, 255)); img[y, x, 1] = int(np.clip(round(128 + dy), 0, 255))
                img[y, x, 2] = int(round(math.atan2(dy, dx) / math.tau * 256)) % 256
                a |= int(role[y, x]) | 16 | (8 if math.hypot(dx, dy) < 3 else 0)
            if (x - cx) ** 2 + (y - CY) ** 2 < disc ** 2: a |= 32
            img[y, x, 3] = a
    return img
SPRIG = {'rowan': (9.0, 2.0), 'acacia': (8.0, 1.7), 'pine': (0, 0)}      # a sapling's leaf of a feathered style: its length, its step
def lone_leaf(key, a):
    """One leaf (a feathered one whole, a pine's brush of needles) alone on a module, its middle on the module's, its way
    `a` on the screen (y down): a sapling's leaves are cards of one leaf each."""
    o = LEAF[key]; ys, xs = np.mgrid[0:S, 0:S].astype(float); role = np.zeros((S, S), int)
    def put(x0, y0, d, l, w):
        dx, dy = math.cos(d), math.sin(d); u = ((xs - x0) * dx + (ys - y0) * dy) / l; q = (-(xs - x0) * dy + (ys - y0) * dx) / (w / 2)
        if o.get('form') == 'maple':
            px = (u - .38) * 2; th = np.arctan2(q, px); m = np.hypot(px, q) <= .62 + .52 * np.maximum(0, np.cos(th * 2.5 * np.where(np.abs(th) < 2.2, 1, .6))) ** 1.6
        else: m = (u >= 0) & (u <= 1) & (np.abs(q) <= blade(o, u, q))
        role[m] = 1; low = m & ~np.roll(m, -1, 0)
        if m.sum() > 6: role[low] = 0
        role[m & (np.abs(q) < .2) & (u > .15) & (u < .8) & ~low] = 2
        role[m & ~low & (u > .45) & (u < .9) & ~np.roll(m, 1, 0)] = 5
        filled[m] = True
    filled = np.zeros((S, S), bool); dx, dy = math.cos(a), math.sin(a)
    if key == 'pine':
        for k in range(7): put(CX - dx * 3, CY - dy * 3, a + (k - 3) * .30, 7.0 - abs(k - 3) * .6, 1.5)
    elif key in SPRIG:
        L, st = SPRIG[key]; n = int(L / st)
        for k in range(n + 1):
            x, y = CX + dx * (k * st - L / 2), CY + dy * (k * st - L / 2)
            for sg in ((-1, 1) if k < n else (0,)): put(x, y, a + sg * .95, o['L'] * 1.05, o['W'])
    else:
        l, w = max(5.4, min(8.0, o['L'] * 1.05)), max(2.6, min(7.4, o['W'] * 1.05)); put(CX - dx * l / 2, CY - dy * l / 2, a, l, w)
    img = np.zeros((S, S, 4), np.uint8); Y, X = np.nonzero(filled); cx, cy = X.mean(), Y.mean()
    img[Y, X] = np.stack([np.full(len(X), 128), np.full(len(X), 128), np.full(len(X), int(round(a / math.tau * 256)) % 256), 128 | 16 | role[Y, X]], 1)
    return np.roll(img, (int(round(CY - cy)), int(round(CX - cx))), (0, 1))
LONE = (-1.45, -.75, -.10, .55)      # the ways of the 4 lone leaves of a style (their mirrors after them)
def leaf_codes(key):
    """A style's 8 sprays and, under them, a sapling's lone leaves (export_p3d.leaf_rows' layout: one row)."""
    key = style_of(key); rng = random.Random({'oak': 123, 'birch': 205}.get(key, sum(map(ord, key))))
    sprays = np.concatenate([spray(key, rng, S - 1 - CX if m & 4 else CX) for m in range(8)], 1)
    lone = [lone_leaf(key, a) for a in LONE]; mir = []
    for im in lone:
        m = im[:, ::-1].copy(); on = m[..., 3] > 0; m[on, 0] = (256 - m[on, 0].astype(int)) % 256; m[on, 2] = (128 - m[on, 2].astype(int)) % 256; mir.append(m)
    return np.concatenate([sprays, np.concatenate(lone + mir, 1)], 0), [0, 0, S, CX, CY, 16]

# ---------------------------------------------------------------- the saplings
def sapling(key, stage, v):
    """A leafy species' sapling (the sprout, the shoot): p3d_sapling.STAGES' stem and twigs, a card a leaf, lit by the small
    body round them; the pine's the same with brushes of needles, the willow's leaves hanging."""
    import p3d_sapling as SAP
    st = SAP.STAGES[stage]; rng = random.Random(1009 * v + 7 * stage + sum(map(ord, key))); a0 = rng.uniform(0, 6.28); hang = LEAF[style_of(key)].get('hang')
    stem = Limb([0, -2, 0], unit(UP + az(rng.uniform(0, 6.28), 0) * .10), st['h'] + 2, st['r'][0] + .15, st['r'][1], rng, wander=.03); limbs = [stem]; lv = []
    for f, way, ln in st['twigs']: limbs.append(Limb(stem.at(f), az(a0 + math.radians(way), .65), ln, st['r'][1], .42, rng, lift=-.03 if hang else .02))
    for spec in st['leaves']:
        if spec[0] == 'h': p, u = stem.at(spec[1]), unit(az(a0 + math.radians(spec[2]), 0) + UP * spec[3])
        elif spec[0] == -1: p, u = stem.at(1), unit(az(a0 + math.radians(spec[1]), 0) * .35 + UP * spec[2])
        else: l = limbs[1 + spec[0]]; d = l.dir(1); p, u = l.at(1), unit(az(math.atan2(d[2], d[0]) + math.radians(spec[1] - 35), 0) + UP * spec[2])
        if hang: u = unit(u * [1, .2, 1] - UP * .7)
        lv.append((p + u * 3.0, u))
    if key == 'pine': lv += [(stem.at(.75) + az(a0 + k * 2.1, .3) * 3.5, az(a0 + k * 2.1, .3)) for k in range(3)]
    P = np.array([p for p, _ in lv]); c = P.mean(0); rad = np.maximum(np.abs(P - c).max(0) + 2, 3.0); cards = []
    for p, u in lv:
        a = math.atan2(u[2] - u[1], u[0]); best = min(((abs((b - a + math.pi) % math.tau - math.pi), k, fl) for k, w in enumerate(LONE) for fl, b in ((0, w), (1, math.pi - w))))
        cards.append([*p, *unit((p - c) / rad ** 2), E.LEAF_BIT + best[1] + 4 * best[2], float(int(round((u[0] + 1) * 127.5)) + 256 * int(round((u[2] + 1) * 127.5)))])
    tubes = []
    for l in limbs:
        idx = E.rings_fit(l.P, l.R, .3, .2); tubes += E.tube_quads(l.P[idx], l.R[idx], 4, along0=float(rng.randrange(100)), wide=True)
    pts = np.concatenate([P] + [l.P for l in limbs])
    return dict(size=0.0, stage=stage, variant=v, cards=cards, core=[], tubes=tubes, reach=E.tight_spheroid(pts, 4.0))

# ---------------------------------------------------------------- the spruce
FL, FW = 34, 11          # its bough's drawing: long, half as wide
def frond(key='spruce'):
    """A conifer's bough from over it: its stem, side twigs set forward, each a comb of needles, longest a third along;
    the pine's a brush of long needles, the larch's twigs strung with small tufts."""
    o = FROND[key]; HW = o.get('half', FW)
    rng = random.Random(9); h, w = FL + 6, 2 * HW + 5; img = np.zeros((h, w, 4), np.uint8); img[..., 3] = 255
    cx = w // 2; STR = []; NL = o.get('needle', 3.0)
    def dot(x, y, c):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < w and 0 <= y < h and (c == 2 or img[y, x, 0] == 0): img[y, x, 0] = c
    y0 = 2
    def twig(x, y, a, L):
        n = int(L)
        for i in range(n + 1):
            px, py = x + math.sin(a) * i, y + math.cos(a) * i
            dot(px, py, 2)
            if o.get('tufts') and i % 4 == 1: continue
            nl = NL if i < n * .75 else NL * .6
            for sg in (-1, 1):
                b = a + sg * .75
                for q in np.arange(.8, nl + .1, .7): dot(px + math.sin(b) * q, py + math.cos(b) * q, 2)
        STR.append((x, y, a, n))
        dot(x + math.sin(a) * (n + 1), y + math.cos(a) * (n + 1), 2)
    twig(cx, y0, 0, FL)
    k = 0; y = 3.0
    while y < FL - 5:
        f = y / FL
        L = HW * 1.12 * min(1, .45 + 2.0 * f) * (1 - f) ** o.get('shape', .62) * rng.uniform(.8, 1.12)
        A = o.get('a', .89); twig(cx, y0 + y, (1 if k % 2 else -1) * rng.uniform(A - .09, A + .09), L)
        k += 1; y += o.get('step', 2.5)
    for x, y, a, n in STR[1:]:
        for i in range(1, n + 1, o.get('dark', 3)):
            px, py = x + math.sin(a) * i, y + math.cos(a) * i
            for sg in (-1, 1):
                b = a + sg * .75
                for q in ((.9, 1.7, 2.5) if sg * a > 0 else (1.2, 2.2)):
                    X, Y = int(round(px + math.sin(b) * q)), int(round(py + math.cos(b) * q))
                    if 0 <= X < w and 0 <= Y < h and img[Y, X, 0]: img[Y, X, 0] = 1
    return img, [0, 0, w, h, cx + .5, y0 + .5, 0.0, 1.0, float(FL), HW + 1.0, HW + 1.0, 32.0]

def spruce(s, v):
    rng = random.Random(909 + 13 * v + int(s * 100)); t = Tree()
    big = s > .8; mid = s > .5
    H = OWN.get('H', 186 * s ** .75)
    r = OWN.get('r') or {0.42: 2.7, 0.68: 4.8, 1.0: 8.6}[s]
    a0 = rng.uniform(0, 6.28)
    tr = Limb([0, -2, 0], UP + az(a0, 0) * .012, H - 8, r, .5, rng, lift=.03, wander=.003, taper=.95, kind='trunk')
    flare(tr, .34, 5 * s + 1); t.limbs.append(tr); t.limbs += roots(6 if big else 4, r * 1.15, r * 1.5 + 2, rng)
    y = H * .115; cards = []; k = 0
    R0 = OWN.get('W', 57 * s ** .62)
    while y < H - 12:
        h = (y - H * .115) / (H * .885)
        n = max(3, int(round((7.4 if big else 6.4) * (1 - h) ** .55 + 1)))
        ring = R0 * (1 - h) ** .86 * rng.uniform(.90, 1.07) + 3
        ph = a0 + k * 1.13 + rng.uniform(-.2, .2)
        for i in range(n):
            a = ph + math.tau * (i + rng.uniform(-.22, .22)) / n
            L = ring * rng.choice((.72, .88, .95, 1.0, 1.06, 1.12)) * (.82 if h < .06 else 1)
            yy = y + rng.uniform(-2.2, 2.2)
            el = -.34 + .95 * h ** 1.15 + rng.uniform(-.07, .07)
            if yy > H - 10: continue
            q = float(np.clip((yy + 2) / (H - 8), 0, .99)); p = tr.at(q)
            b = Limb(p, az(a, el), L, max(.7, tr.r(q) * .20), .5, rng, lift=-.006, lift2=.022, wander=.018)
            if False:
                c = Limb(p - UP * 1.5, az(a, el), 4, 1, 1, rng); c.P = b.P[:max(4, int(len(b.P) * .5))] - UP * 2.0; c.R = b.R[:len(c.P)]; c.L = L * .5; t.limbs.append(c)
            sl = math.radians(rng.uniform(46, 66) + 14 * h)
            sc = float(np.clip(L / 33.5, .40, 1.1)); ln = 32 * sc
            u0 = max(0.0, 1 - ln * .96 / L)
            cards.append([*b.at(u0), *unit(b.at(1) - b.at(u0)), sc, 0, 0, sl])
            if L > 34:      # its inner half: two side boughs, lower, in the shade of the tier over them
                for sg in (-1, 1):
                    u = rng.uniform(.26, .42); d = b.dir(u)
                    e = unit(d + side(d, 0 if sg > 0 else math.pi) * rng.uniform(.62, .85) - UP * .16)
                    cards.append([*b.at(u), *e, float(np.clip(L * .62 / 32, .4, .86)), 0, int(sg > 0 or i % 2), sl - .1])
            if L > 20 and i % 2 == 0:     # what hangs under it
                u = rng.uniform(.5, .7)
                cards.append([*b.at(u), *unit(b.dir(u) * .75 - UP * .75), .42 + .1 * s, 0, 1, sl - .35])
        y += (12.5 * (1 - h) + 7.5 * h) * (.62 + .38 * s) * OWN.get('step', 1) * rng.uniform(.85, 1.2); k += 1
    cards.append([*(tr.at(1) - UP * 9), *UP, .62, 1, 0, 1.2])
    for i in range(3):
        cards.append([*(tr.at(1) - UP * 6), *az(a0 + i * 2.1, .75), .36, 0, 0, 1.1])
    return t, cards, H, R0

# ---------------------------------------------------------------- bark
def noise(n, w, rng, ky, kx, seed_oct=3):
    out = np.zeros((n, w)); Y, X = np.mgrid[0:n, 0:w]
    for _ in range(14):
        a, b = rng.randint(-ky, ky), rng.randint(-kx, kx)
        out += np.sin(math.tau * (a * Y / n + b * X / w) + rng.uniform(0, 6.28))
    return out / 3.7
def bark_oak():
    """Deep furrows running up, meeting and parting round long lozenge plates, each plate's sunny edge raised."""
    n, w = 128, 100; rng = random.Random(5); rel = np.full((n, w), 3)
    m = 9
    for i in range(m):
        x0 = w * i / m; ph = rng.uniform(0, 6.28); k = rng.choice((2, 3, 3, 4)); am = rng.uniform(3.0, 5.0) * (1 if i % 2 else -1)
        ph2 = rng.uniform(0, 6.28)
        for y in range(n):
            x = x0 + am * math.sin(math.tau * k * y / n + ph) + 1.1 * math.sin(math.tau * 9 * y / n + ph2)
            wide = 2 + (math.sin(math.tau * 5 * y / n + ph2) > .1)
            if math.sin(math.tau * 3 * y / n + ph * 2) < -.93: continue
            c = int(round(x))
            for q in range(wide): rel[y, (c + q) % w] = 0 if q == 0 else 1
            if rel[y, (c - 1) % w] == 3: rel[y, (c - 1) % w] = 2
            if rel[y, (c + wide) % w] == 3: rel[y, (c + wide) % w] = 4
    for _ in range(46):
        y, x, L = rng.randrange(n), rng.randrange(w), rng.randint(3, 6)
        for q in range(L):
            if rel[(y + q // 3) % n, (x + q) % w] >= 3: rel[(y + q // 3) % n, (x + q) % w] = 2
    return rel
def bark_spruce():
    """Round scales lying like shingles, each its lower edge in the shade."""
    n, w = 128, 100; rng = random.Random(6); P = []
    for j in range(20):
        for i in range(10): P.append((((j + rng.uniform(-.3, .3)) * n / 20), ((i + .5 * (j % 2) + rng.uniform(-.3, .3)) * w / 10)))
    P = np.array(P); Y, X = np.mgrid[0:n, 0:w]
    dy = np.abs(Y[..., None] - P[:, 0]); dy = np.minimum(dy, n - dy); dx = np.abs(X[..., None] - P[:, 1]); dx = np.minimum(dx, w - dx)
    d = np.hypot(dy, dx * .6); idx = d.argsort(-1)[..., 0]
    rel = np.full((n, w), 3); tone = np.array([rng.choice((3, 3, 3, 2, 4)) for _ in P]); rel = tone[idx].clip(3, 4) if False else np.where(tone[idx] == 2, 2, 3)
    e = idx != np.roll(idx, 1, 0); f = idx != np.roll(idx, 1, 1)
    rel[f] = 1; rel[e] = 1; rel[e & (tone[idx] == 3)] = 0
    top = (idx != np.roll(idx, -1, 0)) & ~e & ~f; rel[top] = 4
    return rel
def bark_birch():
    """White, its foot broken into black rough bark that climbs in tongues; over it black folds like a moustache where
    old boughs were, fine level dashes, a peeling curl."""
    n, w = 128, 100; rng = random.Random(12); rel = np.full((n, w), 3); nz = noise(n, w, rng, 3, 5)
    rel[nz > 1.15] = 4
    for x in range(w):
        h = 7 + 5 * math.sin(math.tau * 3 * x / w + 1) + 4 * math.sin(math.tau * 7 * x / w) + rng.uniform(-1.5, 1.5)
        for y in range(int(max(2, h))): rel[y, x] = (0 if (x + 2 * y) % 13 < 4 else 1) if y < h - 3 else 2
        for y in range(3):
            if rel[n - 1 - y, x] == 3 and rng.random() < .3: rel[n - 1 - y, x] = 2
    for _ in range(9):           # a fold
        y, x, a = rng.randint(24, 112), rng.randrange(w), rng.randint(12, 17)
        for q in range(-a, a + 1):
            yy = y - int(round(abs(q) * .28)); c = (x + q) % w
            rel[yy, c] = 0
            if abs(q) < a * .6: rel[yy - 1, c] = 0 if abs(q) < 6 else 1
            if abs(q) < 6: rel[yy - 2, c] = 1
    for _ in range(330):
        y, x, L = rng.randint(14, n - 2), rng.randrange(w), rng.choice((7, 9, 11, 13, 16, 20))
        c = [(x + q) % w for q in range(-1, L + 1)]
        if (rel[max(0, y - 1):y + 2][:, c] < 3).any(): continue
        rel[y, c[1:-1]] = rng.choice((1, 1, 2, 0, 0, 0))
    return rel
def furrows(seed, m, am=(2.0, 3.6), wide=2, cross=40, gap=-.9, waves=(2, 3, 3, 4), light=1):
    """Cracks running up, `m` round the trunk, `wide` columns each, broken where a wave passes `gap`, `cross` short level ones."""
    n, w = 128, 100; rng = random.Random(seed); rel = np.full((n, w), 3)
    for i in range(m):
        x0 = w * (i + rng.uniform(-.2, .2)) / m; ph, ph2 = rng.uniform(0, 6.28), rng.uniform(0, 6.28); k = rng.choice(waves); a = rng.uniform(*am) * (1 if i % 2 else -1)
        for y in range(n):
            if math.sin(math.tau * 3 * y / n + ph * 2) < gap: continue
            c = int(round(x0 + a * math.sin(math.tau * k * y / n + ph) + .9 * math.sin(math.tau * 9 * y / n + ph2)))
            wd = wide + (math.sin(math.tau * 5 * y / n + ph2) > .3)
            for q in range(wd): rel[y, (c + q) % w] = 0 if q == 0 else 1
            if light and rel[y, (c + wd) % w] == 3: rel[y, (c + wd) % w] = 4
            if rel[y, (c - 1) % w] == 3: rel[y, (c - 1) % w] = 2
    for _ in range(cross):
        y, x, L = rng.randrange(n), rng.randrange(w), rng.randint(5, 9)
        for q in range(L):
            if rel[(y + q // 4) % n, (x + q) % w] >= 3: rel[(y + q // 4) % n, (x + q) % w] = 1
    return rel
def scales(seed, ny, nx, tall=1.0, low=.25, soft=0):
    """Plates `ny` up by `nx` round, taller than wide by `tall`, dark seams between, their upper edge raised."""
    n, w = 128, 100; rng = random.Random(seed)
    P = np.array([((j + rng.uniform(-.35, .35)) * n / ny, (i + .5 * (j % 2) + rng.uniform(-.35, .35)) * w / nx) for j in range(ny) for i in range(nx)])
    Y, X = np.mgrid[0:n, 0:w]; dy = np.abs(Y[..., None] - P[:, 0]); dy = np.minimum(dy, n - dy) / tall; dx = np.abs(X[..., None] - P[:, 1]); dx = np.minimum(dx, w - dx)
    idx = np.hypot(dy, dx * .6).argsort(-1)[..., 0]; tone = np.array([2 if rng.random() < low else 3 for _ in P]); rel = tone[idx]
    e, f = idx != np.roll(idx, 1, 0), idx != np.roll(idx, 1, 1)
    rel[f] = 1; rel[np.roll(f, 1, 1) & ~f] = 1 if tall > 1.4 else 2; rel[e] = 1; rel[e & (tone[idx] == 3)] = 0 if not soft else 1
    rel[(idx != np.roll(idx, -1, 0)) & ~e & ~f] = 4
    return rel
def smooth(seed, dashes, L=(6, 13), spots=0, foot=0, rings=0, dark=(1, 1, 2, 0)):
    """Smooth skin: level dashes (a cherry's, a bird cherry's pores), dark `spots`, faint `rings`, a cracked `foot`."""
    n, w = 128, 100; rng = random.Random(seed); rel = np.full((n, w), 3); nz = noise(n, w, rng, 2, 4); rel[nz > 1.0] = 4; rel[nz < -1.25] = 2
    for i in range(rings):
        y = int((i + rng.uniform(.2, .8)) * n / rings); ph = rng.uniform(0, 6.28)
        for x in range(w):
            yy = int(y + 1.6 * math.sin(math.tau * 2 * x / w + ph)) % n
            if math.sin(math.tau * 3 * x / w + ph * 3) > -.6: rel[yy, x] = 1; rel[(yy + 1) % n, x] = 4
    for _ in range(dashes):
        y, x, l = rng.randrange(1, n - 1), rng.randrange(w), rng.randint(*L); c = [(x + q) % w for q in range(l)]
        if (rel[y - 1:y + 2][:, c] < 2).any(): continue
        rel[y, c] = rng.choice(dark); rel[y + 1, c] = 4
    for _ in range(spots):
        y, x = rng.randrange(1, n - 1), rng.randrange(w); c = [(x + q) % w for q in range(6)]
        rel[y, c] = 0; rel[y - 1, c[1:-1]] = 1; rel[y + 1, c[1:-1]] = 4
    if foot:
        f = furrows(seed + 1, 9)
        for x in range(w):
            h = int(foot * (1 + .4 * math.sin(math.tau * 3 * x / w) + .3 * math.sin(math.tau * 7 * x / w + 2))); rel[:h, x] = f[:h, x]
    return rel
BARK = {'oak': bark_oak, 'spruce': bark_spruce, 'birch': bark_birch,
        'linden': lambda: furrows(11, 12, wide=1, cross=20), 'poplar': lambda: furrows(12, 8, am=(3, 5), wide=3, cross=20, waves=(3, 4, 5)),
        'maple': lambda: scales(13, 8, 9, tall=2.6, low=.2), 'red_maple': lambda: scales(14, 8, 9, tall=2.6, low=.3),
        'apple': lambda: scales(15, 15, 8, tall=1.3, low=.35), 'pear': lambda: scales(16, 16, 9, tall=1.0, low=.15), 'plum': lambda: smooth(17, 60, foot=46),
        'cherry': lambda: np.maximum(0, smooth(18, 130, L=(12, 28), dark=(1, 0, 0, 0)) - 1), 'bird_cherry': lambda: smooth(19, 110, L=(5, 8)), 'rowan': lambda: smooth(20, 70, L=(6, 12), rings=0, foot=10),
        'acacia': lambda: furrows(21, 9, wide=2, cross=60), 'ceiba': lambda: smooth(22, 20, spots=60), 'hevea': lambda: smooth(23, 40, rings=9), 'mahogany': lambda: scales(24, 14, 9, tall=1.4, low=.3),
        'mangrove': lambda: furrows(25, 11, wide=1, cross=50), 'willow': lambda: furrows(26, 9, am=(4, 7), wide=3, cross=16, waves=(3, 4, 5)),
        'palm': lambda: np.maximum(0, smooth(31, 30, L=(5, 9), rings=17) - 1), 'fan_palm': lambda: np.maximum(0, scales(32, 14, 9, tall=.7, low=.3) - 1),
        'pine': lambda: scales(27, 9, 6, tall=2.0, low=.25), 'fir': lambda: smooth(28, 26, spots=36, foot=18), 'larch': lambda: scales(29, 13, 8, tall=1.6, low=.3),
        'deadwood': lambda: furrows(30, 10, am=(1, 2.4), wide=2, cross=0, waves=(1, 2, 2), gap=-.8)}
CONIFER = ('spruce', 'fir', 'larch')

# ---------------------------------------------------------------- putting it together
def hide(cards, core):
    return None
def ball(c, R, ku, kd, nu=7, nv=5):
    out = []
    def pt(i, j):
        th, ph = math.tau * i / nu, math.pi * (j / nv - .5)
        d = np.array([math.cos(ph) * math.cos(th), math.sin(ph), math.cos(ph) * math.sin(th)])
        q = d * R * np.array([1, ku if d[1] > 0 else kd, 1]); return [*(c + q), *unit(d)]
    for j in range(nv):
        for i in range(nu): out.append([pt(i, j), pt(i, j + 1), pt(i + 1, j + 1), pt(i + 1, j)])
    return out
def spread(t, o, seed):
    """The sprays: its twigs' ends no nearer one another than `gap`, those of the crown's outside first."""
    rng = random.Random(seed); t.tips = [x for x in t.tips if x[0][1] > o['low'] + (x[0][2] > 0) * .12 * o['low'] and math.hypot(x[0][0], x[0][2]) < o['out']]; C = np.array([0, o['cy'], 0])
    tips = [(np.linalg.norm((p - C) * [1, .8, 1]) * w * rng.uniform(.85, 1.15), p, q, b) for p, q, w, b in t.tips]
    tips.sort(key=lambda x: -x[0]); got = []
    for _, p, q, b in tips:
        if len(got) >= o['max']: break
        if any(np.linalg.norm(p - g[0]) < o['gap'] for g in got): continue
        got.append((p, q, b))
    cards = []; last = -1
    for p, q, b in got:
        n = unit(unit(p - q) * 1.0 + unit(p - C) * .40 + UP * .10)
        m = rng.randrange(8)
        while m == last: m = rng.randrange(8)
        last = m; cards.append([*p, *n, m, o['k']])
    return cards
def fill_shell(t, key, s, o, cards, seed):
    """No holes in a crown: a spray where its outline has none for 1.45 gaps round, on a twig off the nearest bough; and no
    bare ends: a bough or twig ends at its last spray."""
    rng = random.Random(seed); h_ = HABIT[key]; H, W, _ = MEASURES[key][s]; H -= 9; W = (W - 9) * h_['wide']; yb = H * h_['base']
    top = next(l for l in t.limbs if l.kind == 'trunk').P[-1]; C = np.array([0, o['cy'], 0]); add = 0
    big = [l for l in t.limbs if l.kind in ('limb', 'trunk') and (l.kind == 'trunk' or l.r0 > 1.1)]
    for i in range(900):
        h = rng.uniform(.03 if not o['free'] else .42, .97); a = rng.uniform(0, 6.28); w = W * outline(h_['shape'], h) * (.86 if i % 3 else .55)
        p = np.array([top[0] * .5, yb + h * (H - yb), top[2] * .5]) + az(a, 0) * w
        if p[1] < o['low'] * (1.1 if p[2] > 0 else 1) or add > o['max'] * .32: continue
        if min(np.linalg.norm(p - c[:3]) for c in cards) < o['gap'] * (1.45 if i % 3 else 1.7): continue
        l = min(big, key=lambda l: np.linalg.norm(l.P[len(l.P) // 3:] - p, axis=1).min()); j = len(l.P) // 3 + int(np.linalg.norm(l.P[len(l.P) // 3:] - p, axis=1).argmin())
        d = p - l.P[j]; L = float(np.linalg.norm(d)); q = p - unit(p - C) * 7 - UP * 4
        if L > 5:
            x = Limb(l.P[j], unit(d), L, .75, .45, rng, wander=.04); x.P = l.P[j] + (x.P - x.P[0]) + (p - x.P[-1]) * np.linspace(0, 1, len(x.P))[:, None]; t.twigs.append(x)
        cards.append([*p, *unit(unit(p - q) + unit(p - C) * .4 + UP * .1), rng.randrange(8), o['k']]); add += 1
    A = np.array([c[:3] for c in cards])
    for g in (t.limbs, t.twigs):
        for l in list(g):
            if l.kind != 'limb': continue
            near = np.linalg.norm(l.P[:, None] - A[None], axis=2).min(1) < 6.5; k = int(np.nonzero(near)[0].max()) + 1 if near.any() else 0
            if k < 4: g.remove(l); continue
            l.L *= k / len(l.P); l.P = l.P[:k]; l.R = l.R[:k]
    return cards
def tubes_of(t, key, s, winter=False):
    built = [types.SimpleNamespace(C=l.P + [0, 0, 0], r=l.R, v=np.arange(len(l.P)) * l.L / (len(l.P) - 1), kind=l.kind, seed=i + 1) for i, l in enumerate(t.limbs)]
    out = []; rng = random.Random(3)
    for tb in built:
        if key == 'larch' and tb.kind == 'trunk': tb = types.SimpleNamespace(C=tb.C[:int(len(tb.C) * .30)], r=tb.r[:int(len(tb.r) * .30)], kind='trunk')
        if key in ('spruce', 'fir') and tb.kind == 'trunk': tb = types.SimpleNamespace(C=tb.C[:int(len(tb.C) * .17)], r=tb.r[:int(len(tb.r) * .17)], kind='trunk')
        tol = .4 if tb.r[0] > 3 else .9
        idx = E.rings_fit(tb.C, tb.r, tol, tol)
        least = .5 if key != 'deadwood' else .2
        idx = idx[tb.r[idx] >= least]
        if len(idx) < 2:
            # Straight and thinning evenly: only its two ends were kept, the far one too thin. As far as it is thick.
            n = int((tb.r >= least).sum())
            if n < 3: continue
            idx = E.rings_fit(tb.C[:n], tb.r[:n], tol, tol)
        along = 0.0 if tb.kind == 'trunk' else float(rng.randint(24, 60))
        R = float(tb.r[idx].max())
        sd = E.sides_of(R, tb.kind) if tb.kind == 'trunk' else (6 if R > 3.6 else (4 if R > 2.2 else 3))
        fl = (1 if key == 'birch' or key in E.PALMS else 0) + (8 if tb.kind == 'root' else 0)
        if R < 1.7 and tb.kind == 'limb': fl |= 4
        if tb.kind == 'limb' and R < 1.7: out += PS3.ribbon_quads(tb.C[idx], tb.r[idx], along, fl)
        else: out += E.tube_quads(tb.C[idx], tb.r[idx], sd, along, None, fl)
    return out, built
def young(key, v):
    """The young tree: the smallest tree's rule at the young one's size, fewer sprays."""
    if key in E.PALMS: return dict(look(key, E.YOUNG_PALM, v, []), size=E.YOUNG)
    s = E.SIZES[0]; H, W, r = MEASURES[key][YOUNG]; old = MEASURES[key][s]; MEASURES[key][s] = MEASURES[key][YOUNG]
    OWN.update(H=H - 7, W=W - 3, r=r / 1.3, step=.66)
    lk = look(key, s, v + 2, []); MEASURES[key][s] = old; OWN.clear()
    if key in CONIFER: lk['core'] = []        # its whorls stand apart: the dark body would show between them
    return dict(lk, size=E.YOUNG, variant=v)
def look(key, s, v, tops):
    if key in E.PALMS:
        t, cards, core, P = palm(key, s, v); pad = 3; mid = float(P[:, 1].mean())
    elif key == 'deadwood':
        t = dead(s, v); core = []; cards = []; P = np.concatenate([l.P for l in t.limbs]); pad = 4; mid = float(P[:, 1].mean())
    elif key == 'pine':
        t, cards, H, R0 = pine(s, v); core = []; P = np.array([c[:3] for c in cards]); pad = 11; mid = float(P[:, 1].mean())
    elif key == 'larch':
        t, cards, H, R0 = conifer(key, s, v); core = []
        P = np.array([np.array(c[:3]) + np.array(c[3:6]) * 32 * c[6] * u for c in cards for u in (0, .5, 1)]); pad = 6; mid = float(P[:, 1].min())
    elif key in CONIFER:
        t, cards, H, R0 = spruce(s, v) if key == 'spruce' else conifer(key, s, v); ring = [(H * .13, R0 * .17), (H * .3, R0 * .19), (H * .55, R0 * .10), (H * .62, .5)]
        core = []; nu = 10
        for (y0, r0), (y1, r1) in zip(ring, ring[1:]):
            for i in range(nu):
                q = []
                for (y, r, a) in ((y0, r0, i), (y1, r1, i), (y1, r1, i + 1), (y0, r0, i + 1)):
                    th = math.tau * a / nu; q.append([r * math.cos(th), y, r * math.sin(th), math.cos(th) * .95, .3, math.sin(th) * .95])
                core.append(q)
        P = np.array([np.array(c[:3]) + np.array(c[3:6]) * 32 * c[6] * u for c in cards for u in (0, .5, 1)]); pad = 6; mid = float(P[:, 1].min())
    else:
        t, o = oak(s, v) if key == 'oak' else (birch(s, v) if key == 'birch' else broad(key, s, v)); cards = spread(t, o, 5 + v)
        if key in HABIT: cards = fill_shell(t, key, s, o, cards, 9 + v)
        P = np.array([c[:3] for c in cards]); pad = 10; mid = float(P[:, 1].mean())
        # the dark inside: a ball about each bough's leaves
        core = []; G = {}
        for c in cards:
            i = min(range(len(t.limbs)), key=lambda i: np.linalg.norm(t.limbs[i].P[len(t.limbs[i].P) * 3 // 4] - c[:3]) + (99 if t.limbs[i].kind != 'limb' or t.limbs[i].L < 18 * s else 0))
            G.setdefault(i, []).append(c[:3])
        for g in G.values():
            g = np.array(g)
            if len(g) < 3: continue
            m = g.mean(0); R = float(np.linalg.norm((g - m)[:, [0, 2]], axis=1).mean()) * .95 + 3; core += ball(m, R, .7, .5)
    half = float(np.abs(P[:, 1] - mid).max()) * 1.12 + pad
    rad = max((math.hypot(x, z) + pad) / math.sqrt(max(.06, 1 - ((y - mid) / half) ** 2)) for x, y, z in P)
    if key not in ('oak', 'birch', 'spruce', 'fir', 'larch'): mid, half, rad = E.tight_spheroid(P, grow=float(pad))
    tubes, built = tubes_of(t, key, s)
    WD.keep(built, relief=key in ('birch',) + E.PALMS, fit=True, min_r=None, flag=0, wide=False)
    lk = dict(size=s, variant=v, cards=cards, core=core, tubes=tubes, reach=[mid, half, rad])
    if key in E.PALMS: lk['heart'] = 1.0
    if key not in ('palm', 'fan_palm', 'spruce', 'fir', 'pine', 'deadwood', 'acacia', 'ceiba', 'hevea', 'mahogany', 'mangrove'):
        fl = E.TWIG_BIT + PS3.WINTER_BIT + (1 if key == 'birch' else 0); w = []; rng = random.Random(8 + v)
        keep = list(t.twigs); rng.shuffle(keep)
        for x in keep[:int(150 * s + 20)]:
            idx = PS3.twig_rings(x.P, x.R, step=9); w += PS3.ribbon_quads(x.P[idx], x.R[idx], rng.randrange(24, 90), fl)
        if key == 'larch':       # its trunk among the needles: only once they fall
            x = t.limbs[0]; k = int(len(x.P) * .30) - 1; idx = np.array(sorted(set(list(range(k, len(x.P) - 1, 12)) + [len(x.P) - 1]))); w += E.tube_quads(x.P[idx], np.maximum(x.R[idx], .5), 5, 40.0, None, PS3.WINTER_BIT)
        lk['winter'] = dict(tubes=w)
    if tops:
        import render16 as G16
        G16.BX, old = 0.0, G16.BX
        st = WD.stump(key, tops[E.SIZES.index(s)]); G16.BX = old
        lk['stump'] = st; lk['faces'] = [dict(st['face'], bits=WD.CUT_BIT)]
    return lk
def write(repo, key, looks, codes, place, little=(), saps=(), pieces=None):
    rel = BARK[key](); h, w = codes.shape[:2]
    img = np.zeros((h + 128, max(w, 100), 4), np.uint8); img[:h, :w] = codes; img[h:, :100, 0] = rel; img[h:, :100, 3] = 255
    bark = [0, h, 100, 128]
    img, places = E.with_faces(img, bark, [lk.get('faces', []) for lk in looks] + [[lk['stump']['face']] for lk in looks if lk.get('stump')] + [p['faces'] for p in (pieces or {}).values()])
    L = ['# grown by grow.py', 'codes: [%d, %d, "%s"]' % (img.shape[1], img.shape[0], E.b64(img)),
         '%s: [%s]' % ('frond' if key in CONIFER else 'modules', ', '.join('%g' % round(float(x), 4) for x in place))]
    if key == 'birch': L += ['style: birch3', 'lift: 0.83', 'light: 0']
    elif key in HABIT or key == 'pine': L += ['style: %s3' % style_of(key), 'lift: 0.83', 'light: 0']
    if key == 'deadwood' or key in E.PALMS: L = [L[0], L[1]]
    L.append('bark: [%s]' % ', '.join(map(str, bark)))
    L += E.looks_block('looks', key, looks, places=places)
    if all(lk.get('stump') for lk in looks):
        L.append('stumps:')
        for lk in looks:
            st = lk['stump']; L += ['  - size: %.2f' % lk['size'], '    variant: %d' % lk['variant'], '    cut: %.3f' % (st['cut'] / E.TEX)]
            E._wood_lines(L, '    ', key, dict(st, faces=[st['face']]), places)
    if pieces:
        L.append('pieces:')
        for kind in ('log', 'fallen', 'broken'):
            if kind in pieces: L.append('  %s:' % kind); E._wood_lines(L, '    ', key, pieces[kind], places)
    if little: L += E.looks_block('young', key, little, 100)
    if saps: L += E.looks_block('sapling', key, saps, 200)
    open(os.path.join(where.folder(repo, key), 'volume.yaml'), 'w').write('\n'.join(L) + '\n')
    for lk in [*looks, *little, *saps]: print(key, lk['size'], lk['variant'], 'cards', len(lk['cards']), 'core', len(lk['core']), 'tubes', len(lk['tubes']), 'winter', len((lk.get('winter') or dict(tubes=[]))['tubes']), 'reach', [round(x) for x in lk['reach']])
if __name__ == '__main__':
    repo = os.path.abspath(sys.argv[1])
    for key in (sys.argv[2] if len(sys.argv) > 2 else 'oak,birch,spruce').split(','):
        codes, place = frond(key) if key in CONIFER else ((np.zeros((1, 100, 4), np.uint8), []) if key == 'deadwood' or key in E.PALMS else leaf_codes(key))
        tops = E.tops_of(repo, key)
        if key not in E.PALMS: MEASURES[key] = measures(key)
        if key in E.PALMS: PALM_NOW[key] = palm_now(key)
        if key == 'pine': E.BROADLEAF += ('pine',)       # its needles in sprays on cushions, laid as leaves are
        if key == 'willow': E.WILLOW = (); E.BROADLEAF += ('willow',)
        looks = []; broken = None
        for s in E.SIZES:
            for v in range(2):
                looks.append(look(key, s, v, tops))
                if tops and s == E.SIZES[1] and v == 0:
                    broken = E.palm_broken(key) if key in E.PALMS else WD.broken(key, None if key == 'deadwood' else ('fronds' if key in CONIFER else 'clumps'))
        pieces = dict(E.pieces_of(key)) if tops else {}
        if broken: pieces['broken'] = broken
        little = [young(key, v) for v in range(E.YOUNG_VARIANTS)] if key != 'deadwood' else []
        saps = [E.sapling_look(key, st, v, None) if key in CONIFER or key in E.PALMS else sapling(key, st, v)
                for st in range(E.SAPLING_STAGES) for v in range(E.YOUNG_VARIANTS)] if key != 'deadwood' else []
        write(repo, key, looks, codes, place, little, saps, pieces)
