"""Step 5 of the pseudo-3D trees, the bushes (the library's plan/design/trees-requirements.md): the bushes of
p3d_bush.py's approved mockup (the user's answer 2А, «ок» 2026-11-29) written as the data the game draws them from in
3D (src/client/world/tree_volumes.gd, shaders/tree_volume.gdshader), as export_p3d.py writes the trees':
  leafy   raspberry, currant, rosehip, blueberry, shrub, viburnum: the body's lumps (p3d_bush.sized), its clumps of leaves on it,
          each a card of one of the bush's own clump drawings (POOL of them cut from its leaf style's modules as
          p3d_bush.clumps_of cuts them, and the same again with berries), lit by its lump's normal map as a broadleaf
          tree's leaves (the maps in one frame for all the bush's lumps: map_heights holds one pair a species), the dark
          core (each lump x 0.92), the stems and twigs as tubes (p3d_bush.wood_of) as wide as the mockup draws them.
  juniper p3d_bush.juniper: its fronds (the spruce's frond drawing, p3d_sapling.FROND_SRC with needle strokes 4) in
          rings round its short stems, each a tuft as the pine's (export_p3d.pine_look's packing) lit by one ball over
          the whole bush (the mockup's: its middle half way up, as wide as the fronds reach, half as high again), the
          dark dome inside them (its core), its stems; its leaves `light` 1 step lighter, none under step 2 (`floor`:
          the ramp's steps 0, 1 are its step 2), BERRY_BIT on a share of its fronds (one berry a frond, the shader's).
volume.yaml as a tree's (export_p3d.py's docstring) but:
  codes   the clump drawings: modules of 30 x 30, 8 a row, POOL plain ones then (a bush with berries) the same with
          berries; a texel as a leaf module's (export_p3d.style_codes) of the leaves the drawing keeps, the leaf's
          middle and angle from the drawing's middle (on the module's: the places 4..7 of a row on the mirrored one,
          as the shader takes a module's m & 4), on top by p3d_bush's rule, no dark disc; a berry's pixel role 3 (a
          bush has no maple outline) + 4 its shine (x 1.45), + 8 its shade (x 0.72), neither its middle (x 1)
  ramp    the bush's colours: its leaves' 7 steps, its bark's 4, its berries, its autumn (AUTUMN; the shader's ramp
          rows of the bushes)
  frond   the juniper's: as a conifer's (export_p3d.frond_codes)
  evergreen  true for a bush of the hot zones (EVERGREEN): it never goes bare and has no `winter_*`
  winter  a leafy bush's balls of snow on its bare twigs (snow_balls), as a tree's `winter_*` (export_p3d.py): drawn
          with its wood while its leaves are going or gone, once the snow comes
  looks   2 variants (size 1.0); a clump's bits LEAF_BIT x (1 + its drawing's row) + its place in the row
          + BERRY_BIT on a clump with berries (shown while they are ripe: berry_amount); its word its lump's map x 4096
          + its distance from the lump's middle in 1/16 px, its normal the way from there (export_p3d.broadleaf_look)
Run from tools/art/trees/src:  python3 export_bush.py [repo root] [raspberry,currant,...,juniper]
Writes content/plants/<key>/bush/volume.yaml (where.py; the bush's bushes.yaml record names it: `volume`)."""
import sys, os, math, random
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import where
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

LEAFY = ('raspberry', 'currant', 'rosehip', 'blueberry', 'shrub', 'viburnum', 'cocoa')
VARIANTS = 2
LEAF_BIT = 256              # a clump drawn from a row of drawings (tree_volume.gdshader's LEAF_BIT)
BERRY_BIT = 128             # a clump with berries: its drawing POOL further on while they are ripe
TUBE_MIN_R = 0.15           # the twigs are kept (p3d_bush.TWIG_R 0.2)
CORE_GRID = {1: (10, 7)}    # the dark core's quads round a lump (round it, up it): small bodies need fewer
CORE_GRID_MANY = (8, 6)
MAP_COLS = 8                # the lumps' maps a row
JUNIPER = ('juniper',)
# The snow on a bare bush's twigs (p3d_seasons' balls at a bush's size, the shader's BALL_BIT): candidates along each
# twig (its share of the way out) and on each fork's end, the higher first, placed `gap` x their radii apart, a share
# `keep` of them kept; radius r (px) at random
BUSH_BALLS = dict(along=(0.45, 0.7, 0.95), r=(2.2, 3.2), gap=0.6, keep=0.8, high=0.15)
# The colour a leafy bush's leaves' middle step turns in autumn (its ramp's 13th texel: TreeVolumes.BUSH_AUTUMN_AT;
# none: the season's shared tint)
AUTUMN = {'raspberry': '#6e2a1c', 'currant': '#6e4a1c', 'rosehip': '#722418', 'blueberry': '#5e1c28',
          'shrub': '#6a521e', 'viburnum': '#7a1c2c'}
EVERGREEN = ('cocoa',)      # the jungle's: keeps its leaves all year, no snow on it (as its trees: look.yaml's evergreen)
POD_DIST = 8.0              # px a cocoa's pod counts from its lump's middle (its light turns no faster than the crown's)
FROND_HATCH = 4             # the juniper's frond: the spruce's (p3d_sapling.FROND_SRC) with needle strokes this far apart
FROND_DROOP = 0.3           # the frond's length laid in 3D as the mockup's (p3d_bush.juniper: Lc)
TUFT_GROW = 4.0             # px round the fronds' rachises the spheroid holds (their half widths)


def cuts(key):
    """The bush's POOL clump drawings as codes (rows of 8 modules), the plain ones, then with berries."""
    import p3d_bush as PB, export_p3d as E, module5 as M
    spec = PB.BUSHES[key]
    S, C = M.S, M.C
    cr = PB.clump_r(spec)
    style = spec['style']
    base = E.oak_codes()[0] if style == '122' else E.style_codes(style)[0]
    import render7 as R, module123 as MM, module_maple  # noqa: F401
    mods = R.MODS if style == '122' else MM.modules(style)
    pool = PB.clumps_of(style, cr, PB.leaf_pool(spec))
    rows = PB.POOL // 8
    berried = spec['berries'] is not None
    out = np.zeros(((2 if berried else 1) * rows * S, 8 * S, 4), np.uint8)
    rng = random.Random(sum(map(ord, key)) * 31 + 5)
    for i, d in enumerate(pool):
        r, k = divmod(i, 8)
        lf = mods[d['mi']]['leaf']
        mid = np.array([C[0] if k < 4 else S - 1 - C[0], C[1]], float)
        sh = np.round(mid - d['c']).astype(int)
        X, Y = d['xs'] + sh[0], d['ys'] + sh[1]
        ok = (X >= 0) & (X < S) & (Y >= 0) & (Y < S)
        px = base[d['ys'], d['mi'] * S + d['xs']].copy()
        leaf = lf[d['ys'], d['xs']]
        for kk in d['ks']:
            mm = leaf == kk
            lm = np.array([d['xs'][mm].mean(), d['ys'][mm].mean()])
            dx, dy = lm - d['c']
            px[mm, 0] = int(np.clip(round(128 + dx), 0, 255))
            px[mm, 1] = int(np.clip(round(128 + dy), 0, 255))
            px[mm, 2] = int(round(math.atan2(dy, dx) / math.tau * 256)) % 256
            top = math.hypot(dx, dy) < 0.45 * cr
            px[mm, 3] = (px[mm, 3] & ~np.uint8(8 | 32)) | (8 if top else 0)
        out[r * S + Y[ok], k * S + X[ok]] = px[ok]
        if berried:
            bp = px.copy()
            if 'pods' not in spec:
                berry_codes(bp, X, Y, ok, spec.get('hips', False), rng, spec.get('bunch', False))
            out[(rows + r) * S + Y[ok], k * S + X[ok]] = bp[ok]
    if 'pods' in spec:
        # A cocoa's pods, drawings of their own: nothing on the plain ones (picked or not ripe yet).
        for i, pod in enumerate(PB.PODS):
            r, k = divmod(PB.leaf_pool(spec) + i, 8)
            x0 = (C[0] if k < 4 else S - 1 - C[0]) - len(pod[1]) // 2
            y0 = C[1] - len(pod) // 2
            for y, line in enumerate(pod):
                for x, ch in enumerate(line):
                    if ch != '.':
                        out[(rows + r) * S + y0 + y, k * S + x0 + x] = \
                            (128, 128, 0, 128 | 16 | 3 | {'1': 4, '0': 0, '2': 8}[ch])
    return out, [0, 0, S, C[0], C[1], (2 if berried else 1) * PB.POOL]


def berry_codes(px, X, Y, ok, hips, rng, bunch=False):
    """p3d_bush.berry_dots' berries on a drawing's leaves (its pixels X, Y), as codes: role 3 + 4 the shine, + 8 the
    shade (16, a leaf, kept); a bush with `bunch` (the guelder rose) hangs them in bunches (p3d_bush.BUNCH)."""
    import p3d_bush as PB
    at = {(int(x), int(y)): i for i, (x, y, o) in enumerate(zip(X, Y, ok)) if o}
    x0, y0 = min(x for x, y in at), min(y for x, y in at)
    w, h = max(x for x, y in at) - x0 + 1, max(y for x, y in at) - y0 + 1
    shape = [(dx, dy, {1.45: 4, 0.72: 8}.get(k, 0)) for dx, dy, k in PB.berry_shape(hips, bunch)]
    sw, sh = max(dx for dx, dy, b in shape) + 1, max(dy for dx, dy, b in shape) + 1
    gap = sw if bunch else 2
    placed = []
    for _ in range(120 if bunch else 80):
        if len(placed) >= (PB.BUNCHES_A_CLUMP if bunch else PB.BERRIES_A_CLUMP): break
        p = (x0 + rng.randint(0, max(0, w - sw)), y0 + int(round((h - (sh if bunch else 2)) * math.sqrt(rng.random()))))
        if not all((p[0] + dx, p[1] + dy) in at for dx, dy, _ in shape): continue
        if any(abs(q[0] - p[0]) <= gap and abs(q[1] - p[1]) <= gap for q in placed): continue
        placed.append(p)
        for dx, dy, b in shape:
            i = at[(p[0] + dx, p[1] + dy)]
            px[i, 3] = 128 | 16 | 3 | b


def common_maps(body):
    """Each lump's normal map (export_p3d.lump_maps) in the bush's one frame: a texel's way, its height over the middle
    x the first lump's ku (under it its kd), is the lump's own way scaled by its own ku (kd)."""
    import export_p3d as E
    U = E.oct_dirs(E.MAP_N).reshape(-1, 3)
    KU, KD = body.lumps[0].ku, body.lumps[0].kd
    out = []
    for l in body.lumps:
        u = U.copy()
        u[:, 1] *= np.where(u[:, 1] > 0, KU / l.ku, KD / l.kd)
        u /= np.linalg.norm(u, axis=1)[:, None]
        n = l.normals(l.point(u)).reshape(E.MAP_N, E.MAP_N, 3)
        img = np.full((E.MAP_N, E.MAP_N, 4), 255, np.uint8)
        img[..., :3] = np.clip(np.round((n + 1.0) * 127.5), 0, 255)
        out.append(img)
    return out, (KU, KD)


def leafy_look(key, v):
    """A leafy bush's look of variant v as p3d_bush.leafy lays it out."""
    import p3d_bush as PB, export_p3d as E
    spec = PB.BUSHES[key]
    seed = 11 + 7 * v + sum(map(ord, key))
    cr = PB.clump_r(spec)
    body, places = PB.sized(spec, seed, cr, cr * PB.CLUMP_GAP)
    rngb = random.Random(seed * 7 + 1)
    berried = set(i for i in range(len(places)) if rngb.random() < spec['share']) if spec['berries'] else set()
    nl = len(body.lumps)
    cards = []
    for j, (p, n) in enumerate(places):
        i = random.Random(seed * 100003 + j).randrange(PB.leaf_pool(spec))
        r, k = divmod(i, 8)
        own = int(np.argmin([float(l.level(p[None, :])[0]) for l in body.lumps]))
        d = p - body.lumps[own].mid
        dist = float(np.linalg.norm(d))
        word = (v * nl + own) * 4096 + min(round(dist * E.MAP_DIST), 4095)
        bits = LEAF_BIT * (1 + r) + k + (BERRY_BIT if j in berried else 0)
        cards.append([*p, *(d / max(dist, 1e-9)), bits, word])
    nu, nv = CORE_GRID.get(nl, CORE_GRID_MANY)
    core = []
    for l in body.lumps:
        core += E.lump_core(body, l, nu, nv, lambda q: q)
    tubes = []
    wood = PB.wood_of(spec, body, places, seed)
    reach = E.tight_spheroid(np.array([c[:3] for c in cards]), grow=cr + 2.0)
    for j, (p, way) in enumerate(PB.pods_of(spec, wood, seed) if 'pods' in spec else []):
        r, k = divmod(PB.leaf_pool(spec) + j % len(PB.PODS), 8)
        cards.append([*p, *way, LEAF_BIT * (1 + r) + k + BERRY_BIT, v * nl * 4096 + round(POD_DIST * E.MAP_DIST)])
    for k, tb in enumerate(wood):
        idx = E.rings(tb.C, tb.r, *E.RING_STEP[tb.kind])
        idx = idx[tb.r[idx] >= TUBE_MIN_R]
        if len(idx) < 2: continue
        along0 = float(tb.v[idx[0]]) + random.Random(int(tb.seed) * 7919 + k).randrange(E.BARK_ROWS)
        tubes += E.tube_quads(tb.C[idx], tb.r[idx], E.sides_of(float(tb.r[idx].max()), tb.kind), along0=along0,
                              wide=True)
    maps, heights = common_maps(body)
    winter = dict(balls=[] if key in EVERGREEN else snow_balls(wood, *body.yrange(), seed + 3), tubes=[])
    return dict(size=1.0, variant=v, cards=cards, core=core, tubes=tubes, reach=reach, maps=maps, heights=heights,
                winter=winter)


def snow_balls(wood, lo, hi, seed, P=BUSH_BALLS):
    """The balls of snow on a bare bush (its winter, drawn while its leaves are going or gone, once the snow comes):
    along its twigs (p3d_bush.wood_of's tubes of seed 40 on; its stems, under 40, hold none) and on its forks' ends
    (90 on), the higher ones first (snow rests on the top of the bush), as p3d_seasons._place lays a tree's."""
    import p3d_seasons as PS3
    rng = np.random.default_rng(seed)
    cands = []
    for tb in wood:
        if tb.seed < 40:
            continue
        n = len(tb.C) - 1
        for t in (P['along'] if tb.seed < 90 else (1.0,)):
            p = tb.C[int(round(t * n))]
            cands.append(((p[1] - lo) / max(1.0, hi - lo) + rng.normal(0.0, P['high']), p, 'mod'))
    return PS3._place(cands, rng, 1.0, lo, hi, P['gap'], 1.0, P['keep'], 0.0, seed, r_lo=P['r'][0], r_hi=P['r'][1])


def juniper_look(key, v):
    """The juniper's look of variant v as p3d_bush.juniper lays it out: rings of fronds round its stems, each a tuft
    lit by the one ball of the bush (export_p3d.pine_look's cards: root, way, scale, deep, the ellipse, the ball's
    middle from the root), the dome core, the stems as tubes."""
    import p3d_bush as PB, export_p3d as E, p3d_broadleaf as B, p3d_tubes as PT, p3d_sapling as SAP
    spec = PB.BUSHES[key]
    seed = 11 + 7 * v + sum(map(ord, key))
    frond = E.frond_codes(SAP.FROND_SRC, FROND_HATCH, FROND_DROOP)[1]
    Lc = frond[11]
    rng = random.Random(seed * 7 + 3)
    fr = []
    for h, n, ln, rise in PB.JUNIPER_RINGS:
        off = rng.uniform(0, math.tau); e = math.radians(rise)
        for i in range(n):
            ph = off + math.tau * (i + rng.uniform(-0.25, 0.25)) / n
            ee = e + math.radians(rng.uniform(-8.0, 8.0))
            way = np.array([math.cos(ph) * math.cos(ee), math.sin(ee), math.sin(ph) * math.cos(ee)])
            root = np.array([PB.RING_R * math.cos(ph), h, PB.RING_R * math.sin(ph)])
            fr.append((root, way, ln * rng.uniform(0.85, 1.05)))
    tips = np.array([r + w * l for r, w, l in fr])
    reach = float(np.max(np.hypot(tips[:, 0], tips[:, 2])))
    hi = float(tips[:, 1].max())
    # the ball (the mockup's: its middle 0.5 hi up the axis, half width reach, half height (reach + hi) / 2)
    cen = np.array([0.0, 0.5 * hi, 0.0])
    rx2, ry2 = int(round(2 * reach)), int(round(reach + hi))
    UP = np.array([0.0, 1.0, 0.0])
    rngb = random.Random(seed * 7 + 1)
    cards = []
    for root, way, ln in fr:
        e = np.cross(way, UP); e /= np.linalg.norm(e)
        o = [int(round(float(x))) for x in np.linalg.solve(np.stack([way, e, UP], 1), cen - root)]
        sc = ln / Lc
        assert all(-128 <= x <= 127 for x in o) and rx2 <= 255 and ry2 <= 255 and sc * 64 < 255.5, (o, rx2, ry2, sc)
        berry = spec['berries'] is not None and rngb.random() < spec['share']
        cards.append([*root, *way, sc, 0.0, rx2, ry2, *o, BERRY_BIT if berry else 0])
    # the core: the mockup's dome (lump_core draws a lump x 0.92: its radius over that)
    body = B.Body([B.Lump(0.62 * reach / 0.92, 0.85 * hi / (0.62 * reach), 0.25, 0.4, seed, mid=(0.0, 1.0, 0.0),
                          lobes=5, small=8, kb=9.0, sepb=55.0)])
    core = E.lump_core(body, body.lumps[0], *CORE_GRID[1], lambda q: q)
    tubes = []
    for i in range(spec['stems']):
        a = math.tau * i / spec['stems'] + rng.uniform(-0.3, 0.3)
        F = np.array([0.4 * math.cos(a), -2.0, 0.4 * math.sin(a)])
        Eh = np.array([PB.RING_R * math.cos(a), PB.JUNIPER_RINGS[min(i % len(PB.JUNIPER_RINGS),
                                                                     len(PB.JUNIPER_RINGS) - 2)][0],
                       PB.RING_R * math.sin(a)])
        tb = PT.Tube(np.array([F + (Eh - F) * q for q in np.linspace(0, 1, 8)]), np.linspace(0.45, 0.3, 8), 'limb', 3 + i)
        idx = E.rings(tb.C, tb.r, *E.RING_STEP['limb'])
        along0 = float(tb.v[idx[0]]) + random.Random(seed * 7919 + i).randrange(E.BARK_ROWS)
        tubes += E.tube_quads(tb.C[idx], tb.r[idx], E.sides_of(float(tb.r[idx].max()), 'limb'), along0=along0,
                              wide=True)
    pts = [r + w * l * u for r, w, l in fr for u in (0.0, 0.5, 1.0)]
    reach3 = E.tight_spheroid(np.array(pts), grow=TUFT_GROW)
    return dict(size=1.0, variant=v, cards=cards, core=core, tubes=tubes, reach=reach3, frond=frond)


def vertices(lk, seed):
    """The look's corners (export_p3d.vertices' format): the clumps, the core, the tubes."""
    import export_p3d as E
    pos, nrm, uv, cu = [], [], [], []
    rng = random.Random(seed)
    T = E.TEX
    for c in lk['cards']:
        if len(c) == 14:
            # a juniper's frond, a tuft lit by the bush's ball (export_p3d.vertices' pine tuft) + BERRY_BIT
            x, y, z, dx, dy, dz, sc, deep, rx2, ry2, oa, ob, oc, berry = c
            pk_s = int(round(sc * 64)) + 256 * rx2 + 65536 * ry2
            pk_o = (oa + 128) + 256 * (ob + 128) + 65536 * (oc + 128)
            for u in E.FROND_CORNERS:
                pos.append((x / T, y / T, z / T)); nrm.append((dx, dy, dz)); uv.append(u)
                cu.append((E.KIND_FROND + 8 * (4 + 2 * int(deep) + berry), pk_s, pk_o, y / T))
            continue
        x, y, z, nx, ny, nz, bits, word = c
        r = rng.random()
        for u in E.CORNERS:
            pos.append((x / T, y / T, z / T)); nrm.append((nx, ny, nz)); uv.append(u)
            cu.append((E.KIND_CLUMP + 8 * bits, word, r, y / T))
    for q in lk['core']:
        for x, y, z, nx, ny, nz in q:
            pos.append((x / T, y / T, z / T)); nrm.append((nx, ny, nz)); uv.append((0.0, 0.0))
            cu.append((E.KIND_CORE, 0.0, 0.0, y / T))
    for q in lk['tubes']:
        for x, y, z, nx, ny, nz, ar, al, rr, fl, *_ in q:
            pos.append((x / T, y / T, z / T)); nrm.append((nx, ny, nz)); uv.append((ar, al))
            cu.append((E.KIND_TUBE + 8 * fl, rr, 0.0, y / T))
    return pos, nrm, uv, cu


def hexes(cs):
    return '[%s]' % ', '.join('"#%02x%02x%02x"' % tuple(int(round(float(c))) for c in col[:3]) for col in cs)


def write(repo, key, looks):
    import p3d_bush as PB, export_p3d as E, species19 as SP
    import p3d_sapling as SAP
    spec = PB.BUSHES[key]
    if key in JUNIPER:
        codes, frond = E.frond_codes(SAP.FROND_SRC, FROND_HATCH, FROND_DROOP)
        place = None
    else:
        codes, place = cuts(key)
    h, w = codes.shape[:2]
    # a bark map of one plate (a bush's wood is thinner than the shader's BARK_PLAIN: its relief is never read)
    maps = [m for lk in looks for m in lk.get('maps', [])]
    cols = max(1, min(len(maps), MAP_COLS))
    mrows = -(-len(maps) // cols)
    out = np.zeros((h + 1 + mrows * E.MAP_N, max(w, cols * E.MAP_N), 4), np.uint8)
    out[:h, :w] = codes
    out[h, 0] = (3, 0, 0, 255)
    bark = [0, h, 1, 1]
    for k, m in enumerate(maps):
        y, x = h + 1 + (k // cols) * E.MAP_N, (k % cols) * E.MAP_N
        out[y:y + E.MAP_N, x:x + E.MAP_N] = m
    leaves = PB.ramp_of(spec['tint'])
    # none of its leaves under step `floor` (the juniper's 2, as the mockup clips them): its lower steps are that one
    fl = int(spec.get('floor', 0))
    leaves = [leaves[max(j, fl)] for j in range(len(leaves))]
    ramp = leaves + [PB.hexc(c) for c in SP.bark_ramp(spec['bark'])][:4] + [PB.hexc(spec['berries'] or spec['tint'])]
    if key in AUTUMN:
        ramp.append(PB.hexc(AUTUMN[key]))
    cr = PB.clump_r(spec)
    import p3d_ball as PBALL
    L = ['# The %s drawn in 3D (pseudo-3D trees, step 5: the bushes), generated by tools/art/trees/src/export_bush.py'
         % key, '# from the approved mockup (p3d_bush.py); do not edit by hand. The format is in export_bush.py.',
         'codes: [%d, %d, "%s"]' % (out.shape[1], out.shape[0], E.b64(out))]
    if place is not None:
        L += ['modules: [%s]' % ', '.join('%g' % x for x in place), 'style: bush_%s' % key,
              'lift: %.4f' % (cr / PBALL.LEAF_R), 'light: %g' % spec.get('light', 0.0),
              'maps: [%d, %d, %d, %d, %g, %g]' % (0, h + 1, cols, len(maps),
                                                  *(round(k, 4) for k in looks[0]['heights']))]
    else:
        L += ['frond: [%s]' % ', '.join('%g' % round(float(x), 4) for x in frond), 'light: %g' % spec.get('light', 0.0)]
    if key in EVERGREEN:
        L.append('evergreen: true')
    L += ['bark: [%s]' % ', '.join('%d' % x for x in bark), 'ramp: %s' % hexes(ramp), 'looks:']
    for i, lk in enumerate(looks):
        pos, nrm, uv, cu = vertices(lk, 1000 * i + 7)
        L += ['  - size: %.2f' % lk['size'], '    variant: %d' % lk['variant'],
              '    reach: [%s]' % ', '.join('%.3f' % (x / E.TEX) for x in lk['reach']),
              '    quads: %d' % (len(lk['cards']) + len(lk['core']) + len(lk['tubes'])),
              '    cards: %d' % len(lk['cards']), '    tubes: %d' % len(lk['tubes'])]
        for k_, a in (('pos', pos), ('nrm', nrm), ('uv', uv), ('custom', cu)):
            L.append('    %s: "%s"' % (k_, E.f32(a)))
        w = lk.get('winter')
        if w and w['balls']:
            # its balls of snow (p3d_seasons.vertices: clumps of BALL_BIT), drawn while it is bare (TreeVolumes)
            import p3d_seasons as PS3
            pos, nrm, uv, cu = PS3.vertices(w, E.TEX, (E.KIND_CLUMP, E.KIND_TUBE))
            L += ['    winter_quads: %d' % len(w['balls']), '    winter_cards: %d' % len(w['balls'])]
            for k_, a in (('pos', pos), ('nrm', nrm), ('uv', uv), ('custom', cu)):
                L.append('    winter_%s: "%s"' % (k_, E.f32(a)))
        print(key, lk['variant'], 'cards', len(lk['cards']), 'core', len(lk['core']), 'tubes', len(lk['tubes']),
              'reach', [round(float(x), 1) for x in lk['reach']],
              'snow balls', len((lk.get('winter') or {}).get('balls', [])), flush=True)
    d = where.folder(repo, key, 'bush')
    os.makedirs(d, exist_ok=True)
    with open(os.path.join(d, 'volume.yaml'), 'w') as fh:
        fh.write('\n'.join(L) + '\n')


def main():
    from multiprocessing import Pool
    repo = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else \
        os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..', '..'))
    keys = sys.argv[2].split(',') if len(sys.argv) > 2 else list(LEAFY + JUNIPER)
    for key in keys:
        # a fresh process a look: the generator's modules keep state
        with Pool(min(2, os.cpu_count() or 1), maxtasksperchild=1) as pool:
            looks = pool.starmap(juniper_look if key in JUNIPER else leafy_look, [(key, v) for v in range(VARIANTS)],
                                 chunksize=1)
        write(repo, key, looks)


if __name__ == '__main__':
    main()
