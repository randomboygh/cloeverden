"""Step 4 of the pseudo-3D trees (library plan/design/trees-requirements.md), the broadleaf family's mockup round: the
linden, the birch, the poplar, the maple, the red maple, the apple, the cherry, the bird cherry, the rowan, the acacia,
the ceiba and the mangrove built as the approved oak (p3d_tubes.py oak_NN: p3d_ball.py's sixth round with its trunk,
limbs and roots as tubes, outline by the neighbours, short thick roots), each with a crown body of its own shape, and the
dead tree (deadwood) as its trunk and limbs alone.

What carries over from the oak as it is: the crown is a body in the world's volume with a random bumpy relief (Ball's
bumps), leaf clumps set over its surface by farthest-point sampling (a clump a flat drawing facing the camera at its
place), a dark core (the body x 0.92) lit as the body two steps under the leaves, depth per pixel, the light of every
leaf by the body's normal where the leaf lies (p3d_ball's 'mix' light with SM5: the smooth 'lin' steps, a leaf's own
random a quarter step at most, soft hearts +0.5 step where n . L > 0.75, half a step by the leaf's side of its clump),
the sun staying put in the world while the camera goes round, the tubes and their bark, the ground shadows.

What each species brings (species19.SPEC, the game's pictures now):
  body     the shape of its crown now (render7 / shapes24 SHAPES) taken whole into the true frame (no depth squash: a
           part's depth radius = its width radius): the linden an egg, the birch a tall ellipsoid, the poplar a column,
           the apple, the cherry and the mangrove a dome, the acacia a flat dome; the red maple, the bird cherry and
           the rowan share the oak's crown now ('lobed'), so they take the oak's approved body (one ball, the strong
           relief); the maple and the ceiba keep their caps apart ('lobed2'): a body of seven balls (Body: a union of
           Lumps) at the caps' places, each with a mild relief of its own. A Lump is p3d_ball.Ball with its height
           above and below its middle apart (ku, kd: an egg, a dome) and its section's exponent (p, pd: 2 an ellipse,
           more a flatter side: the poplar's column); with ku = kd = kh, p = 2 it is the Ball, bump for bump;
  relief   the oak's bumps (lobes, kb, sepb) with the amplitude each crown's look asks (AMP: the smooth crowns milder,
           the acacia's flat crown the oak's: milder it shows no bumps at all);
  leaves   its own leaf modules (module123's dots, round, blades; module_maple's maple leaves; their tints, the red
           maple's red ramp), set as much closer as the modules are smaller (tree123.RATIO: dmin and LEAF_R x ratio),
           lit by the oak's rule with the style's own rules of the game now: a leaf's side of its clump by
           module123.facing (a dot near the clump's middle has no side), the hearts its own H pixels (module5's: the
           body's inside), the maple's leaf outline half a step darker; the acacia's leaves three quarters of a step
           darker (DL: its flat top faces the sun all over and its ramp's light steps are pale yellow, so at the
           oak's rule it was a pale plate);
  trunk    its own trunk, limbs, feet, bark (the generator's tree of the species: export_pr1.build), the limbs grown into
           the body's parts; the dead tree's outline reaches its twigs (TWIG_OUTLINE_R: all its wood is seen, and a
           twig left plain melts into a pale haze; a twig a pixel or two wide is drawn in the outline's tone, as the
           game's picture now rings its twigs).
Sizes: each crown as wide as the game's picture now and its trunk seen under the crown as long as now (SIZE, measured
by p3d_meas.py on now_<key>_00), as the conifers' round did; the honest depth makes every crown taller on the screen than
the squashed picture (a round footprint W wide shows W tall).
Run from tools/art/trees/src:
  python3 <this> <out dir> [workers] [name,name,...]     -> <out>/<name>.npz
Jobs (NN 00 .. 47: the camera round the tree in steps of 7.5 degrees, the sun staying put in the world, as p3d_tubes.py's
oak_NN): <key>_NN (the 3D tree), now_<key>_NN (the game's picture of <key> now, turned by the same camera: the sheets'
«сейчас»; the game shows it at 45 degree steps), <key>_aNNN_00 (the relief at amplitude NNN/100: the round's question,
the smooth crowns mild or as strong as the oak's). Then p3d_scene8.py (the GIFs with the house), p3d_compose9.py (the
sheets), p3d_meas.py (sizes). Nothing is written into the repository."""
import sys, os, math, time, random
import numpy as np
sys.path.insert(0, '.')
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from multiprocessing import Pool

KEYS = ('linden', 'birch', 'poplar', 'maple', 'red_maple', 'apple', 'cherry', 'bird_cherry', 'rowan', 'acacia', 'ceiba',
        'mangrove', 'deadwood', 'pear', 'plum', 'hevea', 'mahogany')
OAKLIKE = ('red_maple', 'bird_cherry', 'rowan', 'plum')        # the oak's crown now ('lobed'): the oak's approved body


def lumps_of(key, form=None):
    """The crown's parts at the size of the shape now (px, crown k applied): (R, ku, kd, p, pd, x, y of the part's lowest
    base point, z) in the true frame; the ball of the oak-like crowns is sized by its width alone. (form: another body
    to try; none now: the acacia's flat puffs apart, tried 2026-11-29, read as its one flat dome does from above, with
    twice the clumps.)"""
    import species19 as SP
    ck = SP.SPEC[key][2]
    one = lambda R, ku, kd, p=2.0, pd=2.0: [(R * ck, ku, kd, p, pd, 0.0, 0.0, 0.0)]
    if key in OAKLIKE:
        return one(27.0, 0.6, 0.6)                       # p3d_ball HON: R0 27, kh 0.6
    if key == 'linden':                                  # 'egg': ellipsoid(17, 42), rx 36
        return one(36.0, 42.0 / 36.0, 17.0 / 36.0)
    if key == 'pear':                                    # an upright egg, narrower and taller than the linden's
        return one(30.0, 46.0 / 30.0, 16.0 / 30.0)
    if key == 'hevea':                                   # a slim egg high over its bare trunk
        return one(28.0, 44.0 / 28.0, 18.0 / 28.0)
    if key == 'mahogany':                                # a giant's dense round dome
        return one(40.0, 32.0 / 40.0, 14.0 / 40.0, 2.0, 2.4)
    if key == 'birch':                                   # 'ellipsoid': ellipsoid(42), rx 27
        return one(27.0, 42.0 / 27.0, 42.0 / 27.0)
    if key == 'poplar':                                  # 'column': r 22, 88 high, rounded top, the foot r 0.6
        return one(22.0, 50.0 / 22.0, 38.0 / 22.0, 2.6, 3.4)
    if key in ('apple', 'cherry', 'mangrove'):           # 'hemi': hemi(21), rx 40: a dome
        return one(40.0, 26.0 / 40.0, 12.0 / 40.0, 2.0, 2.6)
    if key == 'acacia':                                  # 'flat': hemi(6), rx 44: a flat dome
        return one(44.0, 10.0 / 44.0, 5.0 / 44.0, 2.0, 2.6)
    if key in ('maple', 'ceiba'):                        # 'lobed2_3d': seven caps apart (squashed z / 0.55)
        caps = ((17, 22, -6, -4, 22), (13, 17, 38, -2, 10), (10, 12, -42, -6, 8), (11, 15, -22, 13, -2),
                (9, 11, 22, 13, -6), (11, 15, -9, -17, 12), (8, 10, 20, -12, 38))
        out = []
        for hc, rx, x0, z0, y0 in caps:
            R = rx * ck
            out.append((R, 0.62, 0.42, 2.0, 2.0, x0 * ck, y0 * ck, z0 / 0.55 * ck))
        return out
    raise KeyError(key)


# the relief: the oak's bumps (p3d_ball HON: amp 1.10, kb 9, 7 lobes 55 degrees apart, 14 small ones); the crowns whose
# look now is smooth (an egg, a column, a dome) milder, the caps apart a little relief each
AMP = {'linden': 0.60, 'birch': 0.60, 'poplar': 0.45, 'apple': 0.75, 'cherry': 0.75, 'mangrove': 0.75, 'acacia': 1.10,
       'pear': 0.60, 'hevea': 0.70, 'mahogany': 0.70,
       'maple': 0.45, 'ceiba': 0.45}
LOBES = {'maple': 4, 'ceiba': 4, 'mahogany': 11}
SMALL = {'maple': 8, 'ceiba': 8}
SEPB = {'maple': 70.0, 'ceiba': 70.0, 'mahogany': 40.0}
DL = {'acacia': -0.75}    # leaves this many ramp steps off the oak's rule: the acacia's flat top faces the sun all over
                          # and its ramp's light steps are pale yellow (a pale plate at the oak's rule)

# each species as the game's picture now at size 1, camera 0 (p3d_meas.py on now_<key>_00): crown width (px) and the trunk
# seen under the crown (px); cy0: the crown body's lowest base point over the ground (px), set so that the 3D tree shows
# its trunk as long as now (calibrated on cal_<key>)
SIZE = {
    'linden': dict(width=86, seen=28, cy0=35.0), 'birch': dict(width=68, seen=29, cy0=25.0),
    'poplar': dict(width=69, seen=23, cy0=20.0), 'maple': dict(width=101, seen=30, cy0=44.0),
    'red_maple': dict(width=99, seen=16, cy0=31.0), 'apple': dict(width=93, seen=15, cy0=38.0),
    'cherry': dict(width=86, seen=20, cy0=41.0), 'bird_cherry': dict(width=86, seen=16, cy0=32.0),
    'rowan': dict(width=68, seen=21, cy0=33.0), 'acacia': dict(width=105, seen=32, cy0=69.0),
    'pear': dict(width=72, seen=24, cy0=40.0), 'plum': dict(width=74, seen=18, cy0=32.0),
    'hevea': dict(width=66, seen=42, cy0=56.0), 'mahogany': dict(width=122, seen=50, cy0=74.0),
    'ceiba': dict(width=120, seen=53, cy0=66.0), 'mangrove': dict(width=82, seen=19, cy0=42.0),
}


class Lump:
    """p3d_ball.Ball (one bumpy body: radius R across and deep, its relief rho(direction) = 1 + amp * bumps) with its
    height above its middle (ku R) and below it (kd R) apart, and its section's exponent above (p) and below (pd): the
    p-radius (rxz^p + |y|^p)^(1/p) of the unit frame, 2 an ellipse, more a flatter side. With ku = kd = kh, p = pd = 2
    and mid = (0, kh R, 0) it is Ball(R, kh, amp, seed, lobes, small, kb, sepb) to the bump."""
    def __init__(self, R, ku, kd, amp, seed, mid=(0.0, 0.0, 0.0), p=2.0, pd=2.0, lobes=7, small=14, kb=5.0, sepb=55.0):
        rng = random.Random(seed)
        self.R, self.ku, self.kd, self.amp, self.seed = float(R), float(ku), float(kd), float(amp), seed
        self.p, self.pd = float(p), float(pd)
        self.mid = np.array(mid, float)
        cs, ks, ws = [], [], []

        def pick(n, sep, kappa, w0, w1):
            out, tries = [], 0
            while len(out) < n and tries < 6000:
                tries += 1
                v = np.array([rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1)]); v /= np.linalg.norm(v)
                if v[1] < -0.35: continue                      # no bumps straight down
                if all(float(v @ c) < math.cos(math.radians(sep)) for c in out): out.append(v)
            for v in out:
                cs.append(v); ks.append(kappa); ws.append(rng.uniform(w0, w1))
        pick(lobes, sepb, kb, 0.6, 1.0)
        pick(small, 30, 14.0, 0.2, 0.45)
        self.c, self.k, self.w = np.array(cs).reshape(-1, 3), np.array(ks), np.array(ws)
        g = np.random.RandomState(7).normal(size=(4000, 3)); g /= np.linalg.norm(g, axis=1)[:, None]
        self.f0 = 0.0
        f = self._f(g)
        self.f0 = float(f.mean()) if len(self.w) else 0.0
        self.rmax = 1.0 + self.amp * (float(f.max()) - self.f0 if len(self.w) else 0.0) + 0.02

    def _f(self, u):
        if not len(self.w): return np.zeros(np.shape(u)[:-1])
        return (self.w * np.exp(self.k * (u @ self.c.T - 1.0))).sum(-1)

    def rho(self, u):
        return 1.0 + self.amp * (self._f(u) - self.f0)

    def _ry(self, up):
        return np.where(up, self.ku, self.kd) * self.R

    def coords(self, q):
        """(the p-radius, the unit direction) of points q (..., 3) in the lump's unit frame."""
        d = np.asarray(q, float) - self.mid
        s = np.stack([d[..., 0] / self.R, d[..., 1] / self._ry(d[..., 1] > 0), d[..., 2] / self.R], -1)
        e = np.linalg.norm(s, axis=-1)
        u = s / np.maximum(e, 1e-9)[..., None]
        if self.p == 2.0 and self.pd == 2.0:
            return e, u
        p = np.where(s[..., 1] > 0, self.p, self.pd)
        return (np.hypot(s[..., 0], s[..., 2]) ** p + np.abs(s[..., 1]) ** p) ** (1.0 / p), u

    def level(self, q):
        r, u = self.coords(q)
        return r / self.rho(u)

    def point(self, u):
        """The surface's points in unit directions u (..., 3) of the unit frame."""
        u = np.asarray(u, float)
        if self.p == 2.0 and self.pd == 2.0: n = np.ones(u.shape[:-1])
        else:
            p = np.where(u[..., 1] > 0, self.p, self.pd)
            n = (np.hypot(u[..., 0], u[..., 2]) ** p + np.abs(u[..., 1]) ** p) ** (1.0 / p)
        t = self.rho(u) / np.maximum(n, 1e-9)
        sc = np.stack([np.full(u.shape[:-1], self.R), self._ry(u[..., 1] > 0), np.full(u.shape[:-1], self.R)], -1)
        return self.mid + sc * u * t[..., None]

    def inside_true(self, q, k=1.0, lim=1.0):
        r, u = self.coords(q)
        sl = np.sqrt(np.broadcast_to(np.asarray(lim, float), r.shape))
        out = np.zeros(r.shape, bool)
        cand = r < k * self.rmax * sl
        if cand.any():
            out[cand] = r[cand] < k * self.rho(u[cand]) * sl[cand]
        return out

    def normals(self, P):
        """The outward normal of the surface through each point's ray (the level is of degree 1 along a ray from the
        middle, so its gradient is the same all along it)."""
        e = 0.6
        P = np.asarray(P, float)
        g = np.stack([self.level(P + d) - self.level(P - d) for d in (np.array([e, 0, 0]), np.array([0, e, 0]),
                                                                       np.array([0, 0, e]))], -1)
        return g / np.maximum(np.linalg.norm(g, axis=-1), 1e-9)[..., None]

    def lo_hi(self):
        return self.mid[1] - self.kd * self.R * self.rmax, self.mid[1] + self.ku * self.R * self.rmax


class Body:
    """The crown's body: one Lump, or the union of several (the caps apart); p3d_ball.Ball's interface for the job."""
    def __init__(self, lumps):
        self.lumps = lumps

    def _levels(self, q):
        return np.stack([l.level(q) for l in self.lumps], 0)

    def level(self, q):
        return self._levels(q).min(0)

    def inside_true(self, x, y, z, k=1.0, lim=1.0):
        x, y, z = np.broadcast_arrays(np.asarray(x, float), np.asarray(y, float), np.asarray(z, float))
        q = np.stack([x, y, z], -1)
        out = np.zeros(x.shape, bool)
        for l in self.lumps: out |= l.inside_true(q, k, lim)
        return out

    def normals(self, P):
        P = np.asarray(P, float)
        if len(self.lumps) == 1: return self.lumps[0].normals(P)
        w = self._levels(P).argmin(0)
        out = np.zeros(P.shape)
        for i, l in enumerate(self.lumps):
            m = w == i
            if m.any(): out[m] = l.normals(P[m])
        return out

    def normal(self, q):
        return self.normals(np.asarray(q, float)[None, :])[0]

    def yrange(self):
        lh = [l.lo_hi() for l in self.lumps]
        return min(a for a, b in lh), max(b for a, b in lh)

    def place(self, dmin, seed, down=-0.8, turn=10.0):
        """p3d_ball.Ball.place over the union: each lump's surface points at random (9000 directions, none straight
        down), those inside another lump left out, then the farthest point from those taken until none is farther than
        dmin (a sharp edge's two faces count `turn` px apart per unit of normal). One lump: Ball.place to the point."""
        rs = np.random.RandomState(seed * 977 + 5)
        Ps, Ns = [], []
        for i, l in enumerate(self.lumps):
            v = rs.normal(size=(9000, 3)); v /= np.linalg.norm(v, axis=1)[:, None]
            v = v[v[:, 1] > down]
            P = l.point(v)
            keep = np.ones(len(P), bool)
            for j, o in enumerate(self.lumps):
                if j != i: keep &= o.level(P) >= 1.0
            P = P[keep]
            Ps.append(P); Ns.append(l.normals(P))
        P = np.concatenate(Ps); N = np.concatenate(Ns)
        F = np.concatenate([P, turn * N], 1)
        i = int(rs.randint(len(P)))
        chosen = [i]
        dist = np.linalg.norm(F - F[i], axis=1)
        while True:
            i = int(dist.argmax())
            if dist[i] < dmin: break
            chosen.append(i); dist = np.minimum(dist, np.linalg.norm(F - F[i], axis=1))
        return [(P[i], N[i]) for i in chosen]

    def parts(self, R_, zsq):
        """The body as the generator's crown parts (render7.Part: the lumps' ellipsoids, depth squashed by zsq): the
        limbs grow into them (shapes24.skeleton24 feeds each part of a many-part crown)."""
        out = []
        for l in self.lumps:
            lo = l.mid[1] - l.kd * l.R
            out.append(R_.Part(R_.ellipsoid(l.kd * l.R, l.ku * l.R), l.R, zsq * l.R, x0=float(l.mid[0]), y0=float(lo),
                               z0=float(l.mid[2]) * zsq))
        return out


def make_body(key, seed, f, amp=None, form=None):
    """The body of `key` at f x the size of its shape now, its lowest base point at y = 0, its axis at x = z = 0."""
    lumps = []
    kf = key + ':' + form if form else key
    parts = lumps_of(key, form)
    for i, (R, ku, kd, p, pd, x, y, z) in enumerate(parts):
        many = len(parts) > 1
        kw = dict(lobes=LOBES.get(kf, 7), small=SMALL.get(kf, 14), kb=9.0, sepb=SEPB.get(kf, 55.0))
        amp = AMP.get(kf, 1.10) if amp is None else amp
        R *= f
        lumps.append(Lump(R, ku, kd, amp, seed * 31 + i if many else seed, mid=(x * f, y * f + kd * R, z * f), p=p, pd=pd,
                          **kw))
    if len(lumps) > 1:              # the caps' middle over the trunk, the lowest base point at 0
        lo = min(l.mid[1] - l.kd * l.R for l in lumps)
        xs = [l.mid[0] for l in lumps]; zs = [l.mid[2] for l in lumps]
        c = np.array([(min(xs) + max(xs)) / 2, lo, (min(zs) + max(zs)) / 2])
        for l in lumps: l.mid = l.mid - c
    return Body(lumps)


def sized_body(key, seed, width, dmin, leaf_r, amp=None, form=None):
    """p3d_ball.sized for any body: scaled so that its clumps with their leaves are `width` px across at turn 0."""
    f = 1.0
    for _ in range(4):
        body = make_body(key, seed, f, amp, form)
        mods = body.place(dmin, seed)
        xs = [p[0] for p, n in mods]
        w = max(xs) - min(xs) + 2 * leaf_r
        if abs(w - width) < 1.0: break
        f *= (width - 2 * leaf_r) / (w - 2 * leaf_r)
    return body, mods, f


OUTLINE_R = 1.25           # tree_volume.gdshader: a tube this thick (radius, px) or more has the outline
OUTLINE_TONE = 1.5         # the outline's bark step on the lit side (the user, 2026-11-29: not near black)
OUTLINE_DOWN = 0.7071      # a rim whose normal points down on the screen within this (the cosine) is the wood's bottom
TWIG_OUTLINE_R = 0.5       # the bare tree's outline reaches its twigs too (all its wood is seen): a twig a pixel or two
                           # wide is drawn in the outline's tone, as the game's picture now rings them


def game_wood(layers, near, tid, L, outline_r=None):
    """The wood's bark steps as the game draws them (tree_volume.gdshader, the user's picks of step 2): the bark with
    its halftones (p3d_tubes.look_layer, bark_look), and ONE outline round all the wood together, on its last pixel (the
    game draws every tube a pixel thinner and the outline where no tube is): none inside (a limb over the trunk, a root
    at its foot), none at the wood's bottom (a rim turned down on the screen), none where a tube goes into the ground,
    none round a tube thinner than OUTLINE_R; in the bark's tone OUTLINE_TONE, darker by the light's band as the bark
    is (n + toward the camera against the sun: 0 / -1 / -2), so a dark side is never ringed with a lighter line."""
    import p3d_tubes as PT
    H, W = near.shape
    step, _ = PT.wood_look(layers, near, tid, '-', 0)            # the bark and its halftones, no outline
    U = np.zeros((H, W), bool)                                   # the tubes, under the ground too
    N = np.zeros((H, W, 3)); rr = np.zeros((H, W))
    for j, (tb, lay) in enumerate(layers):
        y0, x0, h, w = lay['y0'], lay['x0'], lay['h'], lay['w']
        U[y0:y0 + h, x0:x0 + w] |= lay['cov']
        win = tid[y0:y0 + h, x0:x0 + w] == j
        N[y0:y0 + h, x0:x0 + w][win] = lay['N'][win]; rr[y0:y0 + h, x0:x0 + w][win] = lay['r'][win]
    inner = U.copy()
    pu = np.pad(U, 1)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        inner &= pu[1 + dy:1 + dy + H, 1 + dx:1 + dx + W]
    rim = (tid >= 0) & ~inner & (rr >= (OUTLINE_R if outline_r is None else outline_r))
    sx, sy = N[..., 0], N[..., 2] - N[..., 1]                    # the normal on the screen (y down)
    bottom = sy >= OUTLINE_DOWN * np.hypot(sx, sy)
    to = np.array([0.0, 1.0, 1.0]) / math.sqrt(2.0)
    nt = N + to
    d = (nt @ L) / np.maximum(np.linalg.norm(nt, axis=-1), 1e-9)
    band = np.where(d > -0.05, 0.0, np.where(d > -0.36, -1.0, -2.0))
    line = rim & ~bottom
    step[line] = np.clip(OUTLINE_TONE + band[line], 0.0, 3.0)
    return step


def leaf_style(key):
    import species19 as SP
    return 'maple' if key in ('maple', 'red_maple') else SP.SPEC[key][5]


def sun_world(o):
    import export_pr1 as E, render7 as R
    deg = float(o.get('deg', 0))
    L = R.norm(E.sun_at(o.get('sun', 0.40)))
    a_w = math.radians(deg)
    return np.array([math.cos(a_w) * L[0] - math.sin(a_w) * L[2], L[1], math.sin(a_w) * L[0] + math.cos(a_w) * L[2]])


def crown_tree(o):
    """p3d_tubes.oak for any broadleaf species: its body (make_body), its clumps of its own leaves lit by the oak's rule,
    the dark core, its trunk, limbs and roots as tubes."""
    import p3d_ball as PB, p3d_tubes as PT
    import export_pr1 as E, feet25 as F
    F.install()
    import turn24 as TU, all23 as A, render7 as R, species19 as SP, module5 as M, render16 as G
    import module123 as MM, tree123 as TT, module_maple  # noqa: F401 (the maple style)
    key = o['tree']
    zs = 1.0; deg = float(o.get('deg', 0)); seed = o.get('seed', 1)
    style = leaf_style(key)
    ratio = TT.RATIO.get(style, 1.0) if style != '122' else 1.0
    leaf_r = PB.LEAF_R * ratio
    width = o.get('width', SIZE.get(key, {}).get('width', 100.0))
    form = o.get('form')
    body, mods, fk = sized_body(key, seed, width, o.get('dmin', 11.0) * ratio, leaf_r, o.get('amp'), form)
    cy0 = o.get('cy0', SIZE.get(key + (':' + form if form else ''), SIZE.get(key, {})).get('cy0', 40.0))
    shape = 'p3d:%s:%d:%.1f' % (key, seed, cy0)
    R.SHAPES[shape] = dict(label='тело', parts=body.parts(R, PB.ZSQ), cy=cy0, cut=0)
    spec = SP.SPEC[key]
    SP.SPEC[key] = (spec[0], shape, 1.0, 1.0) + tuple(spec[4:])
    import look24 as LK_
    LK_.W, LK_.H = o.get('canvas', (560, 780)); A.MARGIN = o.get('margin', 246)
    t = E.build(key, 1.0, 0, lower=False)
    style_mods = MM.modules(style) if 'style' in t.mods[0][2] else R.MODS
    snap = TU.snapshot(t)
    def inside_app(x, y, z, k=1.0, lim=1.0):
        return body.inside_true(x, y, np.asarray(z, float) / PB.ZSQ, k, lim)
    def to_app(p, n):
        v = np.array([n[0], n[1], n[2] / PB.ZSQ])
        return np.array([p[0], p[1], p[2] * PB.ZSQ]), v / np.linalg.norm(v)
    snap['inside'] = inside_app
    snap['mods'] = [to_app(p, n) + (style_mods[(i * 5 + seed) % len(style_mods)],) for i, (p, n) in enumerate(mods)]
    snap['groups'] = [(None, 0)] * len(mods)
    pos0 = TU.maps(0, TU.ZSQ, 1.0, deg=0.0)[0]                   # the approved frame -> the tree's own true frame
    limbs0 = [TU.XLimb(lb, pos0) for lb in snap['limbs']]
    TU.turn(t, 0, snap, zs_out=zs, deg=deg)
    lo, hi = body.yrange()
    t.yrange = lambda: (lo, hi)
    L = sun_world(o)
    a0_ = math.radians(deg)
    Lt = np.array([math.cos(a0_) * L[0] + math.sin(a0_) * L[2], L[1], -math.sin(a0_) * L[0] + math.cos(a0_) * L[2]])
    t.L = L; t.light2 = R.norm((L[0], L[2] - L[1])); t._tones = {}
    H, W = t.H, t.W
    # the dark core: its nearness (the crown's frame, as p3d_ball; + cy is the tree's frame)
    Yg, Xg = np.mgrid[0:H, 0:W]
    sxg = (Xg - t.ox).astype(float); syg = (Yg - t.oy + t.cy).astype(float)
    ckey = np.full((H, W), -1e9); ytop = np.zeros((H, W))
    rxz = max(math.hypot(l.mid[0], l.mid[2]) + l.R * l.rmax for l in body.lumps) + 8.0     # the body's reach round
    xa, xb = max(0, int(t.ox - rxz)), min(W, int(t.ox + rxz) + 1)                        # its axis: only that box
    ya, yb = max(0, int(t.oy - t.cy - rxz - hi) - 1), min(H, int(t.oy - t.cy + rxz - lo) + 2)
    sxb, syb, ckb, ytb = sxg[ya:yb, xa:xb], syg[ya:yb, xa:xb], ckey[ya:yb, xa:xb], ytop[ya:yb, xa:xb]
    for y in np.arange(lo, hi + 0.5, 0.5):
        m = t.inside(sxb, y, syb + y, k=0.92)
        ckb[m] = y + (syb[m] + y) / zs
        ytb[m] = y
    core = ckey > -1e8
    cy = float(t.cy)
    S = M.S
    a_ = math.radians(deg); ca, sa = math.cos(a_), math.sin(a_)
    bx = TU.G.BX
    def tree_frame(q):
        x, z = q[0] - bx, q[2]
        return np.array([bx + ca * x + sa * z, q[1], -sa * x + ca * z])
    jd = o.get('jd', 0.05); jts = o.get('jts', (-0.25, 0.0, 0.0, 0.25))
    fn = PB.lin
    side_k, dh, heart_add = o.get('side', 0.5), o.get('dh', 0.75), o.get('heart_add', 0.5)
    dl = o.get('dl', DL.get(key, 0.0))
    lift, lift_wood = PB.LIFT * ratio, PT.LIFT_WOOD * ratio
    clumps = []
    for j, (p, n, mod) in enumerate(t.mods):
        key_ = float(p[1] + p[2] / zs)
        q = tree_frame(np.array([p[0], p[1], p[2] / zs]))
        rng = random.Random(seed * 100003 + int(round(q[0] * 7 + q[1] * 131 + q[2] * 1009)))
        sx, sy = t.proj(p)
        cx = S - 1 - M.C[0] if mod['flip'] else M.C[0]
        X0 = int(round(sx)) - cx; Y0 = int(round(sy)) - M.C[1]
        tone = np.full((S, S), -9.0)
        dm = float(body.normal(q) @ Lt)
        tone[R.DISC[mod['flip']]] = max(1.0, round(fn(dm) + dl - 1.0))
        lf, role = mod['leaf'], mod['role']
        styled = 'style' in mod
        for k in np.unique(lf[lf >= 0]):
            mm = lf == k
            ys, xs = np.nonzero(mm)
            dx, dy = xs.mean() - cx, ys.mean() - M.C[1]
            ql = q + np.array([ca * dx + sa * 0.5 * dy, -0.5 * dy, -sa * dx + ca * 0.5 * dy])
            d = float(body.normal(ql) @ Lt)
            b = fn(d + rng.uniform(-jd, jd)) + rng.choice(jts) + dl
            if styled:                  # the style's side of its clump (a dot near the middle has none)
                f = MM.facing(mod, k, t.light2)
            else:
                f = math.cos(mod['ang'][k]) * t.light2[0] + math.sin(mod['ang'][k]) * t.light2[1]
                if mod['top'][k]: f = max(f, 0.5)
            b += side_k * (1 if f > 0.2 else (0 if f > -0.5 else -1))
            b = round(b * 4) / 4.0
            rl = role[mm]
            if styled:
                body_px = (rl == MM.BODY) | (rl == MM.HEART); heart = rl == MM.HEART
            else:
                body_px = rl == M.BODY; heart = body_px & (mod['depth'][mm] >= 1)
            tk = np.where(body_px, b, b - 1.0)
            if styled and mod['style'] == 'maple':
                tk = np.where(rl == MM.OUT, tk - module_maple.OUT_EXTRA, tk)
            if d > dh:
                tk = np.where(heart, min(6.0, b + heart_add), tk)
            tone[mm] = tk
        ys, xs = np.nonzero(tone > -9)
        Y, X = ys + Y0, xs + X0
        ok = (Y >= 0) & (Y < H) & (X >= 0) & (X < W)
        clumps.append((key_, Y[ok], X[ok], np.clip(tone[ys[ok], xs[ok]], 1.0, len(t.ramp) - 1)))
    # the core's colours (lit as the body, two steps under the leaves)
    ys_, xs_ = np.nonzero(core)
    yt = ytop[ys_, xs_]
    Pc = np.stack([sxg[ys_, xs_], yt, (syg[ys_, xs_] + yt) / zs], 1)
    Pt = Pc.copy(); xx_ = Pc[:, 0] - bx
    Pt[:, 0] = bx + ca * xx_ + sa * Pc[:, 2]; Pt[:, 2] = -sa * xx_ + ca * Pc[:, 2]
    dc = body.normals(Pt) @ Lt
    st = np.full(len(dc), 2.0)
    for lim, b_ in reversed(PB.BANDS): st = np.where(dc > lim, b_, st)
    core_col = np.zeros((H, W, 3), np.uint8)
    core_col[ys_, xs_] = t.colour(np.clip(st - 2.0, 1.0, 3.0))
    front = np.where(core, ckey + cy, -1e18)
    for key_, Y, X, c in clumps:
        np.maximum.at(front, (Y, X), key_ + cy + lift_wood)
    tubes = PT.build_tubes(t, limbs0, getattr(t, 'base', '122'), o.get('roots', 'short'))
    tv, layers, wnear, tid = PT.wood_render(tubes, deg, bx, t.ox, t.oy, H, W, L, t._crown_shade_px, front)
    gsh = PT.ground_shadow_tubes(tv, L, t.ox, t.oy, H, W) | PT.crown_shadow(t)
    step = game_wood(layers, wnear, tid, L)
    img = np.zeros((H, W, 3), np.uint8); img[:] = PT.KEY_G
    img[gsh] = PT.KEY_S
    near = np.full((H, W), -1e18)
    wm = step >= 0
    img[wm] = PT.bark_colour(t.bark, step[wm]); near[wm] = wnear[wm]
    zwood = near.copy()
    cm = core & (ckey + cy > zwood)
    img[cm] = core_col[cm]; near[cm] = ckey[cm] + cy
    zbuf = np.full((H, W), -1e9)
    zcore = np.where(core, ckey, -1e9)
    leaf = np.zeros((H, W), bool)
    for key_, Y, X, c in clumps:
        vis = (key_ >= zbuf[Y, X]) & (key_ + lift >= zcore[Y, X]) & (key_ + cy + lift_wood >= zwood[Y, X])
        Yv, Xv, cv = Y[vis], X[vis], c[vis]
        img[Yv, Xv] = t.colour(cv); zbuf[Yv, Xv] = key_; leaf[Yv, Xv] = True; near[Yv, Xv] = key_ + cy
    return dict(img=img, near=near, crown=leaf | cm, ox=t.ox, oy=t.oy, cy=cy, core=core, wood=tid >= 0,
                ntubes=len(tubes), nmods=len(mods), fk=fk, R=[l.R for l in body.lumps])


def bare_tree(o):
    """The dead tree: the generator's tree (no crown) with its trunk, limbs, twigs and roots as tubes."""
    import p3d_tubes as PT
    import export_pr1 as E, feet25 as F
    F.install()
    import turn24 as TU, all23 as A, render7 as R, render16 as G
    import look24 as LK_
    LK_.W, LK_.H = o.get('canvas', (560, 780)); A.MARGIN = o.get('margin', 246)
    deg = float(o.get('deg', 0))
    t = E.build(o['tree'], 1.0, 0)
    snap = TU.snapshot(t)
    pos0 = TU.maps(0, TU.ZSQ, 1.0, deg=0.0)[0]
    limbs0 = [TU.XLimb(lb, pos0) for lb in snap['limbs']]
    TU.turn(t, 0, snap, zs_out=1.0, deg=deg)
    L = sun_world(o)
    t.L = L
    H, W = t.H, t.W
    tubes = PT.build_tubes(t, limbs0, getattr(t, 'base', '122'), o.get('roots', 'short'))
    tv, layers, wnear, tid = PT.wood_render(tubes, deg, G.BX, t.ox, t.oy, H, W, L, None, None)
    gsh = PT.ground_shadow_tubes(tv, L, t.ox, t.oy, H, W)
    step = game_wood(layers, wnear, tid, L, o.get('outline_r', TWIG_OUTLINE_R))
    img = np.zeros((H, W, 3), np.uint8); img[:] = PT.KEY_G
    img[gsh] = PT.KEY_S
    near = np.full((H, W), -1e18)
    wm = step >= 0
    img[wm] = PT.bark_colour(t.bark, step[wm]); near[wm] = wnear[wm]
    return dict(img=img, near=near, crown=np.zeros((H, W), bool), ox=t.ox, oy=t.oy, cy=float(t.cy),
                core=np.zeros((H, W), bool), wood=tid >= 0, ntubes=len(tubes), nmods=0, fk=1.0, R=[])


def now_tree(o):
    """The game's picture of the species now (export_pr1.build: the round-24 tree, its crown lowered as exported), turned
    by the camera as turn24 turns it (its depth squashed as approved), lit by the sun of the world."""
    import export_pr1 as E, feet25 as F
    F.install()
    import turn24 as TU, all23 as A, render7 as R, outline23 as O
    import look24 as LK_
    LK_.W, LK_.H = o.get('canvas', (560, 780)); A.MARGIN = o.get('margin', 246)
    key = o['tree']
    t = E.build(key, 1.0, 0)
    snap = TU.snapshot(t)
    TU.turn(t, 0, snap, deg=float(o.get('deg', 0)))
    L = sun_world(o)
    t.L = L; t.light2 = R.norm((L[0], L[2] - L[1])); t._tones = {}
    for a_ in ('_cover', '_shadow_cache'):
        if hasattr(t, a_): setattr(t, a_, None)
    img = t.render(ground=A.KEY_G, shade=A.KEY_S)
    O.outline(img, key)
    crown = getattr(t, 'crown', True)
    leaf = np.zeros((t.H, t.W), bool)
    if crown:
        for p, n, mod in t.mods:
            Y, X, _ = t.module_pixels(p, n, mod)
            leaf[Y, X] = True
    core = t.core() if crown else np.zeros((t.H, t.W), bool)
    return dict(img=img, near=np.zeros((t.H, t.W), np.float32), crown=leaf | core, ox=t.ox, oy=t.oy, cy=float(t.cy),
                core=core, wood=np.zeros((t.H, t.W), bool), ntubes=0, nmods=len(t.mods) if crown else 0, fk=1.0, R=[])


def job(a):
    out, name, o = a
    path = os.path.join(out, name + '.npz')
    if os.path.exists(path): return name, 0.0
    t0 = time.time()
    if name.startswith('now_'): r = now_tree(o)
    elif o['tree'] == 'deadwood': r = bare_tree(o)
    else: r = crown_tree(o)
    np.savez_compressed(path, img_n=r['img'], near_n=r['near'].astype(np.float32), crown_n=r['crown'], ox=r['ox'],
                        oy=r['oy'], cy=r['cy'], core=r['core'], wood=r['wood'], ntubes=r['ntubes'], nmods=r['nmods'],
                        fk=r['fk'], R=np.array(r['R'], float))
    return name, round(time.time() - t0, 1), r['nmods']


def jobs():
    J = {}
    base = dict(sun=0.40, world_sun=True, canvas=(560, 780), margin=246)
    for key in KEYS:
        for i in range(48):
            J['%s_%02d' % (key, i)] = dict(base, tree=key, deg=7.5 * i)
            J['now_%s_%02d' % (key, i)] = dict(base, tree=key, deg=7.5 * i)
        for a in (0.3, 0.45, 0.6, 0.75, 0.9, 1.1):       # tries: the relief's strength
            J['%s_a%03d_00' % (key, round(a * 100))] = dict(base, tree=key, deg=0.0, amp=a)
    return J


if __name__ == '__main__':
    out = sys.argv[1]
    nw = int(sys.argv[2]) if len(sys.argv) > 2 else 4
    only = sys.argv[3].split(',') if len(sys.argv) > 3 else None
    os.makedirs(out, exist_ok=True)
    J = jobs()
    todo = [(out, n, J[n]) for n in only] if only else [(out, n, o) for n, o in J.items()]     # in the order named
    if nw <= 1:
        for a in todo: print(*job(a), flush=True)
    else:
        with Pool(nw, maxtasksperchild=1) as p:      # the generator's modules keep state: a fresh worker a job
            for r in p.imap_unordered(job, todo):
                print(*r, flush=True)
