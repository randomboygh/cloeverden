"""Plan steps 2 and 4 of the pseudo-3D trees (the library's planning/trees-pseudo-3d/plan.md): the oak, the spruce, the fir,
the larch and the pine as their approved mockups build them, written as the data the game draws them from in 3D
(src/client/world/tree_volumes.gd, shaders/tree_volume.gdshader):
  oak     p3d_ball.py's job gifc: the crown one bumpy body (Ball), the leaf clumps set over it (Ball.place), the dark
          core the same body x 0.92, lit leaf by leaf by the body's normal where the leaf lies (the game's shader keeps
          the rule: p3d_ball.job, light 'mix', fn 'lin', SM5);
  spruce  p3d_spruce.py's job h6_d9: frond 6 of reference 124 with needle strokes (hatch 4) laid in 3D along every
          branch of the approved tiers (widened W5, base B5, the crown 9 px lower, each frond's random its own), the
          dark core the tiers' shape x 0.7.
  fir, larch  as the spruce (p3d_conifers.py's fir_NN, larch_NN: p3d_tubes.spruce with their own generator data,
          conifer21.CSPEC): the fronds along a tier SPACING_K of the generator's spacing apart, the cone as wide and
          the crown as low (CONES, LOWER) as the game's pictures were;
  pine    p3d_conifers.py's pineC_NN (the user's pick Б «пышнее», 2026-11-28 23:58 MSK): pine_pr2's whorls with no
          depth squash, at the end of every twig a tuft of the same frond (1.5 x the fronds of the game's caps, each
          1.25 x its spoke), the umbrellas round a whorl one per 3.5 x their twigs, the crown raised 31 px so that the
          bare trunk under it stays as the game's; an umbrella's fronds lit together as one ball (conifer21's rule:
          each pixel by its place in the ellipse the umbrella covers on the screen, BALL_WRAP up), no dark core; its
          trunk shows the bark's relief down to pine_pr2.RELIEF_R.
The trunk, the limbs and the roots are tubes as p3d_tubes.py (plan step 1) lays them: the generator's limbs in the true
frame, the trunk's foot carried down into the ground widening as the reference's foot, feet25's roots shorter and
thicker at the trunk ('short'), the crowns lowered (LOWER) so that the trunk shows as tall as approved.
Every look of look.yaml (3 sizes x 2 variants) is built at its size the way the generator builds the approved tree's
(h = s^(2/3)): the oak's crown (x h, its clumps keep their pixel size: fewer on a smaller tree), the spruce's tiers
(conifer21). Writes content/plants/<key>/tree/volume.yaml and a `volume:` line in its look.yaml.

volume.yaml (the tree's own frame: x right, y up from the ground, z
toward the camera at turn 0, the trunk's axis at x = z = 0; arrays base64, float32 little-endian or bytes):
  codes: [w, h, RGBA8 bytes]  the drawings as codes. A leaf module's texel (8 modules of 30 x 30 in a row, as
          render7.MODS: 4 layouts, then the same mirrored): red, green 128 + the leaf's middle from the module's
          middle (px, x right, y down), blue the leaf's angle about the middle (256ths of a turn, y down), alpha 128 +
          role (bits 0..1: 0 outline, 1 body, 2 vein) + 4 its inside (1 px or more from its edge) + 8 a leaf on top
          (in the middle) + 16 a leaf + 32 the dark disc under the leaves. A frond's texel: red 1 a stroke (needles,
          the rachis), 2 its body (with its contour, drawn again after the turn); 0 nothing.
  modules: [x, y, size, middle x, middle y, count]       where the leaf modules are in `codes`
  frond: [x, y, w, h, root x, root y, axis x, axis y, length, half width on the right, on the left, length in 3D]
          where the frond is in `codes`, its rachis (root -> tip, px of the drawing) and how long it is laid
  bark: [x, y, w, h]  where the bark map is in `codes` (p3d_tubes.bark_wrap: red the relief 0..4, 0..2 a crevice, 3 a
          plate, 4 a plate's raised edge; w columns round a tube, a row a px along it, wrapping)
  looks: one per size and variant, in look.yaml's order: size, variant; reach [y, half height, radius] (world
          units): a spheroid about the axis holding the whole crown (the shadow's casters sink to its far side);
          quads, cards, tubes: how many quads its mesh has, the first `cards` of them its clumps or fronds, the last
          `tubes` its trunk, limbs and roots (the game draws them apart, their outline round them all); then its
          corners (4 a quad, the game's mesh takes them as they are: tree_volume.gdshader), each array base64 float32:
    pos     x, y, z (world units): a clump's middle, a frond's root, the core's and the tubes' corners
    nrm     x, y, z: a clump's body normal, a frond's direction, the core's and the tubes' normals
    uv      a clump's corner (0 / 1, 0 / 1), a frond's (along the rachis -0.08 / 1.08, across -1 / 1), a tube's bark
            (around 0..1; along px, from the tube's own row of the bark map)
    custom  kind + 8 x its bits (0 a clump + 8 x its module, 1 a frond + 8 x (1 the leader + 2 a frond of an inner
            ring + 4 a pine's tuft, lit as its umbrella's ball), 2 the oak's core, 3 the spruce's core (the fir's,
            the larch's), 4 a tube + 8 x (1 its bark's relief down to RELIEF_LOW: the pine's trunk, + 2 in its own
            crown's shade: the pine's wood)), then a clump's curvature (how fast the body's normal turns across it,
            1 / px) and its own random, a frond's scale and slope (its crown normal's angle over the ground, radians),
            a tube's radius (px) and its shade word (the pine's wood, crown_shades(): its azimuth round the axis in
            256ths of a turn + 256 x a bit for each of SHADE_AZ suns round the tree its own crown hides; else 0);
            last the height over the foot (world units, below 0 for a root in the ground; the shader finds the
            foot's level from it). A pine's tuft packs whole numbers into its two (exact in a float32): its scale x
            64 + 256 x its umbrella's ellipse half width on the screen (px x 2) + 65536 x its half height (px x 2);
            and where the umbrella's middle is from the frond's root, (a, b, c) px along the frond's direction, its
            side (direction x up) and up, each + 128: a + 256 b + 65536 c (ball()).

Run from tools/art/trees/src:  python3 export_p3d.py [repo root] [oak,spruce,fir,larch,pine]
(each species in a process of its own: the generator's modules keep state, some of it only a fresh process resets)"""
import sys, os, math, base64, random
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

SIZES = (0.42, 0.68, 1.0)
VARIANTS = 2
OAK_JOB = 'gifc00'          # p3d_ball.JOBS2: the approved oak (its turn, deg, is the game's to make)
SPRUCE_JOB = 'h6_d9'        # p3d_spruce.JOBS2: the approved spruce
RING_STEP = {'trunk': (7.0, 0.75), 'limb': (6.0, 0.75), 'root': (4.0, 1.5)}   # px along a tube between its rings, and
                            # the change of radius (px) that takes a ring sooner (the trunk's foot widening)
TUBE_MIN_R = 0.6            # thinner limbs (twigs) are left out
TUBE_BEND = 0.97            # a ring where a tube turns more than this (the cosine) since the last ring
LOWER = {'oak': 18.0, 'spruce': 12.0, 'fir': 8.0, 'larch': 20.0}   # p3d_tubes.LOWER, p3d_conifers.CONE: the crowns
                            # lowered (px at full size)
SPACING_K = 10.0 / 12.0     # p3d_conifers.SPACING_K: the fir's and the larch's fronds as the spruce's honest spacing
CONES = {'fir': dict(wide=1.5, drop=0.0), 'larch': dict(wide=1.5, drop=0.0)}   # p3d_conifers.CONE: wide and lowered as
                            # the game's pictures (the spruce's own: SPRUCE_JOB)
PINE_JOB = {'raise': 31.0, 'len': 1.25, 'nk': 1.5, 'umb_gap': 3.5, 'roll': 20.0, 'hatch': 4}   # p3d_conifers' pineC:
                            # the crown raised (px), a frond x its spoke, x the fronds a cap, conifer21.UMB_GAP
BARK_ROWS = 128             # rows of the bark map (p3d_tubes.bark_wrap: 1 a px along a tube, W_TEX columns round it)
BARK_SEED = {'oak': 7, 'spruce': 11, 'fir': 13, 'larch': 17, 'pine': 19}
KEYS = ('oak', 'spruce', 'fir', 'larch', 'pine')
BALL_VIEWS = 48             # the camera turns an umbrella's ellipse is measured at (ball())
SHADE_SUN = 0.40            # the pine's wood's crown shade: the sun this high (export_pr2.sun_at, the mockup's GIF_SUN:
SHADE_AZ = 16               # 47 degrees) at this many azimuths round the tree (crown_shades)
ROOTS = 'short'             # p3d_tubes.build_tubes: the roots shorter and thicker at the trunk


def b64(a):
    return base64.b64encode(np.ascontiguousarray(a).tobytes()).decode('ascii')


def f32(a):
    return b64(np.asarray(a, '<f4').reshape(-1))


# ------------------------------------------------------------------ tubes
def _frame(T):
    ref = np.array([0.0, 1.0, 0.0]) if abs(T[1]) < 0.9 else np.array([1.0, 0.0, 0.0])
    e1 = np.cross(T, ref); e1 /= np.linalg.norm(e1)
    e2 = np.cross(T, e1)
    return e1, e2


def tube_quads(pts, rs, sides, along0=0.0, hidden=None, flag=0):
    """Quads of a tube through points pts (n x 3) of radii rs, `sides` faces round: 4 corners x 10 numbers (the
    position, the normal, the bark's around and along, the radius, `flag`: the tube's bits); a stretch whose two ends
    `hidden` says are hidden (inside the crown's dark core) left out."""
    pts = np.asarray(pts, float); n = len(pts)
    if n < 2: return []
    T = np.gradient(pts, axis=0); T /= np.maximum(np.linalg.norm(T, axis=1), 1e-9)[:, None]
    e1, e2 = _frame(T[0])
    frames = []
    for i in range(n):        # parallel transport, so the faces do not twist
        if i:
            e1 = e1 - T[i] * float(e1 @ T[i]); e1 /= max(1e-9, np.linalg.norm(e1))
            e2 = np.cross(T[i], e1)
        frames.append((e1.copy(), e2.copy()))
    seg = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]) + along0
    out = []
    for i in range(n - 1):
        if hidden is not None and hidden(pts[i], rs[i]) and hidden(pts[i + 1], rs[i + 1]): continue
        for j in range(sides):
            q = []
            for ii, jj in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)):
                a = math.tau * jj / sides
                e1, e2 = frames[ii]
                nv = math.cos(a) * e1 + math.sin(a) * e2
                p = pts[ii] + rs[ii] * nv
                q.append([*p, *nv, jj / sides, seg[ii], rs[ii], flag])
            out.append(q)
    return out


def rings(C, r, step, widen):
    """Which of a tube's dense points (p3d_tubes.Tube: every 0.35 px) become its rings: one every `step` px along it,
    sooner where it turns or its radius changes by `widen`, and its last."""
    T = np.gradient(C, axis=0); T /= np.maximum(np.linalg.norm(T, axis=1), 1e-9)[:, None]
    arc = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))])
    out = [0]
    for i in range(1, len(C) - 1):
        j = out[-1]
        if arc[i] - arc[j] >= step or abs(r[i] - r[j]) >= widen or float(T[i] @ T[j]) < TUBE_BEND:
            out.append(i)
    out.append(len(C) - 1)
    return np.array(out)


def rings_fit(C, r, tol=0.25, rtol=0.25):
    """Which of a tube's dense points become its rings: as few as keep each stretch between two rings, a straight
    cone, within tol px of the tube's middle line and rtol px of its radius (the bark's place along it and its normals
    are exact on a straight stretch: a straight trunk needs rings only where its taper bends)."""
    n = len(C)
    out = [0]
    i0 = 0
    while i0 < n - 1:
        best = i0 + 1
        for j in range(i0 + 2, n):
            seg = C[j] - C[i0]
            P = C[i0 + 1:j] - C[i0]
            u = np.clip(P @ seg / max(float(seg @ seg), 1e-9), 0.0, 1.0)
            rr = r[i0] + (r[j] - r[i0]) * np.arange(1, j - i0) / (j - i0)
            if np.linalg.norm(P - np.outer(u, seg), axis=1).max() > tol or np.abs(r[i0 + 1:j] - rr).max() > rtol:
                break
            best = j
        out.append(best)
        i0 = best
    return np.array(out)


def wood(t, limbs0, hidden=None, relief=False, fit=False, shade=False):
    """The tree's trunk, limbs and roots as p3d_tubes.build_tubes lays them (the tree's true frame, x from the picture's
    origin), as quads in the tree's own frame (the axis at x = 0); twigs thinner than TUBE_MIN_R left out. relief: the
    trunk shows the bark's relief down to the shader's RELIEF_LOW (the pine's, pine_pr2.RELIEF_R; a tube's flag 1).
    fit: the rings as few as the tube's shape needs (rings_fit: the pine's ~150 crooked limbs and twigs and its
    straight trunk had twice the spruce's quads), else every RING_STEP px. shade: the wood takes its own crown's shade
    (the shader's CROWN_SHADE, a tube's flag 2: the pine's limbs and twigs seen among its tufts)."""
    import p3d_tubes as PT, render16 as G
    out = []
    for k, tb in enumerate(PT.build_tubes(t, limbs0, getattr(t, 'base', '122'), ROOTS)):
        idx = rings_fit(tb.C, tb.r) if fit else rings(tb.C, tb.r, *RING_STEP[tb.kind])
        idx = idx[tb.r[idx] >= TUBE_MIN_R]
        if len(idx) < 2: continue
        pts = tb.C[idx] - np.array([G.BX, 0.0, 0.0])
        # each tube's bark from its own row of the species' bark map (p3d_tubes gives each its own map)
        along0 = float(tb.v[idx[0]]) + random.Random(int(tb.seed) * 7919 + k).randrange(BARK_ROWS)
        out += tube_quads(pts, tb.r[idx], sides_of(float(tb.r[idx].max()), tb.kind), along0=along0, hidden=hidden,
                          flag=(1 if relief and tb.kind == 'trunk' else 0) + (2 if shade else 0))
    return out


def sides_of(r, kind):
    """Faces round a tube of greatest radius r px: a trunk 12 (8 under 6 px), so that its outline is a circle's within a
    pixel from every side (with 6 it came up to 13 % narrower than the mockup's round trunk); limbs and roots 6, 4, 3."""
    if kind == 'trunk' and r > 3.0:
        return 12 if r > 6.0 else 8
    return 6 if r > 3.0 else (4 if r > 1.5 else 3)


# ------------------------------------------------------------------ the oak
def oak_codes():
    import render7 as R, module5 as M
    S, C = M.S, M.C
    img = np.zeros((S, S * len(R.MODS), 4), np.uint8)
    for m, mod in enumerate(R.MODS):
        lf, role, depth, flip = mod['leaf'], mod['role'], mod['depth'], mod['flip']
        dsk = R.DISC[flip]
        cx = S - 1 - C[0] if flip else C[0]
        for y in range(S):
            for x in range(S):
                k = lf[y, x]
                a = 128
                px = img[y, m * S + x]
                if k >= 0:
                    ys, xs = np.nonzero(lf == k)
                    dx, dy = xs.mean() - cx, ys.mean() - C[1]
                    px[0] = int(np.clip(round(128 + dx), 0, 255)); px[1] = int(np.clip(round(128 + dy), 0, 255))
                    px[2] = int(round(mod['ang'][k] / math.tau * 256)) % 256
                    a += int(role[y, x]) | (4 if depth[y, x] >= 1 else 0) | (8 if mod['top'][k] else 0) | 16
                if dsk[y, x]: a |= 32
                px[3] = a
    return img, [0, 0, S, cx_of(False), C[1], len(R.MODS)]


def cx_of(flip):
    import module5 as M
    return M.S - 1 - M.C[0] if flip else M.C[0]


def curvature(body, q, n):
    """How fast the body's normal turns per px of a step across the clump (the game turns a leaf's normal by its
    place on the clump's card this much)."""
    e1, e2 = _frame(n)
    ks = []
    for e in (e1, -e1, e2, -e2):
        d = 7.0 * e
        m = body.normal(q + d)
        ang = math.acos(max(-1.0, min(1.0, float(m @ n))))
        ks.append(math.tan(min(ang, 1.2)) / 7.0)
    return float(np.mean(ks))


def oak_look(s, v):
    import p3d_ball as PB
    import export_pr1 as E, feet25 as F, render7 as R, species19 as SP, turn24 as TU, render16 as G
    F.install()
    o = PB.JOBS2[OAK_JOB]
    h = s ** (2 / 3)
    seed = 1 + 7 * v
    width = (o['width'] - 2 * PB.LEAF_R) * h + 2 * PB.LEAF_R
    body, mods = PB.sized(o['R0'] * h, o['kh'], o['amp'], seed, width, o['dmin'],
                          **{k: o[k] for k in ('lobes', 'small', 'kb', 'sepb') if k in o})
    hc = (o['hc'] - LOWER['oak']) * h
    cy0 = hc - body.kh * body.R
    shape = 'ball:%.2f:%.3f:%.1f:%d' % (body.R, body.kh, cy0, seed)
    R.SHAPES[shape] = dict(label='шар', parts=[R.Part(R.ellipsoid(body.kh * body.R), body.R, PB.ZSQ * body.R)], cy=cy0, cut=0)
    spec = SP.SPEC['oak']
    SP.SPEC['oak'] = (spec[0], shape, 1.0 / h, 1.0 / h) + tuple(spec[4:])
    try:
        t = E.build('oak', s, v, lower=False)
    finally:
        SP.SPEC['oak'] = spec
    bx, cy = G.BX, float(t.cy)
    def local(p):          # the body's frame (y from its lowest point) -> the tree's
        return np.array([p[0] - bx, p[1] + cy, p[2]])
    cards = []
    for i, (p, n) in enumerate(mods):
        m = (i * 5 + seed) % len(R.MODS)
        cards.append([*local(p), *n, m, curvature(body, p, n)])
    # the dark core: the body x 0.92, its normals the body's
    core = []
    nu, nv = 14, 9
    for j in range(nv):
        for i in range(nu):
            q = []
            for ii, jj in ((i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)):
                ph = -math.pi / 2 + math.pi * jj / nv; th = math.tau * ii / nu
                u = np.array([math.cos(ph) * math.cos(th), math.sin(ph), math.cos(ph) * math.sin(th)])
                P = body.mid + 0.92 * float(body.rho(u)) * body.sc * u
                nrm = body.normals(P[None, :])[0]
                q.append([*local(P), *nrm])
            core.append(q)
    # the trunk, the limbs and the roots as tubes (true depth: the approved frame's z / ZSQ, as p3d_tubes)
    pos0 = TU.maps(0, TU.ZSQ, 1.0, deg=0.0)[0]
    limbs0 = [TU.XLimb(lb, pos0) for lb in TU.snapshot(t)['limbs']]
    def hidden(p, r):     # inside the dark core (body x 0.92) by more than its own radius
        q = np.array([p[0] + bx, p[1] - cy, p[2]])
        return bool(body.level(q) < 0.92 - (r + 1.0) / body.R)
    tubes = wood(t, limbs0, hidden)
    lo = body.mid[1] - body.sc[1] * body.rmax + cy; hi = body.mid[1] + body.sc[1] * body.rmax + cy
    rad = max(math.hypot(c[0], c[2]) for c in cards) + PB.LEAF_R + 2
    reach = [(lo + hi) / 2, (hi - lo) / 2 + PB.LEAF_R + 2, rad]
    return dict(size=s, variant=v, cards=cards, core=core, tubes=tubes, reach=reach)


# ------------------------------------------------------------------ the spruce
TIER_GAP_JITTER = 0.12      # a gap between two tiers off the even one, a part of it
TIER_R_JITTER = 0.04        # a tier's radius off its even taper, a part of it
TIER_R_STEP = 1.0           # each tier at least this much (px) narrower than the one under it


def _even_tiers(tiers, PS):
    """conifer21's tiers of a cone, laid evenly (user 2026-11-28 23:37 MSK: a tier about the 4th from the bottom seemed
    missing and its place lay in shade): the mockup's widening of the 2nd and 3rd tiers to the lowest one's width
    (PS._WIDEN) over its 4th a narrow odd one (conifer21's x 0.88 every other tier) left a step. The lowest and the
    highest tier stay where conifer21 lays them, those between at even gaps; the radii narrow evenly by the height,
    from the lowest tier's (x PS._BASE, as the mockup's) to the highest one's; each a little off (TIER_*_JITTER,
    drawn from the tree's own numbers, so conifer21's random draws stay as they were) and each narrower than the
    one under it."""
    def laid(self):
        out = tiers(self)
        n = len(out)
        if self.form != 'cone' or n < 3:
            return out
        y0, y1 = out[0]['y'], out[-1]['y']
        r0 = (self.Rb + 2.0) * (PS._BASE or 1.0)
        r1 = self.Rb * (1.0 / n) ** 0.9 + 2.0
        rng = random.Random(int(round(y0 * 1000.0)) * 31 + n)
        gaps = [1.0 + rng.uniform(-TIER_GAP_JITTER, TIER_GAP_JITTER) for _ in range(n - 1)]
        y = y0
        for k in range(n):
            if k:
                y = y1 if k == n - 1 else y + (y1 - y0) * gaps[k - 1] / sum(gaps)
            r = r1 + (r0 - r1) * max(0.0, 1.0 - (y - y0) / (y1 - y0)) ** 0.9
            if k:
                r = min(r * (1.0 + rng.uniform(-TIER_R_JITTER, TIER_R_JITTER)), out[k - 1]['R'] - TIER_R_STEP)
            out[k]['y'], out[k]['R'] = y, (r if k < n - 1 else r1)
        return out
    return laid


_SPEC0 = {}                 # conifer21.CSPEC as the generator has it, a species' before its first build here


def spec0(key):
    import conifer21 as C
    return _SPEC0.setdefault(key, C.CSPEC[key])


def spruce_build(s, v, key='spruce'):
    """p3d_spruce.job's tree for SPRUCE_JOB, at size s and variant v (the tree's seed 11 + 7 v, as export_pr2); the fir
    and the larch (key) as p3d_conifers.py builds them: the spruce's job with their own generator data, CONES and
    LOWER."""
    import p3d_spruce as PS
    import feet25 as F
    F.install()
    import conifer24 as C24, conifer21 as C, all23 as A, render7 as R
    PS.KEY = key
    o = dict(PS.JOBS2[SPRUCE_JOB], seed=1 + v)
    if key in CONES:
        o.update(CONES[key], spacing=spec0(key)[6] * SPACING_K)
    PS._WIDEN = o.get('widen'); PS._BASE = o.get('base')
    PS.ZS_PLACES = C.ZS = float(o.get('zs', 0.45))
    PS._SPEC0 = spec0(key)
    sp_ = list(PS._SPEC0); sp_[6] = o.get('spacing', PS._SPEC0[6]); sp_[3] = o.get('hc', PS._SPEC0[3])
    sp_[4] = PS._SPEC0[4] - o.get('drop', 0.0) - LOWER[key]; C.CSPEC[PS.KEY] = tuple(sp_)
    for k_ in [k_ for k_ in R.SHAPES if k_.startswith('conifer:')]: del R.SHAPES[k_]
    C.VIEW = np.array([0.0, C.ZS, 1.0]) / math.hypot(C.ZS, 1.0); C.SUP = np.array([0.0, 1.0, -C.ZS]) / math.hypot(C.ZS, 1.0)
    import pine_pr2 as P2_
    P2_._ORIG['zs'] = C.ZS
    import all23 as A_, shapes24 as S24, trees22 as TR, look24 as LK, pine_pr2 as P2
    A_._taller(); S24.use3d(True); P2.install(); P2.squash(PS.KEY)
    if not getattr(C.Conifer, '_widen_patched', False):
        C.Conifer._tiers = _even_tiers(C.Conifer._tiers, PS); C.Conifer._widen_patched = True
    t = TR.conifer(PS.KEY, s, W=LK.W, H=LK.H, seed=11 + 7 * v, wide=o.get('wide', 1.5), tiers_k=o.get('tiers_k', 1.5))
    snap = C24.snapshot(t)
    rng0 = random.Random(o['seed'] * 7919 + 17)
    jy0, ja0, jl0, jdr0, jr0 = o.get('jy', 0.0), math.radians(o.get('ja', 0.0)), o.get('jl', 0.0), o.get('jdroop', 0.0), o.get('jr')
    for g in snap['geom']:
        if g['top']: continue
        root, tip = g['root'].copy(), g['tip'].copy(); hh = tip - root
        Lh, ph = math.hypot(hh[0], hh[2]), math.atan2(hh[2], hh[0]); d0 = -hh[1] / max(Lh, 1e-6)
        root[1] += rng0.uniform(-jy0, jy0)
        ph += rng0.uniform(-ja0, ja0) * (1.0 if jr0 is None else min(1.0, jr0 / max(ja0 * Lh, 1e-6)))
        Lh *= 1.0 + rng0.uniform(-jl0, jl0)
        g['root'], g['tip'] = root, root + np.array([Lh * math.cos(ph), -d0 * Lh, Lh * math.sin(ph)])
        g['jturn'] = rng0.uniform(-ja0, ja0) if jr0 is not None else 0.0
        g['jdroop'] = rng0.uniform(-jdr0, jdr0)
    t.limbs0 = list(snap['limbs'])        # no squash (zs 1): the tree's own true frame (p3d_tubes.spruce)
    C24.turn(t, 0, snap, deg=None)
    return t, o


def frond_codes(src, hatch, droop, k=1.0):
    """The frond drawing (p3d_spruce.source: frond src of reference 124, needle strokes every `hatch` px) as codes,
    and where it is: its rachis, half widths and the length it is laid in 3D (k x the drawing's length seen at the
    camera when the frond points at it drooping by `droop`)."""
    import p3d_spruce as PS
    S = PS.source(src, hatch)
    f = S['f']
    img = np.zeros((f.h, f.w, 4), np.uint8)
    img[..., 3] = 255
    img[..., 0] = np.where(S['kind'] >= 0, S['kind'] + 1, 0)
    Lc = k * f.length / float(np.linalg.norm(PS.cam(PS.branch_dir(math.pi / 2, droop))))
    return img, [0, 0, f.w, f.h, float(f.root[0]), float(f.root[1]), float(f.ax[0]), float(f.ax[1]), float(f.length),
                 S['wp'], S['wm'], Lc]


def spruce_codes(key='spruce'):
    import p3d_spruce as PS, conifer21 as C
    o = PS.JOBS2[SPRUCE_JOB]
    return frond_codes(o.get('src', 6), o.get('hatch', 0), C.CSPEC[key][10], o.get('len', 1.0))


def spruce_look(s, v, frond, key='spruce'):
    import p3d_spruce as PS
    import conifer21 as C, render16 as G
    t, o = spruce_build(s, v, key)
    Lc = frond[11]
    UP = PS.UP
    bx = G.BX
    def local(p):
        return np.array([p[0] - bx, p[1], p[2]])
    ys_ = [m['ctr'][1] for _, _, m in t.mods if not m['top']]
    ylo, yhi = min(ys_), max(ys_)
    cards = []
    for ctr, up, m in t.mods:
        if m['top']:
            dvec = dbr = UP.copy(); tip = m['tip']
        else:
            root, tip = m['root'].copy(), m['tip'].copy()
            hh = tip - root
            ph = math.atan2(hh[2], hh[0]); Lh = math.hypot(hh[0], hh[2])
            d0 = -hh[1] / max(Lh, 1e-6)
            dbr = PS.unit(tip - root)
            hy = (m['ctr'][1] - ylo) / max(1.0, yhi - ylo)
            d1 = d0 + o.get('droop', 0.0) * (1.0 - hy) + o.get('droop_top', 0.0) * hy + m.get('jdroop', 0.0)
            dvec = PS.branch_dir(ph + m.get('jturn', 0.0), d1)
        sc = o.get('leader', 0.8) if m['top'] else 1.0
        if not m['top'] and o.get('shrink', True):
            sc = float(np.clip(m.get('R', 99.0) / (0.8 * Lc), o.get('smin', 0.5), 1.0))
        la = float(np.linalg.norm(Lc * sc * PS.cam(dbr)))
        if m['top'] or m.get('R', 99.0) >= 0.75 * la: root3 = tip - Lc * sc * dbr
        else: root3 = m['root']
        # the light's slope (conifer21.module_pixels): the crown's normal tilted up more near the top
        hyl = (m['ctr'][1] - (t.top - t.Hc)) / max(1.0, t.Hc)
        a = math.radians(min(85.0, m['slope'] + (25 * hyl if t.form == 'cone' else 0.0)))
        cards.append([*local(root3), *dvec, sc, 1.0 if m['top'] else 0.0, 1.0 if m['deep'] < 0 else 0.0, a])
    # the dark core: the tiers' shape (conifer21._register: a surface of revolution) x core_k
    part = t.parts[0]
    nu, nv = 12, 14
    us = np.linspace(0, 1, nv + 1)
    prof = [part.prof(u) for u in us]
    core = []
    k = t.core_k
    for j in range(nv):
        r0, y0 = prof[j]; r1, y1 = prof[j + 1]
        for i in range(nu):
            q = []
            for jj, ii in ((j, i), (j + 1, i), (j + 1, i + 1), (j, i + 1)):
                rr, yy = prof[jj]
                th = math.tau * ii / nu
                x = part.x0 + k * rr * part.rx * math.cos(th)
                z = part.z0 + k * rr * part.rz * math.sin(th)
                # the normal of the surface of revolution: out, and up as the radius narrows with height
                j0, j1 = max(0, jj - 1), min(nv, jj + 1)
                dr = (prof[j1][0] - prof[j0][0]) * k * part.rx; dy = prof[j1][1] - prof[j0][1]
                nrm = np.array([math.cos(th) * dy, -dr, math.sin(th) * dy])
                nrm /= max(1e-9, np.linalg.norm(nrm))
                q.append([x - bx, yy + t.cy, z, *nrm])
            core.append(q)
    # a stretch of the trunk inside the dark core is never seen: the mockup's core stands in front of it wherever it is
    # wider than the trunk (p3d_tubes.spruce), and the game draws the core's far side alone; a margin of a pixel left
    # the thin top of the trunk peeping between the top tiers' fronds
    ring_y, ring_r = zip(*sorted((yy + t.cy, k * rr * min(part.rx, part.rz)) for rr, yy in prof))
    def hidden(p, r):
        if p[1] <= ring_y[0] or p[1] >= ring_y[-1]: return False
        reach_r = float(np.interp(p[1], ring_y, ring_r))
        return math.hypot(p[0] - (part.x0 - bx), p[2] - part.z0) + r < reach_r
    tubes = wood(t, t.limbs0, hidden)
    # The spheroid holds every frond (its root, middle and tip, 6 px more for its width) with its middle at the
    # lowest fronds' level: the cone's widest tiers are inside it as well as its top. The shadow's casters sink to its
    # far side; a frond left outside it (the lowest tiers of a spheroid about the cone's middle) took the shadow of
    # the crown over it and went dark.
    ys = [c[1] for c in cards]
    mid = min(ys)
    half = max(ys) + Lc + 4 - mid
    rad = 0.0
    for c in cards:
        for u in (0.0, 0.5, 1.0):
            x, y, z = (c[i] + c[3 + i] * Lc * c[6] * u for i in range(3))
            e = (y - mid) / half
            rad = max(rad, (math.hypot(x, z) + 6) / math.sqrt(max(0.05, 1.0 - e * e)))
    return dict(size=s, variant=v, cards=cards, core=core, tubes=tubes, reach=[mid, half, rad])


# ------------------------------------------------------------------ the pine
def pine_build(s, v):
    """p3d_conifers.pine's tree for its job pineC (PINE_JOB), at size s and variant v (the tree's seed 11 + 7 v): pine_pr2's
    whorls with no depth squash (its ZS_PINE 1), the crown raised, x nk the fronds a cap, the umbrellas round a whorl
    closer (conifer21.UMB_GAP)."""
    import p3d_spruce as PS
    import feet25 as F
    F.install()
    import conifer24 as C24, conifer21 as C, all23 as A, render7 as R, pine_pr2 as P2
    import shapes24 as S24, trees22 as TR, look24 as LK
    PS.KEY = 'pine'
    PS.ZS_PLACES = C.ZS = 1.0
    P2.ZS_PINE = 1.0
    for k_ in [k_ for k_ in R.SHAPES if k_.startswith('conifer:')]: del R.SHAPES[k_]
    sp = list(spec0('pine')); sp[4] += PINE_JOB['raise']; C.CSPEC['pine'] = tuple(sp)     # the bare trunk under it
    A._taller(); S24.use3d(True); P2.install(); P2.squash('pine')
    C.UMB_GAP = PINE_JOB['umb_gap']
    if not getattr(C.Conifer, '_tufts_patched', False):
        def _tiers_k(self, _t0=C.Conifer._tiers):
            out = _t0(self)
            for tt in out:
                if tt.get('spokes'): tt['n'] = int(round(tt['n'] * PINE_JOB['nk']))
            return out
        C.Conifer._tiers = _tiers_k; C.Conifer._tufts_patched = True
    t = TR.conifer('pine', s, W=LK.W, H=LK.H, seed=11 + 7 * v)
    snap = C24.snapshot(t)
    t.limbs0 = list(snap['limbs'])                    # honest (zs 1): the tree's own true frame
    C24.turn(t, 0, snap, deg=None)
    return t


def pine_codes():
    import conifer21 as C
    return frond_codes(6, PINE_JOB['hatch'], C.OUT_DROOP)


def balls(cards, Lc):
    """Each umbrella's ball (conifer21: an umbrella's fronds lit as one dome, each pixel by its place in the ellipse
    its fronds cover on the screen; p3d_conifers.pine measures it in each view): the fronds' pixels laid in 3D as
    p3d_spruce.card lays them (rolled, mirrored when growing to the right, left out seen edge-on), their box on the
    screen at BALL_VIEWS turns of the camera; the ball's middle the 3D point whose place on the screen is the boxes'
    middles at every turn (least squares), its half width and height (px) the turns' mean. {umbrella: (middle, half
    width, half height, the middle's worst miss px)}."""
    import p3d_spruce as PS
    S = PS.source(6, PINE_JOB['hatch'])
    f = S['f']
    ys, xs = np.nonzero(S['kind'] >= 0)
    q = np.stack([xs + 0.5, ys + 0.5], 1) - f.root
    al = (q @ f.ax) / f.length
    be = q @ S['nS']
    roll = math.radians(PINE_JOB['roll'])
    UP = np.array([0.0, 1.0, 0.0])
    by = {}
    for i, c in enumerate(cards):
        by.setdefault(c['umbel'], []).append(i)
    out = {}
    for u, idx in by.items():
        rows, rhs, hw, hh = [], [], [], []
        for k in range(BALL_VIEWS):
            a = math.tau * k / BALL_VIEWS
            ca, sa = math.cos(a), math.sin(a)
            def rot(P):
                return np.array([ca * P[0] - sa * P[2], P[1], sa * P[0] + ca * P[2]])
            pts = []
            for i in idx:
                c = cards[i]
                d, r0 = rot(c['dir']), rot(c['root'])
                e = np.cross(d, UP); e /= np.linalg.norm(e)
                dn = np.cross(d, e)
                ro = -roll * e[2]
                er = e * math.cos(ro) + dn * math.sin(ro)
                A = Lc * c['sc'] * PS.cam(d)
                B = c['sc'] * PS.cam(er)
                la = float(np.linalg.norm(A))
                if la < 2.0 or abs(A[0] * B[1] - A[1] * B[0]) < 0.12 * la:
                    continue
                mg = -1.0 if d[0] > 0 else 1.0
                P = r0 + np.outer(al * Lc * c['sc'], d) + np.outer(mg * be * c['sc'], er)
                pts.append(np.stack([P[:, 0], P[:, 2] - P[:, 1]], 1))
            if not pts:
                continue
            pts = np.concatenate(pts)
            lo, hi = pts.min(0), pts.max(0)
            hw.append((hi[0] - lo[0]) / 2 + 1); hh.append((hi[1] - lo[1]) / 2 + 1)
            rows += [[ca, 0.0, -sa], [sa, -1.0, ca]]; rhs += [(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2]
        M, b = np.array(rows), np.array(rhs)
        cen = np.linalg.lstsq(M, b, rcond=None)[0]
        out[u] = (cen, float(np.mean(hw)), float(np.mean(hh)), float(np.abs(M @ cen - b).max()))
    return out


def tight_spheroid(P, grow=6.0):
    """The smallest spheroid about the trunk's axis holding points P (n x 3, px) with `grow` px round each:
    [its middle's height, half height, radius] (the shadow's casters sink to its far side, so it must hold the whole
    crown, or what is left out takes the crown's shadow: export_p3d.spruce_look)."""
    rho = np.hypot(P[:, 0], P[:, 2]) + grow
    y = np.concatenate([P[:, 1] - grow, P[:, 1] + grow])
    rho = np.concatenate([rho, rho])
    lo, hi = float(y.min()), float(y.max())
    best = None
    for mid in np.linspace(lo, hi, 61):
        h0 = max(hi - mid, mid - lo) + 0.5
        for half in h0 * np.linspace(1.0, 2.5, 46):
            e = (y - mid) / half
            rad = float(np.max(rho / np.sqrt(np.maximum(1e-6, 1.0 - e * e))))
            if best is None or rad * rad * half < best[0]:
                best = (rad * rad * half, float(mid), float(half), rad)
    return list(best[1:])


def crown_shades(t, tubes):
    """Each corner of the pine's wood with its crown's shade as the mockup has it (render14._crown_shade_px: the crown
    between it and the sun), for a sun SHADE_SUN high at SHADE_AZ azimuths round the tree in its own frame, packed
    whole for the shader (CROWN_SHADE): the corner's own azimuth round the axis in 256ths of a turn (the shader finds
    the tree's turn from it and the corner's place) + 256 x the bits of the azimuths whose sun the crown hides."""
    import export_pr2 as E2, render7 as R, render16 as G
    L0 = R.norm(E2.sun_at(SHADE_SUN))
    el = math.asin(L0[1])
    P = np.array([[c[0] + G.BX, c[1], c[2]] for q in tubes for c in q])
    bits = np.zeros(len(P), np.int64)
    keep = getattr(t, 'L', None)
    for i in range(SHADE_AZ):
        a = math.tau * i / SHADE_AZ
        t.L = np.array([math.cos(el) * math.cos(a), math.sin(el), math.cos(el) * math.sin(a)])
        bits |= t._crown_shade_px(P).astype(np.int64) << i
    t.L = keep
    out, j = [], 0
    for q in tubes:
        qq = []
        for c in q:
            ref = int(round(math.atan2(c[2], c[0]) / math.tau * 256)) & 255
            qq.append(list(c) + [float(ref + 256 * int(bits[j]))]); j += 1
        out.append(qq)
    print(t.key if hasattr(t, 'key') else 'pine', 'wood corners', len(P), 'in the crown\'s shade at the mockup\'s sun share %.2f'
          % float(np.mean([(b >> int(round(math.atan2(L0[2], L0[0]) / math.tau * SHADE_AZ)) % SHADE_AZ) & 1 for b in bits])))
    return out


def pine_look(s, v, frond):
    """The pine's look: every frond of a cap a card from its twig's end, as long as its spoke x PINE_JOB len, lit by
    its umbrella's ball (balls); no dark core; the trunk, limbs, twigs and roots tubes, the trunk's bark relief down to
    pine_pr2.RELIEF_R; the spheroid the tightest holding every tuft."""
    import p3d_spruce as PS
    import render16 as G
    t = pine_build(s, v)
    Lc = frond[11]
    bx = G.BX
    cards = []
    for ctr, up, m in t.mods:
        root, tip = np.array(m['root'], float), np.array(m['tip'], float)
        cards.append(dict(root=np.array([root[0] - bx, root[1], root[2]]), dir=PS.unit(tip - root),
                          sc=float(np.linalg.norm(tip - root)) * PINE_JOB['len'] / Lc, deep=float(m['deep']),
                          umbel=m['umbel']))
    bl = balls(cards, Lc)
    UP = np.array([0.0, 1.0, 0.0])
    out = []
    for c in cards:
        cen, hw, hh, _ = bl[c['umbel']]
        d = c['dir']
        e = np.cross(d, UP); e /= np.linalg.norm(e)
        abc = np.linalg.solve(np.stack([d, e, UP], 1), cen - c['root'])
        o = [int(round(float(x))) for x in abc]
        assert all(-128 <= x <= 127 for x in o), o
        rx2, ry2 = int(round(2 * hw)), int(round(2 * hh))
        assert rx2 <= 255 and ry2 <= 255 and c['sc'] * 64 < 255.5, (rx2, ry2, c['sc'])
        out.append([*c['root'], *d, c['sc'], 1.0 if c['deep'] < 0 else 0.0, rx2, ry2, *o])
    tubes = crown_shades(t, wood(t, t.limbs0, None, relief=True, fit=True, shade=True))
    pts = []
    for c in cards:
        for u in (0.0, 0.5, 1.0):
            pts.append(c['root'] + c['dir'] * Lc * c['sc'] * u)
    reach = tight_spheroid(np.array(pts))
    miss = max(x[3] for x in bl.values())
    print('pine', s, v, 'umbrellas', len(bl), 'ball middle off by at most %.1f px' % miss, flush=True)
    return dict(size=s, variant=v, cards=out, core=[], tubes=tubes, reach=reach)


# ------------------------------------------------------------------ writing
TEX = 16.0                  # px a world unit
CORNERS = ((0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0))
FROND_CORNERS = ((-0.08, -1.0), (1.08, -1.0), (1.08, 1.0), (-0.08, 1.0))
KIND_CLUMP, KIND_FROND, KIND_CORE, KIND_FLAT_CORE, KIND_TUBE = 0, 1, 2, 3, 4


def vertices(key, lk, seed):
    """The look's quads as the game's mesh takes them, 4 corners a quad: position (world units, the clumps' and the
    fronds' at their place: the shader lays the card), normal (a frond's: its direction), uv (a card's corner, a
    tube's bark: around 0..1, along px), custom (kind + 8 x its own bits, then 3 floats of its own, the height over
    the foot in world units last); see tree_volume.gdshader."""
    pos, nrm, uv, cu = [], [], [], []
    rng = random.Random(seed)
    for c in lk['cards']:
        if key == 'oak':
            x, y, z, nx, ny, nz, m, k = c
            r = rng.random()
            for u in CORNERS:
                pos.append((x / TEX, y / TEX, z / TEX)); nrm.append((nx, ny, nz)); uv.append(u)
                cu.append((KIND_CLUMP + 8 * m, k, r, y / TEX))
        elif key == 'pine':
            # a tuft lit by its umbrella's ball: whole numbers packed into its two (see the docstring)
            x, y, z, dx, dy, dz, sc, deep, rx2, ry2, oa, ob, oc = c
            pk_s = int(round(sc * 64)) + 256 * rx2 + 65536 * ry2
            pk_o = (oa + 128) + 256 * (ob + 128) + 65536 * (oc + 128)
            for u in FROND_CORNERS:
                pos.append((x / TEX, y / TEX, z / TEX)); nrm.append((dx, dy, dz)); uv.append(u)
                cu.append((KIND_FROND + 8 * (4 + 2 * deep), pk_s, pk_o, y / TEX))
        else:
            x, y, z, dx, dy, dz, sc, top, deep, a = c
            for u in FROND_CORNERS:
                pos.append((x / TEX, y / TEX, z / TEX)); nrm.append((dx, dy, dz)); uv.append(u)
                cu.append((KIND_FROND + 8 * (top + 2 * deep), sc, a, y / TEX))
    kind = KIND_CORE if key == 'oak' else KIND_FLAT_CORE
    for q in lk['core']:
        for x, y, z, nx, ny, nz in q:
            pos.append((x / TEX, y / TEX, z / TEX)); nrm.append((nx, ny, nz)); uv.append((0.0, 0.0))
            cu.append((kind, 0.0, 0.0, y / TEX))
    for q in lk['tubes']:
        for x, y, z, nx, ny, nz, ar, al, r, fl, *shade in q:
            pos.append((x / TEX, y / TEX, z / TEX)); nrm.append((nx, ny, nz)); uv.append((ar, al))
            cu.append((KIND_TUBE + 8 * fl, r, shade[0] if shade else 0.0, y / TEX))
    return pos, nrm, uv, cu


def with_bark(codes, key):
    """The species' drawing codes with its bark map under them (p3d_tubes.bark_wrap: the relief 0..4 in red, a row a px
    along a tube, W_TEX columns round it): (codes, [x, y, w, h] of the map)."""
    import p3d_tubes as PT
    rel = PT.bark_wrap(BARK_ROWS, BARK_SEED[key])
    h, w = codes.shape[:2]
    out = np.zeros((h + BARK_ROWS, max(w, PT.W_TEX), 4), np.uint8)
    out[:h, :w] = codes
    out[h:, :PT.W_TEX, 0] = np.clip(rel, 0, 255)
    out[h:, :PT.W_TEX, 3] = 255
    return out, [0, h, PT.W_TEX, BARK_ROWS]


def write(repo, key, codes, place, looks, name):
    d = os.path.join(repo, 'content', 'plants', key, 'tree')
    L = ['# The %s drawn in 3D (pseudo-3D trees, plan step %d), generated by tools/art/trees/src/export_p3d.py from the'
         % (key, 2 if key in ('oak', 'spruce') else 4),
         '# approved mockup (%s); do not edit by hand. The format is in export_p3d.py.' % name,
         'codes: [%d, %d, "%s"]' % (codes.shape[1], codes.shape[0], b64(codes.astype(np.uint8)))]
    codes, bark = with_bark(codes, key)
    L[-1] = 'codes: [%d, %d, "%s"]' % (codes.shape[1], codes.shape[0], b64(codes.astype(np.uint8)))
    L.append('%s: [%s]' % ('modules' if key == 'oak' else 'frond', ', '.join('%g' % round(float(x), 4) for x in place)))
    L.append('bark: [%s]' % ', '.join('%d' % x for x in bark))
    L.append('looks:')
    for i, lk in enumerate(looks):
        pos, nrm, uv, cu = vertices(key, lk, 1000 * i + 7)
        n = len(lk['cards']) + len(lk['core']) + len(lk['tubes'])
        L.append('  - size: %.2f' % lk['size'])
        L.append('    variant: %d' % lk['variant'])
        L.append('    reach: [%s]' % ', '.join('%.3f' % (x / TEX) for x in lk['reach']))
        L.append('    quads: %d' % n)
        L.append('    cards: %d' % len(lk['cards']))
        L.append('    tubes: %d' % len(lk['tubes']))
        for k_, a in (('pos', pos), ('nrm', nrm), ('uv', uv), ('custom', cu)):
            L.append('    %s: "%s"' % (k_, f32(a)))
    with open(os.path.join(d, 'volume.yaml'), 'w') as fh:
        fh.write('\n'.join(L) + '\n')
    look = os.path.join(d, 'look.yaml')
    text = open(look).read()
    if '\nvolume:' not in text:
        with open(look, 'a') as fh:
            fh.write('# Drawn in 3D where the game draws trees so (tools/art/trees/src/export_p3d.py): what volume.yaml holds.\n'
                     'volume: volume.yaml\n')
    for lk in looks:
        print(key, lk['size'], lk['variant'], 'cards', len(lk['cards']), 'core', len(lk['core']), 'tubes', len(lk['tubes']),
              'reach', [round(float(x), 1) for x in lk['reach']], flush=True)


NAMES = {'oak': 'p3d_ball.py, job %s' % OAK_JOB, 'spruce': 'p3d_spruce.py, job %s' % SPRUCE_JOB,
         'fir': 'p3d_conifers.py, jobs fir_NN', 'larch': 'p3d_conifers.py, jobs larch_NN',
         'pine': 'p3d_conifers.py, jobs pineC_NN'}


def codes_of(key):
    if key == 'oak':
        return oak_codes()
    return pine_codes() if key == 'pine' else spruce_codes(key)


def look_of(a):
    key, s, v, place = a
    if key == 'oak':
        return oak_look(s, v)
    return pine_look(s, v, place) if key == 'pine' else spruce_look(s, v, place, key)


def main():
    from multiprocessing import Pool
    repo = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..', '..'))
    keys = sys.argv[2].split(',') if len(sys.argv) > 2 else list(KEYS)
    for key in keys:
        # a fresh process for the drawing and for each look: the generator's modules keep state (conifer21.CSPEC,
        # its patched methods, R.SHAPES), and a species must not inherit another's
        with Pool(min(4, os.cpu_count() or 1), maxtasksperchild=1) as pool:
            codes, place = pool.apply(codes_of, (key,))
            looks = pool.map(look_of, [(key, s, v, place) for s in SIZES for v in range(VARIANTS)], chunksize=1)
        write(repo, key, codes, place, looks, NAMES[key])


if __name__ == '__main__':
    main()
