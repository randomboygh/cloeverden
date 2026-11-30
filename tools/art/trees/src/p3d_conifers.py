"""Step 4 of the pseudo-3D trees (library plan/design/trees-requirements.md), the conifers' mockup round: the fir and the
larch in tiers of frond cards as the approved spruce (p3d_tubes.py spruce_NN: p3d_spruce.py's sixth round with its trunk
and roots as tubes, outline by the neighbours, crown lowered, short thick roots), the pine with tufts of the same frond
card at the ends of its limbs and twigs, its trunk, limbs, twigs and roots as tubes.

The fir and the larch are p3d_tubes.spruce with their own generator data (conifer21.CSPEC: radius, height, tier gap,
frond spacing, droop, tints, bark); what the spruce's rounds changed for the honest camera (no depth squash) carries
over in proportion: the fronds along a tier 10/12 of the generator's spacing apart (spruce 12 -> 10), the tiers over
the lowest one widened and the lowest narrowed as the spruce's (W5, B5), the cone's width (wide) and the crown's height
(drop) set so that the tree shows as wide and its trunk as long as the game's picture now (measured: calib()).

The pine: pine_pr2's whorls (3-4 limbs from the trunk at one height, each ending in an umbrella of 2-3 twigs, each twig
with a cap of 5-6 fronds growing out of its end and drooping) built with no depth squash (pine_pr2.ZS_PINE 1); every
frond of a cap a card (p3d_spruce.card) along its own direction from the twig's end; a cap lit as the game's pine is
now (conifer21's ball: the umbrella's fronds as one dome, softly from above), its fronds drawn far to near; the trunk,
the crooked limbs and twigs tubes with the pine's bark (the trunk's relief down to 1.5 px, as pine_pr2.RELIEF_R).
Run from tools/art/trees/src:
  python3 <this> <out dir> [workers] [name,name,...]     -> <out>/<name>.npz
Jobs (NN 00 .. 47: the camera round the tree in steps of 7.5 degrees, the sun staying put in the world, as p3d_tubes.py's
spruce_NN): fir_NN, larch_NN; the pine as shown: pineA_NN (А: the game's whorls, limbs and caps; the crown raised 31 px
so the bare trunk under it stays 55 px as now, the cap's fronds 1.25 x their spoke as the game's caps draw 13-16 px
fronds, the ground shadow cast by the cards), pineC_NN (Б: А + 1.5 x the fronds a cap, umbrellas round a whorl one per
3.5 x their twigs, not 5.5); tried: pine_NN (no raise, fronds as long as their spokes), pineB_NN (А + 1.5 x fronds),
pineD_NN (B with the whorls closer, span 0.55: the tree as tall as now; not shown); spruce_NN (the approved spruce of
step 1); now<key>_NN (the game's picture of <key> now, turned by the same camera: the sheets' «сейчас»); cal<key>_wNN
(the honest cone at wide N/10 with no lowering: the calibration of CONE). Then p3d_scene8.py (the GIFs with the house),
p3d_compose8.py (the sheets), p3d_meas.py (sizes). Nothing is written into the repository."""
import sys, os, math, time, random
import numpy as np
sys.path.insert(0, '.')
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from multiprocessing import Pool

KEYS = ('fir', 'larch', 'pine')
SPACING_K = 10.0 / 12.0          # the spruce's honest spacing over its generator's (p3d_spruce HONEST)
# per species: the cone's width (wide) and the crown lowered (drop + p3d_tubes' lower) so that the honest tree shows as
# wide and its trunk as long under the crown as the game's picture now (calib(); the spruce: wide 1.4, drop 9 + 12)
# (measured at 0 degrees, p3d_meas.py: the game's fir 88 wide, trunk seen 14; larch 102, 20; the honest cones at wide
# 1.5 with no lowering: fir 86, 22; larch 100, 40)
CONE = {'fir': dict(wide=1.5, drop=0.0, lower=8.0), 'larch': dict(wide=1.5, drop=0.0, lower=20.0)}
PINE = dict(zs=1.0, sc=0.62, roll=20.0, hatch=4)


def cone(o):
    import p3d_spruce as PS, p3d_tubes as PT
    PS.KEY = o['tree']
    return PT.spruce(o)


def job(a):
    out, name, o = a
    path = os.path.join(out, name + '.npz')
    if os.path.exists(path): return name, 0.0
    t0 = time.time()
    if name.startswith('now'):
        import p3d_spruce as PS
        PS.KEY = o['tree']
        oo = {k: v for k, v in o.items() if k not in ('tree',)}
        PS.job((out, name, oo))
        return name, round(time.time() - t0, 1)
    if o['tree'] == 'pine':
        r = pine(o)
    else:
        r = cone(o)
    np.savez_compressed(path, img_n=r['out']['n'][0], near_n=r['out']['n'][1].astype(np.float32), crown_n=r['out']['n'][2],
                        ox=r['ox'], oy=r['oy'], core=r['core'], wood=r['wood'], ntubes=r['ntubes'])
    return name, round(time.time() - t0, 1)


def shade_layer(lay, tb, L, crown_shade, tube_shade, want, _orig=[]):
    """p3d_tubes.shade_layer with the bark's relief on a tube down to its own radius (tb.relief: the pine's trunk 1.5 px,
    pine_pr2.RELIEF_R; 3.5 the others)."""
    import p3d_tubes as PT
    rel_r = getattr(tb, 'relief', 3.5)
    if rel_r >= 3.5: return _orig[0](lay, tb, L, crown_shade, tube_shade, want)
    r = lay['r']
    lay['r'] = np.where(r >= rel_r, np.maximum(r, 3.5), r)        # read as thick down to rel_r ...
    try:
        out = _orig[0](lay, tb, L, crown_shade, tube_shade, want)
    finally:
        lay['r'] = r                                                  # ... its rim and outline by its true radius
    return out


def card_shadow(fr_h, L, ox, oy, H, W):
    """The ground shadow of the cards: each card pixel (its height along its rachis) carried along the sun to the ground
    (screen = x, z - y: a point h over the ground moves by h (-Lx/Ly, 1 - Lz/Ly)), the holes of a stretched shadow closed
    (as the game's shadow pass draws the cards themselves)."""
    import scipy.ndimage as ndi
    m = np.zeros((H, W), bool)
    if L[1] < 0.08: return m
    for Y, X, h in fr_h:
        gx = np.floor(X + 0.5 - h * L[0] / L[1]).astype(int); gy = np.floor(Y + 0.5 + h - h * L[2] / L[1]).astype(int)
        ok = (gx >= 0) & (gx < W) & (gy >= 0) & (gy < H)
        m[gy[ok], gx[ok]] = True
    return ndi.binary_closing(m, structure=np.ones((3, 3), bool)) | m


def pine(o):
    """The pine: pine_pr2's whorls honest (no depth squash), each cap's fronds as cards from its twig's end, the umbrella
    lit as one ball (conifer21.module_pixels' 'ball'), the wood as tubes."""
    import p3d_spruce as PS, p3d_tubes as PT
    import export_pr2 as E2, feet25 as F
    F.install()
    import conifer24 as C24, conifer21 as C, all23 as A, render7 as R, render16 as G, pine_pr2 as P2
    import shapes24 as S24, trees22 as TR, look24 as LK
    if not getattr(PT, '_relief_patched', False):
        shade_layer.__defaults__[0].append(PT.shade_layer); PT.shade_layer = shade_layer; PT._relief_patched = True
    PS.KEY = 'pine'
    zs = float(o.get('zs', 1.0))
    PS.ZS_PLACES = C.ZS = zs
    P2.ZS_PINE = zs                                   # the game's pine: 0.3 (its whorls flat on the screen)
    LK.W, LK.H = o.get('canvas', (440, 600)); A.MARGIN = o.get('margin', 66)
    for k_ in [k_ for k_ in R.SHAPES if k_.startswith('conifer:')]: del R.SHAPES[k_]
    sp = list(C.CSPEC['pine']); sp[4] += o.get('raise', 0.0); C.CSPEC['pine'] = tuple(sp)     # the bare trunk under it
    if 'droop' in o: C.OUT_DROOP = o['droop']
    A._taller(); S24.use3d(True); P2.install(); P2.squash('pine')
    if 'umb_gap' in o: C.UMB_GAP = o['umb_gap']                    # umbrellas round a whorl: one per this x twigs
    if o.get('nk', 1.0) != 1.0 or o.get('span', 1.0) != 1.0:
        _t0 = C.Conifer._tiers
        def _tiers_k(self, _t0=_t0):
            out = _t0(self)
            for tt in out:                  # a cap's fronds x nk
                if tt.get('spokes'): tt['n'] = int(round(tt['n'] * o.get('nk', 1.0)))
            k = o.get('span', 1.0)
            if k != 1.0:                    # the whorls closer (k < 1): each umbrella moved whole toward the lowest
                lv = [e[1] + 1.0 for e in self.limb_ends]
                low = min(lv)
                dy = [(k - 1.0) * (v - low) for v in lv]
                for tt in out:
                    if tt.get('umbel') is not None: tt['y'] += dy[tt['umbel']]
                for i, e in enumerate(self.limb_ends): e[1] += dy[i]; self.limb_y0[i] += dy[i]
                for a_, b_ in self.twigs:
                    i = min(range(len(self.limb_ends)), key=lambda j: abs(self.limb_ends[j][0] - a_[0]) + abs(self.limb_ends[j][2] - a_[2]) + abs(self.limb_ends[j][1] + 1 - dy[j] - a_[1]))
                    a_[1] += dy[i]; b_[1] += dy[i]
                top_dy = dy[int(np.argmax(lv))]          # the top whorl's
                self.apex_y += top_dy; self.trunk_top_ += top_dy; self.top += top_dy
            return out
        C.Conifer._tiers = _tiers_k
    t = TR.conifer('pine', o.get('s', 1.0), W=LK.W, H=LK.H, seed=11 + 7 * o.get('v', 0))
    snap = C24.snapshot(t)
    limbs0 = list(snap['limbs'])                      # honest (zs 1): the tree's own true frame
    deg = float(o.get('deg') or 0.0)
    C24.turn(t, 0, snap, deg=o.get('deg'))
    L = R.norm(E2.sun_at(o.get('sun', 0.62)))
    if o.get('world_sun'):
        a_w = math.radians(deg)
        L = np.array([math.cos(a_w) * L[0] - math.sin(a_w) * L[2], L[1], math.sin(a_w) * L[0] + math.cos(a_w) * L[2]])
    t.L = L; t.light2 = R.norm((L[0], L[2] - L[1])); t._tones = {}
    S = PS.source(o.get('src', 6), o.get('hatch', 4))
    f = S['f']
    Lc = f.length / float(np.linalg.norm(PS.cam(PS.branch_dir(math.pi / 2, C.OUT_DROOP))))
    mods = []
    for ctr, up, m in t.mods:
        m = dict(m)
        root, tip = m['root'].copy(), m['tip'].copy()
        dvec = PS.unit(tip - root)
        sc = float(np.linalg.norm(tip - root)) * o.get('len', 1.0) / Lc       # the card ends at its spoke's tip
        r = t.scr(root)
        c = PS.card(S, r, dvec, False, Lc, roll0=math.radians(o.get('roll', 20.0)), scale=sc,
                    mirror=bool(o.get('mirror', True)) and dvec[0] > 0)
        if c is None: continue
        m['frond'], m['org'] = c
        m['dir'] = dvec
        t3 = root + Lc * sc * dvec
        m['n01'] = (float(root[1] + root[2]), float(t3[1] + t3[2]))
        m['h01'] = (float(root[1]), float(t3[1]))
        m.pop('ball', None)
        mods.append((m['ctr'], up, m))
    # an umbrella lit as one ball: conifer21's rule, by the screen box of its fronds in this view
    caps = {}
    for _, _, m in mods:
        cd = m['frond']; X0, Y0 = m['org']
        ys, xs = np.nonzero(cd.role >= 0)
        caps.setdefault(m['umbel'], []).append((xs + X0, ys + Y0))
    for _, _, m in mods:
        pts = caps[m['umbel']]
        xs = np.concatenate([q[0] for q in pts]); ys = np.concatenate([q[1] for q in pts])
        m['ball'] = ((xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2, (xs.max() - xs.min()) / 2 + 1,
                     (ys.max() - ys.min()) / 2 + 1)
    mods.sort(key=lambda q: q[2]['depth'])
    t.mods = mods
    t._cover = None
    H, W = t.H, t.W
    fr, fr_h = [], []
    for p, n, mod in t.mods:
        Y, X, c = t.module_pixels(p, n, mod)
        cd = mod['frond']; X0, Y0 = mod['org']
        u = cd.u[Y - Y0, X - X0]
        n0, n1 = mod['n01']
        uu = np.nan_to_num(u, nan=0.5)
        fr.append((Y, X, c, n0 + uu * (n1 - n0)))
        h0, h1 = mod['h01']
        fr_h.append((Y, X, h0 + uu * (h1 - h0)))
    front = np.full((H, W), -1e18)
    for Y, X, c, nr in fr:
        np.maximum.at(front, (Y, X), nr + 2.0)
    tubes = PT.build_tubes(t, limbs0, getattr(t, 'base', '122'), o.get('roots', 'short'), o.get('root_reach'),
                           o.get('root_thick'), o.get('root_rise', 1.0))
    tubes[0].relief = P2.RELIEF_R
    bx = G.BX
    tv, layers, wnear, tid = PT.wood_render(tubes, deg, bx, t.ox, t.oy, H, W, L, t._crown_shade_px, front)
    gsh = card_shadow(fr_h, L, t.ox, t.oy, H, W) | PT.ground_shadow_tubes(tv, L, t.ox, t.oy, H, W)
    step, hull = PT.wood_look(layers, wnear, tid, 'n', t.oy)
    img = np.zeros((H, W, 3), np.uint8); img[:] = PT.KEY_G
    img[gsh] = PT.KEY_S
    near = np.full((H, W), -1e18)
    wm = step >= 0
    img[wm] = PT.bark_colour(t.bark, step[wm]); near[wm] = wnear[wm]
    zwood = near.copy()
    leaf = np.zeros((H, W), bool)
    for Y, X, c, nr in fr:
        vis = nr + 2.0 >= zwood[Y, X]
        img[Y[vis], X[vis]] = t.colour(c[vis]); near[Y[vis], X[vis]] = nr[vis]; leaf[Y[vis], X[vis]] = True
    return dict(out={'n': (img, near, leaf)}, ox=t.ox, oy=t.oy, cy=float(t.cy), core=np.zeros((H, W), bool),
                wood=tid >= 0, ntubes=len(tubes), bark=np.array(t.bark), L=L)


def jobs():
    import p3d_spruce as PS, conifer21 as C
    J = {}
    for i in range(48):
        g = dict(PS.JOBS2['gifc%02d' % i])
        J['spruce_%02d' % i] = dict(g, tree='spruce', lower=12.0)
        for key in ('fir', 'larch'):
            J['%s_%02d' % (key, i)] = dict(g, tree=key, spacing=C.CSPEC[key][6] * SPACING_K, **CONE[key])
        J['pine_%02d' % i] = dict(tree='pine', deg=7.5 * i, sun=PS.GIF_SUN, world_sun=True, **PS.BIG, **PINE)
        J['pineA_%02d' % i] = dict(J['pine_%02d' % i], len=1.25, **{'raise': 31.0})
        J['pineB_%02d' % i] = dict(J['pineA_%02d' % i], nk=1.5)
        J['pineC_%02d' % i] = dict(J['pineB_%02d' % i], umb_gap=3.5)
        J['pineD_%02d' % i] = dict(J['pineB_%02d' % i], span=0.55)
        for key in ('spruce',) + KEYS:
            J['now%s_%02d' % (key, i)] = dict(tree=key, deg=7.5 * i, sun=PS.GIF_SUN, world_sun=True, **PS.BIG)
    # calibration: the honest cone with the spruce's numbers, no lowering
    for key in ('spruce', 'fir', 'larch'):
        for w in (1.2, 1.3, 1.4, 1.5):
            J['cal%s_w%02d' % (key, round(w * 10))] = dict(PS.JOBS2['gifc00'], tree=key, wide=w, drop=0.0, lower=0.0,
                                                          spacing=C.CSPEC[key][6] * SPACING_K)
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
