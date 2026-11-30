"""Step 5 of the pseudo-3D trees for the willow and the palms (library plan/design/trees-requirements.md), the mockup
round of thread «Сделать объёмными молодые ивы и пальмы, их пни и стволы» (2026-11-29): their young trees and their
saplings in 3D, as the other species' (p3d_young.py, p3d_sapling.py: the user's answers 4А and «ок» 2026-11-29).
  young willow  p3d_willow_palms.willow_3d's willow (the approved bell, its hanging bunches, the dark mass down to the
                voids, the wood as tubes) at the young size (export_p3d.YOUNG), its crown raised as the other young
                trees' are (p3d_young.cy0_of: the crown's lowest point YOUNG_CY0 over the ground plus the species' own
                over the oak's x h; the willow's own is its bell's bottom, WILLOW_CY0), so that its stem shows under
                the strands: willow_3d's `up`, the trunk stretched;
  young palms   p3d_willow_palms.palm_3d's palm (each leaf a blade of its own lit by palm22's rules, the heart, the
                trunk a tube of its scales with its spikes and root nubs) at a young size of its own (YOUNG_S: a palm's
                leaves are its crown and shrink with it, where a broadleaf's clumps keep their pixels: at the others'
                0.16 a young palm is half as tall as the thin one, the others' young trees ~0.7 of theirs), its scales'
                rows as far apart as the game lays them on a trunk of its size (export_p3d.palm_trunk);
  saplings      the sprout (stage 0) and the shoot (stage 1), two variants each, as p3d_sapling's:
                willow  a stem as a tube with the willow's bark (on the shoot two twigs arching out and down) and
                        small bunches of the willow's own hanging from its top and the twigs' ends (hangmod22: a cap of
                        three blades over one or two short strands of hanging leaves), each a card at its anchor lit by
                        the willow's rule (p3d_willow_palms.willow_3d), WILLOW_STAGES;
                palms   no stem: PALM_STAGES' young leaves of the palm's own (palm22.Leaf: a small fan, a frond with
                        no leaflets yet on the sprout, its first few on the shoot) from the ground, steeper than a grown palm's, lit by palm22's rules on their own
                        as the grown palm's (p3d_willow_palms.palm_leaf), what hides what per pixel by depth.
Run from tools/art/trees/src:
  python3 <this> <out dir> [workers] [name,name,...]     -> <out>/<name>.npz (img_n, crown_n, ox, oy)
Jobs (NN 00 .. 47: the camera round the tree in steps of 7.5 degrees, the sun staying put in the world, as the
families' rounds): y_<key>_<v>_NN the young tree; y16_<palm>_<v>_NN a young palm at the others' 0.16 (for comparison);
yflat_willow_<v>_NN the young willow not raised; thin_<key>_NN the thin tree (s 0.42, the game's smallest grown look);
s<stage>_<key>_<v>_NN the sapling. Nothing is written into the repository."""
import sys, os, math, random, time
import numpy as np
sys.path.insert(0, '.')
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from multiprocessing import Pool

KEYS = ('willow', 'palm', 'fan_palm')
PALMS = ('palm', 'fan_palm')
THIN = 0.42
YOUNG_S = {'willow': 0.16, 'palm': 0.25, 'fan_palm': 0.25}
YOUNG_CY0 = 24.0            # p3d_young.SIZES 'a': the young oak's crown body's lowest point over the ground (px)
OAK_CY0 = 46.0 - 0.6 * 27.0     # p3d_young.OAK_CY0: the approved oak's
WILLOW_CY0 = 37.7           # the approved willow's bell's bottom over the ground (willow_tree(1.0): cy + yrange()[0])
# the willow's sapling: a stem (its height and radii at the foot and the top, px), twigs (height on the stem as a part,
# way round in degrees from the variant's, length px; each arches out and comes down at its end, TWIG_ARCH) and small
# bunches of the willow's own hanging from it (hangmod22.module: `strands` strands of hanging leaves `length` px long,
# BUNCH_SPREAD px apart, under a cap of three blades or not): (on: -1 the stem's top, j twig j's end; length, strands,
# cap). The sprout is one capped bunch on its stem and a strand on each side; the shoot three twigs and a capped top.
WILLOW_STAGES = {
    0: dict(h=9.0, r=(0.7, 0.45), twigs=[(0.8, 20.0, 5.5)], bunches=[(0, 14, 1, False), (-1, 14, 1, True)]),
    1: dict(h=14.0, r=(0.85, 0.5), twigs=[(0.62, 30.0, 7.0), (0.75, 160.0, 7.0), (0.88, 270.0, 6.0)],
            bunches=[(0, 14, 1, False), (1, 20, 1, False), (2, 14, 1, False), (-1, 14, 1, True)]),
}
# the other way shown (pick B): no capped top, only strands off the twigs' arches (the stem and the twigs seen)
WILLOW_STAGES_B = {
    0: dict(h=9.0, r=(0.7, 0.45), twigs=[(0.8, 20.0, 5.5), (0.85, 200.0, 5.0)], bunches=[(0, 14, 1, False), (1, 14, 1, False)]),
    1: dict(h=14.0, r=(0.85, 0.5), twigs=[(0.62, 30.0, 7.0), (0.75, 160.0, 7.0), (0.88, 270.0, 6.0), (0.95, 100.0, 4.0)],
            bunches=[(0, 14, 1, False), (1, 20, 1, False), (2, 14, 1, False), (3, 14, 1, False)]),
}
TWIG_ARCH = (0.7, 0.9)      # a twig's rise along it: up x its length x (a q - b q^2), q 0..1 (its end 0.2 lower)
BUNCH_SPREAD = 5
# the palms' saplings: their leaves (n), each's length and half width (px) and its elevation at the root and the tip
# (degrees; palm22.Leaf e0, e1: a grown palm's (8, -42) / (35, -70), a seedling's stand up)
PALM_STAGES = {
    'fan_palm': {0: dict(n=2, L=9.0, W=4.6, e=(64.0, 22.0)), 1: dict(n=4, L=12.0, W=5.8, e=(56.0, 8.0))},
    'palm': {0: dict(n=3, L=11.5, W=2.4, e=(70.0, 20.0), teeth=0), 1: dict(n=4, L=15.5, W=3.2, e=(60.0, -14.0), teeth=3)},
}
SAP_W, SAP_H, SAP_OX, SAP_OY = 72, 72, 36, 58      # p3d_sapling's canvas


def unit(v):
    v = np.asarray(v, float); n = np.linalg.norm(v)
    return v / n if n > 1e-9 else v


# ---------------------------------------------------------------------------------------------- the young trees
def willow_up(s):
    """How far (px) the young willow's crown stands higher than the willow built at s (p3d_young.cy0_of's rule)."""
    import p3d_willow_palms as WP
    t, _ = WP.willow_tree(s, 0)
    lo, _ = t.yrange()
    return YOUNG_CY0 + (WILLOW_CY0 - OAK_CY0) * s ** (2 / 3) - (float(t.cy) + lo)


def young_willow(o):
    """willow_3d's willow at o['s'] (its variant o['v']), raised o['up'] px."""
    import p3d_willow_palms as WP
    orig = WP.willow_tree
    s = o['s']
    WP.willow_tree = lambda s_, v: orig(s, v)
    try:
        return WP.willow_3d(o)
    finally:
        WP.willow_tree = orig


def palm_at(key, s, v, deg):
    """p3d_willow_palms.palm_turned's palm at size s, variant v (export_p3d.palm_build's seed 11 + 7 v)."""
    import p3d_willow_palms as WP, palmtree22 as PT2, palm22 as P, kinds24 as K
    PT2.ZS = 1.0
    W, H = WP.CANVAS
    p = PT2.Palm('feather' if key == 'palm' else 'fan', s, W=W, H=H, ox=W / 2 + 0.5, oy=H - WP.MARGIN + 0.5,
                 seed=11 + 7 * v)
    snap = K.palm_snapshot(p)
    a = math.radians(deg); c, sn = math.cos(a), math.sin(a)
    for lf, phi in zip(p.leaves, snap['phis']):
        lf.phi = (phi - deg) % 360
    lx, lz = snap['lean']
    p.trunk.lean = (c * lx - sn * lz, sn * lx + c * lz)
    p.trunk.turn_a = a
    p.crown = P.Crown(p.leaves, W=p.W, H=p.H, ox=p.ox, oy=p.oy, C=p.trunk.top(), zs=1.0)
    return p


def young_palm(o):
    """palm_3d's palm at o['s'], variant o['v'], its scales' rows as far apart as export_p3d.palm_trunk lays them on a
    trunk of its size (the approved PALM_PV x its own pv over the grown one's)."""
    import p3d_willow_palms as WP, palmtree22 as PT2
    key, s, v = o['tree'], o['s'], o.get('v', 0)
    kind = 'feather' if key == 'palm' else 'fan'
    pv0 = WP.PALM_PV[key]
    WP.PALM_PV[key] = pv0 * PT2.make_trunk(kind, s).pv / PT2.make_trunk(kind, 1.0).pv
    orig = WP.palm_turned
    WP.palm_turned = lambda key_, deg_, zs: palm_at(key_, s, v, deg_)
    try:
        return WP.palm_3d(o)
    finally:
        WP.palm_turned = orig
        WP.PALM_PV[key] = pv0


# ---------------------------------------------------------------------------------------------- the saplings
def willow_species():
    """The willow of the thin size (willow22): its ramp, its bark, colour()."""
    import feet25 as F
    F.install()
    import export_pr3 as E3
    return E3.build_willow(0.42, 0)


def willow_parts(stage, v, plan='a'):
    """The willow's sapling (WILLOW_STAGES) in its own frame: its wood (p3d_tubes.Tube: the stem as
    p3d_sapling.broadleaf_parts leans it, the twigs arching), its bunches (anchor, the way out from the sapling's middle
    lighting it, hangmod22's module, whether it is capped)."""
    import p3d_tubes as PT, hangmod22 as HM
    st = (WILLOW_STAGES_B if plan == 'b' else WILLOW_STAGES)[stage]
    rng = random.Random(1009 * v + 7 * stage + sum(map(ord, 'willow')))
    turn0 = rng.uniform(0, 360)
    lean = rng.uniform(0.6, 1.4); la = math.radians(rng.uniform(0, 360))
    ts = np.linspace(0, 1, 24)
    stem = np.stack([lean * ts ** 2 * math.cos(la), -2.0 + (st['h'] + 2.0) * ts, lean * ts ** 2 * math.sin(la)], 1)
    rs = st['r'][0] + (st['r'][1] - st['r'][0]) * ts
    tubes = [PT.Tube(stem, rs, 'limb', 3 + v)]

    def on_stem(f):
        return stem[int(round((2.0 + f * st['h']) / (st['h'] + 2.0) * (len(stem) - 1)))]
    ends = []
    for j, (f, way, ln) in enumerate(st['twigs']):
        b = math.radians(turn0 + way)
        out = np.array([math.cos(b), 0.0, math.sin(b)])
        p0 = on_stem(f)
        q = np.linspace(0, 1, 8)
        tw = p0[None, :] + out[None, :] * (ln * q)[:, None] \
            + np.array([0.0, 1.0, 0.0])[None, :] * (ln * (TWIG_ARCH[0] * q - TWIG_ARCH[1] * q * q))[:, None]
        tubes.append(PT.Tube(tw, np.linspace(st['r'][1], 0.42, 8), 'limb', 11 + j))
        ends.append(tw[-1])
    anchors = []
    for on, length, strands, *cap in st['bunches']:
        anchors.append((stem[-1] + np.array([0.0, 0.8, 0.0]) if on == -1 else ends[on], length, strands,
                        cap[0] if cap else True))
    mid = np.mean([a[0] for a in anchors], 0) - np.array([0.0, 3.0, 0.0])
    bunches = []
    for i, (p, length, strands, cap) in enumerate(anchors):
        mod = HM.module(rng.choice(HM.SEEDS), flip=rng.random() < 0.5, length=length, kind='mix', nstr=strands,
                        spread=BUNCH_SPREAD, cap=cap)
        bunches.append((p, unit(p - mid), mod, cap))
    return dict(tubes=tubes, bunches=bunches)


def willow_sapling(o):
    """The willow's sapling (willow_parts) drawn as p3d_willow_palms.willow_3d draws a bunch: each a card of its drawing
    at its anchor facing the camera (LIFT_K x the oak's lift nearer), lit by the willow's rule (its base step by its
    way out . sun, hang_tones), over its wood (p3d_sapling.compose: the game's wood, the shadows)."""
    import p3d_willow_palms as WP, p3d_sapling as PSAP, p3d_ball as PB, p3d_broadleaf as BL
    v, stage = o.get('v', 0), o['stage']
    deg = float(o.get('deg', 0)); a = math.radians(deg); ca, sa = math.cos(a), math.sin(a)
    t = willow_species()
    parts = willow_parts(stage, v, o.get('plan', 'a'))
    L = BL.sun_world(o)
    Lt = np.array([ca * L[0] + sa * L[2], L[1], -sa * L[0] + ca * L[2]])

    def view(p):
        return np.array([ca * p[0] - sa * p[2], p[1], sa * p[0] + ca * p[2]])

    def scr(p):
        q = view(p); return SAP_OX + q[0], SAP_OY + q[2] - q[1]
    lift = PB.LIFT * WP.LIFT_K
    cards = []
    for p, n, mod, _cap in parts['bunches']:
        d = float(view(n) @ L)
        base = 4 if d > t.d1 else (3 if d > t.d2 else 2)
        tt = WP.hang_tones(mod, L, base == 2)
        leafm = tt > -9
        c = base + np.where(leafm, tt, -1.0)
        if d < t.dp: c = np.minimum(c, 5)
        sx, sy = scr(p)
        ax, ay = mod['anchor']
        ys, xs = np.nonzero(leafm | mod['back'])
        q = view(p)
        nr = float(q[1] + q[2]) + lift
        g = p - Lt * (p[1] / max(Lt[1], 1e-3))
        gx, gy = scr(g)
        cards.append((nr, xs + int(round(sx)) - ax, ys + int(round(sy)) - ay, np.clip(c[ys, xs], 0, len(t.ramp) - 1),
                      nr, int(round(gx - sx)), int(round(gy - sy))))
    return PSAP.compose(parts['tubes'], cards, deg, L, t.bark, t.colour)


def palm_sapling_leaves(key, stage, v):
    """The palm sapling's leaves (palm22.Leaf) round its middle, upper and lower ones by turns, in its own frame."""
    import palm22 as P, palms22 as PS
    st = PALM_STAGES[key][stage]
    rng = random.Random(1009 * v + 7 * stage + sum(map(ord, key)))
    off = rng.uniform(0, 360)
    p = PS.FAN if key == 'fan_palm' else PS.FEATHER
    out = []
    for i in range(st['n']):
        phi = off + 360.0 * i / st['n'] + rng.uniform(-18, 18)
        e0, e1 = st['e'][0] + rng.uniform(-6, 6), st['e'][1] + rng.uniform(-8, 8)
        L = st['L'] * rng.uniform(0.9, 1.08)
        W = st['W'] * rng.uniform(0.92, 1.06)
        kw = dict(q=p['q'], arch=p['arch'], layer=i % 2, kind='fan' if key == 'fan_palm' else 'feather', sw=p['sw'],
                  tipk=p['tipk'], r0=0.6)
        if key == 'fan_palm':
            kw.update(g0=p['g0'], gk=p['gk'])
        elif st.get('teeth'):
            kw.update(teeth=st['teeth'], seed=1009 * v + 31 * i, tooth_depth=p['tooth_depth'], tooth_from=0.35)
        out.append(P.Leaf(phi % 360, L, W, e0, e1, **kw))
    return out


def palm_sapling(o):
    """A palm's sapling: its young leaves from the ground (palm_sapling_leaves) drawn as p3d_willow_palms.palm_3d draws
    a grown palm's (palm_leaf: palm22's rules on each leaf, its edge the soft outline), nearest wins, their shadow."""
    import p3d_willow_palms as WP, palmtree22 as PT2, palm22 as P, palms22 as PS, p3d_broadleaf as BL
    key, v, stage = o['tree'], o.get('v', 0), o['stage']
    deg = float(o.get('deg', 0))
    L = BL.sun_world(o)
    kind = 'feather' if key == 'palm' else 'fan'
    PT2.ZS = P.ZS = 1.0
    leaves = palm_sapling_leaves(key, stage, v)
    for lf in leaves:
        lf.phi = (lf.phi - deg) % 360
    W, H, ox, oy = SAP_W, SAP_H, SAP_OX + 0.5, SAP_OY + 0.5
    C = np.array([0.0, 1.0, 0.0])
    crown = P.Crown(leaves, W=W, H=H, ox=ox, oy=oy, C=C, zs=1.0)
    kw = dict(ring=4, seam=2, dark_base=(0.12, 0.3), core_plus=1, mid_dark=0, heart=None, split=True, split_off=0.1,
              feather_drop=2.5, feather_exp=1.4, feather_base=(0.12, 0.3), core_inner=None)
    kw.update(PS.FAN_DRAW if kind == 'fan' else PS.FEATHER_DRAW)
    if kind == 'fan':
        kw['ring'] = 1
    ramp = np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for h in (PS.FAN_REF if kind == 'fan' else PS.FEA_REF)],
                    float)

    def paint(c):
        c = np.clip(c, 0, len(ramp) - 1)
        lo = np.floor(c).astype(int); hi = np.minimum(lo + 1, len(ramp) - 1); f = (c - lo)[..., None]
        return ramp[lo] * (1 - f) + ramp[hi] * f
    near = np.full((H, W), -1e18)
    col = np.zeros((H, W, 3))
    leaf = np.zeros((H, W), bool)
    for lf in crown.leaves:
        m, t, de, dn, b = WP.palm_leaf(crown, lf, L, kw)
        ys, xs = np.nonzero(m)
        win = dn[ys, xs] > near[ys, xs]
        ys, xs = ys[win], xs[win]
        c = paint(t[ys, xs])
        out = de[ys, xs] == 1
        c[out] = (c[out] + paint(np.zeros(int(out.sum())))) / 2.0
        col[ys, xs] = c; near[ys, xs] = dn[ys, xs]; leaf[ys, xs] = True
    import p3d_tubes as PT
    img = np.zeros((H, W, 3), np.uint8); img[:] = PT.KEY_G
    lp = PT2.leaf_points(crown)
    gsh = PT2.ground_shadow(lp, L, W, H, ox, oy)
    img[gsh] = PT.KEY_S
    img[leaf] = np.round(col[leaf]).astype(np.uint8)
    return dict(img=img, crown=leaf, ox=ox, oy=oy)


# ---------------------------------------------------------------------------------------------- jobs
def run(o):
    if o.get('stage') is not None:
        return willow_sapling(o) if o['tree'] == 'willow' else palm_sapling(o)
    if o['tree'] == 'willow':
        return young_willow(o)
    return young_palm(o)


def job(a):
    out, name, o = a
    path = os.path.join(out, name + '.npz')
    if os.path.exists(path): return name, 0.0
    t0 = time.time()
    if o['tree'] == 'willow' and o.get('stage') is None and o.get('up') == 'young':
        o = dict(o, up=willow_up(o['s']))
    r = run(o)
    np.savez_compressed(path, img_n=r['img'], crown_n=r['crown'], ox=r['ox'], oy=r['oy'])
    return name, round(time.time() - t0, 1)


def jobs():
    import p3d_willow_palms as WP
    J = {}
    base = dict(sun=0.40, world_sun=True, canvas=WP.CANVAS, margin=WP.MARGIN)
    for key in KEYS:
        for i in range(48):
            deg = 7.5 * i
            J['thin_%s_%02d' % (key, i)] = dict(base, tree=key, deg=deg, s=THIN, v=0)
            for v in (0, 1):
                o = dict(base, tree=key, deg=deg, s=YOUNG_S[key], v=v)
                if key == 'willow':
                    o['up'] = 'young'
                    J['yflat_willow_%d_%02d' % (v, i)] = dict(o, up=0.0)
                else:
                    J['y16_%s_%d_%02d' % (key, v, i)] = dict(o, s=0.16)
                J['y_%s_%d_%02d' % (key, v, i)] = o
                for stage in (0, 1):
                    J['s%d_%s_%d_%02d' % (stage, key, v, i)] = dict(tree=key, stage=stage, v=v, deg=deg, sun=0.40,
                                                                    world_sun=True)
                    if key == 'willow':
                        J['sB%d_%s_%d_%02d' % (stage, key, v, i)] = dict(J['s%d_%s_%d_%02d' % (stage, key, v, i)],
                                                                         plan='b')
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
