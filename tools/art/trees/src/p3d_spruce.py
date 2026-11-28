"""A spruce whose fronds are ONE drawing (frond 6 of the reference's ring) set as a card in 3D on every branch, instead
of 25 hand-drawn fronds picked by the branch's direction: the card lies along the branch and is drawn as the game's
camera sees it (screen = x, z - y, depth at full size); a branch growing to the right gets the drawing mirrored; a side
frond may be rolled about its rachis, the edge toward the camera up (roll), which makes it as narrow as the reference's
side fronds; the contour is drawn again after the turn (as the game does for bark). hatch = N draws needle strokes over
the source drawing first. The tree's layout (with its depth squash on the places), light rule, trunk and shadow are the
approved generator's. A roof-like fold of the two halves (fold) was tried and looks worse than the roll.
The second round (JOBS2, run only when named): every frond set at random on its tier (jy, ja, jl, jdroop) and
drooping more than its branch (droop at the lowest tier, droop_top at the top); zs = 1 builds the tree with no depth
squash on the places of its branches either (conifer21.ZS), wide = the cone's width (1.5: the approved one).
The third round (h3*): no squash, the base as wide on the screen as the approved spruce's, the droop as before;
spacing = px between fronds along a tier (12), jr = the most a frond moves along its tier (px; it still turns by ja),
hc = the cone's height (106), tiers_k = how close its tiers stand (1.5).
The fourth round (h4*, gif00 .. gif47): widen = tiers 1, 2 at least these parts of the lowest tier's radius; stable =
each frond's random drawn in the tree's own frame (a turned view moves the same fronds); deg = the tree's turn.
The fifth round (h5*, gifb00 .. gifb47): base = the lowest tier's radius x this; picked widen (0.97, 0.93), base 0.95.
The sixth round (h6*, gifc00 .. gifc47): drop = px the crown is lowered by; world_sun = the sun stays put in the world
while the camera goes round (it turns by deg in the view); canvas, margin = a bigger canvas for the shadows.
Run from tools/art/trees/src:
  python3 <this> <out dir> [workers] [name,name,...]    trees -> <out>/<name>.npz;  with no names also <out>/ring.npz
                                                        (the ring of 25 directions)
Nothing is written into the repository."""
import sys, os, math, time, random
import numpy as np
sys.path.insert(0, '.')
from multiprocessing import Pool

KEY = 'spruce'
_SPEC0 = None
_WIDEN = None           # the fourth round: tiers 1, 2, .. at least these parts of the lowest tier's radius
_BASE = None            # the fifth round: the lowest tier's radius x this (after the widening, which reads it as built)
ZS_PLACES = 0.45        # the depth squash of the branches' places (conifer21.ZS); 1: none, as the game's camera sees them
UP = np.array([0.0, 1.0, 0.0])


def unit(v):
    v = np.asarray(v, float); n = np.linalg.norm(v)
    return v / n if n > 1e-9 else v


def cam(v):
    """Where a 3D vector points on the game's screen (x right, y down): depth at full size."""
    return np.array([v[0], v[2] - v[1]])


def source(i, hatch=0):
    """Frond i of the reference: its pixels as 1 body / 0 a needle stroke inside (the contour counts as body: it is
    drawn again after the turn), and its half widths on both sides of the rachis. hatch = N: needle strokes are drawn
    over its body, every N px along the rachis, slanting from the rachis out and toward the tip (as the reference's
    front fronds have them), and the rachis itself as a dotted line."""
    import module124 as MF
    f = MF.Frond(i)
    sil = f.role >= 0
    pad = np.pad(sil, 1)
    edge = ~pad[:-2, 1:-1] | ~pad[2:, 1:-1] | ~pad[1:-1, :-2] | ~pad[1:-1, 2:]
    kind = np.where(sil, np.where((f.role == 0) & ~edge, 0, 1), -1)
    nS = np.array([-f.ax[1], f.ax[0]])
    ys, xs = np.nonzero(sil)
    side = (np.stack([xs + 0.5, ys + 0.5], 1) - f.root) @ nS
    if hatch:
        Yg, Xg = np.mgrid[0:f.h, 0:f.w]
        rel = np.stack([Xg + 0.5 - f.root[0], Yg + 0.5 - f.root[1]], -1)
        al = rel @ f.ax; be = rel @ nS
        k = np.floor(al - 0.8 * np.abs(be)).astype(int)
        needle = (k % hatch == 0) & (np.abs(be) >= 1.2)
        rachis = (np.abs(be) < 0.6) & (np.floor(al).astype(int) % 2 == 0)
        kind = np.where(sil & ~edge & (needle | rachis), 0, kind)
    return dict(f=f, kind=kind, raw=f.role, nS=nS, wp=float(side.max()) + 0.5, wm=float(-side.min()) + 0.5)


class Card:
    """What conifer21.Conifer.module_pixels reads of a frond."""
    def __init__(self, role, u, side, ax):
        self.role, self.u, self.side, self.ax = role, u, side, ax
        self.h, self.w = role.shape
        self.length = 0.0; self.i = -1; self.flip = False


def card(S, r, dvec, top, Lc, fold=0.0, roll0=0.0, redraw=True, scale=1.0, strokes=True, mirror=False):
    """The source drawing as a card whose root is at screen point r (px), its rachis along the 3D direction dvec:
    (Card, (X0, Y0)) or None when it is seen edge-on."""
    f = S['f']
    if top:
        e = np.array([1.0, 0.0, 0.0]); dn = np.array([0.0, 0.0, -1.0]); fo = ro = 0.0
    else:
        e = unit(np.cross(dvec, UP))
        dn = np.cross(dvec, e)                       # across the card's face, downward
        fo = fold; ro = -roll0 * e[2]                # the edge toward the camera a little up: a side frond gets narrower
    er = e * math.cos(ro) + dn * math.sin(ro); dr = -e * math.sin(ro) + dn * math.cos(ro)
    hp = er * math.cos(fo) + dr * math.sin(fo)       # the +e half's outward direction
    hm = -er * math.cos(fo) + dr * math.sin(fo)      # the other half's
    A = Lc * scale * cam(dvec)
    la = float(np.linalg.norm(A))
    if la < 2.0: return None
    mg = -1.0 if mirror else 1.0                 # the drawing mirrored across its rachis
    halves = [(scale * cam(hp), 1.0, S['wm'] if mirror else S['wp'], hp[1] + hp[2]),
              (scale * cam(hm), -1.0, S['wp'] if mirror else S['wm'], hm[1] + hm[2])]
    halves.sort(key=lambda h: h[3])                  # the half farther from the camera first, the nearer over it
    pts = []
    for B, sg, w, _ in halves:
        for al in (-0.08, 1.08):
            for be in (0.0, w):
                pts.append(r + al * A + be * B)
    pts = np.array(pts)
    X0, Y0 = int(math.floor(pts[:, 0].min())) - 2, int(math.floor(pts[:, 1].min())) - 2
    X1, Y1 = int(math.ceil(pts[:, 0].max())) + 2, int(math.ceil(pts[:, 1].max())) + 2
    Yg, Xg = np.mgrid[Y0:Y1, X0:X1]
    cx, cy = Xg + 0.5 - r[0], Yg + 0.5 - r[1]
    role = np.full(cx.shape, -1, int)
    alpha = np.full(cx.shape, np.nan)
    half = np.zeros(cx.shape)
    src = S['kind'] if redraw else S['raw']
    for B, sg, w, _ in halves:
        det = A[0] * B[1] - A[1] * B[0]
        if abs(det) < 0.12 * la: continue            # this half is seen edge-on
        al = (cx * B[1] - cy * B[0]) / det
        be = (A[0] * cy - A[1] * cx) / det
        s = f.root[None, None, :] + (al * f.length)[..., None] * f.ax + (mg * sg * be)[..., None] * S['nS']
        px, py = np.floor(s[..., 0]).astype(int), np.floor(s[..., 1]).astype(int)
        ok = (be >= 0) & (px >= 0) & (px < f.w) & (py >= 0) & (py < f.h)
        v = np.full(cx.shape, -1, int)
        v[ok] = src[py[ok], px[ok]]
        hit = v >= 0
        role[hit] = v[hit]; alpha[hit] = al[hit]; half[hit] = sg
    sil = role >= 0
    if not sil.any(): return None
    if redraw:
        pad = np.pad(sil, 1)
        edge = ~pad[:-2, 1:-1] | ~pad[2:, 1:-1] | ~pad[1:-1, :-2] | ~pad[1:-1, 2:]
        if not strokes: role[sil] = 1
        role[sil & edge] = 0
    ys, xs = np.nonzero(sil)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    role = role[y0:y1, x0:x1]; alpha = alpha[y0:y1, x0:x1]; half = half[y0:y1, x0:x1]
    ax = A / la
    # conifer21 takes the +e half as the pixels whose `side` has the sign of e's screen direction . the rachis's normal
    es = np.array([e[0], ZS_PLACES * e[2] - e[1]])
    side = half * (1.0 if float(es @ np.array([-ax[1], ax[0]])) >= 0 else -1.0)
    u = np.where(role >= 0, np.clip(alpha, 0, 1), np.nan)
    c = Card(role, u, np.where(role >= 0, side, 0.0), ax)
    c.half = half
    c.length = la
    return c, (X0 + x0, Y0 + y0)


def branch_dir(ph, droop):
    return unit(np.array([math.cos(ph), -droop, math.sin(ph)]))


def ring(out, src_i=6, droop=0.34, roll=20.0, hatch=4):
    """The reference's ring of 25 fronds, and one frond as a card at the same 25 places and directions."""
    import module124 as MF
    fr = MF.all_fronds()
    S = source(src_i)
    SH = source(src_i, hatch)
    f = S['f']
    X0, Y0, X1, Y1 = 30, 17, 226, 234
    W, H = X1 - X0, Y1 - Y0
    Lc = f.length / float(np.linalg.norm(cam(branch_dir(math.pi / 2, droop))))     # the frond toward the viewer keeps its size
    hand = np.full((H, W), -1, int)
    for g in fr:
        ys, xs = np.nonzero(g.role >= 0)
        hand[ys + g.y0 - Y0, xs + g.x0 - X0] = g.role[ys, xs]
    res = dict(hand=hand, boxes=np.array([[g.x0 - X0, g.y0 - Y0, g.w, g.h] for g in fr]), src=f.role, src_h=np.where(
        (f.role == 0) | (SH['kind'] == 0), 0, f.role))
    phs = np.radians(np.arange(-180, 180, 1.0))
    for name, src_, kw in (('turn', S, dict(roll0=0.0)), ('roll', S, dict(roll0=math.radians(roll))),
                           ('roll_h', SH, dict(roll0=math.radians(roll)))):
        a = np.full((H, W), -1, int)
        for g in fr:
            # the direction around the trunk whose picture points the way the hand-drawn frond does
            best = min(phs, key=lambda ph: abs((math.degrees(math.atan2(-cam(branch_dir(ph, droop))[1], cam(branch_dir(ph, droop))[0])) - g.angle + 180) % 360 - 180))
            top = abs((g.angle - 90 + 180) % 360 - 180) < 8 and False
            dvec = branch_dir(best, droop)
            r = np.array([g.x0 - X0, g.y0 - Y0], float) + g.root
            c = card(src_, r, dvec, top, Lc, mirror=dvec[0] > 0.02, **kw)
            if c is None: continue
            cd, (cx0, cy0) = c
            ys, xs = np.nonzero(cd.role >= 0)
            Y, X = ys + cy0, xs + cx0
            ok = (Y >= 0) & (Y < H) & (X >= 0) & (X < W)
            a[Y[ok], X[ok]] = cd.role[ys[ok], xs[ok]]
        res[name] = a
    np.savez_compressed(os.path.join(out, 'ring.npz'), **res)
    return 'ring', 0


def job(a):
    out, name, o = a
    path = os.path.join(out, name + '.npz')
    if os.path.exists(path): return name, 0.0
    t0 = time.time()
    import export_pr2 as E2, feet25 as F
    F.install()
    import conifer24 as C24, conifer21 as C, outline23 as O, all23 as A, render7 as R
    global ZS_PLACES, _SPEC0, _WIDEN, _BASE
    _WIDEN = o.get('widen'); _BASE = o.get('base')
    ZS_PLACES = C.ZS = float(o.get('zs', 0.45))          # pool workers are reused: set for every job
    if _SPEC0 is None: _SPEC0 = C.CSPEC[KEY]
    sp_ = list(_SPEC0); sp_[6] = o.get('spacing', _SPEC0[6])      # px between fronds along a tier
    sp_[3] = o.get('hc', _SPEC0[3])                                # the cone's height over its lowest tier
    sp_[4] = _SPEC0[4] - o.get('drop', 0.0); C.CSPEC[KEY] = tuple(sp_)     # the sixth round: the crown lowered by drop px
    import look24 as LK0
    LK0.W, LK0.H = o.get('canvas', (440, 600)); A.MARGIN = o.get('margin', 66)   # pool workers are reused: every job
    for k_ in [k_ for k_ in R.SHAPES if k_.startswith('conifer:')]: del R.SHAPES[k_]         # shapes are cached by a name without ZS
    C.VIEW = np.array([0.0, C.ZS, 1.0]) / math.hypot(C.ZS, 1.0); C.SUP = np.array([0.0, 1.0, -C.ZS]) / math.hypot(C.ZS, 1.0)
    import pine_pr2 as P2_
    P2_._ORIG['zs'] = C.ZS          # pine_pr2.squash restores the squash it met first in this worker: tell it ours
    if 'wide' in o or 'zs' in o or 'spacing' in o or 'hc' in o:       # export_pr2.build with the cone's width (1.5: the approved one)
        import all23 as A_, shapes24 as S24, trees22 as TR, look24 as LK, pine_pr2 as P2
        A_._taller(); S24.use3d(True); P2.install(); P2.squash(KEY)
        if not getattr(C.Conifer, '_widen_patched', False):     # after pine_pr2.install, which replaces _tiers once
            def _tiers_w(self, _t0=C.Conifer._tiers):
                out = _t0(self)
                if _WIDEN and self.form == 'cone':
                    for k, f in enumerate(_WIDEN, 1):
                        if k < len(out): out[k]['R'] = max(out[k]['R'], f * out[0]['R'])
                if _BASE and self.form == 'cone': out[0]['R'] *= _BASE
                return out
            C.Conifer._tiers = _tiers_w; C.Conifer._widen_patched = True
        t = TR.conifer(KEY, o.get('s', 1.0), W=LK.W, H=LK.H, seed=11, wide=o.get('wide', 1.5), tiers_k=o.get('tiers_k', 1.5))
    else:
        t = E2.build(KEY, o.get('s', 1.0), 0)
    snap = C24.snapshot(t)
    stable = bool(o.get('stable')) and bool(o.get('card'))
    if stable:
        # the fourth round: each frond's random drawn in the tree's own frame, in the order the tree was built, so a
        # turned view (the GIF) shows the same fronds moved, not reshuffled ones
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
    C24.turn(t, 0, snap, deg=o.get('deg'))
    L = R.norm(E2.sun_at(o.get('sun', 0.62)))
    if o.get('world_sun'):       # the sixth round: the sun stays put in the world while the camera goes round the tree
        a_w = math.radians(o.get('deg') or 0.0)
        L = np.array([math.cos(a_w) * L[0] - math.sin(a_w) * L[2], L[1], math.sin(a_w) * L[0] + math.cos(a_w) * L[2]])
    t.L = L; t.light2 = R.norm((L[0], L[2] - L[1])); t._tones = {}
    n_card = 0
    if o.get('card'):
        S = source(o.get('src', 6), o.get('hatch', 0))
        f = S['f']
        droop = C.CSPEC[KEY][10]
        Lc = o.get('len', 1.0) * f.length / float(np.linalg.norm(cam(branch_dir(math.pi / 2, droop))))
        mods = []
        # the second round: every frond a little higher or lower on its tier (jy px), turned about the trunk (ja degrees)
        # and longer or shorter (jl), its own droop random too (jdroop); and the frond itself drooping more than its
        # branch (droop: added to the branch's 0.34 at the lowest tier, droop_top at the top), its tip toward the ground
        rng = random.Random(o.get('seed', 1) * 7919 + 17)
        jy, ja, jl, jdr = o.get('jy', 0.0), math.radians(o.get('ja', 0.0)), o.get('jl', 0.0), o.get('jdroop', 0.0)
        # the third round (no squash: a tier's side fronds stand 12 px apart on the screen, not 7): jr = the most a
        # frond moves along its tier's ring, px (ja degrees at a wide tier's rim tore fronds off the crown); the frond
        # still turns by up to ja about the vertical, on its own
        jr = o.get('jr')
        ys_ = [m['ctr'][1] for _, _, m in t.mods if not m['top']]
        ylo, yhi = min(ys_), max(ys_)
        for ctr, up, m in t.mods:
            m = dict(m)
            if m['top']:
                dvec = dbr = UP.copy()
            else:
                root, tip = m['root'].copy(), m['tip'].copy()
                h = tip - root
                Lh, ph = math.hypot(h[0], h[2]), math.atan2(h[2], h[0])
                d0 = -h[1] / max(Lh, 1e-6)
                if (jy or ja or jl) and not stable:
                    root[1] += rng.uniform(-jy, jy)
                    ph += rng.uniform(-ja, ja) * (1.0 if jr is None else min(1.0, jr / max(ja * Lh, 1e-6)))
                    Lh *= 1.0 + rng.uniform(-jl, jl)
                    tip = root + np.array([Lh * math.cos(ph), -d0 * Lh, Lh * math.sin(ph)])
                    m['root'], m['tip'] = root, tip
                    m['ctr'] = root + (tip - root) * 0.65
                    m['depth'] = float(m['ctr'][1] + m['ctr'][2] * C.ZS)
                dbr = unit(tip - root)
                hy = (m['ctr'][1] - ylo) / max(1.0, yhi - ylo)
                d1 = d0 + o.get('droop', 0.0) * (1.0 - hy) + o.get('droop_top', 0.0) * hy
                if stable: d1 += m.get('jdroop', 0.0); tw = m.get('jturn', 0.0)
                else: d1 += rng.uniform(-jdr, jdr); tw = rng.uniform(-ja, ja) if jr is not None else 0.0
                dvec = branch_dir(ph + tw, d1)
                m['dir'] = dvec
            sc = o.get('leader', 0.8) if m['top'] else 1.0
            if not m['top'] and o.get('shrink', True):          # a narrow tier's fronds: smaller, down to smin
                sc = float(np.clip(m.get('R', 99.0) / (0.8 * Lc), o.get('smin', 0.5), 1.0))
            la = float(np.linalg.norm(Lc * sc * cam(dbr)))
            a_s, b_s = t.scr(m['root']), t.scr(m['tip'])
            if m['top']: r = b_s - Lc * sc * cam(dbr)
            elif m.get('R', 99.0) < 0.75 * la: r = a_s           # longer than its branch: it grows out of the trunk
            else: r = b_s - Lc * sc * cam(dbr)                   # its root where the branch puts it, whatever its own droop
            c = card(S, r, dvec, m['top'], Lc, fold=math.radians(o.get('fold', 0.0)), roll0=math.radians(o.get('roll', 0.0)),
                     redraw=o.get('redraw', True), scale=sc, strokes=o.get('strokes', True),
                     mirror=bool(o.get('mirror', True)) and dvec[0] > 0)
            if c is None: continue
            m['frond'], m['org'] = c
            mods.append((m['ctr'], up, m)); n_card += 1
        mods.sort(key=lambda q: q[2]['depth'])
        t.mods = mods
    t._cover = None
    for a_ in ('_shadow_cache',):
        if hasattr(t, a_): setattr(t, a_, None)
    img = t.render(ground=A.KEY_G, shade=A.KEY_S)
    O.outline(img, KEY)
    leaf = np.zeros((t.H, t.W), bool)
    for p, n, mod in t.mods:
        Y, X, _ = t.module_pixels(p, n, mod)
        leaf[Y, X] = True
    np.savez_compressed(path, img=img, leaf=leaf, core=t.core(), ox=t.ox, oy=t.oy, nmods=len(t.mods), ncard=n_card,
                        tiers=len(t.tiers), top=float(t.top), y0=float(t.tiers[0]['y']), Rb=float(t.Rb))
    return name, round(time.time() - t0, 1)


MORNING, DAY = 0.30, 0.62       # the sun low on the right; the sun behind the camera, 44 degrees up
JOBS = {
    'now':      dict(sun=DAY),                                      # the approved spruce: 25 hand-drawn fronds
    'now_m':    dict(sun=MORNING),
    'turn':     dict(card=True, sun=DAY),                           # one drawing only turned in 3D
    'roll':     dict(card=True, roll=20.0, sun=DAY),                # + side fronds rolled about the rachis
    'roll_h':   dict(card=True, roll=20.0, hatch=4, sun=DAY),       # + needle strokes drawn over the source drawing
    'roll_m':   dict(card=True, roll=20.0, sun=MORNING),
    'roll_h_m': dict(card=True, roll=20.0, hatch=4, sun=MORNING),
}
# The second round (the user's picks of 2026-11-28): the third column (roll + needle strokes), fronds set at random on
# their tier, side fronds pointing their tips more toward the ground.
PICK = dict(card=True, roll=20.0, hatch=4, sun=MORNING)
RND = dict(jy=3.0, ja=8.0, jl=0.06, jdroop=0.12)
HONEST = dict(PICK, zs=1.0, wide=1.4, spacing=10.0, jr=3.0, **RND)
HON4 = dict(HONEST, stable=True)
W4 = (0.92, 0.85)
JOBS2 = {
    'rnd':      dict(PICK, **RND),                                   # only the randomness
    'dr30':     dict(PICK, droop=0.30, droop_top=0.10, **RND),       # + fronds drooping more than their branches
    'dr45':     dict(PICK, droop=0.45, droop_top=0.15, **RND),
    'dr30_d':   dict(PICK, droop=0.30, droop_top=0.10, **dict(RND, sun=DAY)),
    'dr45_d':   dict(PICK, droop=0.45, droop_top=0.15, **dict(RND, sun=DAY)),
    'rnd_d':    dict(PICK, **dict(RND, sun=DAY)),
    'dr30_s2':  dict(PICK, droop=0.30, droop_top=0.10, seed=2, **RND),
    # no depth squash on the places either: the approved width, and narrower cones
    'hon15':    dict(PICK, droop=0.30, droop_top=0.10, zs=1.0, wide=1.5, **RND),
    'hon10':    dict(PICK, droop=0.30, droop_top=0.10, zs=1.0, wide=1.0, **RND),
    'hon12':    dict(PICK, droop=0.30, droop_top=0.10, zs=1.0, wide=1.2, **RND),
    'hon08':    dict(PICK, droop=0.30, droop_top=0.10, zs=1.0, wide=0.8, **RND),
    # the third round (the user's picks of 16:51 MSK): no squash of the places either, the cone's base as wide on the
    # screen as the approved spruce's (wide 1.4: 114 px against 115), the fronds' droop as before (their branches' own
    # 0.34), fronds set at random. A tier is now seen as a whole circle, a third longer on the screen than the squashed
    # oval (230 fronds at the same 12 px, 184 before), and its side fronds stand 12 px apart on the screen (7 with the
    # squash), each about 9 px thick after the roll: the ground shows between them. So the ring is denser (10 px: 280
    # fronds) and a frond moves along it by 3 px at most (jr); 'low': the cone lower and its tiers closer, the tree as
    # tall as the approved one
    'h3':       dict(HONEST),
    'h3_d':     dict(HONEST, sun=DAY),
    'h3_low':   dict(HONEST, hc=80, tiers_k=2.1),
    'h3_low_d': dict(HONEST, hc=80, tiers_k=2.1, sun=DAY),
    'h3_s12':   dict(HONEST, spacing=12.0),
    'h3_s9':    dict(HONEST, spacing=9.0),
    'h3_s2':    dict(HONEST, seed=2),
    # the fourth round (the user's picks of 18:09 MSK): the cone as in h3 (192 tall), 280 fronds, the tiers over the
    # lowest one widened so that its fronds do not stick out alone (stable: the random of a frond is its own)
    'h4_0':     dict(HON4),
    'h4':       dict(HON4, widen=W4),
    'h4_d':     dict(HON4, widen=W4, sun=DAY),
    'h4_w2':    dict(HON4, widen=(0.95, 0.90)),
    'h4_0_d':   dict(HON4, sun=DAY),
    'h4_w2_d':  dict(HON4, widen=(0.95, 0.90), sun=DAY),
}
# the GIF: the tree turned about its trunk in 48 steps of 7.5 degrees, the sun staying put on the screen (turn24's rule);
# the sun higher than MORNING (47 degrees, from the right and the front): the morning's shadows are longer than the canvas
GIF_SUN = 0.40
JOBS2.update({'gif%02d' % i: dict(HON4, widen=W4, deg=7.5 * i, sun=GIF_SUN) for i in range(48)})
# the fifth round (the user's picks of 18:37 MSK): the tiers over the lowest one wider still than (0.95, 0.90), the
# lowest one a little narrower
JOBS2.update({'h5_v1': dict(HON4, widen=(0.97, 0.93), base=0.95), 'h5_v2': dict(HON4, widen=(0.96, 0.92), base=0.93),
              'h5_v3': dict(HON4, widen=(0.98, 0.95), base=0.95), 'h5_v4': dict(HON4, widen=(0.97, 0.93, 0.74), base=0.95)})
W5, B5 = (0.97, 0.93), 0.95      # picked (h5_v1): the lowest fronds no longer flare out, the cone's taper kept
JOBS2.update({'h5_d': dict(HON4, widen=W5, base=B5, sun=DAY)})
# the scene GIF with a house box: frames of the picked spruce turned in 48 steps
JOBS2.update({'gifb%02d' % i: dict(HON4, widen=W5, base=B5, deg=7.5 * i, sun=GIF_SUN) for i in range(48)})
# the sixth round (the user's asks of 19:45 MSK): the crown lowered (drop px off the bare trunk), the sun staying put in
# the world while the camera goes round; bigger canvases (the shadows reach toward the camera and sideways)
BIG = dict(canvas=(560, 780), margin=246)
DROP6 = 9.0
JOBS2.update({'h6_d9': dict(HON4, widen=W5, base=B5, drop=9.0), 'h6_d13': dict(HON4, widen=W5, base=B5, drop=13.0)})
JOBS2.update({'gifc%02d' % i: dict(HON4, widen=W5, base=B5, drop=DROP6, deg=7.5 * i, sun=GIF_SUN, world_sun=True, **BIG)
              for i in range(48)})

if __name__ == '__main__':
    out = sys.argv[1]
    nw = int(sys.argv[2]) if len(sys.argv) > 2 else 4
    only = sys.argv[3].split(',') if len(sys.argv) > 3 else None
    os.makedirs(out, exist_ok=True)
    if not only or 'ring' in only: print(*ring(out), flush=True)
    jobs = [(out, n, o) for n, o in dict(JOBS, **JOBS2).items() if (n in only if only else n in JOBS)]
    with Pool(nw) as p:
        for r in p.imap_unordered(job, jobs):
            print(*r, flush=True)
