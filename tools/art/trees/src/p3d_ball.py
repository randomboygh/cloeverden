"""An oak whose crown is ONE body instead of six caps: an ellipsoid (a ball squashed by height) with a random bumpy
relief and leaf clumps set at random over it, each on its true place: what hides what is decided by a depth buffer (a
clump is a card facing the view ray), the dark core is the same body a little smaller. zs = 1 draws it as the game's
camera sees a true body (screen = x, z - y), zs = 0.55 with the approved depth squash. Light, by `light`:
  'body'  (the default) every leaf by the body's own normal where the leaf lies, plus the leaf's own random; the leaf
          drawings carry no tones of their own; the core is lit the same way, two steps darker;
  'clump' the approved rule: a step per clump, light and dark leaves inside it;
  'mix'   'body' plus half a step by the leaf's side of its own clump.
The trunk, limbs, bark, ground shadow and the leaf drawings are the approved generator's. The second round (JOBS2, run
only when named): no squash, sharper and higher lobes (kb, amp), the 'mix' light, three sizes; the third round (low*):
the crown lowered (hc = the height of its middle) to the approved oak's level and a little lower; the fourth round
(l4*, gif00 .. gif47): a smoother light (fn 'lin', a leaf's own random a quarter step, side, heart_add), deg = the
tree's turn with the sun staying put on the screen; the fifth round (gifb00 .. gifb47): with soft hearts (SM5); the
sixth round (gifc00 .. gifc47): world_sun = the sun stays put in the world (it turns by deg in the view), canvas, margin.
Run from tools/art/trees/src:  python3 <this> <out dir> [workers] [name,name,...]
Each job writes <out>/<name>.npz. Nothing is written into the repository."""
import sys, os, math, time, random
import numpy as np
sys.path.insert(0, '.')
from multiprocessing import Pool

KEY = 'oak'
ZSQ = 0.55          # the approved frame's depth squash (turn24.ZSQ)
LEAF_R = 11.0       # how far a clump's leaves reach past its middle (px), for sizing the crown
LIFT = 13.0         # a clump's reach toward the camera over the core, in nearness (y + z) px: about 9 px along the view ray


class Ball:
    """The crown's body in the tree's own frame (x right, y up from the body's lowest point, z toward the viewer of
    side 0, all true px): radius R across and deep, kh * R up and down, times rho(direction) = 1 + amp * bumps."""
    def __init__(self, R, kh, amp, seed, lobes=7, small=14, kb=5.0, sepb=55.0):
        rng = random.Random(seed)
        self.R, self.kh, self.amp, self.seed = float(R), float(kh), float(amp), seed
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
        pick(lobes, sepb, kb, 0.6, 1.0)         # big bumps (kb 5: about 30 degrees across at half height, 9: 22): the crown's lobes
        pick(small, 30, 14.0, 0.2, 0.45)        # small ones over them
        self.c, self.k, self.w = np.array(cs), np.array(ks), np.array(ws)
        g = np.random.RandomState(7).normal(size=(4000, 3)); g /= np.linalg.norm(g, axis=1)[:, None]
        self.f0 = 0.0
        f = self._f(g)
        self.f0 = float(f.mean())
        self.rmax = 1.0 + self.amp * float(f.max() - self.f0) + 0.02
        self.rmin = 1.0 + self.amp * float(f.min() - self.f0)
        self.mid = np.array([0.0, self.kh * self.R, 0.0])
        self.sc = np.array([self.R, self.kh * self.R, self.R])

    def _f(self, u):
        return (self.w * np.exp(self.k * (u @ self.c.T - 1.0))).sum(-1)

    def rho(self, u):
        return 1.0 + self.amp * (self._f(u) - self.f0)

    def point(self, u):
        return self.mid + self.rho(u)[..., None] * self.sc * u if np.ndim(u) > 1 else self.mid + float(self.rho(u)) * self.sc * u

    def level(self, q):
        """< 1 inside, 1 on the surface (q: (..., 3) points)."""
        s = (np.asarray(q, float) - self.mid) / self.sc
        r = np.linalg.norm(s, axis=-1)
        u = s / np.maximum(r, 1e-9)[..., None]
        return r / self.rho(u)

    def normal(self, q):
        """The surface's outward normal at the point of the surface under (or over) q."""
        s = (np.asarray(q, float) - self.mid) / self.sc
        u = s / max(1e-9, float(np.linalg.norm(s)))
        p = self.point(u)
        e = 0.6
        g = np.array([float(self.level(p + d) - self.level(p - d)) for d in (np.array([e, 0, 0]), np.array([0, e, 0]), np.array([0, 0, e]))])
        return g / max(1e-9, float(np.linalg.norm(g)))

    def inside_true(self, x, y, z, k=1.0, lim=1.0):
        x, y, z = np.broadcast_arrays(np.asarray(x, float), np.asarray(y, float), np.asarray(z, float))
        s = np.stack([(x - self.mid[0]) / self.sc[0], (y - self.mid[1]) / self.sc[1], (z - self.mid[2]) / self.sc[2]], -1)
        r2 = (s ** 2).sum(-1)
        limb = np.broadcast_to(np.asarray(lim, float), r2.shape)
        out = np.zeros(r2.shape, bool)
        cand = r2 < (k * self.rmax) ** 2 * limb
        if cand.any():
            sc_ = s[cand]; rc = np.sqrt(r2[cand])
            u = sc_ / np.maximum(rc, 1e-9)[:, None]
            out[cand] = r2[cand] < (k * self.rho(u)) ** 2 * limb[cand]
        return out

    def normals(self, P):
        """normal() for many surface points at once."""
        e = 0.6
        g = np.stack([self.level(P + d) - self.level(P - d) for d in (np.array([e, 0, 0]), np.array([0, e, 0]), np.array([0, 0, e]))], -1)
        return g / np.maximum(np.linalg.norm(g, axis=-1), 1e-9)[:, None]

    def place(self, dmin, seed, down=-0.8, turn=10.0):
        """Clumps at random over the surface, evenly: of many random points the one farthest from those taken is taken
        next, until none is farther than dmin (two faces of a sharp edge count `turn` px apart per unit of normal)."""
        rs = np.random.RandomState(seed * 977 + 5)
        v = rs.normal(size=(9000, 3)); v /= np.linalg.norm(v, axis=1)[:, None]
        v = v[v[:, 1] > down]
        P = self.mid + self.rho(v)[:, None] * self.sc * v
        N = self.normals(P)
        F = np.concatenate([P, turn * N], 1)
        i = int(rs.randint(len(P)))
        chosen = [i]
        dist = np.linalg.norm(F - F[i], axis=1)
        while True:
            i = int(dist.argmax())
            if dist[i] < dmin: break
            chosen.append(i); dist = np.minimum(dist, np.linalg.norm(F - F[i], axis=1))
        return [(P[i], N[i]) for i in chosen]


def sized(R0, kh, amp, seed, width, dmin, **kw):
    """The ball and its clumps, its radius set so that the crown with its leaves is `width` px across."""
    R = R0
    for _ in range(3):
        b = Ball(R, kh, amp, seed, **kw)
        mods = b.place(dmin, seed)
        xs = [p[0] for p, n in mods]
        w = max(xs) - min(xs) + 2 * LEAF_R
        if abs(w - width) < 1.0: break
        R *= (width - 2 * LEAF_R) / (w - 2 * LEAF_R)
    return b, mods


# body steps of the 7-colour leaf ramp by a leaf's facing to the sun d = n . L (+ the leaf's own random)
BANDS = ((0.62, 5.0), (0.30, 4.0), (0.0, 3.0), (-0.35, 2.0))


def band(d):
    for lim, b in BANDS:
        if d > lim: return b
    return 2.0


def smooth(d):
    """An even fall from the lit step 5 (facing the sun) to the shade step 2 (turned away)."""
    return float(np.clip(2.0 + 3.0 * (d + 0.35) / 1.2, 2.0, 5.0))


def lin(d):
    """The bands' steps at the middles of their bands (2 at -0.175, 3 at 0.15, 4 at 0.46, 5 at 0.81), joined by straight
    lines: as light as the bands on the whole, with no edges between them."""
    return float(np.interp(d, (-0.175, 0.15, 0.46, 0.81), (2.0, 3.0, 4.0, 5.0)))


def job(a):
    out, name, o = a
    path = os.path.join(out, name + '.npz')
    if os.path.exists(path): return name, 0.0
    t0 = time.time()
    import export_pr1 as E, feet25 as F
    F.install()
    import turn24 as TU, all23 as A, outline23 as O, render7 as R, species19 as SP, module5 as M
    zs = o.get('zs', 1.0); deg = float(o.get('deg', 0)); seed = o.get('seed', 1)
    body, mods = sized(o.get('R0', 45.0), o['kh'], o.get('amp', 0.28), seed, o.get('width', 113.0), o.get('dmin', 13.0),
                       **{k: o[k] for k in ('lobes', 'small', 'kb', 'sepb') if k in o})
    hc = o['hc']                                     # the height of the crown's middle over the ground
    cy0 = hc - body.kh * body.R
    shape = 'ball:%.2f:%.3f:%.1f' % (body.R, body.kh, cy0)
    R.SHAPES[shape] = dict(label='шар', parts=[R.Part(R.ellipsoid(body.kh * body.R), body.R, ZSQ * body.R)], cy=cy0, cut=0)
    spec = SP.SPEC[KEY]
    SP.SPEC[KEY] = (spec[0], shape, 1.0, 1.0) + tuple(spec[4:])
    import look24 as LK_
    LK_.W, LK_.H = o.get('canvas', (440, 600)); A.MARGIN = o.get('margin', 66)    # pool workers are reused: every job
    t = E.build(KEY, 1.0, 0, lower=False)
    snap = TU.snapshot(t)
    # the crown of the snapshot (the approved frame: z squashed by ZSQ) replaced by the ball and its clumps
    def inside_app(x, y, z, k=1.0, lim=1.0):
        return body.inside_true(x, y, np.asarray(z, float) / ZSQ, k, lim)
    def to_app(p, n):
        v = np.array([n[0], n[1], n[2] / ZSQ])
        return np.array([p[0], p[1], p[2] * ZSQ]), v / np.linalg.norm(v)
    snap['inside'] = inside_app
    snap['mods'] = [to_app(p, n) + (R.MODS[(i * 5 + seed) % len(R.MODS)],) for i, (p, n) in enumerate(mods)]
    snap['groups'] = [(None, 0)] * len(mods)
    TU.turn(t, 0, snap, zs_out=zs, deg=deg)
    lo, hi = body.mid[1] - body.sc[1] * body.rmax, body.mid[1] + body.sc[1] * body.rmax
    t.yrange = lambda: (lo, hi)
    L = R.norm(E.sun_at(o.get('sun', 0.62)))
    if o.get('world_sun'):       # the sixth round: the sun stays put in the world while the camera goes round the tree
        a_w = math.radians(deg)
        L = np.array([math.cos(a_w) * L[0] - math.sin(a_w) * L[2], L[1], math.sin(a_w) * L[0] + math.cos(a_w) * L[2]])
    # the sun stays put on the screen while the tree turns (turn24's rule: lit sides and shadows stay where they are);
    # the body's normals are the tree's own, so they meet the sun turned back into the tree's frame (Lt)
    a0_ = math.radians(deg)
    Lt = np.array([math.cos(a0_) * L[0] + math.sin(a0_) * L[2], L[1], -math.sin(a0_) * L[0] + math.cos(a0_) * L[2]])
    t.L = L; t.light2 = R.norm((L[0], L[2] - L[1])); t._tones = {}
    # the dark core's nearness to the camera at each pixel (height + true depth of its front surface along the ray)
    Yg, Xg = np.mgrid[0:t.H, 0:t.W]
    sxg = (Xg - t.ox).astype(float); syg = (Yg - t.oy + t.cy).astype(float)
    ckey = np.full((t.H, t.W), -1e9)
    ytop = np.zeros((t.H, t.W))
    for y in np.arange(lo, hi + 0.5, 0.5):
        m = t.inside(sxg, y, syg + y, k=0.92)
        ckey[m] = y + (syg[m] + y) / zs
        ytop[m] = y
    core = ckey > -1e8
    t.core = lambda: np.zeros((t.H, t.W), bool)
    img = t.render(ground=A.KEY_G, shade=A.KEY_S, skip=set(range(len(t.mods))))
    del t.__dict__['core']
    # a depth buffer: the core, then every clump as a card facing the view ray at its middle's nearness
    # (a clump is a lump of leaves standing out of the body, so against the core it counts LIFT nearer than its middle)
    zbuf = np.full((t.H, t.W), -1e9)
    img[core] = t.ramp[1]
    zcore = np.where(core, ckey, -1e9)
    a_ = math.radians(deg); ca, sa = math.cos(a_), math.sin(a_)
    bx = TU.G.BX
    def tree_frame(q):                               # the view's true frame -> the tree's own
        x, z = q[0] - bx, q[2]
        return np.array([bx + ca * x + sa * z, q[1], -sa * x + ca * z])
    leaf = np.zeros((t.H, t.W), bool)
    mode = o.get('light', 'body')
    jd = o.get('jd', 0.12)                           # a leaf's own random: its facing to the sun and its step
    jts = o.get('jts', (-1.0, -0.5, 0.0, 0.0, 0.0, 0.5))
    if mode != 'clump' and o.get('core_lit', True):
        # the dark core lit as the body: two steps under the leaves over it (never lighter than step 3)
        ys_, xs_ = np.nonzero(core)
        yt = ytop[ys_, xs_]
        Pc = np.stack([sxg[ys_, xs_], yt, (syg[ys_, xs_] + yt) / zs], 1)
        Pt = Pc.copy(); xx_ = Pc[:, 0] - bx               # the view's frame -> the tree's own
        Pt[:, 0] = bx + ca * xx_ + sa * Pc[:, 2]; Pt[:, 2] = -sa * xx_ + ca * Pc[:, 2]
        dc = body.normals(Pt) @ Lt
        st = np.full(len(dc), 2.0)
        for lim, b_ in reversed(BANDS): st = np.where(dc > lim, b_, st)
        img[ys_, xs_] = t.colour(np.clip(st - 2.0, 1.0, 3.0))
    S = M.S
    fn = {'smooth': smooth, 'band': band, 'lin': lin}[o.get('fn', 'smooth' if mode == 'smooth' else 'band')]
    for j, (p, n, mod) in enumerate(t.mods):
        key = float(p[1] + p[2] / zs)
        if mode == 'clump':                          # the approved rule: a step per clump, light and dark leaves inside it
            Y, X, c = t.module_pixels(p, n, mod)
        else:
            q = tree_frame(np.array([p[0], p[1], p[2] / zs]))
            rng = random.Random(seed * 100003 + int(round(q[0] * 7 + q[1] * 131 + q[2] * 1009)))
            sx, sy = t.proj(p)
            cx = S - 1 - M.C[0] if mod['flip'] else M.C[0]
            X0 = int(round(sx)) - cx; Y0 = int(round(sy)) - M.C[1]
            tone = np.full((S, S), -9.0)
            dm = float(body.normal(q) @ Lt)
            tone[R.DISC[mod['flip']]] = max(1.0, round(fn(dm) - 1.0))
            lf, role = mod['leaf'], mod['role']
            for k in np.unique(lf[lf >= 0]):
                m = lf == k
                ys, xs = np.nonzero(m)
                dx, dy = xs.mean() - cx, ys.mean() - M.C[1]
                ql = q + np.array([ca * dx + sa * 0.5 * dy, -0.5 * dy, -sa * dx + ca * 0.5 * dy])     # on the card facing the camera
                d = float(body.normal(ql) @ Lt)
                b = fn(d + rng.uniform(-jd, jd)) + rng.choice(jts)
                if mode == 'mix':                # and half a step by the leaf's side of its own clump
                    f = math.cos(mod['ang'][k]) * t.light2[0] + math.sin(mod['ang'][k]) * t.light2[1]
                    if mod['top'][k]: f = max(f, 0.5)
                    b += o.get('side', 0.5) * (1 if f > 0.2 else (0 if f > -0.5 else -1))
                b = round(b * 4) / 4.0
                tk = np.where(role[m] == M.BODY, b, b - 1.0)
                if o.get('heart', True) and d > o.get('dh', 0.86):
                    hv = 6.0 if o.get('heart_add') is None else min(6.0, b + o['heart_add'])
                    tk = np.where((role[m] == M.BODY) & (mod['depth'][m] >= 1), hv, tk)
                tone[m] = tk
            ys, xs = np.nonzero(tone > -9)
            Y, X = ys + Y0, xs + X0
            ok = (Y >= 0) & (Y < t.H) & (X >= 0) & (X < t.W)
            Y, X = Y[ok], X[ok]
            c = np.clip(tone[ys[ok], xs[ok]], 1.0, len(t.ramp) - 1)
        vis = (key >= zbuf[Y, X]) & (key + LIFT >= zcore[Y, X])
        Y, X, c = Y[vis], X[vis], c[vis]
        img[Y, X] = t.colour(c); zbuf[Y, X] = key; leaf[Y, X] = True
    O.outline(img, KEY)
    np.savez_compressed(path, img=img, core=core, leaf=leaf, ox=t.ox, oy=t.oy, cy=t.cy, R=body.R, kh=body.kh, nmods=len(mods),
                        hc=hc, zs=zs)
    return name, round(time.time() - t0, 1)


MORNING = 0.30      # the sun low on the right: a ball's light and shade sides both in sight
DAY = 0.62          # the sun behind the camera, 44 degrees up: the approved sheets' light
BALL = dict(kh=0.6, hc=66, zs=ZSQ)
JOBS = {
    # a ball squashed by height, as the game's camera sees a true body (depth at full size)
    'sphere':  dict(kh=1.0, hc=66, zs=1.0, sun=MORNING, dmin=11.0),
    'true':    dict(kh=0.6, hc=66, zs=1.0, sun=MORNING, dmin=11.0),
    'flat':    dict(kh=0.3, hc=66, zs=1.0, sun=MORNING, dmin=11.0),
    # the 0.6 ball drawn with the approved depth squash; a true body narrower and standing higher (the trunk seen as now)
    'sq':      dict(BALL, sun=MORNING),
    'narrow':  dict(kh=0.6, hc=72, zs=1.0, sun=MORNING, dmin=11.0, width=90.0, R0=34.0),
    # the relief: none, mild (the default), strong; other trees of the same kind
    'amp0':    dict(BALL, sun=MORNING, amp=0.0),
    'amp4':    dict(BALL, sun=MORNING, amp=0.40),
    'seed2':   dict(BALL, sun=MORNING, seed=2),
    'seed3':   dict(BALL, sun=MORNING, seed=3),
    'seed4':   dict(BALL, sun=MORNING, seed=4),
    # light on the same ball: the approved rule (a step per clump, light and dark leaves inside it), by the whole crown,
    # and the whole crown plus half a step by a leaf's side of its clump; at the two suns
    'clump':     dict(BALL, sun=MORNING, light='clump'),
    'mix':       dict(BALL, sun=MORNING, light='mix'),
    'day':       dict(BALL, sun=DAY),
    'day_clump': dict(BALL, sun=DAY, light='clump'),
    'day_mix':   dict(BALL, sun=DAY, light='mix'),
}

# The second round (the user's picks of 2026-11-28): no depth squash at all, the ball narrower and standing higher, a
# little larger than the first try; a much stronger relief (sharper lobes: kb 9); the light of the whole crown plus
# half a step by the clump.
SM4 = dict(fn='lin', jd=0.05, jts=(-0.25, 0.0, 0.0, 0.25), heart=False)
HON = dict(kh=0.6, zs=1.0, dmin=11.0, sun=MORNING, light='mix', kb=9.0, width=100.0, R0=27.0, hc=77, amp=1.10)
LOW4 = dict(HON, hc=64)
JOBS2 = {
    'main':     dict(HON),
    # the relief's strength
    'rel1':     dict(HON, amp=0.80),
    'rel3':     dict(HON, amp=1.40),
    # sizes: the first try's, and larger still
    'size_s':   dict(HON, width=90.0, R0=24.0, hc=72),
    'size_l':   dict(HON, width=110.0, R0=30.0, hc=83),
    # other trees of the same kind; the same tree with the sun behind the camera
    'main_s2':  dict(HON, seed=2),
    'main_s3':  dict(HON, seed=3),
    'main_s4':  dict(HON, seed=4),
    'main_day': dict(HON, sun=DAY),
    # the third round: the crown lowered to the approved oak's level (its trunk seen 20 px), and a little lower
    'low':      dict(HON, hc=68),
    'lower':    dict(HON, hc=64),
    'low_day':  dict(HON, hc=68, sun=DAY),
    'lower_day': dict(HON, hc=64, sun=DAY),
    'low_s2':   dict(HON, hc=68, seed=2),
    'low_s3':   dict(HON, hc=68, seed=3),
    'low_s4':   dict(HON, hc=68, seed=4),
    # the fourth round (the user's picks of 18:09 MSK): the crown a little lower (hc 64), the light smoother: no edges
    # between the bands ('lin'), a leaf's own random a quarter step at most (it was -1 .. +0.5), no bright hearts
    'l4_a':     dict(LOW4, **SM4),
    'l4_b':     dict(LOW4, **dict(SM4, side=0.25)),                  # and a clump's own sides closer
    'l4_c':     dict(LOW4, **dict(SM4, heart=True, heart_add=0.5, dh=0.75)),     # a soft heart: half a step over the leaf
    'l4_a_d':   dict(LOW4, **dict(SM4, sun=DAY)),
    'l4_c_d':   dict(LOW4, **dict(SM4, heart=True, heart_add=0.5, dh=0.75, sun=DAY)),
}
# the GIF: the tree turned about its trunk in 48 steps of 7.5 degrees, the sun staying put on the screen (turn24's rule);
# the sun higher than MORNING (47 degrees, from the right and the front): the morning's shadows are longer than the canvas
GIF_SUN = 0.40
JOBS2.update({'gif%02d' % i: dict(LOW4, deg=7.5 * i, **dict(SM4, sun=GIF_SUN)) for i in range(48)})
# the fifth round (the user's pick of 18:37 MSK): the smooth light with soft hearts (l4_c); frames for the scene GIF
SM5 = dict(SM4, heart=True, heart_add=0.5, dh=0.75)
JOBS2.update({'gifb%02d' % i: dict(LOW4, deg=7.5 * i, **dict(SM5, sun=GIF_SUN)) for i in range(48)})
# the sixth round (the user's ask of 19:45 MSK): the sun stays put in the world while the camera goes round; bigger
# canvases (the shadows reach toward the camera and sideways)
BIG = dict(canvas=(560, 780), margin=246)
JOBS2.update({'gifc%02d' % i: dict(LOW4, deg=7.5 * i, world_sun=True, **dict(SM5, sun=GIF_SUN), **BIG) for i in range(48)})

if __name__ == '__main__':
    out = sys.argv[1]
    nw = int(sys.argv[2]) if len(sys.argv) > 2 else 4
    only = sys.argv[3].split(',') if len(sys.argv) > 3 else None
    os.makedirs(out, exist_ok=True)
    jobs = [(out, n, o) for n, o in dict(JOBS, **JOBS2).items() if (n in only if only else n in JOBS)]
    with Pool(nw) as p:
        for r in p.imap_unordered(job, jobs):
            print(*r, flush=True)
