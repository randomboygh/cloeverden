"""Step 4 of the pseudo-3D trees (library plan/design/trees-requirements.md), the last family's mockup round: the willow,
the feather palm (palm) and the fan palm (fan_palm) built in the world's volume, as the approved oak and the broadleaf
species were (p3d_broadleaf.py), each from its own approved drawing of round 22 (export_pr3.py: the game's pictures now).

The willow (willow22's cascade with voids Б): its crown is the weeping bell (a dome over a skirt) taken whole into the
true frame (no depth squash: the bell as deep as it is wide), its hanging bunches set on it as willow22 sets them (rings
from the rim to the top, each bunch hanging as far as the rings below it ask), each bunch hangmod22's drawing as it is
(a cap of three blades over 3-4 strands of hanging leaves, its dark backing between them) on a card at its place on
the bell, lit as the game lights it now (hangmod22.tones: its base step by the bell's normal there and the sun, a
strand's half toward the sun on the screen lighter, high leaves lighter, low ones darker) by the sun of the world. The
card faces the camera at its anchor (as the oak's clumps: the whole bunch at its anchor's depth, so an upper ring's
strands hang over the lower rings' caps as approved; hanging straight down, 'vert', they sank into the dark mass),
LIFT_K x the oak's clump lift nearer the camera along the view's ray. The dark mass (the bell x 0.92, ramp step 1 as
now) only down to the voids: in the lowest part of the skirt (willow22's voids 0.65, each sector of the bell's round its
own height: void_jit) there is no mass and no backing, so the trunk and the far curtain's strands (their inner side, in
the shade: willow22's rule) are seen between the near ones. Its trunk, limbs and roots as tubes (p3d_tubes.py, the
outline of the game: p3d_broadleaf.game_wood).

The palms (palmtree22: already drawn from a true 3D model, leaves as 3D blades from the crown's middle, the trunk a
curved tube): taken with no depth squash (ZS 1 for the approved 0.9), each leaf a card along its blade (the game will
lay it as a strip of quads along the blade's middle line), drawn by palm22's rules on its own (its base step by its
middle's normal and the sun, the lower layer a step darker, the fan's rim, ring and core, the frond's lit midrib and
darker edges) and its edge pixels the soft outline (half way to the darkest step, as approved) wherever it ends,
what hides what decided per pixel by depth (the game's depth buffer), the dark heart a small ball in the crown's middle;
the trunk a tube with the diamond scales as its bark map (palmtree22.relief: crevice 1, body 2, lit rim 3), lit as
now (its shaded side one step down, not two: the scales keep their pattern all round), the crown's shade one step
more, the outline of the game's wood (p3d_broadleaf.game_wood's rule, its shaded side darker, none at the foot); its
spikes (old leaf stalks) and root nubs tiny tubes sticking out down and out, in the outline's tone (the dead tree's
twigs' rule), so they show on every side.

Run from tools/art/trees/src:
  python3 <this> <out dir> [workers] [name,name,...]     -> <out>/<name>.npz
Jobs: <key>_NN (NN 00 .. 47: the camera round the tree in steps of 7.5 degrees, the sun staying put in the world),
now_<key>_NN (the game's picture now, at the same camera: the sheets' «сейчас»). Then p3d_scene8.py (the GIF with the
house) and the sheets. Nothing is written into the repository."""
import sys, os, math, time, random
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from multiprocessing import Pool

KEYS = ('willow', 'palm', 'fan_palm')
CANVAS = (560, 780)
MARGIN = 246
BX = -2                     # render16.BX: the trunk's axis relative to the frames' origin (p3d_scene8.py)
WILLOW_ZSQ = 22.0 / 40.0    # willow22.willow_shape: the bell's depth squash (Part(prof, 40, 22))
LIFT_K = 0.89               # a bunch's lift over the bell: the oak's (p3d_ball.LIFT) x the blades' size (tree123.RATIO)
PALM_PV = {'palm': 128.0 / 48.0, 'fan_palm': 128.0 / 42.0}   # px between the scales' rows: whole periods in the
                            # game's bark map (export_p3d.BARK_ROWS 128), the approved 2.6 and 3.0 at full size
PALM_BAND_LOW = -1          # palmtree22.trunk_band: the trunk's shaded side one step down, not two
HEART_SINK = 1.5           # the trunk's top this many of its radii under the crown's middle (the leaves meet over it)
HEART_K = 0.55              # the heart (a dark ball in the crown's middle) at least this part of the trunk's top radius
SPIKE_R = 0.45              # a spike's and a nub's radius (px): a twig, drawn in the outline's tone
SIDE_X = 0.46               # the sun's x across the view at which a strand's halves are lit as approved (sun_at(0.40)
                            # at turn 0); nearer the view's axis the halves come alike (hang_tones)
SIDE_SCREEN = 0.51          # the sun's way on the screen this long (turn 0: |(0.46, -0.23)|) lights a cap's heart
                            # as approved; shorter (the sun behind or in front of the camera) less


def rot(deg, bx):
    """(tree -> view, view -> tree) for points and the turn of vectors, the camera turned by deg (turn24.maps)."""
    a = math.radians(deg); c, s = math.cos(a), math.sin(a)
    def tv(P):
        P = np.asarray(P, float)
        x, z = P[..., 0] - bx, P[..., 2]
        return np.stack([bx + c * x - s * z, P[..., 1], s * x + c * z], -1)
    def vt(P):
        P = np.asarray(P, float)
        x, z = P[..., 0] - bx, P[..., 2]
        return np.stack([bx + c * x + s * z, P[..., 1], -s * x + c * z], -1)
    def vec(V):
        V = np.asarray(V, float)
        return np.stack([c * V[..., 0] - s * V[..., 2], V[..., 1], s * V[..., 0] + c * V[..., 2]], -1)
    return tv, vt, vec


# ---------------------------------------------------------------------------------------------- the willow
def willow_tree(s=1.0, v=0):
    """The approved willow (export_pr3.build_willow) with its bell made round (true frame) and its bunches set on the
    round bell; its limbs carried into the true frame. -> (tree, limbs in the true frame)"""
    import export_pr3 as E3, turn24 as TU, tree123 as TT
    t = E3.build_willow(s, v)
    pos0 = TU.maps(0, WILLOW_ZSQ, 1.0, deg=0.0)[0]
    limbs0 = [TU.XLimb(lb, pos0) for lb in t.limbs]
    for pt in t.parts:
        pt.rz /= WILLOW_ZSQ
        pt.z0 /= WILLOW_ZSQ
        if hasattr(pt, 'lean'): pt.lean = (pt.lean[0], pt.lean[1] / WILLOW_ZSQ)
    st = 15 * TT.RATIO['blades']
    t._place_dome(st, st)
    return t, limbs0


def void_heights(t, n=None):
    """The voids' top in the crown's frame for each sector of the bell's round (willow22.void_lines in 3D): the lowest
    `voids` part of the skirt, each sector a random void_jit of that higher or lower (its own seed)."""
    pt = t.parts[0]
    zone = t.voids * (t.y_rim - t.y_bot)
    y0 = t.y_bot + zone
    n = n or max(8, int(round(2 * math.pi * pt.rx / 10.0)))
    rng = random.Random(t.seed * 131 + 17)
    a = t.void_jit * zone
    return y0, np.array([round(rng.uniform(-a, a)) for _ in range(n)], float)


def sector_of(th, n):
    return np.floor(np.mod(th, 2 * math.pi) / (2 * math.pi) * n).astype(int) % n


def hang_tones(mod, L, shade):
    """hangmod22.tones' 'leaf' rule (the willow's light), the sun's side taken smoothly: the approved rule lights the
    half of each strand toward the sun on the screen by the sign of the sun's x there alone, so on a camera turn that
    brings the sun past the screen's vertical (behind the camera or the tree) every strand swaps its lit half at once.
    Here that sign is the sun's x across the view (L[0]) / SIDE_X, clamped to -1 .. 1: the approved rule where the
    sun stands well to a side, the halves alike where it stands behind or in front of the camera; and a cap's heart
    is lit by the sun's way on the screen as long as it is (SIDE_SCREEN: the approved length), not its direction."""
    import hang22 as HG
    wx = max(-1.0, min(1.0, float(L[0]) / SIDE_X))
    l2 = np.array([L[0], L[2] - L[1]], float) / SIDE_SCREEN
    l2 = l2 / max(1.0, float(np.linalg.norm(l2)))
    leaf, role = mod['leaf'], mod['role']
    t = np.full(leaf.shape, -9.0)
    hw = mod.get('half_w', 12.0)
    ox = mod['anchor'][0]
    ys, xs = np.nonzero(leaf >= 0)
    for y, x in zip(ys, xs):
        k = leaf[y, x]
        c = role[y, x]
        v = -1.0 if c in 'OV' else 0.0
        nm, x0, y0, ax, si, i, n = mod['leaves'][k]
        if si < 0:                                  # the cap: lit, its heart where it faces the sun
            b = HG.B[nm]
            a = b.way if not mod['flip'] else math.pi - b.way
            f = max(0.3, math.cos(a) * l2[0] + math.sin(a) * l2[1])
            v += 1
            if c == 'H' and f > 0.45: v += 1
            t[y, x] = v
            continue
        f = (ax - ox) / hw * wx * 0.9 + (0.45 if i == 0 else (0.2 if i < n * 0.4 else (-0.15 if i < n - 1 else -0.35)))
        s_ = 1 if f > 0.3 else (0 if f > -0.4 else -1)
        if s_ > 0 and c == 'H' and f > 0.55: v += 1
        if s_ > 0: v += 1
        elif s_ < 0: v -= 0.75 if shade else 1
        t[y, x] = v
    return t


def willow_3d(o):
    import p3d_ball as PB, p3d_tubes as PT, p3d_broadleaf as BL
    import feet25 as F
    F.install()
    import all23 as A, look24 as LK, render7 as R, hangmod22 as HM
    LK.W, LK.H = o.get('canvas', CANVAS); A.MARGIN = o.get('margin', MARGIN)
    t, limbs0 = willow_tree(1.0, o.get('v', 0))
    up = float(o.get('up', 0.0))                     # a try: the crown this many px higher, the trunk stretched
    if up:
        import turn24 as TU
        t.cy += up
        ya, yb = float(t.h0), float(limbs0[0].at(1.0)[1])
        def lift_pt(p, ya=ya, yb=yb):
            return p + np.array([0.0, up * min(1.0, max(0.0, (p[1] - ya) / (yb - ya))), 0.0])
        limbs0 = [TU.XLimb(lb, lift_pt) for lb in limbs0]
    deg = float(o.get('deg', 0)); bx = BX
    tv, vt, vec = rot(deg, bx)
    L = BL.sun_world(o)
    light2 = R.norm((L[0], L[2] - L[1]))
    H, W = t.H, t.W
    ox, oy, cy = t.ox, t.oy, float(t.cy)
    pt = t.parts[0]
    y_void, joff = void_heights(t)
    nsec = len(joff)
    lift = PB.LIFT * o.get('lift_k', LIFT_K)
    card = o.get('card', 'face')
    lo, hi = t.yrange()
    # the dark mass: the bell x 0.92 above the voids (nearness y + z in the tree's frame; y + cy is the height)
    Yg, Xg = np.mgrid[0:H, 0:W]
    sxg = (Xg + 0.5 - ox); syg = (Yg + 0.5 - oy + cy)
    ckey = np.full((H, W), -1e9)
    rxz = pt.rx * 1.6 + 10
    xa, xb = max(0, int(ox - rxz)), min(W, int(ox + rxz) + 1)
    ya, yb = max(0, int(oy - cy - rxz - hi) - 1), min(H, int(oy - cy + rxz - lo) + 2)
    sxb, syb, ckb = sxg[ya:yb, xa:xb], syg[ya:yb, xa:xb], ckey[ya:yb, xa:xb]
    for y in np.arange(lo, hi + 0.5, 0.5):
        Pv = np.stack([sxb, np.full_like(sxb, y), syb + y], -1)
        Pt = vt(Pv)
        m = t.inside(Pt[..., 0], y, Pt[..., 2], k=0.92)
        if not m.any(): continue
        cx, cz = pt.axis(y - pt.y0) if hasattr(pt, 'axis') else (pt.x0, pt.z0)
        th = np.arctan2(Pt[..., 2] - cz, Pt[..., 0] - cx)
        m &= y >= y_void + joff[sector_of(th, nsec)]
        ckb[m] = y + (syb[m] + y)
    core = ckey > -1e8
    # the bunches
    tone_cache = {}

    def tones(mod, shade):
        k = (id(mod), shade)
        if k not in tone_cache:
            tone_cache[k] = (HM.tones(mod, light2, shade=shade, light=t.light) if o.get('side') == 'sign'
                             else hang_tones(mod, L, shade))
        return tone_cache[k]
    items = []
    for j, (p, n, mod) in enumerate(t.mods):
        if mod.get('style') != 'hang': continue
        pv = tv(p); nv = vec(n)
        sx, sy = ox + pv[0], oy + pv[2] - (pv[1] + cy)
        d = float(nv @ L)
        base = 4 if d > t.d1 else (3 if d > t.d2 else 2)
        tt = tones(mod, base == 2)
        leafm = tt > -9
        mask = leafm | mod['back']
        c = base + np.where(leafm, tt, -1.0)
        if d < t.dp: c = np.minimum(c, 5)
        ax, ay = mod['anchor']
        X0 = int(round(sx)) - ax; Y0 = int(round(sy)) - ay
        ys, xs = np.nonzero(mask)
        dyp = (ys - ay).astype(float)
        hgt = p[1] - dyp                                    # its height, hanging straight down (the crown's frame)
        cx, cz = pt.axis(p[1] - pt.y0) if hasattr(pt, 'axis') else (pt.x0, pt.z0)
        yv = y_void + joff[sector_of(math.atan2(p[2] - cz, p[0] - cx), nsec)]
        void = hgt < yv
        lf = leafm[ys, xs]
        keep = lf | ~void                                   # no backing in the voids
        col = c[ys, xs]
        if nv[2] < 0:                                       # a far bunch: under the mass its inner side, in the shade
            ti = tones(mod, True)
            ci = np.clip(2 + np.where(leafm, ti, -1.0), 0, 6)
            col = np.where(void & lf, ci[ys, xs], col)
        col = np.clip(col, 0, len(t.ramp) - 1)
        nr = (pv[1] + cy) + pv[2] + lift - (dyp if card == 'vert' else np.zeros_like(dyp))
        Y, X = ys + Y0, xs + X0
        ok = keep & (Y >= 0) & (Y < H) & (X >= 0) & (X < W)
        items.append((Y[ok], X[ok], col[ok], nr[ok]))
    # the wood
    def crown_shade(P):
        P = np.asarray(P, float)
        res = np.zeros(len(P), bool)
        if L[1] < 0.1 or not len(P): return res
        for hh in np.arange(cy + lo, cy + hi + 1, 1.5):
            t_ = (hh - P[:, 1]) / L[1]
            q = P + L[None, :] * t_[:, None]
            qt = vt(q)
            res |= (t_ > 0) & t.inside(qt[:, 0], np.full(len(P), hh - cy), qt[:, 2], lim=0.95)
        return res
    front = np.where(core, ckey + cy, -1e18)
    for Y, X, c, nr in items:
        np.maximum.at(front, (Y, X), nr)
    tubes = PT.build_tubes(t, limbs0, getattr(t, 'base', '122'), o.get('roots', 'short'))
    tvb, layers, wnear, tid = PT.wood_render(tubes, deg, bx, ox, oy, H, W, L, crown_shade, front)
    step = BL.game_wood(layers, wnear, tid, L)
    # the ground shadow: the bell's and the wood's
    gsh = PT.ground_shadow_tubes(tvb, L, ox, oy, H, W)
    if L[1] >= 0.1:
        gx = Xg + 0.5 - ox; gz = Yg + 0.5 - oy
        jit = 0.92 + 0.08 * (((Xg // 2) * 7 + (Yg // 2) * 13) % 5) / 4
        for hh in np.arange(cy + lo, cy + hi + 1, 1.5):
            q = np.stack([gx + L[0] / L[1] * hh, np.full_like(gx, hh), gz + L[2] / L[1] * hh], -1)
            qt = vt(q)
            gsh |= t.inside(qt[..., 0], hh - cy, qt[..., 2], lim=jit)
    img = np.zeros((H, W, 3), np.uint8); img[:] = PT.KEY_G
    img[gsh] = PT.KEY_S
    near = np.full((H, W), -1e18)
    wm = step >= 0
    img[wm] = PT.bark_colour(t.bark, step[wm]); near[wm] = wnear[wm]
    cm = core & (ckey + cy > near)
    img[cm] = t.colour(np.ones(int(cm.sum()))); near[cm] = ckey[cm] + cy
    leaf = np.zeros((H, W), bool)
    for Y, X, c, nr in items:
        vis = nr >= near[Y, X]
        img[Y[vis], X[vis]] = t.colour(c[vis]); near[Y[vis], X[vis]] = nr[vis]; leaf[Y[vis], X[vis]] = True
    nb = len(items)
    return dict(img=img, near=near, crown=leaf | cm, ox=ox, oy=oy, cy=cy, core=core, wood=tid >= 0,
                ntubes=len(tubes), nmods=nb, fk=1.0, R=[pt.rx])


def willow_now(o):
    """The game's picture of the willow now (export_pr3: round 22's cascade, its depth squashed as approved), turned by
    the camera (kinds24.willow_turn), lit by the sun of the world."""
    import feet25 as F
    F.install()
    import export_pr3 as E3, kinds24 as K, all23 as A, look24 as LK, render7 as R, outline23 as O, turn24 as TU
    import p3d_broadleaf as BL
    LK.W, LK.H = o.get('canvas', CANVAS); A.MARGIN = o.get('margin', MARGIN)
    t = E3.build_willow(1.0, o.get('v', 0))
    snap = K.willow_snapshot(t)
    deg = float(o.get('deg', 0))
    if deg:
        _maps = TU.maps
        TU.maps = lambda n, zi, zo, bx=None, deg_=None: _maps(n, zi, zo, bx, deg)
        try: K.willow_turn(t, 0, snap)
        finally: TU.maps = _maps
    L = BL.sun_world(o)
    t.L = L; t.light2 = R.norm((L[0], L[2] - L[1])); t._tones = {}; t._core = None; t._voidl = None
    img = t.render(ground=A.KEY_G, shade=A.KEY_S)
    O.outline(img, 'willow')
    leaf = np.zeros((t.H, t.W), bool)
    for p, n, mod in t.mods:
        Y, X, _ = t.module_pixels(p, n, mod)
        leaf[Y, X] = True
    core = t.core()
    return dict(img=img, near=np.zeros((t.H, t.W), np.float32), crown=leaf | core, ox=t.ox, oy=t.oy, cy=float(t.cy),
                core=core, wood=np.zeros((t.H, t.W), bool), ntubes=0, nmods=len(t.mods), fk=1.0, R=[])


# ---------------------------------------------------------------------------------------------- the palms
def palm_draw_kw(p):
    """palm22.draw's arguments for the palm, as Palm.layers sets them."""
    import palms22 as PS
    kw = dict(ring=4, seam=2, dark_base=(0.12, 0.3), core_plus=1, mid_dark=0, heart=None, split=True, split_off=0.1,
              feather_drop=2.5, feather_exp=1.4, feather_base=(0.12, 0.3), core_inner=None)
    kw.update(PS.FAN_DRAW if p.kind == 'fan' else PS.FEATHER_DRAW)
    if kw.get('heart'):
        r = max(2, kw['heart'][0] * p.k)
        if p.kind == 'fan' and p.k < 0.9:
            r = max(r, p.trunk.r_top + 0.5)
        kw['heart'] = (r, kw['heart'][1])
    if p.kind == 'fan': kw['ring'] = max(1, int(round(kw['ring'] * (0.6 + 0.4 * p.k))))
    return kw


def palm_leaf(crown, lf, L, kw):
    """One leaf as palm22.draw lays it, on its own: (its pixels, their steps before the edge rule, their distance from
    its own edge, their nearness y + z, its base step)."""
    import palm22 as P
    H, W = crown.Himg, crown.Wimg
    cov, att, nrm = crown.raster(lf)
    m = crown.mask(cov, att, 0.5 if lf.kind == 'fan' else 0.42)
    b, d = P.leaf_base(lf, crown, L)
    de = P.edge_dist(m)
    _, _, Qm = lf.surface(crown.C, 3, 3)
    nmid = P.normals(Qm)[1, 1]
    lfac = np.nan_to_num((nrm @ L) - float(nmid @ L))
    t = np.full((H, W), float(b))
    t[de == 2] = b - 1
    t[(de == 2) & (lfac > 0.04)] = b
    ring = kw['ring']
    core = np.where(lfac > 0.0, de >= 3, de > ring)
    ph = math.radians(lf.phi)
    cdir = np.array([math.sin(ph), 0.0, math.cos(ph)])
    cl = float(cdir @ L)
    far = np.zeros((H, W), bool)
    if kw['split'] and abs(cl) > 0.12:
        far = np.nan_to_num(att['v']) * np.sign(cl) < -kw['split_off']
    if lf.kind == 'fan':
        core &= att['s'] < 0.93
        if kw['split'] == 'ring':
            core &= ~(far & (de <= ring + 3))
            t[core] = b + kw['core_plus']
            if kw['core_inner'] is not None:
                t[core & (de >= ring + kw['core_inner']) & ~far] = b + 1
            t[far & (de == 2)] = b - 1
        else:
            t[core] = b + kw['core_plus']
            t[far & (de >= 2)] -= 1
        mid, _ = P.axis_pixels(crown, lf)
        for (y, x) in mid:
            if 0 <= y < H and 0 <= x < W and m[y, x] and de[y, x] >= 2:
                t[y, x] = b - kw['mid_dark']
    else:
        av = np.abs(np.nan_to_num(att['v']))
        t = b + 1 - kw['feather_drop'] * av ** kw['feather_exp']
        t = np.where(far, t - 0.5, t)
        sg = np.nan_to_num(att['s'])
        t = np.where(sg > 0.86, t - 1, t)
        t = np.round(t * 2) / 2
    sg = att['s']
    db = kw['dark_base'] if lf.kind == 'fan' else kw['feather_base']
    t[(sg < db[1]) & m] -= 1
    t[(sg < db[0]) & m] -= 1
    if d is not None:
        t = np.minimum(t, 6 if d > (0.92 if lf.kind != 'fan' else 0.85) else 5)
    return m, t, de, att['d'], b


def palm_turned(key, deg, zs):
    """The approved palm (export_pr3.build_palm's, variant 0) seen by a camera turned by deg (kinds24.palm_turn for any
    angle), its depth squashed by zs (the approved 0.9, the true 1)."""
    import palmtree22 as PT2, palm22 as P, kinds24 as K
    PT2.ZS = zs
    W, H = CANVAS
    p = PT2.Palm('feather' if key == 'palm' else 'fan', 1.0, W=W, H=H, ox=W / 2 + 0.5, oy=H - MARGIN + 0.5, seed=11)
    snap = K.palm_snapshot(p)
    a = math.radians(deg); c, s = math.cos(a), math.sin(a)
    for lf, phi in zip(p.leaves, snap['phis']):
        lf.phi = (phi - deg) % 360
    lx, lz = snap['lean']
    p.trunk.lean = (c * lx - s * lz, s * lx + c * lz)
    p.trunk.turn_a = a
    p.crown = P.Crown(p.leaves, W=p.W, H=p.H, ox=p.ox, oy=p.oy, C=p.trunk.top(), zs=zs)
    return p


def palm_bark(key, trunk, rows=128):
    """The diamond scales as a bark map (p3d_tubes.bark_wrap's layout: W_TEX columns round the trunk, a row a px along
    it, wrapping): palmtree22.relief at the trunk's own count of scales round, PALM_PV px between the rows."""
    import palmtree22 as PT2, p3d_tubes as PT
    n_around = max(4, int(round(2 * math.pi * float(np.mean(trunk.radius(np.linspace(0, 1, 50)))) / trunk.pu)))
    cols = PT.W_TEX
    U, V = np.meshgrid(np.arange(cols) + 0.5, np.arange(rows) + 0.5)
    rel, _, _, _ = PT2.relief(U / cols * n_around + trunk.phase, V / PALM_PV[key])
    return rel.astype(int), n_around


def palm_tubes(p, key):
    """The trunk (from a little under the ground to the crown's middle), its spikes and root nubs as tubes in the palm's
    own true frame (turn 0: its lean as built), and the bark map."""
    import p3d_tubes as PT
    tr = p.trunk
    lean0 = tr.lean
    tt = np.linspace(0, 1, 400)
    r_eff = float(tr.radius(np.array([1.0]))[0])
    tt = tt[tr.centre(tt)[:, 1] <= tr.Ht - r_eff * HEART_SINK]      # its top under the crown's heart
    C = tr.centre(tt); r = tr.radius(tt)
    Cf = np.array([[0.0, -3.0, 0.0], [0.0, -1.5, 0.0]])
    C = np.concatenate([Cf, C]); r = np.concatenate([[r[0], r[0]], r])
    trunk = PT.Tube(C, r, 'trunk', 7, v0=-3.0)
    trunk.tex, n_around = palm_bark(key, tr)
    tubes = [trunk]
    rng = random.Random(tr.seed * 7 + 3)
    # spikes: rows of old leaf stalks every other row of scales, half the scales round a row (offset row to row),
    # each down and out; the top ones under the crown's heart left out
    gap = max(3.0, 2 * PALM_PV[key])
    seg = np.linalg.norm(np.diff(tr.centre(tt), axis=0), axis=1)
    arc = np.concatenate([[0], np.cumsum(seg)])
    top = arc[-1] - (tr.r_top + 3)
    m = max(3, n_around // 2)
    row = 0
    a_ = 3.0 + rng.uniform(0, gap)
    while a_ < top:
        tq = float(np.interp(a_, arc, tt))
        c0 = tr.centre(np.array([tq]))[0]; T = tr.tangent(np.array([tq]))[0]
        rr = float(tr.radius(np.array([tq]))[0])
        e1 = np.array([1.0, 0.0, 0.0]) - T * T[0]; e1 /= np.linalg.norm(e1)
        e2 = np.cross(T, e1)
        for j in range(m):
            if rng.random() > tr.spikes: continue
            th = 2 * math.pi * (j + 0.5 * (row % 2)) / m + rng.uniform(-0.25, 0.25)
            nrm = math.cos(th) * e1 + math.sin(th) * e2
            ln = 2.5 if rng.random() < tr.spike2 else 1.6
            d = nrm * 0.7071 - T * 0.7071
            P0 = c0 + nrm * (rr - 0.3)
            Cs = np.stack([P0 + d * f for f in np.linspace(0, rr * 0.0 + 0.3 + ln, 6)])
            tubes.append(PT.Tube(Cs, np.full(len(Cs), SPIKE_R), 'spike', j))
        row += 1
        a_ += gap + rng.choice((-1, 0, 0, 1))
    # root nubs at the foot, out and down into the ground
    for j in range(tr.nubs + 1):
        th = 2 * math.pi * (j + rng.uniform(-0.2, 0.2)) / (tr.nubs + 1) + 0.6
        nrm = np.array([math.cos(th), 0.0, math.sin(th)])
        P0 = np.array([0.0, 1.2, 0.0]) + nrm * (tr.r_foot - 0.3)
        d = nrm * 0.6 - np.array([0.0, 0.8, 0.0])
        Cs = np.stack([P0 + d * f for f in np.linspace(0, 3.0, 6)])
        tubes.append(PT.Tube(Cs, np.full(len(Cs), SPIKE_R + 0.25), 'spike', 50 + j))
    tr.lean = lean0
    return tubes


def palm_wood(layers, near, tid, L, smap, reach):
    """The palm's wood steps and nearness: the trunk by its scales (the bark map), lit by the band 0 / -1, the crown's
    shade one step more (palmtree22.draw_trunk), no halftones; ONE outline round the trunk as the game's wood has it
    (p3d_broadleaf.game_wood: on its last pixel, none at the bottom, its tone OUTLINE_TONE darker by the light's band,
    here no lower than PALM_BAND_LOW); the spikes and nubs in the outline's tone where the trunk is not (the game draws
    them in the outline's pass only, so they show off the trunk's sides, never as specks over its scales)."""
    import p3d_tubes as PT, p3d_broadleaf as BL
    H, W = near.shape
    step = np.full((H, W), -1.0)
    wn = np.full((H, W), -1e18)
    U = np.zeros((H, W), bool)
    N = np.zeros((H, W, 3)); rr = np.zeros((H, W))
    to = np.array([0.0, 1.0, 1.0]) / math.sqrt(2.0)
    spikes = []
    for j, (tb, lay) in enumerate(layers):
        if tb.kind == 'spike':
            spikes.append(lay)
            continue
        y0, x0, h, w = lay['y0'], lay['x0'], lay['h'], lay['w']
        U[y0:y0 + h, x0:x0 + w] |= lay['cov']
        ys, xs = np.nonzero(lay['cov'] & (lay['y'] >= 0) & (lay['near'] > wn[y0:y0 + h, x0:x0 + w]))
        Nq = lay['N'][ys, xs]
        d = Nq @ L
        band = np.where(d > -0.05, 0, -1)
        if smap is not None:
            sh = smap.shaded(lay['P'][ys, xs], reach=reach)
            band = np.where(sh, np.maximum(band - 1, PALM_BAND_LOW), band)
        row = np.mod(np.floor(lay['v'][ys, xs]).astype(int), len(tb.tex))
        col = np.clip(np.floor(lay['u'][ys, xs]).astype(int), 0, PT.W_TEX - 1)
        Y, X = ys + y0, xs + x0
        step[Y, X] = np.clip(tb.tex[row, col] + band, 0, 3)
        wn[Y, X] = lay['near'][ys, xs]; N[Y, X] = Nq; rr[Y, X] = lay['r'][ys, xs]
    seen = step >= 0
    nt = N + to
    dl = (nt @ L) / np.maximum(np.linalg.norm(nt, axis=-1), 1e-9)
    tone = np.clip(BL.OUTLINE_TONE + np.where(dl > -0.05, 0.0, -1.0), 0.0, 3.0)
    inner = U.copy()
    pu = np.pad(U, 1)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        inner &= pu[1 + dy:1 + dy + H, 1 + dx:1 + dx + W]
    rim = seen & ~inner & (rr >= BL.OUTLINE_R)
    sx, sy = N[..., 0], N[..., 2] - N[..., 1]
    bottom = sy >= BL.OUTLINE_DOWN * np.hypot(sx, sy)
    line = rim & ~bottom
    step[line] = tone[line]
    for lay in spikes:
        y0, x0, h, w = lay['y0'], lay['x0'], lay['h'], lay['w']
        ys, xs = np.nonzero(lay['cov'] & (lay['y'] >= 0) & ~U[y0:y0 + h, x0:x0 + w])
        Y, X = ys + y0, xs + x0
        nq = lay['N'][ys, xs] + to
        dq = (nq @ L) / np.maximum(np.linalg.norm(nq, axis=-1), 1e-9)
        nr = lay['near'][ys, xs]
        win = nr > wn[Y, X]
        Y, X = Y[win], X[win]
        step[Y, X] = np.clip(BL.OUTLINE_TONE + np.where(dq[win] > -0.05, 0.0, -1.0), 0.0, 3.0)
        wn[Y, X] = nr[win]
    return step, wn


def palm_3d(o):
    import p3d_tubes as PT, p3d_broadleaf as BL
    import palmtree22 as PT2, palm22 as P
    key = o['tree']
    deg = float(o.get('deg', 0))
    L = BL.sun_world(o)
    p0 = palm_turned(key, 0.0, 1.0)
    tubes = palm_tubes(p0, key)
    p = palm_turned(key, deg, 1.0)
    H, W, ox, oy = p.H, p.W, p.ox, p.oy
    kw = palm_draw_kw(p)
    ramp = np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for h in p.ramp], float)
    bark = np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for h in p.bark], float)

    def paint(c):
        c = np.clip(c, 0, len(ramp) - 1)
        lo = np.floor(c).astype(int); hi = np.minimum(lo + 1, len(ramp) - 1); f = (c - lo)[..., None]
        return ramp[lo] * (1 - f) + ramp[hi] * f
    # the leaves, nearest wins
    near = np.full((H, W), -1e18)
    col = np.zeros((H, W, 3))
    leaf = np.zeros((H, W), bool)
    for lf in p.crown.leaves:
        m, t, de, dn, b = palm_leaf(p.crown, lf, L, kw)
        ys, xs = np.nonzero(m)
        win = dn[ys, xs] > near[ys, xs]
        ys, xs = ys[win], xs[win]
        c = paint(t[ys, xs])
        out = de[ys, xs] == 1
        c[out] = (c[out] + paint(np.zeros(int(out.sum())))) / 2.0     # the soft outline: half way to the darkest
        col[ys, xs] = c; near[ys, xs] = dn[ys, xs]; leaf[ys, xs] = True
    # the heart: a small ball in the crown's middle, the darkest step but one
    r_h, st_h = kw['heart']
    r_h = max(r_h * 0.8, HEART_K * float(p.trunk.radius(np.array([1.0]))[0]))
    Cc = p.crown.C
    Yg, Xg = np.mgrid[0:H, 0:W]
    a = (Xg + 0.5 - ox) - Cc[0]
    Ys = Yg + 0.5 - oy
    bq = Ys - Cc[2]
    disc = 2 * r_h * r_h - 2 * a * a - (bq + Cc[1]) ** 2
    hm = disc >= 0
    yh = (Cc[1] - bq + np.sqrt(np.maximum(disc, 0))) / 2.0
    nh = 2 * yh + Ys
    hv = hm & (nh > near)
    col[hv] = paint(np.full(int(hv.sum()), float(st_h))); near[hv] = nh[hv]; leaf |= hv
    # the wood (the palm's axis at x = 0 of its frame)
    lp = PT2.leaf_points(p.crown)
    smap = PT2.ShadowMap(lp, L)
    tvb, layers, wnear, tid = PT.wood_render(tubes, deg, 0.0, ox, oy, H, W, L, None, None)
    step, wnear = palm_wood(layers, wnear, tid, L, smap, 14 * p.k)
    img = np.zeros((H, W, 3), np.uint8); img[:] = PT.KEY_G
    tp = np.concatenate([tb.C for tb in tvb if tb.kind == 'trunk'])
    gsh = PT2.ground_shadow(np.concatenate([lp, tp]), L, W, H, ox, oy)
    img[gsh] = PT.KEY_S
    nb = np.full((H, W), -1e18)
    wm = step >= 0
    lo_ = np.floor(step[wm]).astype(int); hi_ = np.minimum(lo_ + 1, 3); f = (step[wm] - lo_)[:, None]
    img[wm] = np.round(bark[lo_] * (1 - f) + bark[hi_] * f).astype(np.uint8); nb[wm] = wnear[wm]
    lv = leaf & (near > nb)
    img[lv] = np.round(col[lv]).astype(np.uint8); nb[lv] = near[lv]
    # the frames' origin: the trunk's axis at ox + BX (p3d_scene8.py)
    return dict(img=img, near=nb, crown=lv, ox=ox - BX, oy=oy, cy=float(p.trunk.Ht), core=hv & lv, wood=tid >= 0,
                ntubes=len(tubes), nmods=len(p.crown.leaves), fk=1.0, R=[])


def palm_now(o):
    """The game's picture of the palm now (palmtree22 with its approved depth squash 0.9), turned by the camera, lit by
    the sun of the world."""
    import p3d_broadleaf as BL, all23 as A
    p = palm_turned(o['tree'], float(o.get('deg', 0)), 0.9)
    p.sun = BL.sun_world(o)
    gs, pic, m = p.layers(ground='ff00ff')
    img = np.zeros((p.H, p.W, 3), np.uint8); img[:] = (255, 0, 255)
    img[gs] = (0, 255, 255)
    img[m] = pic[m]
    return dict(img=img, near=np.zeros((p.H, p.W), np.float32), crown=m & ~p.trunk_mask, ox=p.ox - BX, oy=p.oy,
                cy=float(p.trunk.Ht), core=np.zeros((p.H, p.W), bool), wood=p.trunk_mask, ntubes=0,
                nmods=len(p.leaves), fk=1.0, R=[])


# ---------------------------------------------------------------------------------------------- jobs
def job(a):
    out, name, o = a
    path = os.path.join(out, name + '.npz')
    if os.path.exists(path): return name, 0.0
    t0 = time.time()
    now = name.startswith('now_')
    if o['tree'] == 'willow': r = willow_now(o) if now else willow_3d(o)
    else: r = palm_now(o) if now else palm_3d(o)
    np.savez_compressed(path, img_n=r['img'], near_n=r['near'].astype(np.float32), crown_n=r['crown'], ox=r['ox'],
                        oy=r['oy'], cy=r['cy'], core=r['core'], wood=r['wood'], ntubes=r['ntubes'], nmods=r['nmods'],
                        fk=r['fk'], R=np.array(r['R'], float))
    return name, round(time.time() - t0, 1), r['nmods']


def jobs():
    J = {}
    base = dict(sun=0.40, world_sun=True, canvas=CANVAS, margin=MARGIN)
    for key in KEYS:
        for i in range(48):
            J['%s_%02d' % (key, i)] = dict(base, tree=key, deg=7.5 * i)
            J['now_%s_%02d' % (key, i)] = dict(base, tree=key, deg=7.5 * i)
    for i in (0, 6, 12, 18, 24, 30, 36, 42):        # tries: the willow's bunches hanging straight down (their depth
        J['willow_vert_%02d' % i] = dict(base, tree='willow', deg=7.5 * i, card='vert')   # by where they hang)
        J['willow_up_%02d' % i] = dict(base, tree='willow', deg=7.5 * i, up=17.0)  # the crown 17 px higher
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
            for r in p.imap_unordered(job, todo): print(*r, flush=True)
