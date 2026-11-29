"""Step 5 of the pseudo-3D trees (library planning/trees-pseudo-3d/plan.md), the young trees' mockup round: the young tree
of every species drawn in 3D (a sapling grown its `young` share, Growth.place_young: a short trunk under a small crown)
by the species' own approved recipe, only smaller (the user's answer 4А, 2026-11-28): the oak as p3d_tubes.oak, the
broadleaf species as p3d_broadleaf.crown_tree, the spruce, the fir and the larch as p3d_conifers.cone, the pine as
p3d_conifers.pine (its pick Б, pineC). What a size changes is what export_p3d.py's looks change (h = s^(2/3)): the crown
body x h less the leaves' reach (a clump keeps its pixel size: fewer of them), the generator's tree built at size s (its
trunk, limbs and roots), a cone's tiers by the generator at s; a young tree's crown stands higher over its foot than a
grown tree's scaled down would (YOUNG: the crown body's lowest point over the ground, px), so that its stem shows.
Run from tools/art/trees/src:
  python3 <this> <out dir> [workers] [name,name,...]     -> <out>/<name>.npz (img_n, crown_n, ox, oy: p3d_compose9's)
Jobs (NN 00 .. 47: the camera round the tree in steps of 7.5 degrees, the sun staying put in the world, as the families'
rounds): y<size>_<key>_NN, the young tree at size <size> (SIZES); thin_<key>_NN, the thin tree (s 0.42, the game's
smallest grown look) for comparison. Nothing is written into the repository."""
import sys, os, math, time
import numpy as np
sys.path.insert(0, '.')
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from multiprocessing import Pool

BROADLEAF = ('linden', 'birch', 'poplar', 'maple', 'red_maple', 'apple', 'cherry', 'bird_cherry', 'rowan', 'acacia',
             'ceiba', 'mangrove')
CONES = ('spruce', 'fir', 'larch')
KEYS = ('oak',) + BROADLEAF + CONES + ('pine',)
THIN = 0.42
# the young sizes tried: s, and the crown body's lowest point over the ground (px) of a round crown (the oak's; another
# body's: cy0_of)
SIZES = {'a': (0.16, 24.0), 'b': (0.25, 26.0)}
# the young pine like a little fir (the user's pick 5Б, 2026-11-29 05:28 MSK: its fronds half as long, narrower and
# taller): the grown pine's recipe at a young size stays a sparse ring of umbrellas whatever its fronds' length, so the
# young pine is a cone of whorls, conifer21's cone form with the pine's own tints, bark, frond spacing and droop, its
# whorls further apart than the spruce's tiers (PINE_CONE: crown radius at the base, crown height, trunk seen, tier
# spacing at full size, px)
PINE_CONE = dict(Rb=30, Hc=106, bare=9, gap=24)


def pine_cone():
    """conifer21.CSPEC['pine'] as a cone of whorls (PINE_CONE), for the young pine and the pine's saplings."""
    import conifer21 as C
    sp = C.CSPEC['pine']
    p = PINE_CONE
    C.CSPEC['pine'] = (sp[0], 'cone', p['Rb'], p['Hc'], p['bare'], p['gap']) + tuple(sp[6:])
OAK_CY0 = 46.0 - 0.6 * 27.0        # the approved oak's body's lowest point over the ground (hc - lower - kh R0)


def _sized_build(s):
    """export_pr1.build patched to build the generator's tree at size s with the crown shape's k undone (1 / h): the
    mockup builders size the crown body themselves, as export_p3d's looks do."""
    import export_pr1 as E, species19 as SP
    h = s ** (2 / 3)
    orig = E.build
    def build(key, s_, v, lower=True):
        spec = SP.SPEC[key]
        SP.SPEC[key] = tuple(spec[:2]) + (spec[2] / h, spec[3] / h) + tuple(spec[4:])
        try:
            return orig(key, s, v, lower)
        finally:
            SP.SPEC[key] = spec
    E.build = build


def young(o):
    """The tree of o at o['s'] (its family's mockup builder, sized as export_p3d's looks): a dict as
    p3d_broadleaf.crown_tree's (img, crown, ox, oy)."""
    key, s = o['tree'], o['s']
    if key in CONES or key == 'pine':
        import p3d_conifers as PC
        if key == 'pine' and o.get('cone'):
            pine_cone()
        r = PC.pine(o) if key == 'pine' and not o.get('cone') else PC.cone(o)
        return dict(img=r['out']['n'][0], crown=r['out']['n'][2], ox=r['ox'], oy=r['oy'])
    _sized_build(s)
    h = s ** (2 / 3)
    if key == 'oak':
        import p3d_ball as PB, p3d_tubes as PT
        oo = dict(o)
        # the body as export_p3d.oak_look sizes it; its middle where its lowest point is cy0 over the ground
        body, _ = PB.sized(oo['R0'] * h, oo['kh'], oo.get('amp', 0.28), oo.get('seed', 1),
                           (oo['width'] - 2 * PB.LEAF_R) * h + 2 * PB.LEAF_R, oo.get('dmin', 13.0),
                           **{k: oo[k] for k in ('lobes', 'small', 'kb', 'sepb') if k in oo})
        oo['R0'], oo['width'] = oo['R0'] * h, (oo['width'] - 2 * PB.LEAF_R) * h + 2 * PB.LEAF_R
        oo['hc'] = o['cy0'] + body.kh * body.R if 'cy0' in o else (oo['hc'] - oo.get('lower', 0.0)) * h
        oo['lower'] = 0.0
        r = PT.oak(oo)
        return dict(img=r['out']['n'][0], crown=r['out']['n'][2], ox=r['ox'], oy=r['oy'])
    import p3d_ball as PB, p3d_broadleaf as B, tree123 as TT
    style = B.leaf_style(key)
    ratio = TT.RATIO.get(style, 1.0) if style != '122' else 1.0
    leaf_r = PB.LEAF_R * ratio
    sz = B.SIZE[key]
    oo = dict(o)
    oo['width'] = (sz['width'] - 2 * leaf_r) * h + 2 * leaf_r
    oo['cy0'] = o['cy0'] if 'cy0' in o else sz['cy0'] * h
    r = B.crown_tree(oo)
    return dict(img=r['img'], crown=r['crown'], ox=r['ox'], oy=r['oy'])


def job(a):
    out, name, o = a
    path = os.path.join(out, name + '.npz')
    if os.path.exists(path): return name, 0.0
    t0 = time.time()
    r = young(o)
    np.savez_compressed(path, img_n=r['img'], crown_n=r['crown'], ox=r['ox'], oy=r['oy'])
    return name, round(time.time() - t0, 1)


def base(key, i):
    """The approved job of the species' family at camera NN (i), at size 1."""
    import p3d_ball as PB, p3d_spruce as PS, p3d_conifers as PC, conifer21 as C
    if key == 'oak':
        return dict(PB.JOBS2['gifc%02d' % i], tree='oak', lower=18.0)
    if key in BROADLEAF:
        return dict(sun=0.40, world_sun=True, canvas=(560, 780), margin=246, tree=key, deg=7.5 * i)
    if key == 'spruce':
        return dict(PS.JOBS2['gifc%02d' % i], tree='spruce', lower=12.0)
    if key in ('fir', 'larch'):
        return dict(PS.JOBS2['gifc%02d' % i], tree=key, spacing=C.CSPEC[key][6] * PC.SPACING_K, **PC.CONE[key])
    return dict(tree='pine', deg=7.5 * i, sun=PS.GIF_SUN, world_sun=True, **PS.BIG, **PC.PINE, len=1.25,
                nk=1.5, umb_gap=3.5, **{'raise': 31.0})


def cy0_of(key, c, s):
    """The young crown body's lowest point over the ground (px): c for the oak's round crown, another species' c + its
    grown trunk's length over the oak's (p3d_broadleaf.SIZE cy0 less OAK_CY0) x h, so an acacia keeps a longer stem."""
    import p3d_broadleaf as B
    if key == 'oak':
        return c
    return c + (B.SIZE[key]['cy0'] - OAK_CY0) * s ** (2 / 3)


def jobs():
    J = {}
    for key in KEYS:
        for i in range(48):
            J['thin_%s_%02d' % (key, i)] = dict(base(key, i), s=THIN)
            for tag, (s, c) in SIZES.items():
                o = dict(base(key, i), s=s)
                if key not in CONES and key != 'pine':
                    o['cy0'] = cy0_of(key, c, s)
                if key == 'pine':       # the young pine a cone (pick 5Б), the spruce's job with the pine's data
                    o = dict(base('spruce', i), tree='pine', s=s, cone=True)
                J['y%s_%s_%02d' % (tag, key, i)] = o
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
