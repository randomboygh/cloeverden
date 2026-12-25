"""Step 1 of the pseudo-3D trees (the port's plan accepted 2026-11-28 20:45 MSK; library plan/design/trees-requirements.md): the approved
oak (p3d_ball.py, the sixth round's gifc*) and spruce (p3d_spruce.py, gifc*) with their trunk, limbs and roots as tubes
standing in the world's volume, the bark lying on the tubes' surface, lit by the sun of the world.

What a tube is: the generator's own limbs (render14.Limb / turn24.XLimb: `at`, `r`) and roots (feet25: the foot's roots,
in the foot's own unsquashed frame), taken into the tree's true frame (no depth squash: screen = x, z - y, as the crowns
of the sixth round); the foot (the trunk under the first limb's start, drawn until now as the reference's picture) is the
trunk's own tube carried down into the ground, widening as the reference's foot does. A tube is drawn as the game's
camera sees it: rays along (0, 1, 1) through the pixels' middles meet the spheres swept along its middle line (a thin
twig keeps at least one pixel, as the generator's discs did); the normal is the tube's (across its middle line). What
lies under the ground (y < 0) is hidden by it.

The bark lies on the surface: its relief is read at (the angle round the tube, fixed in the tree's own frame, x the
reference's 16 px radius: 100 columns all round; the length along the tube, 1 row a pixel) from a bark map that goes
all round (bark_wrap: the generator's bark_rows carried round the tube: the reference's plates and crevices, a line
stepping aside now and then, level cracks, raised plates). So a turn of the camera turns the bark with the tree: the
plates go round the trunk and narrow toward its edges. A tube under 3.5 px keeps the generator's plain bark (3, the rims
2), under 1.6 px all 3; a rim (the normal turned more than 59 degrees from the camera) a step darker (as now).
Light: the steps of the bark (render7.trunk_band: 0 / -1 / -2 by n . L of the tube's own normal) + its relief, 0..3;
in the crown's or a tube's cast shadow a step darker, never darker than the turned-away side (as now). Then the game's
bark_look (the pictures' tree.gdshader, kept by tree_volume.gdshader): a pixel beside a darker step of its own tube
half a step darker (the halftones); and the
outline, one even tone (OUTLINE_LOW: half a step over the darkest) all round, by one of two ways (the plan leaves the
pick to this mockup):
  'n'  by the neighbours a screen pixel away (as bark_look): the tube's own pixel whose neighbour is off the tube is its
       outline, if the tube is at least two pixels thick there (a twig all outline keeps its steps); inside the tube's
       silhouette, so a tube keeps its width; no line where a tube goes into the ground;
  'h'  an inverted hull: the tube's pixels grown by one screen pixel, drawn behind it at the depth of its middle line, so
       the line lies outside the silhouette and shows over whatever is farther (the ground, a limb behind); a tube under
       1 px gets none.
The ground shadow: the crown's (as the sixth round) and the tubes' own (rays from the ground toward the sun meeting the
same swept spheres). The crown is the sixth round's, drawn with a depth per pixel so that a trunk in front of the leaves
hides them and the leaves in front of the trunk hide it (until now the crown was painted over the whole trunk picture).
Run from tools/art/trees/src:
  python3 <this> <out dir> [workers] [name,name,...]     -> <out>/<name>.npz
Jobs: oak_00 .. oak_47, spruce_00 .. spruce_47 (the camera round the tree in steps of 7.5 degrees, the sun staying put in
the world, as the sixth round's gifc*); for the sheets also oakB_00 .. oakB_47 (the oak's skeleton alone) and, at every
sixth step, oakH_, spruceH_ (the crowns at their approved height) and oakR_, spruceR_ (the roots as feet25 has them).
Each writes both outlines (img_n, img_h), the crown's pixels (crown_n, crown_h) and the depth of every pixel (near: y + z
of the point seen, in the tree's frame; -1e18 where only ground). Then p3d_scene7.py (the GIF with the house),
p3d_bark7.py (the trunk close up), p3d_compose7.py (the sheets). Nothing is written into the repository."""
import sys, os, math, time, random
import numpy as np
sys.path.insert(0, '.')
from multiprocessing import Pool

V3 = np.array([0.0, 1.0, 1.0])          # the camera's ray (not normalised: y and z grow together)
VN = V3 / np.linalg.norm(V3)
W_TEX = 100                             # bark columns all round a tube (2 pi x the reference's radius 16)
STEP = 0.35                             # px between a tube's spheres along it
OUTLINE_LOW = 0.5                       # the outline's step (the pictures' tree.gdshader had OUTLINE_LOW = 1 half)
OUTLINE_R = 1.25                        # 'n': a tube thinner than this (px; under 2.5 px across) keeps its steps on its edge
ROOT_REACH, ROOT_THICK = 0.75, 1.7      # roots 'short': their reach past the trunk x this, x this thicker at the trunk
LIFT_WOOD = 6.0                         # a clump hides wood behind its middle up to this much nearer (its leaves stand out)


def unit(v):
    v = np.asarray(v, float)
    n = np.linalg.norm(v, axis=-1, keepdims=True)
    return v / np.maximum(n, 1e-9)


# ---------------------------------------------------------------------------------------------- the bark all round
def wrap_base(width, rng):
    """A row going all round: the reference's pairs of a crevice (<= 2) and the plate after it (>= 3), as its row
    under the crown has them (render7.REL_CLEAN row 0: about half crevices), taken in turn at random."""
    import render7 as R
    ref = [int(v) for v in R.REL_CLEAN[0, 2:35]]
    runs = []
    for v in ref:
        if runs and (runs[-1][0] <= 2) == (v <= 2) and (v <= 2 or runs[-1][0] == v): runs[-1][1].append(v)
        elif runs and runs[-1][0] >= 3 and v >= 3: runs[-1][1].append(v)
        else: runs.append([v, [v]])
    pairs = [(runs[i][1], runs[i + 1][1]) for i in range(len(runs) - 1) if runs[i][0] <= 2 and runs[i + 1][0] >= 3]
    out = []
    while len(out) < width:
        d, l = rng.choice(pairs)
        out += d + l
    out = out[:width]
    if out[-1] <= 2 and out[0] <= 2: out[-1] = 3          # two crevices meeting at the seam
    return np.array(out)


def bark_wrap(n, seed, width=W_TEX):
    """n rows of bark relief all round (row l = l px from the tube's start): render7.bark_rows carried round, its
    lines wrapping at the seam."""
    rng = random.Random(seed * 7919 + 101)
    base = wrap_base(width, rng)
    lines = {x: int(v) for x, v in enumerate(base) if v <= 2}
    rows, raised = [], {}

    def gap(a, b):
        d = abs(a - b) % width
        return min(d, width - d)
    for k in range(n):
        row = np.full(width, 3, int)
        moved = {}
        for x, v in sorted(lines.items()):
            nx_ = x
            if rng.random() < 0.09:
                cand = (x + rng.choice((-1, 1))) % width
                if all(gap(cand, o) >= 2 for o in list(lines) + list(moved.values()) if o != x):
                    nx_ = cand
            moved[x] = nx_
            row[nx_] = v
            if nx_ != x: row[x] = v                        # the step: both columns dark for a row
        lines = {moved[x]: v for x, v in lines.items()}
        cols = sorted(lines)
        if cols:
            for a, b in zip(cols, cols[1:] + [cols[0] + width]):
                if b - a < 3: continue
                if rng.random() < 0.025:                   # a level crack across the plate
                    for c in range(a + 1, b): row[c % width] = 2
                    raised.pop(a, None)
                    continue
                if a not in raised and rng.random() < 0.05:
                    raised[a] = rng.randint(3, 7)
                if raised.get(a, 0) > 0:
                    for c in range(a + 1, min(b, a + 3)): row[c % width] = 4      # the plate's edge lifts toward the light
                    raised[a] -= 1
        rows.append(row)
    return np.array(rows)


def birch_wrap(n, seed, width=W_TEX):
    """A birch's bark as bark_wrap's rows (export_p3d.PALE; approved 2026-12-25 in place of the crevices): smooth and pale,
    with soft smudges, and over them, each clear of the others, eyes (a black dash over a dark one), short dark dashes
    level round the trunk, one in five black, and faint ones. It meets itself at the seam and from the last row to the
    first."""
    rng = random.Random(seed * 7919 + 101)
    rel = np.full((n, width), 3, int)

    def part(y, x, h, w, gap=(0, 0)):
        return np.ix_(np.arange(y - gap[0], y + h + gap[0]) % n, np.arange(x - gap[1], x + w + gap[1]) % width)

    def lay(count, gap, taken, mark):
        for _ in range(30000):
            if count == 0:
                return
            w, h, rows = mark()
            y, x = rng.randrange(n), rng.randrange(width)
            if taken[part(y, x, h, w, gap)].any():
                continue
            for dy, (a, b, step) in enumerate(rows()):
                at = part(y + dy, x + a, 1, b - a)
                rel[at] = step
                taken[at] = True
            count -= 1

    def smudge():
        w, h = rng.randint(12, 26), rng.choice((2, 2, 3))
        return w, h, lambda: [(rng.randint(0, 5), w - rng.randint(0, 5), 2) for _ in range(h)]

    def eye():
        w = rng.choice((9, 10, 12))
        return w, 2, lambda: [(0, w, 0), (2, w - 2, 1)]

    def dash():
        w, step = rng.choice((4, 4, 5, 5, 6, 6, 7, 8, 9, 11)), 0 if rng.random() < 0.2 else 1
        return w, 1, lambda: [(0, w, step)]

    def faint():
        w = rng.choice((8, 10, 12, 16))
        return w, 1, lambda: [(0, w, 2)]
    lay(14, (3, 3), np.zeros((n, width), bool), smudge)
    dashes = np.zeros((n, width), bool)
    for count, mark in ((6, eye), (90, dash), (40, faint)):
        lay(count, (2, 4), dashes, mark)
    return rel


# ---------------------------------------------------------------------------------------------- tubes
class Tube:
    """Spheres swept along a middle line, in the tree's own true frame (x right of the picture's origin, y up from the
    ground, z toward the camera of turn 0): C (n, 3), r (n,), T tangents, E1, E2 a frame carried along without twist
    (the bark's angle is read in it), v the length along (px), kind, seed (its bark), thick (the bark map is used)."""
    def __init__(self, C, r, kind, seed, v0=0.0, e1=None):
        C = np.asarray(C, float); r = np.asarray(r, float)
        seg = np.linalg.norm(np.diff(C, axis=0), axis=1)
        arc = np.concatenate([[0.0], np.cumsum(seg)])
        n = max(2, int(arc[-1] / STEP) + 1)
        s = np.linspace(0, arc[-1], n)
        self.C = np.stack([np.interp(s, arc, C[:, k]) for k in range(3)], 1)
        self.r = np.interp(s, arc, r)
        self.v = v0 + s
        self.T = unit(np.gradient(self.C, axis=0))
        # a frame carried along the line without twist, starting from e1 (fixed in the tree's frame)
        e = np.array([1.0, 0.0, 0.0]) if e1 is None else np.asarray(e1, float)
        e = e - self.T[0] * float(e @ self.T[0])
        if np.linalg.norm(e) < 1e-3:
            e = np.array([0.0, 0.0, 1.0]) - self.T[0] * self.T[0][2]
        e = e / np.linalg.norm(e)
        E1 = np.zeros_like(self.C); E1[0] = e
        for i in range(1, len(self.C)):
            e = e - self.T[i] * float(e @ self.T[i])
            nn = np.linalg.norm(e)
            e = e / nn if nn > 1e-6 else E1[i - 1]
            E1[i] = e
        self.E1 = E1
        self.E2 = np.cross(self.T, E1)
        self.kind, self.seed = kind, seed
        self.tex = None

    def turned(self, deg, bx):
        """The same tube seen by a camera turned by deg (turn24.maps' sense: the tree and the sun turn together in the
        view)."""
        a = math.radians(deg); c, s = math.cos(a), math.sin(a)
        def rp(P):
            x, z = P[:, 0] - bx, P[:, 2]
            return np.stack([bx + c * x - s * z, P[:, 1], s * x + c * z], 1)
        def rv(Q):
            return np.stack([c * Q[:, 0] - s * Q[:, 2], Q[:, 1], s * Q[:, 0] + c * Q[:, 2]], 1)
        t = Tube.__new__(Tube)
        t.__dict__.update(self.__dict__)
        t.C, t.T, t.E1, t.E2 = rp(self.C), rv(self.T), rv(self.E1), rv(self.E2)
        return t


def bez(P, t):
    P = np.asarray(P, float); n = len(P) - 1
    t = np.asarray(t, float)[..., None]
    return sum(math.comb(n, i) * (1 - t) ** (n - i) * t ** i * P[i] for i in range(n + 1))


def limb_line(lb, n=400):
    ts = np.linspace(0, 1, n)
    return np.array([lb.at(t) for t in ts]), np.array([float(lb.r(t)) for t in ts])


def foot_profile(key):
    """The 122 foot's half widths (block px) by height over the ground, from the reference's stage before its roots
    (render7.ST[2]) rows 0 .. 10 (its rounded bottom left out: in the true frame the bottom is the ground's circle)."""
    import render7 as R
    S = R.ST[2]
    hw = []
    for y in range(0, 11):
        xs = np.nonzero(S[y] >= 0)[0]
        hw.append((xs.max() - xs.min() + 1) / 2.0)
    return np.array(hw)


def build_tubes(t, limbs0, base_key='122', roots='feet25', reach=None, thick=None, rise=1.0):
    """The tree's tubes in its own true frame (turn 0): the trunk (its foot carried down into the ground + limb 0), the
    other limbs, the roots."""
    import render7 as R, render16 as G, feet25 as F
    bx = G.BX
    kx, ky = t.sx, t.sy
    h0 = float(t.h0)
    tubes = []
    # the trunk: limb 0 from (bx, h0, 0) up; under it the foot, widening toward the ground as the reference's foot
    C0, r0 = limb_line(limbs0[0])
    hw = foot_profile(base_key)                          # row 0 = the block's top (h0 over the ground)
    ys = np.linspace(-3.0, h0, int((h0 + 3) / 0.5) + 1)
    rows = np.clip((h0 - ys) / max(ky, 1e-6), 0, len(hw) - 1)
    rf = np.interp(rows, np.arange(len(hw)), hw) / hw[0] * float(r0[0])
    Cf = np.stack([np.full_like(ys, C0[0][0]), ys, np.full_like(ys, C0[0][2])], 1)
    C = np.concatenate([Cf[:-1], C0]); r = np.concatenate([rf[:-1], r0])
    tubes.append(Tube(C, r, 'trunk', 7))
    for j, lb in enumerate(limbs0[1:], 1):
        Cj, rj = limb_line(lb)
        tubes.append(Tube(Cj, rj, 'limb', getattr(lb, 'seed', j)))
    # the roots (feet25's, at turn 0): block px in the foot's frame -> the tree's frame (x, z by kx, y by ky)
    if base_key in F.FEET:
        foot = F.FEET[base_key]
        for rt in foot.roots:
            a = math.radians(rt.a)
            ca, sa = math.cos(a), math.sin(a)
            cp = rt.path(foot.rb)
            rk = ROOT_REACH if reach is None else reach
            if roots == 'short':        # reach and sideways bend shorter, thicker at the trunk (a buttress)
                cp = [(foot.rb + (d - foot.rb) * rk, y * (rise if i_ < len(cp) - 1 else 1.0), sd * rk) if d > foot.rb
                      else (d, y * rise, sd * rk) for i_, (d, y, sd) in enumerate(cp)]
            tt = np.linspace(0, 1, 300)
            Cb = bez(cp, tt)                                # (radial, height, sideways)
            X = Cb[:, 0] * ca - Cb[:, 2] * sa
            Z = Cb[:, 0] * sa + Cb[:, 2] * ca
            Cw = np.stack([bx + X * kx, Cb[:, 1] * ky, Z * kx], 1)
            rr = np.array([rt.radius(x) for x in tt])
            if roots == 'short':
                th_ = ROOT_THICK if thick is None else thick
                rr = rr * (1.0 + (th_ - 1.0) * (1 - tt) ** 1.5)
            if rt.kind == 'knob':
                seg = np.linalg.norm(np.diff(Cb, axis=0), axis=1)
                arc = np.concatenate([[0], np.cumsum(seg)])
                rem = arc[-1] - arc
                rr = np.where(rem < rt.r1, np.sqrt(np.clip(rem / max(rt.r1, 1e-6), 0, 1)) * rr, rr)
            tubes.append(Tube(Cw, rr * kx, 'root', rt.seed, e1=np.array([0.0, 1.0, 0.0])))
    return tubes


# ---------------------------------------------------------------------------------------------- casting rays
def cast_view(tb, ox, oy, H, W):
    """The tube as the camera sees it: a layer (bounding box y0, x0, h, w) with cov (the tube covers the pixel's middle,
    under the ground too), near (y + z of the point seen), y (its height), P, N (the point and the tube's normal there),
    v (along), k (the sphere's index), cnear (the nearness of that sphere's middle)."""
    C, r = tb.C, np.sqrt(tb.r ** 2 + 0.3)              # a twig keeps a pixel (render14: dd <= r^2 + 0.3)
    sx = ox + C[:, 0]; sy = oy + C[:, 2] - C[:, 1]
    rx, ry = r, math.sqrt(2.0) * r
    x0 = int(math.floor((sx - rx).min())) - 1; x1 = int(math.ceil((sx + rx).max())) + 2
    y0 = int(math.floor((sy - ry).min())) - 1; y1 = int(math.ceil((sy + ry).max())) + 2
    x0, y0 = max(x0, 0), max(y0, 0); x1, y1 = min(x1, W), min(y1, H)
    h, w = y1 - y0, x1 - x0
    if h <= 0 or w <= 0: return None
    best = np.full(h * w, -1e18); kbest = np.full(h * w, -1, int); ybest = np.zeros(h * w)
    for i in range(len(C)):
        ri = r[i]
        xa = int(math.floor(sx[i] - ri)) - x0; xb = int(math.ceil(sx[i] + ri)) - x0 + 1
        ya = int(math.floor(sy[i] - math.sqrt(2) * ri)) - y0; yb = int(math.ceil(sy[i] + math.sqrt(2) * ri)) - y0 + 1
        xa, ya = max(xa, 0), max(ya, 0); xb, yb = min(xb, w), min(yb, h)
        if xa >= xb or ya >= yb: continue
        YY, XX = np.mgrid[ya:yb, xa:xb]
        a = (XX + x0 + 0.5 - ox) - C[i, 0]
        Ys = (YY + y0 + 0.5 - oy)
        b = Ys - C[i, 2]
        disc = 2 * ri * ri - 2 * a * a - (b + C[i, 1]) ** 2
        m = disc >= 0
        if not m.any(): continue
        yh = (C[i, 1] - b[m] + np.sqrt(disc[m])) / 2.0
        nr = 2 * yh + Ys[m]
        idx = YY[m] * w + XX[m]
        better = nr > best[idx]
        idx, nr, yh = idx[better], nr[better], yh[better]
        best[idx] = nr; kbest[idx] = i; ybest[idx] = yh
    cov = (kbest >= 0).reshape(h, w)
    k = kbest.reshape(h, w); yv = ybest.reshape(h, w)
    YY, XX = np.mgrid[0:h, 0:w]
    Ys = YY + y0 + 0.5 - oy
    xs = XX + x0 + 0.5 - ox
    P = np.stack([xs, yv, Ys + yv], -1)
    kk = np.where(cov, k, 0)
    Ck, Tk = C[kk], tb.T[kk]
    D = P - Ck
    along = np.einsum('ijk,ijk->ij', D, Tk)
    Nn = D - along[..., None] * Tk
    nl = np.linalg.norm(Nn, axis=-1)
    Nn = np.where(nl[..., None] > 1e-6, Nn / np.maximum(nl, 1e-9)[..., None], unit(D))
    lay = dict(y0=y0, x0=x0, h=h, w=w, cov=cov, near=np.where(cov, best.reshape(h, w), -1e18), y=yv, P=P, N=Nn,
               k=k, v=tb.v[kk] + along, r=tb.r[kk], cnear=np.where(cov, Ck[..., 1] + Ck[..., 2], -1e18))
    # the bark's angle round the tube, in its frame carried from the tree's own
    e1, e2 = tb.E1[kk], tb.E2[kk]
    th = np.arctan2(np.einsum('ijk,ijk->ij', Nn, e2), np.einsum('ijk,ijk->ij', Nn, e1))
    lay['u'] = np.mod(th / (2 * math.pi) * W_TEX, W_TEX)
    # across: the normal's part along T x V (+-1 at the silhouette)
    wv = unit(np.cross(Tk, VN))
    lay['s'] = np.einsum('ijk,ijk->ij', Nn, wv)
    return lay


def ground_shadow_tubes(tubes, L, ox, oy, H, W):
    """Ground pixels whose ray toward the sun meets a tube's sphere above the ground."""
    m = np.zeros((H, W), bool)
    if L[1] < 0.08: return m
    D = np.array([L[0] / L[1], 1.0, L[2] / L[1]])
    dd = float(D @ D); ext = math.sqrt(dd)
    for tb in tubes:
        C, r = tb.C, tb.r
        for i in range(0, len(C), 2):
            ri = r[i]
            if C[i, 1] + ri < 0: continue
            g = C[i] - C[i, 1] * D
            gx, gz = ox + g[0], oy + g[2]
            e = ri * ext + 1
            xa, xb = max(int(gx - e), 0), min(int(gx + e) + 2, W)
            ya, yb = max(int(gz - e), 0), min(int(gz + e) + 2, H)
            if xa >= xb or ya >= yb: continue
            YY, XX = np.mgrid[ya:yb, xa:xb]
            Gx = XX + 0.5 - ox - C[i, 0]; Gy = -C[i, 1]; Gz = YY + 0.5 - oy - C[i, 2]
            bq = D[0] * Gx + D[1] * Gy + D[2] * Gz
            cq = Gx * Gx + Gy * Gy + Gz * Gz - ri * ri
            disc = bq * bq - dd * cq
            hit = (disc >= 0) & ((-bq + np.sqrt(np.maximum(disc, 0))) > 0)
            m[ya:yb, xa:xb] |= hit
    return m


class TubeShade:
    """Whether a point is in a tube's cast shadow: marched toward the sun, inside any sphere (KD-tree of the spheres)."""
    def __init__(self, tubes):
        from scipy.spatial import cKDTree
        self.C = np.concatenate([tb.C for tb in tubes]); self.r = np.concatenate([tb.r for tb in tubes])
        self.tree = cKDTree(self.C)
        self.rmax = float(self.r.max())
        self.top = float((self.C[:, 1] + self.r).max())

    def __call__(self, P, N, L, step=0.8):
        P = np.asarray(P, float)
        res = np.zeros(len(P), bool)
        if L[1] < 0.05 or not len(P): return res
        Q = P + N * 0.75
        tmax = (self.top - P[:, 1].min()) / max(L[1], 0.05) + 1
        for t_ in np.arange(0.8, tmax, step):
            q = Q + L * t_
            live = ~res & (q[:, 1] <= self.top)
            if not live.any(): break
            d, ii = self.tree.query(q[live], k=6, distance_upper_bound=self.rmax)
            ok = ii < len(self.C)
            inside = (ok & (d < self.r[np.minimum(ii, len(self.C) - 1)] - 0.15)).any(1)
            idx = np.nonzero(live)[0]
            res[idx[inside]] = True
        return res


# ---------------------------------------------------------------------------------------------- the bark's steps
def shade_layer(lay, tb, L, crown_shade, tube_shade, want):
    """Steps 0..3 of a layer (before halftones and outline): relief + light + cast shadow. want: the pixels whose cast
    shadow is tested (the ones that may be seen)."""
    cov = lay['cov']
    N, r, s = lay['N'], lay['r'], lay['s']
    d = N @ L
    band = np.where(d > -0.05, 0, np.where(d > -0.36, -1, -2))
    thick = r >= 3.5
    rel = np.where(np.abs(s) > 0.8, 2, 3)
    rel = np.where(r < 1.6, 3, rel)
    if thick.any():
        if tb.tex is None:
            tb.tex = bark_wrap(int(tb.v.max()) + 8, tb.seed)
        row = np.clip(np.floor(lay['v']).astype(int), 0, len(tb.tex) - 1)
        col = np.clip(np.floor(lay['u']).astype(int), 0, W_TEX - 1)
        rv = tb.tex[row, col]
        rel = np.where(thick, rv, rel)
    rel = np.where((r >= 1.6) & (np.abs(s) > 0.86), rel - 1, rel)          # each limb's own rim
    sh = np.zeros(cov.shape, bool)
    q = cov & want
    if q.any():
        ys, xs = np.nonzero(q)
        P = lay['P'][ys, xs]; Nq = N[ys, xs]
        hit = np.zeros(len(P), bool)
        if crown_shade is not None: hit |= crown_shade(P)
        if tube_shade is not None:
            rest = ~hit
            if rest.any():
                hit[rest] = tube_shade(P[rest], Nq[rest], L)
        sh[ys, xs] = hit
    band = np.where(sh, np.maximum(band - 1, -2), band)
    lay['step'] = np.where(cov, np.clip(rel + band, 0, 3), -1).astype(float)
    lay['shadow'] = sh
    return lay


def edges(cov):
    pad = np.pad(cov, 1)
    out = np.zeros_like(cov)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        out |= cov & ~pad[1 + dy:1 + dy + cov.shape[0], 1 + dx:1 + dx + cov.shape[1]]
    return out


def look_layer(lay, outline):
    """The game's bark_look on one tube: halftones beside a darker step of the same tube; for outline 'n' the outline
    on the tube's own edge pixels."""
    cov, st = lay['cov'], lay['step']
    edge = edges(cov)
    h, w = cov.shape
    pad = np.pad(st, 1, constant_values=-1)
    darker = np.zeros(cov.shape, bool)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        nb = pad[1 + dy:1 + dy + h, 1 + dx:1 + dx + w]
        darker |= (nb >= 0) & (nb < st)
    out = np.where(cov & ~edge & darker, st - 0.5, st)
    if outline == 'n':
        # an edge pixel is outline when the pixel across from its empty side is the tube's and no edge itself
        pc = np.pad(cov, 1); pe = np.pad(edge, 1)
        inside = np.zeros(cov.shape, bool)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            empty = ~pc[1 + dy:1 + dy + h, 1 + dx:1 + dx + w]
            opp_cov = pc[1 - dy:1 - dy + h, 1 - dx:1 - dx + w]
            opp_edge = pe[1 - dy:1 - dy + h, 1 - dx:1 - dx + w]
            inside |= empty & opp_cov & ~opp_edge
        out = np.where(edge & inside & (lay['r'] >= OUTLINE_R), OUTLINE_LOW, out)
    lay['look'] = out
    lay['edge'] = edge
    return lay


def hull_layer(lay):
    """The inverted hull: pixels next to the tube (4-neighbours) off it, at the depth of the tube's middle line there."""
    cov = lay['cov']; h, w = cov.shape
    pc = np.pad(cov, 1); pn = np.pad(lay['cnear'], 1, constant_values=-1e18)
    near = np.full(cov.shape, -1e18)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        c = pc[1 + dy:1 + dy + h, 1 + dx:1 + dx + w]
        n = pn[1 + dy:1 + dy + h, 1 + dx:1 + dx + w]
        near = np.where(~cov & c, np.maximum(near, n), near)
    return near


def wood_render(tubes, deg, bx, ox, oy, H, W, L, crown_shade, front=None):
    """All tubes turned to camera turn deg, cast and shaded: (turned tubes, layers, nearness of the wood seen, which
    layer is seen). front: the nearness of what else stands at each pixel (the crown), so that cast shadows are tested
    only where the wood may show."""
    tv = [tb.turned(deg, bx) for tb in tubes]
    tshade = TubeShade(tv)
    layers = []
    for tb in tv:
        lay = cast_view(tb, ox, oy, H, W)
        if lay is not None: layers.append((tb, lay))
    near = np.full((H, W), -1e18); tid = np.full((H, W), -1, int)
    for j, (tb, lay) in enumerate(layers):
        y0, x0, h, w = lay['y0'], lay['x0'], lay['h'], lay['w']
        vis = lay['cov'] & (lay['y'] >= 0)
        cur = near[y0:y0 + h, x0:x0 + w]
        win = vis & (lay['near'] > cur)
        cur[win] = lay['near'][win]
        tid[y0:y0 + h, x0:x0 + w][win] = j
    seen = tid >= 0
    if front is not None: seen &= near >= front - 3
    grow = seen.copy()
    for _ in range(2):
        g = grow.copy()
        g[1:] |= grow[:-1]; g[:-1] |= grow[1:]; g[:, 1:] |= grow[:, :-1]; g[:, :-1] |= grow[:, 1:]
        grow = g
    for tb, lay in layers:
        y0, x0, h, w = lay['y0'], lay['x0'], lay['h'], lay['w']
        shade_layer(lay, tb, L, crown_shade, tshade, grow[y0:y0 + h, x0:x0 + w])
    return tv, layers, near, tid


def wood_look(layers, near, tid, outline, oy):
    """The wood's steps as drawn with outline 'n' or 'h': step (-1 none) and the hull's nearness (-1e18 none)."""
    H, W = near.shape
    step = np.full((H, W), -1.0)
    for j, (tb, lay) in enumerate(layers):
        look_layer(lay, outline)
        y0, x0, h, w = lay['y0'], lay['x0'], lay['h'], lay['w']
        win = tid[y0:y0 + h, x0:x0 + w] == j
        step[y0:y0 + h, x0:x0 + w][win] = lay['look'][win]
    hull = np.full((H, W), -1e18)
    if outline == 'h':
        for j, (tb, lay) in enumerate(layers):
            if float(np.where(lay['cov'], lay['r'], 0).max()) < 1.0: continue     # a twig under 1 px: no hull
            y0, x0, h, w = lay['y0'], lay['x0'], lay['h'], lay['w']
            hn = hull_layer(lay)
            hn = np.where(hull_thin(lay), hn, -1e18)
            cur = hull[y0:y0 + h, x0:x0 + w]
            np.maximum(cur, hn, out=cur)
        # seen where nearer than the wood there and above the ground (the ground's nearness at a pixel is its row)
        Ys = np.arange(H)[:, None] + 0.5 - oy
        hull = np.where((hull > near) & (hull >= Ys), hull, -1e18)
    return step, hull


def hull_thin(lay):
    """Where the hull may grow: beside the tube's parts 1 px thick or more (a thin twig's end gets none)."""
    cov = lay['cov']; h, w = cov.shape
    pc = np.pad(cov, 1); pr = np.pad(np.where(cov, lay['r'], 0.0), 1)
    ok = np.zeros(cov.shape, bool)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        ok |= pc[1 + dy:1 + dy + h, 1 + dx:1 + dx + w] & (pr[1 + dy:1 + dy + h, 1 + dx:1 + dx + w] >= 1.0)
    return ok


def crown_shadow(t):
    """The crown's ground shadow as render16.Tree.shadow draws it (the trunk's and the limbs' left out)."""
    L = t.L
    m = np.zeros((t.H, t.W), bool)
    if L[1] < 0.1: return m
    Y, X = np.mgrid[0:t.H, 0:t.W]
    gx = (X - t.ox).astype(float); gz = (Y - t.oy).astype(float)
    jit = 0.92 + 0.08 * (((X // 2) * 7 + (Y // 2) * 13) % 5) / 4
    lo, hi = t.yrange()
    for h in np.arange(t.cy + lo, t.cy + hi + 1, 1.5):
        m |= t.inside(gx + L[0] / L[1] * h, h - t.cy, gz + L[2] / L[1] * h, lim=jit)
    return m


def bark_colour(ramp, st):
    """Bark ramp colours for (half) steps."""
    ramp = np.asarray(ramp, float)
    lo = np.floor(st).astype(int); hi = np.minimum(lo + 1, len(ramp) - 1); f = (st - lo)[..., None]
    lo = np.clip(lo, 0, len(ramp) - 1)
    return np.round(ramp[lo] * (1 - f) + ramp[hi] * f).astype(np.uint8)


KEY_G, KEY_S = (255, 0, 255), (0, 255, 255)


def draw(img, nearbuf, Y, X, col, nr):
    img[Y, X] = col; nearbuf[Y, X] = nr


def oak(o):
    """p3d_ball.job's oak (the sixth round's gifc*) with its wood as tubes: {'n': img, 'h': img}, near, masks."""
    import p3d_ball as PB
    import export_pr1 as E, feet25 as F
    F.install()
    import turn24 as TU, all23 as A, render7 as R, species19 as SP, module5 as M, render16 as G
    zs = o.get('zs', 1.0); deg = float(o.get('deg', 0)); seed = o.get('seed', 1)
    body, mods = PB.sized(o.get('R0', 45.0), o['kh'], o.get('amp', 0.28), seed, o.get('width', 113.0), o.get('dmin', 13.0),
                          **{k: o[k] for k in ('lobes', 'small', 'kb', 'sepb') if k in o})
    hc = o['hc'] - o.get('lower', 0.0)
    cy0 = hc - body.kh * body.R
    shape = 'ball:%.2f:%.3f:%.1f' % (body.R, body.kh, cy0)
    R.SHAPES[shape] = dict(label='шар', parts=[R.Part(R.ellipsoid(body.kh * body.R), body.R, PB.ZSQ * body.R)], cy=cy0, cut=0)
    spec = SP.SPEC[PB.KEY]
    SP.SPEC[PB.KEY] = (spec[0], shape, 1.0, 1.0) + tuple(spec[4:])
    import look24 as LK_
    LK_.W, LK_.H = o.get('canvas', (440, 600)); A.MARGIN = o.get('margin', 66)
    t = E.build(PB.KEY, 1.0, 0, lower=False)
    snap = TU.snapshot(t)
    def inside_app(x, y, z, k=1.0, lim=1.0):
        return body.inside_true(x, y, np.asarray(z, float) / PB.ZSQ, k, lim)
    def to_app(p, n):
        v = np.array([n[0], n[1], n[2] / PB.ZSQ])
        return np.array([p[0], p[1], p[2] * PB.ZSQ]), v / np.linalg.norm(v)
    snap['inside'] = inside_app
    snap['mods'] = [to_app(p, n) + (R.MODS[(i * 5 + seed) % len(R.MODS)],) for i, (p, n) in enumerate(mods)]
    snap['groups'] = [(None, 0)] * len(mods)
    pos0 = TU.maps(0, TU.ZSQ, 1.0, deg=0.0)[0]                   # the approved frame -> the tree's own true frame
    limbs0 = [TU.XLimb(lb, pos0) for lb in snap['limbs']]
    TU.turn(t, 0, snap, zs_out=zs, deg=deg)
    lo, hi = body.mid[1] - body.sc[1] * body.rmax, body.mid[1] + body.sc[1] * body.rmax
    t.yrange = lambda: (lo, hi)
    L = R.norm(E.sun_at(o.get('sun', 0.62)))
    if o.get('world_sun'):
        a_w = math.radians(deg)
        L = np.array([math.cos(a_w) * L[0] - math.sin(a_w) * L[2], L[1], math.sin(a_w) * L[0] + math.cos(a_w) * L[2]])
    a0_ = math.radians(deg)
    Lt = np.array([math.cos(a0_) * L[0] + math.sin(a0_) * L[2], L[1], -math.sin(a0_) * L[0] + math.cos(a0_) * L[2]])
    t.L = L; t.light2 = R.norm((L[0], L[2] - L[1])); t._tones = {}
    H, W = t.H, t.W
    # the dark core: its nearness (shape frame, as p3d_ball; + cy is the tree's frame)
    Yg, Xg = np.mgrid[0:H, 0:W]
    sxg = (Xg - t.ox).astype(float); syg = (Yg - t.oy + t.cy).astype(float)
    ckey = np.full((H, W), -1e9); ytop = np.zeros((H, W))
    for y in np.arange(lo, hi + 0.5, 0.5):
        m = t.inside(sxg, y, syg + y, k=0.92)
        ckey[m] = y + (syg[m] + y) / zs
        ytop[m] = y
    core = ckey > -1e8
    cy = float(t.cy)
    # the clumps as p3d_ball draws them: colours and places first, painted after the wood
    S = M.S
    a_ = math.radians(deg); ca, sa = math.cos(a_), math.sin(a_)
    bx = TU.G.BX
    def tree_frame(q):
        x, z = q[0] - bx, q[2]
        return np.array([bx + ca * x + sa * z, q[1], -sa * x + ca * z])
    jd = o.get('jd', 0.12); jts = o.get('jts', (-1.0, -0.5, 0.0, 0.0, 0.0, 0.5))
    fn = {'smooth': PB.smooth, 'band': PB.band, 'lin': PB.lin}[o.get('fn', 'band')]
    clumps = []
    for j, (p, n, mod) in enumerate(t.mods):
        key = float(p[1] + p[2] / zs)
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
            mm = lf == k
            ys, xs = np.nonzero(mm)
            dx, dy = xs.mean() - cx, ys.mean() - M.C[1]
            ql = q + np.array([ca * dx + sa * 0.5 * dy, -0.5 * dy, -sa * dx + ca * 0.5 * dy])
            d = float(body.normal(ql) @ Lt)
            b = fn(d + rng.uniform(-jd, jd)) + rng.choice(jts)
            if o.get('light', 'body') == 'mix':
                f = math.cos(mod['ang'][k]) * t.light2[0] + math.sin(mod['ang'][k]) * t.light2[1]
                if mod['top'][k]: f = max(f, 0.5)
                b += o.get('side', 0.5) * (1 if f > 0.2 else (0 if f > -0.5 else -1))
            b = round(b * 4) / 4.0
            tk = np.where(role[mm] == M.BODY, b, b - 1.0)
            if o.get('heart', True) and d > o.get('dh', 0.86):
                hv = 6.0 if o.get('heart_add') is None else min(6.0, b + o['heart_add'])
                tk = np.where((role[mm] == M.BODY) & (mod['depth'][mm] >= 1), hv, tk)
            tone[mm] = tk
        ys, xs = np.nonzero(tone > -9)
        Y, X = ys + Y0, xs + X0
        ok = (Y >= 0) & (Y < H) & (X >= 0) & (X < W)
        clumps.append((key, Y[ok], X[ok], np.clip(tone[ys[ok], xs[ok]], 1.0, len(t.ramp) - 1)))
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
    # the crown's nearness where it is opaque (the core; a clump's leaves): what the wood is tested against
    front = np.where(core, ckey + cy, -1e18)
    for key, Y, X, c in clumps:
        np.maximum.at(front, (Y, X), key + cy + LIFT_WOOD)
    tubes = build_tubes(t, limbs0, getattr(t, 'base', '122'), o.get('roots', 'short'), o.get('root_reach'), o.get('root_thick'), o.get('root_rise', 1.0))
    bare = bool(o.get('bare'))
    if bare:                     # the skeleton alone (no crown, no crown's shadow)
        core = np.zeros((H, W), bool); clumps = []; front = None
    tv, layers, wnear, tid = wood_render(tubes, deg, bx, t.ox, t.oy, H, W, L, None if bare else t._crown_shade_px, front)
    gsh = ground_shadow_tubes(tv, L, t.ox, t.oy, H, W)
    if not bare: gsh |= crown_shadow(t)
    out = {}
    for ol in ('n', 'h'):
        step, hull = wood_look(layers, wnear, tid, ol, t.oy)
        img = np.zeros((H, W, 3), np.uint8); img[:] = KEY_G
        img[gsh] = KEY_S
        near = np.full((H, W), -1e18)
        wm = step >= 0
        img[wm] = bark_colour(t.bark, step[wm]); near[wm] = wnear[wm]
        hm = hull > -1e17
        img[hm] = bark_colour(t.bark, np.full(int(hm.sum()), OUTLINE_LOW)); near[hm] = hull[hm]
        zwood = near.copy()
        cm = core & (ckey + cy > zwood)
        img[cm] = core_col[cm]; near[cm] = ckey[cm] + cy
        zbuf = np.full((H, W), -1e9)
        zcore = np.where(core, ckey, -1e9)
        leaf = np.zeros((H, W), bool)
        for key, Y, X, c in clumps:
            vis = (key >= zbuf[Y, X]) & (key + PB.LIFT >= zcore[Y, X]) & (key + cy + LIFT_WOOD >= zwood[Y, X])
            Yv, Xv, cv = Y[vis], X[vis], c[vis]
            img[Yv, Xv] = t.colour(cv); zbuf[Yv, Xv] = key; leaf[Yv, Xv] = True; near[Yv, Xv] = key + cy
        out[ol] = (img, near, leaf | cm)
    return dict(out=out, ox=t.ox, oy=t.oy, cy=cy, core=core, wood=tid >= 0, ntubes=len(tubes), bark=np.array(t.bark),
                L=L, tall=None)


def spruce(o):
    """p3d_spruce.job's spruce (the sixth round's gifc*) with its trunk and roots as tubes."""
    import p3d_spruce as PS
    import export_pr2 as E2, feet25 as F
    F.install()
    import conifer24 as C24, conifer21 as C, all23 as A, render7 as R, render16 as G, turn24 as TU
    PS._WIDEN = o.get('widen'); PS._BASE = o.get('base')
    PS.ZS_PLACES = C.ZS = float(o.get('zs', 0.45))
    if PS._SPEC0 is None: PS._SPEC0 = C.CSPEC[PS.KEY]
    sp_ = list(PS._SPEC0); sp_[6] = o.get('spacing', PS._SPEC0[6])
    sp_[3] = o.get('hc', PS._SPEC0[3])
    sp_[4] = PS._SPEC0[4] - o.get('drop', 0.0) - o.get('lower', 0.0); C.CSPEC[PS.KEY] = tuple(sp_)
    import look24 as LK0
    LK0.W, LK0.H = o.get('canvas', (440, 600)); A.MARGIN = o.get('margin', 66)
    for k_ in [k_ for k_ in R.SHAPES if k_.startswith('conifer:')]: del R.SHAPES[k_]
    C.VIEW = np.array([0.0, C.ZS, 1.0]) / math.hypot(C.ZS, 1.0); C.SUP = np.array([0.0, 1.0, -C.ZS]) / math.hypot(C.ZS, 1.0)
    import pine_pr2 as P2_
    P2_._ORIG['zs'] = C.ZS
    import all23 as A_, shapes24 as S24, trees22 as TR, look24 as LK, pine_pr2 as P2
    A_._taller(); S24.use3d(True); P2.install(); P2.squash(PS.KEY)
    if not getattr(C.Conifer, '_widen_patched', False):
        def _tiers_w(self, _t0=C.Conifer._tiers):
            out = _t0(self)
            if PS._WIDEN and self.form == 'cone':
                for k, f in enumerate(PS._WIDEN, 1):
                    if k < len(out): out[k]['R'] = max(out[k]['R'], f * out[0]['R'])
            if PS._BASE and self.form == 'cone': out[0]['R'] *= PS._BASE
            return out
        C.Conifer._tiers = _tiers_w; C.Conifer._widen_patched = True
    t = TR.conifer(PS.KEY, o.get('s', 1.0), W=LK.W, H=LK.H, seed=11, wide=o.get('wide', 1.5), tiers_k=o.get('tiers_k', 1.5))
    snap = C24.snapshot(t)
    rng0 = random.Random(o.get('seed', 1) * 7919 + 17)
    jy0, ja0, jl0, jdr0, jr0 = o.get('jy', 0.0), math.radians(o.get('ja', 0.0)), o.get('jl', 0.0), o.get('jdroop', 0.0), o.get('jr')
    for g in snap['geom']:
        if g['top']: continue
        root, tip = g['root'].copy(), g['tip'].copy(); h = tip - root
        Lh, ph = math.hypot(h[0], h[2]), math.atan2(h[2], h[0]); d0 = -h[1] / max(Lh, 1e-6)
        root[1] += rng0.uniform(-jy0, jy0)
        ph += rng0.uniform(-ja0, ja0) * (1.0 if jr0 is None else min(1.0, jr0 / max(ja0 * Lh, 1e-6)))
        Lh *= 1.0 + rng0.uniform(-jl0, jl0)
        g['root'], g['tip'] = root, root + np.array([Lh * math.cos(ph), -d0 * Lh, Lh * math.sin(ph)])
        g['jturn'] = rng0.uniform(-ja0, ja0) if jr0 is not None else 0.0
        g['jdroop'] = rng0.uniform(-jdr0, jdr0)
    limbs0 = list(snap['limbs'])                    # no squash (zs 1): the tree's own true frame
    deg = float(o.get('deg') or 0.0)
    C24.turn(t, 0, snap, deg=o.get('deg'))
    L = R.norm(E2.sun_at(o.get('sun', 0.62)))
    if o.get('world_sun'):
        a_w = math.radians(deg)
        L = np.array([math.cos(a_w) * L[0] - math.sin(a_w) * L[2], L[1], math.sin(a_w) * L[0] + math.cos(a_w) * L[2]])
    t.L = L; t.light2 = R.norm((L[0], L[2] - L[1])); t._tones = {}
    S = PS.source(o.get('src', 6), o.get('hatch', 0))
    f = S['f']
    droop = C.CSPEC[PS.KEY][10]
    Lc = o.get('len', 1.0) * f.length / float(np.linalg.norm(PS.cam(PS.branch_dir(math.pi / 2, droop))))
    mods = []
    jr = o.get('jr')
    ys_ = [m['ctr'][1] for _, _, m in t.mods if not m['top']]
    ylo, yhi = min(ys_), max(ys_)
    for ctr, up, m in t.mods:
        m = dict(m)
        if m['top']:
            dvec = dbr = PS.UP.copy()
            root, tip = m['root'], m['tip']
        else:
            root, tip = m['root'].copy(), m['tip'].copy()
            h = tip - root
            Lh, ph = math.hypot(h[0], h[2]), math.atan2(h[2], h[0])
            d0 = -h[1] / max(Lh, 1e-6)
            dbr = PS.unit(tip - root)
            hy = (m['ctr'][1] - ylo) / max(1.0, yhi - ylo)
            d1 = d0 + o.get('droop', 0.0) * (1.0 - hy) + o.get('droop_top', 0.0) * hy
            d1 += m.get('jdroop', 0.0); tw = m.get('jturn', 0.0)
            dvec = PS.branch_dir(ph + tw, d1)
            m['dir'] = dvec
        sc = o.get('leader', 0.8) if m['top'] else 1.0
        if not m['top'] and o.get('shrink', True):
            sc = float(np.clip(m.get('R', 99.0) / (0.8 * Lc), o.get('smin', 0.5), 1.0))
        la = float(np.linalg.norm(Lc * sc * PS.cam(dbr)))
        a_s, b_s = t.scr(m['root']), t.scr(m['tip'])
        if m['top']:
            r = b_s - Lc * sc * PS.cam(dbr); r3 = tip - Lc * sc * dbr
        elif m.get('R', 99.0) < 0.75 * la:
            r = a_s; r3 = root
        else:
            r = b_s - Lc * sc * PS.cam(dbr); r3 = tip - Lc * sc * dbr
        c = PS.card(S, r, dvec, m['top'], Lc, fold=math.radians(o.get('fold', 0.0)), roll0=math.radians(o.get('roll', 0.0)),
                    redraw=o.get('redraw', True), scale=sc, strokes=o.get('strokes', True),
                    mirror=bool(o.get('mirror', True)) and dvec[0] > 0)
        if c is None: continue
        m['frond'], m['org'] = c
        t3 = r3 + Lc * sc * dvec                     # the card's tip in 3D
        m['n01'] = (float(r3[1] + r3[2]), float(t3[1] + t3[2]))
        mods.append((m['ctr'], up, m))
    mods.sort(key=lambda q: q[2]['depth'])
    t.mods = mods
    t._cover = None
    H, W = t.H, t.W
    core = t.core()
    cy = float(t.cy)
    Yg, Xg = np.mgrid[0:H, 0:W]
    sxg = (Xg - t.ox).astype(float); syg = (Yg - t.oy + cy).astype(float)
    ckey = np.full((H, W), -1e9)
    lo, hi = t.yrange()
    for y in np.arange(lo, hi + 0.5, 0.5):
        mm = t.inside(sxg, y, syg + y, k=t.core_k) & core
        ckey[mm] = 2 * y + cy + syg[mm]
    fr = []
    for p, n, mod in t.mods:
        Y, X, c = t.module_pixels(p, n, mod)
        cd = mod['frond']; X0, Y0 = mod['org']
        u = cd.u[Y - Y0, X - X0]
        n0, n1 = mod['n01']
        fr.append((Y, X, c, n0 + np.nan_to_num(u, nan=0.5) * (n1 - n0)))
    front = np.where(core, ckey, -1e18)
    for Y, X, c, nr in fr:
        np.maximum.at(front, (Y, X), nr + 2.0)
    tubes = build_tubes(t, limbs0, getattr(t, 'base', '122'), o.get('roots', 'short'), o.get('root_reach'), o.get('root_thick'), o.get('root_rise', 1.0))
    bx = G.BX
    tv, layers, wnear, tid = wood_render(tubes, deg, bx, t.ox, t.oy, H, W, L, t._crown_shade_px, front)
    gsh = crown_shadow(t) | ground_shadow_tubes(tv, L, t.ox, t.oy, H, W)
    out = {}
    for ol in ('n', 'h'):
        step, hull = wood_look(layers, wnear, tid, ol, t.oy)
        img = np.zeros((H, W, 3), np.uint8); img[:] = KEY_G
        img[gsh] = KEY_S
        near = np.full((H, W), -1e18)
        wm = step >= 0
        img[wm] = bark_colour(t.bark, step[wm]); near[wm] = wnear[wm]
        hm = hull > -1e17
        img[hm] = bark_colour(t.bark, np.full(int(hm.sum()), OUTLINE_LOW)); near[hm] = hull[hm]
        zwood = near.copy()
        cm = core & (ckey > zwood)
        img[cm] = t.ramp[1]; near[cm] = ckey[cm]
        leaf = cm.copy()
        for Y, X, c, nr in fr:
            vis = nr + 2.0 >= zwood[Y, X]
            img[Y[vis], X[vis]] = t.colour(c[vis]); near[Y[vis], X[vis]] = nr[vis]; leaf[Y[vis], X[vis]] = True
        out[ol] = (img, near, leaf)
    return dict(out=out, ox=t.ox, oy=t.oy, cy=cy, core=core, wood=tid >= 0, ntubes=len(tubes), bark=np.array(t.bark), L=L)


def job(a):
    out, name, o = a
    path = os.path.join(out, name + '.npz')
    if os.path.exists(path): return name, 0.0
    t0 = time.time()
    r = oak(o) if o['tree'] == 'oak' else spruce(o)
    np.savez_compressed(path, img_n=r['out']['n'][0], near_n=r['out']['n'][1].astype(np.float32), crown_n=r['out']['n'][2],
                        img_h=r['out']['h'][0], near_h=r['out']['h'][1].astype(np.float32), crown_h=r['out']['h'][2],
                        ox=r['ox'], oy=r['oy'], core=r['core'], wood=r['wood'], ntubes=r['ntubes'])
    return name, round(time.time() - t0, 1)


LOWER = {'oak': 18.0, 'spruce': 12.0}      # the crown lowered so that the tree and its trunk show as tall as approved


def jobs():
    import p3d_ball as PB, p3d_spruce as PS
    J = {}
    for i in range(48):
        J['oak_%02d' % i] = dict(PB.JOBS2['gifc%02d' % i], tree='oak', lower=LOWER['oak'])
        J['spruce_%02d' % i] = dict(PS.JOBS2['gifc%02d' % i], tree='spruce', lower=LOWER['spruce'])
    for i in range(48):
        J['oakB_%02d' % i] = dict(J['oak_%02d' % i], bare=True)                        # the oak's skeleton alone
    for i in range(0, 48, 6):
        J['oakH_%02d' % i] = dict(J['oak_%02d' % i], lower=0.0)                        # the crowns at their approved height
        J['spruceH_%02d' % i] = dict(J['spruce_%02d' % i], lower=0.0)
        J['oakR_%02d' % i] = dict(J['oak_%02d' % i], roots='feet25')                   # the roots as feet25 has them
        J['spruceR_%02d' % i] = dict(J['spruce_%02d' % i], roots='feet25')
    return J


if __name__ == '__main__':
    out = sys.argv[1]
    nw = int(sys.argv[2]) if len(sys.argv) > 2 else 4
    only = sys.argv[3].split(',') if len(sys.argv) > 3 else None
    os.makedirs(out, exist_ok=True)
    J = jobs()
    todo = [(out, n, o) for n, o in J.items() if (n in only if only else True)]
    if nw <= 1:
        for a in todo: print(*job(a), flush=True)
    else:
        with Pool(nw, maxtasksperchild=1) as p:      # the generator's modules keep state: a fresh worker a job
            for r in p.imap_unordered(job, todo):
                print(*r, flush=True)
