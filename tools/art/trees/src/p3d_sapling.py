"""Step 5 of the pseudo-3D trees (library plan/design/trees-requirements.md), the saplings' mockup round: a
sapling (Plants kind sapling, 2 stages: the sprout and the shoot) drawn in 3D by its species' own parts. The tree's
recipe does not reach down to it: a clump of leaves is wider than a whole sapling, and a cone of fronds at a tiny size
is a shapeless lump (tried: the spruce at s 0.005-0.06, fronds x 0.35-1). So:
  broadleaf  a stem (and on the shoot two twigs) as tubes with the species' bark (p3d_tubes, game_wood: the game's
             wood), its leaves one by one, cut from its leaf style's modules (the oak's render7.MODS, module123's
             styles; a dots leaf is a sprig: the dots within SPRIG_R of one), each a card at its own place in the
             volume facing the camera, the drawing fixed per leaf and mirrored in a view where the leaf's way turns to
             the other side of the screen; lit by the oak's rule (p3d_broadleaf.crown_tree) by a small body round the
             leaves: lin of its normal . sun, a leaf's own random, the side of the leaf, the heart;
  conifers   a stem as a tube with the species' bark, a leader frond up from its top and whorls of short fronds round
             it (the sprout one or two, the shoot two or three), each frond the spruce's card (p3d_spruce.card, the
             reference's small frond 7) at its own place and way in the volume, lit by the conifers' rule
             (conifer21.Conifer.module_pixels: the band of the crown's normal there . sun, the half turned away from
             the sun a step darker, the strokes and the root darker, the lit tip lighter); the pine's whorls further
             apart and its fronds rising, as a young pine's are.
Run from tools/art/trees/src:
  python3 <this> <out dir> [workers] [name,name,...]     -> <out>/<name>.npz (img_n, crown_n, ox, oy)
Jobs: s<stage>_<key>_<v>_NN (stage 0 the sprout, 1 the shoot; v the variant; NN the camera round the sapling in steps
of 7.5 degrees, the sun staying put in the world). Nothing is written into the repository. Sheets:
cloeverden-builds/trees/pseudo-3d/p3d_compose12.py."""
import sys, os, math, random
import numpy as np
sys.path.insert(0, '.')
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from multiprocessing import Pool

BROADLEAF = ('oak', 'linden', 'birch', 'poplar', 'maple', 'red_maple', 'apple', 'cherry', 'bird_cherry', 'rowan',
             'acacia', 'ceiba', 'mangrove', 'pear', 'plum', 'hevea', 'mahogany')
# a stage: the stem's height and radii (px; the bottom, the top), its twigs (height on the stem as a part, way round
# in degrees from the variant's, length px), its leaves: (on: -1 the stem's top, 0.. a twig's end, or a height on the
# stem as a part 'h'; way round the stem in degrees; rise: the way's height over the ground as a part)
STAGES = {
    0: dict(h=9.0, r=(0.7, 0.45), twigs=[], leaves=[(-1, 0.0, 1.6), ('h', 0.62, 20.0, 0.35), ('h', 0.62, 200.0, 0.35)]),
    1: dict(h=15.0, r=(0.85, 0.5), twigs=[(0.5, 40.0, 5.0), (0.72, 190.0, 4.5)],
            leaves=[(-1, 0.0, 1.6), (-1, 120.0, 0.6), (0, 0.0, 0.5), (0, 70.0, 0.9), (1, 0.0, 0.5), (1, 280.0, 0.9),
                    ('h', 0.34, 300.0, 0.3)]),
}
CONIFERS = ('spruce', 'fir', 'larch', 'pine')
KEYS = BROADLEAF + CONIFERS
# a conifer's stage: the stem's height and radii (px; the bottom, the top), its whorls (height on the stem as a part,
# fronds, their length px), the leader frond's length (px); the fronds droop as the species' tiers x CDROOP
CSTAGES = {
    0: dict(h=9.0, r=(0.6, 0.4), whorls=[(0.3, 6, 4.8), (0.64, 5, 3.8)], leader=3.5),
    1: dict(h=16.0, r=(0.8, 0.45), whorls=[(0.22, 6, 7.0), (0.47, 5, 5.6), (0.72, 4, 4.2)], leader=4.0),
}
CDROOP = 0.6
# the pine's, in tufts as its young tree and its grown one: a cap of fronds fanning out from the stem's top round a
# leader, on the shoot also small caps at the ends of twigs (height on the stem as a part, way round in degrees from the
# variant's, length px); a cap: (fronds, their length px, droop), lit as the pine's caps are (conifer21's ball: the
# cap's fronds as one dome, softly from above), its twigs' caps fanning out away from the stem (CAP_FAN degrees)
PINE_STAGES = {
    0: dict(h=6.0, r=(0.6, 0.4), twigs=[], cap=(8, 4.5, 0.25), twig_cap=None, leader=3.5),
    1: dict(h=11.0, r=(0.8, 0.45), twigs=[(0.42, 20.0, 3.5), (0.5, 140.0, 3.5), (0.58, 260.0, 3.5)],
            cap=(8, 5.0, 0.2), twig_cap=(6, 4.2, 0.3), leader=4.0),
}
CAP_FAN = 75.0
FROND_SRC = 6          # the reference's frond the cards are cut from (p3d_spruce.source: the grown trees' 6)
SPRIG_R = 3.5          # a dots leaf: the dots within this (px) of one
W, H, OX, OY = 72, 72, 36, 58
JD, JTS, SIDE, DH, HEART_ADD = 0.05, (-0.25, 0.0, 0.0, 0.25), 0.5, 0.75, 0.5     # crown_tree's leaf light


def unit(v):
    v = np.asarray(v, float); n = np.linalg.norm(v)
    return v / n if n > 1e-9 else v


def leaves_of(style):
    """The style's whole leaves (a dots style's sprigs) as drawings: mask, roles, the module and its leaf indices,
    the middle and the way the leaf points on the screen (radians, y down)."""
    import render7 as R, module123 as MM, module_maple  # noqa: F401
    mods = R.MODS if style == '122' else MM.modules(style)
    out = []
    for mi, m in enumerate(mods[:4]):        # the 4 layouts (the other 4 their mirrors)
        lf = m['leaf']
        ks = [int(k) for k in np.unique(lf[lf >= 0])]
        mid = {k: np.argwhere(lf == k).mean(0)[::-1] for k in ks}
        for k in ks:
            if style == 'dots':
                group = [j for j in ks if np.linalg.norm(mid[j] - mid[k]) <= SPRIG_R]
                if len(group) < 4: continue
            else:
                if not m['top'][k] or (lf == k).sum() < 12: continue
                group = [k]
            mask = np.isin(lf, group)
            ys, xs = np.nonzero(mask)
            c = np.array([xs.mean(), ys.mean()])
            ang = math.atan2(c[1] - mid[k][1], c[0] - mid[k][0]) if style == 'dots' else m['ang'][k]
            out.append(dict(m=m, mi=mi, ks=group, ys=ys, xs=xs, c=c, ang=ang))
    return out


GAME_DOTS = 8          # the dots style's sprigs the game holds (game_leaves)


def game_leaves(style):
    """The leaves a style's saplings are drawn with, in the mockup as in the game (export_p3d.leaf_rows: 4 a row of its
    codes, each beside its mirror): a style's whole leaves (leaves_of: the oak's 9, round's 2, blades' and maple's 4),
    the dots style's GAME_DOTS sprigs of its 93, one nearest each of GAME_DOTS ways evenly round the screen's right
    half (a mirror is the left half's), the larger of two as near."""
    pool = leaves_of(style)
    if style != 'dots':
        return pool
    out = []
    for i in range(GAME_DOTS):
        aim = math.radians(-90.0 + 180.0 * (i + 0.5) / GAME_DOTS)
        def miss(d):
            return min(abs((d['ang'] - aim + math.pi) % math.tau - math.pi),
                       abs((math.pi - d['ang'] - aim + math.pi) % math.tau - math.pi))
        best = min((d for d in pool if not any(d is o for o in out)),
                   key=lambda d: (round(math.degrees(miss(d)) / 6.0), -len(d['xs'])))
        out.append(best)
    return out


def species(key):
    """The generator's tree of the species at the thin size: its ramp, its bark, colour()."""
    import export_pr1 as E, feet25 as F
    F.install()
    return E.build(key, 0.42, 0, lower=False)


def sapling(o):
    return conifer_sapling(o) if o['tree'] in CONIFERS else broadleaf_sapling(o)


def broadleaf_parts(key, stage, v):
    """A broadleaf sapling as the mockup and the game lay it (export_p3d.sapling_look): its wood (p3d_tubes.Tube), its
    leaves (the middle and the way in the tree's frame, the drawing: an index of game_leaves(style) and whether it is
    mirrored at turn 0) and the small body round them it is lit by (its middle, its radii)."""
    import p3d_tubes as PT, p3d_broadleaf as B
    st = STAGES[stage]
    style = B.leaf_style(key)
    rng = random.Random(1009 * v + 7 * stage + sum(map(ord, key)))
    turn0 = rng.uniform(0, 360)
    # the stem: a gentle lean, its foot in the ground
    lean = rng.uniform(0.6, 1.4); la = math.radians(rng.uniform(0, 360))
    ts = np.linspace(0, 1, 24)
    stem = np.stack([lean * ts ** 2 * math.cos(la), -2.0 + (st['h'] + 2.0) * ts, lean * ts ** 2 * math.sin(la)], 1)
    rs = st['r'][0] + (st['r'][1] - st['r'][0]) * ts
    tubes = [PT.Tube(stem, rs, 'limb', 3 + v)]
    def on_stem(f):
        return stem[int(round((2.0 + f * st['h']) / (st['h'] + 2.0) * (len(stem) - 1)))]
    ends = []
    for j, (f, way, ln) in enumerate(st['twigs']):
        b = math.radians(turn0 + way); u = unit([math.cos(b), 0.75, math.sin(b)])
        p0 = on_stem(f); tw = np.array([p0 + u * ln * q + np.array([0, -0.6 * q * q, 0]) for q in np.linspace(0, 1, 8)])
        tubes.append(PT.Tube(tw, np.linspace(st['r'][1], 0.42, 8), 'limb', 11 + j))
        ends.append((tw[-1], unit(tw[-1] - tw[-3])))
    # the leaves: a middle and a way each (tree frame)
    lv = []
    for spec in st['leaves']:
        if spec[0] == 'h':
            _, f, way, rise = spec; A = on_stem(f); b = math.radians(turn0 + way)
            u = unit([math.cos(b), rise, math.sin(b)])
        elif spec[0] == -1:
            _, way, rise = spec; A = stem[-1]; b = math.radians(turn0 + way)
            u = unit([0.35 * math.cos(b), rise, 0.35 * math.sin(b)])
        else:
            j, way, rise = spec; A, d0 = ends[j]; b = math.atan2(d0[2], d0[0]) + math.radians(way - 35.0)
            u = unit([math.cos(b), rise, math.sin(b)])
        lv.append((A + u * 3.0, u))
    cb = np.mean([p for p, _ in lv], 0)
    rad = np.maximum(np.max(np.abs([p - cb for p, _ in lv]), 0) + 2.0, 3.0)
    pool = game_leaves(style)
    leaves = []
    for p, u in lv:
        th0 = math.atan2(u[2] - u[1], u[0])              # its way on the screen at turn 0 (y down)
        def miss(d, flip):
            ang = math.pi - d['ang'] if flip else d['ang']
            return abs((ang - th0 + math.pi) % (2 * math.pi) - math.pi)
        best = sorted([(miss(d, fl), j, fl) for j, d in enumerate(pool) for fl in (False, True)])[:3]
        _, j, flip0 = best[rng.randrange(len(best))]
        leaves.append((p, u, j, flip0))
    return dict(tubes=tubes, leaves=leaves, pool=pool, middle=cb, radii=rad)


def turned_mirror(u, flip0, ca, sa):
    """Whether a leaf of way u (the tree's frame) drawn mirrored at turn 0 or not (flip0) is mirrored in the view turned
    by (cos, sin): the other way when its way has turned to the other side of the screen (the shader's rule)."""
    x0, x1 = u[0], ca * u[0] - sa * u[2]
    if abs(x0) > 0.2 and abs(x1) > 0.2 and (x1 > 0) != (x0 > 0):
        return not flip0
    return flip0


def broadleaf_sapling(o):
    import p3d_broadleaf as B, p3d_ball as PB, module123 as MM, module5 as M, module_maple
    key, v = o['tree'], o.get('v', 0)
    deg = float(o.get('deg', 0)); a = math.radians(deg); ca, sa = math.cos(a), math.sin(a)
    t = species(key)
    parts = broadleaf_parts(key, o['stage'], v)
    cb, rad, pool = parts['middle'], parts['radii'], parts['pool']
    def body_normal(q):
        return unit((q - cb) / rad ** 2)
    L = B.sun_world(o)                                  # the sun in the view; Lt in the tree's frame
    Lt = np.array([ca * L[0] + sa * L[2], L[1], -sa * L[0] + ca * L[2]])
    light2 = np.array([L[0], L[2] - L[1]]); light2 /= np.linalg.norm(light2)
    def view(p):
        return np.array([ca * p[0] - sa * p[2], p[1], sa * p[0] + ca * p[2]])
    def scr(p):
        q = view(p); return OX + q[0], OY + q[2] - q[1]
    cards = []
    for i, (p, u, j, flip0) in enumerate(parts['leaves']):
        d = pool[j]
        flip = turned_mirror(u, flip0, ca, sa)
        sx, sy = scr(p)
        xs = (d['c'][0] - d['xs']) if flip else (d['xs'] - d['c'][0])
        X = np.round(sx + xs).astype(int); Y = np.round(sy + d['ys'] - d['c'][1]).astype(int)
        lr = random.Random(97 * i + v)
        dm = float(body_normal(p) @ Lt)
        m = d['m']; role = m['role'][d['ys'], d['xs']]; lfk = m['leaf'][d['ys'], d['xs']]
        tone = np.zeros(len(X))
        l2 = np.array([-light2[0], light2[1]]) if flip else light2
        for k in d['ks']:
            mm = lfk == k
            b = PB.lin(dm + lr.uniform(-JD, JD)) + lr.choice(JTS) + B.DL.get(key, 0.0)
            if 'style' in m:
                f = MM.facing(m, k, l2)
            else:
                f = math.cos(m['ang'][k]) * l2[0] + math.sin(m['ang'][k]) * l2[1]
                if m['top'][k]: f = max(f, 0.5)
            b += SIDE * (1 if f > 0.2 else (0 if f > -0.5 else -1))
            b = round(b * 4) / 4.0
            rl = role[mm]
            if 'style' in m:
                bp = (rl == MM.BODY) | (rl == MM.HEART); heart = rl == MM.HEART
            else:
                bp = rl == M.BODY; heart = bp & (m['depth'][d['ys'], d['xs']][mm] >= 1)
            tk = np.where(bp, b, b - 1.0)
            if m.get('style') == 'maple':
                tk = np.where(rl == MM.OUT, tk - module_maple.OUT_EXTRA, tk)
            if dm > DH:
                tk = np.where(heart, min(6.0, b + HEART_ADD), tk)
            tone[mm] = tk
        q = view(p)
        g = p - Lt * (p[1] / max(Lt[1], 1e-3))           # its shadow's middle on the ground
        gx, gy = scr(g)
        cards.append((q[1] + q[2], X, Y, np.clip(tone, 1.0, len(t.ramp) - 1), q[1] + q[2], int(round(gx - sx)),
                      int(round(gy - sy))))
    return compose(parts['tubes'], cards, deg, L, t.bark, t.colour)


def conifer_species(key):
    """The generator's conifer of the species at the thin size, built as p3d_tubes.spruce builds it: its ramp, its
    bark, band(), colour()."""
    import feet25 as F
    F.install()
    import all23 as A, shapes24 as S24, pine_pr2 as P2, trees22 as TR
    A._taller(); S24.use3d(True); P2.install()
    return TR.conifer(key, 0.42, W=440, H=600, seed=11)


def frond_steps(t, cd, top, dvec, hy, L, ball=None, org=(0, 0)):
    """conifer21.Conifer.module_pixels's steps of a frond card cd at screen org (the honest camera: screen y = z - y):
    the band of the crown's normal where it lies . sun (a whorl's side tilted up more near the top: 45 + 25 hy degrees;
    the leader's up and toward the camera; a cap's frond (ball: the cap's middle and radii on the screen) by the dome's
    normal at each pixel, softly from above, and no darker root: a tuft has nothing above it), the half turned away
    from the sun a step darker, its strokes and its root darker, its lit tip lighter."""
    UPV = np.array([0.0, 1.0, 0.0])
    if top:
        e = np.array([1.0, 0.0, 0.0]); ncr = unit([0.0, 1.0, 0.6])
    else:
        e = unit(np.cross(dvec, UPV)); out = unit([dvec[0], 0.0, dvec[2]])
        a = math.radians(min(85.0, 45.0 + 25.0 * hy)); ncr = unit(out * math.cos(a) + UPV * math.sin(a))
    if ball is not None:
        import conifer21 as C
        cx, cy, rx, ry = ball
        rows, cols = np.mgrid[0:cd.role.shape[0], 0:cd.role.shape[1]]
        sx = (org[0] + cols + 0.5 - cx) / rx; sy = (org[1] + rows + 0.5 - cy) / ry
        q = np.maximum(1.0, np.hypot(sx, sy)); sx, sy = sx / q, sy / q
        sz = np.sqrt(np.maximum(0.0, 1.0 - sx * sx - sy * sy))
        RIGHT, SUP, VIEW = np.array([1.0, 0, 0]), unit([0.0, 1.0, -1.0]), unit([0.0, 1.0, 1.0])
        nb = sx[..., None] * RIGHT + (-sy)[..., None] * SUP + sz[..., None] * VIEW + C.BALL_WRAP * UPV
        d = (nb @ L) / np.linalg.norm(nb, axis=-1)
        b = t.band_arr(d)
    else:
        d = float(ncr @ L)
        b = t.band(d)
    es = np.array([e[0], e[2] - e[1]])
    nr = np.array([-cd.ax[1], cd.ax[0]])
    onpos = (cd.side > 0) == (float(es @ nr) >= 0)
    el = float(e @ L)
    lit = (onpos if el > 0 else ~onpos) if abs(el) > 0.12 else np.ones(cd.role.shape, bool)
    st = np.where(lit, b, b - 1).astype(float) - (cd.role == 0)
    if not top and ball is None: st = np.where(cd.u < 0.3, st - 1, st)
    st = np.where((cd.u > 0.68) & lit & (b >= 4) & (cd.role == 1), st + 1, st)
    st = np.minimum(st, np.where(d < 0.92, 5, 6))
    return np.clip(st, 0, len(t.ramp) - 1)


def conifer_parts(key, stage, v):
    """A conifer sapling as the mockup and the game lay it (export_p3d.sapling_look): its wood (p3d_tubes.Tube), its
    fronds (the root and the way in the tree's frame, the length px, the leader or not, its whorl's height on the
    whorls as a part, a pine cap's ball: its middle and radius) and the length Lc of the frond drawing at the camera
    (p3d_spruce.card's scale is a frond's length / Lc). The species' generator installed (conifer_species) first."""
    import p3d_tubes as PT, p3d_spruce as PS, conifer21 as C
    st = (PINE_STAGES if key == 'pine' else CSTAGES)[stage]
    PS.ZS_PLACES = 1.0                                   # the honest camera: no depth squash
    rng = random.Random(1009 * v + 7 * stage + sum(map(ord, key)))
    turn0 = rng.uniform(0, 360)
    lean = rng.uniform(0.3, 0.9); la = math.radians(rng.uniform(0, 360))
    ts = np.linspace(0, 1, 24)
    stem = np.stack([lean * ts ** 2 * math.cos(la), -2.0 + (st['h'] + 2.0) * ts, lean * ts ** 2 * math.sin(la)], 1)
    rs = st['r'][0] + (st['r'][1] - st['r'][0]) * ts
    tubes = [PT.Tube(stem, rs, 'limb', 3 + v)]
    def on_stem(f):
        return stem[int(round((2.0 + f * st['h']) / (st['h'] + 2.0) * (len(stem) - 1)))]
    f = PS.source(FROND_SRC, 4)['f']
    droop = C.CSPEC[key][10] * CDROOP
    Lc = f.length / float(np.linalg.norm(PS.cam(PS.branch_dir(math.pi / 2, droop))))
    fr = []                                  # (root, way, length, top, hy, cap: its middle and radius) in the tree's frame
    top = stem[-1]
    if key == 'pine':
        caps = [(top, None, st['cap'])]
        for j, (fh, way, ln) in enumerate(st['twigs']):
            b = math.radians(turn0 + way); u = unit([math.cos(b), 0.9, math.sin(b)])
            p0 = on_stem(fh)
            tw = np.array([p0 + u * ln * q + np.array([0, -0.4 * q * q, 0]) for q in np.linspace(0, 1, 8)])
            tubes.append(PT.Tube(tw, np.linspace(st['r'][1], 0.42, 8), 'limb', 11 + j))
            caps.append((tw[-1], math.atan2(tw[-1][2] - p0[2], tw[-1][0] - p0[0]), st['twig_cap']))
        for P, fan, (n, ln, dr) in caps:
            off = rng.uniform(0, math.tau)
            ball = (P + np.array([0.0, 0.35 * ln, 0.0]), ln)
            for i in range(n):
                if fan is None:
                    ph = off + math.tau * (i + rng.uniform(-0.2, 0.2)) / n
                else:
                    hw = math.radians(CAP_FAN)
                    ph = fan + hw * (2 * (i + 0.5) / n - 1) + rng.uniform(-0.15, 0.15)
                fr.append((P, PS.branch_dir(ph, dr), ln * rng.uniform(0.85, 1.05), False, 1.0, ball))
    else:
        hs = [w[0] for w in st['whorls']]
        for k, (fh, n, ln) in enumerate(st['whorls']):
            off = rng.uniform(0, math.tau)
            hy = (fh - hs[0]) / max(1e-6, 1.0 - hs[0])
            for i in range(n):
                ph = off + math.tau * (i + rng.uniform(-0.2, 0.2)) / n
                fr.append((on_stem(fh), PS.branch_dir(ph, droop), ln * rng.uniform(0.85, 1.05), False, hy, None))
    fr.append((top - np.array([0.0, 0.55 * st['leader'], 0.0]), np.array([0.0, 1.0, 0.0]), st['leader'], True, 1.0,
               None))
    return dict(tubes=tubes, fronds=fr, Lc=Lc)


def conifer_sapling(o):
    import p3d_spruce as PS, p3d_broadleaf as B
    key, v = o['tree'], o.get('v', 0)
    deg = float(o.get('deg', 0)); a = math.radians(deg); ca, sa = math.cos(a), math.sin(a)
    t = conifer_species(key)
    parts = conifer_parts(key, o['stage'], v)
    L = B.sun_world(o)
    def view(p):
        return np.array([ca * p[0] - sa * p[2], p[1], sa * p[0] + ca * p[2]])
    def scr(p):
        q = view(p); return np.array([OX + q[0], OY + q[2] - q[1]])
    S = PS.source(o.get('src', FROND_SRC), o.get('hatch', 4))
    Lc = parts['Lc']
    cards = []
    for root, way, ln, is_top, hy, cap in parts['fronds']:
        dv = view(way)
        c = PS.card(S, scr(root), dv, is_top, Lc, roll0=math.radians(o.get('roll', 20.0)), scale=ln / Lc,
                    strokes=o.get('strokes', True), mirror=(not is_top) and dv[0] > 0)
        if c is None: continue
        cd, (X0, Y0) = c
        ys, xs = np.nonzero(cd.role >= 0)
        ball = None
        if cap is not None:
            cs = scr(cap[0]); ball = (cs[0], cs[1], cap[1], cap[1])
        tone = frond_steps(t, cd, is_top, dv, hy, L, ball, (X0, Y0))[ys, xs]
        r3, t3 = view(root), view(root + ln * way)
        n0, n1 = float(r3[1] + r3[2]), float(t3[1] + t3[2])
        nr = n0 + np.nan_to_num(cd.u[ys, xs], nan=0.5) * (n1 - n0)
        g = root + 0.5 * ln * way; g = g - (np.array([ca * L[0] + sa * L[2], L[1], -sa * L[0] + ca * L[2]])
                                            * (g[1] / max(L[1], 1e-3)))
        sg, sm = scr(g), scr(root + 0.5 * ln * way)
        cards.append((float(nr.mean()), xs + X0, ys + Y0, tone, nr, int(round(sg[0] - sm[0])), int(round(sg[1] - sm[1]))))
    return compose(parts['tubes'], cards, deg, L, t.bark, t.colour)


def compose(tubes, cards, deg, L, bark, colour):
    """The sapling's picture: its wood (p3d_tubes.wood_render, the game's look) and its cards (mean nearness, X, Y,
    steps, nearness per pixel, the shadow's offset) far to near over it, their shadows and the wood's on the ground."""
    import p3d_tubes as PT, p3d_broadleaf as B
    front = np.full((H, W), -1e18)
    for _, X, Y, _, nr, _, _ in cards:
        ok = (X >= 0) & (X < W) & (Y >= 0) & (Y < H)
        np.maximum.at(front, (Y[ok], X[ok]), np.broadcast_to(nr, X.shape)[ok] + 2.0)
    tv, layers, wnear, tid = PT.wood_render(tubes, deg, 0.0, OX, OY, H, W, L, None, front)
    gsh = PT.ground_shadow_tubes(tv, L, OX, OY, H, W)
    for _, X, Y, _, _, dx, dy in cards:
        ok = (X + dx >= 0) & (X + dx < W) & (Y + dy >= 0) & (Y + dy < H)
        gsh[Y[ok] + dy, X[ok] + dx] = True
    step = B.game_wood(layers, wnear, tid, L)
    img = np.zeros((H, W, 3), np.uint8); img[:] = PT.KEY_G
    img[gsh] = PT.KEY_S
    near = np.full((H, W), -1e18)
    wm = step >= 0
    img[wm] = PT.bark_colour(bark, step[wm]); near[wm] = wnear[wm]
    leaf = np.zeros((H, W), bool)
    for _, X, Y, c, nr, _, _ in sorted(cards, key=lambda q: q[0]):
        nr = np.broadcast_to(nr, X.shape)
        ok = (X >= 0) & (X < W) & (Y >= 0) & (Y < H)
        ok &= nr + 2.0 >= near[np.clip(Y, 0, H - 1), np.clip(X, 0, W - 1)]
        img[Y[ok], X[ok]] = colour(c[ok]); near[Y[ok], X[ok]] = nr[ok]; leaf[Y[ok], X[ok]] = True
    return dict(img=img, crown=leaf, ox=OX, oy=OY)


def job(a):
    out, name, o = a
    path = os.path.join(out, name + '.npz')
    if os.path.exists(path): return name, 0.0
    import time
    t0 = time.time()
    r = sapling(o)
    np.savez_compressed(path, img_n=r['img'], crown_n=r['crown'], ox=r['ox'], oy=r['oy'])
    return name, round(time.time() - t0, 1)


def jobs():
    J = {}
    for key in KEYS:
        for stage in STAGES:
            for v in (0, 1):
                for i in range(48):
                    J['s%d_%s_%d_%02d' % (stage, key, v, i)] = dict(tree=key, stage=stage, v=v, deg=7.5 * i, sun=0.40,
                                                                    world_sun=True)
    return J


if __name__ == '__main__':
    out = sys.argv[1]
    nw = int(sys.argv[2]) if len(sys.argv) > 2 else 4
    only = sys.argv[3].split(',') if len(sys.argv) > 3 else None
    os.makedirs(out, exist_ok=True)
    J = jobs()
    todo = [(out, n, J[n]) for n in only] if only else [(out, n, o) for n, o in J.items()]
    if nw <= 1:
        for a in todo: print(*job(a), flush=True)
    else:
        with Pool(nw, maxtasksperchild=1) as p:      # the generator's modules keep state: a fresh worker a job
            for r in p.imap_unordered(job, todo):
                print(*r, flush=True)
