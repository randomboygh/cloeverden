"""Step 5 of the pseudo-3D trees, the bushes (the library's planning/trees-pseudo-3d/bushes-port.md): the bushes of
p3d_bush.py's approved mockup (the user's answer 2А, «ок» 2026-11-29) written as the data the game draws them from in
3D (src/client/world/tree_volumes.gd, shaders/tree_volume.gdshader), as export_p3d.py writes the trees':
  leafy   raspberry, currant, rosehip, blueberry, shrub: the body's lumps (p3d_bush.sized), its clumps of leaves on it,
          each a card of one of the bush's own clump drawings (POOL of them cut from its leaf style's modules as
          p3d_bush.clumps_of cuts them, and the same again with berries), lit by its lump's normal map as a broadleaf
          tree's leaves (the maps in one frame for all the bush's lumps: map_heights holds one pair a species), the dark
          core (each lump x 0.92), the stems and twigs as tubes (p3d_bush.wood_of) as wide as the mockup draws them.
  juniper (to come: fronds as the pine's tufts lit by one ball, export_p3d.pine_look's packing).
volume.yaml as a tree's (export_p3d.py's docstring) but:
  codes   the clump drawings: modules of 30 x 30, 8 a row, POOL plain ones then (a bush with berries) the same with
          berries; a texel as a leaf module's (export_p3d.style_codes) of the leaves the drawing keeps, the leaf's
          middle and angle from the drawing's middle (on the module's: the places 4..7 of a row on the mirrored one,
          as the shader takes a module's m & 4), on top by p3d_bush's rule, no dark disc; a berry's pixel role 3 (a
          bush has no maple outline) + 4 its shine (x 1.45), + 8 its shade (x 0.72), neither its middle (x 1)
  ramp    the bush's colours: its leaves' 7 steps, its bark's 4, its berries (the shader's ramp rows of the bushes)
  looks   2 variants (size 1.0); a clump's bits LEAF_BIT x (1 + its drawing's row) + its place in the row
          + BERRY_BIT on a clump with berries (shown while they are ripe: berry_amount); its word its lump's map x 4096
          + its distance from the lump's middle in 1/16 px, its normal the way from there (export_p3d.broadleaf_look)
Run from tools/art/trees/src:  python3 export_bush.py [repo root] [raspberry,currant,...]
Writes content/plants/<key>/bush/volume.yaml (the bush's bushes.yaml record names it: `volume`)."""
import sys, os, math, random
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

LEAFY = ('raspberry', 'currant', 'rosehip', 'blueberry', 'shrub')
VARIANTS = 2
LEAF_BIT = 256              # a clump drawn from a row of drawings (tree_volume.gdshader's LEAF_BIT)
BERRY_BIT = 128             # a clump with berries: its drawing POOL further on while they are ripe
TUBE_MIN_R = 0.15           # the twigs are kept (p3d_bush.TWIG_R 0.2)
CORE_GRID = {1: (10, 7)}    # the dark core's quads round a lump (round it, up it): small bodies need fewer
CORE_GRID_MANY = (8, 6)
MAP_COLS = 8                # the lumps' maps a row


def cuts(key):
    """The bush's POOL clump drawings as codes (rows of 8 modules), the plain ones, then with berries."""
    import p3d_bush as PB, export_p3d as E, module5 as M
    spec = PB.BUSHES[key]
    S, C = M.S, M.C
    cr = PB.CLUMP_R[spec['small']]
    style = spec['style']
    base = E.oak_codes()[0] if style == '122' else E.style_codes(style)[0]
    import render7 as R, module123 as MM, module_maple  # noqa: F401
    mods = R.MODS if style == '122' else MM.modules(style)
    pool = PB.clumps_of(style, cr, PB.POOL)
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
            berry_codes(bp, X, Y, ok, spec.get('hips', False), rng)
            out[(rows + r) * S + Y[ok], k * S + X[ok]] = bp[ok]
    return out, [0, 0, S, C[0], C[1], (2 if berried else 1) * PB.POOL]


def berry_codes(px, X, Y, ok, hips, rng):
    """p3d_bush.berry_dots' berries on a drawing's leaves (its pixels X, Y), as codes: role 3 + 4 the shine, + 8 the
    shade (16, a leaf, kept)."""
    import p3d_bush as PB
    at = {(int(x), int(y)): i for i, (x, y, o) in enumerate(zip(X, Y, ok)) if o}
    x0, y0 = min(x for x, y in at), min(y for x, y in at)
    w, h = max(x for x, y in at) - x0 + 1, max(y for x, y in at) - y0 + 1
    shape = [(0, 0, 4), (1, 0, 0), (0, 1, 0), (1, 1, 8)]
    if hips: shape += [(0, 2, 8), (1, 2, 8)]
    placed = []
    for _ in range(80):
        if len(placed) >= PB.BERRIES_A_CLUMP: break
        p = (x0 + rng.randint(0, max(0, w - 2)), y0 + int(round((h - 2) * math.sqrt(rng.random()))))
        if not all((p[0] + dx, p[1] + dy) in at for dx, dy, _ in shape): continue
        if any(abs(q[0] - p[0]) <= 2 and abs(q[1] - p[1]) <= 2 for q in placed): continue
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
    cr = PB.CLUMP_R[spec['small']]
    body, places = PB.sized(spec, seed, cr, cr * PB.CLUMP_GAP)
    rngb = random.Random(seed * 7 + 1)
    berried = set(i for i in range(len(places)) if rngb.random() < spec['share']) if spec['berries'] else set()
    nl = len(body.lumps)
    cards = []
    for j, (p, n) in enumerate(places):
        i = random.Random(seed * 100003 + j).randrange(PB.POOL)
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
    for k, tb in enumerate(PB.wood_of(spec, body, places, seed)):
        idx = E.rings(tb.C, tb.r, *E.RING_STEP['limb'])
        idx = idx[tb.r[idx] >= TUBE_MIN_R]
        if len(idx) < 2: continue
        along0 = float(tb.v[idx[0]]) + random.Random(int(tb.seed) * 7919 + k).randrange(E.BARK_ROWS)
        tubes += E.tube_quads(tb.C[idx], tb.r[idx], E.sides_of(float(tb.r[idx].max()), 'limb'), along0=along0,
                              wide=True)
    reach = E.tight_spheroid(np.array([c[:3] for c in cards]), grow=cr + 2.0)
    maps, heights = common_maps(body)
    return dict(size=1.0, variant=v, cards=cards, core=core, tubes=tubes, reach=reach, maps=maps, heights=heights)


def vertices(lk, seed):
    """The look's corners (export_p3d.vertices' format): the clumps, the core, the tubes."""
    import export_p3d as E
    pos, nrm, uv, cu = [], [], [], []
    rng = random.Random(seed)
    T = E.TEX
    for x, y, z, nx, ny, nz, bits, word in lk['cards']:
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
    spec = PB.BUSHES[key]
    codes, place = cuts(key)
    h, w = codes.shape[:2]
    # a bark map of one plate (a bush's wood is thinner than the shader's BARK_PLAIN: its relief is never read)
    maps = [m for lk in looks for m in lk['maps']]
    cols = min(len(maps), MAP_COLS)
    mrows = -(-len(maps) // cols)
    out = np.zeros((h + 1 + mrows * E.MAP_N, max(w, cols * E.MAP_N), 4), np.uint8)
    out[:h, :w] = codes
    out[h, 0] = (3, 0, 0, 255)
    bark = [0, h, 1, 1]
    for k, m in enumerate(maps):
        y, x = h + 1 + (k // cols) * E.MAP_N, (k % cols) * E.MAP_N
        out[y:y + E.MAP_N, x:x + E.MAP_N] = m
    ramp = PB.ramp_of(spec['tint']) + [PB.hexc(c) for c in SP.bark_ramp(spec['bark'])][:4] \
        + [PB.hexc(spec['berries'] or spec['tint'])]
    cr = PB.CLUMP_R[spec['small']]
    import p3d_ball as PBALL
    L = ['# The %s drawn in 3D (pseudo-3D trees, step 5: the bushes), generated by tools/art/trees/src/export_bush.py'
         % key, '# from the approved mockup (p3d_bush.py); do not edit by hand. The format is in export_bush.py.',
         'codes: [%d, %d, "%s"]' % (out.shape[1], out.shape[0], E.b64(out)),
         'modules: [%s]' % ', '.join('%g' % x for x in place),
         'style: bush_%s' % key, 'lift: %.4f' % (cr / PBALL.LEAF_R), 'light: 0',
         'bark: [%s]' % ', '.join('%d' % x for x in bark),
         'maps: [%d, %d, %d, %d, %g, %g]' % (0, h + 1, cols, len(maps), *(round(k, 4) for k in looks[0]['heights'])),
         'ramp: %s' % hexes(ramp), 'looks:']
    for i, lk in enumerate(looks):
        pos, nrm, uv, cu = vertices(lk, 1000 * i + 7)
        L += ['  - size: %.2f' % lk['size'], '    variant: %d' % lk['variant'],
              '    reach: [%s]' % ', '.join('%.3f' % (x / E.TEX) for x in lk['reach']),
              '    quads: %d' % (len(lk['cards']) + len(lk['core']) + len(lk['tubes'])),
              '    cards: %d' % len(lk['cards']), '    tubes: %d' % len(lk['tubes'])]
        for k_, a in (('pos', pos), ('nrm', nrm), ('uv', uv), ('custom', cu)):
            L.append('    %s: "%s"' % (k_, E.f32(a)))
        print(key, lk['variant'], 'cards', len(lk['cards']), 'core', len(lk['core']), 'tubes', len(lk['tubes']),
              'reach', [round(float(x), 1) for x in lk['reach']], flush=True)
    d = os.path.join(repo, 'content', 'plants', key, 'bush')
    os.makedirs(d, exist_ok=True)
    with open(os.path.join(d, 'volume.yaml'), 'w') as fh:
        fh.write('\n'.join(L) + '\n')


def main():
    from multiprocessing import Pool
    repo = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else \
        os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..', '..'))
    keys = sys.argv[2].split(',') if len(sys.argv) > 2 else list(LEAFY)
    for key in keys:
        # a fresh process a look: the generator's modules keep state
        with Pool(min(2, os.cpu_count() or 1), maxtasksperchild=1) as pool:
            looks = pool.starmap(leafy_look, [(key, v) for v in range(VARIANTS)], chunksize=1)
        write(repo, key, looks)


if __name__ == '__main__':
    main()
